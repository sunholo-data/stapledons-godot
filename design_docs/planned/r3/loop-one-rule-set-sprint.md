# LL-21 · R3-LOOP-ONE-RULE-SET · iteration 194

**Planned · M1 only · D-224, D-218, D-185.** [Approved design](loop-one-rule-set.md), including §4b and OR-17. [Sprint state and verification commands](../../../.ailang/state/sprints/sprint_R3-LOOP-ONE-RULE-SET.json). All locations refer to `094ed375de6829c616903ca0d66958d96bad4a62` on `mission/stapledon-iter194-ll21`, from `2b92cbb2` (F), targeting `play/loop-lab`. New files and functions are named at their insertion points. Run from `/Users/voightkampff/dev/sunholo-data/stapledons-godot-iter194`.

Keep current play byte-identical except the recorded header and transcript identity. No choice, balance, physics, View field, truth access or GameState field changes. Keep the kernel pure, UI access immediate and recorded replies offline. No new dependency. Reuse the pinned standard library, existing strict VM and shell.

## Eight executor runs, five slices

**890 changed lines** excluding fixtures, about 169 executor minutes plus controller time. The design budgeted 620. S1 grows from 330 to 575 for checked session output, consumers, probe and tests. S4 includes the shallow CI case and stale contract text. Canon adds 750 generated lines, the historical prefix 584. No generated output counts against a run's source budget.

| Run | Slice | Changed lines | Minutes | Work |
|---|---|---:|---:|---|
| A | S0 | 40 | 19 | Parent fixtures, OR-10 and old prefix capture |
| B | S1 | 165 | 21 | OR-17 first, OR-1–5, loop_test migrations and rulesProbe |
| C | S1 | 155 | 20 | Types, record and checked session output |
| D | S1 | 145 | 22 | Other tests, hear, remove legacy tool, print and pin |
| E | S1 | 110 | 26 | Shell readers and writers, regenerate and close S1 |
| F | S2 | 70 | 18 | Direct refusal and corpus diagnostic |
| G | S3 | 95 | 27 | Five ids, re-pin and refresh all headers |
| H | S4 | 110 | 16 | Bump guard, contract and archives |

Gemini via agy has 30 minutes per run and a 10-minute silence limit. Use a fresh shell per gate. Run short independent checks concurrently with distinct logs. The design measured 437 s for play-quick. Budget one invocation in each of E, F and G. Stream progress while running it. For example, in bash or zsh substitute any command below for the last line.

```sh
export PATH=/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin:$PATH
gate194() (
  (while sleep 60; do echo "gate running $(date +%T)"; done) &
  hb=$!
  trap 'kill "$hb" 2>/dev/null || true' EXIT
  perl -e 'alarm shift; exec @ARGV' 900 "$@"
)
gate194 make play-quick
```

All commands below and in the JSON use that PATH and individual alarms. The JSON spells out the bounded commands. Use the heartbeat around long calls. No long-suite override, full suites, GPU or executor Git writes. Controller owns commits. Never publish from this task.

**Atomic boundary.** S0 must land first. Save its SHA for AC-3. B–E share one uncommitted working tree, including deletions. B is deliberately red, C and D check only migrated paths. Do not run broad gates, commit or mark S1 green until E. For S1 the per-run gate lists take precedence during B–D. The milestone list is the cumulative green requirement at E. Save cumulative edits, deleted paths, commands, rc, red evidence and next action under `/tmp/i194-ll21/<run>/`. Preserve the historical prefix separately through F. On timeout resume from that checkpoint, keeping the previous green commit intact. A command left running or denied is unverified.

## Test protocol

Add the new pure predicates as named `test` blocks and rows of `sim/loop/loop_test.ail:2667 loopVm` in the same change. Put the first failing check in place before its implementation. Use `ailang check sim/loop/loop_test.ail` for missing imports. For quick behavioural reds use a temporary exported pure entry returning only the affected verdict in that module, invoke it with `env -u AI_LIVE ailang run --quiet --strict-bytecode --package-dir sim --entry <entry> --args-json 0 sim/loop/loop_test.ail`, and remove the temporary entry before closure. Assert the printed verdict even if the process returns zero. For each mutation below capture a failing assertion, restore the edit by hand and show green. A compiler failure establishes order only. Run focused drills in the owning run or carry the outstanding proof to the controller before sign-off. Never weaken a row to fit the clock.

## S0 · A · freeze the parent

1. **OR-10 canon golden first.** In `mk/loop.mk:52` beside loop-replay-test add phony `loop-canon-golden`. Mirror `mk/loop-tui.mk:27,139–141`. Add `tests/fixtures/loop/canon_script.txt`, one line each `1c 1p 1s y 2 hs y q`, final newline. Play into fresh scratch and require both cmp calls. First run fails on absent goldens. Use P30's exact command below with a fresh output directory, copy its `canon-7.{md,ndjson}` to `canon_golden.{md,ndjson}` once, then rerun the comparison. Never auto-update in the gate. Change a scratch transcript byte and separately one recorded key to prove each comparison fails.
2. In `tests/fixtures/loop/voices_run.ndjson:1` use the first line of `tui_golden.ndjson:1` (seed 7, standard, embedded). Compare both tails with F. In `views/20261216-105052-7.ndjson:1,2` use the new parent canon header and change only the first 3p to 2p. In the corresponding `.keys:2` change the first digit to 2. Keep the second 3p (NDJSON 5, keys 13), boundary markers, pictures, cues and .voices directory. P30–P32 verified both destinations and real adoption. The control is the current header with stale first key, which should lose request 1000002. Check provenance and repeat adoption at `mk/loop-views.mk:29,36,38`. Preserve four recorded replies and the planted leak control at `mk/loop.mk:166,178`.
3. Capture the old-kernel trio for run F **now**, before any kernel edits. Use the same plain command with date `golden`, setup `standard`, a separate out directory and stdin `head -9 tests/fixtures/loop/tui_script.txt` ending at s, then EOF. Save `golden-7.{keys,md,ndjson}` in `/tmp/i194-ll21/A/prefix/`. Compare to the first 565 transcript and four NDJSON lines of the parent Sol golden. Direct replay must give 0 and three identical inputs (P33–34). No kernel edits in A.

```sh
out=$(mktemp -d /tmp/i194-canon.XXXXXX)
printf '1c\n1p\n1s\ny\n2\nhs\ny\nq\n' | gate194 env -u AI_LIVE ailang run --quiet --bytecode --max-recursion-depth 1000000 --package-dir sim --caps IO,FS,Clock --entry play --args-json '{"seed":7,"mode":"plain","date":"canon","pace":0,"cols":100,"rows":30,"out":"'"$out"'","profile":"default","setup":"canon-standard","universe":"select","build":"golden","voices":"","ceiling":2.0,"pictures":"","graphics":"off","media":"","mediaDir":"","stars":"embedded"}' sim/tools/loop_play.ail
```

**Gates** `make loop-canon-golden` gives two equal files (743 and 7 lines), `make loop-views-test` gives adoptOrphan, adoptAtStart and lateAdopt ok, `make loop-archive-leak` gives four replies, two refused and control caught. Require rc 0. P22 needs a controller rerun.

## S1 · B–E · one atomic recording change

### B · failing checks and loop_test migration

In `sim/loop/loop_test.ail:9,43–44,48,66` extend the types, view, record, session and string imports. Use `import std/crypto (sha256Hex)` as in `sim/ai.ail:19` (the shell also imports sha256Bytes at `sim/tools/loop_play.ail:31`), and JSON encode for eventJson. Add these checks in order before changing production. First capture missing runFor. Old header encoding and acceptance of foreign runs must then fail the behavioural rows.

| Row | Required evidence | Mutation killed |
|---|---|---|
| OR-17 recordsCanonicalOnly | For sol, test-dilemma, canon-standard, canon-hard and canon-harshest resolve setupFor, runFor with inputs, encode, decode and compare every Run field. Exercise pure/dial and measured stars. Reject unknown id, life false and changed endAge separately and together. Require field names and the same Err from headerLine, runLines and runText on noncanonical sessions. Show quiet unrecorded replay still works. | Drop either comparison, bypass session validation, always refuse, or silently accept unknown id. |
| OR-1 rulesPinned | Compare the computed prefix with the committed literal. First red on placeholder. Include the design's exact actionable hash message in the returned failure text via line/verdict at 1467/1469. | Skip either game or alter a reached outcome without re-pinning. |
| OR-2 fingerprintIgnoresRefactor | Compare the Sol digest with explicit testDilemmaAt None and default. Exclude `setup:` and the full state dump from digest text. | Add show(state), even if OR-1 was re-pinned. |
| OR-3 refusesOtherKernel | Parent kernel, missing rules and missing stars yields exact refusalOf(old,"none") including the fixed phrase. Also try foreign kernel with current rules. | Ignore version, validate stars too early or change the wording. |
| OR-4 refusesOtherRules | Current kernel with a different 16-hex value or absent rules returns exact refusal with that value or none. | Compare only version or fill in the current pin. |
| OR-5 headerRoundTrip | Independently build expected seven-key bytes, including terminal newline for encodeRun. Cover canon, Sol, test-dilemma, embedded, pure and dial:stapledon. Require missing universe or stars to fail for matching versions. | Omit a mandatory key, keep a flag, reorder keys or default a missing field. |

Implement pure `probeDigest` and exported `rulesProbe`. Use seed 7 embedded, Sol first with the 11 inputs from `tui_golden.ndjson:2–12` (`9c 9p 9s y 2 hs y 1 W 2 e`, preserve the note on first y). Then canonSetup("standard") with the explicit §3 list `1c 1p 1s y 2 hs y`. P30 shows the UI consumes 2 without recording it, so do not derive this list from the canon NDJSON. Keep any refusal in the probe. For each replay join final encodeView(observe(state)), each encoded eventJson and every refusal in order using the formatting of `record.ail:185 replayDigest` without show(state). Join both with one newline. Compute `substring(sha256Hex(probeDigest()),0,16)` only in tests/tools. Reuse the computed digest within a verdict. On mismatch return `rules changed: the probe now hashes to <new>; raise kernelVersion() and set rulesFingerprint() to it (D-224)` alongside the failed row. Keep loopVm pure.

Migrate these functions in the same test file. Remove stale imports, test descriptions and corresponding verdict rows whenever a whole test goes.

* `checkReplayIdentical:710` uses kindChart at 76. Keep both seed 7 and 11 direct two-leg runs, notes and equality at `replayVm:2857`. For the file proof drive a canonical defaultSetup game with legal legs selected by destination, collect its own actual keys with driveSettled at 100 and withNotes at 707. Compare decoded replay to that canonical direct run, including zero refusals and two legs. Never serialize kindChart. In `checkWatchChangesNothing:801`, playLines at 798 starts quietSetup. Compare the three InputRec lists directly, preserving the View and watch assertions.
* Keep the current no-u part of `checkNoHotRadiators:989`, remove header and old run at 993–996. Leave the separate project mechanics at 951 for M2. Delete header-only `checkLifeOffReplays:1656` and `checkBeaconsOffReplays:2057`, registrations 2065/2323/2729/2741. Keep the quiet observation in OR-17. Trim `checkHeaderUniverse:1338` to current pure round trip and mode validation.
* Remove header halves only in `checkShortLegsPhysics:1818` (1833–1835), `checkHopSpeeds:1855` (1886–1887), `checkDestRank:2621` (oldRun 2632 and 2658–2662). Preserve behavioural assertions. In `checkHoleReplays:2106` use canonSetup("hard") on both sides, since holeSetup at 2069 forces life false. Delete old hole-hard history. Use checked runFor for `checkChartFinds:2560` (2576/2586–2588) and `checkVoiceRecorded:2792` (2795) with canonical inputs, preserving live replies and state equality.
* Match successful runText values before checking bytes, pictures, inputs or cues in `checkPictureLateAdopt:2447`, `checkPictureReasons:2484`, `checkHolePicture:2519` and `checkMediaOffSameScreens:3031`. Two equal errors cannot pass.

**B checkpoint** `ailang check sim/loop/loop_test.ail` must expose the pending recording API. Keep the red log. No compatibility shim.

### C · checked recording API

Start from OR-17 red. Under `sim/loop/` change the following together.

* `types.ail:21 kernelVersion` becomes loop-kernel-0.2.0. Add rulesFingerprint beside it with a provisional 16-hex literal. Keep all 22 Setup fields at 135 and both constructors unchanged until G. Mark legacy header descriptions at 27–134 as historical. Keep types std-only.
* `record.ail:3–34,36–46,52` replace old comments and imports, reduce Run to seed, kernel, rules, setupId, universe, stars, inputs. Define `runFor(seed: int, setup: Setup, inputs: [Input]) -> Result[Run, string]`. Resolve setupFor at 66, reject unknown ids, overlay only universe and stars and require equality with the entire supplied Setup. Compare all remaining fields for diagnostics, including opening, difficulty, clock, test hook and every switch. Return `not a recordable setup: <setupId> differs from setupFor(<setupId>) in <field list>` on differences. Use the same error with setupId identified for unknown ids. S1 still needs standard for the Sol fixture until G.
* Delete legacyUniverse and legacyDestRank at 80/83. Private `headerOf:87` takes seed, kernel, rules, setupId, universe, stars. Always emit kind=header, seed, kernel, rules, setup, universe, stars in that order. `headerLine:105` returns Result[string,string] via runFor with empty inputs. `encodeRun:112` uses the Run's stored identity and unchanged inputLine at 107. No flag keys. Keep the diagnostic field list separate from wire keys. For example, append each mismatching name with a leading space and trim the joined text.
* In `decodeRun:135` parse kind/seed/kernel/setup first. Read missing rules as none. Refuse mismatches **before** requiring universe and stars or decoding inputs. Otherwise require both fields and retain decodeLines and existing session metadata handling. Export refusalOf and interpolate both recorded and current identifiers exactly as below. In `replayRunIn:177` retain the catalogue mismatch and unknown setup errors. Apply only universe and stars. Leave unrecorded replay/replayIn at 164/167 and replayDigest intact.
* `session.ail:16,581 runLines(s: Session) -> Result[[string], string]` must obtain its header via checked headerLine, hence runFor. Preserve inputs, pictures, cues, trailing notes and ordering on Ok. `runText:597 -> Result[string,string]` joins only Ok lines with the existing final newline. Propagate Err unchanged. Keep startIn at 86 and kernelAgrees at 589 as the existing independent agreement check. runSeed at 607 parses only the first line.

```text
recorded on <kernel> (rules <rules>); this build is <kernelVersion> (rules <rulesFingerprint>): the loop lab replays only runs from its own kernel (D-224). Its transcript (.md) still reads as played.
```

**C checkpoint** run `ailang check` separately on `sim/loop/{types,record,session,loop_test}.ail`. Require four rc 0 results. Run the focused OR-17 through OR-5 checks. Only the provisional pin should still be red. A single missing field comparison must fail the corresponding rejection or diagnostic.

### D · remaining consumers and first measured pin

First make `checkEmbeddedUnchanged` expect explicit embedded stars, which the parent omitted. In each migrated test a failed construction fails the assertion. Keep all current-rule facts and catalogue mismatch tests.

| File under sim/loop | Edit |
|---|---|
| `chart_test.ail:45` | `checkEmbeddedUnchanged:88` and `checkReplayOnCatalogue:102` require explicit stars. Migrate all five literals at 107,483,1393,1617,2479 including `checkRg8:469`, `checkCc13:1380`, `checkCc12:1603`, `checkEx11:2471`. Build via runFor on defaultSetup with the actual catalogue id and original inputs. Match Ok before using Run. Preserve cross-id negatives and direct digest equality. |
| `counsel_test.ail:12,212` | Strip the header assertions of checkCounselVersioned at 216–218. Keep the View and advice checks. |
| `hunt_test.ail:20,126` | checkHoleHuntReplays compares quiet unrecorded H1 replay with direct hunt and no refusals. Remove runOk and header clauses at 131–138. |
| `landing_test.ail:33,177` | checkContactVersioned retains state guards and direct replay, current W file proof via runFor and checked decode. Remove old file proof, headers and field reads at 181–205. |
| `society_test.ail:13,293` | checkVersioning loses s1/header/decLegacy scaffolding at 297–302 and dependent assertions. Keep scalar, faction and effectiveSigma facts. |
| `session_test.ail:12,33,73,83` | checkNoteInRun, checkAskLine, checkLiveVoice require Ok text before note, question, reply and replay comparisons. Keep played at 25 and sessionDemo at 67. |

In `sim/tools/loop_voices_check.ail:56 hear` unwrap both successful recordings at 62–64 before contains, equality and kernelAgrees. Fail explicitly on Err. Keep tallyRun at 90 and `loop_minds.ail:569 setupOrSol` unchanged.

In `mk/loop.mk:52–59` retain the strict replayVm check, delete only the legacy recipe 56–59, `sim/tools/loop_run_events.ail:16 main` (whole tool) and both `tests/fixtures/loop/legacy_dial_stapledon{.ndjson,_events.txt}`. Add phony `loop-rules-print` using LOOP_RUN at 5, bytecode and strict-bytecode, entry rulesProbe in loop_test. Pass SEED, SETUP, STARS, UNIVERSE as JSON. Print the computed prefix alone then the requested checked header. Fail on invalid setup. Never use the provisional header to refresh fixtures. Set the literal from line one and repeat until both lines agree. Keep this S1 pin for E.

**D gates** `make loop-rules-print SEED=7 SETUP=canon-standard STARS=embedded UNIVERSE=select` yields 16 lower-case hex and the matching header. `ailang check sim/tools/loop_voices_check.ail` and `ailang check sim/tools/loop_minds.ail` give no errors. Run `make loop-hunt-test`, `make loop-landing-test`, `make loop-society-test`, `make loop-replay-test` separately. Expect hunt-ok (15), landing-ok and 8/8, society-ok and cohorts-ok, replay-ok for both seeds. Controller adds chart and counsel. No legacy comparison.

### E · shell integration and S1 closure

Start with `ailang check sim/tools/loop_play.ail` red for removed imports/Run members or Result uses. In that file change the following.

* At 42/47, 584 recordStars, 595 recordUniverse and 604 withRecord remove fallbacks. Define `recordOf(runFile: string) -> Result[Run,string]` through decodeRun and `setupOfRun(r: Run) -> Result[Setup,string]` via setupFor plus universe/stars. Reject unknown recorded ids. Keep withUniverse at 593 for fresh play.
* `replay:936` reads only the NDJSON before recordOf. Pass validated setup into replayOn at 955. Defer keys at 939, runSeed at 940, catalogueFor at 945 and kernelAgrees at 962. `adopt:1054` validates before the no-lacking shortcut or side effects. Pass the decoded values into wantedOfRun at 1072. `step:1237` validates every existing record before keysFile at 1242 or catalogue selection. Only None takes the fresh path with embedded stars. Pass setup to stepOn at 1252. Keep resumeSession's caller-seed match, orphan-key guard, missing key recovery and transcript protection. S1 reports decode Err and exits 1. S2 specializes errors.
* `replayOn:961`, `rebuildFromRecord:1196/1204` and `resumeSession:1211/1222` require Ok text equal to the original. Preserve decode errors and existing mismatch semantics. `save:619` and `writeRun:1282` obtain Ok before writing **any** of the trio. Report Err and exit 1, using errorLine for step. Add IO to these writers, saveIfChanged at 627 and adoptLanded at 315. Callers voiceNow 135, pictureNowResolved 296, idleWait 525, nativeLoopP 718, onEvent 752, lineLoop 832 and playOn 900 already allow IO.
* **Refresh procedure for E and G.** After pinning, run the exact shell play recipe at `mk/loop-tui.mk:139` with tui_script.txt, date golden, setup standard in E or sol in G. Use A's canon recipe separately. Keep the generated files in scratch until all four stripped comparisons below pass against the originals. Compare scratch instead of the worktree first. Review line 3 and line 1 explicitly, then copy both generated pairs. For voices and views replace only line 1 with line two from loop-rules-print using seed 7, select, embedded and respectively the Sol id or canon-standard. Compare tails to S0. No .keys or .voices changes after A. The existing loop-tui-golden target at 126 checks pure demos and transcript, so explicitly compare the shell NDJSON as at 141 as well.

**E gates** repeat both tool checks from D. Run `make play-quick`, `make loop-tui-golden`, `make loop-canon-golden`. Expect 117 named checks (113 minus two plus six), loop-ok, counsel-ok, identical draw and screens, sessionDemo equal to transcript and both canon comparisons clean. Require every D gate on the integrated tree via controller reruns. Any drift beyond identity is a finding. Do not commit partial S1.

## S2 · F · refusal and diagnostics

**OR-8 play-replay refuses first.** Copy A's historical trio to `tests/fixtures/loop/old_kernel.{ndjson,keys,md}`. Keep this negative fixture off all success paths. Beside `mk/loop.mk:52` add phony `loop-rules-refusal`. Copy the trio into fresh scratch, invoke `env -u AI_LIVE $(LOOP_TUI_RUN) --entry replay --args-json '{"run":"<scratch>/old_kernel.ndjson","profile":"default","setup":"sol"}' sim/tools/loop_play.ail` directly. Capture stdout and stderr separately, preserve the child's rc before grep. S1 returns 1, parent returned 0. Require 3, exact `play-replay: <file>: <refusalOf>` on stderr including `replays only runs from its own kernel`, no MISMATCH on either stream and no replayed transcript. Repeat with NDJSON alone to catch premature keys access. Positive control for the negative grep is the refusal phrase. A current scratch game with a deliberately altered md must still report MISMATCH and exit 1. Never plant a mismatch against a tracked path.

Reuse `sim/tools/loop_play.ail:27` with `import std/io (print, println, eprintln, flush, readLineOpt, exit)`. Follow the two expressions at 947–948, calling `eprintln(message)` then `exit(3)` in the IO branch. At replay 936 exit(3) for recordOf Err. Leave genuine mismatch at 965–968 alone. At step 1237 print errorLine (1233) to stdout and exit 1. At adopt 1054 print the message to stderr and exit 1. Exercise both on scratch old data without .keys (StepArgs 1104, empty key, seed 7, sol, default, any false, adopt with scratch pictures). Assert files unchanged. At `sim/tools/loop_voices_check.ail:173 flatMapRuns` add IO and eprintln the path and refusal before skipping the rejected run at 175. Exercise corpus at 159 with seeds=1 and old plus current files. Expect refusal and continued coverage. A silent skip, reporting after agreement, missing early return or swapped status fails these checks. GNU make reports 2 for a failing recipe (V28). Only the direct child status is 3.

**Gates** `make loop-rules-refusal` returns 0 after validating its child. `make play-quick` stays at 117. Recheck `ailang check sim/tools/loop_voices_check.ail` after the effect change.

## S3 · G · five setup ids and final pin

1. **OR-6 setupIds first, OR-7 solIsDefault second.** In `sim/loop/loop_test.ail:2072,2667` add both tests and verdict rows. On S1 the old ids still resolve and defaultSetup has id standard. Require all five OR-17 successes, and None for standard, hole-standard, hole-gentle, hole-hard, canon-gentle and an unknown id. Iterate the negative list through setupFor(id) so AC-4 can distinguish tests from live calls. Require defaultSetup equal to the full setupFor("sol") value and its id equal to sol. These kill a restored alias, dropped id, renamed default or changed Sol parameter. Trim old-label assertions from checkHoleSetups at 2075–2079 and checkHoleOpening at 2097. Preserve clocks, distances and current difficulty text.
2. In `sim/loop/types.ail:27,123,130–134,161–162` document and name the Sol default. Remove legacyDifficultyKnown and legacyHoleSetup at 202–203. Simplify canonSetup 197 and holeSetupOf 206 to construct canon ids directly. Remove the corresponding imports and branches from `record.ail:36,66–72`. Leave difficulty standard intact. In `sim/tools/loop_play.ail:589 setupOf,854 play,860,863,911,1237 step` resolve blank fresh setup to canon-standard, explicitly reject other unknowns and list the five ids. Do not silently convert errors to defaultSetup. Recorded setup still wins.
3. Set Sol explicitly in `mk/loop-tui.mk:139` and update help at 35/83, `mk/loop-views.mk:44`, `mk/loop-agent.mk:48 loop_agent_args,60 step`, `mk/loop-pictures.mk:81`, `tools/loop_views_smoke.sh:27` and `ai/tools/loop_agent.ail:509 stepCheck` at 516. In `sim/loop/screens_test.ail:8,71–72 baseView` update the synthetic identity to current kernel and sol, leave destRank and screen bytes alone. Move the identity corrections in `sim/loop/CONTRACT.md:7,14–15,67,69,809,854` forward from S4 so AC-4 passes now.
4. **Re-pin before regenerating.** View encodes setup_id (`view.ail:222,612`), so OR-1 should fail with the S1 literal. Run D's print command, require a different prefix, replace only rulesFingerprint at `types.ail:21` beside kernelVersion, keep 0.2.0 and verify the printed header. Repeat E's full refresh. Sol md line 3 now says sol, canon md must equal S1, **both** golden NDJSON headers change, voices becomes sol and views keeps canon-standard. Do not touch the negative fixture.

**Gates** `ailang check ai/tools/loop_agent.ail` rc 0, `make play-quick` 119 named checks, both golden targets identical, `make loop-views-test` all three cases, `make loop-archive-leak` four replies and planted control caught. AC-3 and AC-4 below must return 0.

## S4 · H · guard and contract

**OR-9 first.** Create `tools/loop_rules_bump.sh --self-test` before implementing the guard. Use planted literal pairs through the real parser/comparison and a stubbed git command for unavailable history. With an always-pass stub require the first and fourth expectations to fail. Test changed fingerprint without a version bump (failure), both changed (success), neither changed (success), CI=true with both fetch attempts and no resolvable base (failure with the exact message below). Simulate CI locally without network or Git writes. These kill unconditional pass/fail, inverted comparison and a shallow-clone skip.

* Read both literals from `git show HEAD:sim/loop/types.ail` and the merge base of HEAD and origin/play/loop-lab. Require valid current literals. A readable pre-M1 base missing the fingerprint counts as both changed. An unreadable file or malformed literal cannot silently count as pre-M1. Only a local missing ref may print `skipped (no origin/play/loop-lab)` and pass. A missing merge base with an existing local ref is an error.
* In CI, on missing ref or base try `git fetch --no-tags --depth=200 origin play/loop-lab:refs/remotes/origin/play/loop-lab` and `git fetch --no-tags --deepen=200` then recompute. If unresolved print `loop-rules-bump: FAIL cannot find the base under CI` and fail. Keep fetches confined to the future CI script. The CI shard at `.github/workflows/ci.yml:86,90` uses shallow checkout. No workflow edit. On target-branch pushes HEAD may equal the base.
* In `mk/loop.mk:126,149` add phony loop-rules-bump as a prerequisite of both ci-loop and play-quick, running the script via sh. Run the four-case self-test separately alongside the guard. Test the actual HEAD comparison again after the controller commits. Only committed changes are visible to git show.
* In `sim/loop/CONTRACT.md:61,75–80,179–181,187–193,204–206,718` remove misleading claims of legacy replay. Keep the current mechanics. Finish the record section 804–856 including runFor and Result types, ordered example, refusals, session outputs, authoritative recovery and the unrecorded API. State that every outcome change increments n in loop-kernel-0.n.0 in the same commit, then requires a new probe pin and refresh of affected fixtures. Neither the probe nor the guard proves unvisited hunt, landing, counsel or real-sky outcomes. Add `changelogs/unreleased/2026-12-19-loop-one-rule-set.md` and new `design_docs/playtests/loop-lab/{mark,runs}/README.md` notices. Old games remain readable as transcripts and are refused by loop-kernel-0.2.0 and later under D-224. Keep archive contents intact.

**Gates** `sh tools/loop_rules_bump.sh --self-test` confirms four expected outcomes, `make loop-rules-bump` returns 0 against the pre-M1 base, `make loop-firewall` reports PASS with all 63 controls caught. Repeat the timed quick gate at committed HEAD.

## Controller reruns and M1 acceptance

All executable commands, including per-run repeats, are in `controller_post_slice` and `acceptance_commands` in the sprint JSON. Require rc 0 unless the checkpoint explicitly expects red. Reuse an identical integrated run for multiple acceptance rows. A sandbox denial cannot discharge a gate.

| After | Controller repeats |
|---|---|
| A | Canon golden, views and archive. Preserve S0 SHA and historical prefix. |
| B | Type-check loop_test, confirm the expected missing API and retain the working tree. |
| C | Check record, session and loop_test separately. Keep S1 open. |
| D | Print, chart, counsel, hunt, landing, society and replay. Keep S1 open. |
| E | Quick, replay, both goldens, views, archive, chart, hunt, counsel, landing, society, AC-3/5 and both tool checks. Commit S1 as one unit. |
| F | Direct refusal gate, quick, replay and voices tool check. |
| G | Quick, AI harness check, both goldens, views, archive, AC-3/4. |
| H | Recheck guard and self-test on committed HEAD, firewall, timed quick, refusal, all named suites above, replay, both goldens, views, archive and static checks. Follow the design's controller-only real chart smoke and D-218 nightly chart parity separately. No catalogue consolidation here. Record GitHub fast tier and independent cross-family evaluation before landing. |

AC-1/2 require OR-1/3/4/5/8/17. AC-3 compares Sol against F and canon against the S0 addition, ignoring exactly line 3 of md and line 1 of NDJSON. AC-4 additionally requires OR-6/7. AC-5 removes the obsolete fixture, tool and recipe. AC-6 requires OR-9. AC-8 is the firewall. AC-9 covers replay fixtures. AC-10 requires 62 chart tests, 15 hunt checks and counsel-ok. AC-13 stays at 45. AC-14 quotes the scoped diff and actual timed result versus V2 in the PR body. Run these from the root with bash or zsh.

```sh
# AC-3, all four diffs empty
bash -e -o pipefail -c 'f=tests/fixtures/loop; s0=$(git log -1 --diff-filter=A --format=%H 2b92cbb2..HEAD -- "$f/canon_golden.md"); test -n "$s0"; for name in tui canon; do ref=2b92cbb2; if [ "$name" = canon ]; then ref=$s0; fi; for ext in md ndjson; do n=3; if [ "$ext" = ndjson ]; then n=1; fi; p=$f/${name}_golden.$ext; git show "$ref:$p" | sed "${n}d" | diff - <(sed "${n}d" "$p"); done; done'
# AC-4, legacy matches absent with positive controls
( git grep -nE 'legacyHoleSetup|legacyDifficultyKnown|legacyUniverse|legacyDestRank|setupFor\("standard"\)|setup\\?":\\?"standard' -- sim mk tools; test $? = 1 ) && git grep -c 'canonSetup' -- sim/loop/types.ail && ( git grep -nE '"(life|beacons|no_hot_radiators|survey_rules|hop_speeds|chart_finds|dest_rank|sweep_cards|voyage_view|hole_hunt|counsel|society_rules|contact_rules)"' -- sim/loop/record.ail; test $? = 1 ) && git grep -q 'kv("kernel"' -- sim/loop/record.ail && ( git grep -n 'setup: "standard"' -- ai/tools/loop_agent.ail; test $? = 1 ) && git grep -q 'setup: "sol"' -- ai/tools/loop_agent.ail
# AC-5
test ! -e tests/fixtures/loop/legacy_dial_stapledon.ndjson && test ! -e tests/fixtures/loop/legacy_dial_stapledon_events.txt && test ! -e sim/tools/loop_run_events.ail && ( git grep -n legacy_dial -- mk sim; test $? = 1 ) && git grep -q tui_golden.ndjson -- mk
# AC-13
test "$(awk '/^export type GameState = \{/{f=1;next} f&&/^\}/{exit} f' sim/loop/state.ail | grep -cE '^[[:space:]]+[a-zA-Z]+:')" -eq 45
# AC-14, after the final controller commit
git diff --shortstat 2b92cbb2..HEAD -- sim mk tools
gate194 /usr/bin/time make play-quick
```

## Plan-time verification

Measured at design HEAD before any plan edits. The companion JSON records the commands and observations by row, with the independent gates shown separately. P14 uses zsh. P15 checks the prefix produced in P33. Scratch is disposable. V2 is the only cited quick run. P17 also confirms substring at loop_test.ail:66 and the two quick VM entries. No new target was assumed green.

| Row | Command or source inspection | Observed |
|---|---|---|
| P1 | Git status, HEAD, doc log, base, diff, version and skill inventory | Clean mission/stapledon-iter194-ll21, ahead 3. HEAD and last design commit 094ed375de6829c616903ca0d66958d96bad4a62. Merge base 2b92cbb2c36c4a31f16855173c1a8582725e56c1. Only the design changed. AILANG v1.0.0 32083c8. Design present, no tracked sprint-planner (cat of requested skill also returned No such file). |
| P2 | Make target loop with loop-firewall control, import and exit search | All four names rc 1, control loop-firewall rc 0 at mk/loop.mk:69. loop_play.ail:27 std/io exit and eprintln, :31 std/crypto (sha256Hex, sha256Bytes), :947-948 eprintln then exit(1). sim/ai.ail:19 imports sha256Hex alone. |
| P3 | Shell reader and writer grep | loop_play imports 42,47. catalogueFor 559, recordStars 584, setupOf 589, withUniverse 593, recordUniverse 595, withRecord 604. save 619, saveIfChanged 627. play 854/860/863/911. replay 936 reads keys 939 before seed 940 and catalogue 945, replayOn 955/957/961/962. adopt 1054, wantedOfRun 1072/1077/1082. rebuildFromRecord 1196/1204, resumeSession 1211/1222, step 1237/1243, stepOn 1252/1253, writeRun 1282. |
| P4 | Run text callers and voice entries | runLines called only by runText. runText callers in loop_test 805,2461-2471,2495,2540-2541,3035-3042, session_test 34/77/93-95, loop_play 621/961/1204/1222/1283 and loop_voices_check 62-64. hear 56, tallyRun 90, corpus 159, flatMapRuns 173 FS only. loop_minds setupOrSol 569. |
| P5 | Enclosing-function awk over types, session and all tests | types 21/135/161/162/197/202/203/206. loop_test check starts 710,801,989,1338,1656,1818,1855,2057,2106,2447,2484,2519,2560,2621,2792,3031. loopVm 2667, replayVm 2857. chart_test checks 88/102/469/1380/1603/2471, five literals 107/483/1393/1617/2479. counsel 212, hunt 126, landing 177, society 293. session_test 33/67/73/83. screens_test baseView 71-72. |
| P6 | AC-4/5/13 baseline searches and count | AC-4 found 27 legacy lines including CONTRACT 15 and 809. canonSetup control 2, flag literals 37. AC-5 legacy block mk/loop.mk:56 plus tool, positive tui_golden.ndjson in mk/loop-agent.mk:88, loop-tui.mk:141 and loop.mk:166. AC-13 45. |
| P7 | Setup, contract, fixture and README search | Agent mk 48/60, pictures 81, TUI 35/139, views 44, smoke 27. types comments 27/123/130-134. CONTRACT setupId 67 and record 806/809/814/824/825/837. Views has both sidecars and .voices cache. Dish changelog present, no tracked archive READMEs. |
| P8 | Record functions, session, View and save call sites | record imports 36-46, Run 52, setupFor 66, legacy helpers 80/83, headerOf 87, headerLine 105, encodeRun 112, decodeRun 135, replay 164, replayIn 167, replayRunIn 177, replayDigest 185. session import 16, startIn 86/92, runLines 581, kernelAgrees 589, runText 597, runSeed 607. View 222/612 emits kernel and setup_id. save calls 147/302/321/733/912/925. playOn 900, errorLine 1233, keys read 1242. |
| P9 | Checks, registrations, harness and legacy tool | loop_test line/verdict 1467/1469, playLines 798, legacy tests 1656/2057 and registrations 2065/2323/2729/2741, hole checks 2072/2087/2097. Record imports chart 45, counsel 12, hunt 20, landing 33, society 13. ai/tools/loop_agent.ail stepCheck 509 sends standard 516. loop_run_events main 16, legacy fixture pair present. |
| P10 | Make recipes and CI shard | loop.mk replay 52-59, ci-loop 126, quick 149-150, archive 178. TUI runner 27, defaults 45-46, play 83, replay 92/94, golden 126, script 135/139-146. Views 29/36/44/50. Agent 85/88. CI checkouts 31/90 and shard 86. Chart 21, landing 8, society 6. |
| P11 | Effects, contract references and golden identity | loop_play voiceNow 135, pictureNowResolved 296, adoptLanded 315, idleWait 525, nativeLoopP 718, onEvent 752 and lineLoop 832. session_test import 12, script 19, played 25. CONTRACT 7/15/67/75-80/179/187/204/718/806/837/852/854. Only tui_golden.md:3 and .ndjson:1 name the kernel in goldens. |
| P12 | Numbered fixtures and archives | Sol 11 inputs including noted y. Voices 5 inputs. Views first and second 3p on NDJSON lines 2/5 and keys lines 2/13. Pictures at 8/9. Sol first three steps 372/437/502, next heading 567. Both archives populated. Real chart starts canon. |
| P13 | Test helpers, Setup and StepArgs | loop_test imports 9/43/44/48, kindChart 76, quietSetup 78, driveSettled 100, twoLegIntents 705, withNotes 707. StepArgs 1104, idleWait already IO,FS. Setup 22 fields. CONTRACT 14/804. 33 test lines using headerLine. |
| P14 | Bounded module checks | All ten sim/loop modules and loop_play rc 0, No errors found. Existing terminal_ui TC_MATCH_005 warning on shell check. |
| P15 | Prefix comparison and check locations | First 565 transcript lines match prefix rc 0. Line 566 blank. tui_script lines 1-9 end s. loop_test replayIdentical 710/727, voice recorded 2792/2861, loopVm 2667, replayVm 2857, no rulesProbe or runFor yet. Clean branch. |
| P16 | Session shape, caller checks and scoped diff | Session InputRec 32 derives Eq. resumeSession checks caller seed and stored run bytes. Scope diff sim mk tools empty, full diff 1 file 324 insertions. 98 loopVm rows. |
| P17 | Verdict counts, header consumers, V2/V28 | 98 loopVm plus 15 counselVm. headerLine lines chart/counsel/hunt/landing/loop/society = 4/3/3/3/18/2. CONTRACT 69,179-181,187-193,204-206,718 mention old rules. Agent setup standard 516. record kernel key 88. V2 and V28 present. |
| P18 | V2 time make play-quick | rc 0, 437 s, play-quick: ok (113 named checks on the strict VM). No planner rerun. P1 shows identical code. |
| P19 | make loop-firewall | rc 0 PASS, 63 controls caught |
| P20 | make loop-tui-golden | rc 0 draw/screens identical, sessionDemo 191123 bytes matches transcript |
| P21 | make loop-archive-leak | rc 0 four replies in two runs, two refused, planted control caught |
| P22 | make loop-views-test | rc 2 UNINFORMATIVE UNDER SANDBOX. adoptOrphan and adoptAtStart ok. lateAdopt tmux socket Operation not permitted. Outside-sandbox retry rejected before launch (approval request failed). |
| P23 | make loop-landing-test | rc 0 landing-ok, 8/8 strict VM |
| P24 | make loop-society-test | rc 0 society-ok, cohorts-ok, strict VM |
| P25 | make loop-chart-test | rc 0 62/62 strict VM (2m48.705058208s test time) |
| P26 | make loop-counsel-test | rc 0 counsel-ok |
| P27 | make loop-replay-test | rc 0 replayIdentical ok replay-ok, old dial 62 events |
| P28 | make loop-hunt-test with log redirected | rc 0, 15 named checks on strict VM. Recipe hard-codes .godot/tmp so only the log directory was redirected in memory. |
| P29 | ailang check voices, minds and AI harness | Each rc 0, No errors found. |
| P30 | A plain canon command | rc 0, 743 md lines, 13 key lines, 7 NDJSON lines. Lalande [2] at transcript line 60. Inputs 1c 1p 1s y hs y. The UI key 2 is absent from kernel inputs. |
| P31 | A with 2p y 2 m q | rc 0. After 2p y 2, 61 Cygni A is [3] at transcript lines 325/361. |
| P32 | make views-adopt and loop-archive-leak on scratch copies | Scratch only, both rc 0. 1 adopted, 0 already, 0 not adopted. Request 1000002 key b85af35cf9987b5b picture 8976b7f3272ddb0a USD 0.039. Four replies, two refused, planted control caught. |
| P33 | A with nine-line Sol prefix | Play rc 0. Prefix keys/md/ndjson 15/565/4 lines. NDJSON cmp rc 0. 566-line md cmp rc 1 extra blank, corrected 565-line cmp rc 0 (P15). |
| P34 | Direct replay on prefix | rc 0 on parent, 15 keys, 12 screens and 3 inputs identical, kernel agrees. |

## Questions for the controller

* **P22 needs a host rerun.** The sandbox denied the tmux socket, then approval for an outside-sandbox rerun failed before launch. Both plain checks passed. Run the full gate on the unchanged base with tmux and repeat after A, E, G and H. No product failure was observed in the other base gates.
* P30 distinguishes the six recorded inputs from §3's seven explicit probe keys. This plan follows the literal design for the probe. Keep the distinction visible during review.
* Preserve the S0 commit for AC-3 and the A prefix for F. Checkpoints B–D cannot be landed independently.

## Out of scope

M2 folds kernel switches and old-rule behaviour checks while holding the M1 fingerprint fixed (OR-11–14 and AC-12). M3 changes destination ranking and View.destRank, consolidates measured catalogue ids and bumps to 0.3.0 (OR-15/16 and AC-11). AC-7 belongs to those later iterations. Leave current catalogue choices, Godot replays, GameState, packages, mechanics and archived games untouched.
