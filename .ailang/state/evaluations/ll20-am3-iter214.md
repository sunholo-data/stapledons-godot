# LL-20 AM3 evaluation (iteration 214, independent judge)

**Score 82/100. PASS** (70 to pass).
Head judged: `0acfcd633a2bb58f2efe7d2b9b0480f9f8ac2daf` (base `06358b04`).

`0acfcd63` adds only two header tokens in `voices_run.ndjson` and a changelog bullet on top of `f660591e`.
- Run on `f660591e`: play-quick, evidence-test, loop-temper-test, loop-chart-test, loop-firewall, and every mutation and probe on the `.ail` files.
- Run on an export of `0acfcd63`: loop-rules-refusal, loop-mind-test, loop-society-test, loop-canon-golden, loop-replay-test, loop-tui-test, evidence-d68, evidence-parity, the injected firewall leaks.

AILANG v1.0.0. Checkout tracked files unchanged.

## Acceptance criteria

| AC | Command | rc | Met |
|---|---|---|---|
| 1 | make evidence-test (33 tests) | 0 | yes |
| 2 | make play-quick (131 named checks; TW-5..TW-14 in loopVm) | 0 | yes, TW-6 weak |
| 3 | make loop-chart-test | 0 | yes |
| 4 | git grep hasBeacon( / beaconUniform( / beaconPrevalence( in sim | 1 (no match) | yes |
| 5 | make loop-firewall | 0 | yes |
| 6 | loop-rules-bump (inside play-quick); rulesPinned in loopVm | 0 | yes (loop-rules-print not run) |
| 7 | git diff --numstat on tests/fixtures/loop | 1 1 on each of four goldens | yes; voices_run is a fifth, header only |
| 8 | loop-tui-test, loop-canon-golden, loop-replay-test | 0, 0, 0 | yes |
| 9 | make loop-mind-test | 0 | yes |
| 10 | evidence-d68, evidence-parity | 0 | yes; lab-agree not run |
| 11 | loop-minds, loop-far-beacons | not run | controller |
| 12 | parity gates | not run | controller |
| 13 | loop-society-test, loop-mind-test; grep seedWorldBase | 0, 0, no match | partly: see finding 3 |
| extra | loop-temper-test | 0 | yes |
| extra | loop-rules-refusal, base then head | 2 then 0 | red on base, green on head |

## Mutations (temp copies)

| Mutation | Killed by | Result |
|---|---|---|
| Miss record carries the scaled S/N | evidence-test; TW-5, TW-5b | killed |
| Miss gate uses the scaled S/N | evidence-test; TW-5, TW-5b | killed |
| False-alarm draw skipped for hushed worlds | TW-5 | killed |
| Flux unscaled (TV) | evidence-test; TW-5b, TW-14 | killed |
| Beacon gate always true | TW-8 | killed |
| Darkness field set to 0 | TW-10 | killed |
| No end-of-life check in signalsAt | TW-12 | killed |
| Radio-only band passed full power | loop-chart-test RG-5, RG-5b | killed (not by play-quick) |
| signalsAt ignores darkness | none: evidence-test, loopVm, rulesPinned all green | **SURVIVED** |
| Leak aged from arrival time, not emission time | none: evidence-test, loopVm, rulesPinned all green | **SURVIVED** |
| Society HTech seeds at darkness 0 | loop society and web tests 34/34 | **SURVIVED** |
| Society HPreTech seeds at darkness 0 | 34/34 | **SURVIVED** |
| Web over-cap fallback gets darkness 0 | 34/34 | **SURVIVED** |
| oneFactionWorld seeds at darkness 0 | TW-15 | killed |
| Failing test appended to harm_test.ail | loop-temper-test rc 2 | gate goes red |
| Injected: signalsAt in step.ail; mind_truth import in counsel.ail and in evidence.ail | loop_firewall.sh (R16) | killed, 3 of 3 |

The two survivors in the radio rule were not run against loop-chart-test or loop-temper-test. From reading, neither pins them: the chart references call the same signalsAt.

## Findings, ranked

1. **Medium-high. Darkness in the radio rule is untested** (`sim/loop/truth.ail:578`). Replacing `tr.darknessDeltaPpm` with 0 leaves evidence-test, all 131 play-quick checks and the fingerprint green. Goal 3 (darkness offsets every mind) could regress unseen: seed 7 would beacon and hush as an ordinary universe. TW-10 checks only the stored field, and the named witnesses keep their outcomes. Fix: assert through `signalsAt` on a world whose outcome differs between -272,320 and 0.
2. **Medium-high. Emission-time ageing of the leak is untested** (`sim/evidence.ail:527`). `sig(t,time)` in place of `sig(t,tEm)` survives everything run. A hushed world 100 ly away would then fall quiet 100 years early. TW-4 has its two looks on the same side of 40.245 years under both readings. The design drill table assigns this to TW-8, which covers only the beacon path. Fix: a world at 100 ly whose emission age is below the hush and arrival age above it.
3. **Medium. Three of four darkness call sites in society are untested** (`sim/loop/society.ail:782`, `:791`, `sim/loop/world_web.ail:248`). TW-15 goes only through `oneFactionWorld`. Passing 0 in the HPreTech or HTech branch, or the web over-cap fallback, keeps 34/34 green, so AC-13's "one mind per world" is proved for the fallback only. Society is not wired into play yet. `:779` and `:1275` were not mutated.
4. **Low. TW-6 is thinner than the design says** (`sim/loop/loop_test.ail:1945`). It swaps the field and calls `observe` without taking a step, so it catches only a direct copy into the View, not darkness reaching the View through a look.
5. **Low. The radio-only full-power path is caught only by loop-chart-test**, not by play-quick.

## D-68 probes of my own

- Seed 7: 21,600 twin cases (3 hushed witnesses, 0.3 to 30 ly, 30 days to 100 years, 300 looks, with and without a held candidate). 1,338 differed, none without a detection on the hushed side.
- Through `stepKey`, twins planted in the far pool at 1 ly, keys a a a W a W W a: radio ledger identical. The one View difference was a `red_edge` chart signal and derived probabilities, which follows from my mindless twin having a different life state (imaging, not radio). Events were not compared separately.
- A first attempt that planted the twins in `truth.known` was vacuous (no records) and is not counted.
- No field, event or record found that shows mind, outcome, hush age, leak factor or darkness. Replay headers carry seed, kernel, rules, setup, universe and stars only.

## Other checks

- The four goldens: one header line each. `state.ail` untouched. `seedWorldBase` and the beacon coin flip: no match in sim. No version flag or legacy path seen.
- `CONTRACT.md` and the changelog match the behaviour read.
- CI: `ci-loop` now depends on loop-temper-test and loop-mind-test, which the "rest of ci-loop" shard runs. loop-temper-test goes red on a failing test. loop-mind-test uses a standard-library Python oracle; its red path was not drilled.

## Not verified

- Mutations of `tools/loop_firewall.sh` itself (dropping the new names, the beyond-clients loop, the evidence line): the harness denied the command and I did not retry. By reading, the three new controls exercise `r16` and `r16_import`, but no control covers the two new call sites (the loop over non-client modules and `r16_import sim/evidence.ail`), so deleting either would likely pass.
- loop-test, loop-parity, ci-loop, make test (forbidden); lab-agree, loop-minds, loop-far-beacons, loop-rules-print, the parity gates.
- The GitHub CI run itself.

## Round 2

**Score 93/100. PASS.** Head judged: `b1dd75debe9421dd308bd8f27a9e926f7ba47814`. This supersedes the round 1 score.

`git diff 0acfcd63..HEAD` touches four `_test.ail` files, `tools/loop_firewall.sh`, the changelog and the sprint JSON. No non-test file under `sim/`, no version, fingerprint or golden changed.

### Gates on the clean head

| Command | rc | Result |
|---|---|---|
| make play-quick | 0 | 132 named checks; slow here (about 15 min on a loaded host) |
| make loop-firewall | 0 | 111 controls caught |
| make evidence-test | 0 | 34/34 |
| make loop-society-test | 0 | society-ok, world-web-ok, cohorts-ok |

### Mutations (temp copies of the new head)

| Mutation | Result |
|---|---|
| signalsAt at darkness 0 | killed by TW-16 and TW-6 |
| Leak sig given `time` for tEm | killed by TW-19 |
| Society HTech at 0 | killed by TW-17 |
| Society HPreTech at 0 | killed by TW-17 |
| World-web over-cap fallback at 0 | killed by TW-18 |
| touchSociety over-cap branch at 0 | killed by TW-17 |
| Darkness into a step's event text | killed by TW-6 |
| Darkness into the ship's clock during a look | killed by TW-6 |
| scanAtRest record count or beliefs depend on darkness | survived TW-6; not a finding (the kernel does not read `scan.records`, and no View or event difference was produced in seed 7) |

Only TW-6, TW-16 and TW-8 were run for the darkness mutations in loop_test (a temporary export entry), not all of loopVm.

### Firewall coverage (by reading and planted leaks; the script was not mutated)

- `r16_sweep` holds the same module exemptions and the evidence.ail import check as before. The real run is `r16_sweep . || fail=1`, ahead of the `fail` test. Two new controls run the same function on a planted tree, and a `swept` check fails the script if the sweep over `.` did not run first. This closes the round 1 call-site gap for removal of either rule call or of the sweep.
- Planted leaks in copies, unmodified guard: signalsAt in step.ail, mind_truth import in counsel.ail and in evidence.ail, darknessDeltaPpm in a new module, witnessName in types.ail. All five refused (R16).

### Open (all low)

1. Dropping only `|| fail=1` after `r16_sweep .` would, from reading, go unnoticed: `swept` records that it ran, not that its result counted.
2. TW-6 takes one kind of step (key `a`). A darkness leak through another action would rest on the firewall's name rule.
3. Full-power leakage on the radio-only band is still caught only by loop-chart-test, not play-quick.
4. Round 1's unrun items stand: loop-minds, loop-far-beacons, lab-agree, the parity gates, the full loop suite and CI itself.
