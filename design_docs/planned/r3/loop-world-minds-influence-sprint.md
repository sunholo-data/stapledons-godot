# design_docs/planned/r3/loop-world-minds-influence.md — Milestone WM0 (AC-W1)

sunholo-data/stapledons-godot · branch `play/loop-lab` · iteration 183 · LL-3 · R3-LOOP-WORLD-MINDS-WM0

Use the [Q183] split with the controller’s [C183] refinements in `mission/loop-world-minds-influence-C183.md`, now byte-identical to the named game design [V20]. Keep §17’s boundary. No calls to `relationships.deliver` or `appraisalContext` and no engine retention rules. Deliver one additive, pure `sunholo/social_dynamics/influence` module in 0.5.0 and an independent game-side reference for the controller to commit. Use the parent for the §14 comparison, §4.3 size bound and context [V1–V2, V17]. Keep every pre-existing public module, export, test and dependency intact. No session state, game imports, IO, effects, clock, floats, randomness or iteration over unordered collections in influence. Use explicit list order, integer operations and pure helpers.

## Execution and acceptance

Run WM0.1 → WM0.4 in order, one executor run per milestone. Allow 230 minutes total. File lists are deltas. `sd/` is the package clone. `game/` denotes `/Users/voightkampff/dev/sunholo-data/stapledons-godot-iter183`. The controller owns separate commits in the two clones [V1]. The executor makes no commits and never publishes. After the judge, the controller owns the PR and any publication. Flag the [C183] §15/V14 hold [V20]. Before publishing the reduced set, require an attended D-210 amendment covering the revised tests and deferrals, with its ledger commit in a new verification-log entry. Otherwise the original pre-publication requirements still apply. This leaves WM0 implementation and review unblocked.

After **each** milestone k copy every created or modified deliverable so far, preserving relative paths, into `/Users/voightkampff/dev/sunholo-data/ll3-iter183/mission/.snap/M<k>/`. M1 contains both `game/tools/` files, M2 and M3 also contain both `sd/packages/social-dynamics/` AILANG files at that point, M4 contains all nine files. Include unchanged earlier deliverables. Keep evidence, caches and mutation work outside snapshots. Report gate results and any findings with each handoff.

Write tests first. In M1 define the expected-field checks before the arithmetic. In M2–M4 use named `test "ID" { ... }` blocks, private fixtures, `import ./influence` and explicit `std/result` constructors [V3,V8]. Confirm each new row fails on the missing or wrong behavior before implementing it. Record passing rows on both engines. For the controller’s mutation drill, apply exactly the indicated single change against a passing snapshot, run the focused gates and require that named row to fail on its assertion. Restore before the next change. Compilation errors, missing tests, unrelated failures and skips give no credit. M1 targets the reference or policy itself because package code comes later. Keep production expression names aligned with the table or supply final line locations.

**FINDING · red at base** [V4,V9–V11]. Both full discovery runs exit 1 with 213 tests, 173 passed, 0 failed, 40 skipped and 35 properties never run for lack of generators. Run each listed command independently, even after that exit. Keep reporting raw rc=1 as red if it persists. Require identical inherited skip identities and reasons, zero failures, no new skips, all added cases executed and matching counts on both engines. Investigate any delta, including vanished tests. Never use skip overrides. Focused and package runs must exit 0 with zero skips. Package baseline is 146/146 on each engine. Expect 11, 18, then 24 added influence tests and one additional M4 smoke test outside package discovery. Quality must independently return 0 and `no gates`. The baseline quality result cannot clear a failed test. Mark checks prevented by sandbox restrictions **UNINFORMATIVE UNDER SANDBOX** and retain the actual diagnostic.

**Resolved finding · cap boundary** [V2,V18,V20]. The earlier §15’s unqualified `Converged iff step(returned x)=returned x` conflicts with §2.5. SD-1 reaches its fixed point on change 10 and confirms it on evaluation 11. At cap 10 the answer must be `CapReached` at that very fixed point. Even a fixed start at cap 0 cannot be confirmed. Apply [C183] §15 and document it in the module. Converged iff an unchanged step was observed within budget. CapReached means every permitted evaluation changed x. Use `Converged iff rounds < cap and step(returned x)=returned x` with an explicit guarantee of equality on convergence. On exhaustion guarantee rounds=cap and exact x_cap. Do not spend an extra step or promise the returned iterate is nonfixed. No design file edit.

### Numeric and contract rules across milestones

- Use S=1000000. The engine’s ±10⁹ limit [V3] remains local to it. Document a separate influence domain, signed 64-bit intermediates on the pinned arm64 evaluator and VM [V5], 1..15 agents including sources for the planned safety envelope [V17]. Document 15 as the §4.3 sizing assumption for the overflow proof. Do not silently truncate larger inputs or introduce a game-specific rejection solely for exceeding 15. For larger rows guard accumulation against signed overflow before each addition. Use ppm [0,S] for normalized weights, powers, opinions, anchors, coefficients, kin, cut, self and source cap. Signed r is in [−S,S]. Settle cap counts steps and is nonnegative. Use matching vector lengths, square stochastic W, λ in [0,S]. Require coupling for source extension. Permit explicit uncoupled Net for step and settle, including DeGroot.
- Stochastic dot and normalized support ≤ S², even a loose bound 15S² fits. Floor the dot **before** mixing. The two outer coefficients sum to S, bounding their combined numerator by S². Raw similarities ≤ S², total ≤ 15S². Apportion with per-cell `budget*score` ≤ S³ = 10¹⁸, never multiply the total by S. Gain numerators ≤ S³ using the forms below. All fit below 9223372036854775807. Validate before adding or multiplying untrusted entries. Avoid large day products as specified in M4.
- Give every exported function meaningful `requires` where appropriate and `ensures` for its rules below. Check ppm ranges for scalar/vector outputs and all matrix entries, exact row sums, lengths, shape and status. Express successful Result invariants via private predicates and check refusals explicitly. Leave malformed Result inputs reachable for Err tests. Expect list quantification, recursive iteration, ADT cases, nonlinear products, table lookup and day monotonicity to need runtime checks. Report actual verifier outcomes including PUB016 separately [V4]. Assert each contract explicitly in named tests on both engines. No contract execution credit from the test runner [V8,V20–V21]. Use evaluator contract mode on the digest too. Keep diagnostic replay in an ensures-only pure predicate, outside the bounded algorithm. Never use duplicate iteration to decide status. Avoid closure equality [V5], effect-budget frames in VM entrypoints [V13] and reliance on evaluator fallback.

In the tables `Ck` means `Converged` after k changes at the stated vector. Default to cap 64 and x₀=u. Use §14 inputs unless specified. Interpret each SD test’s reference values as required M1 outputs, independently checked before use.

## WM0.1 · Independent rational and integer oracle

55 minutes · about 225 changed lines · snapshot M1

- `game/tools/world_minds_ref.py`
- `game/tools/python-allowlist.txt`

Create only the two game files in the list. Add exactly one line `tools/world_minds_ref.py	oracle` with a literal TAB, following the positive example [V7]. Record the PR rationale for the controller as “independent arithmetic reference for AC-W1 that catches shared backend errors”. Run the explicit line check even before Git tracks the new file.

Build stdlib-only functions for §14 extraction, exact solve, integer step/settle, apportionment, sources, appraisal, support, decay, fixture generation and `--check`. Resolve `design_docs/planned/r3/loop-world-minds.md` from the script path. Also read the adjacent `loop-world-minds-influence.md` for [C183] SD-1 caps and SD-18/19 [V20]. Check common fields against both and require additions in the split, independent of whether the parent later incorporates them. Isolate §14 up to §15, match complete first cells (SD-13 and SD-13b differ), require each scoped case once. Use explicit field captures for inputs, fractions, rounded displays, integer tuples, statuses, rounds, thresholds and refusals. Compare with independently calculated results at the printed precision. Pin any prose-only input assumptions alongside the fixture. Reject missing fields and drift with row-specific diagnostics and nonzero exit. Never populate expected fields from solver output. Emit a stable report of the exact and integer values, including the 256 literals and keyed trace checksum or endpoint for tests. Do not write a generated fixture file.

Use `fractions.Fraction` Gaussian elimination on (I−ΛW)x=(I−Λ)u, including stubborn rows. Solve SD-4 by stationary weights (1/3,2/3), and SD-10’s no-anchor control by the uniform mean. Compute integer steps independently via two floor divisions. Check SD-1 through SD-8, SD-10 through SD-13b including SD-13, and SD-17 through SD-19 in the following tables. Assert SD-1 caps 10/11 separately, including the confirmation count. Compare SD-3’s σ_int 477214 with the u start only. For SD-10 distinguish exact σ≈0.595238 and 0.601602 from the integer results. For SD-13b round the rational vector to (0.813535,0.538650,0.627433) for the document check. For SD-11 also solve the historical 0.2 case without the policy filter solely to verify the quoted (0.312340,0.567229), then require refusal through the filter. For SD-13 compute 2×max(12,20,25)=50, first (1/2)^k < 1/100 at k=7, hence 350 y. The integer analogue is in M2. Do not implement a council scheduler.

For SD-18/19 compute exact changes and quota fractions before applying the integer rules. For SD-6/7 check exact cross-products on the documented cases, both SD-17 phases and 4,000 deterministic seeded networks (e.g. seed 183, 1–5 factions, 0–3 stubborn agents, λ≤0.8, valid budget and random starts). Check step loss against the exact map, every observed fixed/cycle point and every 64-step endpoint. Track repeats separately from the settle algorithm. Report the seed and observed extrema. V24’s historical sample maximum is descriptive. For SD-8 generate L independently with high-precision Decimal, certify rounding via integer powers around each half-unit boundary, compare continuous values separately, search the first threshold crossing and test the clamp. Use rational values for all linear calculations. Skip kernel-only rows explicitly as listed below.

| Test ID | Required observation | One mutation that must fail this row |
|---|---|---|
| REF-doc | Require one row per scoped ID, exact inputs and recomputed §14 fields. Include SD-13 council arithmetic. Missing, duplicate, altered or unparsed expectations must fail with ID and field. | In the oracle council interval replace `2*max(distances)` by `max(distances)`. Expect SD-13, 25 versus 50. |
| REF-rational | Check exact fractions and printed precision, including stationary SD-4 and the SD-11 over-budget mathematical counterfactual. | In the exact anchored solve replace RHS `(1-lam[i])*u[i]` by `u[i]`. SD-1 must disagree. |
| REF-integer | Check integer vectors, both starts, statuses, support, cap refusals, SD-17 parity, decay and bounds against §14. Emit package fixture values. Include SD-1 caps 10/11 and the split’s SD-18/19. | In the oracle repeat branch return `k` instead of `k-1` for rounds. SD-1 must report 11 instead of 10. |
| REF-policy | Require exactly one literal tab-separated allowlist entry and a clean guard. | Change the new line’s role from `oracle` to `unknown`. The guard must reject it. |

### WM0.1 gates

```sh
cd /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter183 && python3 tools/world_minds_ref.py --check
cd /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter183 && make python-guard
cd /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter183 && python3 -B -c 'from pathlib import Path; import sys; sys.exit(Path("tools/python-allowlist.txt").read_text().splitlines().count("tools/world_minds_ref.py\toracle") != 1)'
```

## WM0.2 · Coupled networks, integer iteration and support

50 minutes · about 195 changed lines · snapshot M2

- `sd/packages/social-dynamics/influence_test.ail`
- `sd/packages/social-dynamics/influence.ail`

Implement only these §15 exports in this slice. Keep signatures verbatim and use private helpers for aligned traversal, dot products and the bounded loop.

- `Net={n:int,w:[[int]],lambda:[int]}`, `scale()->int` ensures S and `coupled(w:[[int]])->Net` preserves W, sets n to its order and each λ to S−wᵢᵢ.
- `step(net:Net,u:[int],x:[int])->[int]` reads all rows from the same old vector, computes `mean=dot(row,x)/S` then `(lambda[i]*mean+(S-lambda[i])*u[i])/S`. `weighted(p:[int],x:[int])->int` requires Σp=S and floors once after the full dot.
- `SettleStatus=Converged | CapReached`, `Settled={x:[int],rounds:int,status:SettleStatus}`, `settle(net:Net,u:[int],x:[int],cap:int)->Settled`. Start k=0. Check k==cap before evaluation. Else evaluate y exactly once. Equality returns current x and k as Converged. Otherwise recur with y and k+1. Encode 0≤rounds≤cap, the qualified status rule above, and equality to a private k-fold replay for exhausted results. Never stop on a non-adjacent repeat.
- Require cap 0 to return the input unchanged as CapReached. For SD-1 from u, caps 1,9,10 exhaust at (772000,132000), (737975,130380), (737974,130379) respectively. Cap 11 gives C10. For SD-6/7 use x*=a/b in **unit** fractions, e.g. (583/790,103/790), (1009/1580,3611/7900,821/7900), and SD-17 (1750003/3500000 twice,500003/1000000). Both floors cost <1.8 ppm per step for λ≤0.8S, yielding (x*−9,x*] on repeats and (x*−9.7,x*+0.7) in ppm after 64 steps. Exclude DeGroot from these anchored bounds.
- SD-13 is a kernel timing row. Retain its numerical halving example in the package for AC-W1 coverage without adding any timing API. SD-4 also intentionally bypasses coupling. Neither numerical example assumes convergence in general.

| Test ID | Required observation | One mutation that must fail this row |
|---|---|---|
| SD-1 | Use §14 W, u. Require scale S, n=2, λ=(400000,200000), first step (772000,132000), C10 from u and C12 from zero at (737974,130379). Cap 10 from u gives CapReached at that point, cap 11 gives Converged there, both rounds=10. | In `coupled` use `w[i][i]` for `S-w[i][i]`. |
| SD-2 | With p=(700000,300000) check 660000 at anchors, 555695 at SD-1 integer x. Exact σ=439/790. | In `weighted` replace `dot/S` with `(dot+S/2)/S` (555696). |
| SD-3 | From u C13 (638607,457088,103924), σ=477214. From zero C14 (638606,457087,103923), σ=477213. Anchor σ=570000. Both cross below 500000. | Seed the settle loop with `u` in place of `x`. |
| SD-4 | Construct Net directly with SD-1 W and λ=(S,S). From (900000,100000) require (580000,260000) then C16 (366662,366662) at cap 64. Repeated floor loses ppm against exact 11/30. | In `step` read `S-w[i][i]` instead of the supplied `lambda[i]`. |
| SD-5 | For [[S]] require λ=0, step([u],[x])=[u] on distinct x, then identity every round, C0 from u and C1 from a different start. Include u=0,S and an interior value. | In the anchor term replace `u[i]` by `x[i]`. |
| SD-6 | Use per-component exact fractions for SD-1, SD-3 both starts and SD-17 both phases plus control. Require 0 ≤ aS−bx < 9b for x*=a/b in unit scale. Extend with SD-11 in M3. | In `step` replace `dot/S` with `dot/(S+1000)`. SD-1 drops outside the interval. |
| SD-7 | For λ≤800000 check cap 64 from u, zero, all S and mixed starts on SD-1, SD-3 and SD-17. Check −7b < 10(aS−bx) < 97b and rounds in [0,64]. Include cap 0,1 and SD-1 caps 9,10,11 as below. | Change the loop exhaustion test `k == cap` to `k+1 >= cap`. Cap 1 returns the start. |
| SD-12 | Use §14 two-world W and anchors. Exact (321/380,473/1140), C12 (844736,414911). | In the outer numerator substitute `lambda[i]` for the anchor coefficient `S-lambda[i]`. |
| SD-13 | Exercise only the numeric ρ=1/2 bound. A two-agent Net with first row (500000,500000), second (0,S), λ=(S,0), u=(0,0), x=(S,0) gives 15625 after six steps and 7812 after seven, first below 1%. | Replace `dot/S` by `dot/(2*S)` in `step`. |
| SD-13b | Use §14 cohort matrix and anchors. Require C12 (813534,538649,627432), with component two above 500000. | In `step` use the first row’s λ for each row. |
| SD-17 | Require x₀=(499999,500000,500003) → x₁=(500000,499999,500003) → x₀. Require CapReached at 63 with x₁ and 64 with x₀, rounds equal cap. Control from u C0 at u. | Replace `CapReached` with `Converged` in the exhaustion record. |

### WM0.2 gates

```sh
cd /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter183 && python3 tools/world_minds_ref.py --check
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang check --package .
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test influence_test.ail
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode influence_test.ail
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --package .
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode --package .
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode
```

## WM0.3 · Exact apportionment, similarity and capped sources

60 minutes · about 235 changed lines · snapshot M3

- `sd/packages/social-dynamics/influence_test.ail`
- `sd/packages/social-dynamics/influence.ail`

Add `rowStochastic(weights:[[int]])->Result[[[int]],string]`, `similarityWeights(kin:[[int]],power:[int],self:[int],cut:int)->[[int]]`, `Sourced={net:Net,u:[int],x:[int]}` and `withSources(net:Net,u:[int],x:[int],values:[int],weights:[[int]],cap:int)->Result[Sourced,string]`.

1. Share a private largest-remainder helper. For nonnegative scores and target T use base floor(T·score/total), rank the remainders descending with lower original column index first, add 1 to each of the top T−Σbase eligible columns. Never award to excluded cells. T=0 gives zeros before division. In rowStochastic normalize each row to S. Treat each row independently, including 1×3, 1×2 and varying widths. Only coupled requires a square stochastic result before forming Net. For rowStochastic return Err for an empty matrix, a negative entry or a zero-sum row (including an empty row). Document the safe raw numeric envelope up to S² per score for direct products. Keep larger arithmetic overflow-safe by cancelling factors or using quotient/remainder doubling if needed. Avoid a square check or ppm ceiling for raw proportions.
2. Require aligned, valid ppm inputs to similarityWeights. Kin is supplied, corresponding to S minus mean absolute five-axis distance. Exclude the diagonal. Score peers only when kin[i][j]>cut, by power[j]·(kin[i][j]−cut). Use self[i] on the diagonal and apportion S−self[i] among peers. If total eligible score is zero, use a unit row at i. Require the exact fallback, budgets and exclusions in postconditions. Use cut 600000 in world fixtures.
3. For n original agents and m values require n×m absolute source requests. Require a valid coupled stochastic Net. Return Err before any partial construction for dimension mismatches, negative weights, out-of-range values (including u,x) or cap, and any row sum R exceeding floor(cap·B/S), B=S−wᵢᵢ. Compare each request to the remaining allowance before accumulation. Refuse positive requests at B=0. No clamping. Zero values length with n empty request rows is identity.
4. Preserve diagonal and λ, re-apportion old off-diagonals to B−R, append the exact requests, add m identity rows and zeros for their λ. Postconditions cover every original and new row, n+m, the cap, rescaling, unchanged inputs as prefixes and values as suffixes of **both** vectors. SD-11 uses [[600000,280000,120000],[300000,700000,0],[0,0,S]], λ=(400000,300000,0), u=x=(200000,600000,900000).

| Test ID | Required observation | One mutation that must fail this row |
|---|---|---|
| SD-19 | Require exact S sums and nonnegative cells. Check [[1,1,1]] → [[333334,333333,333333]], [[2,1]] → [[666667,333333]]. Equal above-cut peers at self=899999 give [899999,50001,50000]. Include [[S]], zero cells, a 15-wide matrix and repeated calls. Require Err on [], [[0,0]], [[1,−1]]. | In remainder ranking reverse the equal-remainder index comparison. |
| ROWS-ERR | Require Err on [], [[]], [[0,0]], [[1,−1]], a positive-sum row [2,−1] and any invalid later row. Accept mixed positive row widths. | Remove the negative-entry rejection in `rowStochastic`. [2,−1] must expose the missing Err. |
| SIM | With cut=600000 and self=600000 use row 0 kin to peers (800000,700000,600000), powers (200000,600000,100000), own power 100000. Expect (600000,160000,240000,0). Check all sums, unequal selves, single member, no eligible mass including zero powers and self=S. Include one peer at S with power S and cut 0 to force 10¹⁸. | Replace `power[j]*(kin[i][j]-cut)` by `kin[i][j]-cut`. |
| SD-11 | Unsourced C11 (276450,563139). Add 900000 at [[120000],[0]], cap 300000. Check full matrix, both vectors, n=3, λ and C10 (298088,565604,900000). Require Err at 120001 and 200000. | Change the budget rejection comparison from `>` to `>=`. |
| SD-6-sources | Apply SD-6 and SD-7 checks to SD-11, exact (234/785,444/785,9/10), including x₀=u and starts with different source opinions. | Replace the stubborn row λ of 0 with S during extension. |
| SOURCE-shape | Check values appended in order to distinct u and x, no sources identity, cap zero, cap S, zero budget, aggregate excess, malformed dimensions, negative request, invalid ppm and cap. At B=400001 and cap=300000 accept 120000, reject 120001 including 60000+60001. | In returned `x` replace `x ++ values` by `u ++ values`. |
| SOURCE-round | From row (600000,200000,200000) request two weights 1 and 2. Require (600000,199999,199998,1,2), exact S for every row, unchanged diagonals and original λ, ordered stubborn rows. | Pass `B` instead of `B-totalRequested` to the in-world apportioner. |

### WM0.3 gates

```sh
cd /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter183 && python3 tools/world_minds_ref.py --check
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang check --package .
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test influence_test.ail
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode influence_test.ail
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --package .
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode --package .
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode
```

## WM0.4 · Appraisal, decay, replay and 0.5.0 release checks

65 minutes · about 240 changed lines · snapshot M4

- `sd/packages/social-dynamics/influence_test.ail`
- `sd/packages/social-dynamics/influence.ail`
- `sd/packages/social-dynamics/_smoke.ail`
- `sd/packages/social-dynamics/ailang.toml`
- `sd/packages/social-dynamics/CHANGELOG.md`
- `sd/packages/social-dynamics/README.md`
- `sd/packages/social-dynamics/AGENT.md`

Finish §15 with `gain(v,g,r)->int`, `hit(v,h)->int`, `halfLifeTable()->[int]` and `decay(v,days,halfLifeDays)->int`. All scalar arguments are int. Add assertions for these contracts on both engines.

- **[C183] §15 integer rules** [V20,V22]. Floor the nonnegative change before adding or subtracting. For r≥0 use `v+g*r*(S-v)/(S*S)`, otherwise `v-g*(-r)*v/(S*S)`. Define `hit(v,h)=v-h*v/S`. Require ranges, signed direction, r=0 identity, saturation and full negative equivalence. Avoid truncating a negative division or rounding an intermediate severity.
- **Keyed replay.** Define the same 64-event test in Python and AILANG, no package RNG. Start seed 183 and anchor 375000. At each event advance seed=(48271·seed) mod 2147483647. Let g=1+seed mod 1000000, d=seed mod 366, H=365. Cycle by zero-based event index modulo 4 through full welcome, hit, signed appraisal with r=(seed mod 2000001)−S, and decay. Use a literal 64-element oracle trace from an independent scalar calculation that subtracts a floor for negative losses. Compare at every event including step from the previous x and a second unchanged step. Do not derive the reference from the API under test.
- **Table and clamp.** Embed 256 oracle integers, nearest S·2^(−k/256). In TABLE compare all entries with literal M1 output as well as the structural assertions. Format compactly in groups of 16. Require v∈[0,S], days≥0, H≥1. Take whole=days/H first. At whole≥20 return zero before evaluating any shift. For the fraction compute floor(256·(days mod H)/H) safely over the entire int domain using eight binary digits. At each digit compare remainder t to H−t, subtract H−t if at least as large (bit 1), else double t (bit 0). Then return `((v*L[index])/S) >> whole`. Ensure the clamp and non-increase by comparing against a private raw helper at days−1 for positive days. Test H=days=9223372036854775807 and days=H−1, plus huge days with small H. Inspect control flow for the no-shift guarantee even when the VM would yield zero on a large shift. Expected values for the six SD-8 days below are 1000000,709024,707107,500000,200224,199682. Thus “50 y” uses 18262 days [V19]. Boundary 19H→1, 20H→0 and long gap q=16386→0.
- **Release.** In `ailang.toml` set 0.5.0 and `[release] kind = "feature"` (additive minor, accepted set [V5,V6]). Append only `sunholo/social_dynamics/influence` to the nine modules, update description and ai_summary, retain the IO ceiling. Add nonempty `## 0.5.0` in CHANGELOG. Update README and AGENT.md with import, minimal use, domains, floor and tie rules, source argument order, errors, cycle and cap boundary, tests, verifier limitations and independent session-free scope. Correct stale version or publication language without claiming 0.5.0 is published [V3].
- **Smoke.** Follow relativity’s pure digest approach [V6,V12–V16]. Preserve `smokeChecks`, its test and one-print IO budget. Add a private-module exported pure `influenceDigest()->[int]` with an ensures predicate and a named expected-vector test. Include SD-3 starts, SD-11 extension and rejection, SD-17, rounds and explicit status codes, plus weighted, gain, hit, row normalization, similarity and decay boundaries. Exercise this check alongside the old invariant in main. Keep the existing success text. Compare raw stdout of the two digest runs, including final newline. Require successful commands, nonempty identical bytes, expected vector and the existing OK message from evaluator main. Record verifier breakdown, compile, interface, effects, release, docs, style, test totals, smoke, warnings and quality gates. Treat refutations, missing contracts, changed public signatures or failed attestations as blockers.

| Test ID | Required observation | One mutation that must fail this row |
|---|---|---|
| SD-10 | At g=800000 and r=(800000,200000,−600000) require anchors (820000,580000,260000), spread 560000. All-to-all C7 (743809,572380,343808), σ=595237. Cut C9 (768008,573043,325903), σ=601601. Check spreads 400001 and 442105. | In negative `gain` replace the loss term `g*(-r)*v/(S*S)` by zero. |
| SD-18 | Require gain(333333,250000,700000)=449999, gain(777777,500000,−333333)=648148, hit(333333,300000)=233334=gain(333333,300000,−S), gain(0,S,S)=S and hit(S,S)=0. Check r=0, h=0, hit(1,1)=1 and gain(1,1,−1)=1. | In `hit` use `v*(S-h)/S` in place of `v-h*v/S`. The third fixture becomes 233333. |
| SD-5-stream | Run the keyed replay below twice. At every event compare an independent scalar to anchor, step, settled x and σ. Check final scalar against the oracle. | In positive `gain` change the headroom factor from `S-v` to `v`. |
| TABLE | Length 256, all in (0,S], strictly decreasing, endpoints 1000000 and 501356, sum 184915081 and Σ(k+1)L[k]=21048912651. Verify each value against the oracle. | Decrease L[0] by one. |
| MONO | Check adjacent days across all bins and the clamp, H=256, d=0..5121, v=S. Include v=0 and an interior v on a smaller sweep. Split into bounded chunks. | Swap lookups 1 and 2 in the table index expression. |
| SD-8 | Check H=36525 at 0, 18262, 18263, 36525, 84892, 84893. Check shifts 19,20 and H=3652 gap 233760, plus very large days and H. | Change the clamp guard from `whole >= 20` to `whole >= 19`. |
| SMOKE | In _smoke.ail compare the complete pure digest with oracle literals using a named test and require byte-identical engine output. | In the digest’s SD-17 call change cap 64 to 63. |

### WM0.4 gates

```sh
cd /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter183 && python3 tools/world_minds_ref.py --check
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang check --package .
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test influence_test.ail
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode influence_test.ail
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --package .
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode --package .
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode
cd /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter183 && make python-guard
cd /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter183 && python3 -B -c 'from pathlib import Path; import sys; sys.exit(Path("tools/python-allowlist.txt").read_text().splitlines().count("tools/world_minds_ref.py\toracle") != 1)'
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test _smoke.ail
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode _smoke.ail
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang run --package-dir . --caps IO --entry main _smoke.ail
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang run --verify-contracts --package-dir . --entry influenceDigest _smoke.ail
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang run --package-dir . --entry influenceDigest _smoke.ail
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang run --strict-bytecode --package-dir . --entry influenceDigest _smoke.ail
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && python3 -B -c 'import subprocess as s,sys; run=lambda flags:s.check_output(["/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang","run",*flags,"--package-dir",".","--entry","influenceDigest","_smoke.ail"]); a=run([]); b=run(["--strict-bytecode"]); print(repr(a),repr(b)); sys.exit(0 if a.strip() and a==b else 1)'
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang verify --package .
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang pkg quality .
```

## Out of scope

- SD-9 and SD-14..SD-16 (AC-W2, unrest, witness behavior and cost or performance enforcement)
- Council scheduling, event delivery, seeding and lazy views, plus sim/loop/society.ail (WM1, LL-14)
- worlds 0.7.0 (LL-5)
- crew_core 0.8.0 driftWith (LL-6)
- The sim pin and all consumer integration
- Publishing and Git writes by the executor. The controller handles commits and publication after the judge, subject to the [C183] D-210 amendment and ledger evidence.

## Verification log

Read-only checks from `/Users/voightkampff/dev/sunholo-data/ll3-iter183` in zsh. Results below describe the starting tree, the controller update or in-memory arithmetic. The milestone gates above are future execution instructions.

**V1** · At initial inspection, before [C183] arrived [V20]. Package branch feat/social-dynamics-0.5.0-influence at a8fd3cd. Game branch mission/stapledon-iter183-ll3. Both document comparisons printed 0.

```sh
git -C sd rev-parse --abbrev-ref HEAD; git -C sd rev-parse --short HEAD; git -C /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter183 rev-parse --abbrev-ref HEAD; for f in loop-world-minds{,-influence}.md; do cmp "mission/$f" "/Users/voightkampff/dev/sunholo-data/stapledons-godot-iter183/design_docs/planned/r3/$f"; echo "$f $?"; done
```

**V2** · Parent sections starting 2.1, 2.5 and 14 matched the initial [Q183] split for 4840, 3813 and 10184 characters respectively. Both formulas, AC-W1 and the WM0 row before its split note all returned True.

```sh
python3 -B -c 'from pathlib import Path
p,s=[Path("mission/loop-world-minds"+d+".md").read_text() for d in ("","-influence")]
for a,b in [("#### 2.1","#### 2.4"),("#### 2.5","### 3."),("### 14.","### 16.")]:
 t=p[p.index(a):p.index(b,p.index(a))].strip()
 print(a,len(t),t in s)
for t in p.splitlines():
 if t.startswith(("| AC-W1 ","| **WM0** ","    welcome","    unwelcome")):print(t[:15],t.split(" [Split,")[0] in s)'
```

**V3** · AGENT.md lines 3–4 reserve IO for private smoke and line 28 bounds engine numbers at ±1,000,000,000. Its header says 0.3.0. README says experimental and unpublished. CHANGELOG starts with 0.4.1. Manifest shows 0.4.1, nine modules ending in personality, IO max, ai_summary and fix. Smoke exposes pure smokeChecks with ensures, main with IO @limit=1 and a named overflow test. Both test files use sibling imports, pure fixtures, named boolean blocks and Ok/Err matching.

```sh
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && cat AGENT.md README.md CHANGELOG.md ailang.toml _smoke.ail personality_test.ail relationships_test.ail
```

**V4** · Controller baseline rc=1, 213 tests, 173 passed, 0 failed, 40 skipped, 35 properties never ran (no generator). Quality rc=0, 18/48 verified, 0 refuted, 0 uncontracted exports, PUB016 23 skipped, ✓ no gates.

```sh
cat mission/base/{ailang_test,pkg_quality}.rc; grep -E 'never ran|213 tests|contracts:|PUB016|no gates' mission/base/{ailang_test,pkg_quality}.log
```

**V5** · AILANG v1.0.0, 32083c851ac1938a6a23f580893b5ad7881d5f8a matches the local source revision. Mach-O 64-bit arm64. internal/eval/value.go:17 uses Go int (64 bits on arm64). internal/bytecode/value.go:85 stores int64. internal/vm/vm_arith.go:29 multiplies the integer fields, line 78 traps function or closure equality (RT_EQ_001). internal/pkg/changelog.go:21 lists security, fix, feature, breaking.

```sh
/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang --version; file /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang; git -C ../ailang rev-parse --verify '32083c8^{commit}'; git -C ../ailang grep -n -E 'Int  int64|Value int$|cannot compare function|ReleaseKinds =|l \* r' 32083c8 -- internal/{eval/value,bytecode/value,vm/vm_arith,pkg/changelog}.go
```

**V6** · sd/AGENTS.md:25–27 lists those same four release kinds and a nonempty version section. Relativity 0.15.0 line 52 uses feature for an additive release. AGENT.md:531–533 requires byte-for-byte parity on bubbleDigest(64). Its smoke line 341 exports a pure [float] digest.

```sh
sed -n '25,27p' sd/AGENTS.md; sed -n '3p;52p' sd/packages/relativity/ailang.toml; sed -n '531,533p' sd/packages/relativity/AGENT.md; grep -n bubbleDigest sd/packages/relativity/_smoke.ail
```

**V7** · Makefile:1179 calls sh tools/python_guard.sh. The guard checks tracked Python paths, TAB-separated path/role, existence, permitted roles and script calls. The allowlist requests PR rationale. The final search returned only line 35, tools/lab_stats_ref.py followed by TAB and oracle, the positive control for the absent world_minds_ref entry.

```sh
cd /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter183 && cat tools/python-allowlist.txt tools/python_guard.sh; sed -n '1178,1181p' Makefile; grep -nE 'world_minds_ref|lab_stats_ref' tools/python-allowlist.txt
```

**V8** · Test help says named bodies run on the VM and strict mode fails a body the VM cannot run. Inline tests and properties always use the evaluator. Run help confirms strict implies bytecode and refuses fallback. Runtime contract checking defaults off and is evaluator only (CTR004 with bytecode).

```sh
/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --help 2>&1 | grep -A3 '  --bytecode '; /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang run --help 2>&1 | grep -A1 -E '^  -(strict-bytecode|verify-contracts)'
```

**V9** · Strict base, 213 tests, 173 passed, 0 failed, 40 skipped. 35 properties never ran (no generator). Pipeline rc=1 0, first status is the test process.

```sh
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode 2>&1 | grep -E 'tests:|never ran|Failed:'; echo "rc=$pipestatus"
```

**V10** · 146 tests, 146 passed, 0 failed, 0 skipped. Pipeline rc=0 0.

```sh
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --package . 2>&1 | grep -E 'tests:|never ran|Failed:'; echo "rc=$pipestatus"
```

**V11** · 146 tests, 146 passed, 0 failed, 0 skipped. Pipeline rc=0 0.

```sh
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode --package . 2>&1 | grep -E 'tests:|never ran|Failed:'; echo "rc=$pipestatus"
```

**V12** · OK social dynamics invariants, rc=0.

```sh
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang run --package-dir . --caps IO --entry main _smoke.ail; echo "rc=$?"
```

**V13** · FINDING · rc=1, BC001. _smoke.main is evaluator-only because the bytecode VM cannot push its IO @limit=1 frame. This rules out using main as the strict comparison entry.

```sh
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang run --package-dir . --strict-bytecode --caps IO --entry main _smoke.ail; echo "rc=$?"
```

**V14** · true, rc=0.

```sh
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang run --package-dir . --entry smokeChecks _smoke.ail; echo "rc=$?"
```

**V15** · true, rc=0.

```sh
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang run --package-dir . --strict-bytecode --entry smokeChecks _smoke.ail; echo "rc=$?"
```

**V16** · true, rc=0 with evaluator contract validation.

```sh
cd /Users/voightkampff/dev/sunholo-data/ll3-iter183/sd/packages/social-dynamics && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang run --package-dir . --verify-contracts --entry smokeChecks _smoke.ail; echo "rc=$?"
```

**V17** · Parent §3.3 gives welcome u+g·r·(1−u) and unwelcome u−g·|r|·u. §4.3 gives 5+10 agents and 64 rounds. Parent V15 quotes D-198 upheaval as σ·(1−h).

```sh
sed -n '226,232p;294,296p;779p' mission/loop-world-minds.md
```

**V18** · Read-only arithmetic check. SD-1 steps 9, 10 and 11 gave [737975,130380], [737974,130379], [737974,130379]. SD-17 steps 1 and 63 gave [500000,499999,500003], steps 2 and 64 gave [499999,500000,500003].

```sh
python3 -B -c 'for name,w,u in [("1",[[6,4],[2,8]],[900000,100000]),("17",[[2,7,1],[7,2,1],[0,0,10]],[500000,500000,500003])]:
 x=u if name=="1" else [499999,500000,500003]
 for k in range(1,65):
  x=[((10-r[i])*(sum(a*b for a,b in zip(r,x))//10)+r[i]*u[i])//10 for i,r in enumerate(w)]
  if k in (1,2,9,10,11,63,64):print(name,k,x)'
```

**V19** · Read-only arithmetic check. Days 18262 and 18263 gave q=127 and 128, outputs 709024 and 707107. Days 84892 and 84893 gave 200224 and 199682. The long gap gave q=16386 and zero. Shifts 19 and 20 gave 1 and 0. Table endpoints 1000000 and 501356, length 256, sums 184915081 and 21048912651.

```sh
python3 -B -c 'from decimal import Decimal as D
L=[round(10**6*D(2)**(-D(i)/256)) for i in range(256)]
for d,h in [(18262,36525),(18263,36525),(84892,36525),(84893,36525),(233760,3652),(36525,36525),(19,1),(20,1)]:
 q=256*d//h
 print(d,h,q,0 if q>=5120 else L[q%256]>>(q//256))
print(L[0],L[-1],len(L),sum(L),sum((i+1)*v for i,v in enumerate(L)),84893/365.25)'
```

**V20** · Later recheck, split=0 against mission/loop-world-minds-influence-C183.md and parent=0 against the original parent. Added lines include SD-1 caps, SD-18, SD-19, the revised settle status, §15 Integer rules, §17 boundaries and the conditional publication gate in V14. The full comparison command follows.

```sh
cmp mission/loop-world-minds-influence-C183.md /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter183/design_docs/planned/r3/loop-world-minds-influence.md; echo "split=$?"; cmp mission/loop-world-minds.md /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter183/design_docs/planned/r3/loop-world-minds.md; echo "parent=$?"; diff -U0 mission/loop-world-minds-influence{,-C183}.md | grep '^+'
```

**V21** · Only --strict-bytecode matched, the positive control. No contract or verify flag in test help. See the split’s V29 and run help [V8].

```sh
/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --help 2>&1 | grep -iE 'contract|verify|strict-bytecode'
```

**V22** · SD-18 arithmetic 449999, 648148, 233334. SD-19 remaining budget division (50000, 1).

```sh
python3 -B -c 'S=1000000; print(333333+250000*700000*(S-333333)//(S*S),777777-500000*333333*777777//(S*S),333333-300000*333333//S,divmod(S-899999,2))'
```
