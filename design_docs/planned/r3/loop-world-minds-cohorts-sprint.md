# LL-6 · R3-LOOP-WORLD-MINDS-COHORTS · iteration 186

Deliver the pure, additive `sunholo/crew_core` 0.8.0 cohort-network API and an independent game-side oracle in **one executor run, 120 minutes, approximately 640 changed lines**. Follow [the quorum-revised design](loop-world-minds-cohorts.md), including [Q186] and [C186]. D-208 fixes the scope; D-215 remains open. Cohorts listen by id, children never speak to adults, faults return a named `NetError`, and every 0.7.0 behaviour remains unchanged.

## Day 1 · one sequential run

| Step | Minutes | Lines | Red first, then exit condition |
|---|---:|---:|---|
| M1.1 | 0–30 | 230 | Declare independent expected rows, implement the oracle, pass AC-C6 and AC-C7. |
| M1.2 | 30–55 | 140 | Add 13 tests before the API (100 test, 40 source plus dependency metadata). Pass DW-1 and every DW-8 fault on both backends. |
| M1.3 | 55–100 | 220 | Add 14 tests before behaviour (160 test, 60 source). Pass networks, settling, drift and all relational laws. |
| M1.4 | 100–120 | 50 | Add DW-13/DW-16 and release documentation. Pass AC-C1 through AC-C7 and the byte comparison. |

Each step depends on the preceding one. The estimates preserve the design's 110 source, 260 network-test, 40 probe and 230 oracle lines. The existing **235/235** package tests (controller baseline: 74 s on v1.0.0) must pass after every milestone; expected totals are 235, 248, 262 and 264. Strict full-package tests also run at M1.4. Highest risks are duplicate/fault precedence, interpreter runtime and accidental changes in the `driftOne` split.

## Roots and scope

- **G** (`game/`) is `/Users/voightkampff/dev/sunholo-data/stapledons-godot-iter186` on `mission/stapledon-iter186-ll6`.
- **P** (`pkgs/packages/crew-core/`) is `/Users/voightkampff/dev/sunholo-data/ll6-iter186/pkgs/packages/crew-core` on `feat/crew-core-0.8.0-driftwith`, based on `5a1ba81` plus `86441db`. Build here.
- **S** is the adjacent, read-only dependency `/Users/voightkampff/dev/sunholo-data/ll6-iter186/pkgs/packages/social-dynamics`, version 0.5.0. Reuse `influence.coupled` and `influence.settle`; do not copy FJ into crew_core.
- Put the pinned runtime first for every gate: `export PATH="/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin:$PATH"`. Verified planning premise: `AILANG v1.0.0`, commit `32083c8`. `AILANG prompt version loaded: v0.16.21`.
- Reuse audit: M1.1 is `none` (independent stdlib calculation); M1.2–M1.4 are `contribute` to crew_core and `depend` on social_dynamics 0.5.0. Registry or cache searches are **UNINFORMATIVE UNDER SANDBOX**; local source and the design fix the target.
- Keep the game sim at crew_core 0.7.0 / social_dynamics 0.4.1. No kernel, WM6, virtual-agent, mood-contagion, sim-pin, playtest or pacing work. No Git writes or publication by the executor.

## Test protocol

The tables name **29 AILANG tests across 18 design IDs** (DW-1…DW-17 plus DW-5c, with DW-8 split into 12). M1.1 also checks 22 deterministic rows in Python. Use literal `test "DW-…"` names and exact records from the design. The new tests are executable examples; no demo module is needed. Contracts: **include** the specified `driftWith` `ensures` and `contactNet` contract; effects: **skip** (all new public functions are pure, existing IO ceiling unchanged); inline tests: **include** the named tests below.

Write each test before its implementation and capture the missing-symbol or assertion failure. Then apply the listed single mutation in a disposable copy, require that named assertion to fail, discard it and confirm green. A compile error alone or an unrelated failure is not a kill. Never alter expected values to fit output. Run `ailang test --package .` at every milestone boundary and require all 235 old tests to remain green.

## M1.1 · Build the independent oracle and allowlist it

In G create `tools/world_minds_cohorts_ref.py` and add exactly `tools/world_minds_cohorts_ref.py	oracle` to `tools/python-allowlist.txt`. Reason: detect arithmetic or validation errors shared by both AILANG engines.

1. Declare every expected row and required ID first; reject missing or extra checks. Implement only from the design text in stdlib Python, without importing either package, reading AILANG output, subprocesses or writes.
2. Implement integer coupled FJ with two floor divisions per step, `Converged`/`CapReached`, band centres and thresholds, opinion means, largest-remainder ties to lowest index, position-based `contactNet`, §2's validation order, and expected-mode one-week shifts. Python integers do not wrap: classify DW-8(6)'s huge entries by the entry bound alone.
3. Recompute DW-1, DW-2, DW-4(a–d), DW-5, DW-5c, DW-6, DW-8(1–9,11–12), DW-9, DW-10, DW-14, DW-15 and DW-17 exactly. For DW-5c, the trust-30 control has fair present opinions as well as fair anchors, giving seven rounds. State that DW-3, DW-7, DW-12, DW-13 and DW-16 are AILANG relational laws.
4. Pass AC-C6 and AC-C7. Any mismatch is a controller question, never a silent expected-value edit.

Oracle negative controls: DW-1 fails if 750000 enters the lower band; DW-2 if cap is 1; DW-4 if children enter adult contact weights; DW-5/DW-5c if self weight becomes 1000000; DW-6 if settling starts at anchors; DW-8(6) if sum precedes entry bounds; DW-8(11) if equal population/net ids skip duplicate detection; DW-9 if only rows are permuted; DW-10 if children speak; DW-14 if contact self becomes 200000; DW-15 if cap is 1; DW-17 if ids are deduplicated. The corresponding AILANG mutations below are mandatory too.

## M1.2 · Add the path dependency, types, constants and fail-closed validation

Write DW-1 and DW-8(1–12) in new P/`cohorts_net_test.ail`. Confirm/retain the development dependency exactly `"sunholo/social_dynamics" = { path = "../social-dynamics" }`, run `ailang lock`, and inspect `ailang.lock` for source `path`, path `../social-dynamics`, version 0.5.0 and the `influence` export. Keep the old registry pin out of the lock.

In P/`cohorts.ail` add the explicit import `(Net, Settled, coupled, settle)` without `decay`, the two Eq types, four constants and band/opinion helpers. Implement one shared resolver/validator used by both `trustTargets` and `driftWith`, in exact §2 order: shape; population then net duplicates; exact-id fast path only after duplicates; missing then unknown; row lengths, entry bounds/sums, then self floor in net order; permute both rows and columns. Empty input is special-cased before `coupled`. `noInfluence` is identity but never bypasses validation.

| Named test | Design assertion | Single mutation that must fail it |
|---|---|---|
| DW-1 constants and bands | All constants, clamped centres, every threshold, opinion mean and empty anchor exactly as DW-1. | Put the 750000 boundary in the lower band. |
| DW-8(1) shape | Three ids/two rows gives `ShapeMismatch(3,2)`. | Skip the shape check when ids match population ids. |
| DW-8(2) net duplicate | `[a,b,a]` gives `DuplicateCohort("a")`. | Deduplicate net ids before checking. |
| DW-8(3) missing | `[a,b]` identity gives `MissingCohort("c")`. | Treat a missing net row as an identity row. |
| DW-8(4) unknown | Extra `d` gives `UnknownCohort("d")`. | Silently drop extra net ids. |
| DW-8(5) row length | Row b length 2 gives `BadRowLength("b",2)`. | Validate only the first row's length. |
| DW-8(6) stochastic | Both ordinary faults and both wrapping rows give `NotStochastic`; entry bound precedes sum. | Check the wrapped row sum before entry bounds. |
| DW-8(7) self floor | 199999 fails with its id/value; 200000 succeeds with `[0,2,1]`. | Reject a self weight equal to 200000. |
| DW-8(8) precedence | Duplicate ids plus wrong row count still gives shape first. | Run duplicate detection before shape validation. |
| DW-8(9) empty net | Against sd, empty net gives `MissingCohort("a")`. | Treat an empty net as universal identity. |
| DW-8(10) drift error | `driftWith` returns the same missing-cohort error as `trustTargets`. | Fall back to `drift` on validation error. |
| DW-8(11) population duplicates | Both APIs refuse duplicates first, including equal-id fast path, custom zero-self rows and `[a,b,b,a]`; old `drift` still moves. | Skip the duplicate check when ids equal the population ids. |
| DW-8(12) empty population | Empty net gives day-14 `Ok(drift)` and `Ok([])`; extra `a` gives unknown in both APIs. | Call `coupled` before the empty-population case. |

## M1.3 · Build contacts, settle targets and split drift without changing its bits

Add the remaining tests first. Implement `contactNet` by position, including total duplicate-id rows, and `trustTargets` using one `settle(...,64)` per weekly boundary regardless of status. Keep `noInfluence` reduction exact. Split `driftOne` into private `trustTarget` and `driftOneTo`, with the one-line old wrapper preserving all shift keys and rates. `driftStepWith` computes all targets at week start, then uses the old body. Empty cohorts use their anchor; mood stays untouched.

| Named test | Design assertion | Single mutation that must fail it |
|---|---|---|
| DW-2 SD-13b | Exact settled values/rounds/status, both target lists and b's one-week `[0,7,93,0]`. | Settle with cap 1. |
| DW-3 identity | All specified cases equal `Ok(drift)` as whole Populations; at least 200 move and contact control differs. | Make `noInfluence` return zero rows instead of identity rows. |
| DW-4 contact weights | Exact matrices (a–d), all row sums and twin/empty/twin-only/alone cases. | Include children in adult contact apportionment. |
| DW-5 pulled down | Exact settle and target change; a becomes `[93,7,0,0]` only with network. | Set contact self weight to 1000000. |
| DW-5c low-neighbour control | Exact seven-round settle and unchanged identity targets at trust 30. | Reuse trust-10 signals for the trust-30 control. |
| DW-6 one anchor band | Exact `[624999,624999,624999]`, 14 rounds and fair targets despite different present opinions. | Start the settle at anchors instead of present opinions. |
| DW-7 weekly invariance | Direct 60-day, daily-fold and split-at-25 calls all match and move. | Settle only once per whole call rather than once per week. |
| DW-9 order | Permuted `[c,a,b]` net gives DW-2 targets. | Permute rows but not columns. |
| DW-10 children | Both exact target/settled lists and full matrix; adult targets do not change with child signal. | Let children speak to adults. |
| DW-11 empty cohorts | Empty trust arrays stay zero through day 70 and receive no contact weight. | Give an empty twin positive contact weight. |
| DW-12 split | Exact post-split ids, stale-net missing `gardens-shipborn`, rebuilt-net `Ok`. | Resolve rows solely by population position and ignore missing ids. |
| DW-14 one-band bound | Every contact/no-influence target pair in DW-2…DW-12 differs by at most one. | Set contact self weight to 200000. |
| DW-15 settle cost | 520 deterministic starts give total 6994 rounds and maximum 15. | Use cap 1 for the cost loop. |
| DW-17 duplicate contacts | Exact position-built matrices/contracts and first duplicate errors for both duplicate fixtures. | Deduplicate ids while building `contactNet`. |

Runtime rule: measure DW-3 per backend. If needed to keep it under 60 s, drop only the 365-day span from seeded fixtures; never drop the 1095-day skip, a mode, signal shape or shortage state. Record any trim and timing. Do not weaken DW-15 or the 235-test baseline.

## M1.4 · Prove parity/additivity and prepare, but do not publish, 0.8.0

Add DW-13's backend sentinel and new `drift_probe_test.ail` with entry `driftProbe` plus DW-16. The probe imports only 0.7.0 exports and prints the six-fixture composition at the design's days; expected reference is 25 lines (measured on the shipped probe: 26,250 bytes; the design prototype's draft printed 73,025). Run it in P and a fresh scratch copy of the published 0.7.0 registry tree, never writing to the cache, then compare nonempty raw stdout with `cmp`.

| Named test | Design assertion | Single mutation that must fail it |
|---|---|---|
| DW-13 backend parity | Every named row passes identically under interpreter and strict VM, including Q186 faults and DW-17. | Use settle cap 0; the cross-backend roster must reject it. |
| DW-16 additive bytes | Old tests unchanged; 0.7.0 and 0.8.0 probe bytes match on strict VM. | Change the old trust rate from `moved / 2` to `moved / 3`. |

Update P/`CHANGELOG.md` (`## 0.8.0`), `ailang.toml` (version 0.8.0, development path pin, feature release comment), `AGENT.md` (rebuild each call, propagate `Err`, unique ids, no virtual agents), and create the currently absent P/`README.md` with a concise API/dependency example. Keep `ailang = ">=0.56.1"` and the IO ceiling. Inspect `git diff 5a1ba81 -- cohorts.ail`: only imports, the specified `driftOne` split and appended additions are allowed. `git diff --stat 5a1ba81 -- '*_test.ail'` must show no old test edit.

Development quality must exit 2 with **PUB015 only** and “1 gate(s)”; any other gate fails AC-C5 and is reported upstream. Record totals, timings, fallback count, lock state and quality output. Results touching sockets or caches are **UNINFORMATIVE UNDER SANDBOX** until the controller reruns them.

## Acceptance commands

Use the pinned PATH. These are future gates, not planning evidence.

### AC-C1 · P
```sh
ailang test cohorts_net_test.ail
```
### AC-C2 · P
```sh
ailang test --strict-bytecode cohorts_net_test.ail
```
### AC-C3 · P
```sh
ailang check --package .
ailang check -strict-bytecode cohorts.ail
ailang check -strict-bytecode cohorts_net_test.ail
ailang check -strict-bytecode drift_probe_test.ail
ailang test --package .
ailang test --package . --strict-bytecode
```
Do not substitute `check --package . --strict-bytecode`; v1.0.0 refuses that combination.
### AC-C4 · P and a fresh published-0.7.0 scratch tree
```sh
git diff --stat 5a1ba81 -- '*_test.ail'
ailang run --strict-bytecode --entry driftProbe drift_probe_test.ail > a
cmp a b
```
Run the entry separately in both trees, naming old output `a` and new output `b` in the same scratch directory before `cmp`.
### AC-C5 · P
```sh
ailang lock --check
ailang pkg quality .
```
### AC-C6 · G
```sh
python3 tools/world_minds_cohorts_ref.py --check
```
### AC-C7 · G
```sh
make python-guard
```

**Stop after AC-C1 through AC-C7 and the draft-PR handoff.** Publishing is not a milestone. crew_core 0.8.0 cannot be published until social_dynamics 0.5.0 is published under Mark's open D-215; a prerelease does not satisfy this. The controller decides publication later, after independent evaluation, switching to registry dependency `"0.5.0"`, rerunning AC-C1…AC-C5, and only then applying AC-C8's dry run/publish sequence.

## Risks and mitigations

- **MOD015 `decay` clash:** use exactly §6's explicit import; if ever needed, alias `decay as fjDecay`, never import it bare.
- **Interpreter cost:** DW-3's prototype budget is about 93 s; use only the design's narrow 365-day seeded trim and preserve 1095-day coverage. Full old suite remains mandatory at each boundary.
- **Path lock:** verify path source/version/hash/export after `ailang lock`; do not hand-edit a registry lock or mistake the already-prepared path form for release readiness.
- **Byte-identical `drift`:** isolate the §3 split, preserve keys/rates/order and enforce DW-3 plus raw DW-16 bytes and the restricted diff.
- **DW-14 is specified, not prototyped:** compute it independently in Python and both AILANG engines; do not tune Design weights to make it pass.
- **Fault precedence and wrapping:** entry bounds precede sums; duplicates precede the exact-id fast path; no `Err` becomes silent no-influence drift.

## Questions for the controller

No check-value discrepancies found. Independent planning calculations reproduced DW-2, DW-5, DW-5c (seven rounds when trust-30 cohorts also have fair present opinions), DW-6, DW-10 and DW-15 (6994 total, maximum 15). Preserve all design values. `README.md` is absent at the planning base; this plan creates the concise README explicitly requested by the mission.
