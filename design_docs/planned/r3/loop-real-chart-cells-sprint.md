# LL-8 · R3-LOOP-REAL-CHART-CELLS · iteration 191

Build `reach-100pc-3`: aged `cells-1` worlds replace the interim far field, the telescope and sweep read full/candidate cell populations as specified, and M2 hearing remains lossless. Follow [the quorum-reviewed design](loop-real-chart-cells.md), including **[Q191]** and **[C191]**. OQ-C1 and OQ-C2 recommendations are build rulings, not decision gates.

## Seven sequential 30-minute runs

The design's 640 LOC is split into slices no larger than 145 LOC. Each slice has its own run so red-first evidence, the growing strict-VM suite, mutation controls and a cumulative snapshot fit the cap. A later run starts only from the controller's reconstructed commit of the previous green snapshot.

| Run | Slice | Budget | LOC | CC rows and exit condition |
|---|---|---:|---:|---|
| **A** | **M3a.1** | 15 min | 55 | CC-1/CC-2 red, then versioned ids/rules and envelope premises green. `make loop-chart-test`; snapshot `.snap/M3a.1/`. |
| **B** | **M3a.2** | 27 min | 145 | CC-3/CC-4 red, then additive ageing hooks and aged cell queries green. Chart, cells parity and `make play-quick`; snapshot `.snap/M3a.2/`. |
| **C** | **M3b.1** | 25 min | 115 | CC-5/CC-6 red, then full-leaf telescope ball, on-demand rare pool and lossless hearing green. Chart + parity; snapshot `.snap/M3b.1/`. |
| **D** | **M3b.2** | 27 min | 110 | CC-7/CC-8/CC-11/CC-13 red, then known-band/beacons, cell sweep, no far field and memo determinism green. Chart + parity; snapshot `.snap/M3b.2/`. |
| **E** | **M3b.3** | 25 min | 105 | CC-9/CC-10/CC-12/CC-14 red, then names/arrival/basking/learning and replay/embedded controls green. Chart + parity + play; fixture diff empty; snapshot `.snap/M3b.3/`. |
| **F** | **M3c.1** | 22 min | 75 | Shell, default, probe steps and M3 real-data recipe wired; CC-16/CC-17 instrumentation ready, not executor-run. Chart + parity + play; snapshot `.snap/M3c.1/`. |
| **G** | **M3c.2** | 15 min | 35 | CC-15 red for R10, then firewall controls and CONTRACT green; all fixture rows in `chartVm`. Chart + parity + firewall + play; snapshot `.snap/M3c.2/`. Controller runs real-data acceptance and evaluation. |

**Total: 156 executor minutes, 640 LOC, seven runs.** No run starts a second slice if its first slice is not green. Reserve the final three minutes of every run for snapshot/handoff. The controller's commit, real-data and evaluation time is additional.

### Roots, syntax and scope

- Root: `/Users/voightkampff/dev/sunholo-data/stapledons-godot-iter191`, branch `mission/stapledon-iter191-ll8`, base `6ba50159`.
- Every invocation uses `AILANG=/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang`; verified **AILANG v1.0.0**, commit `32083c8`. **AILANG prompt version loaded: v0.16.21** (embedded prompt loaded, not merely version-checked). Never substitute PATH `ailang` v1.0.2-dev for a gate.
- Executor: **Gemini 4 Neon via `ailang exec agy`**, one slice per run, 30-minute hard cap, **no Git write operations**. Controller reconstructs all commits.
- No new showcase/demo module: contracts **skip — no new verified runtime contract is specified**; effects **skip — kernel and fixture additions stay pure, existing probe/shell effects remain unchanged**; inline tests **include — 17 named CC rows, CC-1..CC-14 called by `chartVm`, CC-16/CC-17 real-data/measurement rows**.
- No human-decision gate. Do not reopen OQ-C1/OQ-C2 or alter the design's thinning, known-band, memo, replay or scope rulings.
- Local make targets are limited to `loop-chart-test`, `loop-chart-parity`, `reach-cells-vm`, `loop-chart-probe` (controller measurement only), `loop-real-chart` (controller only), `loop-firewall`, and `play-quick`. Never run `loop-test`, `loop-parity`, `test`, `golden`, `loop-tui-golden`, or anything with `LONG=1`.
- macOS has no `timeout`: prefix potentially long commands with `perl -e 'alarm shift; exec @ARGV' <secs>`. Controller owns commits, real-data commands, sprint report and independent generator≠judge evaluation.

## Registry reuse audit

Pinned `pkg docs sunholo/worlds` loaded. `pkg search worlds` was **UNINFORMATIVE UNDER SANDBOX** (registry index Forbidden). The lock/design already pin `sunholo/worlds` 0.6.0. M3a/M3b and probe work **depend** on its existing `paramsAt`, histories and observations; no package edit, new formula, lock change or publication. M3c.2 is **none**: firewall/documentation wiring adds no package-like capability.

## Test-first and mutation protocol

Write each slice's named AILANG `test "CC-…"` rows first and capture the intended missing-symbol/assertion failure before implementation. Add every completed fixture row to `chartVm`; preserve all seed counts, times, bands and positive/negative controls. In particular CC-7 must contain a known cell world outside look 2's pool with non-empty reference-equal records; change the fixture seed only as the design permits and record it, never weaken that requirement.

For each row, apply its mapped mutation in a disposable copy, require the named assertion/gate to fail behaviourally, revert it and confirm green. A compile error alone is not a kill; never leave or commit a mutant.

| Row | Slice | One mutation that must fail it |
|---|---|---|
| **CC-1** | M3a.1 | Let `catalogueAs(embedded(), cellsId())` succeed, or make `cellsRules` accept `reach-100pc-2`. |
| **CC-2** | M3a.1 | Skip `dial:<preset>` modes and the per-difficulty Earth-clock bounds. |
| **CC-3** | M3a.2 | Make `cellFullLeafWith` perturb a star position even when passed the identity hook. |
| **CC-4** | M3a.2 | Use the unaged history after the cheap rejection instead of calling `aged(id, mSun)`. |
| **CC-5** | M3b.1 | Retain `farBio`/`farNear` in the `cellsRules` telescope list. |
| **CC-6** | M3b.1 | Observe `heardCells` with `withImaging=true`, or omit heard cell worlds outside the ball. |
| **CC-7** | M3b.2 | Filter `knownBand` through the rare pool, dropping the required known common-layer/out-of-pool world. |
| **CC-8** | M3b.2 | Leave `sweepTargets`' beyond-catalogue source as `tr.farPool`. |
| **CC-9** | M3b.3 | Build the arrival look with the template `luminosityIn` rather than `cellStarLookup`'s row. |
| **CC-10** | M3b.3 | Make `hereStar` ignore the arrival hindsight luminosity for a `syn1:` host. |
| **CC-11** | M3b.2 | Call `farFieldTechPool` under `cellsRules` instead of setting `farPool=[]`. |
| **CC-12** | M3b.3 | Permit an M2 run to replay on `cat3`, or enable cell rules for `radioId()`. |
| **CC-13** | M3b.2 | Return an empty/stale pool when `Measured.cells` is absent, at another position, or too small. |
| **CC-14** | M3b.3 | Apply cell-pool/ball behaviour when `measured=None`, changing embedded output. |
| **CC-15** | M3c.2 | Remove R10's client-path/name check (or its `view.ail` control) while retaining `chart-ok`. |
| **CC-16** | M3c.1 | Omit `farbio:` from `farIds`, or hard-code the pinned `cellcheck` line without computing it. |
| **CC-17** | M3c.1 | Omit `cells1000` or its `/usr/bin/time -l` RSS measurement from the after-probe evidence. |

## Slice details and conflict discipline

### M3a.1 · Versioned rules and envelope premises — run A
Files: `sim/loop/chart_test.ail`, `sim/loop/catalogue.ail`.

Write CC-1/CC-2. Add `cellsId`, `cellsRules`, exact `catalogueKnown` acceptance, and M2+M3 `radioRules`; assert all universe modes/difficulties and clock bounds. Keep M1/M2 and embedded conversion refusal exact.

### M3a.2 · Additive cell ageing and aged queries — run B
Files: `sim/loop/chart_test.ail`, `sim/cells.ail`, `sim/lab_source.ail`.

Write CC-3/CC-4. Add `cellFullLeafWith` and `cellRareCandidatesNearWith`, including centre exclusion off and the [C191] `maxRadiusLy` clip; preserve the two-step unaged/aged test and sorted ids. Add `cellAgedHook`, `cellTargetsInBallAged`, `cellCandidatesNearAged`. Existing exports and GUI/Lab paths stay byte-identical. Use the design's identity-equivalence radii and `cdense`, not M2's invalid-for-cells `dense()`.

### M3b.1 · Cell ball and lossless on-demand dish pool — run C
Files: `sim/loop/chart_test.ail`, `sim/loop/truth.ail`.

Write CC-5/CC-6. Add private `CellPool`/`Measured.cells`, no far pool on M3, aged full leaves in `freshBall`, and [C191] `radioOnlyTargetsWith`/`withCellPool` on-demand memo refresh. Keep exported `radioOnlyTargets` signature and make it draw fresh when needed. Add `heardCells` only outside `imgR`, with M2 known band, `lookIds`, dedup and no imaging. Thread returned truth through `scanAtRest`; no temporal precondition between memo writer and consumer.

### M3b.2 · Known worlds, beacons, sweep, no-far and memo controls — run D
Files: `sim/loop/chart_test.ail`, `sim/loop/truth.ail`.

Write CC-7/CC-8/CC-11/CC-13. Keep the known band sourced only from whole `tr.known` Targets, never the pool; builders remain `tsAll`. Replace only the M3 sweep's beyond source with FGK aged candidates. Prove no `far:`/`farbio:` escapes targets/records/beliefs/positions and test larger-radius memo filtering plus missing/stale/small memo refresh. Do not add `cellTargetByIdAged` or rebuild known Targets.

### M3b.3 · Arrival, names, learning and old-rule replay — run E
Files: `sim/loop/chart_test.ail`, `sim/loop/catalogue.ail`, `sim/loop/truth.ail`, `sim/loop/look.ail`, `sim/loop/actions.ail`, `sim/loop/types.ail` (comment only).

Write CC-9/CC-10/CC-12/CC-14. Add string-only `syn1:` naming and catalogue-event sentence; cell provenance; `lookOf` seed/row lookup and host mass; hindsight-based `hereStar`; fair-world checks. Keep scope separation and catalogue/embedded basking unchanged. Wire all current fixture rows into `chartVm`, prove exact cross-id replay refusals and leave `tests/fixtures/loop/` untouched. Limit edits to the design's Conflict surface; no screen/layout, sweep-lens, pictures or record changes.

### M3c.1 · Shell, probe and real-data recipe — run F
Files: `sim/tools/loop_play.ail`, `mk/loop-tui.mk`, `sim/tools/loop_chart_probe.ail`, `mk/loop-chart.mk`, `sim/loop/chart_test.ail` only if instrumentation assertions need it.

Edit only `catalogueFor` and `loadingNotice` in `loop_play`. Default new play to `reach-100pc-3`, preserving exact old ids. Add `truth2`, `cellpool`, `cellball`, `cells1000`, `cellcheck`; use recipe steps `load truth1 truth2 truth targets radio cellpool records scan game`. Keep M1/M2 real games unchanged and add M3 under `m3/`. **Executor does not run these real-data gates.** Controller measures and pins `cellcheck far=0 farIds=0 pool=<n> heardNow=<h> ball400=<b>`, runs replay, and records before/after timings/RSS.

### M3c.2 · Firewall R10, contract and full parity — run G
Files: `tools/loop_firewall.sh`, `sim/loop/CONTRACT.md`, `sim/loop/chart_test.ail`.

Write the CC-15 R10 control first. Add transitive/client-name prohibition and both required trip controls while retaining every existing control. Document `cells` provenance and truth-only pool helpers. Finish `chartVm` CC-1..CC-14 and exact chart sentinel. No test-only exemption may become a client exemption.

## Acceptance commands, timing and ownership

Working directory for every row is `/Users/voightkampff/dev/sunholo-data/stapledons-godot-iter191`; every command has `AILANG=/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang`. Use Perl alarm wrappers (for example `perl -e 'alarm shift; exec @ARGV' 1200 env AILANG=… make loop-chart-test`) and stop on timeout.

| AC | Command | Runner / timing |
|---|---|---|
| **AC-C1** | `make loop-chart-test` | Executor after every slice. Baseline 19/19 strict VM, **154 s**; reserve up to 12 minutes by the final slice. |
| **AC-C2** | `make loop-chart-parity` | Executor from M3b.1 onward and at M3a.2 if all current rows are wired; strict VM = interpreter, `chart-ok`. |
| **AC-C3** | `make reach-cells-vm` | Executor M3a.2 and final regression if shared cell code changes; `cells-ok`. |
| **AC-C4** | `make loop-real-chart` | **Controller only after M3c.2**. Baseline rc 0 and `radiocheck in330=3360 in168=521 in59=29 far=29 farIn326=0`; retain those M1/M2 controls, pin CC-16 M3 line. |
| **AC-C5** | `make loop-chart-probe`; `/usr/bin/time -l` for `game` and `cells1000` | **Controller measurement, not a performance gate**. Compare supplied baseline below and report each real/user time and RSS. |
| **AC-C6** | `make loop-firewall` | Executor M3c.2; R10 and both new controls plus all old controls must trip/pass as appropriate. |
| **AC-C7** | `make play-quick` | Executor M3a.2, M3b.3, M3c.1, M3c.2. |
| **AC-C8** | `make loop-replay-test`, `make loop-tui-test`; CC-14 `git diff --exit-code origin/play/loop-lab -- tests/fixtures/loop/` | Controller/GitHub background tier only for the two make targets; read-only fixture diff at M3b.3/final. No local long/golden run. |

Supplied before-probe baseline at `6ba50159` (pinned v1.0.0, host load ~20): **load 61.5 s; truth1 12.4; truth 22.4 (far=29 gate=3361); targets 31.0 (n=4519); radio 34.0 (heard 0); records 29.0 (1004/476); scan 34.4 (402 beliefs); game 54.6 (13 candidates)**. The controller uses this as CC-17's before measurement, adds `truth2/cellpool/cellball/cells1000/cellcheck` after, and reports rather than tunes away regressions.

## Snapshots and partial-run policy

After each green slice, snapshot **every source file created or modified so far**, cumulatively, into `.snap/<slice>/`, plus diff, status, commands, logs and notes. The executor performs no Git writes. If time expires mid-slice, leave the latest prior green snapshot untouched, capture work-in-progress separately in that slice's snapshot, mark it `blocked`/`not_started` with the failing command, and make no completion claim.

- After M3a.1: controller may commit versioned rules only; no cells claim.
- After M3a.2: commit M3a only after chart/cells/play gates and mutation controls.
- After M3b.1/M3b.2: commit only the green cumulative kernel state; no shell or real-data claim.
- After M3b.3: M3b may be committed; embedded fixture diff must be empty.
- After M3c.1: instrumentation may be committed, but R10/final acceptance remains pending.
- After M3c.2: controller reconstructs the final commit, runs AC-C4/AC-C5/AC-C8 ownership gates, writes the report and obtains independent evaluation.

## Risks

- **Strict VM closures/lists:** exercise hooks on both engines; use tail/fold traversals and no whole-galaxy materialisation. If the strict VM rejects the closure, report upstream and use the design's first-order fallback, not a semantic shortcut.
- **Fixture runtime:** the baseline is already 154 s and CC-4/CC-6/CC-7 full-leaf references are heavy. Keep design seed sets and controls; stop at the last green slice rather than silently reducing coverage.
- **Known-world regression:** CC-7's out-of-pool known world is mandatory; never “fix” a red row by sourcing known worlds from the pool.
- **Replay drift:** all new behaviour is behind `cellsRules` or `syn1:` hosts absent from old games; never re-record embedded fixtures.
- **Attended files:** only small anchored Conflict-surface edits in `truth.ail`, `actions.ail`, `catalogue.ail`, `look.ail`, `loop_play.ail`; no unrelated refactor.
- **Real-data cost:** 646 ly pool ~3 s and 1,000 ly candidates ~12 s are expected; M6 owns performance budgets. Do not expand the pool to 3,000 ly.

## Questions for the controller

1. CC-16 says the executor measures and pins the first real-data `cellcheck`, but this mission reserves real-data commands for the controller. This plan assigns measurement/pinning to the controller after M3c.2; confirm that handoff. No other design ambiguity is open.
