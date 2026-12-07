| Pillar | Relevance | Score | Alignment |
|---|---:|---:|---|
| Choices Are Final | + | 0 | Require byte-identical crew recordings and journey replays under both release pins. |
| The Game Doesn't Judge | 0 | 0 | Release packaging leaves dialogue and judgement outside the change. |
| Time Has Emotional Weight | + | 0 | Require the same clock and crew outcomes in the replay goldens. |
| The Ship Is Home | ++ | +1 | Land the measured reduction in decision-day CPU work (V8). Frame timing gets a separate follow-up. |
| Grounded Strangeness | 0 | 0 | The release changes list access and the cost of canonical JSON sorting. |
| We Are Not Built For This | 0 | 0 | Require the existing crew outcomes, including the crossing and stand-down, to replay byte for byte. |
| Hard sci-fi authenticity (spec) | 0 | 0 | Keep the physics package pin and check existing strict VM and parity results. |
| **Net** | | **+1** | **Go under Mark's attended D-172 C.** Scores use the [iteration 109 pillar table](m4-7av-sortedjson-keyed-sort.md#game-vision-alignment) as the local reference (V1). |

# M4.6 row 7av — Publish and pin the decision-day sort fix

**Status:** Planned · Revised in iteration 141 for rows 7bh and 7bi under D-179 default A and D-172 C · Quorum rounds 3–4 in iteration 141 (round 4 closed under the narrow-refinement carve-out); M1–M2 pending · See [iteration 141 revision](#revision-iteration-141) and [iteration 140 controller findings](#controller-findings-iteration-140) · **Release:** R1 · **Priority:** P1<br>
**Planner-Lane:** codex:gpt-6.2-sol  
**Implements:** [D-172 C and Guardrails](../../stapledon-mission.md#decision-ledger), [iteration 109 follow-up F2](m4-7av-sortedjson-keyed-sort-report.md#not-done-by-design-or-follow-ups), and the package step toward [M4.6 AC12](m4-first-journey.md#m46-physics-gates-renders-and-bench) in [R1 foundations](https://github.com/sunholo-data/stapledons-design/blob/main/roadmap/r1-foundations.md). Relevant canon is the [journey system](https://github.com/sunholo-data/stapledons-design/blob/main/features/phase3-gameplay/journey-system.md) and [crew assignments](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/crew-assignment-system.md). Physics reference is the [relativity specification](https://github.com/sunholo-data/stapledons-design/blob/main/physics/relativity-spec.md).  
**Depends on:** [ailang-packages #206](https://github.com/sunholo-data/ailang-packages/pull/206) at `2935883`, [#207](https://github.com/sunholo-data/ailang-packages/pull/207) at `3f44661`, package main `f16eec7`, game `d1c9f147`, the game runtime v0.56.1, and validator release v0.64.1 (V23–V24).<br>
**Estimated:** Crew rehearsal adds 77 lines and removes 22 across the accessor, contracts, tests, release metadata and lock (V26). The game pin changes two manifest lines and regenerates the lock. Five milestones.

## Problem and scope

Iteration 108 measured 62.6–64.8 ms in the VM decision-day step. Iteration 109's scratch pin measured 43.5–45.1 ms with the keyed sort (V8). The game has two direct pins, and the old crew package requires social_dynamics 0.4.0 exactly. Moving the social pin alone reproduces a version conflict (V5, V11). Package main has migrated crew's list accessor to `nthOr`, which fails on the game binary. Reverting to `nth_or` would fail on the observed 1.0 binary (V4, V6).

Release social_dynamics 0.4.1, release crew_core 0.6.1 against it, then pin both in the game. Prove the existing outputs byte-identical and re-measure the headless step. D-172 C is the explicit publish grant for these two versions and applies the relativity publish gate (V1). The O3 design follows separately. The M4.6 AC12 GPU re-bench is a follow-up. The headless measurement has a reporting requirement and no performance threshold for merge (V1, V8).

## Design

### M1 — Prepare the two release trees and prove the scratch pins

Use the social package subtree at PR head `2935883` byte for byte. Prepare the crew candidate against `f16eec7` plus the existing M1 delta. Land the crew candidate from package main after #206. The only function body change remains the portable cohort accessor in `packages/crew-core/cohorts.ail` (V4, V6–V7).

```ailang
import std/list (map, length, filter, any, contains, head, flatMap, foldl, take, drop, range, zip, nth, reverse)
pure func at(xs: [int], i: int) -> int = match nth(xs, i) { Some(v) => v, None => 0 }
```

Leave the intervening declarations and the existing Option imports in place. Both old aliases delegate to `nth` and select the default on `None` (V7). The probe exercises present positive, negative and zero values, an empty list, a negative index, the first absent index, and a very large index. For release support, declare `ailang = ">=0.56.1"`. This raises the declared floor from 0.54.0 to the oldest runtime on which this release is gated. The observed 1.0 run is a compatibility check for one build. The patch can ship from current package main with the portable accessor in both main and the registry.

Set crew `version = "0.6.1"`, `"sunholo/social_dynamics" = "0.4.1"`, and `kind = "fix"` under `[release]`. The dependency line has no trailing comment. Put the following section under `# Changelog` and above `## 0.6.0`, with blank lines separating sections. Preserve the line breaks for the registered tarball digest.

```markdown
## 0.6.1

Use social_dynamics 0.4.1 for canonical JSON sorting. Read cohort list
elements with std/list.nth and preserve the zero default for missing indices.
The minimum supported AILANG version for this release is 0.56.1.

Correct contracts for trait deltas, resource withdrawals, duty labels and
scenario getters. The functions still return the same values. Add tests
for the verifier's counterexamples.
```

#### Absorb #207 in the release branch

The scratch merge preview is clean. It keeps main's later cohort accessor commit and includes all four #207 paths (V25). V verifies both #207 fixes on that preview, including its `take` expression. The other five witnesses remain (V25). Keep the shared version bump in the evaluated release branch so it includes all fixes. Use #207's `ruleSource` hunk byte for byte and credit it in the release PR. Keep the existing `yieldsOf` body and narrow its contract. The release owns the single `0.6.1` manifest bump and changelog entry. Close #207 as superseded with a link after the evaluated release PR lands and its registry identity passes (N5).

#### Exact contract edits and witness tests

Replace the seven contract lines below and keep their trailing `=` and function bodies. In `codec.ail`, change the list import to `import std/list (length, filter, any)`. For a decoded scenario, `readYields` limits each work recipe to four yields, `assemble` rejects duplicate recipe IDs and flattens only the work yields, and `sim/crew.ail` uses `decodeScenario`. This accounts for the original decoder invariant. The exported getter also works on directly constructed records, where filtering can return more than four results. Preserve that behavior and the input order (V26).

| Module and function | Current contract | Runtime-replayed witness shape (V26) | Revised contract |
|---|---|---|---|
| `codec.traitDelta` | `ensures { result >= 0 - 12 && result <= 4 }` | `DeniedRelief`, neuroticism `-187` | `ensures { any(\v. v.value < 0 \|\| v.value > 100, ocean) \|\| (result >= 0 - 12 && result <= 4) }` |
| `flows.appliedDelta` | `ensures { (delta >= 0 && result >= 0 && result <= delta) \|\| (delta < 0 && result <= 0 && result >= delta) }` | Matching resource `!0!`, available `-56247`, request `-1` | `ensures { (delta >= 0 && result >= 0 && result <= delta) \|\| (delta < 0 && ((result <= 0 && result >= delta) \|\| any(\r. r.id == resource && r.available < 0, rs))) }` |
| `policy.ruleSource` | `ensures { result.label != "" }` | Duty phase, no rules, empty input label | `ensures { result.label != "" \|\| label == "" }` |
| `scenario.yieldsOf` | `ensures { length(result) <= 4 }` | Six matches for the empty recipe ID in a directly constructed record | `ensures { length(result) <= length(s.yields) }` |
| `scenario.projectName` | `ensures { result != "" }` | `projectNames` has `{id: "A", text: ""}`; query `"A"` | `ensures { result != "" \|\| any(\l. l.id == recipe && l.text == "", s.projectNames) }` |
| `scenario.purpose` | `ensures { result != "" }` | `purposes` has `{id: "A", text: ""}`; query and fallback are `"A"` | `ensures { result != "" \|\| any(\l. l.id == recipe && l.text == "", s.purposes) }` |
| `scenario.resourceName` | `ensures { result != "" }` | `resourceNames` has `{id: "A", text: ""}`; query `"A"` | `ensures { result != "" \|\| any(\l. l.id == id && l.text == "", s.resourceNames) }` |

The trait bound applies to OCEAN entries in the decoded range. The withdrawal bound applies when matching balances are nonnegative. The three text accessors can return an empty string only if the matching label list contains an explicitly empty entry. The yield result is a subsequence in input order. The witness test compares the ordered amounts. The pinned named-test runner rejected anonymous record list equality in the initial rehearsal (V34).

Append the blocks below to the named existing test modules. Trim trailing whitespace at the end of each original file, insert one blank line, then append the block with a final newline. Use Appendix A's named outcomes to check that the old cases still pass and these cases are the only additions (V31).

`codec_test.ail`. The existing imports cover the witness.

```ailang
test "traitDelta preserves out-of-range neuroticism arithmetic" {
  traitDelta(DeniedRelief, [{id: "neuroticism", value: 0 - 187}]) == 5
}
```

`flows_test.ail`. Add `appliedDelta` to the `./flows` import.

```ailang
test "appliedDelta preserves withdrawal arithmetic for a negative balance" {
  let r: Resource = {id: "!0!", initial: 7, available: 0 - 56247, reserved: 6, consumed: 8, transferredIn: 5, transferredOut: 4};
  appliedDelta([r], "!0!", 0 - 1) == 56247
}
```

`stand_down_test.ail`. Add `ruleSource` to the `./policy` import.

```ailang
test "ruleSource preserves an empty duty label without rules" {
  ruleSource({callLimit: 0, rules: [], strain: {indicator: "", shift: 0, threshold: 0}}, "duty", "") == {label: "", phase: "duty"}
}
```

`scenario_test.ail`. Add `yieldsOf` to the `./scenario` import.

```ailang
test "projectName preserves an explicitly empty label" {
  match decoded() {
    Err(_) => false,
    Ok(s) => projectName({s | projectNames: [{id: "A", text: ""}]}, "A") == ""
  }
}

test "purpose preserves an explicitly empty label" {
  match decoded() {
    Err(_) => false,
    Ok(s) => purpose({s | purposes: [{id: "A", text: ""}], restPurpose: "A"}, "A") == ""
  }
}

test "resourceName preserves an explicitly empty label" {
  match decoded() {
    Err(_) => false,
    Ok(s) => resourceName({s | resourceNames: [{id: "A", text: ""}]}, "A") == ""
  }
}

test "yieldsOf preserves every matching yield on a direct record" {
  match decoded() {
    Err(_) => false,
    Ok(s) => {
      let ys = map(\n. {recipe: "", resource: "flour", amount: n}, [9, 56, 57, 58, 59, 60]);
      let other = {recipe: "A", resource: "flour", amount: 11};
      map(\y. y.amount, yieldsOf({s | yields: [other] ++ ys}, "")) == [9, 56, 57, 58, 59, 60]
    }
  }
}
```

Regenerate crew's lock first against a private copy of the exact social release. Then seed the crew candidate into that same private HOME. Run `ailang lock` in the scratch game against the two release manifests at their actual version slots. Appendix A gives the setup and controls. This uses SJ4/SJ5's cache and lock validation with both version lines set (V8, V11). Use an unmodified old-package cache for the crew 0.6.0 baseline. Generate that package's local lock before running its tests (V13).

The proposed game manifest lines are:

```toml
"sunholo/crew_core" = "0.6.1" # pins social_dynamics 0.4.1 and preserves the 0.6.0 stand-down behaviour
"sunholo/social_dynamics" = "0.4.1" # canonical JSON sort encodes each element once
```

#### Ordered package gate, applied separately to each package

Run from the package directory with the pinned game binary A and the exact validator build V, each identified in V24. Use a private HOME. For crew, resolve the lock before this sequence. Save each command's raw log and exit status. Stop on any nonzero status, failed test, or failing quality gate. Record a timeout as an incomplete gate and allow a fresh bounded run. Read the quality sections for compile, contracts, interface, effects, release, docs, tests and smoke.

```sh
bound 1800 "$A" test --package .
bound 600 "$A" check --package .
bound 1800 "$A" pkg quality .
grep -Fx "## $VERSION" CHANGELOG.md
grep -A1 '^\[release\]$' ailang.toml
bound 1800 "$A" publish --dry-run
bound 1800 "$V" publish --dry-run
```

Expect a non-empty changelog entry, `kind = "fix"`, `changelog_section true`, `✓ no gates` and `Tarball ready but not uploaded`. For social, also run `bound 120 "$A" test --allow-skips wire.ail` after the package test and check. Keep its six sort cases and the existing five inline skips (V14). For crew, compare the old and candidate names and require the seven witness cases. Run `"$V" verify --package . --json` and retain its per-function verdicts (V27). Require complete JSON with `counterexample == 0` and a result for each changed function. Read this JSON even when the standalone verifier returns nonzero for skipped or inconclusive results. A verifier skip or inconclusive verdict does not prove a contract. The release gate requires zero refutations and both dry-run exit codes of zero. Report any overlap probe affected by sandboxing separately. The controller reruns it with network access.

Record the full content, interface and tarball hashes from each dry run. Require both clients to reproduce this table before any upload (V29). The interface column is the manifest identity printed as `Interface hash` and used by the game lock. Keep `Interface hash (v2)` in the release log as a separate field (V15–V17).

| Release | Content hash | Interface hash | Tarball hash |
|---|---|---|---|
| `sunholo/social_dynamics@0.4.1` | `sha256:09a86dc22fcb3f9317884a1333854770d4cc9786e3353e490fb0674aecb3c688` | `sha256:9b3a358aa0d8e54d50343eebc1fb0cdea4824749e0110e331ad596545d1d9ed2` | `sha256:a175958a8d2465ba3c3cc0cc641677d88bb6dd11a6976457472c28424fcd37ae` |
| `sunholo/crew_core@0.6.1` | `sha256:ec44cb78c046306f0bb044d73912d3a32b070aae947733e6fe1ab654aebb3ec4` | `sha256:e69f074b4ae01015a8ac92e4e1c35801af36bb5974224c3d1d5744fe81c630e4` | `sha256:4af785ddf4b36ed7af55ca7175f9fd0b8eb69c429018c16707fb07ceaaacb7b8` |

### M2 — Independent evaluation before publication

The sandboxed executor hands over the patch, exact candidate trees, lock files and raw logs. Use a judge from a different model family, with the project pass mark of 70/100 (V1). The judge reconstructs both package trees in a new scratch space, reruns the ordered gates on A and V, checks each witness test and verifier result, verifies the digests, and runs all four game targets under the old and new pins plus both substituted-cache controls. The judge gives a recorded pass before either real publish. Reject skipped or failed determinism targets. Record the sandbox's registry-overlap failure as pending external evidence (V29). The controller reruns that gate with network access before each upload.

### M3 — Controller merges #206 and publishes social_dynamics 0.4.1

The controller checks PR heads, version availability and the validator release (N1–N2). Merge #206 at the approved head and compare its main subtree to the reviewed social tree. Prepare the evaluated crew tree on that main ref and record its preflight commit. Dry-run both exact archives with A and V (N3). Seed only the scratch social cache for the paired preflight. The controller records both refs, both V exit codes and both sets of matching identities before the first upload. Verify social 0.4.1 in the registry before generating the crew live lock.

Use the exact measured validator build V for publication, with the controller's existing key file. Re-read the validator version immediately before each upload. A version other than v0.64.1, a nonzero dry-run status, a missing log or any unexpected digest stops the release. Read registry state after a timeout or ambiguous upload response.

### M4 — Controller lands and publishes crew_core 0.6.1

Continue the crew preflight branch from M3. Compare the social merge and the crew branch base against the corresponding subtrees on refreshed package main. If either subtree changed, stop for a new paired gate and review. Use a fresh release HOME with neither candidate slot seeded. Run `bound 180 "$A" lock` from `packages/crew-core`. Require the resolved social row to match the verified registry release and the scratch lock after dropping `generated_at` and the binary-derived lock header fields `generator` and `ailang_version` (`cmp_lock`, V22), and require `lock_header` on both locks. Take the regenerated lock into the branch commit. Run the package gate, push the branch, wait for the applicable PR checks, and merge (N5). Require package main's crew subtree to match the reviewed branch subtree, including the lock. Rerun the paired gate on the exact social and crew merge archives using the live dependency for crew (N5). Publish from the gated crew archive and verify full registry digests (N4). Close #207 with the release PR link after registry identity passes. Record both package merge SHAs and their dry-run logs. A refresh of main before upload must show the same release subtree.

### M5 — Controller pins the game, proves determinism and records timing

Start a fresh controller game branch based on current game main. Apply the two manifest lines above. Start with a new HOME with no scratch packages. From `sim/`, run `bound 180 "$A" lock` against the live registry. Require both version rows to match the release table, all six other rows to match the game base, and the whole candidate lock to match the scratch lock after dropping `generated_at` and the binary-derived lock header fields `generator` and `ailang_version` (`cmp_lock`, V11, V22), with `lock_header` true on both. Check the manifest and lock into the branch before `make deps`. That recipe compares the resolved sim and audio locks to the index and restores both files (V9). Execute it only in the controller's disposable clone.

Run `strict`, `parity`, `replay` and `crew-parity` with that live HOME, and run both substituted-cache controls from Appendix A against the same committed lock. Keep the existing goldens. `strict` checks the VM and interpreter and its existing reference cases. `parity` and `replay` compare both engines to the architecture's committed NDJSON bytes or their SHA-256 files. `crew-parity` compares the engine output and the committed crew NDJSON (V10). Require all four results plus the fast tier. The latter is `make ci-fast`, with every direct prerequisite from Makefile and its includes (V9).

```text
stellar-protocol-test observation-import-parity survey-footprint-parity content-budget-test content-pack-test
deps python-guard audio-silent-guard uid-guard lint-precision strict parity-v2 parity parity-gr replay
crew-sync-check crew-parity lore-import-check capture-m4-publish-test
similar-main-guard similar-guard-controls session-minor-guard session-minor-guard-controls replay-map-index
ai-live-guard-static script-gate-lint script-gate-selftest
```

Run the interleaved timing in Appendix B on that same game candidate before opening the game PR. Wait for the GitHub fast tier on the exact PR head, then merge and observe the fast tier on the merge commit (N6). The existing nightly full suite remains the main-branch check under the project rules (V1).

## Acceptance criteria

Commands below read the release state or write only scratch logs and caches. ACs that inspect controller actions use the retained logs and refs. Command definitions are in Appendices A–C.

| AC | Command | Expected result |
|---|---|---|
| AC1 Portable accessor | Appendix A `probe_at` | Both `nth` engines on both builds print the alias control bytes. Swapped aliases exit 1 with `IMP010`. |
| AC2 Package tests and check | Run `gate_logs` on both package directories in the log pair, then `check_crew_names "$W/crew-old-test.log" "$W/crew-gate/test.log" "$W/crew-names"` | Pinned package tests and checks pass. Both dry-run clients return zero for each package. All old crew names and the witness additions match V31. |
| AC3 Release metadata and quality | Same `gate_logs` on both controller publish trees. `grep -F '✓ no gates' "$W/social-gate/quality.log" "$W/crew-gate/quality.log"` | Both release sections present and non-empty, kind `fix`, smoke passes, no gates or unresolved overlap diagnostic on the network run. A PUB023 line on any networked gate log is a stopped release, recorded as pending external evidence. |
| AC4 Registered identity | `release_pair_logs "$W/social-gate" "$W/crew-gate"` (Appendix A), for each logged pair of refs before upload | Both packages reproduce the release table under A and V. Both V dry runs return zero for the same pair of refs. |
| AC5 Scratch determinism before upload | `(cd "$W/game-base" && determinism_base "$W/oldhome" base) && (cd "$W/game" && determinism "$W/home" "$W/bad-crew" "$W/bad-social" scratch)` | All four targets pass under both pins against the committed goldens. Each substituted cache returns rc 2 on every candidate target with the expected full digest pair. |
| AC6 Judge and exact main trees | `jq -e --arg family "$EXECUTOR_FAMILY" '.score >= 70 and .verdict == "PASS" and .family != $family' "$W/judgment.json"` and `tree_eq "$SD_HEAD" "$SD_MERGE" packages/social-dynamics && tree_eq "$CC_HEAD" "$CC_MERGE" packages/crew-core` | `true` and both tree IDs equal. Keep judge and phase logs with the evaluated commits before the first upload. |
| AC7 Registry identity and order | `registry_show social_dynamics 0.4.1 "$SD_CONTENT" "$SD_INTERFACE" "$SD_TARBALL"; registry_show crew_core 0.6.1 "$CC_CONTENT" "$CC_INTERFACE" "$CC_TARBALL"; lock_row "$W/landing-crew/ailang.lock" social_dynamics 0.4.1 "$SD_CONTENT" "$SD_INTERFACE"` | Both version blocks appear in `pkg versions`, each shows the expected hash prefixes and the full JSON checks print `true`. Crew's live dependency row matches social's release, and N5's `cmp_lock` of the live crew lock against the scratch lock (dropping `generated_at` and the binary-derived header fields, V22) returns 0 with `lock_header` true on both. Controller log orders social registry verification before crew's live lock. |
| AC8 Live pin and deps | `lock_row "$GAME_CLONE/sim/ailang.lock" social_dynamics 0.4.1 "$SD_CONTENT" "$SD_INTERFACE" && lock_row "$GAME_CLONE/sim/ailang.lock" crew_core 0.6.1 "$CC_CONTENT" "$CC_INTERFACE" && cmp_lock "$GAME_CLONE/sim/ailang.lock" "$W/game/sim/ailang.lock" && test "$(cat "$W/deps.rc")" = 0` | Two matching registry rows, identical locks after dropping `generated_at` and the binary-derived header fields `generator` and `ailang_version` (V22), `lock_header` true on both, and deps rc 0. |
| AC9 Real-pin determinism and fast tier | `(cd "$GAME_CLONE" && determinism "$W/game-live" "$W/live-bad-crew" "$W/live-bad-social" live)`; `test "$(cat "$W/ci-fast.rc")" = 0`; `gh pr checks "$GAME_PR" --repo sunholo-data/stapledons-godot` plus the exact-head and merge run checks in N6 (`wait_run_id` for both run ids, and the `jq -e` assertion `.headSha == $sha and .status == "completed" and .conclusion == "success"` on the PR run) | Four live positives and eight substituted-cache negatives matching the candidate arm of AC5. The local and GitHub fast tiers pass. |
| AC10 Timing and reply identity | Appendix B `reply_check` and `decision_series` | Equal reply bytes and six decision/control measurements with load and paired deltas. Report V8 ranges beside the live results. M4.6 AC12 GPU p99 is measured in a later run. |
| AC11 Scope | `git -C "$GAME_CLONE" diff --name-only "$GAME_BASE" "$GAME_HEAD"`; `git -C "$PKG_CLONE" diff --name-only "$CC_BASE" "$CC_HEAD"` | Game pin commit lists `sim/ailang.lock` and `sim/ailang.toml`. Crew lists `CHANGELOG.md`, `ailang.lock`, `ailang.toml`, `cohorts.ail`, `codec.ail`, `flows.ail`, `policy.ail`, `scenario.ail`, `codec_test.ail`, `flows_test.ail`, `stand_down_test.ail` and `scenario_test.ail` under `packages/crew-core/` (V26). |
| AC12 Release contracts and helper controls | `(cd "$W/crew" && HOME="$W/home" "$V" verify --package . --json)`, the pinned quality gate, the named witness tests and Appendix A `helper_drill "$W/social-gate" "$W/helper-drill"` | Zero refutations and per-function verdicts recorded. The unchanged helper inputs return zero and the mutations return nonzero in plain Bash. |

## Sub-milestones and estimates

| Milestone | Owner | Dependency | Estimate |
|---|---|---|---|
| M1 Prepare candidates and scratch evidence | Executor | Known game and package refs | Accessor, contract and test edits, release metadata, scratch locks and paired gates. |
| M2 Judge the exact release candidates | Independent evaluator | M1 | Repeat both package client gates and both game pin checks. |
| M3 Merge #206 and publish social | Controller | M2 | Paired preflight on the exact refs, plus network and checks. |
| M4 Land and publish crew | Controller | M3 registry verification | Regenerate the crew lock, run both gates on both refs, then publish. Allow for PR checks. |
| M5 Land and measure the game pin | Controller | M4 registry verification | Two game files, timing and fast tier, plus PR checks. |

## Failure and rollback

- Before either upload, require both V dry runs to return zero for the same approved ref pair. Stop on a failed or missing gate, validator version drift, or mismatched identity. A change to a reviewed subtree or to a registered digest goes back through quorum and the independent judge before retrying.
- A published version stays in the registry. If any post-publish check fails, keep the game's main on crew_core 0.6.0 and social_dynamics 0.4.0. If the game pin has already landed, revert both manifest lines and their lock together through the fast tier. Keep the failure evidence. If social is already published and crew is still absent, leave the old game pins in place. Resume the crew release only after the full paired gate passes at the approved identity. Send any revised candidate back through review. A correction to an already published version uses 0.4.2 or 0.6.2 as applicable, with a matching crew dependency whenever social changes. Repeat review, validation and hash verification before moving the game pins.
- Treat host load as part of the timing evidence. Compare adjacent old/new runs, record load, and report outliers as readings (V8).
- Record the stdlib rename gap with the draft in Appendix D. The controller sends it (N8).

## Deliverables

The two registry releases and their package main commits, the game pin PR with the regenerated lock, and the execution report with package logs, independent verdict, registry and lock identities, determinism controls, CI outcomes, and the decision-day table. File the M4.6 AC12 GPU re-bench as a follow-up with `make bench SCENE=bridge` and the existing valid docked control (V8). This revision is the iteration 141 designer deliverable.

## Appendix A — Scratch setup and checks

Use Bash for the command blocks. Set `G` to the assigned game tree, `R` to the read-only package reference clone, and `W` to a new directory within `/Users/voightkampff/scratch_i141`. Resolve `RC=$(command -v ailang)` before changing PATH. Set `A="$G/runtime/bin/ailang"` and `V` to the v0.64.1 release binary identified in V24. Verify both SHA-256 values before running the gates. Keep `TMPDIR="$W"`. Each HOME used below is private. Keep controller authentication scoped to its network commands.

```bash
set -euo pipefail
A="$G/runtime/bin/ailang"
RC=$(command -v ailang)
export TMPDIR="$W"
# Reuse the repository's process-group timeout. It closes stdin.
eval "$(sed -n '/^bounded() {$/,/^}$/p' "$G/tools/rig_check.sh")"
bound() { local n=$1; shift; bounded "$n" perl -e 'alarm shift; exec @ARGV' "$n" "$@"; }

SD_HEAD=2935883
SD_OLD=sha256:3ecabb4a58f4ace19cf5ae488551ec3a7462f4a11fc8e13ab9f61386e78013e9
CC_OLD=sha256:2f225363ef8a900ea60e6fae3af1893230d65b4f1d4e082d9dee147e239ce589
SD_CONTENT=sha256:09a86dc22fcb3f9317884a1333854770d4cc9786e3353e490fb0674aecb3c688
SD_INTERFACE=sha256:9b3a358aa0d8e54d50343eebc1fb0cdea4824749e0110e331ad596545d1d9ed2
SD_TARBALL=sha256:a175958a8d2465ba3c3cc0cc641677d88bb6dd11a6976457472c28424fcd37ae
CC_CONTENT=sha256:ec44cb78c046306f0bb044d73912d3a32b070aae947733e6fe1ab654aebb3ec4
CC_INTERFACE=sha256:e69f074b4ae01015a8ac92e4e1c35801af36bb5974224c3d1d5744fe81c630e4
CC_TARBALL=sha256:4af785ddf4b36ed7af55ca7175f9fd0b8eb69c429018c16707fb07ceaaacb7b8

mkdir -p "$W"/{social,crew,ccold,game,game-base,home,oldhome}
git -C "$R" archive "$SD_HEAD:packages/social-dynamics" | tar -xf - -C "$W/social"
git -C "$R" archive f16eec7:packages/crew-core | tar -xf - -C "$W/crew"
git -C "$G" archive d1c9f147 Makefile mk sim tests tools data project.godot | tar -xf - -C "$W/game-base"
cp -R "$W/game-base/." "$W/game/"
for h in home oldhome; do
  mkdir -p "$W/$h/.ailang/cache"
  cp -R "$G/runtime/cache/." "$W/$h/.ailang/cache/"
done
cp -R "$G/runtime/cache/registry/sunholo/crew_core/0.6.0/." "$W/ccold/"
(cd "$W/ccold" && HOME="$W/oldhome" bound 180 "$A" lock)

# After applying M1's crew and game manifest edits, seed the release trees.
REG="$W/home/.ailang/cache/registry"
mkdir -p "$REG/sunholo/social_dynamics/0.4.1" "$REG/sunholo/crew_core/0.6.1"
cp -R "$W/social/." "$REG/sunholo/social_dynamics/0.4.1/"
(cd "$W/crew" && HOME="$W/home" bound 180 "$A" lock)
(cd "$W/crew" && tar -cf - --exclude .ailang .) | tar -xf - -C "$REG/sunholo/crew_core/0.6.1"
(cd "$W/game/sim" && HOME="$W/home" bound 180 "$A" lock)
```

Seed candidate slots from clean sources before running tests. Keep test scratch output outside the package directories. To make each negative HOME, copy the positive HOME's registry cache into a fresh HOME, move the one candidate slot out of the cache, then copy the old package's bytes into that slot. Use the same candidate lock in both controls. This keeps the candidate bytes absent and exercises the hash check, with no attempt to fetch a missing package (V12).

```bash
bad_home() (
  local good=$1 bad=$2 pkg=$3 old=$4 new=$5
  local roots="$bad/.ailang/cache/registry"
  mkdir -p "$roots"
  cp -R "$good/.ailang/cache/registry/." "$roots/"
  mv "$roots/sunholo/$pkg/$new" "$bad/saved-candidate"
  cp -R "$G/runtime/cache/registry/sunholo/$pkg/$old" "$roots/sunholo/$pkg/$new"
)
# Repeat with game-live, live-bad-crew and live-bad-social after the real lock.
bad_home "$W/home" "$W/bad-crew" crew_core 0.6.0 0.6.1
bad_home "$W/home" "$W/bad-social" social_dynamics 0.4.0 0.4.1
```

Iteration 109 reported strict at 220 s, parity at 73 s, replay at 96 s and crew parity at 50 s. Iteration 140 measured 487 s, 161 s, 289 s and 84 s at load 5.5–9.5 (V20), and iteration 139 lost strict to a 600 s alarm. The iteration 141 rehearsal reached the shorter cap before completing strict (V33). Use a 1800 s bound per positive and 300 s per negative. Run targets serially. The base `perl -e 'alarm N; exec @ARGV'` runs inside the repository supervisor so the timeout also stops recipe children (V8, V18).

```bash
make_gate() {
  local h=$1 tag=$2 target=$3 limit=$4 rc=0
  if [ -e "$W/$tag-$target.log" ]; then unlink "$W/$tag-$target.log" || return 1; fi
  if [ -e "$W/$tag-$target.rc" ]; then unlink "$W/$tag-$target.rc" || return 1; fi
  { time HOME="$h" bound "$limit" make "$target" \
      "AILANG=$A" "SCRATCH=$W/run-$tag"; } >"$W/$tag-$target.log" 2>&1 || rc=$?
  printf '%s\n' "$rc" >"$W/$tag-$target.rc"
}
determinism() (
  set -e
  unset SESSION TICKS
  local good=$1 badcc=$2 badsd=$3 phase=$4 target
  for target in strict parity replay crew-parity; do
    make_gate "$badcc" "$phase-bad-crew" "$target" 300
    test "$(cat "$W/$phase-bad-crew-$target.rc")" = 2
    grep -m1 -F "dependency sunholo/crew_core content changed (locked: $CC_CONTENT, current: $CC_OLD)" "$W/$phase-bad-crew-$target.log"
    make_gate "$badsd" "$phase-bad-social" "$target" 300
    test "$(cat "$W/$phase-bad-social-$target.rc")" = 2
    grep -m1 -F "dependency sunholo/social_dynamics content changed (locked: $SD_CONTENT, current: $SD_OLD)" "$W/$phase-bad-social-$target.log"
    make_gate "$good" "$phase" "$target" 1800
    test "$(cat "$W/$phase-$target.rc")" = 0
  done
  check_determinism_logs "$phase"
)
determinism_base() (
  local home=$1 phase=$2 target
  unset SESSION TICKS
  for target in strict parity replay crew-parity; do
    make_gate "$home" "$phase" "$target" 1800 || exit 1
    test "$(cat "$W/$phase-$target.rc")" = 0 || exit 1
  done
  check_determinism_logs "$phase"
)
check_determinism_logs() {
  local phase=$1
  grep -F 'strict digestScripted:' "$W/$phase-strict.log" &&
  grep -F '1 cases, all identical' "$W/$phase-parity.log" &&
  grep -F '12 cases, all identical' "$W/$phase-replay.log" &&
  grep -F 'crew-parity: ok (6 recordings' "$W/$phase-crew-parity.log"
}

run_logged() {
  local log=$1 limit=$2 rc=0
  shift 2
  if [ -e "$log" ]; then unlink "$log" || return 1; fi
  if [ -e "$log.rc" ]; then unlink "$log.rc" || return 1; fi
  { time bound "$limit" "$@"; } >"$log" 2>&1 || rc=$?
  printf '%s\n' "$rc" >"$log.rc"
  return "$rc"
}
package_gate() (
  local pkgdir=$1 home=$2 log=$3 version=$4
  export HOME="$home"
  mkdir -p "$log" || exit 1
  cd "$pkgdir" || exit 1
  run_logged "$log/test.log" 1800 "$A" test --package . || exit 1
  run_logged "$log/check.log" 600 "$A" check --package . || exit 1
  if [ "$version" = 0.4.1 ]; then
    run_logged "$log/inline.log" 120 "$A" test --allow-skips wire.ail || exit 1
  fi
  run_logged "$log/quality.log" 1800 "$A" pkg quality . || exit 1
  if [ -e "$log/release.log" ]; then unlink "$log/release.log" || exit 1; fi
  grep -Fx "## $version" CHANGELOG.md >"$log/release.log" || exit 1
  grep -A1 '^\[release\]$' ailang.toml >>"$log/release.log" || exit 1
  run_logged "$log/dry.log" 1800 "$A" publish --dry-run || exit 1
  run_logged "$log/dry-v.log" 1800 "$V" publish --dry-run
)
gate_logs() (
  local dir=$1 tests=$2 files=$3 version=$4 f
  for f in test check quality dry dry-v; do
    test "$(cat "$dir/$f.log.rc")" = 0 || exit 1
  done
  grep -F "$tests tests: $tests passed, 0 failed, 0 skipped" "$dir/test.log" &&
  grep -F "$files files checked, all passed" "$dir/check.log" &&
  grep -Fx "## $version" "$dir/release.log" &&
  grep -Fx 'kind = "fix"' "$dir/release.log" &&
  grep -E 'release: +kind fix +changelog_section true' "$dir/quality.log" &&
  grep -E 'smoke: .*present true passed true' "$dir/quality.log" &&
  grep -Fx '✓ no gates' "$dir/quality.log" &&
  grep -E "tests: .* $tests passed, 0 failed, 0 skipped" "$dir/quality.log" &&
  grep -F 'Tarball ready but not uploaded' "$dir/dry.log" &&
  grep -Fx '✓ no gates' "$dir/dry-v.log" &&
  grep -F 'Tarball ready but not uploaded' "$dir/dry-v.log"
)
test_results() {
  perl -ne 's/\e\[[0-9;]*m//g; if (/^  ✓ .+ \([0-9][^)]*\)\s*$/) { s/ \([0-9][^)]*\)\s*$/\n/; print }' "$1"
}
check_crew_names() (
  set -e
  local old=$1 new=$2 names=$3
  mkdir -p "$names"
  test_results "$old" | LC_ALL=C sort >"$names/old"
  test_results "$new" | LC_ALL=C sort >"$names/new"
  test "$(wc -l <"$names/old" | tr -d ' ')" = 224 || exit 1
  test "$(wc -l <"$names/new" | tr -d ' ')" = 231 || exit 1
  LC_ALL=C comm -23 "$names/old" "$names/new" >"$names/lost" || exit 1
  test ! -s "$names/lost" || exit 1
  LC_ALL=C comm -13 "$names/old" "$names/new" >"$names/added" || exit 1
  LC_ALL=C sort >"$names/expected" <<'EOF'
  ✓ traitDelta preserves out-of-range neuroticism arithmetic
  ✓ appliedDelta preserves withdrawal arithmetic for a negative balance
  ✓ ruleSource preserves an empty duty label without rules
  ✓ projectName preserves an explicitly empty label
  ✓ purpose preserves an explicitly empty label
  ✓ resourceName preserves an explicitly empty label
  ✓ yieldsOf preserves every matching yield on a direct record
EOF
  cmp "$names/expected" "$names/added"
)
identity() (
  local log=$1 c=$2 i=$3 t=$4
  test "$(awk '/^  Content hash:/{print $3}' "$log")" = "$c" &&
  test "$(awk '/^  Interface hash:/{print $3}' "$log")" = "$i" &&
  test "$(awk '/^  Tarball hash:/{print $3}' "$log")" = "$t" &&
  printf '%s\n' "$c $i $t"
)
release_pair_logs() (
  local social=$1 crew=$2 f
  gate_logs "$social" 146 18 0.4.1 || exit 1
  gate_logs "$crew" 231 28 0.6.1 || exit 1
  for f in dry dry-v; do
    identity "$social/$f.log" "$SD_CONTENT" "$SD_INTERFACE" "$SD_TARBALL" || exit 1
    identity "$crew/$f.log" "$CC_CONTENT" "$CC_INTERFACE" "$CC_TARBALL" || exit 1
  done
)
lock_row() {
  jq -e --arg p "sunholo/$2" --arg v "$3" --arg c "$4" --arg i "$5" \
    '[.packages[] | select(.name == $p and .version == $v and .source == "registry"
      and .content_hash == $c and .interface_hash == $i)] | length == 1' "$1"
}
cmp_lock() { cmp <(jq -S 'del(.generated_at, .generator, .ailang_version)' "$1") <(jq -S 'del(.generated_at, .generator, .ailang_version)' "$2"); }
# The two header fields are binary-derived (V22); pin them separately rather than compare them across trees.
lock_header() { jq -e '.generator == "ailang lock v0.56.1" and .ailang_version == "v0.56.1"' "$1"; }
tree_eq() (
  local a b
  a=$(git -C "$PKG_CLONE" rev-parse "$1:$3") || exit 1
  b=$(git -C "$PKG_CLONE" rev-parse "$2:$3") || exit 1
  test "$a" = "$b" &&
  printf '%s\n' "$a $b"
)
```

Run the package gates with `package_gate "$W/social" "$W/home" "$W/social-gate" 0.4.1` and `package_gate "$W/crew" "$W/home" "$W/crew-gate" 0.6.1`. Run `release_pair_logs "$W/social-gate" "$W/crew-gate"`. Record the old baseline with `(cd "$W/ccold" && HOME="$W/oldhome" run_logged "$W/crew-old-test.log" 1800 "$A" test --package .)`. Run `check_crew_names "$W/crew-old-test.log" "$W/crew-gate/test.log" "$W/crew-names"`.

The helper drill uses the real social gate as a positive control. It mutates only the content hash first, and then the test exit code. Run it in plain Bash with both `errexit` and `pipefail` disabled (V30).

```bash
helper_drill() (
  set +e
  set +o pipefail
  local src=$1 drill=$2 good_identity bad_identity good_gate bad_gate
  mkdir -p "$drill/gate" || exit 1
  cp -R "$src/." "$drill/gate/" || exit 1
  awk '/^  Content hash:/ {$3="sha256:mutated"; $0="  " $0} {print}' \
    "$src/dry.log" >"$drill/dry-mutated.log"
  identity "$src/dry.log" "$SD_CONTENT" "$SD_INTERFACE" "$SD_TARBALL"
  good_identity=$?
  identity "$drill/dry-mutated.log" "$SD_CONTENT" "$SD_INTERFACE" "$SD_TARBALL"
  bad_identity=$?
  gate_logs "$src" 146 18 0.4.1
  good_gate=$?
  printf '1\n' >"$drill/gate/test.log.rc"
  gate_logs "$drill/gate" 146 18 0.4.1
  bad_gate=$?
  printf 'identity control=%s mutated=%s; gate_logs control=%s mutated=%s\n' \
    "$good_identity" "$bad_identity" "$good_gate" "$bad_gate"
  test "$good_identity" = 0 && test "$bad_identity" != 0 &&
  test "$good_gate" = 0 && test "$bad_gate" != 0
)
```

Keep the separate summaries from `gate_logs` to prove the comparison covered the full suite. For the probe, create the three modules in `$W/probes` from Appendix D and run the paired engines.

```bash
probe_at() (
  set -e
  cd "$W/probes"
  mkdir -p "$W/probe-nth_or-home" "$W/probe-nthOr-home"
  local bin alias mode sym rc log
  local -a flags
  for bin in "$A" "$RC"; do
    alias=nth_or
    [ "$bin" = "$A" ] || alias=nthOr
    for mode in interp vm; do
      flags=()
      [ "$mode" = interp ] || flags=(--bytecode)
      for sym in "$alias" nth; do
        log="$W/probe-$alias-$mode-$sym"
        HOME="$W/probe-$alias-home" bound 60 "$bin" run --quiet ${flags[@]+"${flags[@]}"} --caps IO --entry main "$sym.ail" >"$log"
        test "$(cat "$log")" = '[0, 0, 7, -2, 0, 0, 0]'
      done
      cmp "$W/probe-$alias-$mode-$alias" "$W/probe-$alias-$mode-nth"
      sym=nthOr
      [ "$alias" = nth_or ] || sym=nth_or
      rc=0
      HOME="$W/probe-$alias-home" bound 60 "$bin" run --quiet ${flags[@]+"${flags[@]}"} --caps IO --entry main "$sym.ail" >"$W/probe-$alias-$mode-wrong.log" 2>&1 || rc=$?
      test "$rc" = 1
      grep -F "IMP010: symbol '$sym' not exported" "$W/probe-$alias-$mode-wrong.log"
    done
  done
)
```

## Appendix B — Decision-day timing with the published pins

Use the verified iteration 108 bundle (N7). Its V16 measured full `serve` and `core.tick` separately. Use V18's isolated `core.tick` driver here, as iteration 109 did. The fixture fixes the input and state, and the 50 calls repeat the same ready-to-step state. Request line 462 is tick 460. Tick 459 is the ordinary-tick control (V8).

Use `$W/oldhome` for the old pins and `$W/game-live` for the new pins. Run the reply check on uninstrumented archives first. The timing command adds `Clock` to the scratch copies only.

```bash
mkdir -p "$W/timing-old/sim" "$W/timing-new/sim"
git -C "$GAME_CLONE" archive "$GAME_BASE:sim" | tar -xf - -C "$W/timing-old/sim"
git -C "$GAME_CLONE" archive "$GAME_HEAD:sim" | tar -xf - -C "$W/timing-new/sim"
reply_check() (
  set -e
  local arm h
  for arm in old new; do
    h="$W/oldhome"
    [ "$arm" = old ] || h="$W/game-live"
    (cd "$W/timing-$arm/sim"
     HOME="$h" bound 180 sh -c 'input=$1; shift; exec "$@" <"$input"' sh \
       "$W/ev/runs/h4.req.ndjson" "$A" run --quiet --bytecode \
       --package-dir . --caps IO --entry main ship.ail) \
       >"$W/reply-$arm.ndjson"
  done
  test -s "$W/reply-old.ndjson"
  cmp "$W/reply-old.ndjson" "$W/reply-new.ndjson"
  wc -l "$W/reply-old.ndjson" "$W/reply-new.ndjson"
  shasum -a 256 "$W/reply-old.ndjson" "$W/reply-new.ndjson"
)
decision_series() (
  set -e
  local pair arm h sim
  local args
  args=$(jq -nc --arg path "$W/ev/runs/h4.req.ndjson" '{path:$path,at:462,reps:50}')
  for arm in old new; do
    sim="$W/timing-$arm/sim"
    perl -pi -e 's/^max = \["IO", "FS"\]$/max = ["IO", "FS", "Clock"]/' "$sim/ailang.toml"
    grep -Fx 'max = ["IO", "FS", "Clock"]' "$sim/ailang.toml"
    cp "$W/ev/replay/stap108_decision.ail" "$sim/tools/"
  done
  for pair in 1 2 3; do
    for arm in old new; do
      h="$W/oldhome"
      [ "$arm" = old ] || h="$W/game-live"
      (cd "$W/timing-$arm/sim"
       uptime
       HOME="$h" bound 180 "$A" run --quiet --bytecode --package-dir . \
         --caps IO,FS,Clock --entry main --args-json "$args" tools/stap108_decision.ail) \
         >"$W/decision-$pair-$arm.log"
      grep -E '^control tick 459.*total_ms [0-9]+' "$W/decision-$pair-$arm.log"
      grep -E '^decision tick 460 reps 50 total_ms [0-9]+' "$W/decision-$pair-$arm.log"
    done
  done
)
```

Record each total divided by 50 and each adjacent old-minus-new result in ms per call. Subdivide the report into paired old/new measurements with one-minute load and the two control measurements for each pair. The historical comparison is iteration 108's 62.6–64.8 ms and iteration 109's 43.5–45.1 ms, with 64.8–66.5 ms in 109's paired old arm. Keep the 50 ms tick context and 108's separate 17.6–18.1 ms reply diff/encode reading. This times the step. The M4.6 AC12 follow-up uses the frame bench and its valid docked control. [Iteration 108, V16/V18](m4-7av-transit-hitch-attribution.md#iteration-108-where-the-crew-replys-time-goes-2026-11-21-03360420-cet) · [Iteration 109, AC11](m4-7av-sortedjson-keyed-sort-report.md#ac11-the-decision-day-step-sim-tick-460--request-line-462-50-calls-per-run-a--040-real-home-b--041-scratch-home-interleaved-a-b-a-b-a-b)


## Appendix C — Controller commands

All N rows are `UNMEASURED (needs network; controller to run)`. Use a controller-owned clone of each repository, and live cache homes without the scratch candidates. Run `git` and `gh` with the controller's configured authentication. Use Bash with `set -euo pipefail`. Load the Appendix A helpers and N4's `registry_show` before running N3. Run both package gates with A and V. Use V for the actual upload. Record exact commands, exit codes, hashes and commit SHAs. Retain the paired logs in separate directories for each upload.

### N1 — Confirm the release refs

```bash
PKG_CLONE="$W/packages-live"
GAME_CLONE="$W/game-live-clone"
PKG_REPO=sunholo-data/ailang-packages
GAME_REPO=sunholo-data/stapledons-godot
git clone --branch main "https://github.com/$PKG_REPO.git" "$PKG_CLONE"
git clone --branch main "https://github.com/$GAME_REPO.git" "$GAME_CLONE"
gh pr view 206 --repo "$PKG_REPO" --json state,headRefOid,mergeable,baseRefName
gh pr view 207 --repo "$PKG_REPO" --json state,headRefOid,mergeable,baseRefName
gh pr list --repo "$GAME_REPO" --state open
gh pr list --repo sunholo-data/stapledons-design --state open
```

Expect #206 open and mergeable against main at the approved head. Expect #207 open at the head measured in V24. Leave #207 open until N5 lands the replacement. Verify any change to package or game main against the evaluated snapshot before acting. Re-evaluate the affected source and game results if the inputs to those gates change.

### N2 — Confirm free versions and read the validator version

```bash
API=https://registry.ailang.sunholo.com
mkdir -p "$W/net" "$W/social-live" "$W/crew-live" "$W/game-live"
HOME="$W/net" bound 60 "$A" pkg versions sunholo/social_dynamics
HOME="$W/net" bound 60 "$A" pkg versions sunholo/crew_core
version_free() {
  local package=$1 version=$2 log=$3
  if [ -e "$log" ]; then unlink "$log" || return 1; fi
  curl -fsS --max-time 30 "$API/api/packages/sunholo/$package" >"$log" &&
  jq -e --arg v "$version" '(.versions | type == "array") and
    ([.versions[] | select(.version == $v)] | length == 0)' "$log"
}
validator_version() {
  local log=$1
  if [ -e "$log" ]; then unlink "$log" || return 1; fi
  curl -fsS --max-time 30 "$API/version" >"$log" &&
  jq -e '.validator == "v0.64.1"' "$log"
}
validator_version "$W/validator-initial.json"
# Quorum round 4 (oc-kimi-k3's secondary catch via oc-glm-5-3's fix): one substituted-cache
# negative with network available, before the first upload; rc 2 and the exact content-changed line (V39).
(cd "$W/game-final-negative" && HOME="$W/negative-final-crew" bound 300 make strict "AILANG=$A" "SCRATCH=$W/net-bad-crew-strict") >"$W/net-bad-crew-strict.log" 2>&1; echo "$?" >"$W/net-bad-crew-strict.rc"
test "$(cat "$W/net-bad-crew-strict.rc")" = 2 &&
grep -F 'dependency sunholo/crew_core content changed (locked: sha256:ec44cb78c046306f0bb044d73912d3a32b070aae947733e6fe1ab654aebb3ec4, current: sha256:2f225363ef8a900ea60e6fae3af1893230d65b4f1d4e082d9dee147e239ce589)' "$W/net-bad-crew-strict.log"
```

Expect old version rows and neither target version. A version already present calls for digest and provenance checks before any further action. Recheck availability of each target immediately before upload. If an earlier authorized upload already succeeded, continue only with verified matching content and commit evidence. Call `validator_version` again immediately before each upload. A missing, malformed or different version blocks either upload.

### N3 — Merge #206, gate the pair and publish social

```bash
SD_HEAD=$(git -C "$R" rev-parse "$SD_HEAD")
gh pr merge 206 --repo "$PKG_REPO" --merge --match-head-commit "$SD_HEAD"
git -C "$PKG_CLONE" fetch origin main
SD_MERGE=$(gh pr view 206 --repo "$PKG_REPO" --json mergeCommit --jq .mergeCommit.oid)
git -C "$PKG_CLONE" merge-base --is-ancestor "$SD_MERGE" origin/main
tree_eq "$SD_HEAD" "$SD_MERGE" packages/social-dynamics
tree_eq "$SD_MERGE" origin/main packages/social-dynamics
CC_BRANCH=fix/crew-core-0.6.1-social-dynamics
CC_BASE=$(git -C "$PKG_CLONE" rev-parse origin/main)
git -C "$PKG_CLONE" switch -c "$CC_BRANCH" "$CC_BASE"
CC_DIR="$PKG_CLONE/packages/crew-core"
```

Apply the evaluated crew patch with the scratch lock. Require its source and lock to match the evaluated tree and verify AC11. Use a controller-only commit for the preflight. Use an otherwise fresh preflight HOME with the identical social archive seeded at the exact dependency slot. The final live HOME starts with no seeded slots.

```bash
git -C "$PKG_CLONE" add packages/crew-core
git -C "$PKG_CLONE" commit -m 'crew_core 0.6.1: update sort dependency and correct contracts'
CC_PREFLIGHT=$(git -C "$PKG_CLONE" rev-parse HEAD)
mkdir -p "$W/landing-social" "$W/preflight-crew" "$W/preflight-home"
git -C "$PKG_CLONE" archive "$SD_MERGE:packages/social-dynamics" | tar -xf - -C "$W/landing-social"
git -C "$PKG_CLONE" archive "$CC_PREFLIGHT:packages/crew-core" | tar -xf - -C "$W/preflight-crew"
PRE_REG="$W/preflight-home/.ailang/cache/registry/sunholo/social_dynamics/0.4.1"
mkdir -p "$PRE_REG"
cp -R "$W/landing-social/." "$PRE_REG/"
printf '%s %s\n' "$SD_MERGE" "$CC_PREFLIGHT" >"$W/preflight-pair.refs"
package_gate "$W/landing-social" "$W/social-live" "$W/preflight-social-gate" 0.4.1 &&
package_gate "$W/preflight-crew" "$W/preflight-home" "$W/preflight-crew-gate" 0.6.1 &&
release_pair_logs "$W/preflight-social-gate" "$W/preflight-crew-gate" || exit 1
require_overlap_log() {
  local path tag rc=0
  for path in "$@"; do
    for tag in quality dry dry-v; do
      test -s "$path/$tag.log" || return 1
      grep -E 'PUB023|registry export-overlap check did not run' "$path/$tag.log" || rc=$?
      test "$rc" = 1 || return 1
      rc=0
    done
  done
}
# A PUB023 line on any networked gate log is a stopped release, recorded as pending external evidence.
require_overlap_log "$W/preflight-social-gate" "$W/preflight-crew-gate"
git -C "$PKG_CLONE" fetch origin main
tree_eq "$CC_BASE" origin/main packages/crew-core
tree_eq "$SD_MERGE" origin/main packages/social-dynamics
version_free social_dynamics 0.4.1 "$W/free-before-social.json" &&
version_free crew_core 0.6.1 "$W/free-crew-at-social.json" &&
validator_version "$W/validator-before-social.json" &&
(cd "$W/landing-social" && HOME="$W/social-live" \
  run_logged "$W/publish-social.log" 1800 "$V" publish --key-file "$PUBLISH_KEY_FILE") || exit 1
registry_show social_dynamics 0.4.1 "$SD_CONTENT" "$SD_INTERFACE" "$SD_TARBALL"
```

### N4 — Verify both registry artifacts at their release points

```bash
registry_show() (
  set -e
  local p=$1 v=$2 c=$3 i=$4 t=$5
  HOME="$W/net" bound 60 "$A" pkg versions "sunholo/$p" >"$W/versions-$p.log"
  awk -v ver="v$v" '$1 == ver {p=1; print; next} p && /^v[0-9]/ {exit} p {print}' \
    "$W/versions-$p.log" >"$W/version-$p-$v.block"
  grep -F "$v" "$W/version-$p-$v.block"
  grep -F "${c:0:20}" "$W/version-$p-$v.block"
  grep -F "${i:0:20}" "$W/version-$p-$v.block"
  grep -F "${t:0:20}" "$W/version-$p-$v.block"
  curl -fsS --max-time 30 "$API/api/packages/sunholo/$p" >"$W/registry-$p.json"
  jq -e --arg v "$v" --arg c "$c" --arg i "$i" --arg t "$t" \
    '[.versions[] | select(.version == $v and .metadata.content_hash == $c
      and .metadata.interface_hash == $i and .metadata.tarball_hash == $t)] | length == 1' \
    "$W/registry-$p.json"
)
```

`pkg versions` prints truncated hashes (V17). Compare full strings in the same version's metadata, then verify content and interface again through the fresh pinned resolver. Save raw registry replies and timestamps in order. A successful upload followed by a stale index warrants bounded reads of the registry until the version is visible, without another upload.

### N5 — Lock crew, land, gate the pair and publish

```bash
git -C "$PKG_CLONE" fetch origin main
tree_eq "$CC_BASE" origin/main packages/crew-core
tree_eq "$SD_MERGE" origin/main packages/social-dynamics
test "$(git -C "$PKG_CLONE" rev-parse HEAD)" = "$CC_PREFLIGHT"
git -C "$PKG_CLONE" diff --exit-code "$CC_PREFLIGHT" -- packages/crew-core
```

Regenerate the reviewed branch's lock using the actual 0.4.1 from the registry. Confirm the lock's dependency rows match the evaluated scratch lock. Only the lock may differ from the preflight commit.

```bash
(cd "$CC_DIR" && HOME="$W/crew-live" run_logged "$W/crew-live-lock.log" 180 "$A" lock)
lock_row "$CC_DIR/ailang.lock" social_dynamics 0.4.1 "$SD_CONTENT" "$SD_INTERFACE"
cmp_lock "$CC_DIR/ailang.lock" "$W/crew/ailang.lock"
lock_header "$CC_DIR/ailang.lock" && lock_header "$W/crew/ailang.lock" || exit 1
git -C "$PKG_CLONE" diff --exit-code "$CC_PREFLIGHT" -- packages/crew-core ":!packages/crew-core/ailang.lock"
package_gate "$CC_DIR" "$W/crew-live" "$W/crew-branch-gate" 0.6.1
gate_logs "$W/crew-branch-gate" 231 28 0.6.1
for f in dry dry-v; do
  identity "$W/crew-branch-gate/$f.log" "$CC_CONTENT" "$CC_INTERFACE" "$CC_TARBALL" || exit 1
done
require_overlap_log "$W/crew-branch-gate"
git -C "$PKG_CLONE" add packages/crew-core/ailang.lock
git -C "$PKG_CLONE" commit --amend --no-edit
CC_HEAD=$(git -C "$PKG_CLONE" rev-parse HEAD)
git -C "$PKG_CLONE" push -u origin "$CC_BRANCH"
CC_PR=$(gh pr create --repo "$PKG_REPO" --base main --head "$CC_BRANCH" \
  --title 'crew_core 0.6.1: pin social_dynamics 0.4.1' --body-file "$W/crew-pr.md")
gh pr view "$CC_PR" --repo "$PKG_REPO" --json headRefOid,mergeStateStatus,statusCheckRollup
CC_CHECKS=$(gh pr view "$CC_PR" --repo "$PKG_REPO" --json statusCheckRollup --jq '.statusCheckRollup | length')
if [ "$CC_CHECKS" -gt 0 ]; then bound 1200 gh pr checks "$CC_PR" --repo "$PKG_REPO" --watch; fi
gh pr merge "$CC_PR" --repo "$PKG_REPO" --merge --match-head-commit "$CC_HEAD"
git -C "$PKG_CLONE" fetch origin main
CC_MERGE=$(gh pr view "$CC_PR" --repo "$PKG_REPO" --json mergeCommit --jq .mergeCommit.oid)
git -C "$PKG_CLONE" merge-base --is-ancestor "$CC_MERGE" origin/main
tree_eq "$CC_HEAD" "$CC_MERGE" packages/crew-core
tree_eq "$CC_MERGE" origin/main packages/crew-core
mkdir -p "$W/landing-crew" "$W/landing-social-final"
git -C "$PKG_CLONE" archive "$CC_MERGE:packages/crew-core" | tar -xf - -C "$W/landing-crew"
git -C "$PKG_CLONE" archive "$SD_MERGE:packages/social-dynamics" | tar -xf - -C "$W/landing-social-final"
lock_row "$W/landing-crew/ailang.lock" social_dynamics 0.4.1 "$SD_CONTENT" "$SD_INTERFACE"
printf '%s %s\n' "$SD_MERGE" "$CC_MERGE" >"$W/final-pair.refs"
package_gate "$W/landing-social-final" "$W/social-live" "$W/final-social-gate" 0.4.1 &&
package_gate "$W/landing-crew" "$W/crew-live" "$W/final-crew-gate" 0.6.1 &&
release_pair_logs "$W/final-social-gate" "$W/final-crew-gate" || exit 1
# A PUB023 line on any networked gate log is a stopped release, recorded as pending external evidence.
require_overlap_log "$W/final-social-gate" "$W/final-crew-gate"
git -C "$PKG_CLONE" fetch origin main
tree_eq "$SD_MERGE" origin/main packages/social-dynamics
tree_eq "$CC_MERGE" origin/main packages/crew-core
version_free crew_core 0.6.1 "$W/free-before-crew.json" &&
validator_version "$W/validator-before-crew.json" &&
(cd "$W/landing-crew" && HOME="$W/crew-live" \
  run_logged "$W/publish-crew.log" 1800 "$V" publish --key-file "$PUBLISH_KEY_FILE") || exit 1
registry_show crew_core 0.6.1 "$CC_CONTENT" "$CC_INTERFACE" "$CC_TARBALL"
# Recheck that #207 is still open at the approved head before the close.
gh pr view 207 --repo "$PKG_REPO" --json state,headRefOid >"$W/pr207-before-close.json"
jq -e --arg head "$(git -C "$R" rev-parse 3f44661)" '.state == "OPEN" and .headRefOid == $head' "$W/pr207-before-close.json"
gh pr close 207 --repo "$PKG_REPO" --comment "Superseded by $CC_PR, the crew_core 0.6.1 release."
```

Use the PR's applicable checks. If GitHub reports zero checks for the crew head, retain the rollup showing zero and the package gates for that exact tree. A reported failed or pending check blocks merge.

### N6 — Lock, fetch and verify the game PR

```bash
GAME_BRANCH=fix/m4-7av-published-pins
git -C "$GAME_CLONE" fetch origin main
GAME_BASE=$(git -C "$GAME_CLONE" rev-parse origin/main)
git -C "$GAME_CLONE" switch -c "$GAME_BRANCH" "$GAME_BASE"
```

Apply M1's two game pin lines.

```bash
(cd "$GAME_CLONE/sim" && HOME="$W/game-live" run_logged "$W/game-live-lock.log" 180 "$A" lock)
lock_row "$GAME_CLONE/sim/ailang.lock" crew_core 0.6.1 "$CC_CONTENT" "$CC_INTERFACE"
lock_row "$GAME_CLONE/sim/ailang.lock" social_dynamics 0.4.1 "$SD_CONTENT" "$SD_INTERFACE"
cmp_lock "$GAME_CLONE/sim/ailang.lock" "$W/game/sim/ailang.lock"
lock_header "$GAME_CLONE/sim/ailang.lock" && lock_header "$W/game/sim/ailang.lock"
git -C "$GAME_CLONE" add sim/ailang.toml sim/ailang.lock
git -C "$GAME_CLONE" commit -m 'Pin crew_core 0.6.1 and social_dynamics 0.4.1'
GAME_HEAD=$(git -C "$GAME_CLONE" rev-parse HEAD)
(cd "$GAME_CLONE"
 HOME="$W/game-live" run_logged "$W/deps.log" 300 make deps "AILANG=$A"
 cp "$W/deps.log.rc" "$W/deps.rc"
 bad_home "$W/game-live" "$W/live-bad-crew" crew_core 0.6.0 0.6.1
 bad_home "$W/game-live" "$W/live-bad-social" social_dynamics 0.4.0 0.4.1
 determinism "$W/game-live" "$W/live-bad-crew" "$W/live-bad-social" live
 HOME="$W/game-live" run_logged "$W/ci-fast.log" 1800 make ci-fast "AILANG=$A" "SCRATCH=$W/run-fast"
 cp "$W/ci-fast.log.rc" "$W/ci-fast.rc")
```

Take N7's headless measurements on `GAME_HEAD`. Put the result and the gate evidence in `$W/game-pr.md`. Then publish the branch and examine the exact CI runs.

```bash
git -C "$GAME_CLONE" push -u origin "$GAME_BRANCH"
GAME_PR=$(gh pr create --repo "$GAME_REPO" --base main --head "$GAME_BRANCH" \
  --title 'Pin the decision-day package releases' --body-file "$W/game-pr.md")
bound 1800 gh pr checks "$GAME_PR" --repo "$GAME_REPO" --watch
# Quorum round 4 (oc-kimi-k3's proposed fix, verbatim; drilled in V40).
wait_run_id() {
  local commit=$1 event=$2 deadline=$(( $(date +%s) + 600 )) id
  while [ "$(date +%s)" -lt "$deadline" ]; do
    id=$(gh run list --repo "$GAME_REPO" --workflow ci.yml --event "$event" \
      --commit "$commit" --json databaseId --jq '.[0].databaseId // empty')
    [ -n "$id" ] && { printf '%s\n' "$id"; return 0; }
    sleep 15
  done
  return 1
}
PR_RUN_ID=$(wait_run_id "$GAME_HEAD" pull_request)
gh run view "$PR_RUN_ID" --repo "$GAME_REPO" --json headSha,status,conclusion \
  | jq -e --arg sha "$GAME_HEAD" '.headSha == $sha and .status == "completed" and .conclusion == "success"'
# Require a success for GAME_HEAD before merging.
gh pr merge "$GAME_PR" --repo "$GAME_REPO" --merge --match-head-commit "$GAME_HEAD"
GAME_MERGE=$(gh pr view "$GAME_PR" --repo "$GAME_REPO" --json mergeCommit --jq .mergeCommit.oid)
if ! MERGE_RUN_ID=$(wait_run_id "$GAME_MERGE" push); then
  echo "PR merged but merge run not observable; enter the Failure and rollback path (revert both manifest lines and the lock through the fast tier) before retrying." >&2
  exit 1
fi
bound 1800 gh run watch "$MERGE_RUN_ID" --repo "$GAME_REPO" --exit-status
gh run view "$MERGE_RUN_ID" --repo "$GAME_REPO" --json headSha,status,conclusion
```

Expect `completed` and `success` on both exact SHAs. Retain the output from `make deps` and `make ci-fast`. Use the failure and rollback section if any live check fails.

### N7 — Fetch the recorded input and driver

```bash
mkdir -p "$W/ev"
(cd "$W/ev"
 curl -fSL --max-time 120 -o 7av-iter108-evidence.tgz \
   https://storage.googleapis.com/stapledons-voyage-assets/benchmarks/7av-iter108/7av-iter108-evidence.tgz
 printf '%s  %s\n' 694cd6d3da02c0ec97b77f584877bbb43c932b1aa9e677fe8bdce0917b9fccd3 \
   7av-iter108-evidence.tgz | shasum -a 256 -c
 tar -xzf 7av-iter108-evidence.tgz runs/h4.req.ndjson replay/stap108_decision.ail)
```

Expect `7av-iter108-evidence.tgz: OK` and both files. Run Appendix B with a clean copy of each sim tree.

### N8 — Send the upstream report

Save Appendix D's message text as `$W/dx-message.md`. Attach the probe bodies or include them in the text, per the project convention (V1, V6, V19).

```bash
AILANG_STORAGE_MESSAGING=gcp AILANG_MESSAGES_PROJECT=ailang-multivac \
  "$A" messages send --from stapledons_godot --title 'Cross-version std/list rename in published packages' \
  user "$(cat "$W/dx-message.md")"
```

Record the message ID in the execution report.

### Note — where each run-time variable is bound

Every expected value in this document is a literal or one of Appendix A's constants: `SD_*`, `CC_*`, the counts 146/18 and 231/28, and the probe and determinism strings. The variables below are bound during the controller's own run. Each one is set before it is first used, either in a block above or by the controller:

| Variable | Bound in |
|---|---|
| `G`, `R`, `W`, `A`, `V`, `RC` | Appendix A opening paragraph and first block (`RC` is resolved before PATH changes) |
| `REG` | Appendix A first block |
| `SD_HEAD`, `SD_OLD`, `CC_OLD`, `SD_CONTENT`, `SD_INTERFACE`, `SD_TARBALL`, `CC_CONTENT`, `CC_INTERFACE`, `CC_TARBALL` | Appendix A first block (literals; `SD_HEAD` is widened to the full SHA in N3) |
| `VERSION` (M1 ordered gate) | The package's own release version: 0.4.1 for social, 0.6.1 for crew. It appears as the `version` argument of `package_gate`/`gate_logs`. |
| `PKG_CLONE`, `GAME_CLONE`, `PKG_REPO`, `GAME_REPO` | N1 |
| `API` | N2 |
| `SD_MERGE`, `CC_BRANCH`, `CC_BASE`, `CC_DIR`, `CC_PREFLIGHT`, `PRE_REG` | N3 |
| `CC_HEAD`, `CC_PR`, `CC_CHECKS`, `CC_MERGE` | N5 |
| `GAME_BRANCH`, `GAME_BASE`, `GAME_HEAD`, `GAME_PR`, `GAME_MERGE`, `MERGE_RUN_ID` | N6 |
| `PUBLISH_KEY_FILE` | Controller environment: the path of the controller's existing publisher key file, outside every tree (M3). Never printed. |
| `EXECUTOR_FAMILY` | Controller environment: the executor's model family from the sprint record, for AC6's generator ≠ judge check |
| `L` | Verification Log only: the read-only AILANG core source checkout used for V7, V17 and V29 |

## Appendix D — Upstream report draft and minimal probe

> We are preparing sunholo/crew_core 0.6.1 for Stapledon's Voyage, whose game runtime is AILANG v0.56.1 (05c860a). We also checked v1.0.0-rc.3-36-ga177cb6fd1. With the probe below, the pinned runtime accepts `nth_or` and rejects `nthOr` with IMP010. The 1.0 build accepts `nthOr` and rejects `nth_or` with IMP010 and a rename hint. Each result reproduced in the interpreter and VM. A package that imports either alias cannot compile on both builds under one manifest and source tree. We can use `nth` and match `Some`/`None` here. That works on both builds and preserves the default. Could the stdlib migration guide list compatibility forms for renamed exports used by published packages, or could the registry warn authors when a declared runtime range spans an alias removal? For each module, run `ailang run --quiet --caps IO --entry main FILE`, then repeat with `--bytecode`.

```ailang
module nth_or
import std/list (nth_or)
import std/io (print)
import std/option (Some, None)
pure func at(xs: [int], i: int) -> int = nth_or(xs, i, 0)
export func main() -> () ! {IO} = print(show([at([], 0), at([7, -2, 0], -1), at([7, -2, 0], 0), at([7, -2, 0], 1), at([7, -2, 0], 2), at([7, -2, 0], 3), at([7], 9223372036854775807)]))
```

Save that as `nth_or.ail`. For `nthOr.ail` change the module name, import and `at` call from `nth_or` to `nthOr`. For `nth.ail`, change the module name and import to `nth` and use the exact helper body in M1. The passing stdout in all supported arms is `[0, 0, 7, -2, 0, 0, 0]` (V6).


## Verification Log

Local reads use game `4f6a9771`, package `f16eec7` and social PR head `2935883`. In these rows `A` is the game binary, `RC` is the measured PATH build, and the scratch paths are relative to the rehearsal directory under `scratch_i139`. `L` is the read-only local AILANG core source checkout when inspecting a specific CLI revision. V1–V23 describe the earlier rehearsals and their release table. The iteration 141 measurements below give the current identities and verdicts.

Iteration 139 ran its rehearsal in `scratch_i139/design`. A host reboot killed that run before the crew half finished, so those crew logs stop at their headers. Iteration 140 rebuilt Appendix A from clean archives in `scratch_i139/r140`, using the same refs, the M1 patch and fresh HOMEs. The game lock matches iteration 139's after dropping only `generated_at`. The crew lock matches iteration 139's in every package row. Iteration 139's crew lock kept package main `f16eec7`'s committed header, with `generator` set to `ailang lock v0.54.8-8-gc6dea30c4-dirty`, `ailang_version` set to `v0.54.8-8-gc6dea30c4-dirty` and `generated_at` dated 2026-10-13. Iteration 140's fresh lock has `generator` set to `ailang lock v0.56.1` and `ailang_version` set to `v0.56.1`. Both fields encode the writing binary's version (V22). `cmp_lock` drops them and `lock_header` pins them (V36). Rows V13, V15, V16, V20 and V21, the corrected AC1 `probe_at` and V9's count were measured there. Commands ran one at a time under `bound`, on v0.56.1 (`05c860a`) and the 1.0 RC (`a177cb6`).

| ID | Claim | Command | Observed result |
|---|---|---|---|
| V1 | Ruling, process and pillar reference | `rg -n '^\| D-17[12] \|' design_docs/stapledon-mission.md; sed -n '379,397p' design_docs/stapledon-mission.md; rg -n 'A merge never waits\|generator\|70 to\|check --package\|Report every' CLAUDE.md; test -r ../stapledons-design/vision/core-pillars.md; echo $?; rg -n 'Choices Are Final\|Net' design_docs/planned/r1/m4-7av-sortedjson-keyed-sort.md` | D-171 C points to D-172 C. D-172 C grants these releases with the full gate and orders O3 next. Guardrails give standing permission for relativity and require Mark for other packages. CLAUDE.md stages the independent judge at 70, keeps check beside test, gives the inbox convention and rules out waiting for the GPU at merge. Canon readability rc 1, with the local alignment table as a positive read. |
| V2 | Exact CLI builds and game source | `git rev-parse --short HEAD; "$A" --version; "$RC" --version; cat runtime/VERSION` | Game `4f6a9771`; v0.56.1, commit `05c860aafc3a0d588a9f987000c7c8e4909715ca`; PATH v1.0.0-rc.3-36-ga177cb6fd1, commit `a177cb6fd1fd2ae0e8ae43f9f877d6bea34f35e7`; `runtime/VERSION` v0.56.1. |
| V3 | Social PR source and clean local merge preview | `git -C "$R" rev-parse --short origin/main; git -C "$R" log -3 --oneline 2935883; git -C "$R" rev-list --count 6991f54..origin/main -- packages/social-dynamics; git -C "$R" rev-list --count 6991f54..2935883 -- packages/social-dynamics; git -C "$R" merge-tree "$(git -C "$R" merge-base origin/main 2935883)" origin/main 2935883` | `f16eec7`; `2935883` metadata, `31c23f7` keyed sort, `2a36c86` tests. Main count 0, PR count 3. Read-only merge preview rc 0 with four `merged` paths under the social package, namely changelog, manifest, wire and wire test, and no conflict markers. PR subtree `a38e5e706058172e2a1970b41fe17a6a14e3b293` from `git -C "$R" rev-parse 2935883:packages/social-dynamics`. |
| V4 | Crew main versus old release | `git -C "$R" show ad8f1bc -- packages/crew-core/cohorts.ail; diff -r -x .ailang -x ailang.lock -x tools "$G/runtime/cache/registry/sunholo/crew_core/0.6.0" "$R/packages/crew-core"; git -C "$R" ls-tree -r --name-only f16eec7 -- packages/crew-core/tools` | The diff shows only the two alias substitutions, at lines 4 and 40. The excluded tool path is `tools/gen-example.sh`. Comparing the bundled old crew package with the installed old cache using the same exclusions gave rc 0. |
| V5 | Old manifest and committed hashes | `rg -n '^"sunholo/(social_dynamics\|crew_core)"' sim/ailang.toml "$R/packages/crew-core/ailang.toml"; rg -n '^ailang =' "$R/packages/crew-core/ailang.toml"; jq -r '.packages[] \| [.name,.version,.content_hash,.interface_hash] \| @tsv' sim/ailang.lock` | Sim direct pins are 0.4.0 and 0.6.0. Crew pins social 0.4.0 and declares `>=0.54.0`. Lock has eight registry packages, old social `3ecabb4a…13e9` / `9b3a358a…9ed2`; old crew `2f225363…e589` / `3a651a57…046d`. |
| V6 | Accessor semantics on both runtimes | In `$W/probes`, run `"$A"` and `"$RC" run --quiet --caps IO --entry main FILE` for `nth_or.ail`, `nthOr.ail`, and `nth.ail`. Repeat each with `--bytecode`. | Both engines on both builds print `[0, 0, 7, -2, 0, 0, 0]` for `nth` and their own alias. On the pin `nthOr` exits 1 with `IMP010`. On 1.0 `nth_or` exits 1 with `IMP010` and the rename hint. Iteration 140 ran Appendix A's corrected `probe_at`, which now passes `--bytecode` through `${flags[@]+"${flags[@]}"}` under `set -e`. It returned rc 0: all 8 positive arms printed the control bytes, each alias matched `nth` (`cmp`), and all 4 swapped arms exited 1 with `IMP010`. |
| V7 | Delegation and the candidate edit | `git -C "$L" show 05c860a:std/list.ail \| sed -n '110,140p'; git -C "$L" show a177cb6:std/list.ail \| sed -n '125,152p'; git -C "$L" grep -n 'func nth' v0.54.0 -- std/list.ail; diff -rq -x .ailang -x ailang.lock -x tools "$W/ccold" "$W/crew"; head -10 "$W/crew/CHANGELOG.md` | Both aliases match on `nth(xs, idx)` with `Some(v) => v, None => default`. `nth` has the same Option signature in these sources, including the 0.54.0 source. The candidate differs from the old cache only in cohorts, manifest and changelog after these exclusions. Changelog starts `## 0.6.1` with M1's text. |
| V8 | Prior timing, the comparison input, and prior gate runtimes | `rg -n 'V16 \(it. 108\)\|V18 \(it. 108\)\|V20 \(it. 108\)\|694cd6d3' design_docs/planned/r1/m4-7av-transit-hitch-attribution.md; rg -n 'AC12\|64.80\|66.48\|43.52\|Control tick\|F2' design_docs/planned/r1/m4-7av-sortedjson-keyed-sort-report.md; rg -n 'SJ4\|SJ5' design_docs/planned/r1/m4-7av-sortedjson-keyed-sort-sprint.md; rg -n '^\| AC12' design_docs/planned/r1/m4-first-journey.md` | Historical V16 steady means 62.6–62.7 ms and V18 64.1–64.8 ms. V18 replays up to line 461 and takes 50 steps each from ready states for ticks 459 and 460. V16 diff/encode 17.6–18.1 ms. Historical 109 pairs 64.80/45.06, 66.48/43.92, 65.08/43.52; control 0.32–0.34 ms. Report AC12 wall times strict 220, parity 73, replay 96 and crew parity 50 s. SJ4/SJ5 document hash controls. The GPU gate is M4 AC12's 16.7 ms frame p99. |
| V9 | Fast tier and Git effects of deps | `rg -n '^ci-fast:' Makefile mk; make -qp ci-fast \| sed -n '/^ci-fast:/p'; sed -n '63,67p' Makefile; rg -n 'AILANG_VERSION:\|make ci-fast\|push:\|pull_request:' .github/workflows/ci.yml` | The Make database lists the 27 targets in M5, including prerequisites appended by includes (iteration 140: the `make -qp ci-fast` list equals M5's list in order). Deps runs lock in sim and tools/audio, diffs ignoring `generated_at`, runs `git checkout -q` on both locks, and exits with the diff status. CI invokes `make ci-fast` on the v0.56.1 lane. |
| V10 | Comparison mechanics and golden paths | `sed -n '241,251p;503,505p;515,517p;555,572p;633,647p' Makefile; sed -n '225,255p' tools/replay.py; git ls-files 'tests/replays/*.state.arm64.*' 'tests/crew/*.ndjson'` | Crew recipe compares VM and interpreter summary files, then checks the six recordings against `tests/crew`. Parity uses `diag_thrust600`; replay walks the inputs and generated case. It compares VM to interpreter and to `*.state.arm64.ndjson` bytes or `*.state.arm64.sha256`. Strict compares both engines, with reference or control values on its cases. |
| V11 | Exact offline candidate locks and mixed-pin control | `(cd "$W/crew" && HOME="$W/home" "$A" lock); (cd "$W/bad-dep" && HOME="$W/home" "$A" lock); (cd "$W/game/sim" && HOME="$W/home" "$A" lock && HOME="$W/home" "$A" lock --check); jq -S 'del(.generated_at)' "$W/game/sim/ailang.lock"` | Crew resolved 3 registry packages and social 0.4.1. Mixed pin (crew 0.6.0, social 0.4.1) rc 1, `version conflict: sunholo/social_dynamics`, resolved 0.4.0. Both new pins rc 0, eight registry rows and `ailang.lock is current`. New rows have the table's content and interface hashes. Diff versus the committed lock after dropping the time changes only the two package rows. |
| V12 | Each target rejects each old package in the candidate slot | Under each bad HOME, `perl -e 'alarm 300; exec @ARGV' make "$target" "AILANG=$A" "SCRATCH=$W/run-$scenario"` in the same game copy and lock as V11, for strict, parity, replay and crew-parity. Read each `content changed` line and pair with V20's positive HOME results. | All eight give rc 2. `locked` is the respective table content hash and `current` is V5's old full content hash. Count in target order 1, 1, 12, 1 per package. Wall 0.22–1.09 s per command. |
| V13 | Crew package suite on the old and new lock | `(cd "$W/ccold" && HOME="$W/oldhome" "$A" lock && HOME="$W/oldhome" "$A" test --package .); (cd "$W/crew" && HOME="$W/home" "$A" test --package .); (cd "$W/crew-rc" && HOME="$W/rc-home" "$RC" test --package .)` and Appendix A `test_results` over pinned old/new logs. Iteration 140: the old run was `run_logged "$W/crew-old-test.log"`; the new run was `package_gate`'s `crew-gate/test.log`; the RC run used a fresh `f16eec7` archive with the M1 patch and the scratch crew lock, under `$W/rc-home`. | Old 0.6.0 on its own lock (social 0.4.0): rc 0, `224 tests: 224 passed, 0 failed, 0 skipped`, 423 s at load 12–14. Candidate 0.6.1 (social 0.4.1): rc 0, `224 tests: 224 passed, 0 failed, 0 skipped`, 147 s. `test_results` gives 224 named outcomes for each; `cmp "$W/crew-old.results" "$W/crew-new.results"` rc 0, and both files have SHA-256 `4308a1b8b6b77f7e59d04c2de1cd89c21523c7cb64ce3935a4e63c1b4638f282`. RC observation: rc 0, `224 tests: 224 passed, 0 failed, 0 skipped`, 150 s, with the same 224 named outcomes (`cmp` rc 0). Iteration 140 used 224 in AC2 and N5. Iteration 139's RC log ended in `not found in ailang.lock` compile errors from a tree whose lock was not the scratch lock. Its pinned crew logs stopped at the header when the host rebooted. Neither is used here. |
| V14 | Social package gates and release metadata | In `$W/social` run `"$A" test --package .`, `"$A" check --package .`, `"$A" test --allow-skips wire.ail`, `"$A" pkg quality .`, `grep -Fx '## 0.4.1' CHANGELOG.md` and `grep -A1 '^\[release\]$' ailang.toml`. | 146/146, no fail or skip; 18 files all passed; inline 8 passed, 0 failed, 5 skipped with six sort cases. Quality rc 0, 11/48 contracts verified, 0 refuted, v2 `3d27ec9e9e00…`, effect max IO, 44/44 exports pure, kind fix and changelog true, tests and smoke pass, `✓ no gates`. |
| V15 | Pinned dry runs; sandbox overlap limit | In the package directories with the exact manifests and crew scratch lock, `HOME="$W/home" "$A" publish --dry-run`. Read the full digest lines and `PUB023` from each log. Iteration 140: crew via `package_gate "$W/crew" "$W/home" "$W/crew-gate" 0.6.1`, social as `(cd "$W/social" && HOME="$W/home" run_logged "$W/social-dry.log" 900 "$A" publish --dry-run)`, then `identity` on each log with the release-table values. | Social (iteration 139, re-run in 140 with identical lines): rc 0, 39,670 bytes, all three full hashes in the release table. Pinned social v2 `sha256:ifacev2:3d27ec9e9e004c5719900fc27344266f6102c631eab1b5d8126efc0f104fe56a`. `Tarball ready but not uploaded`. Crew (iteration 140, `crew-gate/dry.log`): rc 0 in 149.6 s, `Tarball: 112196 bytes`, `Tarball hash: sha256:9f93dae9afb5d2930a6da4906e9804108596a3293069717267019274089bc073`, `Content hash: sha256:5ac1a6258ebed76255f5377116d33964e62d32798f688d692ca20a7e8f4614c3`, `Interface hash: sha256:e69f074b4ae01015a8ac92e4e1c35801af36bb5974224c3d1d5744fe81c630e4`, `Interface hash (v2): sha256:ifacev2:3dd6936de8c3ab81b1459b04730d36430bdc5f94963e12d2cda759b060efbb12`, `✓ no gates`, `Tarball ready but not uploaded`. `identity` rc 0 on both logs. Content and interface equal the hashes the table already carried, which iteration 139 read from the scratch game lock. The tarball hash is new to the table. In iteration 139 the overlap probe failed with `lookup storage.googleapis.com: no such host` (`PUB023`). Neither iteration 140 dry run printed `PUB023`. |
| V16 | 1.0 dry-run comparison | In fresh copies of the candidate trees (`$W/social-rc`, `$W/crew-rc` with the scratch crew lock) under `$W/rc-home`, which is seeded from `$W/home`: `HOME="$W/rc-home" "$RC" publish --dry-run`. Compare the exact three digest lines with V15. For the crew refusal, run `"$RC" verify --package .` in `$W/crew-rc` and in an archive of package main `f16eec7:packages/crew-core`, and `"$RC" pkg quality --json .` on the 0.6.0 cache tree. | Social rc 0 and same tarball, content and v1 interface strings as v0.56.1 (re-confirmed in iteration 140). v2 `sha256:ifacev2:30ae4e35ff432b6786c6353de67fc216e752754caccfd32556224fcb7bed0f33` differs. Crew (iteration 140) rc 1 in 178.1 s with `✗ PUB006 7 contract(s) refuted by Z3`, `✗ 1 gate(s) — publish would be refused`, and no digest lines. It still compiled 28 files and attested 224 passed, 0 failed, 0 skipped, with smoke passing. `verify` refutes the same 7 functions on the candidate and on `f16eec7`: `appliedDelta`, `projectName`, `purpose`, `resourceName`, `ruleSource`, `traitDelta` and `yieldsOf`. None of them is in `cohorts.ail`. On 1.0, 0.6.0 fails to compile with `PUB000` (`IMP010` `nth_or`). The 1.0 comparison produced no crew digest for iteration 140's M3. |
| V17 | What identity each command reports | `git -C "$L" show 05c860a:cmd/ailang/pkg_info.go \| sed -n '194,306p;393,398p'; git -C "$L" show 05c860a:internal/pkg/tarball.go \| sed -n '20,100p'; git -C "$L" show 05c860a:internal/pkg/hasher.go \| sed -n '62,95p'; git -C "$L" grep -n '"/version"\|PUB005' 05c860a -- cmd/registry-validator/main.go cmd/registry-validator/validate.go` | `pkg versions` GETs the package detail endpoint and prints the first 20 characters plus `...`. Tarball includes package source/metadata and omits the lock and crew's shell helper. The manifest floor contributes to v1 interface hash. Validator source exposes `/version` and names `PUB005` for interface identity skew. Live validator behavior is N2–N4. |
| V18 | Process bounds | `sed -n '30,40p' tools/rig_check.sh`. Run Appendix A `bound 1 /bin/sh -c 'sleep 10'` and `bound 5 /bin/sh -c 'echo probe_ok'`. | Repository supervisor uses process groups and sends TERM then KILL. Timeout control rc 124, positive rc 0 and `probe_ok`. In the first local game run the bare alarm stopped make at 600.22 s and the recipe later wrote another line. Use the group bound for repeats. |
| V19 | Network limits and CLI command shapes | In scratch, `"$A" pkg versions sunholo/social_dynamics` and `"$A" pkg versions sunholo/crew_core`, followed by `"$A" pkg versions --help` and `"$A" messages send --help`. `curl -fsSL --max-time 25 -o "$W/ev/7av-iter108-evidence.tgz" https://storage.googleapis.com/stapledons-voyage-assets/benchmarks/7av-iter108/7av-iter108-evidence.tgz`; `rg -o '694cd6d3da02c0ec97b77f584877bbb43c932b1aa9e677fe8bdce0917b9fccd3' design_docs/planned/r1/m4-7av-transit-hitch-attribution.md`. | Both registry queries rc 1, DNS failure at `registry.ailang.sunholo.com`. Help prints versions usage and message `-from`, `-title`. Fixture download rc 6 (DNS); positive local doc read prints the archive SHA. Controller reported last-visible old releases only; N2 repeats the live check. |
| V20 | Game's two-pin positive HOME | Iteration 140: from `$W/game` with the scratch two-pin lock, which matches iteration 139's apart from `generated_at`, run Appendix A `determinism "$W/home" "$W/bad-crew" "$W/bad-social" scratch`. Every check result was recorded, and each positive was bounded at 1500 s so its wall time could be measured. | All four positives rc 0. `strict` took 486.8 s (load 5.5–7.8) and printed `strict digestScripted: crossing chunks 15 holds 1 turn 391 digest a9a7c96e3b78a6c05cdfd7ef6e23c3d7b76fe9d664ef0a660b26911b6d766b03`. `parity` took 161.0 s and printed `replay: 1 cases, all identical`. `replay` took 289.5 s and printed `replay: 12 cases, all identical (289.3 s wall)`. `crew-parity` took 84.3 s and printed `crew-parity: ok (6 recordings, VM == interpreter; console_v2: …; crossing_hold: the digest per chunk, repeat run identical)`. The interleaved negatives repeat V12: all eight rc 2, with the expected locked/current pair 1, 1, 12 and 1 times per package, in 0.05–0.56 s. Iteration 139's bare `alarm 600` had killed `strict` at 600.22 s (rc 142), so Appendix A now allows 900 s. |
| V21 | Crew check and quality | In the crew candidate package directory with the scratch lock, `HOME="$W/home" "$A" check --package .` and `HOME="$W/home" "$A" pkg quality .` (iteration 140: steps of `package_gate "$W/crew" "$W/home" "$W/crew-gate" 0.6.1`, then `gate_logs "$W/crew-gate" 224 28 0.6.1`). | Check rc 0, `28 files checked, all passed`. It took 4.4 s on a warm cache, against 120.75 s in iteration 139's concurrent rehearsal. Quality rc 0 in 169.9 s: compile 28 files; contracts 20/124 verified, 0 refuted; interface v2 `3dd6936de8c3…` (177 signatures); effects max IO; `release: kind fix changelog_section true`; 123/123 exports pure; `tests: [attested] 14 files, 224 passed, 0 failed, 0 skipped`; `smoke: [attested] present true passed true`; `✓ no gates`. `gate_logs` rc 0. The file count in AC2 and N5 is therefore 28. |
| V22 | Lock reproducibility across trees and HOMEs; what the header fields encode (quorum round 2) | `for f in crew/ailang.lock game/sim/ailang.lock; do diff <(jq -S 'del(.generated_at)' scratch_i139/design/$f) <(jq -S 'del(.generated_at)' scratch_i139/r140/$f); done; jq -S 'del(.packages)' scratch_i139/r140/crew/ailang.lock scratch_i139/design/crew/ailang.lock; git -C "$R" show f16eec7:packages/crew-core/ailang.lock \| jq -S '{ailang_version,generated_at,generator}'; shasum -a 256 "$A"` (controller, iteration 140, read only). The designer reread the saved crew headers with `jq -c '{generator,ailang_version}'` in iteration 141. | Game lock: iteration 139 (`scratch_i139/design`, HOME `design/home`) and iteration 140 (`scratch_i139/r140`, HOME `r140/home`), two trees and two HOMEs with the same binary: `diff` rc 0 after dropping only `generated_at`. Crew lock: rc 1. `ailang_version` goes from `v0.54.8-8-gc6dea30c4-dirty` to `v0.56.1` and `generator` goes from `ailang lock v0.54.8-8-gc6dea30c4-dirty` to `ailang lock v0.56.1`. Those are the only differing lines. The social row is 0.4.1 with content `09a86dc2…c688` in both. The iteration 139 header equals package main `f16eec7`'s committed crew lock header (`generated_at` 2026-10-13T18:54:01Z), so that file kept its old header. Both fields encode the writing binary's version only. `$A` SHA-256 is `a0e4ba8b381c28c643b68ed3c8618f9483a775280ce7b55f44b81c66bf15cb83`; the executor and the controller use this same file. |
| V23 | What the live validator does with each candidate (controller, iteration 140, before any upload) | `curl -fsS --max-time 30 https://registry.ailang.sunholo.com/version`; `gh release download v0.64.1 --repo sunholo-data/ailang -p darwin.arm64.ailang.tar.gz` and its `.sha256`; in copies of the r140 social and crew trees with a private HOME, `"$V64" publish --dry-run` and `"$V64" verify --package . --json`; `git -C "$L" grep -n 'verify", "--package' f43d12e -- cmd/registry-validator/validate.go` | Validator `v0.64.1` (`f43d12e`). The release tarball SHA-256 `18ab6a93…5f53` equals its `.sha256`. The validator runs `ailang verify --package . --json --wall-cap 120s` server-side (`validate.go:126`), and `internal/pkg/quality.go:307` turns any counterexample into gate `PUB006`. Social 0.4.1 on v0.64.1: rc 0, tarball `a175958a…37ae`, content `09a86dc2…c688`, interface `9b3a358a…9ed2`, all equal to the release table, `✓ no gates`. Crew 0.6.1 on v0.64.1: rc 1, `contracts: ✗ 44/124 verified, 7 refuted`, `✗ PUB006 7 contract(s) refuted by Z3`, publish refused. Verify JSON: 7 `counterexample`, each `witness replayed at runtime: ensures clause 1 is false`, in `traitDelta`, `appliedDelta`, `ruleSource`, `yieldsOf`, `projectName`, `purpose` and `resourceName` (for example `traitDelta` for `o = DeniedRelief, ocean = [{ id: "neuroticism", value: -187 }]`). The judge's control: an unpatched `f16eec7` crew-core gives the same 7 on v0.64.1. On v0.56.1 the candidate's `pkg quality` reports 0 refuted (V21). |
| N1 | GitHub current refs | Appendix C N1. | UNMEASURED (needs network; controller to run) |
| N2 | Registry release availability and validator version | Appendix C N2, including both immediate pre-upload reads. | UNMEASURED (needs network; controller to run) |
| N3 | Social merge, live quality and publish | Appendix C N3, including the paired A/V preflight on both refs. | UNMEASURED (needs network; controller to run) |
| N4 | Published digests, both versions | Appendix C N4. | UNMEASURED (needs network; controller to run) |
| N5 | Live crew lock, quality, branch, merge and publish | Appendix C N5, including #207 closure. | UNMEASURED (needs network; controller to run) |
| N6 | Game live lock, make deps, real-pin tests, local and remote fast tier and merge | Appendix C N6. | UNMEASURED (needs network; controller to run) |
| N7 | Evidence download and real-pin headless decision-day numbers | Appendix C N7 and Appendix B. | UNMEASURED (needs network; controller to run) |
| N8 | Upstream receipt | Appendix C N8. | UNMEASURED (needs network; controller to run) |

### Iteration 141 measurements

In these rows W is `/Users/voightkampff/scratch_i141`. `source "$W/env.sh"` binds G, R, W, A and V. `run TAG DIR HOME LIMIT COMMAND` runs from DIR, deletes the old output files and records `logs/TAG.log`, `logs/TAG.err` and `logs/TAG.rc`. P is `/Users/voightkampff/scratch_i139`. A `.log` from `verify --json` is JSON. V1–V23 describe the prior iteration. In the new logs, `crew-final` and `game-final` identify the final scratch trees after the test adjustment in V34. Earlier candidate logs describe the draft with record-list equality.

| ID | Claim | Command and output | Observed result |
|---|---|---|---|
| V24 | Local refs, exact binaries and quorum artifacts | `git rev-parse --short HEAD; git branch --show-current; git -C "$R" rev-parse origin/main origin/fix/social-dynamics-sortedjson-keyed origin/fix/crew-core-contract-counterexamples; "$A" --version; "$V" --version; shasum -a 256 "$A" "$V"` → `logs/refs.log`. `(cd "$P/ctl140/v0641/dl" && shasum -a 256 -c darwin.arm64.ailang.tar.gz.sha256)` → `logs/scope.log`. `jq .` over both supplied quorum JSON files → `logs/quorum.log`. | Game `d1c9f147` on `sprint/r1-7bh-crew-contracts-iter141`. Package main `f16eec7`, social head `2935883`, #207 head `3f44661`. A reports v0.56.1, commit `05c860a`, SHA-256 `a0e4ba8b381c28c643b68ed3c8618f9483a775280ce7b55f44b81c66bf15cb83`. V reports v0.64.1, commit `f43d12e3ced8f42dc7dfb9311b593dd9e1d4f464`, SHA-256 `67c2d9b602f8bc73358a69b1d02b56c32800fd4bf7610d2a960f59001949488b`. The retained release archive matches its checksum. Both old quorum rounds blocked on the premises described in the Quorum verification log. |
| V25 | #207 merge preview and original contracts on V | `git -C "$R" merge-tree 6991f54 f16eec7 3f44661` → `logs/merge.log`. `git -C "$R" diff 6991f54 3f44661 --relative=packages/crew-core -- packages/crew-core >"$W/pr207.diff"` and `(cd "$W/merge-preview" && patch -p1 <"$W/pr207.diff")` on the main archive → `logs/merge-apply.log`. `diff -qr -x cohorts.ail -x ailang.lock -x .ailang "$W/merge-preview" "$W/pr207"` and `git -C "$R" show f16eec7:packages/crew-core/cohorts.ail` piped to `cmp - "$W/merge-preview/cohorts.ail"` → `logs/merge-compare.log`. `run pr-lock "$W/merge-preview" "$W/home-pr" 180 "$A" lock`; `run pr207-verify "$W/merge-preview" "$W/home-pr" 900 "$V" verify --package . --json`. | Four paths merge cleanly and the scratch copy retains main's later `cohorts.ail`. The PR still pins social 0.4.0. V reports `ruleSource` and `yieldsOf` verified. The command returns 1 for the five remaining counterexamples. The released V build supports the `take` expression in this contract. |
| V26 | Witnesses, decoder invariant and changed files | `jq -c '.modules[] \| .module as $m \| .results[] \| select(.status=="counterexample") \| . + {module:$m}' "$P/ctl140/v0641/crew-verify.json"` → `logs/witness.log`. `bash "$W/provenance.sh"` → `logs/scope.log`, including `diff -qr -x .ailang "$W/crew-base" "$W/crew"` and the source reads for `readYields`, `assemble` and the game decoder. `cmp "$W/crew/policy.ail" "$W/merge-preview/policy.ail"` → `logs/policy-hunk.log`. | Seven replayed witness shapes as listed in M1. The decoder bounds the per-recipe yield list, rejects duplicate IDs and concatenates work yields. The proposed yield contract keeps the list filter unchanged. The crew scope is the AC11 list. `git --no-optional-locks diff --no-index --numstat "$W/crew-base" "$W/crew-final-provenance"` and the matching final totals in `logs/crew-final-numstat.log` give 12 paths, 77 additions and 22 deletions. The game archive differs in its scratch manifest and lock. The policy module matches the PR's version byte for byte. `python3 "$W/rebuild-from-doc.py" DOC "$W/doc-rebuild-final"` and `diff -qr -x ailang.lock -x .ailang "$W/doc-rebuild-final" "$W/crew-final"` confirm that the stated edits reconstruct the measured source. See `logs/doc-final-rebuild.log`. |
| V27 | V verdicts on the revised crew tree | `run final-V-verify "$W/crew-final" "$W/home-final" 900 env GOMAXPROCS=4 "$V" verify --package . --json` → `logs/final-V-verify.{log,err,rc}`. Draft run `run new-crew-verify "$W/crew" "$W/home" 900 "$V" verify --package . --json` → `logs/new-crew-verify.{log,err,rc}`. | Final package rc 1. The complete JSON reports 0 counterexamples. Use the separate dry-run status for the release gate. |
| V28 | Pinned verdicts and quality | `run final-A-verify "$W/crew-final-A" "$W/home-final" 600 env GOMAXPROCS=4 "$A" verify --package . --json` → `logs/final-A-verify.{log,err,rc}`. `run final-A-check "$W/crew-final-A" "$W/home-final" 600 env GOMAXPROCS=4 "$A" check --package .` → `logs/final-A-check.{log,err,rc}`. Draft observations in `logs/candidate-A-verify`, `logs/new-crew-quality` and `logs/crew-final-check` record `"$A" verify --package . --json`, `"$A" pkg quality --json .` and `"$A" check --package .` respectively. | Final package rc 1. The complete JSON reports 0 counterexamples. The final A package check returns 0 and prints 28 files checked. Standalone A quality was UNMEASURED in the designer run (wall cap). The A dry run includes the same quality gate: controller C2, `✓ no gates`, 0 refuted. |
| V29 | Release identities and dry runs | For each `BIN=A,V`, `run "social-$BIN-dry" "$W/social" "$W/home-social/$BIN" 900 "$CLIENT" publish --dry-run`, where CLIENT is the corresponding binary. For crew, `run "final-$BIN-dry" "$W/crew-final-$BIN" "$W/home-final" 1800 env GOMAXPROCS=4 "$CLIENT" publish --dry-run`. See `logs/social-{A,V}-dry.{log,err,rc}` and `logs/final-{A,V}-dry.{log,err,rc}`. | Social returns 0 on both clients and matches all three prior release hashes. Final crew dry runs: controller C1 (V) and C2 (A), both rc 0 with the table's three hashes. The content and interface are measured in the final game lock (V32). The tarball comes from the two release-source packaging probes below. Registry export overlap is **UNINFORMATIVE UNDER SANDBOX** where the dry-run log prints PUB023 with DNS failure. N3 and N5 repeat the full check with network access. `bash "$W/final-tarball-probe.sh"` runs `CreateTarball` and `TarballHash` from both CLI source refs against clean archives. `logs/final-tarball-05c860a.log` and `logs/final-tarball-f43d12e.log` reproduce the prior social and crew control hashes and give the final crew tarball hash. Retain the separate v2 lines from dry runs. |
| V30 | 7bi helper positive and mutation controls | Extract `identity`, `gate_logs` and `helper_drill` from Appendix A. Run `bash -c 'set +e; set +o pipefail; source "$1/helper-functions.sh"; helper_drill "$1/social-drill-gate" "$1/helper-drill"' bash "$W"` → `logs/helper-drill.{log,rc}`. The source combines the retained iteration 140 social test/check/quality logs with this iteration's A and V dry logs from the identical social archive. | Drill rc 0. `identity control=0 mutated=1; gate_logs control=0 mutated=1`. The test mutation leaves all subsequent log checks healthy. |
| V31 | Crew suite outcomes and names | `run crew-old-test "$W/ccold" "$W/home-old" 900 "$A" test --package .` and `run crew-old-retry "$W/ccold" "$W/home-old" 1200 env GOMAXPROCS=4 "$A" test --package .`. For the final candidate, `run final-A-test "$W/crew-final-A" "$W/home-final" 1800 env GOMAXPROCS=4 "$A" test --package .`. `check_crew_names "$P/exec140/crew-old-test.log" "$W/logs/final-A-test.log" "$W/crew-names"` → `logs/crew-names.{log,rc}`. `bash "$W/final-source-names.sh"` → `logs/final-source-names.log`. `diff -qr -x .ailang -x ailang.lock "$W/ccold" "$P/exec140/ccold"` and `cmp` on both locks after dropping `generated_at` → `logs/old-baseline-identity.log`. | The old source and normalized lock match the iteration 140 baseline, which passed 224 tests in its retained log. The source counts are 224 and 231. The old names match the iteration 140 runtime log, and only the seven M1 names are added. V34 changes a witness expression without renaming it. The designer's pinned suite runs did not complete (rc 124). Controller C3 and C4: old 224 passed, new 231 passed, names rc 0 with exactly the seven witness names added. |
| V32 | Scratch locks and all substituted-cache controls | `bash "$W/final-tree.sh"` → `logs/final-tree.log` and `logs/final-{crew,game}-lock*`. `bash "$W/final-provenance.sh"` → `logs/final-lock-identity.log`. `bash "$W/final-negatives.sh"` runs `make "$target" "AILANG=$A" "SCRATCH=$W/run-bad-$sub-$target"` in the final game archive under each substituted HOME → `logs/final-bad-{crew,social}-{strict,parity,replay,crew-parity}.{log,err,rc}`. | Both locks and `lock --check` rc 0. The game lock has the new package rows and the other six rows match the base. Both candidate locks carry the v0.56.1 header quoted in V36. All eight negative targets return 2 with the respective full locked/current digest pair. |
| V34 | Pinned test-runner compatibility and the final witness assertion | Draft `run crew-A-witnesses "$W/witness-only" "$W/home" 600 env GOMAXPROCS=4 "$A" test --package .` → `logs/crew-A-witnesses.{log,err,rc}`. Final `run final-A-witnesses "$W/witness-only" "$W/home-final" 600 env GOMAXPROCS=4 "$A" test --package .` → `logs/final-A-witnesses.{log,err,rc}`. This witness-only copy uses the same witness bodies and decoder fixture. `logs/final-tree.log` records the only source diff from the first crew draft. | The first pinned witness run gives six passes and one failure. Its named-test compiler rejects equality on the anonymous yield-record list, even though V's draft dry run attests 231 passing tests in `logs/crew-V-dry.log`. M1 now compares the ordered integer amounts. The implementation and all seven contracts are byte-identical across the two drafts. The final A witness-only run returns 0 with all seven named witness tests passing. |
| V35 | Live validator reply and N2 selector (quorum round 3) | `curl -fsS --max-time 30 https://registry.ailang.sunholo.com/version` → `q2/m1-version.json`. Run `jq -e '.validator == "v0.64.1"'` on the saved reply and on a copy with `.validator` set to `"v0.65.0"`. Run the former `.ailang` selector on the saved reply. | Top-level keys are `ailang`, `features` and `validator`. The `.ailang` value is a multiline build banner starting with `AILANG v0.64.1` and `Commit: f43d12e`. The corrected selector returns rc 0 on the saved reply. The previous selector returns rc 1 on that reply, and the corrected selector returns rc 1 on the modified copy. |
| V36 | Verbatim lock headers and the `lock_header` gate (quorum round 3) | `jq -c '{generator, ailang_version}'` on committed `sim/ailang.lock` and `$W/{game-final/sim,crew-final-A,crew-final}/ailang.lock`. Run Appendix A's `lock_header` on `$W/crew-final/ailang.lock` and the saved controls `q2/mut-gen.lock` and `q2/mut-ver.lock`. | All four real locks print `{"generator":"ailang lock v0.56.1","ailang_version":"v0.56.1"}`. The gate returns rc 0 on the real crew-final lock, rc 1 on `mut-gen.lock` with `.generator` set to `"ailang lock v0.64.1"`, and rc 1 on `mut-ver.lock` with `.ailang_version` set to `"v0.56.0"`. |
| V37 | Package JSON, CLI version blocks and N2/N4 selectors (quorum round 3) | For `p` in `crew_core` and `social_dynamics`, `curl -fsS --max-time 30 "$API/api/packages/sunholo/$p"` → `q2/m2-pkg-$p.json` and `"$A" pkg versions "sunholo/$p"` → `q2/m3-versions-$p.log`. Run the `version_free` jq check on `q2/m2-pkg-crew_core.json` for `0.6.0` and `0.6.1`. Run `registry_show_ctl` from `q2/rs.sh` against those saved crew JSON and CLI replies, with extracted blocks in `q2/version-crew_core-{0.6.0,0.6.1}.block`. | Both JSON replies have keys `dependents`, `index` and `versions`. The `.versions` array contains objects with `.version` and full SHA-256 strings at `.metadata.content_hash`, `.metadata.interface_hash` and `.metadata.tarball_hash`. CLI blocks start with rows such as `v0.6.0 ← latest` and contain indented hash lines such as `  Content:    sha256:2f225363ef8a9...` (20-character prefix, then `...`). `version_free` returns rc 1 for the present `0.6.0` and rc 0 for the absent `0.6.1`. The text and JSON checks return rc 0 for `0.6.0` with its real hashes, rc 1 when the tarball hash's last character is changed, and rc 1 for the absent `0.6.1`. |
| V38 | Overlap-probe skip text (quorum round 4) | `grep -n 'PUB023'` over `$W/logs/social-A-dry.log`, `$W/logs/social-V-dry.log` (sandboxed, no DNS), `$P/design/social-dry-pinned.log`, `social-dry-rc.log` and `social-quality-pinned.log` (iteration 139), and the networked controller logs `$W/logs/ctl141-final-{A,V}-dry.log` | All five sandboxed logs carry `  · PUB023 registry export-overlap check did not run: failed to fetch registry index: Get "https://storage.googleapis.com/ailang-registry/index.json?t=…": dial tcp: lookup storage.googleapis.com: no such host`. The old literal is a substring of it. The two networked logs carry no PUB023 line (the positive control for absence). `require_overlap_log` now matches `PUB023|registry export-overlap check did not run`. |
| V39 | A substituted cache still fails with network available (quorum round 4) | `run ctl141-net-bad-crew-strict "$W/game-final-negative" "$W/negative-final-crew" 300 make strict "AILANG=$A" "SCRATCH=$W/run-ctl141-net-bad-crew-strict"` outside the sandbox; `curl -o /dev/null -w '%{http_code}' https://storage.googleapis.com/ailang-registry/index.json` in the same call | rc 2 with `Error: package resolution setup failed: dependency sunholo/crew_core content changed (locked: sha256:ec44cb78…, current: sha256:2f225363…)`; the network read returned HTTP 200, so the resolver did not refetch on mismatch. N2 repeats this before the first upload. |
| V40 | `wait_run_id` and the empty `gh run list` answer (quorum round 4) | Real reads: `gh run list --repo sunholo-data/stapledons-godot --workflow ci.yml --event push --commit <sha> --json databaseId --jq …` on `d1c9f147` (main's head, which has no push run) and `4f6a9771` (has one). Drill: `bash q2/wr-drill.sh "$W/q2"` → `q2/wr-drill.log`, with `gh`, `date` and `sleep` stubbed (15 s per sleep) | On `d1c9f147` both `.[0].databaseId` and `.[0].databaseId // empty` print an empty string (gh printed no `null` here; the `// empty` form is kept regardless). On `4f6a9771` the new form prints `46825434119`. Drill: present → rc 0, id 777, 1 call; empty three times then present → rc 0, id 888, 4 calls; always empty → rc 1 at the 600 s deadline after 40 calls. |

The controller measured V35–V37 outside the sandbox on 2026-12-03 around 02:15Z. Paths under `q2/` are relative to `$W`. The designer reread the saved replies, CLI output and lock fields and reproduced the exit codes locally. The local run piped the validator mutation to jq and used `cmp` to check the extracted version blocks against the saved blocks.

#### Per-function verifier verdicts

V27 and V28 name the complete package JSON outputs. The pinned quality result is a package gate. The standalone verifier provides the individual pinned verdicts.

| Function | V v0.64.1, V27 | A v0.56.1, V28 |
|---|---|---|
| `traitDelta` | Skipped after a bounded solver timeout | Skipped, unsupported encoding |
| `appliedDelta` | Inconclusive at bounded depth 3. Replay satisfied the revised contract on the model input. | Skipped, unsupported encoding |
| `ruleSource` | Verified at bounded depth 3 | Skipped, unsupported encoding |
| `yieldsOf` | Verified at bounded depth 3 | Skipped, unsupported encoding |
| `projectName` | Inconclusive at bounded depth 3. Replay satisfied the revised contract on the model input. | Skipped, unsupported encoding |
| `purpose` | Inconclusive at bounded depth 3. Replay satisfied the revised contract on the model input. | Skipped, unsupported encoding |
| `resourceName` | Inconclusive at bounded depth 3. Replay satisfied the revised contract on the model input. | Skipped, unsupported encoding |

#### V33 — Game targets under both pins

Run `bash "$W/game.sh" base strict parity replay crew-parity` for the old pin. The warm baseline runs use `bash "$W/game-recheck.sh" base "$target"` and an 1800 s bound. The final candidate commands below run in `$W/game-final` under `$W/home-final`, using `bash "$W/game-final-check.sh" final "$target"`. The two trees use the same game sources and goldens. `diff -qr -x .ailang -x .godot "$W/game-base" "$W/game-final"` in `logs/game-final-source-delta.log` lists only the pin manifest and lock. `make -qp ci-fast` in `logs/game-targets.log` confirms the listed fast-tier prereqs and the shared strict and parity prerequisites. All runs unset `SESSION` and `TICKS`. Baseline logs start with `logs/base-$target` and final candidate logs with `logs/final-$target-retry`. A host load snapshot is in `logs/host-load.log` from `date; uptime`.

| Exact final candidate command | Old pin | Revised pin |
|---|---|---|
| `HOME="$W/home-final" bound 1800 env GOMAXPROCS=4 make strict "AILANG=$A" "SCRATCH=$W/run-final-strict-retry"` | Designer run UNMEASURED (rc 124). Controller C5: rc 0. | Designer run UNMEASURED. Controller C5: rc 0, output identical to the old pin apart from timings. |
| `HOME="$W/home-final" bound 1800 env GOMAXPROCS=4 make parity "AILANG=$A" "SCRATCH=$W/run-final-parity-retry"` | Designer run UNMEASURED (rc 124). Controller C5: rc 0. | Designer run UNMEASURED. Controller C5: rc 0, `diag_thrust600` sha256 `1e9413ef538f0b0a` on both pins. |
| `HOME="$W/home-final" bound 1800 env GOMAXPROCS=4 make replay "AILANG=$A" "SCRATCH=$W/run-final-replay-retry"` | Designer run UNMEASURED (rc 124). Controller C5: rc 0, 12 cases identical. | Designer run UNMEASURED. Controller C5: rc 0, 12 cases identical, `session10k` sha256 `e8863a867c78251b` on both pins. |
| `HOME="$W/home-final" bound 1800 env GOMAXPROCS=4 make crew-parity "AILANG=$A" "SCRATCH=$W/run-final-crew-parity-retry"` | rc 0 in `logs/base-crew-parity-retry.log`. 6 recordings match VM, interpreter and goldens. Controller C5: rc 0. | Designer run UNMEASURED. Controller C5: rc 0, and `vm.txt` and `interp.txt` are byte-identical to the old pin's (`cmp`). |

The designer's game and suite runs timed out because its sandboxed session left about 20 bounded runs going at once on a 16-core host at load 55–75. The controller stopped those orphans (their result wrappers had already exited, so they could write no `.rc`) and re-ran every UNMEASURED row outside the sandbox, at most two at a time, with fresh `ctl141-*` tags. See C1–C6 below.

#### Controller measurements (iteration 141)

`bash "$W/ctl141.sh"` sources `$W/env.sh`, unsets `SESSION` and `TICKS`, and calls the designer's `run` helper with new tags. Logs are `$W/logs/ctl141-<tag>.{log,err,rc}`, progress in `$W/logs/ctl141-progress.log`. Host load fell from 37 to 9 during the runs (`uptime`).

| ID | Claim | Command and output | Observed result |
|---|---|---|---|
| C1 | The validator build accepts the final crew tree | `run ctl141-final-V-dry "$W/crew-final-V" "$W/home-final" 1800 env GOMAXPROCS=4 "$V" publish --dry-run` | rc 0, `✓ no gates`. `contracts: ✓ 45/124 verified, 0 refuted`. `tests: [attested] 14 files, 231 passed, 0 failed`. Content `sha256:ec44cb78…`, interface `sha256:e69f074b…`, tarball `sha256:4af785dd…`, equal to the release table. PUB016 (59 skipped) is a warning, not a gate. No overlap diagnostic with network access. |
| C2 | The pinned client accepts the final crew tree | `run ctl141-final-A-dry "$W/crew-final-A" "$W/home-final" 1800 env GOMAXPROCS=4 "$A" publish --dry-run` | rc 0, `✓ no gates`, `0 refuted`, 231 passed, and the same three hashes as C1. |
| C3 | Final crew suite on the pinned runtime | `run ctl141-final-A-test "$W/crew-final-A" "$W/home-final" 1800 env GOMAXPROCS=4 "$A" test --package .` | rc 0, `231 tests: 231 passed, 0 failed, 0 skipped`. |
| C4 | Old crew suite and the names comparison | `run ctl141-old-A-test "$W/ccold" "$W/home-old" 1800 env GOMAXPROCS=4 "$A" test --package .`, then Appendix A `check_crew_names "$W/logs/ctl141-old-A-test.log" "$W/logs/ctl141-final-A-test.log" "$W/ctl141-names"` | Old rc 0, `224 passed`. Names rc 0: 224 old, 231 new, `lost` empty, `added` is exactly the seven witness names. |
| C5 | Game targets under both pins | For each of `crew-parity replay strict parity`: `run ctl141-base-$t "$W/game-base" "$W/home-old" 1800 env GOMAXPROCS=4 make $t "AILANG=$A" "SCRATCH=$W/run-ctl141-base-$t"` and the same with `final`, `game-final` and `home-final` | All eight rc 0. `crew-parity`: 6 recordings, VM == interpreter == goldens on both pins, and `cmp` of both arms' `vm.txt` and `interp.txt` across pins is equal. `replay`: 12 cases identical on both pins. `parity`: identical on both pins. `strict`: rc 0 on both, and the two logs match after removing timing lines (crossing digest `a9a7c96e…` on both). |
| C6 | The live validator version | `curl -fsS --max-time 30 https://registry.ailang.sunholo.com/version` at the start of iteration 141 | `"validator":"v0.64.1"`, commit `f43d12e`. N2 repeats this before each upload. |

The first draft also completed `bash "$W/game-recheck.sh" candidate crew-parity`, rc 0 in `logs/candidate-crew-parity-retry.{log,rc}`. `bash "$W/compare-game-crew.sh" candidate` checks all six old and first-draft candidate recordings with `cmp`, then hashes them. `logs/draft-game-crew-identity.log` reports a byte-for-byte match. V34 records the single test-assertion edit after the first draft. The final candidate column requires a completed run using the final lock.

## Quorum verification log

### Round 1 — 2026-12-02T13:47:11Z, BLOCKED 3/3

Seats were gemini-4-carbon, oc-glm-5-3 and oc-kimi-k3. All three rejected the doc on the same ground: Gate 1, premise verification. None of them disputed the design direction, and the controller seat passed it as in scope of D-172 C.

| # | Objection (seats) | What iteration 140 changed | Evidence |
|---|---|---|---|
| 1 | The release table's crew tarball cell was the literal `CREW_TARBALL`, and Appendix A set `CC_TARBALL=CREW_TARBALL_RAW` (all three) | Both now hold the measured `sha256:9f93dae9afb5d2930a6da4906e9804108596a3293069717267019274089bc073`. The crew content and interface hashes in the table are unchanged; the pinned dry run reproduced both exactly, and `identity` returned rc 0. | V15 |
| 2 | AC2 and N5 (the branch gate and the merge gate) passed the unbound `CREW_TESTS` and `CREW_FILES` to `gate_logs` (all three) | All three calls are now `gate_logs … 224 28 0.6.1`. The doc's own `gate_logs` returns rc 0 on the iteration 140 crew gate logs. | V13, V21 |
| 3 | V13, V15, V16, V20 and V21 recorded log-name tokens instead of observations (all three) | Each row now records its command, rc, timing and key output lines. | V13, V15, V16, V20, V21 |
| 4 | The crew content and interface hashes had no logged provenance (glm, kimi) | The pinned crew dry run printed both full strings, equal to the table. Social's three digests were re-confirmed. | V15, V16 |
| 5 | "Replay byte-identical under the new pins" was asserted, not shown (glm, kimi) | `strict`, `parity`, `replay` and `crew-parity` all returned rc 0 under the two-pin HOME, with their pass lines recorded. The eight substituted-cache controls returned rc 2 in the same run. | V20, V12 |
| 6 | The crew 1.0-arm v2 comparison was missing (glm) | Measured. The 1.0 build refuses the crew dry run with `PUB006`. The same 7 refutations occur on package main `f16eec7`, and none is in `cohorts.ail`. M3 now states that the 1.0 publisher route is closed for crew; a crew `PUB005` is a stopped release. | V16, M3 |
| 7 | `probe_at` escaped `\${flags[@]}`, so `--bytecode` never reached the CLI, and an empty array breaks `set -u` on Bash 3.2. The body also had no `set -e` (catch from all three) | Changed to `${flags[@]+"${flags[@]}"}` inside a `set -e` subshell, which also creates its probe HOMEs. Rerun with rc 0. | V6 |
| 8 | M5 lists 27 `ci-fast` prerequisites but V9 said 26 (glm) | V9 now says 27, and the `make -qp` list matches M5's list in order. | V9 |

The other edits are an evidence-based timeout and one controller binding. Positive determinism targets are now allowed 900 s, up from 600: iteration 140 measured `strict` at 487 s, and iteration 139 lost it at 600 s (V20). N6 now binds `MERGE_RUN_ID` explicitly. The run-time variables are listed under Appendix C's note. Direction, milestones, ownership, rollback and scope are unchanged. N1–N8 remain UNMEASURED for the controller.

### Round 2 — 2026-12-02T14:40:55Z, BLOCKED 2/3

Same seats. gemini-4-carbon passed. oc-glm-5-3 and oc-kimi-k3 rejected on one surface: every `cmp_lock` gate dropped only `generated_at`, while the round-1 revision's own note said the iteration 139 and 140 locks matched only after dropping a second, unnamed generator field. Neither disputed the direction, and both wrote the fix. The controller measured the premise first (rule 3f) and then applied the reviewers' fixes under the narrow-refinement carve-out in iteration 140.

| # | Objection (seats) | Change (reviewer's proposed fix) | Evidence |
|---|---|---|---|
| 9 | Lock equality after dropping only `generated_at` is unestablished across environments, and the doc's own 139/140 note contradicts it (glm, kimi) | Measured: the game lock is identical across two trees and two HOMEs after dropping only `generated_at`; the crew difference was iteration 139's stale committed header, and both header fields encode the writing binary's version only. Per kimi's fix, `cmp_lock` now drops `generated_at`, `generator` and `ailang_version` (the measured field names). Per glm's fix, the binary is pinned instead of silently dropped: new `lock_header` asserts `ailang lock v0.56.1` on both locks, and V22 records `$A`'s SHA-256. M4, M5, AC7 and AC8 now say so. | V22, Appendix A, M4, M5, AC7, AC8 |
| 10 | V11's "only the two package rows" and the 139/140 header variance cannot both hold unless the field's inputs are identified (glm) | Both hold: V11 compares the game lock, whose committed header is already `v0.56.1`; the header variance is in the crew lock only. The intro paragraph above the table now says which lock differed and why. | V11, V22 |

Non-blocking (gemini): N6's `gh run list` reads straight after `gh pr create` and `gh pr merge` can return empty while GitHub queues the run. The controller polls those reads in a bounded `date +%s` loop and treats an empty answer as not yet, never as a pass or a failure. Round 4 found that N6 did not yet do this; it now does, through `wait_run_id` (V40).

### Round 3 — 2026-12-03T02:09:32Z, BLOCKED 3/3

All three objections in round 3 concerned one surface, the Appendix C network helpers.

| Seat | Surface | Measurement and change |
|---|---|---|
| gemini-4-carbon | Appendix C network helpers, N2 `validator_version` | `/version` puts the release in `.validator`. The old selector failed on the live reply. N2 now checks `.validator`, and V35 records the passing reply and both failing controls. |
| oc-glm-5-3 | Appendix C network helpers, N5/N6 calls to `lock_header` | Four real locks carry `"generator":"ailang lock v0.56.1"` and `"ailang_version":"v0.56.1"`. The real crew lock passed and both field mutations failed. V36 records the literal and the controls for the existing gate. V22 and the Verification Log intro now quote the header fields separately. |
| oc-kimi-k3 | Appendix C network helpers, N2 `version_free` and N4 `registry_show` | The saved registry replies and CLI version blocks fit both selectors. V37 records the formats, the present and absent version controls, and the digest mutation for the existing gates. |

## Controller findings (iteration 140)

M1 was built by the executor and passed the independent judge (Sonnet 5.5, 88/100, `eval_R1-7AV-PUBLISH-PIN_round_1_sonnet.json`). Before the first upload, the controller read the live validator's version as N2 asks, found it differs from both measured client builds, and dry-ran both candidates with that exact release build (V23). Social would publish with the table's digests. Crew would be refused with `PUB006`, because the validator re-verifies the package and refutes 7 contracts that v0.56.1 cannot see. They are pre-existing on package main and lie outside `cohorts.ail`.

So M3–M5 did not run. #206 is still open and unmerged, and neither version was published. Publishing social 0.4.1 alone would have spent an immutable version that nothing can pin, since crew 0.6.0 requires social 0.4.0 exactly. The judge reviewed this stop independently and agreed with it.

The design's premise that the v0.56.1 package gate predicts the registry's verdict is false while the validator runs a newer verifier. The next revision (row 7bh, D-179) must:
- fix the 7 contracts inside crew_core 0.6.1, which widens AC11's scope and changes the crew digests;
- add the validator's own release build to the ordered package gate as a dry run beside v0.56.1;
- re-quorum, re-run M1 and re-judge;
- chain the `identity` and `gate_logs` checks with `&&`, so they fail outside `set -e` (row 7bi).


### Round 4 — 2026-12-03T02:16:45Z, BLOCKED 2/3, closed under the narrow-refinement carve-out

Same seats. gemini-4-carbon passed (its non-blocking catch is the same N6 poll as kimi's objection). oc-glm-5-3 and oc-kimi-k3 rejected, again on one surface: Appendix C's controller scripts. Neither disputed the direction, and both wrote the fix. This is the doc's fourth round and the third in a row whose objections land on Appendix C's network steps, which no scratch rehearsal can run. The controller measured each premise first (rule 3f), then applied the reviewers' own fixes verbatim under the narrow-refinement carve-out, with no fifth round.

| Seat | Surface | Measurement | Change (reviewer's proposed fix) |
|---|---|---|---|
| oc-glm-5-3 | `require_overlap_log` in N3 and N5 | V38: the literal is a substring of the real PUB023 line in five sandboxed logs; the networked logs carry none. V39: a substituted cache still fails rc 2 with network available. | The helper matches `PUB023\|registry export-overlap check did not run`. AC3, N3 and N5 say a PUB023 line on any networked gate log stops the release. N2 runs one networked substituted-cache negative before the first upload. |
| oc-kimi-k3 | N6's run-id reads | V40: the bounded poll the round-2 note described was absent from N6. The `null` sub-claim did not reproduce (gh printed an empty string). | N6 uses `wait_run_id` (600 s, `// empty`) for both runs, asserts the PR run's SHA, status and conclusion with `jq -e`, and enters rollback if the merge run never appears. AC9 names it. The round-2 note now points at it. |

## Revision (iteration 141)

Row 7bh reopens the package gate under D-179 default A. The release absorbs
#207's duty-label contract and uses a narrower yield contract to retain the
existing getter behavior. The remaining five runtime witnesses get narrower
contracts and tests. The yield witness compares ordered amounts after A's
named-test compiler rejected list equality on anonymous records. The crew release records a new content identity. The
social source and its release identity match the iteration 140 candidate.

V now runs beside A in M1 and again on both approved refs before each upload.
N2 checks the live validator version immediately before each upload. M2 still
requires a new independent pass before publication. N5 closes the superseded
PR after the new crew release is verified in the registry.

Row 7bi makes both Appendix A helpers return failure in plain Bash. The drill
checks the real social logs and a mutation for each helper. The Verification
Log records local results, solver limits and the controller steps that remain
open.

Round 3 corrected N2 to read the live validator's `.validator` field. V35–V37
record the controller's registry and lock readings and the controls for all
three objections.

Round 4 applied glm's and kimi's fixes to Appendix C under the narrow-refinement
carve-out: the overlap check matches PUB023, N2 runs one networked
substituted-cache negative, and N6 waits for both CI runs with `wait_run_id`
(V38–V40).

## Execution (iterations 142–143, 2026-12-03)

M1–M5 passed. Iteration 142 ran N1–N4 and half of N5, then died in a host reboot at about 13:09Z; iteration 143 verified its state live and finished N5–N8. Evidence: [`design_docs/reports/7av-iter143/`](../../reports/7av-iter143/README.md).

| Step | Result |
|---|---|
| N3 social | #206 merged `a9c9d2f9` (10:29:04Z); social_dynamics 0.4.1 published and verified at 10:55:36Z with the release table's hashes. |
| N5 crew | #217 (`3c72861`, plus a judged crew-lab lock commit outside AC11's 12-file list) merged `b3d679b3` on a green Crew CLI lab run; final paired gates green; crew_core 0.6.1 published 14:59:03Z, verified 14:59:04Z (full hashes); #207 closed as superseded. |
| N6 game | PR #509, head `1fa82674` (2 files), merge `00fe7a48`; lock equals the M1 scratch lock apart from `generated_at`; strict, parity, replay 12/12, crew-parity rc 0; 8 negatives rc 2; PR and merge fast tier success. |
| N7 timing | Reply identity: 640 lines, sha256 `dd62855c…1d04` under both pins. Decision-day step 118.44/113.64/108.16 → 80.20/84.72/73.34 ms per call (about 31%); still above the 50 ms tick, so AC12 needs O3. |
| N8 report | `inbox_1796313830166_48212b48`. |
| Judges | M3–M4 Sonnet 90 PASS (round 2, iteration 142); M4–M5 Sonnet 90 PASS (round 3, iteration 143). |

**Defect in this document, found in execution:** N6's `make ci-fast "AILANG=$A" "SCRATCH=$W/run-fast"` passes an absolute `SCRATCH`, and `stellar-protocol-test` builds `../$(SCRATCH)/…`, so it fails in 0.04 s before testing anything. The fast tier passed with the Makefile's default `SCRATCH` (`.godot/tmp`). Queue row 7bj.
