# LL-5 · R3-LOOP-WORLD-MINDS-UPHEAVALS · iteration 185

Deliver the pure, additive `sunholo/worlds` 0.7.0 history API and an independent game-side oracle in **one executor run, 110 minutes, approximately 840 changed lines**. Follow [the approved design](loop-world-minds-upheavals.md) at `e3ac7dbd`, including [Q185] and the superseding [C185] corrections. D-208 fixes the two streams. A caller owns both keys. A world's base events survive every window split and every unrest level.

## Day 1 · one sequential run

| Step | Minutes | Lines | Red first, then exit condition |
|---|---:|---:|---|
| M1.1 | 0–30 | 250 | Declare independent expected rows, implement the reference, pass AC-U6 and AC-U7. |
| M1.2 | 30–60 | 250 | Add 12 tests before the checked reader (120 test, 130 source). Run AC-U1 and AC-U2 on those 12. |
| M1.3 | 60–90 | 230 | Add 15 tests before composition (130 test, 100 source). Run AC-U1 and AC-U2 on all 27. |
| M1.4 | 90–110 | 110 | Add 7 tests (80 test, 30 documentation and metadata). Pass AC-U1 through AC-U7 on final files. |

Each step depends on the preceding one. Intermediate file runs establish progress only. The estimates use the design's 230 source, 330 test and 250 oracle lines plus release edits. The last three worlds changes (0.4.0–0.6.0) added 585, 148 and 489 lines on Dec 14, about 407 per change. LL-4 budgeted 130 minutes for 890 lines across four runs. Allow time for the interpreter in the last step. V28 reports 107 s for the 158 existing tests and 12 s on the strict VM. Risk is highest in the cell bounds, failure order and runtime.

### Roots and scope

- **G** (`game/`) is `/Users/voightkampff/dev/sunholo-data/stapledons-godot-iter185` on `mission/stapledon-iter185-ll5`.
- **P** (`pkgs/packages/worlds/`) is `/Users/voightkampff/dev/sunholo-data/ll5-iter185/pkgs/packages/worlds` on `feat/worlds-0.7.0-upheavals` from `f902da2`. Build here. The package repository's main branch has an older version.
- Put the pinned v1.0.0 runtime first for every gate with `export PATH="/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin:$PATH"`. `AILANG prompt version loaded: v0.16.21` is the teaching prompt version.
- Reuse audit · `ailang pkg search worlds`, `ailang pkg info sunholo/worlds` and `ailang pkg docs sunholo/worlds` are **UNINFORMATIVE UNDER SANDBOX**. The design and local 0.6.0 source fix the target. M1.1 uses no package (independent calculation). M1.2–M1.4 contribute to `sunholo/worlds`. Its existing `historyOf`, `stateAt` and `epochs` provide epochs only. Preserve them, every prior export, `sunholo/celestial` 0.7.1, the lock and the effect ceiling.
- Keep this truth-side in `history` under firewall R3. No player choices, forecasts, new pacing, playtests or kernel changes here. Use the design's 0.5 kind share and technological interval. The caller supplies other rates. Defer the sim pin, world identity, stateful U, hits, schisms, opinion dynamics and consumer error handling to their own work. No LL-6 changes. No human-decision gate. Controller owns commits, evaluation coordination and AC-U8.

### Test protocol

The tables name **34 AILANG tests across 20 design IDs**. Each first column is one literal `test "…"` name in P/`upheaval_test.ail`. Use small pure helpers with local `./history` and `./dial` imports. Each of the 33 rows except UH-14 also names a Python check prefixed by `oracle `. UH-14 is an actual backend comparison with an additional sentinel. The executable examples are these tests. No separate demo module or new effects. Runtime postconditions go on the two stream producers. Use named tests for strict execution.

Capture the missing symbol or failed assertion before implementing each new path. For behavior already present, show the red case with the listed mutation in a disposable copy. Each mutation changes one computed expression in that language, leaving expected fixtures intact. For each negative control start green, require the named assertion to fail, discard the change and confirm green. A compile error or a different test failing alone does not count as a mutation kill. The controller can replay these controls independently. Never commit mutations or run Git writes in the executor.

Use exact full records and error payloads from the corresponding design row, including every time, origin, kind, hit and keep. Do not compare rounded displays. Unless overridden, use base key 185, candidate key 186, rate 0.005 and [0,1024). Let D = 2^40, L = 2^19, g = 2^-13, e = 181.5513916015625 and s = 2^-1074 (assert s > 0 and s/128 = 0). An event marked R hits for 500000 ppm, D for 300000 ppm.

## M1.1 · Build the independent oracle and allowlist it

In G create `tools/world_upheavals_ref.py` and add exactly `tools/world_upheavals_ref.py	oracle` to `tools/python-allowlist.txt`. The reason for the allowlist entry is independent detection of shared engine errors.

1. Write the expected tables, identities, error values and required names first. Make `--check` reject missing or extra rows. Implement from the design text alone in stdlib Python. No game or package imports, subprocess, generated fixtures, file writes or reading actual AILANG outputs.
2. Use unsigned 64-bit masks after arithmetic, logical shifts and the top 53 bits of SplitMix64 from state mix64(key). Model Ok and all six Err causes. Implement §§2–7 including clip, injection and both joins. Independently bound reads with exact endpoint integer ratios. Check actual visited cells against the ascending range through the first error, enforce slot order and forbid unused reads. Check at most 4097 cells, −2^33 ≤ c < 2^33, −2^53 ≤ n < 2^53 and t·8192 = n.
3. Recompute UH-1…13 and UH-S1…S6, including every subcase, fault and observed statistical total. Compare exactly, report ID, actual and expected, exit 1 on mismatch. Resolve any discrepancy explicitly with the controller. No fitting constants to implementation output.
4. Track the minimum absolute gap between every valid count draw and each CDF threshold tested. Require it above 10^-12 for AC-U6 because Python libm and Go exp may differ by one ulp. **Only** UH-11's final 1−2^-53 input is exempt. Report its count without enforcing Python equality. Enforce the design's 64 on both AILANG engines under UH-14. Keep 0.999999999 guarded.
5. Pass AC-U6 and AC-U7. Confirm the allowlist line explicitly while the script is untracked, since the guard enumerates tracked Python files.

## M1.2 · Validate windows and implement checked cell reads

Write these tests first in new P/`upheaval_test.ail`. In that file alone copy `shr`, `mix64`, `splitmix64`, `unit53` and their helpers `golden`, `mulA`, `mulB`, `top53` from G/`sim/rng.ail` as private definitions. Use `testSource(key) = \i. unit53(splitmix64(mix64(key), i))`, including negative indices. Never import game code into the package or put an RNG in production.

Then extend P/`history.ail` using exactly §7's signatures. Import `std/result (Result,Ok,Err)`. Add all seven types with the specified constructors and Eq derivations, 12 constants, `upheavalStream`, `unrestCandidates` and `keeps`. Green span counts and unread controls require real streams in this step. Leave combined calls and their error precedence for M1.3.

- Reject nonfinite Start, nonfinite End, reversal, then invalid rate, in order. Use `x - x == 0.0` for finiteness. Clamp to [−D,D], return Ok empty on empty intersection, then reject spans > L with actual clamped length. Read nothing before validation.
- For each endpoint x take integer c = floor(x/128), decrement if 128c > x. Start at corrected c0. Stop before corrected c1 plus one iff 128c1 < t1. Scan ascending. Read 256c first. Use λ = (factor × rate) × 128.0 and one exp per stream. Start with exp(−λ), then multiply by λ and divide by j in order. Take the first k in 0…63 with u < F(k), else 64.
- For k=1…count read offsets k, 64+k and, only for candidates, 128+k. Validate each in [0,1) immediately, including NaN rejection. Fail at the first faulty read with exact cell, absolute index and draw tag, even for an event later filtered out. No speculative draws. Revolution iff kind draw < 0.5. Floor keep × 10^6 and cap at 999999. Reject invalid U, otherwise compare keepPpm < U.
- Compute q = min(floor(position × 2^20), 2^20−1), then n = c·2^20+q in int64 before converting and dividing by 8192. Sort each cell by (q,k), retain ties, filter half-open, and join in cell order. Use bounded helpers and linear accumulation. Both producers need runtime `ensures` over Ok lists for window membership, nondecreasing t, allowed hit ppm and, for candidates, keep range. Preserve errors. No SMT claim.

| Named test | Assertions from the design | Single mutation that must fail this test |
|---|---|---|
| UH-1 constants | Check all 12 §7 values in order against literals, including grid 1048576 and span 524288.0. | Set maxUpheavalSpanYr to 2^20. |
| UH-2 endpoints | (10,10) is Ok empty. Check (10,5), all five nonfinite pairs and both NaN-rate precedence cases, including exact endpoint and reversed payloads. | Check rate before endpoints. |
| UH-2 rates | Each of 0, −0.005, NaN, +∞ and 0.03125000001 on both [0,1024) and [10,10) gives BadRate. | Return Ok empty for equal endpoints before rate validation. |
| UH-2 span | [0,L) and [−0.5,L−0.5) give 2667 each in 4096 and 4097 cells. [0,L+1) gives OversizedWindow(524289.0). | Raise the accepted span to 2^20. |
| UH-2 clamp | [0,1e300) errors with D. Start D−L or D−L−1, end D+1000 gives 2615 or error 524289.0. [2D,4D) is Ok empty. | Compare the raw span before clamping. |
| UH-9(a) base draws | Patch 185 at 256 with NaN or 1, 257 with NaN, 321 with −0.25. Require cell 1 and CountDraw, PositionDraw, KindDraw respectively. All ones fails at (0,0,CountDraw). | Report KindDraw for a failed position read. |
| UH-9(b) candidate draws | Patch 186 at 0 or 1 with NaN, 65 with 2, 129 with NaN or 1. Check all four draw tags in cell 0. | Report PositionDraw for a failed keep. |
| UH-9(c) unread | NaN separately at 258, 322, 456 and base keep 385 preserves all six UH-3 records. Candidate 130 preserves UH-7. | Validate the next unused position when the count is 1. |
| UH-9(d) boundary | NaN at 256 gives Ok empty to 128 and cell 1 count error to 128+g. | Use floor(t1/128)+1 as the exclusive upper cell. |
| UH-9(d) tiny | NaN at 0 over [0,s) and [−1,s) gives InvalidUniform(0,0,CountDraw). | Use uncorrected float ceil(t1/128) as the exclusive upper cell. |
| UH-9(f) keeps | For the first UH-7 candidate require BadUnrest(c.t,1000001) and Ok(true) at 1000000. At U equal to keepPpm require Ok(false). | Clamp U above a million to a million in keeps. |
| UH-11 counts | In [0,128) vary only draw 0. At Earth rate, draws 0, 0.6, 0.9, 0.99 give 0, 1, 2, 3. At 1/32, 0.999999999 gives 21. Other draws 0.5 give only Disasters at 64. Include the final saturation probe per UH-14. | Use ≤0.5 for Revolution. |

## M1.3 · Prove the window law and compose clipped and thinned streams

Start with the following tests in P/`upheaval_test.ail`. Copy the module-private `allTech()` and `us()` from P/`history_test.ail` lines 9–10 into the new test file. Do not import them or edit the old tests. Construct the two histories with `historyOf(allTech(), habitable, us())`.

In P/`history.ail` finish §7's 23 functions with `mindSpan`, `upheavalsIn`, `keptUpheaval`, `upheavalsWithUnrest`, `injected`, `mergeUpheavals`, `mergeStreams` and `appendStreams`. Validate the caller's window before clipping to [techT,endT). A missing mind or empty intersection reads nothing. Check base errors before candidate errors, and both before evaluating U at each candidate in time order. Convert retained candidates to UnrestStream. Stable merge takes the left list first on ties. Append concatenates. Both result operations return the first error, left before right.

For UH-5 patch NaN at {256}, {257}, {321}, {0}, {1024}, {2304} and {256,1024}. Cross each with (−1000,0,3000), (0,128,1024), (0,e,1024), (100,130,300), (0,0,1024), (0,1024,1024), (129,300,2000). Use all 49 listed pairs plus seven distinctly labelled supplemental cases as proposed below, subject to the controller's mapping. Run the entire matrix for both keys and the combined call at U=250000. Require whole = joined halves including the first error for base and candidates (use a typed test helper for candidate concatenation). For combined, require identical Ok lists or errors on both sides of the equality. Different error identities are allowed only for faults in distinct sources. Apply exact splitting to clipped streams too. Compare only within the whole-window span bound. Longer spans use consecutive calls and appendStreams.

Use UH-5's craft with 0→0.6, 1→0.0, otherwise 0.5. UH-8's tie uses 0→0.6, 1→0.25, 65→0 for base and 0→0.3, 1→0.25, 65→0.9, 129→0 for unrest, otherwise 0.5. Re-run AC-U1 and AC-U2.

| Named test | Assertions from the design | Single mutation that must fail this test |
|---|---|---|
| UH-3 base | Exact six UH-3 records from cells 0…7, all BaseStream. Poison the next count as a read control. | Scale grid ticks by 1/16384 instead of 1/8192. |
| UH-4 signed | Exact 20 records over [−1000,3000), including the four negative times and all ten after 1024. | Start scanning at max(0,c0). |
| UH-5 cuts | Compare UH-4 with appendStreams of the halves at −1000, 0, 128, 256, e, e+g, 777.7, 3000. At e the event belongs to the right half only. | Include t == t1 in the filter. |
| UH-5 faults | Run the fault matrix below on base, candidates and combined. Match exact errors for single streams and the §3 result law for combined. | Make appendStreams discard a right Err after a left Ok. |
| UH-5 tiny positive | craft on [−1,s) gives just 0 D. Split [−1,1) at s, check both lists and their join. | Use uncorrected float ceil(t1/128) as the exclusive upper cell. |
| UH-5 tiny negative | With NaN at −256 require (−1,−256,CountDraw) on [−s,1). Unpatched [−s,0) and [−s,s) are Ok empty. | Remove the decrement when 128c > t0. |
| UH-6 quiet | For k=1…1000 compare successful U=0 results with the entire base stream at k, using candidate key k+1000000. | Retain every candidate at U=0. |
| UH-7 candidates | Exact 13 ordered (t,kind,hPpm,keepPpm) for 186. At U=1000000 all convert to UnrestStream and merge with the six base records for 19. | Read keep at 64+k instead of 128+k relative to 256c. |
| UH-8 thinning | At 250000 keep UH-7 ordinals 4,7,10,12. For the step from 0 to 1000000 at 500 keep 10…13. Check both full ten-record merges and both cuts at 324.3480224609375 and 600. | Evaluate unrestAt at t0 throughout the call. |
| UH-8 tie | Use both crafted UH-8 sources in [0,128). At 250000 check 32 R base then 32 D unrest. At 0 only base remains. | Pass kept before base to mergeUpheavals. |
| UH-9(e) propagation | Base 256 and unrest 129 NaN, singly and together, base wins. Check UH-12 clip propagates 256. For mergeStreams and appendStreams test Err/Err and Ok/Err with distinct errors. | Prefer the candidate error when both source calls fail. |
| UH-9(f) bad unrest | U=1000001 and −1 fail at 31.9552001953125. Step 250000 to 2000000 at 500 fails at 570.0528564453125. Require actual U in each BadUnrest. | Clamp unrestAt into [0,1000000] before keeps. |
| UH-10 extremes | Check all UH-10 times and kinds, top clamped vs exact (3), top cell at cap rate (4), bottom clamped (1). Verify integer ticks and poison the outlying cells. | Clamp the domain at D−128 on the positive side. |
| UH-12 clip | Check Some((0,10000)), UH-4 suffix of 16, None and Ok empty for barren. With barren require Start for (NaN,10) and OversizedWindow(524289.0) for [0,L+1). | Return Ok empty for None before validation. |
| UH-13 injection | Merge UH-3 with the specified Coup at 301.3450927734375 and Schism at 2000, both Injected. Check eight records, base Disaster before Coup, Schism last and same Ok mergeStreams result. | Take the right record first at equal t. |

## M1.4 · Check distributions, backend parity and additive release readiness

Add these rows to P/`upheaval_test.ail` first. Use deterministic key ranges and reject any Err in statistical samples. AILANG checks 4σ against theory. Python checks the full, exact observed totals. UH-14 requires both engines to pass every identical named row, including UH-2 and UH-9 errors, subnormals, ties and saturation.

| Named test | Assertions from the design | Single mutation that must fail this test |
|---|---|---|
| UH-S1 mean | k=1…10000, [0,200). Mean 1 ±0.04, oracle 9993/10000. | Double λ for the base count. |
| UH-S2 empty | Same keys and window. Empty fraction exp(−1) ±0.01929, oracle 3650/10000. | Force a minimum count of one per cell. |
| UH-S3 full | Same keys and window, second key k+1000000, U=1000000. Mean 4 ±0.08, oracle 40409/10000. | Use candidate factor 2. |
| UH-S4 kept | [0,1000), keys 1000001…1002000, U=250000. Require M>0 and kept within 4√(0.1875M) of M/4. Oracle 7529/30318, bound ≈301.6 events. | Invert the keep comparison to ≥. |
| UH-S5 kinds | [0,1000), keys 1…2000. Require M>0 and Revolutions within 4√(0.25M) of M/2. Oracle 5121/10066, bound ≈200.7 events. | Move the Revolution threshold to 0.6. |
| UH-S6 straddle | k=1…10000, [100,156). Mean 0.28 ±0.02117, oracle 2817/10000. | Only scan the cell containing t0. |
| UH-14 backend sentinel | Run the last UH-11 input at 1/32 with u0=1−2^-53, others 0.5. Require 64 Disasters at 64 on each backend and recheck representative Start and KeepDraw errors. Compare the full test roster separately. | Return 63 on CDF exhaustion. |

### Runtime and release risks

- Time individual statistical rows on each backend. Only if **that row takes over 10 s** on either may its 10000 keys drop to the first 2500. State measured time, N and revised 4σ in that row. New half-widths are 0.08 (S1), 4√(p(1−p)/2500) ≈ 0.0385783 for p=exp(−1) (S2), 0.16 (S3) and 4√(0.28/2500) ≈ 0.0423320 (S6). Keep the original full oracle checks. S4 and S5 already use 2000 keys and realised M. See the controller question below. Never adjust a bound in response to a statistical miss.
- Update P/`CHANGELOG.md` under `## 0.7.0` with the API, Design assumptions, record, rate, cap and all four tail probabilities, source contract, thinning, six error causes and long-span split. In P/`ailang.toml` set version 0.7.0, retain `[release]` kind `"feature"` with comment “0.7.0: keyed upheaval stream and unrest thinning from caller-supplied uniform sources (LL-5, D-208); additive, 0.6.0 bits unchanged”. Extend ai_summary by one sentence retaining “No RNG or I/O in public modules”. In P/`AGENT.md` extend the history entry with the indexed draws including reserved offsets 193…255, negative cells and the Ok-empty versus mandatory Err propagation contract.
- Record exit codes, test names, totals, fallback counts, timings, both byte comparisons and quality findings. Require 158 previous passes plus 34 named additions on each backend, zero new named skips or strict fallbacks. Account separately for any derived contract properties with no function generator (V28). A PUB gate or engine disagreement is a finding for the controller and upstream reporting. No bypass.

## Acceptance commands

Run each command with the pinned PATH above. These are future gates. Planning calculations are not acceptance evidence. Label sandbox results touching caches or sockets **UNINFORMATIVE UNDER SANDBOX** for controller rerun.

### AC-U1 · P

```sh
ailang test upheaval_test.ail
```

### AC-U2 · P

```sh
ailang test --strict-bytecode upheaval_test.ail
```

### AC-U3 · P

v1.0.0 refuses package-wide strict checking. Keep the two single-file checks and the separate package check for STRICT_FALLBACK_001.

```sh
ailang check --package .
ailang check -strict-bytecode history.ail
ailang check -strict-bytecode upheaval_test.ail
ailang test --package . --strict-bytecode
ailang test --package .
```

### AC-U4 · P

```sh
git diff --stat f902da2 -- '*_test.ail'
git diff --numstat f902da2 -- history.ail
```

For each entry below run in **both P and a fresh scratch copy** of `~/.ailang/cache/registry/sunholo/worlds/0.6.0` with P’s `ailang.lock` copied into it. Never write into the cache. Use `a` for 0.6.0 stdout and route P stdout to `b` in that same scratch directory. Run `cmp a b` there after each pair. The smoke command uses the same capture convention.

```sh
ailang run --strict-bytecode --entry unchangedProbe unchanged_probe_test.ail > a
cmp a b
ailang run --strict-bytecode --caps IO --entry main _smoke.ail
cmp a b
```

### AC-U5 · P

```sh
ailang pkg quality .
ailang lock --check
```

### AC-U6 · G

```sh
python3 tools/world_upheavals_ref.py --check
```

### AC-U7 · G

```sh
make python-guard
```

For AC-U4 inspect deletions as well as counts. No old test may change. The only test addition is `upheaval_test.ail`. Git diff omits untracked additions, so inspect its presence now and have the controller repeat the diff once tracked. Allow at most three deletions in `history.ail`, solely extended imports. Add the result import as a new line. Compare raw, nonempty stdout from successful runs, independently for each entry. V24's reference sizes are 311423 bytes for the probe and 1638 bytes (17 lines) for smoke. The JSON gates include scratch setup and redirections. AC-U5 requires exit 0 with no PUB gates and no lock rewrite.

**Stop after AC-U1 through AC-U7.** AC-U8 is outside the executor sprint. Only the controller handles the dry run and publication after all seven gates and independent evaluation by a different judge scoring ≥70. Apply the design's closed OQ-U4 ruling and release order, including registry confirmation. No executor publication, commit or sim pin.

## Questions for the controller

These are planning calculations against the printed fixtures. Preserve the approved values and record any controller ruling alongside the affected checks.

1. **UH-5 fault count.** The text gives six single-index faults and one double fault, crossed with seven triples. That is 7×7 = 49, while UH-5, V27, V28 and the oracle require 56. Which eighth case was intended? Proposed supplement pending reconciliation is an eighth cut (−1000,256,3000) across the same seven patches. Report 49 specified + 7 supplemental separately. Do not claim to have recovered the spike's missing inputs.
2. **Oracle minimum.** Are the V20 minima meant only for a subset? At λ=4, F(20)≈0.9999999980769413 and F(21)≈0.999999999653601. UH-11's guarded u=0.999999999 lies about 6.53601×10^-10 from F(21), below both quoted minima (9.10×10^-5 deterministic and 1.16×10^-6 overall). Even UH-2's high span at c=8589934457 gives |0.864745328135948−0.8647595754305997|≈1.42473×10^-5. Keep the 10^-12 gate and report measured minima by subset and overall. Only the last UH-11 draw is exempt.
3. **Lower domain endpoint.** Should §2's strict |t| < 2^40 read −2^40 ≤ t < 2^40? At c=−2^33 and q=0, n=−2^53 and t=−2^40 exactly. Retain the inclusive start and add this crafted case to UH-10 alongside the printed keyed values.
4. **Slow S4 or S5.** The risk table says cut N to 2500, but each starts at 2000. If either exceeds 10 s, what smaller N should apply? Keep 2000 and report the timing unless the controller specifies a reduction. Recompute the 4σ expression using the resulting M for any approved cut.

## Controller rulings on the planner's questions [C185]

Iteration 185's controller, from the design doc's own spike (`/tmp/uh185/spike4.py`, lines 136–147) and the doc's text:

- **R1 · UH-5's 56 cases.** The eighth fault set is the **no-fault control `{}`**: the spike loops over `{}`, `{256}`, `{257}`, `{321}`, `{0}`, `{1024}`, `{256, 1024}` and `{2304}` (NaN at those indices) × the 7 cuts = 56. Each case asserts the law for `upheavalStream` and `unrestCandidates` (key 186's source with the same patch), and for `upheavalsWithUnrest` at U = 250,000 equal `Ok` values and equal `Err`-ness.
- **R2 · The exp guard and UH-11.** The doc's reported minima (9.10 × 10⁻⁵ and 1.16 × 10⁻⁶) are over the keyed-source rows. UH-11's crafted u0 values sit near the CDF thresholds by construction (6.5 × 10⁻¹⁰ at u0 = 0.999999999), so UH-11 is excluded from the reported minima. The 10⁻¹² guard applies to every row; only UH-11's u0 = 1 − 2^-53 case is exempt (the doc already says it is held to VM = interpreter, not to the oracle).
- **R3 · The domain's lowest point.** Yes: the bottom cell's q = 0 event is at exactly −2^40 (−2^33 × 2^20 / 2^13), which the domain |t| ≤ 2^40 and the clamp [−2^40, 2^40] include. Events lie in [−2^40, 2^40); assert the bottom cell's q = 0 time is −1099511627776.0 in the oracle.
- **R4 · Cutting a slow statistical row.** Only if a row takes over 10 s on either backend: halve its N (S1–S3, S6: 10,000 → 5,000 keys; S4, S5: 2,000 → 1,000 keys), recompute the expected value, sd and 4σ bound for the new N, and state the cut, the timing and the new bound in the test row and in the sprint JSON notes. Never widen a bound without halving N.
- **Publishing (AC-U8) is the controller's**, after the independent evaluation, as the plan says.
