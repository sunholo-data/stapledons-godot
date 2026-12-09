# 7BP sprint plan — rc.5 nightly fallout

## Goal

Fix `hello-pin` and `ai-adapter`, two of the 11 red targets in main's nightly `rig/full` on `789603dd` (issue #392, 2026-12-08 23:28 UTC, controller reading). PR #528 switched to AILANG v1.0.0-rc.5 and sunholo/relativity 0.14.1 in `dc02d8cd`. The current protocol hello still advertises 0.12.0, and the refusal harness grants fewer capabilities than the live entry declares.

## Baseline and notes

- The planner confirmed branch `mission/stapledon-iter157`, HEAD `789603dd`, the pinned `runtime/bin/ailang` version v1.0.0-rc.5, and `.godot/` present. `make hello-pin` exited 2 with `hello-pin FAILED` reporting manifest 0.14.1, current hello 0.12.0 and navigation hello 0.9.0. `make uid-guard` exited 0 with 536 tracked UIDs.
- The controller measured `make ai-adapter` rc 2 with `E_CAPS_MISSING` for `AI, Net`. A shell-disabled dry run confirmed the four invocations and the missing caps. Controller base readings on `789603dd` in this clone, outside the sandbox, pinned rc.5: `make ci-fast` rc 0 in 699 s; `make export-filter-audit` rc 0 (0 failures); `make content-pack-test` 24 passed, 0 failures; `make dust-flash-test` 29 passed, 0 failures; `make ai-live-guard-static` ok; `make uid-guard` ok (536). The planner left the concurrent ci-fast run alone.
- The plain `git log -p -S'relativityPinStops' -- sim/protocol.ail` is empty on this full clone. `git log --full-history -m -p -S'relativityPinStops' -- sim/protocol.ail` exposes the merge diff. The fixtures for 2.13–2.15 are affected only if those minors change their hello version. The precedent below retains their bytes. The dust test's 0.12.0 is a reference citation. `runtime/cache/` was absent during planning, and the local package cache contains 0.14.1's `_smoke.ail`.
- AILANG prompt version loaded: v0.16.21. M1 reuses the already pinned `sunholo/relativity@0.14.1` and edits pure protocol code and test expectations. M2 reuses the existing refusal harness. Both use the current registry resolution.

## M1 · Report 0.14.1 in the current hello

`d8963c07` split off 2.4–2.5 at 0.9.0 when the pin moved to 0.10.0. `0322f1a9` kept the 2.6 hello at 0.10.0 when the pin moved to 0.11.0. `c0ff18eb` bumped the manifest and `relativityPin()` from 0.11.0 to 0.12.0 on the ISM branch, where ISM provisionally used 2.7. The merge `36408932f` (carried into main by `5b54b6e7`, PR #199) moved ISM to 2.8 and added `relativityPinStops()` at 0.11.0 for the shipped 2.7 stops stream. The precedent is to preserve older shipped hello replies and report the active pin from the current minor. Wave 5 added 2.20 in `2e469837`, and the game already asks for 2.20 at `bridge/sim_bridge.gd:83,88`. Use that existing current minor to correct #528's advertisement.

| Negotiated protocol | Hello `relativity` |
|---|---|
| 2.1–2.3 (including requests at 0 or 1) | `0.4.0` |
| 2.4–2.5 | `0.9.0` |
| 2.6 | `0.10.0` |
| 2.7 | `0.11.0` |
| 2.8–2.19 | `0.12.0` |
| 2.20 (including requests above 20) | `0.14.1` |

### Changes

| File and base lines | Edit | Make coverage |
|---|---|---|
| `sim/protocol.ail:78–103,135` | Keep the exact exported `relativityPin()` signature that the gate reads and set it to 0.14.1. Add a private pure `relativityPinIsm()` returning 0.12.0 and use it in the existing 2.8–2.19 branches. Keep the 2.20 branch on `relativityPin()`. Update the comments. Preserve minor negotiation and state encoders. | `hello-pin`, `sim`, `strict`, `strict-m5`, `ism-determinism`, `ism-compat`, `parity`, `parity-v2`, `parity-v2-system`, `parity-gr`, `parity-m4`, `similar-test`, `replay`, `replay-compat`, `replay-scene` |
| `sim/protocol_test.ail:733–737` | Keep negotiated minors and session checks. Expand the pin assertion to cover every request from 0 through 20 plus 99, with the literal readings above. Assert the decoded `serve` hello and `relativityPin() == "0.14.1"`. | `sim`, `strict` (`protocolVm`), focused protocol tests below |
| `sim/protocol_ism_test.ail:9,22–24` | Assert the encoded 2.8 hello reports the frozen literal 0.12.0 and update the test name. Remove the now-unused current-pin import. | `sim`, `ism-test`, `ism-determinism` (`ismStream`) |
| `sim/navigation_test.ail:286–294` | Change the minor-9 comparison at line 290 to the frozen literal 0.12.0. Retain the comparisons for navigation, GR and stops, and the separate check on the current pin. | `sim`, `strict-m5` (`navigationVm`) |
| `sim/protocol_interlude_test.ail:10,47–50,151–155` | Replace both comparisons to the current pin with literal 0.12.0 for 2.10 and 2.12 and remove the current-pin import. Rename those tests to describe the frozen hello. Keep the stream digests at lines 147–148. | `sim`, focused protocol tests below |
| `mk/m5.mk:31–38` | Update the comment and target help to describe the current hello and the frozen minors. Keep the manifest comparison, navigation check and failure/success readings. The protocol tests check the negotiated values. | `hello-pin` (also in `m5-test`) |
| `tests/export_audit.gd:81–82` | Point the cache witness to `runtime/cache/registry/sunholo/relativity/0.14.1/_smoke.ail` and update its reason to cite the manifest and `runtime` recipe (base `Makefile:803–810`). This witness tracks the installed package. | `export-filter-audit`, `export-pack-check` and its strict wrapper, `content-pack-test`, `ship-finish-pack-test` |
| `tests/test_dust_flash.gd:8–10` | Clarify that the reference rows came from the 0.12.0 package test. Preserve the reference version, values and checks. The version is numeric provenance, separate from the protocol hello. | `dust-flash-test` |

### Fixture and literal audit

| File and base lines | Reading and disposition |
|---|---|
| `tests/fixtures/protocol_213_pristine.expected.ndjson:1`, `protocol_214_similar.expected.ndjson:1`, `protocol_215_pristine.expected.ndjson:1`, `protocol_215_similar.expected.ndjson:1` in the same directory | These are real hello pins for 2.13–2.15. Keep the entire fixtures byte-for-byte. `make similar-test` compares all four. `make similar-record` can record the two similarity goldens, but the pristine fixtures are separate controls. Run the comparator for this sprint. |
| `tests/fixtures/protocol_27_inferred.expected.ndjson:1`, `system_sol.ndjson:1` in the same directory | These carry the frozen stops (0.11.0) and system (0.4.0) hellos. `make ism-compat` compares the 2.7 stream. |
| `tests/fixtures/nav_session.ndjson:1` | This older recorded 2.4 stream carries 0.7.0. `tests/test_sim_bridge.gd:419–422` consumes it as fixture input. Preserve the recording. The live 2.4 hello remains 0.9.0. |
| `sim/gr_test.ail:142–143,193` | The 0.12.0 in the test name describes 2.8 and remains correct. The executable pin check here is the 2.6 wire assertion for 0.10.0. |
| `sim/tools/calibrate_main.ail:35,40` | Development calibration input fingerprint and package provenance. Changing these would change the calibration artifact metadata and digest. Leave both literals in place. |
| `mk/kerr.mk:4–5`, `tools/kerr_table/ailang.toml:5`, `tools/kerr_preview_capture.gd:723` | Historical descriptions of the standalone Kerr package and the old transitive observe pin. Leave them to the attended Kerr work. |
| `interior/dust_flash.gd:16` | Provenance of the CPU mirror's dust model. Leave this citation and the mirror in place. |

`tools/replay.py:149–165,240–251` compares the whole ship output, including hello, byte-for-byte or through a SHA-256 golden. The full NDJSON replay goldens on arm64 and x86_64 carry 0.4.0. Among the hash-only cases, the highest request in the top-level logs is `tests/replays/earth_log_voyage.ndjson:1` at 2.18. The generated 2k GitHub PR and 10k default cases request minor 0 (`tools/gen_session.py:92–94`). The separate `replay-scene` arm64 golden hashes a 2.15 hello (`tests/replays/scene/m4_scene_session.ndjson:1`). The 2.10/2.11 in-source hashes in `sim/protocol_interlude_test.ail:147–148` also include their hellos. All these hello strings stay frozen, so this sprint requires zero re-recordings. The recorder for a top-level case is `make replay-record LOG=<case>` on each architecture and for the scene is `make replay-scene-record` on arm64. Keep the existing recordings as controls. For a live 2.20 response the only permitted byte difference from the same rc.5 baseline is the contents of the hello's `relativity` field, from 0.12.0 to 0.14.1.

## M2 · Restore refusal checks in the adapter harness

Edit `mk/ai.mk:117–119,128,141`. In `ai_live`, grant `--caps IO,FS,Env,Net,AI` and pass `--ai-no-adc` as the game does at `bridge/ai_bridge.gd:288`. Update the comment and the summary to name the caps actually granted. Preserve `AI_NOKEYS` (both real keys and `AI_LIVE` cleared, ADC path set to `/nonexistent`). Keep the fourth case's one dummy Google key, the one hello input per case, the four exact `fatal` comparisons and the no-cache assertion at lines 135–140. `ai/service.ail:124–125,146–150,183–194` checks the env and emits the service-level `fatal` before `start` or `liveLoop`. No case can reach a provider call. The separate adapter lane continues using `--ai-stub` and no Net.

Cross-checked entry spellings, argv arrays, variable entry values and the AILANG effect rows against calls in `mk/`, `Makefile`, `tools/`, `tests/` and `.github/workflows/`.

| Caller | Declaration and disposition |
|---|---|
| `mk/ai.mk:128,136–139` live refusal helper and four callers | `ai/service.ail:183` declares IO, FS, Env, Net, AI. This is the only executed AI/Net entry in the audited harnesses with missing caps. |
| `mk/ai.mk:126,158,176–177` | `ai/adapter_lane.ail:88` lane gets IO, FS, AI. `ai/loopback_lane.ail:130` loopback gets IO, FS, Net, Env. `ai/check.ail:51` check gets IO, FS, Net. All match. |
| `mk/ai.mk:61–74,100–103` | `AI_RUN` selects `main` or `session`, each IO, FS at `ai/service.ail:129,136`. The stub-entry test passes a provider name in JSON and asserts refusal. |
| `mk/ai.mk:466–488`, `tools/ai_live_guard.sh`, `tests/test_ai_relay.gd:330,370` | Apparent live launches include inert mutation payloads, patterns or argv assertions. Keep them. The real live builder grants the full row and is outside the edit scope. |
| `ai/adapters.ail:57,73–74,79,97–99` | The exported AI and Net effect functions are called within AILANG. The audited scripts have no direct CLI invocation of those exports. |

## Acceptance commands

Run on the controller's qualified host from the repo root after `export PATH="$PWD/runtime/bin:$PATH"`. The export-pack commands assume a staged pack checkout with the normal export assets and the pinned runtime witness on disk. A sandbox result that touches sockets, Godot or paths outside this directory is **UNINFORMATIVE UNDER SANDBOX**. Use the same rc.5 runtime for pre-fix and post-fix comparisons. Run mutation controls serially.

| ID | Command | Expected result |
|---|---|---|
| M1-01 | `make hello-pin` | rc 0. `hello-pin: highest-minor hello reports relativity 0.14.1 = sim/ailang.toml pin; minors 4-5 keep 0.9.0`. |
| M1-02 | `(cd sim && ailang test protocol_test.ail && ailang test protocol_interlude_test.ail)` | rc 0 and zero failures in both files, including the pin matrix, the clamped 2.99 request and frozen interlude digests. |
| M1-03 | `make sim` | rc 0. The sim package checks and tests pass, and the sim bridge and BH HUD report zero failures. |
| M1-04 | `make strict` | rc 0. `strict protocolVm: protocol-ok` with strict VM and interpreter byte-identical. |
| M1-05 | `make strict-m5` | rc 0. `strict-m5 navigationVm: navigation-ok` and strict VM equals interpreter. |
| M1-06 | `make ism-test` | rc 0 with zero failures, including the encoded 2.8 hello check for 0.12.0. |
| M1-07 | `make ism-determinism` | rc 0. Output reports lines with impacts and `run 1 = run 2 = interpreter`. |
| M1-08 | `make parity parity-v2 parity-v2-system parity-gr parity-m4 ism-compat` | rc 0. The diagonal replay matches its golden, the v2 streams match across engines, 2.6 reports 0.10.0, M4 reports `state-unchanged=PASS`, and 2.7 matches its committed stream. |
| M1-09 | `make similar-test` | rc 0. Strict VM, VM, interpreter and repeat match, and all four existing 2.13–2.15 fixtures pass their comparisons. |
| M1-10 | `make replay` | rc 0. `replay: 12 cases, all identical` against the host architecture's goldens with the default 10k session. |
| M1-11 | `make replay replay-compat TICKS=2000` | rc 0 with all 12 replay cases identical, including the 2k session used by GitHub PRs. The compatibility comparison also matches the frozen 2.0 goldens after its existing field stripping. |
| M1-12 | `make replay-scene` | rc 0. `replay-scene: PASS`, including input/golden controls and the frozen 2.15 scene golden. |
| M1-13 | `git diff --exit-code 789603dd -- tests/replays tests/fixtures` | rc 0 and empty diff. Both architecture sets, the scene recording and parity fixtures retain their bytes. |
| M1-14 | `make export-filter-audit content-pack-test` | rc 0. `export-filter-audit:` reports zero failures and `content-pack:` reports passes with zero failures. |
| M1-15 | `test -f runtime/cache/registry/sunholo/relativity/0.14.1/_smoke.ail && make export-pack-check-strict && make ship-finish-pack-test` | rc 0. `export-pack-check:` reports 0 skips and 0 failures, and `ship-finish-pack:` reports passes with zero failures on the local ZIP. The strict target invokes `export-pack-check`. |
| M1-16 | `make dust-flash-test` | rc 0. `dust-flash:` reports passes and zero failures with the existing numeric checks. |
| M1-17 | `sh -eu` with the M1-17 command block below | The mutated gate exits nonzero and reports 0.14.1 in the manifest versus 0.0.0 in `relativityPin()`. Restoration passes `cmp` and the rerun exits 0. |
| M2-01 | `make ai-adapter` | rc 0. `adapter-ok`, matching prompt goldens, all four exact config-fatal lines checked, no live cache created and the final refusal summary names `caps IO,FS,Env,Net,AI`. |
| M2-02 | `make ai-live-guard-static` | rc 0. `ai-live-guard: ok (... make/shell/CI files, ... test/tool scripts, launch builder, settings)`. |
| M2-03 | `make ai-live-guard` | rc 0. The policy mutants are rejected and `ai settings: ok (... passed, 0 failures; launch_default)`. |
| M2-04 | `sh -eu` with the M2-04 command block below | The mutated `ai-adapter` exits nonzero and prints the service's original missing-Google-key `fatal` in the comparison failure. Restoration passes `cmp` and the rerun exits 0. |
| Both-01 | `make uid-guard` | rc 0. `uid-guard: ok (536 .uid files)` on this base. |
| Both-02 | `make ci-fast` | rc 0 for the GitHub fast tier, including strict VM, parity, replay, content-pack and the static AI guard. Record the controller's base reading alongside this result and identify any pre-existing red by target and diagnostic. |

### M1-17 command

```sh
sh -eu <<'SH'
file=sim/protocol.ail
work=$(mktemp -d)
cp "$file" "$work/original"
trap 'cp "$work/original" "$file"' EXIT
perl -pi -e 's/^(export pure func relativityPin\(\) -> string = )"0\.14\.1"$/$1"0.0.0"/ and $changed++; END { die "pin anchor count\n" unless $changed == 1 }' "$file"
if make hello-pin >"$work/log" 2>&1; then
    cat "$work/log"
    exit 1
fi
cat "$work/log"
grep -Fq "pins relativity '0.14.1', protocol.ail relativityPin() says '0.0.0'" "$work/log"
cp "$work/original" "$file"
cmp "$work/original" "$file"
trap - EXIT
rm "$work/original" "$work/log"
rmdir "$work"
make hello-pin
SH
```

### M2-04 command

```sh
sh -eu <<'SH'
file=mk/ai.mk
work=$(mktemp -d)
cp "$file" "$work/original"
trap 'cp "$work/original" "$file"' EXIT
perl -pi -e 's/(provider gemini refused: GOOGLE_API_KEY is )empty/$1missing/ and $changed++; END { die "refusal anchor count\n" unless $changed == 1 }' "$file"
if make ai-adapter >"$work/log" 2>&1; then
    cat "$work/log"
    exit 1
fi
cat "$work/log"
grep -Fxq 'live gemini without GOOGLE_API_KEY: {"v":1,"type":"fatal","code":"config","detail":"config: provider gemini refused: GOOGLE_API_KEY is empty"}' "$work/log"
if grep -Fq 'E_CAPS_MISSING' "$work/log"; then
    exit 1
fi
cp "$work/original" "$file"
cmp "$work/original" "$file"
trap - EXIT
rm "$work/original" "$work/log"
rmdir "$work"
make ai-adapter
SH
```

## Not in this sprint

- `sound-synth-check` and R2-SOUND. On rc.5, sunholo/audio 0.6.0 hits `TC_MATCH_002` in `recipe.ail:237` because the match has no `JInt` arm. The fix is sunholo/audio 0.6.2 in ailang-packages `f9d7359`. Registry publication is pending with Mark.
- `ship-console-test` AC10 and five other assertions, including “M opens the chart.” The controller measured 136/0 at `a2386731` under v0.56.1 and 130/6 at #528's merge `46a421f4`. Wave 5's `demos/ship_consoles.gd` strategy dock is attended.
- `captain-command-parity-test`, which counted 52 passes and 0 failures but logged a `SCRIPT ERROR` because `commit_reason_card` was previously freed at `ui/galaxy_map.gd:1805`. This is attended R3-REASONS.
- Row 7bn / D-181 covers `playable-voyage-test`, `display-audit-comms`, `display-audit-monitor-controls`, `scene-session-audits`, `display-audit-interlude` and `display-audit-crew`.
- Attended holds include `ui/galaxy_map.gd`, finder cards, marks and hindsight UI, `design_docs/planned/r3/reasons-to-travel*`, `audio/`, `data/audio/`, `assets/audio/`, `ui/earth_feed.gd`, `data/ui/comms_feed.json`, `design_docs/planned/r2/kerr-black-holes*`, `tests/fixtures/kerr/`, `tools/kerr_*` and attended levels in `art/levels/` and `assets/levels/`.
- Package repins, protocol minor bumps, export publishing, and GPU or attended build review are outside this repair.

## Risks

- A blanket pin substitution can break the full-stream digests while both engines still agree. Compare against the committed goldens and retain the decoded pin matrix. Treat any additional replay differences as evidence to isolate from the rc.5 baseline before recording anything.
- Entry capability admission now happens ahead of the service's own guards. Preserve key clearing, explicit ADC disablement, the withheld `AI_LIVE`, hello-only stdin and exact expected fatals. The mutation checks the refusal body reached by the harness.
- The static export audit checks filter coverage. The strict local ZIP gate proves the staged witness is actually present and packed. Internal asset staging is a prerequisite of that gate.
- Budget one executor session, about 30 minutes for the protocol/test edits and targeted checks and 15 minutes for the harness and controls, plus the fast-tier run. Use the controller's readings for evaluation and the repo's independent evaluator for landing.
