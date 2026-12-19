# R3-LOOP-ONE-RULE-SET: one current rule set, a versioned header, and no replay of old games (OR-1..OR-17)

**Status:** M1 built (iteration 194, PR to `play/loop-lab`); M2 and M3 planned. Written by the mission loop in iteration 194 (2026-12-19) for charter row **LL-21**, "One current rule set: remove the compatibility flags".
**Release:** R3, loop lab (D-185: the `sim/loop/` kernel and its TUI). Branch `mission/stapledon-iter194-ll21` from `origin/play/loop-lab` `2b92cbb2` (the Wave-2 merge #563). The PR targets `play/loop-lab`.
**Priority:** P1. The charter says LL-21 comes next after LL-18. Every new rule today adds a `Setup` field, a header key and a test that pins the old behaviour. D-224 stops that.
**Implements:** ledger **D-224** (Mark, attended 2026-12-19: "we dont have to worry about keeping compatbility with old games … during development"), the **LL-21** row, **D-185/D-186** (text first; `make play-quick` is the play gate), **D-218** (per-PR loop checks run on the strict VM only), and CLAUDE.md gate 6 (determinism: the same seed and inputs give a byte-identical game).
**Depends on:** `2b92cbb2` (LL-18 and Wave-2 merged); AILANG v1.0.0 (`std/crypto.sha256Hex` agrees on the strict VM and the interpreter, V20). No package bump.
**Estimated LOC:** M1 (this iteration) adds about 270 lines and removes about 350 (about 620 changed), not counting re-recorded fixtures. M2 removes about 600 and adds about 60. M3 removes about 700 and changes about 250. In total LL-21 removes about 1,600 lines.

## Game vision alignment

Scored with the `game-vision-designer` rubric against `../stapledons-design/vision/core-pillars.md`. This is **kernel hygiene**: it adds no mechanic and changes no rule the current game plays. The scores are zero by design. **NEUTRAL** (net 0): go. The reason to do it is development speed (D-224), not player experience.

| Pillar | Relevance | Score | What the captain experiences |
|---|---|---:|---|
| Choices Are Final | 0 | 0 | No choice is added or removed. Universe mode, difficulty and the opening scenario stay. |
| The Game Doesn't Judge | 0 | 0 | Nothing is ranked differently in a current game (AC-3). |
| Time Has Emotional Weight | 0 | 0 | The clocks and their prices are unchanged. |
| The Ship Is Home | 0 | 0 | No ship mechanism changes. The `u` project was already off in every game since D-197. |
| Grounded Strangeness | 0 | 0 | No physics changes. |
| We Are Not Built For This | 0 | 0 | The crew rules are unchanged. |
| **Net** | | **0** | **Go: hygiene only.** |

**Gate 7 (decision quality).** No player choice changes. The check is AC-3: the canon game and the Sol game on seed 7 play byte for byte as before, except for the transcript's line 3 and the run file's header. *Informed (D-21)* and *no hidden truth (D-68)*: unchanged. The firewall (`tools/loop_firewall.sh`) must still pass, and no View field gains truth. *Incommensurable, situational, no dominant option*: unchanged, because the option set of every current game is unchanged. Nothing is tuned and no number becomes a target.

## Problem

All figures below were measured on `2b92cbb2` (Verification log V1–V31).

**1. The kernel version never moves.** `kernelVersion()` has returned `"loop-kernel-0.1.0"` since L0a (`1d07ec3d`, 2026-12-13), across 218 commits to `sim/loop/` (V3). Compatibility is instead carried by 13 version switches in `Setup` and the header. Each new rule adds a field, a header key, a "replays as played" branch and a test that pins the old behaviour. LL-18 changed the `reach-100pc-4` rule in place, so a `-4` run recorded before it can already replay differently, under the same version string (V4).

**2. Inventory of `Setup` (22 fields, `types.ail:135-158`).** The "current" column is the value `canonSetup("standard")` (the play default, `mk/loop-tui.mk:46` `SETUP ?= canon-$(DIFFICULTY)`) and `defaultSetup()` both hold (V5). "Fold" means the current value is substituted at every place `Setup` is read, and the other branch is deleted.

| Field | Current | Other values still reachable, and from where | Class | Decided by | Branches that die (file:line) |
|---|---|---|---|---|---|
| `setupId` | `canon-standard` | `standard`, `sol`, `hole-*`, `test-dilemma`, `canon-hard/-harshest` (`record.ail:66-72`) | **keep** (names the scenario) | D-224 "the start-up scenarios" | `standard` and `hole-*` ids (below) |
| `universe` | `select` | `pure`, `dial:<preset>` (`make play UNIVERSE=`) | **keep: player choice** | D-224 "universe mode select/pure/dial" | the legacy default `dial:stapledon` for a header without a universe (`record.ail:80`, `:144`) |
| `earthClockYears`, `endAge`, `maxCandidates` | 24,000 / 100 / 12 | tests vary them (`loop_test.ail:521-548`, `chart_test.ail:2369`) | **keep: scenario parameter and test hook** | derived from the setup id; not versions | none |
| `testDilemmaAt` | `None` | `test-dilemma` (`record.ail:69`) | **keep: test hook** | LL-21 row | none |
| `opening`, `difficulty` | `hole`, `standard` | `sol`, `""`; `hard`, `harshest` | **keep: player choice** | D-224 "difficulty, the start-up scenarios" | none (the legacy labels `gentle` and so on die with `hole-*`) |
| `stars` | set by `newGameIn` from the catalogue | `embedded`, `reach-100pc`, `-2`, `-3`, `-4` | **keep the field**; fold the ids (below) | LL-21 row | M3 |
| `life` | `true` | `false` on 47 test lines (`quietSetup`, `hunt_test.quiet`, `life: false`: loop 29, hunt 17, interject 1; V24) and in 5 measurement tools (`loop_holes.ail:229`, `loop_minds.ail:555`, `loop_sweep_real.ail:84`, `loop_sweep_learn.ail:57`, `loop_chart_probe.ail:211`) | **fold out of the header; keep as an unrecorded test hook** (OQ-1) | LL-21 row lists it; used today as "quiet crew", like `testDilemmaAt` | header key `life` (`record.ail:90`, `:147`); test `lifeOffReplays` |
| `beacons` | `true` | `false` only in `loop_test.ail:2058` (`beaconsOffReplays`) | **fold** | comment `types.ail:47-49` "A run recorded before them … replays without them" | `step.ail:263` passes `true`; `record.ail:91` |
| `hotRadiators` | `false` | `true` in `loop_test.ail:952` | **fold**: the `u` project goes | D-197 "if radiators are now essentially worthless, we remove"; `types.ail:50-55` | `actions.ail:540-546` (`buildActions`), `step.ail:885-900`, `screens.ail:721` |
| `surveyRules` | `2` | `0`, `1` in tests (`loop_test.ail:1820`, `:1909-1910`) | **fold** | `types.ail:56-63` "replays with the D-196 prices, as played" | `actions.ail:858`, `:860`, `:881`, `:1115`; `step.ail:225`, `:230` |
| `hopSpeeds` | `true` | `false` (`loop_test.ail:1857`) | **fold** | `types.ail:64-68` | `actions.ail:858`, `:860` |
| `chartFinds` | `true` | `false` (`loop_test.ail:2573`) | **fold** | `types.ail:69-72` | `actions.ail:1168` |
| `destRank` | `interest2` | `interest`, `kind` (39 `kindChart()`/`quietSetup()` sites in `loop_test.ail`, `hunt_test.ail:561`, `screens_test.ail:72`, `:991`) | **fold** (M3) | `types.ail:73-80` "the order every run recorded before it has" | `actions.ail:135-136`, `:210`; `view.ail:224`, `:275-276`, `:309`; `types.ail:297-314`, `:361-366`; `screens.ail:64`, `:1376`, `:2355`, `:2387`; `session.ail:90` |
| `sweepCards` | `true` | `false` (`loop_test.ail:1781`, `:1798`, `:1907`, `:1938`, `:2012`) | **fold** | `types.ail:81-87` | `step.ail:99`, `:204`, `:1080` and `sweepStepD196` `:1084-1114`; `actions.ail:1110`, `:1112`, `:1128` |
| `voyageView` | `true` | `false` (`loop_test.ail:1103`) | **fold** | `types.ail:88-96` | `view.ail:257`, `:308` |
| `holeHunt` | `true` | `false` (`hunt_test.ail:127`, `:137`) | **fold** | `types.ail:97-102` | `actions.ail:262`, `:1215`; `view.ail:379`, `:440` |
| `counselRules` | `1` | `0` (`counsel_test.ail:189`, `:214-217`) | **fold** | `types.ail:103-109` | `heed.ail:31`; `view.ail:168` |
| `societyRules` | `0` | never read by the kernel (V8) | **fold (delete)** | its own comment `types.ail:110-113` and `loop-world-minds.md:349` call it a version "the way `surveyRules` is"; D-224 "designs in flight drop their versioning steps" | `record.ail:101`, `:152`, `:180`; `loop_play.ail:609`, `:611`; `society.ail:41-47`, `:392-395` |
| `contactRules` | `1` | `0` (`landing_test.ail:179`) | **fold** | `types.ail:114-117`; `landing.ail:38-41` "Runs recorded before M2 … replay unchanged" | `landing.ail:136-137`, `:163-164`, `:383-384`; `step.ail:1534`, `:1593`, `:1625` |

Wave-2 added `societyRules` and `contactRules`, which the LL-21 row does not list. **Both are compatibility switches, not ruled gates.** Each one's comment describes old runs replaying (`types.ail:112-113`, `:116-117`), and neither appears among D-224's kept switches. `societyRules` is a dead switch: no kernel code reads `s.setup.societyRules` (V8). It is also inconsistent: `societyRulesNow()` is `1` (`society.ail:46`) while both setups hold `0` (`types.ail:179`, `:224`).

D-224 also keeps D-222's strike flag and the pace-of-life sweep variant. Neither exists in `Setup` yet (V9): they belong to the unbuilt `loop-alien-temperament.md` AM10 and §1.3. LL-21 has nothing to keep or fold for them.

**3. Header keys** (`record.ail:87-103` writes them; `:135-157` reads them, filling in a missing key with its legacy value):

| Key | Written when | Missing reads as | After LL-21 |
|---|---|---|---|
| `kind`, `seed`, `kernel`, `setup` | always | required | kept (`kernel` checked, see Design) |
| `universe` | ≠ `dial:stapledon` | `dial:stapledon` (`legacyUniverse`, `:80`) | always written; required |
| `life`, `beacons`, `hop_speeds`, `chart_finds`, `sweep_cards`, `voyage_view` | true | false | gone |
| `no_hot_radiators` | true | `hotRadiators` true | gone |
| `survey_rules`, `counsel`, `society_rules`, `contact_rules` | ≠ 0 | 0 | gone |
| `hole_hunt` | true (written `1`) | false | gone |
| `dest_rank` | ≠ `kind` | `kind` (`legacyDestRank`, `:83`) | gone |
| `stars` | ≠ `embedded` | `embedded` | always written; required |
| `rules` | (new) | none | new: the rules fingerprint |

Today's canon header (seed 7, embedded) is 311 bytes (V10): `{"kind":"header","seed":7,"kernel":"loop-kernel-0.1.0","setup":"canon-standard","universe":"select","life":true,"beacons":true,"no_hot_radiators":true,"survey_rules":2,"hop_speeds":true,"chart_finds":true,"dest_rank":"interest2","sweep_cards":true,"voyage_view":true,"hole_hunt":1,"counsel":1,"contact_rules":1}`.

**4. Setup ids** (`record.setupFor`, `record.ail:66-72`): `standard` (the Sol start, `defaultSetup()`), `sol` (the same start), `test-dilemma`, `canon-{standard,hard,harshest}`, and `hole-{gentle,standard,hard}` (`legacyHoleSetup`, the labels in use before D-195). `loop_play.setupOf` maps `""` to `standard` (`loop_play.ail:589`, `:860`). `make loop-tui-test` (`mk/loop-tui.mk:139`), `loop-views-test` (`mk/loop-views.mk:44`) and the agent harness (`mk/loop-agent.mk:48`) play `"setup":"standard"`.

**5. Catalogue ids** (`catalogue.ail:36-52`): `embedded`, `reach-100pc` (M1 rules), `-2` (M2), `-3` (M3) and `-4` (M4, the play default, `mk/loop-tui.mk:45`). `radioRules`, `cellsRules` and `planetsRules` branch on the id (`truth.ail:188-191`). 30 functions in `chart_test.ail` re-tag fixtures with `catalogueAs` or name an older id (V11). `make loop-real-chart` plays and replays four catalogue games, one per id (`mk/loop-chart.mk:48-90`). **`embedded` stays as the test catalogue.** It is not an older rule set for the measured sky. It is a different, 32-row sky that needs no files. Every pure test, both TUI goldens and the rules probe (below) run on it. Rules that need measured data (the radio gate, cells, planets) are off on it because the data is absent, not because of a version. `make play STARS=embedded` stays a fast developer start (OQ-3).

**6. Recorded runs that a gate replays** (V12–V14):

| File | Header | Replayed by | After LL-21 |
|---|---|---|---|
| `tests/fixtures/loop/tui_golden.ndjson` (+ `.md`) | `standard`, every flag | `loop-tui-test`, `loop-step-test`, `play-replay`; LOOP_VOICE_RUNS | re-recorded (`sol`) |
| `tests/fixtures/loop/legacy_dial_stapledon.ndjson` + `_events.txt` | `standard`, no universe | `loop-replay-test` (`mk/loop.mk:56-59`, `sim/tools/loop_run_events.ail`) | **deleted** with its block and tool: it tests compatibility only |
| `tests/fixtures/loop/voices_run.ndjson` | `standard`, universe and life only | `loop-archive-leak`, `loop-corpus` (`mk/loop.mk:166`) | re-recorded |
| `tests/fixtures/loop/views/20261216-105052-7.ndjson` | `canon-standard`, no `dest_rank` (it was played on the `kind` order) | `loop-views-test` (`views-adopt` replays it) | re-recorded **with its keys re-chosen** (Risk R2) |
| `design_docs/playtests/loop-lab/mark/20261214-115841-7.*` | `standard` | **no gate** (only cited at `loop-lab.md:909`) | stays as a transcript; README line |
| `design_docs/playtests/loop-lab/runs/*.ndjson`, `decisions-*.ndjson` | `standard` | `loop-agent-replay` (manual target) only | archives; refused with the message |

**7. GameState has 45 fields, not 42** (`state.ail:107-162`, V7). Wave-2's landing work added `meffKg`, `altitude` and `contact`. LL-21 adds no GameState field. `hotRadiatorsAt` becomes dead (always `None`) once M2 removes `u`. It is kept, per the row; removing it is OQ-2.

## Goals and non-goals

**Goals.** One rule set: every compatibility switch is folded into the current rule. The header names the kernel version and a rules fingerprint. A run from another kernel is refused with a plain message and is never replayed wrongly. Current games are byte-identical except for the version text. The legacy setup ids are gone, and so are the tests that pinned old behaviour. A cheap guard fails when the rules change without a version bump.

**Non-goals.** No rule changes for current games. The Godot game's replay goldens are not touched (D-224). The real choices stay: universe mode, difficulty, the Sol and canon scenarios. No GameState field is added or removed (OQ-2). Released-version compatibility is a policy for later (D-224, "once versions ship").

## Design

### 1. The Setup after LL-21

M2 and M3 end with 10 fields: `setupId`, `universe`, `earthClockYears`, `endAge`, `maxCandidates`, `testDilemmaAt`, `life`, `opening`, `difficulty`, `stars`. The comment block at `types.ail:24-134` shrinks to one line per field (about 95 lines become 20). `defaultSetup()` keeps its name to avoid editing 251 uses in 17 files under `sim/` (V6). Its `setupId` becomes `"sol"`, and its comment says: "the Sol start scenario; the tests' usual fixture". `holeSetupOf` loses its prefix argument (only `canon` is left).

### 2. The header

```
{"kind":"header","seed":7,"kernel":"loop-kernel-0.2.0","rules":"<16 hex>","setup":"canon-standard","universe":"select","stars":"embedded"}
```

The keys come in this fixed order, and every one is always written. `record.Run` becomes `{ seed, kernel, rules, setupId, universe, stars, inputs }`. `headerOf` has those six arguments. `encodeRun` writes them back unchanged, so `encodeRun(decodeRun(x)) == x` for every current file.

### 3. The rules fingerprint

- **What it is:** `types.rulesFingerprint() -> string`, a 16-hex literal committed beside `kernelVersion()` in `sim/loop/types.ail`. That module imports only std, so the firewall is unchanged. The kernel never computes it at play time, so it adds no cost at start-up.
- **What it pins:** the first 16 hex digits of `sha256Hex(probeDigest())`. `probeDigest()` lives in `loop_test.ail`. It is the newline join of two kernel replays on the embedded catalogue: (a) `defaultSetup()` (Sol), seed 7, with the kernel inputs of `tui_golden.ndjson`; (b) `canonSetup("standard")`, seed 7, with `["1c","1p","1s","y","2","hs","y"]` (the canon golden's inputs). For each replay it takes `encodeView(observe(final state))`, every event as `eventJson`, and every refusal. **It leaves out `show(state)`.** Removing a dead `Setup` or GameState field is a refactor, not a rule change, so it must not move the fingerprint. A View shape change does move it. The View carries `kernel` and `setup_id` (`view.ail:612`), so a version bump always moves it too. Inside M1, S1 pins it and S3 re-pins it (the Sol setup id changes), with the version staying `0.2.0`.
- **How it is computed:** purely, from `record.replay`, `view.encodeView` and `std/crypto.sha256Hex`. V20 shows that `sha256Hex` gives the same digits on the strict VM, on the interpreter and in `shasum`.
- **The check:** OR-1 `rulesPinned` in `loopVm` (so in `make play-quick`, and in `loop-parity` nightly). It compares the recomputed value with the literal. On failure it prints `rules changed: the probe now hashes to <new>; raise kernelVersion() and set rulesFingerprint() to it (D-224)`. `make loop-rules-print` prints `<new>` (the entry `rulesProbe` in `loop_test.ail`).
- **What it does not catch:** rules that neither probe game reaches, such as the hunt, landing, counsel picks and the measured sky. Their own named checks pin them. For such a change, the author still bumps the version by hand (§5). The fingerprint is a tripwire, not a proof.

### 4. The refusal

`record.decodeRun` is the one choke point. Every replay path goes through it: `replayRunIn`, `session.kernelAgrees`, `loop_play.rebuildFromRecord`, `loop_voices_check.tallyRun`, and `loop_run_events` until it is deleted. After it parses `kind`, `seed`, `kernel` and `setup`, a run whose `kernel` ≠ `kernelVersion()`, or whose `rules` ≠ `rulesFingerprint()` (missing counts as `none`), returns `Err(refusalOf(kernel, rules))`:

```
recorded on loop-kernel-0.1.0 (rules none); this build is loop-kernel-0.2.0 (rules 1a2b3c4d5e6f7a8b): the loop lab replays only runs from its own kernel (D-224). Its transcript (.md) still reads as played.
```

`loop_play.ail` loses its silent fallbacks. Today `recordStars` reads a decode error as `embedded` (`:586`), `recordUniverse` reads it as `dial:stapledon` (`:597`), and `withRecord` reads it as every legacy flag (`:611`). One `recordOf(runFile) -> Result[Run, string]` replaces all three. The entries `replay` (`:936`), `step` (`:1237`) and `adopt` (`:1054`) match on it **before** they read `.keys` or load a catalogue. On `Err`, `replay` prints `play-replay: <file>: <message>` to stderr and exits **3**. A replay mismatch still exits 1, so a direct caller can tell "refused" from "differs". `make` cannot pass the 3 through: a failing recipe makes GNU Make 3.81 exit 2 (V28). So `make play-replay` exits 2 on any failure and shows the refusal line from its log; only a direct `loop_play` run sees the 3 (OR-8). `step` prints `errorLine(message)` and exits 1. `adopt` prints the message and exits 1. `loop_voices_check` corpus (`:175`) prints the refusal instead of silently using `[]`.

`setupFor` then accepts exactly `sol`, `test-dilemma` and `canon-{standard,hard,harshest}`. Anything else is `None`, and `loop_play` names the valid ids. `setupOf("")` means `canon-standard` (the play default), not `standard`. `legacyHoleSetup`, `legacyDifficultyKnown`, `legacyUniverse` and `legacyDestRank` are deleted.

### 4a. Conflict surface: every reader of a run file, before and after M1 [Q194]

Every caller of `decodeRun`, `kernelAgrees`, `kernelVersion()` and `headerOf` outside tests (V26):

| Caller | On `Err` today | After M1 |
|---|---|---|
| `record.ail:87`, `:105`, `:113` (`headerOf`, `headerLine`, `encodeRun`) | not applicable | write the seven keys |
| `record.ail:177` `replayRunIn` | takes a decoded `Run` | unchanged, minus the flag overrides |
| `session.ail:589` `kernelAgrees` | `false` | **unchanged.** It checks replay *agreement*: the kernel's replay of the file ends at the session's View with no refusal (V27). It is not a version check. A refused run reads as "the kernel disagrees", which is true. Callers: `loop_play.ail:962` (`kernelSame` in `replay`, reached only after `recordOf` passed) and `loop_voices_check.ail:64` (a session's own fresh `runText`, never refused) |
| `session.ail:607` `runSeed` | `None` (parses line 1 only, no `decodeRun`) | unchanged; `replay` calls it after `recordOf` |
| `loop_play.ail:586` `recordStars` | silently `embedded` | deleted; `recordOf` |
| `loop_play.ail:597` `recordUniverse` | silently `dial:stapledon` | deleted |
| `loop_play.ail:606-611` `withRecord` | silently every legacy flag | becomes `setupOfRun(r: Run)`: `setupFor(r.setupId)` with `universe` and `stars` |
| `loop_play.ail:1197` `rebuildFromRecord` | `Err("the run record cannot be read (…)")` | unchanged; the text now carries the refusal; `step` meets `recordOf` first anyway |
| `loop_play.ail:936` `replay` | reads `.keys`, the catalogue, then `kernelAgrees` | `recordOf` **first**: a refused run prints the version message and exits 3 before `.keys`, `catalogueFor` or `kernelAgrees`. So the user sees the version line, not `MISMATCH (… kernel differs)` |
| `loop_run_events.ail:17` | prints, exit 1 | deleted with the legacy fixture (S1) |
| `loop_voices_check.ail:90` `tallyRun` | `Err` names the file | unchanged; its fixtures are current-kernel runs |
| `loop_voices_check.ail:175` corpus | silently `[]` | prints the refusal to stderr, then skips |
| `view.ail:222` (`View.kernel`) | not applicable | unchanged; this is why a bump moves the fingerprint (§3) |

The removed `Run` fields and the legacy helpers have these consumers (V30): `loop_play.ail:42` (imports `legacyUniverse`, `legacyDestRank`), `:597`, `:609`, `:611`; and, in tests, `chart_test` (`:94`, `:112`, and the `Run` literals at `:107`, `:483`, `:1393`, `:1617`, `:2479`), `counsel_test:217-218`, `hunt_test:131-132`, `landing_test:192-205`, `loop_test` (`:716`, `:995-996`, `:1341-1342`, `:1660`, `:1834-1835`, `:1887`, `:2061-2062`, `:2110-2111`, `:2576-2588`, `:2632`, `:2659-2662`, `:2795`) and `society_test:299-302`. A `Run` literal with `kernel: "loop-kernel-0.1.0"` is refused after S1, so every test `Run` comes from a new `record.runFor(seed, setup, inputs) -> Run` that fills in `kernelVersion()` and `rulesFingerprint()`. All of these change in **S1**, the commit that changes the type.

### 4b. Only canonical setups are recorded [C194]

Quorum round 2 (codex:gpt-6.3-astra, the reviewer's fix applied as written): once `life` leaves the header, a `life: false` setup recorded with `headerLine` would replay with `life: true`. "Require recording constructors to return `Result[Run, string]` and reject any Setup that differs from the canonical `setupFor(setupId)` after applying the recorded universe and catalogue. Keep quiet-crew simulations available through the unrecorded replay API."

- `record.runFor(seed, setup, inputs) -> Result[Run, string]` returns `Err("not a recordable setup: <setupId> differs from setupFor(<setupId>) in <field list>")` unless `setup == { setupFor(setup.setupId) | universe: setup.universe, stars: setup.stars }` (an unknown id is refused too). The five canonical ids pass.
- The recording constructors and their callers (V32): `headerLine` (`record.ail:105`; non-test caller `session.runLines`, `session.ail:582`; 33 test call sites) and the new `runFor`. Both go through the same check: `session.runLines` builds its header from `runFor`, so it too returns `Result` (or its caller handles the `Err`); the planner pins the exact signature. The shell's sessions take their setup from `setupFor` (`loop_play.ail`), so they pass.
- Quiet-crew and parameter-override games stay available through the unrecorded API (`replay(seed, setup, inputs)`, `replayDigest`, `newGame`), which takes the `Setup` itself, not a header. Tests that today `decodeRun(headerLine(seed, quiet()))` and replay the result (`hunt_test.ail:131-132`, `loop_test.ail:1660`) move to that API in S1, or are deleted where they pin an old rule (§7).

### 5. The bump rule from now on

- `kernelVersion()` is `loop-kernel-0.<n>.0`. LL-21 M1 sets `0.2.0`.
- Whoever changes a rule's outcome raises `n` by one in the same commit. In that commit they also set `rulesFingerprint()` to the value `make loop-rules-print` gives, and re-record the goldens that changed (`tui_golden.*`, `canon_golden.*`, `screens_golden.txt`, the voices and views fixtures). It does not add a `Setup` field or a header key (D-224).
- **Guard:** `tools/loop_rules_bump.sh` (`make loop-rules-bump`, about 1 s, shell plus `git show`) reads both literals at `HEAD` and at `git merge-base HEAD origin/play/loop-lab`. It fails when the fingerprint changed but the version did not. A base with no `rulesFingerprint()` (any commit before M1) counts as a change of both, and passes. CI clones are shallow: both jobs use `actions/checkout@v4` with no `fetch-depth` (`ci.yml:31`, `:90`), so the depth is 1 (V29). Under `CI=true`, when `origin/play/loop-lab` or the merge-base is missing, the guard runs `git fetch --no-tags --depth=200 origin play/loop-lab:refs/remotes/origin/play/loop-lab` and `git fetch --no-tags --deepen=200`. If it still cannot resolve a merge-base, it **fails closed**: `loop-rules-bump: FAIL cannot find the base under CI`. Only a local run without the ref prints `skipped (no origin/play/loop-lab)` and passes. (Setting `fetch-depth: 0` on the loop job would remove the fetch; that is a workflow edit and is left to the executor's judgement.) On a push to `play/loop-lab` itself, the merge-base is `HEAD`, so the guard compares a commit with itself; the PR has already run it. Its `--self-test` runs three planted pairs (fingerprint changed with no bump must fail; both changed passes; neither changed passes) and a fourth case, `CI=true` with no resolvable base, which must fail. It runs in `play-quick` and `ci-loop`. It cannot catch a rule change that the probe misses and nobody bumps. That limit is stated in CONTRACT.md.
- M2 must **not** move the fingerprint: folding changes no current outcome, and OR-1 proves it. M3 removes `View.destRank`, so the View changes and M3 bumps to `0.3.0`.

### 6. Determinism, the VM and the firewall

Nothing new reads a clock or a file. `rulesPinned` runs in `loopVm`, which is in LOOP_PARITY (strict VM = interpreter, nightly on GitHub, D-218). The firewall needs no new rule: `types.ail` gains two string literals, and `record.ail` compares strings. `make loop-firewall` must pass unchanged (AC-8).

### 7. Tests: which go, which move

**The rule:** a check (or the half of a check) that pins an **old** rule's behaviour is **deleted, not ported**. Examples: "with `hopSpeeds` false only Design is offered", "a header without X replays without X". A check that uses an old value **as a convenient fixture** moves to the current setup. Its expected values are re-derived from the current rules, never edited to match whatever the code now prints. `kindChart()` is the big case (M3): its 39 sites choose destinations by position, and under the interest order the positions change. They move to choosing by star name, the way `loop_test.ail:908-910` already does.

Named checks removed or trimmed, measured from the functions that set a legacy value (V15, V16):

| File | Deleted whole | Trimmed (current half kept) | Milestone |
|---|---|---|---|
| `loop_test.ail` (99 named checks in `loopVm`) | `lifeOffReplays`, `beaconsOffReplays`, `hotRadiators`, `noHotRadiators` (4) | `headerUniverse`, `holeSetups`, `holeOpening` (M1); `shortLegsPhysics`, `hopSpeeds`, `sweepNulls`, `sweepGeneral`, `captainCards`, `holeSurvey`, `voyageView`, `chartFinds` (M2); `destRank` and the 39 `kindChart`/`quietSetup` users (M3) | M1–M3 |
| `counsel_test.ail` (15) | `counselVersioned` (1) | `counselHeed` | M2 |
| `hunt_test.ail` (15) | `holeHuntReplays` (1) | `barCaptures` demo (`kind`) | M2, M3 |
| `landing_test.ail` (8) | `contactVersioned` (1) | none | M2 |
| `society_test.ail` (22) | the rule-version check at `:303-316` (1) | none | M2 |
| `screens_test.ail` (30 tests) | none | `baseView` (`destRank`), `checkPlansMinds` | M3 |
| `chart_test.ail` (62 tests) | checks of the M1–M3 catalogue rules: about 12 of the 30 functions in V11 | the other 18 move to the `-4` fixture; four `Run` literals (`:107`, `:483`, `:1393`, `:1617`) lose their flags in M1 | M1, M3 |

## Check rows (named checks; each with the mutation it kills)

| Id | Check (where) | Kills |
|---|---|---|
| OR-1 | `rulesPinned` (`loop_test` loopVm): the probe's sha256 prefix equals `rulesFingerprint()` | a rule change with no new fingerprint; a probe that skips a game; the digest built from `show(state)` (OR-2 catches that) |
| OR-2 | `fingerprintIgnoresRefactor`: the probe digest of `{defaultSetup() \| testDilemmaAt: None}` equals the plain one, and the digest text contains no `setup:` record dump | building the fingerprint from `show(state)` |
| OR-3 | `refusesOtherKernel`: `decodeRun` of a `loop-kernel-0.1.0` header returns `Err` whose text equals `refusalOf("loop-kernel-0.1.0","none")` and contains `replays only runs from its own kernel` | a version check removed; a message changed silently |
| OR-4 | `refusesOtherRules`: the right kernel with a wrong `rules` is refused, and a missing `rules` reads as `none` | checking the kernel only |
| OR-5 | `headerRoundTrip`: `encodeRun(decodeRun(h)) == h` for the canon, Sol and test-dilemma headers, which hold exactly the seven keys in order | a flag key left behind; key order drift |
| OR-6 | `setupIds`: `setupFor` accepts the five ids and returns `None` for `standard`, `hole-standard`, `hole-gentle`, `canon-gentle` | a legacy id kept |
| OR-7 | `solIsDefault`: `defaultSetup().setupId == "sol"` and it equals `setupFor("sol")` | the Sol start renamed back |
| OR-8 | `play-replay refuses` (`make loop-rules-refusal`): runs `$(LOOP_TUI_RUN) --entry replay` on `tests/fixtures/loop/old_kernel.ndjson` **directly**, not through `make play-replay` (V28), and asserts rc = 3 and that stderr contains `replays only runs from its own kernel` and no `MISMATCH` | the silent fallback (`loop_play.ail:611`) kept; the refusal checked after `kernelAgrees`; a wrong exit code |
| OR-9 | `loop-rules-bump --self-test`: three planted pairs, and `CI=true` with no base | a guard that never fails; a silent pass on a shallow CI clone |
| OR-10 | `canon golden` (`make loop-canon-golden`): the scripted canon game equals `canon_golden.{md,ndjson}` byte for byte | any change in a current game's outcome |
| OR-11 | `noLegacyBranches` (M2): `git grep` of the folded fields' readers is empty, paired with a positive control on `setup.opening` | a branch left on a folded field |
| OR-12 | `fingerprintStable` (M2): `rulesFingerprint()` at the M2 tip equals the M1 value | a fold that changed a current outcome |
| OR-13 | `sweepOnlyGeneral` (M2): the sweep step has no D-196 path; a card pauses the sweep (the old `sweepGeneral`, current half) | the D-196 sweep kept |
| OR-14 | `noBuildProject` (M2): `u` is not a legal key in any phase, and `buildActions` is gone | the radiator project kept |
| OR-15 | `oneOrder` (M3): the chart and the finds list use the banded interest order for every setup, and `View` has no `destRank` | `kind` or `interest` kept |
| OR-16 | `oneMeasuredId` (M3): `catalogueKnown` accepts `embedded` and `reach-100pc-4` only, and `STARS=reach-100pc-3` is refused with the list | an old catalogue id kept |
| OR-17 | `recordsCanonicalOnly` (loopVm): `runFor` refuses a `life: false` setup and a setup with an overridden `endAge`, naming the field; each of the five canonical setup ids round-trips (`runFor` → `encodeRun` → `decodeRun` → equal `Run`) | a recording constructor that accepts a non-canonical setup; a header that drops a behaviour-changing field silently |

## Acceptance criteria

Every row is a command. `F` is the parent `2b92cbb2`. `S0` is the M1 slice-0 commit that adds the canon golden recorded on the parent's kernel.

| # | Criterion | Command |
|---|---|---|
| AC-1 | The header has the version and fingerprint, and nothing else beyond the seven keys | `make play-quick` (OR-1, OR-5) |
| AC-2 | Another kernel or fingerprint is refused, with the exact message, in the kernel and in the shell | `make play-quick` (OR-3, OR-4); `make loop-rules-refusal` (OR-8) |
| AC-3 | **Current games are unchanged:** the Sol golden equals the parent's except line 3 of the transcript and line 1 of the run; the same holds for the canon golden against `S0` | `diff <(git show F:tests/fixtures/loop/tui_golden.md \| sed 3d) <(sed 3d tests/fixtures/loop/tui_golden.md)` and `diff <(git show F:tests/fixtures/loop/tui_golden.ndjson \| sed 1d) <(sed 1d tests/fixtures/loop/tui_golden.ndjson)` both exit 0; the same two with `S0` and `canon_golden.*`; `make loop-tui-golden`; `make loop-canon-golden` |
| AC-4 | Legacy setup ids are gone (OR-6, OR-7), with a positive control | `make play-quick`; `git grep -nE 'legacyHoleSetup\|legacyDifficultyKnown\|legacyUniverse\|legacyDestRank\|setupFor\("standard"\)\|setup\\?":\\?"standard' -- sim mk tools \| wc -l` = 0 (27 on the parent, V25), while `git grep -c 'canonSetup' -- sim/loop/types.ail` ≥ 1; and `git grep -cE '"(life\|beacons\|no_hot_radiators\|survey_rules\|hop_speeds\|chart_finds\|dest_rank\|sweep_cards\|voyage_view\|hole_hunt\|counsel\|society_rules\|contact_rules)"' -- sim/loop/record.ail` = 0 (37 on the parent) |
| AC-5 | No replay gate uses a legacy run | `test ! -e tests/fixtures/loop/legacy_dial_stapledon.ndjson && ! git grep -q legacy_dial -- mk sim && git grep -q tui_golden.ndjson -- mk` |
| AC-6 | The bump guard works, and fails closed under CI | `make loop-rules-bump`; `sh tools/loop_rules_bump.sh --self-test` (its fourth case: `CI=true` with no resolvable base must fail) |
| AC-7 | No reference to a removed field remains (M2, M3), with a positive control | with `F='surveyRules\|hopSpeeds\|chartFinds\|sweepCards\|voyageView\|holeHunt\|counselRules\|societyRules\|contactRules\|hotRadiators\|beacons'`: M2 `git grep -nP "\.($F)\b\|\b($F): " -- sim/loop sim/tools mk tools \| wc -l` = 0 (233 on the parent); M3 `git grep -nP '\.destRank\b\|\bdestRank: ' -- sim/loop sim/tools \| wc -l` = 0 (53 on the parent); positive control: `git grep -nP '\.testDilemmaAt\b\|\btestDilemmaAt: ' -- sim/loop \| wc -l` ≥ 1 (7 on the parent). Field reads and record fields only, because `hopSpeeds()` is also a function name (V25) |
| AC-8 | D-68 holds | `make loop-firewall` |
| AC-9 | Fixtures that replay a run still pass | `make loop-tui-test` parts run by the controller: `make loop-tui-golden`; `make loop-views-test`; `make loop-archive-leak` |
| AC-10 | Named-check gates stay green | `make loop-chart-test`, `make loop-hunt-test`, `make loop-counsel-test` |
| AC-11 | The real sky: the `-4` game replays, and its screens equal the parent's after line 3 (M3: the only catalogue game left) | `make loop-real-chart`; `make loop-chart-parity` |
| AC-12 | M2 changes no outcome | OR-12: `git show <M1 tip>:sim/loop/types.ail \| grep rulesFingerprint` equals the same line at the M2 tip, and `make play-quick` |
| AC-13 | GameState gains no field | `awk '/^export type GameState = \{/{f=1;next} f&&/^\}/{exit} f' sim/loop/state.ail \| grep -cE '^\s+[a-zA-Z]+:'` = 45 |
| AC-14 | Lines removed and play-quick time are reported | the PR body quotes `git diff --shortstat F..HEAD -- sim mk tools` and `/usr/bin/time make play-quick` (before: V2) |

## Sub-milestones

Each slice leaves `play/loop-lab` green. Slice gates are short because the executor runs behind a 10-minute silence watchdog. **Controller's list** (run after each milestone, not after each slice): `make loop-chart-test`, `make loop-hunt-test`, `make loop-counsel-test`, `make loop-tui-golden`, `make loop-views-test`, `make loop-archive-leak`, `make loop-real-chart`, `make loop-chart-parity`.

**M1 (this iteration): the versioned header and the setup ids.** About 620 changed lines, in five slices. S1 is larger than the usual 150 lines because a type change must move every consumer in the same commit. Most of its lines are deletions.

| Slice | Change | LOC | Gate |
|---|---|---:|---|
| S0 | On the parent's kernel, with no kernel change: (a) record `tests/fixtures/loop/canon_script.txt` and `canon_golden.{md,ndjson}` (plain mode, seed 7, `canon-standard`, embedded, keys `1c 1p 1s y 2 hs y q`) and add `make loop-canon-golden`, which plays it and `cmp`s both files; (b) give `voices_run.ndjson` the parent's `headerLine(7, defaultSetup())` (the current flags), keeping its inputs and recorded replies (D-7), and check that it still replays; (c) re-key the views run for the current destination order (R2). After S0 every committed run fixture plays the current rules, so later slices change only header lines. | +40 (+750 fixture) | `make loop-canon-golden` (about 90 s); `make loop-views-test`; `make loop-archive-leak` |
| S1 | **The atomic API change** (a type change moves all its consumers in one commit, V30). `types.ail`: `kernelVersion` `0.2.0`, `rulesFingerprint`. `record.ail`: the new `Run`, `runFor`, the seven-key header, `refusalOf`, the refusal in `decodeRun`, `replayRunIn` with universe and stars only; `legacyUniverse` and `legacyDestRank` deleted; the comment at `:3-33` cut. `loop_play.ail`: `recordOf` and `setupOfRun` replace `recordStars`/`recordUniverse`/`withRecord`; the import at `:42` is trimmed; `replay`, `step` and `adopt` call `recordOf` (plain messages; the exit-3 wording is S2). Every test consumer in §4a: header halves deleted (including the legacy header strings at `loop_test.ail:994`, `:1339-1340` and `society_test.ail:301`), and `Run` literals moved to `runFor`. Delete `legacy_dial_stapledon*`, `sim/tools/loop_run_events.ail` and `mk/loop.mk:56-59` (refused from here on). OR-1 to OR-5; `rulesProbe` and `make loop-rules-print` (prints the fingerprint and `headerLine` for `SEED`, `SETUP`, `STARS`, `UNIVERSE`). Regenerate: the tui golden by its scripted game (`loop-tui-test`'s play command, copying `golden-7.{md,ndjson}`), the canon golden by `loop-canon-golden`'s play, and line 1 of `voices_run.ndjson` and the views run from `make loop-rules-print`. That is legitimate because S1 changes no outcome, and OR-10 proves it. | ~330 | `make play-quick` (it type-checks every `sim/loop/*.ail`: the 13 test files and `sim/tools/loop_play.ail`, `mk/loop.mk:150`, V31; it runs `loop_test` and `counsel_test`); `ailang check` of `sim/tools/loop_voices_check.ail` and `sim/tools/loop_minds.ail` (not in play-quick's list); `make loop-hunt-test loop-landing-test loop-society-test`; `make loop-tui-golden loop-canon-golden` |
| S2 | Refusal diagnostics: `replay` calls `recordOf` before `.keys`, `runSeed`, `catalogueFor` and `kernelAgrees`, and exits 3 with `play-replay: <file>: <message>`; the wording for `step` and `adopt`; the corpus message (`loop_voices_check.ail:175`). `old_kernel.ndjson` (+ `.keys`, `.md`: the parent's tui golden, first three inputs) and `make loop-rules-refusal` (OR-8, direct invocation). | ~80 | `make loop-rules-refusal`; `make play-quick` |
| S3 | Setup ids: delete `standard`, `hole-*`, `legacyHoleSetup`, `legacyDifficultyKnown`; `defaultSetup().setupId` = `sol`; `"setup":"standard"` → `sol` in `mk/loop-tui.mk:139`, `mk/loop-views.mk:44`, `mk/loop-agent.mk:48`, `:60`, `mk/loop-pictures.mk:81`, `tools/loop_views_smoke.sh:27`; `play` help and error texts. OR-6, OR-7. **Then re-pin** `rulesFingerprint()` (the View's `setup_id` is in the probe) and regenerate **both** golden run headers after the re-pin: `tui_golden.{ndjson,md}` by the scripted game (line 1 and line 3), `canon_golden.ndjson` line 1 (its fingerprint changes, its setup id does not), and line 1 of `voices_run.ndjson` (`setup` becomes `sol`) and the views run. | ~90 | `make play-quick`; `make loop-tui-golden`; `make loop-canon-golden`; `make loop-views-test`; `make loop-archive-leak` |
| S4 | `tools/loop_rules_bump.sh` (+ `--self-test` with the CI case), `make loop-rules-bump` in `play-quick` and `ci-loop`. CONTRACT.md: the header section (`:806-830`), the setup-id row (`:67`), the bump rule; the changelog; README lines in `design_docs/playtests/loop-lab/mark/` and `runs/` ("transcripts; refused by loop-kernel-0.2.0 and later, D-224"). | ~80 | `make loop-rules-bump`; `sh tools/loop_rules_bump.sh --self-test`; `make loop-firewall` |

**M2 (next iteration): fold the kernel switches** (11 fields; `destRank` waits for M3). One slice per group, about 100–150 lines each, each gated by `make play-quick` plus the file's own test target. S1: `hotRadiators` (delete `u`, OR-14), `beacons`, `chartFinds`, `voyageView`. S2: `surveyRules` and `hopSpeeds` (delete the D-196 short-leg profile branch; `relearn` passes `true`; `learnAllWith` keeps its parameter for its test-only caller `learn`, V19). S3: `sweepCards` (delete `sweepStepD196`, OR-13; ageing cards always on; `loop-hunt-test`). S4: `holeHunt`, `counselRules`, `contactRules`, `societyRules` (`loop-counsel-test`; landing's three guards and their `contactRules` parameter; society's rule-version helpers). S5: the `Setup` type and its comment shrink, `life` becomes a documented test hook, CONTRACT.md. Every slice: OR-12 (the fingerprint does not move) and AC-3.

**M3 (after M2): one destination order and one measured catalogue.** M3a, `destRank` (OR-15): delete `interestBefore`/`kind`; `View.destRank` goes from the View and CONTRACT.md; port the 39 `kindChart` sites to choosing by name; re-record `screens_golden.txt`; bump to `0.3.0`. M3b, the catalogue ids (OR-16): `radioRules`/`cellsRules`/`planetsRules` become `isMeasured`; `catalogueAs` and `measuredId`/`radioId`/`cellsId` go; delete the M1–M3 sections of `loop-real-chart` and the `truth1`/`truth2`/`radiocheck`/`cellcheck` probes; move the chart checks to the `-4` fixture. M3 alone is about 900 lines and may need two iterations (M3a, M3b). Each half lands on its own.

## Risks and mitigations

| # | Risk | Mitigation |
|---|---|---|
| R1 | A fold changes a current game (a branch read a field the current setups do not hold at its "current" value) | AC-3 and OR-12 on every slice: the goldens past line 3 and the fingerprint must not move in M2 |
| R2 | The views fixture was played on the `kind` order (no `dest_rank` in its header): under the current order `3p` may reach another star, and `views-adopt` would not find request 1000002's conditions | S0, on the parent's kernel, finds Lalande 21185's current key (`observe(newGame(7, canonSetup("standard")))`), rewrites the inputs and `.keys`, and keeps the `.voices` folder; `make loop-views-test` is the slice gate. Later slices change only its line 1 |
| R3 | The `kindChart` port (M3) is larger than measured | M3 splits into M3a and M3b; each test chooses by star name, and the expected values come from the current rules |
| R4 | The probe misses a rule change and nobody bumps | stated limit (§3, §5); the hunt, counsel, landing and chart named checks pin those rules; a reviewer checks the bump |
| R5 | The bump guard passes silently on CI's shallow clone (depth 1, V29) | under `CI=true` it fetches the base and fails closed (§5, OR-9) |
| R6 | `play-quick` grows | the probe is two short embedded replays (the tui golden's 30-odd inputs and seven keys); measured in AC-14 |

## Open questions (informational where D-224 already rules)

| # | Question | Recommendation |
|---|---|---|
| OQ-1 | `life`: the row says fold it, but 47 test lines and 5 measurement tools use `life: false` as "quiet crew" | Fold it out of the header and the record (done in M1); keep it as an unrecorded test hook, like `testDilemmaAt`. Mark may overrule. Deleting it would re-pin those tests and change five findings |
| OQ-2 | GameState is 45 fields, not 42; `hotRadiatorsAt` is dead after M2 | Keep it in LL-21 (the row); delete it when the next field is needed |
| OQ-3 | Should `make play STARS=embedded` stay offered? | Keep, labelled "test sky (32 stars)": it starts in seconds |
| OQ-4 | Rename `reach-100pc-4` to `reach-100pc` once it is the only measured id? | No: the transcript's line 3 and the play default would change for no gain |
| OQ-5 | Rename `defaultSetup` to `solSetup`? | Not in LL-21 (251 uses); a separate mechanical commit if wanted |

## Deliverables

`sim/loop/{types,record,catalogue,truth,actions,step,view,screens,session,heed,landing,society}.ail`, the test files above, `sim/tools/loop_play.ail`, `loop_voices_check.ail`, `loop_minds.ail`, `loop_chart_probe.ail`; `tools/loop_rules_bump.sh`; `mk/loop.mk` (`loop-canon-golden`, `loop-rules-print`, `loop-rules-refusal`, `loop-rules-bump`), `loop-tui.mk`, `loop-views.mk`, `loop-agent.mk`, `loop-chart.mk`; re-recorded `tests/fixtures/loop/{tui_golden.md,tui_golden.ndjson,voices_run.ndjson,views/*,screens_golden.txt (M3)}`; new `canon_script.txt`, `canon_golden.{md,ndjson}`, `old_kernel.*`; deleted `legacy_dial_stapledon*` and `sim/tools/loop_run_events.ail`; `sim/loop/CONTRACT.md` (header, Setup table, bump rule); the changelog entry; README lines in `design_docs/playtests/loop-lab/{mark,runs}/`; the PR body with the lines removed and the play-quick times (AC-14).

## Verification log

Host: 16 cores, load 5–7 during the measurements. `A` is the pinned runtime `…/stapledons-godot/runtime/bin/ailang` (this clone has no `runtime/bin`).

| # | Claim | Command | Observed |
|---|---|---|---|
| V1 | Base and runtime | `git log --oneline -1`; `ailang --version` | `2b92cbb2 Merge pull request #563`; `AILANG v1.0.0`, commit `32083c8` |
| V2 | play-quick before | `time make play-quick` (bounded, loaded host) | `play-quick: ok (113 named checks on the strict VM)`, 437 s wall (type check about 60 s, loopVm plus counselVm the rest; load 5–7) |
| V3 | The version never moved | `git log -S'loop-kernel-0.1.0' -- sim/loop/types.ail`; `git log --oneline 2b92cbb2 -- sim/loop/ \| wc -l` | only `1d07ec3d 2026-12-13 loop(L0a)`; 218 |
| V4 | LL-18 replaced the `-4` rule with no version change | `sed -n 296,303p sim/loop/CONTRACT.md`; `sed -n 21p sim/loop/types.ail` | ":301 … a replacement under D-224, not a version"; `"loop-kernel-0.1.0"` |
| V5 | Setup fields and the current values | `sed -n 135,184p;206,229p sim/loop/types.ail` | 22 fields; both constructors: `life true, beacons true, hotRadiators false, surveyRules 2, hopSpeeds true, chartFinds true, destRank "interest2", sweepCards true, voyageView true, holeHunt true, counselRules 1, societyRules 0, contactRules 1` |
| V6 | `defaultSetup` usage | `git grep -ow defaultSetup -- sim \| wc -l`; `git grep -lw defaultSetup -- sim \| wc -l` | 251 uses in 17 files (the brief said 240 in 17) |
| V7 | GameState field count | the AC-13 `awk` command | 45 (`seed … contact`, `state.ail:107`) |
| V8 | `societyRules` is never read by the kernel | `git grep -nP 'setup\)?\.societyRules\b' -- 'sim/**/*.ail' \| grep -v _test`; control: the same for `contactRules` | `record.ail:105` only; control: `actions.ail:1269,1281`, `step.ail:1475,1491,1534,1593,1625` |
| V9 | No strike flag or pace-of-life field in Setup | `sed -n 135,158p sim/loop/types.ail \| grep -ci 'strike\|pace'`; control `grep -c contactRules` on the same range | 0; 1 |
| V10 | Today's canon header | `printf '1c\n1p\n1s\ny\n2\nhs\ny\nq\n' \| $A run … --entry play --args-json '{"seed":7,…,"setup":"canon-standard",…,"stars":"embedded"}' sim/tools/loop_play.ail`; `head -1 canon-7.ndjson`; `head -1 … \| tr -d "\\n" \| wc -c` | the line quoted in Problem §3, 311 bytes; transcript 743 lines, line 3 `loop-kernel-0.1.0 · setup canon-standard · …`; `grep -c loop-kernel` = 1; 90 s |
| V11 | Chart checks that name an old catalogue id | an awk over `chart_test.ail` function bodies matching `catalogueAs\|measuredId()\|radioId()\|cellsId()` | 30 functions (`checkRg5` … `checkDr13`) |
| V12 | The only gate replaying a legacy run | `grep -n legacy mk/loop.mk` | `:56-59` `legacy_dial_stapledon`, via `loop_run_events.ail` |
| V13 | Mark's run is replayed by no gate | `git grep -n '20261214-115841\|playtests/loop-lab/mark' -- ':!design_docs/playtests'`; control: `git grep -n 20261216-105052 -- mk` | `loop-lab.md:909` only; control `mk/loop-views.mk:15,26` |
| V14 | Fixture headers | `head -1` of `tui_golden.ndjson`, `voices_run.ndjson`, `views/20261216-105052-7.ndjson`, `legacy_dial_stapledon.ndjson` | `standard` with every flag; `standard`, universe and life; `canon-standard` with universe, life, beacons and no_hot_radiators only; `standard` with no universe |
| V15 | Checks that set a legacy value | `grep -nP '<legacy values>' sim/loop/*_test.ail`, each line mapped to its enclosing function | loop 37 lines, chart 6, hunt 6, counsel 4, screens 2, interject 1, landing 1; functions listed in §7 |
| V16 | Named-check counts | `grep -cE '^\s+\("[A-Za-z0-9]+", '` and `grep -c '^test "'` per file | loop 99/96, counsel 15/15, hunt 15/0, chart 9/62, landing 8/8, screens 2/30, society 22/22 |
| V17 | `kindChart`/`quietSetup` sites | `grep -c 'kindChart()\|quietSetup()' sim/loop/loop_test.ail` | 39 |
| V18 | The shell's silent fallbacks | `sed -n 584,613p sim/tools/loop_play.ail` | `:586` `Err(_) => embeddedId()`; `:597` `Err(_) => legacyUniverse()`; `:611` `Err(_) => { s \| universe: legacyUniverse(), life: false, …, contactRules: 0 }` |
| V19 | `learnAllWith`'s parameter has a non-Setup caller | `sed -n 515,519p sim/loop/knowledge.ail`; `git grep -nP '\blearn\(' -- 'sim/loop/*.ail' \| grep -v '_test\|func learn'` | `learnAll = learnAllWith(…, false)`; `learn` has no non-test caller (empty; control: `:379` defines it) |
| V20 | `sha256Hex` agrees across engines | `/tmp/i194probe/p.ail`: `substring(sha256Hex("loop-kernel-0.2.0"),0,16)` with `--strict-bytecode`, on the interpreter, and `shasum -a 256` | `248eb241cdf252f0` three times |
| V21 | `scanAtRest`'s beacons parameter has other callers | `git grep -n 'scanAtRest(' -- 'sim/**/*.ail' \| grep -oE ', (true\|false\|s\.setup\.beacons)\)' \| sort \| uniq -c` | 23 `true`, 6 `false`, 5 `s.setup.beacons` (fold at the 5 Setup reads only) |
| V22 | The firewall does not name Setup flags | `grep -ci 'setup\|hotRad\|surveyRules' tools/loop_firewall.sh` (control: `wc -l` = 332) | 0 |
| V23 | Play default | `grep -n '^STARS ?=\|^SETUP ?=' mk/loop-tui.mk` (`:45`, `:46`) | `STARS ?= reach-100pc-4`; `SETUP ?= canon-$(DIFFICULTY)` |
| V24 | `life: false` as quiet crew | `git grep -c "quiet()\|life: false\|quietSetup()" -- 'sim/loop/*_test.ail'` | hunt 17, interject 1, loop 29 |
| V25 | Positive controls for AC-4 and AC-7 on the parent | the AC-4 and AC-7 commands run on `2b92cbb2` | AC-4 ids: 27 lines (`mk/loop-agent.mk:48,60`, `mk/loop-pictures.mk:81`, `mk/loop-tui.mk:139`, `mk/loop-views.mk:44`, `CONTRACT.md:809`, `loop_test.ail:994,1339,1340`, `society_test.ail:301`, `tools/loop_views_smoke.sh:27`, …); record.ail header keys 37; M2 fields 233; `destRank` 53; `testDilemmaAt` 7 |
| V26 | Every non-test reader of a run file or the version | `git grep -nE 'decodeRun\|kernelAgrees\|kernelVersion\(\)\|headerOf\(' -- sim tools mk \| grep -v _test.ail` | `record.ail:87,105,113,135`; `session.ail:16,92,589`; `loop_play.ail:42,47,586,597,606,962,1197`; `loop_run_events.ail:8,17`; `loop_voices_check.ail:26,30,64,90,175`; `view.ail:222`; `types.ail:21`; CONTRACT.md text lines (controller's run: the same set) |
| V27 | `kernelAgrees` is an agreement check, and its callers | `sed -n 587,595p sim/loop/session.ail`; `grep -n kernelAgrees sim/tools/*.ail` | `match decodeRun(runFile) { Err(_) => false, Ok(r) => match replayRunIn(r, s.stars) { Err(_) => false, Ok(rp) => encodeView(observe(rp.state)) == encodeView(s.v) && length(rp.refusals) == 0 } }`; `loop_play.ail:962` (`let kernelSame = kernelAgrees(s, runFile)`), `loop_voices_check.ail:64` (`kernelAgrees(s1, runText(s1))`) |
| V28 | `make` does not pass exit 3 through | `/tmp/i194-mk/Makefile` with recipe `@sh -c "exit 3"`: `make x; echo $?`; control `sh -c 'exit 3'; echo $?` | `make: *** [x] Error 3`, rc 2 (GNU Make 3.81); control rc 3 (the controller measured the same) |
| V29 | CI's checkout is shallow | `grep -n 'fetch-depth\|actions/checkout' .github/workflows/*.yml`; `sed -n 85,90p .github/workflows/ci.yml` | `ci.yml:31` and `:90` `uses: actions/checkout@v4` with no `with:` (depth 1); only `release.yml:88` has `fetch-depth: 0`; the loop shard runs `ci-loop CI_SKIP_LOOP_TEST=1` (`:86`) |
| V30 | Consumers of the removed `Run` fields and legacy helpers | `grep -nE 'r\.(life\|beacons\|hotRadiators\|surveyRules\|hopSpeeds\|chartFinds\|destRank\|sweepCards\|voyageView\|holeHunt\|counselRules\|societyRules\|contactRules)\|legacyUniverse\|legacyDestRank' sim/tools/*.ail`; `grep -nE 'decodeRun\|kernel: "loop-kernel' sim/loop/*_test.ail`; `git grep -nE 'kernel: \|legacyHoleSetup\|setupFor\(' -- sim/tools` | tools: `loop_play.ail:42,597,609,611` (control: `lab_probe.ail:59` `pr.life` fires); tests: the lines listed in §4a, plus the `Run` literals with `kernel: "loop-kernel-0.1.0"` (chart 5, loop 4); other tools: only `loop_minds.ail:569` `setupFor(id)` (default `sol`, kept) |
| V31 | What play-quick type-checks | `sed -n 150p mk/loop.mk` | `ls sim/loop/*.ail sim/tools/loop_play.ail \| xargs -P 6 -n 1 $(AILANG) check`: every kernel and test module, and one tool |
| V32 | Every recording constructor and its callers | `git grep -nE 'headerLine\(' -- sim tools \| grep -v _test.ail`; `git grep -cE 'headerLine\(' -- 'sim/loop/*_test.ail'`; `grep -n 'runLines' -A2 sim/loop/session.ail` (controller, round 2) | `record.ail:105` (definition), `session.ail:582` (`runLines`) only outside tests; 33 test call sites; `startIn` (`session.ail:86-87`) sets only `stars` on the setup it is given |

## Quorum verification log

| Round | Date | Reviewers (verdict) | Objection | Fix, and where it landed |
|---|---|---|---|---|
| 1 | 2026-12-19 | codex:gpt-6.3-astra (reject), gemini-4-neon (reject); GLM and Kimi unreachable | A: S1 removed `Run` fields and `legacyUniverse` while `loop_play.ail` and the tests still read them (S2); play-quick type-checks `loop_play.ail`, so S1 could not pass its own gate | S1 is now the atomic API change: `recordOf`, every `loop_play` consumer and every test consumer (with `runFor`) move together; the legacy fixture goes in S1; S0 makes all fixtures current first; the S1 gate names what it type-checks (Sub-milestones; §4a; V30, V31) |
| 1 | 2026-12-19 | codex:gpt-6.3-astra | A2: S3 changed the fingerprint without regenerating both golden headers | S3 re-pins, then regenerates the tui and canon golden headers and the voices and views line 1, with both golden targets as gates (Sub-milestones) |
| 1 | 2026-12-19 | gemini-4-neon | B1: conflict surface around `kernelAgrees` | New §4a lists every caller and its `Err` behaviour; `kernelAgrees` is kept as an agreement check; `replay` checks the refusal first so the version message shows (V26, V27) |
| 1 | 2026-12-19 | gemini-4-neon | B2: `make play-replay` cannot pass exit 3 through | Confirmed false (make exits 2). §4 corrected; OR-8 invokes `loop_play` directly and asserts rc 3 and the text (V28) |
| 1 | 2026-12-19 | gemini-4-neon | B3: the bump guard passes silently on a shallow CI clone | Under `CI=true` it fetches the base and fails closed; only local runs may skip; a fourth self-test case (§5, OR-9, AC-6, R5; V29) |
| 2 | 2026-12-19 | codex:gpt-6.3-astra (reject); gemini-4-neon, GLM and Kimi unreachable | C: with `life` out of the header, a `life: false` (or `endAge`-overridden) setup can be recorded and replay differently; nothing refuses it | Applied by the controller under the narrow-refinement carve-out, the reviewer's fix as written: §4b, OR-17, V32; `runFor` returns `Result` and refuses non-canonical setups; quiet games use the unrecorded API |
