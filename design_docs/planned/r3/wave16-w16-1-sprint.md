# W16-1 sprint plan · Live AI keys and orbital painting

**Approved by Mark's attended Wave-16 tranche 2026-12-11: no stop-for-approval pause.** Implementation starts from `d8f2a538` (`4a2a3afe` plus design revisions 2 and 3). The sprint implements W16-1, its conflict-surface rows, and AC1, AC2, AC2b and AC3. [Wave-16 design](wave16-live-ai-contact-and-charter-policies.md#sub-milestone-w16-1-key-precedence-failure-latch-reset-vertex-fence-the-plate-kind-with-jpeg-the-feed-unblock-moved-out-in-round-2)

| Executor run | Outcome | Min · work + reserve | Estimated LOC · code + tests/data |
|---|---|---:|---:|
| M1 | Key precedence, key-change recovery and child Vertex fence | 24 + 6 | 115 |
| M2 | Validated `plate` keys, route, prompt, bridge admission and drop cancellation | 25 + 5 | 150 |
| M3 | Plate-only JPEG/PNG decoding and Gemini Net transport | 25 + 5 | 155 |
| M4 | Orbital and close-up paint lifecycle | 25 + 5 | 210 |
| Total | Four 30-minute executor runs | 120 | **630** |

The design estimates ~500 LOC. The 130-line reserve covers the two consumers' shared lifecycle and the named refusal, format and regression fixtures. The closest implementation precedent is `6506e04b` (EL3b.6 and EL3b.4, +484/−68 across 34 files), which reused these same validators, route, VM entry points and stub fixtures. The Wave-15 orbital and close-up implementations already exist (`b532b954`, `dac88c20`). Estimates assume reuse of the current panels, cache, parser and test harnesses. The controller runs the combined gates and cross-family evaluation after the four focused runs.

Run the milestones in order on one attended day. Start each run with its named red tests, implement against the fixtures, then use its gate order for the green check and record the named mutation result. The main risks are preserving D-187 evidence through early-exiting targets and keeping a late result out of two independent views. The AC2 set checks and the shared paint request lifecycle address those risks. There are no human-decision gates in this sprint.

## Scope and guardrails

- Do NOT add any `feed` entry anywhere (bridge PRIORITY/TIMEOUT_MS, provider purposes): the Earth feed unblock is out of W16-1. Do not edit `ui/earth_feed.gd` (D-144). Keep `feed/<event>/-/<week>` and existing `feed` config (`3:2`, `2K`).
- `portrait` and `avatar` stay on `geminiImage` and the PNG-only parse, byte-for-byte.
- Never run `ai-stub-record` or `ai-adapter-record`; hand-edit only the `plate` route into the hello goldens; no model-id change anywhere in tests (AC2b). D-187 is Mark's. Keep existing adapter and replay goldens, cache sums, model and price data, and existing model-id assertions and mutants.
- `data/ai/routing.json` gets one `plate` entry reusing the existing image model entry. This is outside the Wave-16 file grant. Call out the one-entry diff for Mark in the execution handoff and review description. Existing route entries remain byte-identical.
- Key precedence: env wins when automation, headless, or `STAPLE_AI_KEY_PRECEDENCE=env`; else the saved file wins. `tests/test_ai_settings.gd:119` stays.
- No live API calls, no network beyond git fetch, no GPU gates (no `make golden`/`make capture`), no publish. The planned adapter fixture uses the repo's existing loopback lane bound to `127.0.0.1` with fixture keys and localhost-only Net permission. It requires no external network. Clear `AI_LIVE` and real provider keys for all gates and use fresh fixture/cache directories. Every new `.gd` file needs its `.uid` committed with it (`make uid-guard`). Controller owns commits.

**AILANG prompt version loaded:** `v0.16.21` via `runtime/bin/ailang prompt` and `runtime/bin/ailang prompt --version-active`. Binary `v1.0.0-rc.5` (`109f119`), Godot `4.7.2.stable.official.ed1daf0bf`. AILANG examples are the runnable checks in `sim/ai_test.ail`, `ai/vm_test.ail` and `ai/loopback_lane.ail`. Contract checklist for these examples: skip `ailang verify` contracts because the existing witnesses operate on decoded bytes, JSON and fixture I/O. Include explicitly pure validator/parser functions, and retain the loopback lane's `! {IO, FS, Net, Env}`. Include named tests in existing test modules and strict-VM/interpreter witnesses through `aiVm` and `aiWireVm`.

| Registry reuse | Decision |
|---|---|
| M1 | `none`. Godot project-local key selection, subprocess supervision and UI. |
| M2 | `none`. Game-specific NDJSON/cache-key contract, using existing validators, route and prompt modules. |
| M3 | `none`. The package already pins `sunholo/gemini_live` 0.5.0. Reuse rc.5 `std/bytes`, the in-tree Gemini adapter and its fixture harness. JPEG dimensions are part of the existing reply boundary and need no new dependency. Available local pins and their source were inspected. No online registry query under the network constraint. |
| M4 | `none`. Reuse Godot image loading, `AiCache`, relay outcomes and the existing procedural textures. |

## Gate baselines at `d8f2a538`

Run the commands below from the clone root with the fixture-only environment above. The planner measured `make import AILANG=runtime/bin/ailang` (exit 0 with class cache populated and a sandbox-denied editor settings write), and the Godot Make wrappers used `-o import` after import. A positive Godot gate requires exit 0, nonzero passed count, zero failures, and no `SCRIPT ERROR`. Each new test must start red for the named behavior, pass after implementation, and fail under its listed mutation in an ignored scratch copy. For a preservation guard that already passes on base, use its listed mutation as the failing-first control. `SCRIPT ERROR`, missing completion evidence, sandbox errors, and timeouts are infrastructure failures and cannot satisfy a test or a D-187 exception.

| Gate | Command | Expected base result and planner measurement |
|---|---|---|
| G1 | `AILANG_BIN=runtime/bin/ailang godot --headless --path . --script tests/test_ai_settings.gd` | Measured exit 0, `105 passed, 0 failures`. macOS user-log/certificate diagnostics were emitted. |
| G2 | `make ai-live-guard AILANG=runtime/bin/ailang` | **UNMEASURED IN SANDBOX** for full gate. Static phase measured green (130 make/shell/CI files and 646 test/tool scripts). Stopped the full run during its mutation phase before the rule-E `git init`/`git add` recipe. Controller expects green. |
| G3 | `make strict-ai AILANG=runtime/bin/ailang` | Measured exit 0, `markers-ok` / `ai-ok` / `ai-wire-ok`, strict VM and interpreter agree. |
| G4 | `make ai-pkg-test AILANG=runtime/bin/ailang` | Measured exit 0, package check and 65/65 tests. |
| G5 | `make ai-stub AILANG=runtime/bin/ailang` | Measured red, `both.norm.out` differs at char 342, line 1. Same check name as V60. |
| G6 | `make ai-adapter AILANG=runtime/bin/ailang` | Measured red, `lane.out` differs at char 817, line 7. Same check name as V60. |
| G7 | `make ai-godot AILANG=runtime/bin/ailang` | Measured rc 2, the two V60 named failures, 87/2. Full clean-host baseline **UNMEASURED IN SANDBOX** due to five extra `SCRIPT ERROR` diagnostics in `load_per_core` when `sysctl vm.loadavg` yielded no output. |
| G8 | `make ai-relay AILANG=runtime/bin/ailang` | Measured rc 2, 49/14. All four V60 names were present, but denied process sampling introduced ten other failures. Clean-host result **UNMEASURED IN SANDBOX**. V60 expects 59/4. |
| G9 | `make earth-feed-test AILANG=runtime/bin/ailang` | Measured rc 2, `70 passed, 0 failures` plus a null file handle in the live-week cache fixture. Clean result **UNMEASURED IN SANDBOX** because Godot could not write `user://`. Controller expects green. |
| G10 | `make ai-loopback AILANG=runtime/bin/ailang` | **UNMEASURED IN SANDBOX**. Planner made no socket calls. Controller expects existing fixture lane green before adding the plate check. |
| G11 | `make kerr-exoplanet-arrival-test AILANG=runtime/bin/ailang` | **UNMEASURED IN SANDBOX**. The planner's 100 s outer bound expired with passing initial Kerr assertions and no suite summary. Controller expects green. |
| G12 | `AILANG_BIN=runtime/bin/ailang godot --headless --path . --script tests/test_inner_outer_ui.gd` | Measured exit 1, 64/3 plus a null file handle in the orbital Codex fixture after `user://` write failures. Clean baseline **UNMEASURED IN SANDBOX**. Controller expects green. |
| G13 | `make -k ai-test AILANG=runtime/bin/ailang AI_CORE_FETCH=0` | **UNMEASURED IN SANDBOX**. The aggregate runs `deps-ai` (`ailang lock` and `git checkout`) and localhost fixtures, and includes G5–G8. Controller runs with the existing package cache and records those four targets against V60. Other independent prerequisites must pass. Replay/playback prerequisites skipped by make after a red dependency need separate evidence. |
| G14 | `make uid-guard AILANG=runtime/bin/ailang` | Measured exit 0, 566 tracked `.uid` files. Run after the controller stages the M4 helper and its `.uid`. |
| G15 | Literal AC2b grep and route-only proof below | Measured exact grep exit 1 with empty stdout at `d8f2a538`. In a scratch control using the measured stub output, the route-only proof accepted the five planned additions and rejected substitution of an existing portrait model ID. |
| G16 | `make ci-fast AILANG=runtime/bin/ailang` | GitHub fast tier, **UNMEASURED IN SANDBOX**. Contains dependency lock and checkout recipes and is outside the focused executor budget. Controller expects green. |
| G17 | `make replay-noai AILANG=runtime/bin/ailang` | Measured exit 0, `3 passed, 0 failures; replay_noai`. |
| G18 | `make -o ai-stub ai-playback-verify AILANG=runtime/bin/ailang SCRATCH=<phase-dir>` | Measured exit 0 using the base stub's scratch outputs. Playback and both corruption controls passed. |

## M1 · Key precedence, failure reset and Vertex fence

**Files.** `ui/settings/ai_settings.gd`, `ui/settings/ai_settings_panel.gd`, `bridge/ai_session.gd`, `bridge/ai_bridge.gd`, `tests/test_ai_settings.gd`, `tests/test_ai_bridge.gd`, `design_docs/planned/r1/ai-service-foundation.md`, `design_docs/planned/r1/ai-service-foundation-sprint.md`.

Centralize key availability in `has_env_key` and `has_file_key`. Exercise the file-first default headlessly via a seam that substitutes the display check and leaves automation and the env override active. Preserve `key_files()` as a map of paths to 0600 files. The panel shows `saved key · overrides env` without revealing the keys. `Remove` deletes the saved file, uses the env key, and runs its key check through the existing checker. Track effective key fingerprints per provider in `AiSession`; on a key change call `AiBridge.reset_failures()` to clear `service_down`, `failure_times`, `_next_launch_at` and the consecutive backoff count. Retain the idle-only shutdown/restart path and let queued work drain. Put `GOOGLE_GENAI_USE_VERTEXAI=false` and `CLOUDSDK_CONFIG=/nonexistent` inside `LIVE_WRAP`'s `env -i` and retain `--ai-no-adc`. Add the one-line supersession note to the existing AI.9 as-built text and sprint.

| Test to write first | Fixture and assertion | Kills which mutation |
|---|---|---|
| M1.1 `test_ai_settings.gd` · `interactive saved override and Remove env check` | With simulated interactive display, save a fixture key over a fixture env key. Assert file source, file path and fingerprint, override text, masked copy and visible Remove. Click Remove; assert the saved file is gone, env source and fingerprint are used, and `/bin/echo` key-check override records the result for that fingerprint. | In `key_source`, prefer env unconditionally. |
| M1.2 `test_ai_settings.gd` · `headless and forced env ignore a stale saved key` | Keep line 119; separately save `st-stale-0001` and export `GOOGLE_API_KEY=st-env-gemini-91`. Test natural headless with override unset, then simulated interactive with `STAPLE_AI_KEY_PRECEDENCE=env`. In each assert `key_source("gemini") == "env"` and read the temp path in `key_files()["gemini"]` to prove the bytes are the env value. Restore fixture env state. | Delete the `STAPLE_AI_KEY_PRECEDENCE=env` arm. |
| M1.3 `test_ai_settings.gd` · `automation uses env and cannot go live` | Simulated interactive display, override unset, both sources, opt-in and an automation flag. Assert env source, no live relay or bridge authorization. | Delete the `automation` arm of the precedence predicate. |
| M1.4 `test_ai_settings.gd` · `changed effective key recovers the latched session` | Use a fake/stub child. Seed `service_down`, timestamps and future backoff. A ceiling-only change leaves the latch. Change an effective key through `settings_changed()` and assert all counters/timer clear, idle child shuts down, next request launches once and completes. Queue work before a second change and assert it completes once and the child restarts only when idle. | Remove `bridge.reset_failures()` from the fingerprint-change branch. |
| M1.5 `test_ai_bridge.gd:test_live_env` · `child Vertex and ADC fence values` | Extend the existing env-dump allow-list with exactly the two names. Export conflicting parent fixture values; assert exact child values under the current no-call wrapper harness, plus existing isolation, `--ai-no-adc`, and parent values after launch. | Remove `GOOGLE_GENAI_USE_VERTEXAI=false` from `LIVE_WRAP`. |

**Gate order.** G1 → G7 (V60 set check) → G2. Retain the existing `tests/ai_bridge_mutants.sh` key-file read control as written. The settings path stays usable with no consent and with automation.

## M2 · Plate key, route, prompt and bridge admission

**Files.** `ai/key.ail`, `sim/ai.ail`, `ai/provider.ail`, `ai/prompt.ail`, `ai/sprite_sheet.ail`, `data/ai/routing.json`, `bridge/ai_bridge.gd`, `bridge/ai_relay.gd`, `ai/key_test.ail`, `sim/ai_test.ail`, `ai/prompt_test.ail`, `ai/route_test.ail`, `ai/sprite_sheet_test.ail`, `ai/stub_test.ail`, `ai/vm_test.ail`, `tests/test_ai_bridge.gd`, `tests/test_ai_relay.gd`, `tests/test_ai_settings.gd`, `tests/test_earth_feed.gd`, and the five `tests/ai/results.{both,budget,gemini,none,textonly}.golden.ndjson` files.

Add kind and purpose `plate`. `ai/key.ail` classifies it as media with a decimal variant. In `sim/ai.ail` pair kind and purpose, check stage and variant together, and require `^(orb|cls)_[a-z0-9_]{1,18}_[0-9a-f]{8}$` (at most 31 chars). `AiOpen` has a context but no variant field. This plan carries `context.stage` and `context.variant` as strings and checks both before copying the variant into the generated key. Pair the six stages in `VALID_STAGES` order with `"0"` through `"5"`. Keep age stage 0 for the two callers and follow the service key's emotion `-` contract for plates. Use `context.star` and `context.regime` with stage and the existing scene prompt in `platePrompt`. Reuse the neutral stub image for `plate` and guard a positive stub result without appending to the committed request stream. Set image config to `16:9`, `2K`, `OPAQUE`. `AiBridge.PRIORITY["plate"] = 2` and `AiBridge.TIMEOUT_MS["plate"] = 120000`.

`parseRouting` requires one route per kind. Supply `plate` in the complete inline tables `route_test.shipped`, `route_test.three`, `stub_test.routing` and `vm_test.vmTable`, copying the fixture's image hop or using its existing `gem` helper. At service admission, add the same kind/purpose pairing for `plate` in `requestError`. Keep the invalid-route fixtures' named failures and the priority mutant's existing anchor.

On a rejected bridge request, queue exactly one `ai_cancel` with `provider_error` for its `req`. The design's conflict table sketches an unconditional cancellation, but at base Earth feed has a route and `_on_request` can reach the rejecting bridge. Keep that existing drop path free of a new cancel for kind `feed`; the drop guard covers `plate` and other supported requests. Assert through a rejecting bridge double so the test observes the boolean drop without manufacturing a Godot script error. Hand-edit the five hello records and use AC2b below.

| Test to write first | Fixture and assertion | Kills which mutation |
|---|---|---|
| M2.1 `ai/key_test.ail` · `plate media key uses decimal variant` | Accept `plate/orb_proxima_0123abcd/-/2`, reject `lincos_decoded`; call it from `keyChecks()` for strict parity. | Remove `plate` from the decimal clause of `variantOk`. |
| M2.2 `sim/ai_test.ail` · `plate stage derives the validated key` | Through `openRequest`, enumerate `arrival`, `biosphere_scan`, `lincos_decoded`, `silent_witness`, `sky_primer`, `first_exchange`; assert `ERequest.key` matches all six decimal strings, with both `orb_` and `cls_` IDs. Run in `aiVm`. | Return constant variant `"0"` in `keyOf`'s plate arm. |
| M2.3 `sim/ai_test.ail` · `plate rejects stage, index and ID drift` | Refuse unknown stage, absent variant, `"02"`, valid stage plus wrong valid index, wrong prefix, uppercase hex, short hash, 19-character stem and an explicit emotion with `ai_bad_key`. Assert no request or RNG draw. | Replace stage-to-index equality in `plateOk` with decimal-only validation. |
| M2.4 `sim/ai_test.ail` · `plate kind and purpose are paired` | Try `plate/line` and `text/plate`; expect `ai_kind` and no request. | Remove the `plate` kind/purpose XOR check. |
| M2.5 `ai/prompt_test.ail` and `ai/stub_test.ail` · `plate job prompt is stage/regime/star bound` | In `promptChecks`, assert the three context facts. Use the existing synthetic `bothCtx()` to drive `prepare`/`handle` with the same request and verify its prompt dispatch, positive neutral PNG result and mismatched-purpose refusal. Wire into `stubChecks()` for strict parity. | Dispatch a `plate` job to `feedPrompt`. |
| M2.6 `ai/sprite_sheet_test.ail` · `plate config 16:9 2K opaque` | Assert serialized plate `imageConfig` values and keep the existing `feed` config fixture at `3:2`. Include the plate check in `aiWireVm`. | Return `imageConfigForKind("feed")` for `plate`. |
| M2.7 `ai/route_test.ail`, `tests/test_ai_relay.gd` and `tests/test_ai_settings.gd` · `plate route matrix` | In pure route checks and the service hello/Godot comparison, assert `plate` equals the existing image hop when Gemini is usable, `no_key` with no Gemini, `text_only` with text-only. Expand the relay's five-kind list and the settings `test_kinds` expectations to six. Use existing synthetic model labels and compare production routing dynamically. | Omit `plate` from the service's hello kind enumeration. |
| M2.8 `tests/test_ai_bridge.gd` · `plate queues at 2 with the image deadline` | Queue a plate request and text/voice to the fake child; assert plate is accepted after text/voice and check the production timeout value. Assert both tables still lack `feed`. | Change `PRIORITY["plate"]` to `0`. |
| M2.9 `tests/test_ai_relay.gd` · `bridge drop cancels plate exactly once` | Pass a matching simulated `ai_request` through `on_events` into a rejecting bridge; assert `take_intents()` returns one `ai_cancel{req,reason:"provider_error"}`. Repeat with `feed` and assert the old drop behavior. | Remove `_cancel` from the false branch of `_on_request`. |
| M2.10 `tests/test_earth_feed.gd` · `fixture week cache key is byte-identical` | Observe the actual key used by `EarthFeed` lookup for fixture week 500 via an `AiCache` subclass that captures the arguments. Pin `kind=feed`, `entity_id=town_market`, `emotion=-`, `variant=500` and separate lookup age argument 0 using `SimBridge.encode` or exact dictionary equality, plus `AiCache.stem` `feed/town_market/-/500`. Seed an unrelated plate entry and verify it never appears among that week's pictures. | Change `AiCache.stem` to use variant `"0"` for `feed` keys in the scratch control. |

**Gate order.** G3 → G4 → G1 → G5, G7, G8 independently → G9 → G15. Preserve the existing feed checks. The four-red procedure below applies to each red target run.

## M3 · JPEG/PNG reply and plate-only Gemini Net transport

**Files.** `ai/reply.ail`, `ai/adapters.ail`, `ai/provider.ail`, `ai/service.ail`, `ai/reply_test.ail`, `ai/stub_test.ail`, `ai/live_test.ail`, `ai/loopback_lane.ail`, `tests/fixtures/ai_loopback.py` and, if a fixture file is needed, `ai/fixtures/gemini_plate_jpeg.json`. Reuse `ai/vm_test.ail` test aggregation from M2. Keep the existing sprite-sheet CLI and its PNG parser caller compatible.

Implement pure `jpegSize(b)` with SOI, bounded segment traversal and SOF0–SOF2 (`FF C0..C2`, height at marker +5..+6, width at +7..+8). Require positive dimensions, valid magic and sufficient segment bytes. Parse plate responses from eligible inline `image/jpeg` or `image/png`, skipping `thoughtSignature` parts and identifying the format by decoded magic and dimensions. Reuse shared envelope checks. In `okImage` use the decoded format to choose `jpg`/`image/jpeg` or `png`/`image/png` consistently for the descriptor, `asset`, `WriteBlob`, and index. Keep legacy `parseImage`, existing `parseGeminiImage` callers and PNG outputs for other kinds. Route `liveRun` plate images through `geminiImageNet(j,k.gemini,[])`. Reuse the `...At`/job endpoint seam for the loopback check and share the same live image dispatcher with the fixture so a service call-site regression is observable. Preserve reservation and charge order.

| Test to write first | Fixture and assertion | Kills which mutation |
|---|---|---|
| M3.1 `ai/reply_test.ail` · `jpeg SOF baseline and progressive dimensions` | Use unequal dimensions above 255 with an APP segment before SOF. Verify C0, C1 and C2 variants and reject truncated/zero-size markers and bad segment lengths. Execute via `replyChecks()` on both engines. | Read JPEG width from SOF +5 instead of +7. |
| M3.2 `ai/reply_test.ail` · `plate skips thought parts and sniffs image magic` | Place an eligible `thoughtSignature` image before the real unequal-size JPEG, then test PNG, bogus bytes with allowed MIME, and JPEG bytes under a declared PNG MIME. Assert the real parts and derived dimensions win. Preserve legacy JPEG rejection in `parseImage` and the old Gemini parser. | Accept the first image-bearing part without skipping `thoughtSignature`. |
| M3.3 `ai/stub_test.ail` · `plate descriptor/blob/index agree on decoded format` | Drive `okImage` with known JPEG and PNG bytes; assert sha of raw bytes, matching dimensions and byte length, result/asset/cache MIME and suffix. Use existing portrait/avatar stub output as byte pin. Hook into `stubChecks()` for strict parity. | Hard-code `png` in the plate `WriteBlob` extension. |
| M3.4 `ai/live_test.ail` and loopback lane · `plate dispatches to Gemini Net only` | Run admitted plate job through the production image dispatch seam using the loopback base and service acts. Harness asserts Gemini generateContent POST with fake header, `16:9`/`2K`/`OPAQUE`, positive JPEG cache/index and one usage line, no real provider or credential. The same dispatch seam uses `geminiImage` for `portrait` and `avatar`; exercise both via the stub AI lane and assert PNG. | Change `liveRun`'s plate arm back to `geminiImage`. |

**Gate order.** G3 → G4 → G10 → G6 and G5 independently → G15. Leave the existing adapter lane's output and adapter golden intact. The pure and loopback plate checks run independently of the known `ai-adapter` comparison failure.

## M4 · Orbital and close-up request lifecycle

**Files.** `ui/orbital_visual_plate.gd`, `ui/body_closeup_inspector.gd`, new `ui/plate_paint_request.gd` with `ui/plate_paint_request.gd.uid`, `bridge/ai_relay.gd`, `bridge/sim_bridge.gd`, `tests/test_inner_outer_ui.gd`, `tests/test_kerr_exoplanet_arrival.gd`. Reuse the existing W15 fixtures and the new helper for shared key identity, pending request and deadline. Register the new script with `make import`.

For `OrbitalVisualPlate`, form the entity ID as `"orb_" + slugify(slug).substr(0, 18).rstrip("_") + "_" + sha256("<slug>|<regime>").substr(0, 8)`. For `BodyCloseUpInspector`, use `"cls_"` with the same slug truncation and `sha256("<slug>").substr(0, 8)`. Hash the full slug; the close-up uses `arrival`/`"0"`. Use the same key for opening, library hits and cache ingest. Let `Image.load_from_file(blob_path)` pick JPG or PNG from `AiCache.blob_path`; preserve the orbital Codex's `.png` copy and the procedural UI while waiting.

Use `AiBridge.TIMEOUT_MS["plate"]` from `relay.open` as the sole backstop for both UIs. Reuse `relay.seen` to link a new `ai_request` by exact plate key, then consume outcomes for that `req` only. Scope pre-request refusals to the originating intent via `SimBridge.last_refused`, `relay_intents` and `relay_from` (as `ArchiveAsk` does). Expose plate-only refusal and local cancel observations through the relay when they occur without adding protocol fields or recording synthetic sim events. For synchronous `open == false`, a sim refusal, `ai_fallback`, `ai_cancel`, `timeout`, `service_down`, `offline`, `no_key`, bridge drop or local backstop, end the wait, retain the procedural rendering, and show `Retry AI paint` with the reason. Use the existing orbital button and a close-up action alongside its vista. Handle a terminal event even when the frame advances several sim ticks. Service success can still write the cache for a timed-out request. Block automatic promotion for that key across polling and refreshing/reopening the same view until the player retries. Retry checks cache first (also if live has since gone off), and opens one new request on a miss if currently eligible. Do not alter unrelated views, replay format or recorded decisions.

| Test to write first | Fixture and assertion | Kills which mutation |
|---|---|---|
| M4.1 `tests/test_inner_outer_ui.gd` · `orbital stage opens and reads the canonical plate key` | Update the W15 fixture to check actual `relay.take_intents()` at `first_exchange` and cache hit at `lincos_decoded`. Independently calculate full-slug hash and expect `plate/plate`, context stage and variants `5`/`2`. | Send the stage name in `context.variant`. |
| M4.2 `tests/test_kerr_exoplanet_arrival.gd` · `close-up emits the arrival plate key` | Open an actual inspector with the existing demo/relay seam, fake the route without a provider process and capture the queued intent. Expect `cls_`, full-body-slug hash, `arrival`, `"0"`. | Use `orb_` for the close-up key prefix. |
| M4.3 `tests/test_inner_outer_ui.gd` · `catalogue plate IDs are admissible and unique` | Enumerate all 5,685 current `data/starmap/stars.json` rows with `names.json` lookup as in `GalaxyMap.display_name`. If the local `data/starmap/reach_100pc.{bin,json}` is loaded, enumerate its addressable IDs through `ReachRegistry.id_of` too. For far-field names use this suite's existing sky detections `syn1:-41,38,-5:7c18a5b640` and `syn1:54,-22,9:d4e219f803`; the 4,800 `FarFieldMapLod` decorative points have no IDs. Check both key prefixes and all orbital regimes against the anchored ID grammar, compare distinct source identities for collisions and use two long slugs with the same first 18 chars. `sim/ai_test.ail` exercises actual `validEntityId`/`openRequest`. Report counted rows per source and any unavailable generated registry. | Hash the truncated stem instead of the full slug. |
| M4.4 `tests/test_inner_outer_ui.gd` and `tests/test_kerr_exoplanet_arrival.gd` · `both views load JPG and PNG cache blobs` | In both views seed separate valid plate key/index tuples with generated JPEG and PNG bytes under the matching suffix. Assert texture sizes/content, terminal state and orbital Codex PNG. | Force the Godot cache blob path to `.png` regardless of entry ext. |
| M4.5 same scripts · `plate terminal reasons clear waiting for the matching request` | Table-drive `open == false`, indexed sim refusal, fallback/cancel with each required reason, and M2's bridge drop. Send an unrelated outcome just before the matching one and assert it leaves waiting active. Assert the matching reason in the retry tooltip, procedural texture still active and no extra opens. | Compare outcome kind only, dropping the `req` equality check. |
| M4.6 same scripts · `shared backstop starts at open; late cache waits for Retry` | Advance an injected clock to deadline−1 and then deadline, before a req ID is assigned. After terminal timeout insert a valid cache blob and notify the late outcome. Assert polling and same-key refresh/reopen retain the procedural texture. Press Retry, expect cached repaint and zero new opens. Separate cache miss expects one retry intent only. | Let the automatic lookup repaint a key already marked timed out. |
| M4.7 same scripts · `plate uses bridge deadline for both views` | Compare deadline delta at `relay.open` with `AiBridge.TIMEOUT_MS["plate"]`, test the exact boundary using the helper or bridge clock offset. | Restore a separate 45,000 ms close-up deadline. |

**Gate order.** `make import AILANG=runtime/bin/ailang` → G12 → G11 → G8 (sets) → G14 after staging by the controller. Then controller runs G13 and checks AC2/AC2b. Inspect the actual Godot check summaries, because a parse error can exit zero.

## AC2 · Compare failing check names

Run all four targets independently with `make <target> AILANG=runtime/bin/ailang SCRATCH=<phase-dir>` on the clean base and the candidate. Keep one log and exit status per command, with the corresponding raw Godot logs and normalized stub output. Use distinct scratch paths such as `.godot/tmp/w16-1/base` and `.godot/tmp/w16-1/branch`, and preserve the base `.norm.out` files and adapter output. Run each target even after a failure. The controller's `4a2a3afe` V60 set is canonical. The planner's sandbox-only errors are diagnostic evidence and grant no exception.

| Target | V60 failing check names, one per line in that target's expected set |
|---|---|
| `ai-stub` | `ai-stub both: stdout differs from tests/ai/results.both.golden.ndjson` |
| `ai-adapter` | `ai-adapter: lane output differs from tests/ai/adapter.golden.txt` |
| `ai-godot` | `["gemini", "openrouter"]: --ai gemini-2.5-flash-image --ai-key-file /k/g.key`<br>`["gemini"]: --ai gemini-2.5-flash-image --ai-key-file /k/g.key` |
| `ai-relay` | `both keys read (the refusal is AI_LIVE, not a key): --ai bound to the image model`<br>`OPENROUTER_API_KEY read from its file: --ai bound to the image model`<br>`gemini only: GOOGLE_API_KEY read from its file: --ai bound to the image model`<br>`an OpenRouter route with its key env var empty refuses: --ai bound to the image model` |

1. For the AILANG Make targets, extract the anchored check-name lines from stdout, excluding Make's generic exit line and `cmp`'s char/line diagnostic. For Godot, strip just `^  FAIL  ` from the raw `<phase-dir>/ai-godot.log` and `<phase-dir>/ai-relay.log`. For each target write one name per line, then `LC_ALL=C sort -u` the V60 names, base names and branch names separately.
2. Verify the clean base sets equal V60. Compare each candidate set using `LC_ALL=C comm -13 "$gate_v60_sorted" "$gate_branch_sorted"`; exit success requires empty stdout for every target. A failing command requires a matching known assertion, expected harness completion, and no infrastructure failure. Counts alone cannot pass. Record the successful output for every new W16-1 test (or its explicit positive summary) independently of the set comparison.
3. `ai-stub` stops at its first golden diff. For `both.norm.out` and the four other key sets, compare branch stdout with the corresponding base runtime output using the byte removal check below. Also `cmp` each branch `*.vm.out` against its `*.interp.out` and `diff -r` the base and candidate cache directories after the stub runs. A branch failure on the existing `ai-adapter` cmp needs `cmp <base>/ai-adapter/lane.out <branch>/ai-adapter/lane.out` and byte equality of the five generated prompt files (`line`, `news`, `archive`, `probe`, `crew_reply`). A generic target failure without those witnesses is insufficient. Run G17 directly if aggregate fail-fast behavior hides it. If the known `ai-stub` diff skips the playback recipe, run G18 using the branch's generated stub cache.

**Acceptance.** The set of failing check names on the branch is a subset of the base set, and every new W16-1 check passes. The four known red checks/targets remain D-187 evidence only. `strict-ai`, independent package/loopback/settings checks, `earth-feed-test`, and both AC3 suites must finish with their normal success predicates. The controller uses the same W16-1 evidence for independent evaluation and the GitHub fast tier.

## AC2b · Prove the hello-only edit and preserve model pins

Run and save the exact design grep before any interpretation:

```sh
git diff 4a2a3afe -- tests/ai/ tests/test_ai_bridge.gd tests/test_ai_relay.gd tests/ai_bridge_mutants.sh \
  | grep -E '^[+-][^+-].*(gemini-2\.5-flash-image|gemini-nano-banana-3)'
```

The design says this prints nothing. At base it does. On branch, ordinary line diffs report whole changed NDJSON lines, so the permitted insertion itself causes matches on old IDs repeated verbatim in `both`, `budget` and `gemini` hello lines. Accept only the six raw matching lines attributable to those three proven substitutions. Require an empty grep outside the five hello goldens, including other changed test paths. Record the raw output and the byte proof. Any other raw match needs investigation.

For `both`, `budget` and `gemini`, hand-insert the `plate` hop at the end of `routes`, reusing the production routing entry. For `none` and `textonly`, copy the matching image route refusal. Compare the new `plate` object in each golden with its branch runtime hello, including the correct model or refusal. After stripping just the appended member, `cmp` must match the pinned original file byte for byte. Repeat against the runtime pre/post `.norm.out` files, which preserve the current production model IDs on all pre-existing routes. Use the same removal for all five files, for example:

```sh
strip_plate_hello() {
  perl -pe 'if ($. == 1) { s/,"plate":\{[^{}]*\}(?=\}\}\r?$)// or die "missing final hello plate route\n" }' "$1"
}
for key_set in both budget gemini none textonly; do
  golden="tests/ai/results.$key_set.golden.ndjson"
  git show "4a2a3afe:$golden" > "$branch_phase/$key_set.gold.base" || exit 1
  strip_plate_hello "$golden" > "$branch_phase/$key_set.gold.stripped" || exit 1
  cmp "$branch_phase/$key_set.gold.base" "$branch_phase/$key_set.gold.stripped" || exit 1
  strip_plate_hello "$branch_phase/ai/$key_set.norm.out" > "$branch_phase/$key_set.run.stripped" || exit 1
  cmp "$base_phase/ai/$key_set.norm.out" "$branch_phase/$key_set.run.stripped" || exit 1
  jq -es --slurpfile runtime "$branch_phase/ai/$key_set.norm.out" \
    '.[0].routes.plate != null and .[0].routes.plate == $runtime[0].routes.plate' "$golden" || exit 1
done
```

Use the raw grep and proof together. The positive control for the proof strips the new member and recovers the exact original bytes. Its negative control replaces one existing `portrait` model ID in a scratch copy and must fail `cmp` even if the `plate` object is correct. The permitted addition has no new golden requests, result records, or model-id edits to existing routes or tests.
