# LL-7 · R3-LOOP-REAL-CHART-RADIO · iteration 188

Build the versioned, truth-side radio gate and remove catalogue-volume `far:` lineages, then make the dish losslessly hear registry worlds and wire the real-data probes. Follow [the quorumed design](loop-real-chart-radio.md), including **[Q188]** and the superseding **[C188]** corrections. The design estimates 380 changed lines and two 75-minute sub-milestones; this mission allows **one Gemini 4 Neon executor run of 30 minutes**, so the run stops after M2a and the controller preserves the last green snapshot. M2b remains planned, not claimed.

## One sequential run, then controller verification

| Slice | Budget | LOC | Red first, then exit condition |
|---|---:|---:|---|
| **M2a.1** | 0–17 min | 175 | RG-1–RG-4 and RG-7 fail for the intended reason; implement the new id, exact two-stage gate and far-pool filter. `make loop-chart-test` is green. Snapshot `.snap/M2a.1/`. |
| **M2a.2** | 17–27 min | 55 | RG-8/RG-9 prove M1 and embedded behaviour is unchanged; add RG-10/RG-11 to the gates. Run `make loop-chart-parity`, `make loop-firewall`, and the golden diff. Snapshot `.snap/M2a.2/`; leave 3 minutes for handoff. |
| **M2b.1** | later, 25 min | 100 | RG-5, RG-5b and RG-6 fail, then the heard-now/known-world dish list and merged scan assembly pass them and AC-R1/AC-R2. Snapshot `.snap/M2b.1/`. |
| **M2b.2** | later, 18 min | 50 | Wire the shell, STARS default and probe/recipe; RG-12 is ready. Executor reruns only AC-R1/AC-R2/AC-R5 and snapshots `.snap/M2b.2/`. Controller runs AC-R3/AC-R4/AC-R6/AC-R7/AC-R8. |

Total remaining estimate: **70 minutes, 380 LOC**. Only the first two slices fit this executor run. Each later slice is at most 30 minutes and depends on the previous green snapshot. Do not start M2b in this run, even if M2a finishes early: spend remaining time on mutation controls and logs, not an unverifiable partial dish change.

### Roots, syntax and scope

- Root: `/Users/voightkampff/dev/sunholo-data/stapledons-godot-iter188`, branch `mission/stapledon-iter188-ll7`, base `cb1ce6c0`.
- Every command uses `AILANG=/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang`; verified `AILANG v1.0.0`, commit `32083c8`. **AILANG prompt version loaded: v0.16.21** (`prompt --version-active`, and the embedded teaching prompt was loaded).
- No new showcase/demo module: contracts **skip — no new verified runtime contract is specified**; effects **skip — fixture and kernel additions stay pure, existing probe effects remain `IO,FS`**; inline tests **include — 13 named RG rows, all fixture rows also called by `chartVm`**.
- Controller owns all commits, real-data commands, the sprint report and independent evaluation. The executor runs no Git writes and never runs `make loop-test`, `make loop-parity`, `make test`, `make loop-tui-golden`, or any command with `LONG=1`.
- No human-decision gate: the design's OQ-R1–OQ-R5 recommendations are the build rulings for this sprint (new exact id, new default, all known worlds in reach, radio-only beyond 59 ly, one loading-notice line). Do not reopen them.

## Registry reuse audit

`ailang pkg search worlds`, `pkg search observe`, and registry `pkg info` were **UNINFORMATIVE UNDER SANDBOX**: registry fetches returned Forbidden. Cached `pkg docs` loaded. The lock and design pin `sunholo/worlds` 0.6.0 and `sunholo/observe` 0.8.0. All kernel slices **depend** on their existing `historyOf`, draw plans, ageing and `seenAt`; no package edit, new formula, lock change or publication. M2b.2 is **none**: shell/make wiring adds no package-like capability.

## Test-first and mutation protocol

There are **13 named test rows**, RG-1 through RG-12 plus RG-5b. Add literal AILANG `test "RG-…"` names and add every fixture row to `chartVm`; RG-12 is the real-data probe row. Capture the missing-symbol/assertion failure before implementation. Apply each mutation in a disposable copy, require its named assertion/gate to fail, revert it, and confirm green; a compile error alone is not a behavioural kill. Never commit a mutant.

| Row | Slice | Required assertion and one mutation that must fail it |
|---|---|---|
| **RG-1** | M2a.1 | Exact ids, catalogue acceptance/conversion/refusal and 326.1563777 ly edge. **Mutate `radioId()` to `reach-100pc`** or let `catalogueAs(c, "embedded")` succeed. |
| **RG-2** | M2a.1 | Seeds 1–12: no gate entries with `fMinds=0` or `fLife=0`. **Make stage 1 ignore the `historyOf(...).mind` result and admit every η survivor.** |
| **RG-3** | M2a.1 | Seeds 1–12: aged-parameter classes, hand-computed η/dense expectations, giant rejection, exact spans and both controls. **Use `(onset, onset + lifetimeYr/2)` for spans.** |
| **RG-4** | M2a.1 | Exact `mindsPossible` ids and `populated` spans in both own-universe and dense modes; non-empty dense control. **Stage 1 skips the η draw** and runs `historyOf` for every otherwise-eligible star; under `dense()` this admits stars with no habitable slot. |
| **RG-7** | M2a.1 | Seeds 1–40 (extension to 200 only under the doc's empty-control rule): M2 equals filtered M1, no inner lineage, non-empty controls, embedded pool unchanged. **Drop the far-pool filter.** |
| **RG-8** | M2a.2 | Existing M1 checks stay unchanged; `radio=None`; both replay digest and exact cross-id refusal strings. **Build the gate for `reach-100pc` too.** |
| **RG-9** | M2a.2 | Embedded truth/view unchanged and `tests/fixtures/loop/` byte-identical. **Apply the 326 ly far-pool filter unconditionally, including embedded truth.** |
| **RG-10** | M2a.2 | `chartVm` includes RG-1–RG-9 and RG-5b when available, prints `chart-ok`, strict VM bytes equal interpreter bytes. **Change the all-pass sentinel to `chart-BAD`**; AC-R2 must reject it. |
| **RG-11** | M2a.2 | Gate names occur only in `truth.ail`/`chart_test.ail`; all 18 firewall controls retain their teeth. **Move/export `RadioGate` through `catalogue.ail` (a client-importable module)**; the grep and `make loop-firewall` must fail. |
| **RG-5** | M2b.1 | Dense fixture, P=(150,0,0), t={0,1000,10000}: dish records equal full population, positive distant `QLeakage`, M1 negative control, unique builders. **Populate the dish's stars with `imgR` instead of `radR`**; the positive control must fail. |
| **RG-5b** | M2b.1 | Living fixture site, beacons on: reference-equal `QBeacon` and beliefs, host classes present, detected worlds enter `known` and `positions` once; record whether the beacon control fires. **Set `ts=ts0` instead of the merged builders/`tsAll`.** |
| **RG-6** | M2b.1 | Two looks, injected known far and heard-now worlds in both `tr.known` and `knownWorlds`: full-population equality and zero duplicate record keys; retain relocation control. **Remove the `lookIds` filter from `radioOnly`.** |
| **RG-12** | M2b.2 | Exact `radiocheck in330=3360 in168=521 in59=29 far=29 farIn326=0`; one `gateExact` over all 302,808 rows agrees with `mindsPossible`. **Omit registry stage 1 and gate only `stars.json` rows.** |

## Fixture runtime budget

Controller baseline on `cb1ce6c0`: `make loop-chart-test` **6 tests, 6 passed, 3m40s** on the loaded host. The new interpreter target is **about 8 minutes maximum**. Keep the cheap RG-2/RG-3 seed loops at 1–12 and RG-7 at 1–40. For the three population/observation-heavy rows, use the representative seeds **{1,7,12}**: RG-4 still checks both own universe and `dense()` with its non-empty control; RG-5 keeps all three times, full-population equality and positive/M1 controls; RG-6 keeps both looks, both injected known worlds and zero-duplicate assertions. Do not delete controls or weaken expected values to save time. This is a declared reduction from the design's 12 seeds, listed under Questions below. If three seeds still exceed eight minutes, stop at the last green slice and report timings; do not silently reduce further.

## Milestone details and conflict discipline

### M2a.1 · Versioned gate and far-pool edge

Files: `sim/loop/chart_test.ail`, `sim/loop/catalogue.ail`, `sim/loop/truth.ail`.

Write quick-star fixtures and RG-1–RG-4/RG-7 first. Add `radioId`, `radioRules`, `catalogueAs`, `registryStars`; add private `RadioGate`/`GateStar`, `Measured.radio`, the exact two-stage builder and conditional far filter. Gate all registry rows by index, all nav/curated/survey stars exactly, use unaged parameters only for stage-1's conservative mind test, and use aged parameters for exact admission and spans. Preserve catalogue order. `registryStars` and gate traversals must be `foldl`/`map`/`filter` or tail recursion: **no non-tail recursion over 297,123 rows**, and no 302,808-row `StarRow` materialisation. This slice is independently safe: the new id is not yet shell-selectable and M1/embedded stay unchanged.

### M2a.2 · M1/embedded controls, parity and firewall

Files: the same three; no golden or client edits. Add RG-8/RG-9, wire all current fixture rows into `chartVm`, and run the static RG-11 grep. Keep edits in `newTruthIn` and the post-`lookTargets` section only; do not touch the sweep. Run AC-R1, AC-R2, AC-R5 and `git diff --exit-code origin/play/loop-lab -- tests/fixtures/loop/`.

### M2b.1 · Lossless radio-only scan

Files: `sim/loop/chart_test.ail`, `sim/loop/truth.ail`.

Add RG-5/RG-5b/RG-6 first. In only the design's `scanAtRest` region, construct heard-now gate worlds with `populated(..., tr.wParams, ..., radR)`, append known worlds in the band, deduplicate, then subtract `lookIds`. Observe with `withImaging=false`; merge records/candidates, use `tsAll=ts0++radioOnly` for builders, host classes, detection, `known` and `positions`. Keep `beaconSiteAt` on `ts0`. Do not image beyond 59 ly or expose the gate.

### M2b.2 · Exact-id shell and real-data instrumentation

Files: `sim/tools/loop_play.ail`, `mk/loop-tui.mk`, `sim/tools/loop_chart_probe.ail`, `mk/loop-chart.mk` (plus tests only if needed).

Limit `loop_play.ail` to `catalogueFor` and `loadingNotice`, away from picture code. Accept exact `reach-100pc` and `reach-100pc-2`, default STARS to the latter, and prefix-match only the asset-fetch condition. Add `truth1`, `radio`, `radiocheck`, `gateExact`, change the probe list to `load truth1 truth targets radio records scan game`, and add the separate M2 scripted game under `m2/` while preserving the M1 recipe verbatim in behaviour. RG-12 and all real-data gates belong to the controller outside the sandbox.

## Acceptance commands and ownership

Working directory for every row: `/Users/voightkampff/dev/sunholo-data/stapledons-godot-iter188`. Environment for every invocation: `AILANG=/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang`. Commands below are the design's AC-R1–AC-R8 verbatim.

| AC | Command | Runner |
|---|---|---|
| **AC-R1** | `make loop-chart-test` | Executor, fixture-only, at each completed slice |
| **AC-R2** | `make loop-chart-parity` | Executor, fixture-only, at M2a.2/M2b.1/M2b.2 |
| **AC-R3** | `make loop-real-chart` | Controller afterwards, real data, outside any sandbox |
| **AC-R4** | `make loop-chart-probe` | Controller afterwards; also `/usr/bin/time -l` RSS for `game` and one reported `gateExact` run |
| **AC-R5** | `make loop-firewall` | Executor |
| **AC-R6** | `make play-quick` | Controller afterwards, outside any sandbox |
| **AC-R7** | `make play-replay RUN=<AC-R3's reach-100pc run>` | Controller; AC-R3 also exercises the same replay entry |
| **AC-R8** | `make loop-replay-test`, `make loop-tui-test` | Controller/GitHub background gates only, never executor-local |
| **RG-9** | `git diff --exit-code origin/play/loop-lab -- tests/fixtures/loop/` | Executor and controller; empty diff required |

Baseline for AC-R4 comparison: `load stars=302808 within59=2241`, `truth far=29`, `targets n=4519`, `records … detected=476`, `scan beliefs=402`, `game candidates=13`, rc 0, 29.2 s real for `game`. Record gate preparation, opening/new-position look before/after, RSS and `gateExact`; performance is a report, not an M2 budget gate.

## Partial-run snapshots and controller action

At each green slice the executor writes `.snap/M2a.1/`, `.snap/M2a.2/`, `.snap/M2b.1/`, `.snap/M2b.2/` with a diff, status, commands, logs and notes (no Git write). If the 30-minute run ends mid-slice, the controller keeps the latest snapshot, marks that slice `not_started` or `blocked` with the failing command, and makes no completion claim. Before M2a.1 green: no commit/handoff. After M2a.1 green: the controller may commit that isolated gate/far-filter slice, but must not run real-data acceptance or claim radio hearing. After M2a.2: commit M2a and stop; M2b needs another run. After M2b.1: kernel hearing may be committed but remains shell-unwired. Only after M2b.2 does the controller run AC-R3/AC-R4/AC-R6/AC-R7/AC-R8, then obtain generator≠judge evaluation.

## Risks

- **Strict VM/list size:** avoid non-tail recursion and whole-registry row lists; `--strict-bytecode` parity is mandatory.
- **MOD015:** an explicitly imported name may not also be module-level. Alias imports (`x as truthX`) or rename private helpers, especially test fixture/gate helpers and newly imported `historyOf`, `seenAt`, `keyed`, `idHash`, `unit53`.
- **Attended files:** small, anchored edits only in the design's Conflict surface; no sweep or pictures edits; no `step/actions/view/screens/types/record`, `reach`, or `lab_source` changes.
- **Goldens:** embedded and legacy outputs stay byte-identical; never re-record to make a failure disappear.
- **Time/memory:** the controller's loaded-host timings dominate; gate construction is estimated, not guaranteed. Record RSS; do not optimize by changing draw semantics.
- **Sandbox evidence:** registry/cache/socket results above are **UNINFORMATIVE UNDER SANDBOX**. A planner type-check attempt timed out after 120 s while enumerating the package and is not acceptance evidence.

## Questions for the controller

1. **Heavy-row seed count.** The doc specifies 12 seeds each for RG-4/RG-5/RG-6; the supplied baseline is already 3m40s for six tests. This plan declares {1,7,12} to stay near eight minutes while retaining every control. Confirm this reduction, or schedule the full 12-seed rows as a follow-up; the executor must not silently choose.
2. **`gateExact` ownership.** Design §5 says the executor runs it once, but this mission restricts the executor to fixture-only fast gates. This plan assigns its single real-data run to the controller with AC-R4. Confirm that ownership.
3. **New-position measurement command.** AC-R4 asks for a new-position look before/after, while §5 names only the opening `radio` step and no before/after probe entry. Which exact probe invocation should the controller record? Do not invent a new performance gate in M2.
