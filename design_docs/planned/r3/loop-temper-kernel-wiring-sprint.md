# R3-LOOP-TEMPER-KERNEL-WIRING sprint · radio at emission

LL-20 AM3 · iteration 214 · planned · 2026-12-23 · [reviewed design](loop-temper-kernel-wiring.md) · [machine plan](../../../.ailang/state/sprints/sprint_R3-LOOP-TEMPER-KERNEL-WIRING.json)

## Corrections to the design

- `state.ail:108–164` has 46 GameState fields. The design counts 42. Add one field inside Truth. `mind_truth.ail:98` returns **integer ppm**. Convert to float and divide by 1,000,000.
- §6 misses `loop_test.ail:1481–1513`. The first lineage may have hushed by midlife. Exercise the same seed-3 reach check before hush. The chart also has two recursive look searches and an independent beacon positive at `chart_test.ail:1191`. Preserve it.
- TW-4 rounds 23.648 too far for its tolerance. Use TW-1's full value for both looks (`sim/evidence.ail:489`). The §7 ordinary miss rule applies to fresh looks. A held candidate uses its own integration. Fix the test target’s third uniform at 0.5 (`sim/evidence_test.ail:55,317–322`). Dropping `u2` must preserve the look key (`sim/evidence.ail:461–462`).
- AC-6 needs the version **before** the final hash. `view.ail:241,665` puts it in every digest. `loop_test.ail:839–845` prints a computed hash then a header with the stored pin. `tools/loop_rules_bump.sh:76–105` reads committed HEAD. `CONTRACT.md:7,799,815,866` still shows 0.2.0 or two probes. Its same-commit rule at 863–865 makes a squash merge the recommended way to land the four controller commits.
- AC-12 needs explicit society parity. `mk/loop-society.mk:19–33` has no aggregate edge. This checkout has no loop-nightly workflow. Do not infer a nightly pass. The separate CI gaps are in M3.

## Outcome and verification boundary

Branch `mission/stapledon-iter214-ll20-am3` → `play/loop-lab`. Base `06358b04`. Unqualified files are under `sim/loop/`. Use one effective mind for radio and society. No new Setup key, client field, reveal, timing cost to the player or choice. Preserve immediate controls, measured card data and the ship-time, Earth-time and mass trade. No AI or selection tuning. Keep D-7 and D-68. Leave belief calibration to OQ-TW1, measurement to AM4, selection to AM5 and persona runs to AM8. Use seed 9 for a View-only play review.

Keep campaign `sim/evidence.ail:175–182,270–297,385–386` and cruise 681–690 intact. Leave `step.ail:337,981,1064` on the same scan APIs. No new package. M1 uses the existing history and receiver pins (`sim/ailang.toml:56,59`). M2–M4 use local code.

## Delivery order and budget

| Order | Work | LOC | Executor acceptance |
|---|---|---:|---|
| M1 | Switch all radio callers together | 180 | Q J E P F C B |
| M2 after M1 | Fold society and web together | 50 | S M A |
| M3 after M2 | Prove TW checks, expand R16 and repair CI | 160 + 10 | Q E W T M G D V L |
| M4 after M3 | Pin the played rule and headers | 70 | Q U K R P H W |
| Total | Four serial milestones, one PR | 470 | Controller checks below |

Allow one working day. Reserve 20 minutes per Q and extra time for the M3 drills. The controller measured 593 s for Q on a busy host. Keep 0.3.0 and `a043fdc7059280cf` through M3 (design V7). No games distributed at interim tips. Each signature change and its callers form one compile unit. Finish the migration before checking the whole tree. Stop on any unexpected drift.

## Slices

### M1 · Radio and witnesses

1. **Red first.** At `loop_test.ail:1842,2884` write TW-13 as a named test and `loopVm` row. `newGame(9, defaultSetup())` must have a beacon candidate for `far:far:1:9:hz`. Require `stepKey` with `a` to succeed and confirm that world's beacon. The coin flip gives silence on base (V7). Capture both TW-1 `ledgerText` strings on unchanged `sim/evidence_test.ail:44–55,301–303` in scratch now. Use `tw-0`, 1 ly, look 1, no imaging, 30 days and 1,000 Julian years. Preserve them for M3.
2. Add `RadioTruth = {leak:float, beacon:bool}` by `sim/evidence.ail:429–431`. In `truth.ail:30–33,78–90,181–182,198–207` import it, `mind.outcomeName` and the AM2 functions. Store `darknessDeltaPpm = drawGalaxyDarknessPpm(seed,u.drawIndexN)`. Keep fallback 133 and `sim/universe.ail:366,393–405`. Near `truth.ail:566` export `ageMilliOf`, `signalsAt(tr)` and `witnessName(tr,stem,outcome)`. Clamp ages ≤0 to 0 and ≥1000 to 1000000 before truncating years ×1000. Return zero and false for no mind or outside `[techT,endT)`. Otherwise call `worldMindTruthOf(tr.universe.seed,t.world,tr.darknessDeltaPpm)` and pass `ageMilliOf(m.techT,tEm)` to `worldLeakFactorAtAge` and `worldBeaconActiveAtAge` (`mind_truth.ail:53,76,98,102`). Search `stem-k` for k = 0–4999 by outcome (`mind.ail:250`). Return empty on exhaustion. Require every result nonempty.
3. **Change the signatures together.** Prepend `sig: (Target,float) -> RadioTruth` everywhere below except `radioAtRest`, which takes `leak:float` first. No exported default or loop import in `sim/evidence.ail`.

| `sim/evidence.ail` definitions | Calls to change |
|---|---|
| `radioAtRest:469` | 519 passes the leak from `sig(t,tEm)` only for `e.tv` (507–508), else zero. Scale both hit inputs, detected S/N and flux at 476–477. Keep crossing, draws, held misses, false alarms and full TV gate/value at 461–475,480–495. |
| `observeTargetAtRest:503` | 382 in `lensRadio:381`, 526 in `observeAtRest:523`. `sim/evidence_test.ail:11,302` supplies a private `\t e. {leak:1.0,beacon:false}` for existing tests. |
| `beaconAimed:579`, `beaconTarget:586`, `beaconsAtRest:599` | 587 and 602 forward sig. At 582–584 require technology and policy at `seenAt(time,ship,t.pos)`. Keep geometry and visit draws. Delete 558,562–563 after migrating imports. Keep 560. Fix comments 302,544–546,557,561. |

4. `truth.ail:739,740,744,784` passes `signalsAt(tr)` to both rest looks, merged near/far builders and lens. Delete unused `scan` at 457–473, its `observeAtStop` import at 32 and stale note at 12. Drop `scan` imports from `step.ail:35` and `loop_test.ail:29`. Keep `Scan` at 166. Change `technologicalLineage` at 566–574 to (world,pos), uniforms [0.5,0.5,0.5].
5. `loop_test.ail:29,33–35` imports the new helpers. Drop `evHasBeacon` and `evBeaconPrevalence`. Keep `evBeaconHearChance`. At 1481–1513 set `heardNear` reception to `m.techT + 1.0 + 1.0` for the first look (one year old, 1 ly away). Retain the 30-day gap. Assert both within life. Keep the belief bounds and registration 2857. Replace `beaconBuilder(u2)` at 1797 with an id builder. Delete `beaconU` at 1799. Bind an actual beacon id for each truth at 1812 and 1828–1829. Pass it into `heardBeacons` at 1801,1831–1835. Replace all literal filters at 1804–1806,1816,1818,1821. Keep geometry, stares and confirmation at 1837–1842,2884. Replace 1830,1838 with named TW-7 now. Count `signalsAt` beacons among `tw-0` through `tw-1999`, seed 7, delta 0, age 1000, range 160–240.
6. `chart_test.ail:13–14,28` imports the helpers for 24 rest and five beacon calls. Prepend the policy from the indicated truth to each reference and actual call. Keep pools, positive counts and ordering independent.

| Truth | `observeAtRest` | `beaconsAtRest` | Helper plumbing |
|---|---|---|---|
| `trM2` | 587,588,593,594,643,644 | 645 | RG-5/5b |
| `rs1.scan.truth` | 708,709 | — | RG-6 |
| `nextTr` | 1063,1064,1066,1067 | — | CC-6 |
| `tr1` then `tr2b` | 1123 then 1102,1152,1153,1154 | 1158,1159 | Pass Truth to `findFiringLook` 1099,1104,1148 |
| `tr4` then seed-1 `tr1Look` | 2063,2065,2068,2070 then 2036,2084,2086 | — | Pass Truth to `findFalseCandLookEx` 2033,2038,2080 |
| `trB`, `tr` | — | 2575,2633 | DR-2, DR-1 |

7. `chart_test.ail:2506–2509,2514` drops 0.006 for DR-9. Use four distinct beacon ids from `witnessName(tr0,stem,"beacon")` with the original stems. Expect only the bound `wOk.world` after the membership filter. Pass a searched 2000 ly beacon id to `witnessMemoCc` 2545,2547,2564,2592. Bind a distinct 500 ly beacon at 2566. Reuse the far id at 2567. Replace literals at 2565,2577,2599,2606. Search separately in seed 34 pure and 7 select. Require the ordered pair in DR-2 and intact excluded memo in DR-3. Keep 335–338,2611–2613.
8. `sim/tools/loop_chart_probe.ail:38,53,77–80,109,251` replaces `hasBeacon`. Pass `tr0` through a filter lambda into `farBuilder`. Intersect the play window (`sim/cells.ail:52–53`) with the live interval. Sample the latest representable live time up to the inclusive high bound. Exclude `endT` itself. If it binds, bisect from a live lower bound until the midpoint equals an endpoint. Keep the lower value. Use `signalsAt(tr)` at 251. `sim/tools/loop_minds.ail:53,55,57,251,294,313,332,335` uses one Sol emission time `seenAt(0.0,origin(),t.pos)` for aim and active beacon count. Label it “from temperament”.

**Drill** Disable the beacon pass at `truth.ail:744`. TW-13 and the planted beacon check must fail. Run Q J E P F C B on the restored tree.

### M2 · Society fold (§3.1)

1. **Red first.** Add TW-15 by `society_test.ail:426,923,956` as a test and `societyVm` row. Require exactly one faction. Compare its five `traits` for seed 7, `tw-7`, against `seedAlienBase` at zero and `worldMindTruthOf(...).effectiveBase` at −272320. First exercise the old API. `society.ail:755–760` only gives raw trust, so the dark comparison fails. Then use both offsets explicitly.
2. Import `mindBaseWithDarkness` from `mind_truth.ail:59` at `society.ail:36` and `world_web.ail:15–23`. Insert `deltaPpm:int` immediately after seed in `oneFactionWorld:755`, `seedFactionSociety:784`, `touchSociety:1276` and `world_web.ail:addWebNode:238`. Keep registry/web first. Replace each raw draw with `mindBaseWithDarkness(seed,worldId,deltaPpm)`. Change all 36 calls together, including the alias and nested calls.

| File | Raw draw | `oneFactionWorld` | `seedFactionSociety` | `touchSociety` | `addWebNode` |
|---|---|---|---|---|---|
| `society.ail` | 756,788,791,800,1284 | 789,1285,1386 | 1287 | 1384 | — |
| `world_web.ail` | 246 | 247 | — | — | — |
| `society_test.ail` | 436 | 566 | 461,471,472,476,616 | 487 | — |
| `world_web_test.ail` | — | 51,233 | 49 | — | 74,75,76,109,139,140,141,192 twice,259 twice |
| `mind_test.ail` | 147 via alias | — | — | — | — |

3. Forward the real delta through all branches and both cap paths. Use zero only for existing fixtures and the cap probe 1384,1386. Future live callers pass `Truth.darknessDeltaPpm`. Keep Earth and faction offsets. Adjust imports `society_test.ail:26,34,41`, check `world_web_test.ail:11–12,27`. Drop alias `mind_test.ail:35`. At 144–147 compare zero-offset to raw, retaining 218,229–235. Remove `society.ail:453,521–531` last. Repair `mind_truth.ail:10,12–13,28,37` comments, including R16. Keep its domain and policy code.

**Drill** Force zero at 756. TW-15 dark must fail and neutral must hold. Run S M A after restore. S checks society, web and cohorts through VM entries (`mk/loop-society.mk:6–17`).

### M3 · Radio checks, firewall and CI

1. **Red first.** Write TW-5 at `loop_test.ail:1842`. On base, call the old rest API with the same pair. The technological twin gives a full-power detection at look 1 and the silent one misses. On M2 expect green. Get a fresh red from the R16 controls and missing T before repairing either. Retain TW-7/13 from M1.
2. `sim/evidence_test.ail:7–12,285–303,348,400–407` adds named tests and `checks()` entries. Use the actual seed-7 selected `signalsAt` in the new cases, via test-only imports. Reuse the private full-power callback for controls. Keep the two base strings as literals. Compare full records with `ledgerText` (`sim/evidence.ail:709–714`). Never use truncated record display. Use relative error ≤1e−9 for measured numbers unless exact.
3. `loop_test.ail:29,33–35,43,65,1842,2806–2812,2884` adds imports, named tests and matching verdict rows. Use the same ship, look number, uniform vector, position and integration on both sides. Edit nested mind dates by record update. R3 still bans `stateAt` and `worlds/history` even in loop tests (`tools/loop_firewall.sh:98,298–301`).

| Checks | Required witness |
|---|---|
| E TW-1–4 | 1 ly, 30 days, look 1. `tw-0` matches both base strings. Known post-hush `tw-7` misses at exactly 23.648128047370722 with zero value and no candidate. Unknown gives nothing. At 1000 years detect 33.56137600771 and 7.501586830573e−30 W/m². Onset −30, t=0 then 12 gives ages 29 and 41. Hold the candidate. Require “not seen again” at the first S/N. |
| E TW-9 | 200 ids × 1/100 ly × 30 days/1000 years. Use `tw-0` through `tw-199` aged 1000 years at emission, unknown and imaging off to exclude false alarms. Each real hit implies a full-power hit with identical draws. Require a strict loss. |
| Q TW-5/5b | Known `tw-7` at 1 ly, age 41.5, residual 12862 ppm vs same target with mind None. Compare encoded records and ordered candidate bytes (encode world, snr, seconds, beacon explicitly, `sim/evidence.ail:429`). Require 50 misses at TW-2's S/N on 1–50, no candidates. At 7776 require one false alarm at 10 and 7.799160665130e−28, one candidate. Carry each into 7777 for equal misses at 10 with no new candidate. At 1000 years look 1 require TW-3 vs miss 2609.343493057871 with no candidate. At the 30-day radar crossing 195204 require scaled radar S/N and flux vs full power. |
| Q TW-6–8 | Flip only darkness ±272320 on the same seed-7 state with no intervening look. Compare `encodeView(observe(...))` exactly. Retain TW-7. Pass `tw-340` through `beaconsAtRest` at 100 ly, onset −200, Sol in list. At −22 require silence and at −21 a QBeacon. |
| Q TW-10–13 | Seed 7 select/pure/dial:stapledon → indices 4/1/0 and offsets −272320/110494/−309702. Ages −1,0,0.5,999,10⁹ → 0,0,500,999000,1000000. Check no mind, before onset, onset, just before end, end and later. Outside life expect (0,false). Keep the seed-9 confirmation. |
| Q TW-14 | Put `tw-7` in `tr.known`. Call `truth.ail:778–788` `lensScan` at gain 10000 with `darkLensRate(darkLens(10.0))` (`chart_test.ail:1896`), 1 ly, 30 days. Require radio S/N 3041.622229. |

4. `tools/loop_firewall.sh:305–314,453–465` first add three scratch controls for `view.ail` calling `signalsAt`, `actions.ail` calling `witnessName` and `sim/evidence.ail` importing `mind_truth`. Exercise the exact R16 checks, avoiding accidental R2 matches. Refresh the two synthetic `scan` imports to `scanAtRest`. At 68–75,182–193,216,270,294–302,497 add `signalsAt|RadioTruth|witnessName` to the name rule. Factor out import-only checking for evidence. Keep client and types coverage. Apply full R16 to every `sim/loop/*.ail` except `truth`, `mind_truth`, `temper_exposure`, `harm`, `society`, `world_web` and `*_test`. Require 108 controls (105 + 3).
5. `Makefile:1646` already includes `mk/loop-mind.mk`. Extend its line 4 phony list and append after 15. One strict invocation must propagate failure.

```make
.PHONY: loop-mind-test loop-temper-test
loop-temper-test:
	@cd sim && env -u AI_LIVE $(LOOP_AILANG_CD) test --bytecode --strict-bytecode loop/reading_test.ail loop/harm_test.ail loop/salvation_paths_test.ail loop/society_screens_test.ail

ci-loop: loop-temper-test loop-mind-test
```

T runs 7 + 9 + 9 + 6 named tests (lines 345–351,326–334,272–280,181–186 respectively). Controller baseline is about 6 s combined. Q only type-checks these (`mk/loop.mk:212–215`). M adds two VM runs, a named test run and two Python invocations. `mk/loop.mk:189` accumulates prerequisites. `.github/workflows/ci.yml:76–106` runs the rest shard with `CI_SKIP_LOOP_TEST=1` on [ubuntu-latest](https://github.com/actions/runner-images#available-images). The [runner image includes Python 3](https://github.com/actions/runner-images/blob/main/images/ubuntu/Ubuntu2604-Readme.md). `tools/python-allowlist.txt:41` lists the oracle. `tools/alien_temperament_oracle.py:25–31` uses only the standard library. No install or workflow edit.

**Controller choice** Leave these targets out of AM3. Adding them to the same shard would cost four serial strict invocations and 40 check executions.

| Optional target | Additional work | Local single-file type check |
|---|---|---:|
| `loop-interject-test` | `mk/loop-interject.mk:6–11` runs eight checks including six bot runs of up to eight steps (`interject_test.ail:308–309,416–426`). | 4.36 s |
| `loop-world-card-test` | `mk/loop-world-card.mk:6–11` runs eleven checks twice via entry and named tests (`world_card_test.ail:473–497`). | 6.37 s |
| `loop-chat-test` | `mk/loop-chat.mk:7–12` runs ten checks once (`chat_test.ail:462–473`). | 3.96 s |

Counting world card twice gives about 21 s of type-check work at local rates, before game or SVG execution. CI elapsed cost is unmeasured. The controller can time each target separately with `/usr/bin/time -p make TARGET` before deciding.

**Drills** Run each row separately in a copy alongside Q E W T M G D V L on the clean tree. Respect the four-job limit. D V L protect the frozen campaign path.

| Change | Must fail |
|---|---|
| Force leak 1 in `signalsAt` | TW-2,4 |
| Write scaled miss S/N at 495 | TW-2,5 |
| Gate the miss on scaled TV at 495 | TW-2,5 |
| Pass reception time to the beacon policy | TW-8 |
| Ignore beacon build age | TW-8 |
| Leave detected flux unscaled | TW-3 |
| Zero the residual | TW-3,5b |
| Skip the false-alarm draw for hushed worlds | TW-5 at 7776 |
| Supply constant full power at `truth.ail:784` | TW-14 |
| Set the drawn field to zero | TW-10 |
| Put `s.truth.darknessDeltaPpm` into View seed at `view.ail:244` | TW-6 and W with R16 diagnostic |
| Disable the `signalsAt`, `witnessName` and evidence import checks individually | W rejects each uncaught control. Separately plant `RadioTruth` in actions and require an R16 failure. |
| Force a named test false in each of the four files separately | T must fail for each. Removing either CI prerequisite must fail G. |

### M4 · Third probe and replay boundary

1. **Red first.** Add a named test next to `loop_test.ail:772` to require the exact ordered digest of the two existing strings plus `playedDigest(replay(9,defaultSetup(),[input("a")]))`. Base 765 joins only two. Keep the OR-2 checks at 774–782,2812 on final View, events and refusals (`record.ail:145–153`). Keep this extra digest comparison out of `loopVm` to avoid replaying the games twice. Add a refusal of the actual 0.3.0 header to `loop_test.ail:793–797,2813`. It is still accepted at M3.
2. Append that third probe at `loop_test.ail:755–767`. Update 772. Leave the hash and comparison at 2808,2811,2913 intact. Compare `/usr/bin/time -p make loop-rules-print` before and after the probe against the design's 3 s budget. Set `types.ail:21` to `loop-kernel-0.4.0`. Run `make loop-rules-print`. Require the old pin to fail `rulesPinned`. Copy the first output line to `types.ail:24`. Reprint and require first line = header rules = literal, with version 0.4.0. No guessed hash.
3. Edit only `tests/fixtures/loop/canon_golden.md:3`, `tui_golden.md:3` (version), `canon_golden.ndjson:1`, `tui_golden.ndjson:1` (version and rules). `session.ail:93` and `record.ail:73–82` produce these. H must show exactly four 1/1 rows and only those token substitutions. Never regenerate bodies or update old refusal fixtures.
4. Update `CONTRACT.md:7,799,815,863–870` with version, examples, three probes and old-run refusal. Add R16 after 48. At 250–259 distinguish the full-power fresh miss from a candidate re-look. State the 5 hint floor and probabilistic search around 10 (`sim/evidence.ail:475`). At 263–272 cover temperament, build age and hush in emitted light. A detected residual is measured. The View hides its cause.

**Drill** Remove only the third replay from the joined digest while keeping 0.4.0 and the new literal. Require `rulesPinned BAD`. Restore and run Q U K R P H W. U includes W through `mk/loop-tui.mk:130,142`. Run the standalone W after U.

## Executor gates

AILANG prompt version loaded: v0.16.21. CLI v1.0.0, build `32083c8`. Use Bash at the checkout root. Abort on any pin mismatch.

```bash
export PATH=$PWD/runtime/bin:$PATH
unset CI LONG AI_LIVE LOOP_TEST_FLAGS
export AILANG=$PWD/runtime/bin/ailang
test "$(command -v ailang)" = "$AILANG" && ailang --version | grep -Fx 'AILANG v1.0.0' || exit 1
```

No git writes. The controller commits each milestone. No package publish, Godot, `make loop-test`, `loop-parity`, `ci-loop`, `make test` or `LONG=1`. The makefile snippet is for editing only.

Launch independent gates side by side, up to four at once. Run each detached under `nice -n 15` in its own process group. Give each a fresh log and rc file in scratch. Use relative, separate `SCRATCH` directories for make jobs. Q uses fixed paths. Start Q first as soon as its inputs are stable. Work on isolated drills and evidence while it runs. Never edit inputs under a running gate. Bound every wait. Poll at most 30 s at once. Allow 1200 s per make gate, 180 s per focused command. On expiry terminate the group, kill survivors after 5 s, record timeout and verify exit. Drain all children before returning. Nothing stays running at turn end.

Each line below is one job. Require zero and the intended verdict. B and A require grep status 1 internally. Record any sandbox block as **UNINFORMATIVE UNDER SANDBOX** for host rerun.

```bash
make play-quick  # Q
make loop-chart-test  # J
make evidence-test  # E
make loop-rules-bump loop-rules-print  # P
ailang check sim/tools/loop_chart_probe.ail  # F
ailang check sim/tools/loop_minds.ail  # C
rc=0; git grep -n -e 'hasBeacon(' -e 'beaconUniform(' -e 'beaconPrevalence(' -- sim || rc=$?; test "$rc" = 1  # B
make loop-society-test  # S
make loop-mind-test  # M
rc=0; git grep -n 'seedWorldBase' -- sim || rc=$?; test "$rc" = 1  # A
make loop-firewall  # W
make loop-temper-test  # T
grep -Fx 'ci-loop: loop-temper-test loop-mind-test' mk/loop-mind.mk  # G
make evidence-d68  # D
make evidence-parity  # V
make lab-agree  # L
make loop-tui-test  # U
make loop-canon-golden  # K
make loop-replay-test  # R
git diff --numstat 06358b04 -- tests/fixtures/loop && git diff -U0 06358b04 -- tests/fixtures/loop  # H
```

## Mutation evidence

Save a clean copy of each file before a drill. Prefer an isolated source copy. Require `cmp` status 1 after the edit, never 2. Run the focused check. Save its name, exact failure, elapsed time and rc. Restore from the saved copy even on error. Require `cmp` status 0 and rerun green. Never count a compiler error, stale output or timeout as a behavioural failure. Strengthen any surviving test. Repeat invalidated gates. Record the results with the milestone in the sprint JSON.

For a focused pure check use a scratch-only exported `twDrill(_: int) -> string` in the owning test module. Return the check name and verdict. Bind `file` to that module and `name` to the expected check. Run the following in the copy. For the probe use the same hash comparison as `loopVm`. For firewall and make drills use W, T or G directly.

```bash
out=$(ailang run --quiet --strict-bytecode --max-recursion-depth 1000000 --package-dir sim --entry twDrill --args-json 0 "$file") && printf '%s\n' "$out" && test "$out" = "$name ok"
```

## Controller and acceptance

After M4 commit repeat P and H. Require a real base comparison, no skip. AC-11 is `make loop-minds loop-far-beacons` on the host. Require the temperament label and 24 DR-12 rows. AC-12 belongs to the controller or scheduled CI only. Collect results for `make loop-parity` in CI (`mk/loop.mk:15,45`), plus `make loop-chart-parity` and `make loop-society-parity` on this revision. Require the core job and both loop shards, cross-family evaluation and one D-224 landing. Leave design relocation and parent status to landing.

## Plan-time verification

`git diff --name-only 06358b04 HEAD` showed only the design at `1c4dfa0d`. Checked signatures, aliases, recursive calls and test registrations with `git grep -nE` over tracked AILANG files and numbered source. Inspected Makefile, mk, workflow and guard bodies. All three optional single-file `ailang check` runs passed. Priority control was **UNINFORMATIVE UNDER SANDBOX** (`setpriority` denied). No make gates or mutations ran during planning. Design V7/V16 and controller times are prior evidence.
