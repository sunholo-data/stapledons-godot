# W16-3 sprint plan · phase-aware Contact, recorded orbital replies and idempotent dispatch

**Approved by Mark's attended Wave-16 tranche 2026-12-11: no stop-for-approval pause.** Implementation starts from `a64105cf` on `mission/stapledon-iter172`, with W16-1 and W16-2 present. The sprint implements only W16-3, its conflict-surface rows and AC5, AC6, AC6b, plus the W16-3 parts of AC10 and AC11. [Wave-16 design](wave16-live-ai-contact-and-charter-policies.md#sub-milestone-w16-3-unhidden-deep-space-contact-workspace-live-transit-sync--orbital-reply)

| Executor run | Outcome | Min · work + reserve | Estimated LOC · code + tests |
|---|---|---:|---:|
| M1 | Pure-AILANG 2.23 compose/decode, refusal-first exchange records, reply events and old-minor parity | 28 + 7 | 250 |
| M2 | Real `SimBridge` intent and production forwarder, real-sim fixture producer and AC6b bridge suite | 29 + 6 | 240 |
| M3 | Three-phase Contact workspace, live sync, fixture-only reply/reward rendering and focused UI gate | 27 + 8 | 220 |
| M4 | Parked station modals and exactly-once `push_event_json` per arrived exchange record | 25 + 10 | 130 |
| Total | Four 35-minute executor runs | 140 | **840** |

The design estimates ~640 LOC. The 200-line reserve is for the branch-by-branch refusal matrix, real-producer fixtures, production-call-site mutations and dispatch/modal lifecycle checks. Run M1 → M2 → M3 → M4. Start each run with its named red tests, implement against the real producer, run its gates in order and prove every named mutation red in an ignored scratch copy. The controller owns commits, integration gates and cross-family evaluation. There is no approval pause and no question for Mark in this sprint.

## Scope and guardrails

- Touch only `bridge/sim_bridge.gd`, the named `sim/*.ail` modules and tests, `ui/contact_console.gd`, `ui/voyage_event_deck.gd`, `demos/ship_consoles.gd`, `Makefile`, `mk/*.mk`, `tests/*`, and NEW `tools/contact_reply_fixture.gd`. `ui/orbital_visual_plate.gd` and `data/ai/event_library.json` are granted but need no edit. `ui/ai_indicator.gd` stays untouched.
- In `demos/ship_consoles.gd`, edits are limited to `_forward_contact_action_to_sim`, the Contact open/ensure path and `_sync_event_deck_visibility`. Live updates subscribe to the existing `SimBridge.stepped` signal in the Contact ensure path; **do not edit `advance()` or `_on_sim_stepped()`**. **Outside the grant: none planned.** If that subscription cannot satisfy live sync, stop that edit and name the required region/file to the controller rather than expanding scope silently.
- No new game rule and no GDScript mirror. Reuse `appraiseAndReply`, `registerTechContact`, `seedStarMapIntroduction`, `discoverBlueprint`, `contactOutcomeName` and `encodeEventJson`. No `resolveOrbitalReply`, reward/trust formula, town-trust delta or charter behavior belongs to W16-3. Reply text is authored, deterministic and informational; its dispatch has no new choice deltas.
- The existing resolver accepts one `PayloadKind`. The five wire IDs decode one-for-one to the existing constructors: `efficiency_blueprint` → `PayBlueprint`, `star_map` → `PayStarMap`, `town_philosophy` → `PayPhilosophy("consensus_ethic")`, `earth_threat_warning` → `PayEarthDoomWarning`, `relay_sol_aid` → `PayAskEarthRelayFavour`. The approved design does not define composite appraisal; therefore a multi-ID selection is refused as `civic:transmission_ambiguous_payload` before appraisal/state change, and M3 makes selection single-choice. Do not appraise a list repeatedly, aggregate replies or silently choose a “primary” payload. A future composite is separate design work.
- Mark's attended D-185 ruling of 2026-12-13 freezes the campaign drivers. Do not touch `sim/strategy_runner.ail`, `sim/inner_outer_runner.ail`, `sim/endgame_chronicle.ail`'s campaign driver, `sim/epic_campaign.ail`, `sim/lab_voyage.ail` or `sim/lab_strategy.ail`, even to reuse their convenience code.
- `transmission_seq` is the sim's **next** ID, initially `1`; the wire ID is `"tx" + str(transmission_seq)`. Only a newly recorded exchange increments it. It is never wall-clock or UI-owned. The forwarder may copy an absent UI `entry.tx_id` from this sim field before constructing the explicit wire intent; it never defaults a missing wire `tx_id` in the sim and never supplies a fallback payload.
- Every new `.gd` ships with its `.uid` in the same milestone: M2's `tools/contact_reply_fixture.gd(.uid)` and `tests/test_contact_reply_bridge.gd(.uid)`. No Python is added. The fixture and all assertions use the real sim at 2.23, never a hand-written output dictionary.
- No network, live AI, real cloud command, GPU gate, publish, `make golden` or `make capture`. UI checks are structural/headless; layout acceptance remains Mark's on the W16-5 combined dev build. Display-audit chrome stays hidden while `_is_recording_display_audit()` is true.
- One production-path check per hook: emit the real Contact signal through the production connection, open the real station and use the real bridge/deck. Calling a helper directly is not sufficient. Assert resulting records, trust, blueprint sets, wire payloads, visible nodes and event log—not a production counter. Delete the call site/connection as each hook's required mutation. Derive additional mutations from every new branch, `mv`/`rm`, exit and early return in the actual diff, not only from the tables below.

### Protocol minor measured at this head

The planner reran V45–V47 read-only at `a64105cf`; no fetch was needed or run.

| Claim | Command | Measured result |
|---|---|---|
| Head latest | `git grep -n "Minor() + 1" -- sim/protocol.ail` and inspect the minor chain | `civicMinor() = reachMinor() + 1` = **2.21**; `SESSION_MINOR = 21` in `bridge/sim_bridge.gd`. |
| PR #532 branch | `git show origin/mission/stapledon-iter158:sim/protocol.ail \| grep -nE "workMinor\|2\\.22\|2\\.23"` | `workMinor() = civicMinor() + 1` = **2.22**; that ref is `083e7e66` and is **not an ancestor** of this HEAD (`git merge-base --is-ancestor …` rc 1). |
| 2.23 free here | `git grep -n "2\\.23" -- 'sim/protocol*.ail'` | No match, grep rc 1. **2.23 is free; `charterMinor() == 23` is the measured plan.** |

At this head, **`charterMinor() = civicMinor() + 2` = 23**, with a comment reserving 2.22 for #532; do not import #532's crew work or create a no-op `workMinor`. A request for 22 still negotiates 21 here and gets no W16-3 addition. If `workMinor()` lands at 22, the formula becomes `charterMinor() = workMinor() + 1` and a 22 session keeps that branch's behavior.

M1 reruns those three commands before editing. If the head or #532 claim differs, follow design risk 4: select the next free minor above the maxima on both refs, apply one mechanical rename across sim/bridge/fixtures/tests, and preserve every golden at or below the preceding minor. Record the commands/result in M1 notes and have the controller amend the plan/AC11 number. Never overwrite an occupied minor or leave a 2.23 hard-code behind; if the difference is not a mechanical free-minor rename, stop before source edits and report the conflict.

**AILANG prompt version loaded:** `v0.16.21` by actually running `runtime/bin/ailang prompt` (rc 0, 123,359 bytes) and `runtime/bin/ailang prompt --version-active`. The project declaration remains `v1.0.0-rc.5`; the measured bundled binary reports `AILANG v1.0.0`, commit `32083c8`. Godot is `4.7.2.stable.official.ed1daf0bf`.

| AILANG module checklist | Contracts | Effects | Inline tests |
|---|---|---|---|
| `sim/protocol.ail`, `sim/protocol_civic.ail`, `sim/voyage_events.ail` (production modules, not showcases) | **Skip:** no new `requires`/`ensures` specification; behavioral contracts are pinned by exact NDJSON/refusal tests. | **Include:** all new sim functions and witnesses remain explicitly `pure`; no IO/FS effect. | **Include:** named tests in the existing `*_test.ail` modules plus strict-VM/interpreter witnesses. |
| New demo/showcase AILANG module | **Skip:** none is created. | **Skip:** none is created. | **Skip:** none is created. |

| Registry reuse | Decision |
|---|---|
| M1 | `none`. Reuse the in-tree contact resolver and event encoder; inspected `sim/ailang.toml`'s existing pins. No package-like new capability or online registry query. |
| M2 | `none`. Game-specific NDJSON plumbing and a Godot fixture driver using existing `SimBridge`; no dependency. |
| M3 | `none`. Project-local rendering of sim output; no package capability. |
| M4 | `none`. Existing `VoyageEventDeck.push_event_json` and station visibility state; no dependency. |

## Gate baselines at `a64105cf`

The planner ran these from the clone root with bounded alarms and `AILANG=runtime/bin/ailang`; Godot scripts used `AILANG_BIN=runtime/bin/ailang`. A positive Godot result needs exit 0, nonzero passes, zero failures and its summary. Existing sandbox writes/diagnostics are not passes. For every red base, compare normalized failing-name sets and require every new check green; do not claim the old gate green.

| Gate | Command | Measured base result |
|---|---|---|
| G1 | `make strict AILANG=runtime/bin/ailang` | Exit 0. Strict VM == interpreter, including `protocol-ok`, 18 lines, digest `f736163faa6de646`. |
| G2 | `make parity AILANG=runtime/bin/ailang` | Exit 0; protocol 2.21 session 18 replies byte-identical and final replay `diag_thrust600` identical. |
| G3 | `cd sim && ../runtime/bin/ailang test --bytecode protocol_test.ail contact_network_test.ail protocol_civic_test.ail` | Exit 0, **57 passed, 0 failed, 0 skipped**. |
| G4 | `make protocol-221-parity AILANG=runtime/bin/ailang` | Exit 0; 2.21 NDJSON session **18 replies byte-identical** (`defiance=1, rogue=4`). |
| G5 | `make protocol-221-test AILANG=runtime/bin/ailang` | Exit 0; strict AILANG **10/10**, Godot **14 passed, 0 failures**, target PASS. |
| G6 | `make replay AILANG=runtime/bin/ailang` | Exit 0; **12 cases, all identical** (45.2 s wall). |
| G7 | `make similar-record AILANG=runtime/bin/ailang`; `git diff --exit-code -- tests/fixtures/` | **UNMEASURED IN SANDBOX as a complete gate:** similar tests 16/16, then make rc 2 / Error 78, “AILANG mission shell refused because credential scoping failed.” Fixture diff rc 0, zero bytes. Controller must run the recording recipe where the shell is permitted. |
| G8 | `make voyage-events-test AILANG=runtime/bin/ailang` | **Red at base, make rc 2.** Pure AILANG 6/6 and strict parity passed; Godot **47 passed, 2 failures**. Names: `W9-5 Addendum: valid AI event JSON is accepted, merged, and persisted cleanly`; `W9-5 Addendum: persisted AI event reloads cleanly from user://event_library/custom_events.json` (sandbox `user://` writes). |
| G9 | `AILANG_BIN=runtime/bin/ailang godot --headless --path . --script tests/test_inner_outer_ui.gd` | **Red at base, rc 1, 125 passed, 3 failures.** Names: `M4.4 orbital loads a JPEG plate blob (size, colour, terminal state, Codex PNG copy)`; `M4.4 orbital loads a PNG plate blob (size, colour, Codex PNG copy)`; `M4.6 Retry repaints from the cache (even with live off) and opens nothing` (sandbox `user://` writes). |
| G10 | `make inner-outer-ui-test AILANG=runtime/bin/ailang`; `AILANG_BIN=runtime/bin/ailang godot --headless --path . --script tests/test_town_crew_contact_ux.gd` | Make rc 2 at G9's same 125/3, so its second recipe line is not reached. Direct town/Contact command exits 0, **41 passed, 0 failures**. |
| G11 | `make uid-guard` | Exit 0, **569 `.uid` files**. |
| G12 | `make script-gate-lint` | Exit 0; **333** `--script` invocations (215 `SCRIPT_GATE`, 118 baseline), 67 includes, 68 makefiles, all 9 prerequisite pairs. |
| G13 | `make python-guard` | Exit 0; 25 allowlisted, 0 awaiting AILANG port. |
| G14 | `make ui-theme-check AILANG=runtime/bin/ailang` | **Red at base, make rc 2:** one leftover in `ui/playtest_exporter.gd`; failing name `1 hard-coded panel styles or colour overrides outside the theme (--strict)`; 65 contrast pairs checked. Pre-existing W16-2 issue; no new name allowed. |
| G15 | `make export-filter-audit AILANG=runtime/bin/ailang` | Exit 0; 173 literals, `96R 20F 33D 24X`, 0 failures. |
| G16 | `make display-audit-comms AILANG=runtime/bin/ailang` | **Red at base, make rc 2.** Playthrough itself 147777/0; audit `samples=797 checks=173187 mismatches=4 missing=136 new=3248 known=2 stale=0 failures=3394`. Stable failing categories/names include `NEW unbound`, `NEW transit-ISM`, `binding contract`, `stale`, `missing`, `context-{drift,source,presence,unknown}`, `monitor-coverage`, `crew-unbound`, `comms-field`, and the named negative controls. Compare the complete normalized set on a clean host. |
| G17 | `make display-audit-crew AILANG=runtime/bin/ailang` | **Red at base, make rc 2.** Playthrough 6832/0; audit `samples=45 checks=8315 mismatches=4 missing=0 new=135 known=0 stale=0 failures=184`. Same control/category names as G16; compare complete normalized sets, not just totals. |
| G18 | `make ci-fast AILANG=runtime/bin/ailang` | **UNMEASURED IN SANDBOX / CONTROLLER GATE.** Its dependency/lock and mutation recipes are outside this no-network, no-git-write planner run. GitHub fast tier remains required. |
| G19 | `make session-minor-guard AILANG=runtime/bin/ailang` | Exit 0; `SESSION_MINOR (21) = CIVIC_MINOR`, four test comparisons name it. Candidate must prove latest 23 = `CHARTER_MINOR`. |

`make -n` confirms every existing target above. `contact-reply-fixture`, `contact-reply-bridge-test` and `town-crew-contact-ux-test` are absent at base (each `make -n` rc 2) and are explicitly NEW below.

## M1 · Pure sim protocol 2.23, exchange records and refusal-first determinism

**Files.** `sim/protocol.ail`, `sim/protocol_civic.ail`, `sim/voyage_events.ail`, `sim/protocol_test.ail`, `sim/protocol_civic_test.ail`, `sim/voyage_events_test.ail`.

Add `charterMinor() = civicMinor() + 2` = 23 at this head (2.22 reserved for #532) and negotiate/cap it through `sessionMinor`; use `workMinor() + 1` only if that branch has landed. Use minor-aware wrappers (`initialCivicSessionM`, `decodeCivicIntentAt`, `stepCivicWithIntentsM`, `encodeCivicJsonM`) while retaining the existing wrappers' 2.21 behavior for old callers. Do not alter a <=2.22 output byte or the legacy `stance/share_map` meaning.

Add a typed 2.23 `compose_send` carrying optional-at-decode `tx_id`/`payload_ids` so the handler—not a generic `bad_intent`—can issue the required refusal. Optional `speaker_id` selects an existing living voice's tone; optional `hedged` feeds the existing `SpeakerVoice`. Missing speaker uses the existing caps-derived voice; unknown/dead speaker refuses before state change as `civic:transmission_unknown_speaker`. The sim continues to own `isUnauthorizedRogue`.

Validation order is exact: (1) missing/empty `tx_id`; (2) missing, empty, unknown or multi-ID payload; (3) unknown/dead explicit speaker; (4) duplicate `tx_id`; only then (5) profile/payload/voice construction and `appraiseAndReply`. Every refusal returns the original session. Add `ExchangeRecord` with the design's `txId`, `hostId`, `outcome`, `blueprintId`, `trustDelta`, `sentGalaxyYr`, `replyArriveGalaxyYr`; add `exchanges` and `transmissionSeq` to `CivicSession`. A valid send reuses the existing network/reward path once and appends one record.

At >=2.23, `encodeCivicContactJson` adds `transmission_seq`, the last eight `exchanges`, and `reply_events`. Reply/outcome text stays unavailable until the sim galaxy clock reaches `replyArriveGalaxyYr`. At arrival, emit one `{tx_id,event_json}` item whose `event_json` is `encodeEventJson` of a deterministic informational `first_contact_reply` event (`ev_first_contact_<tx_id>`), with no new choice deltas. At <=2.22 all three keys are absent. No town-trust/charter field or cost appears.

| Test to write first | Fixture and assertion | One mutation that must turn it red |
|---|---|---|
| M1.1 `minor 23 is additive and <=2.22 is byte-preserving` | At this head negotiate 21→21, 22→21 (22 reserved), >=23→23; assert old hello/session bytes and no contact additions below 23. After a #532 rebase, 22→22 instead. | Make `charterMinor()` return `civicMinor()`/`civicMinor()+1`, or emit `exchanges` at 21/22. |
| M1.2 `compose decode preserves explicit fields without legacy coercion` | Decode every payload ID plus tx/speaker/hedged; assert its constructor equals the corresponding existing legacy payload and 2.21 `stance/share_map` is unchanged. | Drop `payload_ids` in decode or map an omitted selection to `PayStarMap`. |
| M1.3 `valid compose reuses appraiseAndReply exactly once` | Build the expected `ContactReply` directly with existing `appraiseAndReply`; assert record outcome/reward/trust/timestamps, one exchange, next seq 2, zero mass and no town-trust delta. | Replace the selected payload with `PayBlueprint`, or call appraisal twice. |
| M1.4 `missing tx_id refuses before all state changes` | Omit tx; assert `civic:transmission_missing_tx_id`, byte-identical full 2.23 civic state, no trust/reward/exchange/reply event and seq still 1. | Generate a tx when the field is absent. |
| M1.5 `empty tx_id takes the same refusal with no side effect` | Send `tx_id:""`; assert the same refusal and unchanged network, blueprint set, town, outcome/shock, exchanges, events and seq. | Accept empty text and record it. |
| M1.6 `missing payload_ids cannot fall back` | Omit payload; assert `civic:transmission_missing_payload` and the full no-state-change set from M1.4. | Default absent payload to `PayStarMap`. |
| M1.7 `empty payload_ids refuses without appraisal` | Send `[]`; assert the same typed refusal and unchanged trust/rewards/exchanges/events/seq/town/network. | Treat `[]` as `PayBlueprint`. |
| M1.8 `unknown payload ID refuses rather than being filtered` | Use `["star_map","not_a_payload"]`; assert the typed refusal and no partial map link, trust, reward, record, event or seq change. | Filter unknown IDs and appraise the known remainder. |
| M1.9 `ambiguous multi-payload cannot invent a composite rule` | Send two valid IDs; assert `civic:transmission_ambiguous_payload` and no state change anywhere. | Appraise only the first ID or once per ID. |
| M1.10 `duplicate tx is already_resolved and compounds nothing` | Send a valid tx twice; assert one record, one reward/trust delta/link/shock, one eventual reply event and second refusal `civic:transmission_already_resolved`; second full civic state is byte-identical. | Remove the exchange-ID lookup before appraisal. |
| M1.11 `reply visibility and dispatch wait for the sim arrival clock` | Step before/at arrival; assert no early reply/event and exactly one entry for that tx at arrival. Later full snapshots repeat that same single entry without duplicates (M4 dedupes enqueue); unchanged ticks emit no civic delta. Assert last-eight window and stable event ID. | Emit on send, append a duplicate event on each snapshot, or calculate arrival in the encoder. |
| M1.12 `explicit unknown or dead speaker cannot silently borrow a voice` | Table-drive unknown/dead IDs; assert `civic:transmission_unknown_speaker` and the full no-state-change set; omitted speaker keeps legacy tone. | Fall back to caps-derived tone for an explicitly unknown speaker. |

**Gate order.** Red M1 tests → implement M1 → G3 (now including all new cases) → G4's extended `protocolCivicVm`/`protocolCivicProbe` 2.23 strict-VM/interpreter witness → G1 → G2 → G4 → G5 → G6 → G7/controller old-golden recipe and `git diff --exit-code -- tests/fixtures/` → G8's pure sim selection. AC11 requires zero old-golden diff and no charter effect; sandbox Error 78 is not evidence of golden equality.

## M2 · Real bridge/forwarder and real-sim Contact fixture

**Files.** `bridge/sim_bridge.gd`, `demos/ship_consoles.gd`, `tests/test_protocol_221.gd`, NEW `tests/test_contact_reply_bridge.gd(.uid)`, NEW `tools/contact_reply_fixture.gd(.uid)`, NEW `tests/fixtures/contact_reply/sol_standby.ndjson`, `en_route.ndjson`, `orbital_reply.ndjson`, NEW `mk/contact-reply.mk`, `Makefile`.

Add `CHARTER_MINOR=23` and adopt `SESSION_MINOR=CHARTER_MINOR`. Leave the legacy `civic_contact_action` signature intact; add explicit `civic_contact_compose_intent`/`civic_contact_compose` carrying host, tx, payload IDs, speaker and hedged. Raw intents remain available for omission tests. Update only the minor setup/assertion in `test_protocol_221.gd` so it explicitly requests `CIVIC_MINOR=21` while the global latest is 23; its 14 behavioral checks and the stdio input/output remain byte-identical.

In the production `compose_send` forwarder branch, replace fixed `stance/share_map` with the explicit composed intent. Copy tx from `entry`, or from the sim's next `transmission_seq` only when the UI entry predates M3; never use a UI counter/wall clock. Pass payload IDs without a default. After the real send, expose the resulting civic snapshot for M3/M4; do not calculate reply, trust or reward in GDScript.

`tools/contact_reply_fixture.gd`, modelled on `crossing_review_fixture.gd`, starts `SimBridge` at 23, drives seed 7 free-nav Sol → Alpha Cen with real plan/commit/ticks, and records raw sim-derived frames for Sol standby, en route and orbital reply. The orbital file includes before-send, sent/not-yet-arrived, arrived/reply/reward/reply-event and duplicate-refusal frames plus the real hello provenance. Trim only fields the UI consumes; do not author reply values.

`mk/contact-reply.mk` adds import-dependent `SCRIPT_GATE` targets `contact-reply-fixture` (summary `contact-reply-fixture: 3 files, 0 failures`) and `contact-reply-bridge-test` (summary `contact-reply-bridge: nonzero passed, 0 failures`, 180 s bound). Add the bridge test to `make test`, not no-Godot `ci-fast`; fixture recording is never a test dependency. `Makefile` only includes the new mk file.

| Test to write first | Fixture and assertion | One mutation that must turn it red |
|---|---|---|
| M2.1 `fixture frames are real 2.23 producer output in all three phases` | Run the tool twice; assert hello minor 23, real journey/clock changes, exact exchange/reply fields against an independent live bridge send and deterministic fixture bytes. No stub dictionary. | Replace the orbital record with a hand-authored response or change its `trustDelta`. |
| M2.2 `production contact_action connection forwards the composed entry` | Create the real `ShipConsoles` ensure path and real `SimBridge`; emit `contact_action` with one payload. Assert a sim exchange and the payload's existing effect (e.g. map link), not a forwarded-flag counter. | Delete `contact_action.connect(_forward_contact_action_to_sim)` or restore fixed `stance/share_map`. |
| M2.3 `forwarder tx comes only from sim sequence` | Send two distinct valid entries through the production signal; assert wire/record IDs tx1/tx2 and seq 3. Remove the sim seq field in a negative control and require no send. | Generate IDs from `Time` or increment a GDScript counter. |
| M2.4 `same entry twice through production bridge resolves once` | Emit the identical entry twice and advance to reply arrival; assert one exchange, one new blueprint, host trust delta exactly once, one encoded reply event per snapshot and `already_resolved`; no deck assertion is deferred/red in this run. | Bypass sim dedupe when the same intent arrives twice. |
| M2.5 `wire omission matrix refuses with zero effects` | Through real `SimBridge.send`, table-drive missing tx, missing/empty/unknown payload and ambiguous multi-payload. Assert exact typed refusal and byte-identical civic JSON, zero exchanges/rewards/reply events and unchanged seq/trust/town/network. | For each row independently, add the corresponding fallback: generate tx; default missing payload; accept `[]`; filter unknown; appraise first of many. |
| M2.6 `explicit speaker and hedge reach the real resolver` | Use the M1 direct-resolver expected record as oracle, then send the same explicit fields through the production forwarder; assert outcome/trust/timestamps match and unknown/dead speaker leaves civic bytes unchanged. | Decode but ignore `hedged`, or silently fall back for unknown speaker. |
| M2.7 `2.21 session remains the old protocol after latest becomes 23` | Run the unchanged stdio recipe and explicitly-21 Godot suite; assert 18 identical replies and all original 14 checks. | Let the legacy Godot test negotiate `SESSION_MINOR` instead of 21. |
| M2.8 `new fixture/bridge targets fail on load errors and incomplete summaries` | Inspect `SCRIPT_GATE` logs and use a load-failure mutation; require nonzero target result rather than accepting Godot rc 0 or a partial file. | Remove the summary regex or the fixture tool's final `quit(1 if failures else 0)`. |

**Gate order.** Red M2 tests → implement M2 → `make contact-reply-fixture AILANG=runtime/bin/ailang` → `make contact-reply-bridge-test AILANG=runtime/bin/ailang` → every M2 mutation → G5/G4 → `make session-minor-guard AILANG=runtime/bin/ailang` (base exit 0, latest 21 = civic) → G3/G1/G2 → G11 → G12 → G13. M2 completes AC6b's real bridge/state/refusal clauses and proves one encoded dispatch payload; M4 adds the actual deck enqueue assertion without leaving a known-red M2 test.

## M3 · One three-phase Contact workspace rendering only sim evidence

**Files.** `ui/contact_console.gd`, `demos/ship_consoles.gd`, `tests/test_inner_outer_ui.gd`, `tests/test_town_crew_contact_ux.gd`, `tests/test_contact_reply_bridge.gd`, `mk/inner-outer-ui.mk`; regenerate only M2's real fixture files.

Implement `PHASE_SOL_STANDBY`, `PHASE_EN_ROUTE` and `PHASE_ORBITAL_CONTACT` from the sim journey/orbit state. Destination, distance, gamma, Doppler, Earth lag, Sol beam status, reply times, outcome and reward are copied from fixture/sim fields or existing sim-bound chart/handoff values; no UI arithmetic. Sync immediately in the Contact open branch and on `SimBridge.stepped` only while visible, using the subscription installed by the Contact ensure path. Do not edit `advance()` or `_on_sim_stepped()`.

Remove `details_toggle_button`, `Detailed 5-Pane Signal Console`, `set_details_expanded` and hidden sub-pane behavior. Before arrival show the charter placeholder (W16-4 fills it), signal/pre-decode desk, Sol disclosure and known-worlds ledger in one workspace. In orbit show the existing 16:9 plate/close-up control and scan/decode → compose 0.0 kg → reply/chronicle deck. Use single-choice payload chips to match M1's explicit one-resolver-input contract.

Remove the hard-coded received exchange, UI round trip at the old `contact_console.gd:1261`, speculative local reply/log insertion and unconnected `transmission_sent`. `send_composed_transmission` validates living speaker/exactly one payload, emits the real action with sim next tx, disables Transmit until the sim responds, and never computes arrival or inserts a reply. Render the M2 fixture's pending/arrived records, blueprint ID, `first_exchange` plate stage and encoded dispatch preview exactly; M4 owns actual deck enqueue.

Add `town-crew-contact-ux-test: import` as a focused `SCRIPT_GATE` alias for the existing second recipe line in `mk/inner-outer-ui.mk`; keep `inner-outer-ui-test` running both suites. This makes the green 41/0 town/Contact baseline runnable even when G9's unrelated sandbox plate writes fail first.

| Test to write first | Fixture and assertion | One mutation that must turn it red |
|---|---|---|
| M3.1 `one workspace has no hidden five-pane drawer` | Instantiate Contact and inspect visible tree in all three fixture phases; assert no details toggle/hidden sub-pane, exactly one workspace and phase-appropriate signal, compose and ledger content. | Reintroduce `details_toggle_button` or gate the five panes on `details_expanded`. |
| M3.2 `three phases display only their sim-bound telemetry` | Load each real fixture; assert phase and every displayed destination/distance/gamma/Doppler/Earth-lag/Sol value equals its source field; en route never says Earth-orbit standby. | Restore the constant `Standing By in Earth Orbit` or compute gamma/round trip in GDScript. |
| M3.3 `production Contact open performs initial sync` | Drive real `open_strategy_station("contact")` with a live sim; assert the opened panel already reflects current sim phase/clock, not construction defaults. | Delete the initial sync call from the Contact open branch. |
| M3.4 `production stepped connection updates only an open Contact` | With Contact open, advance the real sim and assert displayed clock/reply changes to exact output; close it, advance again and assert no hidden panel refresh/spurious dispatch. | Delete the `stepped` connection in `_ensure_contact_console`, or refresh after close. |
| M3.5 `fresh Contact has no seeded reply and send adds no speculative exchange` | Assert empty initial exchange log/no Orbital Relay Ring; transmit through the production button and inspect before-arrival output: no local reply, only sim record/pending text, disabled Transmit. | Restore the seeded dictionary, `add_exchange_entry(entry)` before the sim response, or the UI round-trip formula. |
| M3.6 `recorded orbital fixture renders reply reward stage and dispatch` | At fixture arrival assert exact outcome/reply arrival, discovered blueprint, `first_exchange` stage and parsed `first_contact_reply` preview; before arrival those reply details are absent. | Render from local `entry.galaxy_year_reply` instead of the recorded exchange. |
| M3.7 `single-choice Compose cannot emit an ambiguous selection` | Click two payload chips through the real buttons; assert exactly one selected ID in the emitted action and no send after an ambiguous injected state. | Restore independent multi-select toggles or choose the first ID silently. |

**Gate order.** Red M3 tests → implement M3 → `make contact-reply-fixture AILANG=runtime/bin/ailang` and require no fixture diff from M2 → `make contact-reply-bridge-test town-crew-contact-ux-test AILANG=runtime/bin/ailang` → M3 mutations → G9/G10 with all new checks green and failing-name sets no larger than base → G8 with its 47/2 baseline unchanged plus new checks green → G11 → G12 → G13. AC5/AC6 are structural here; Mark accepts layout only on W16-5.

## M4 · Parked modals and exactly-once reply dispatch

**Files.** `demos/ship_consoles.gd` (only `_forward_contact_action_to_sim` and `_sync_event_deck_visibility`), `ui/voyage_event_deck.gd`, `tests/test_contact_reply_bridge.gd`, `tests/test_voyage_events.gd`, `tests/test_inner_outer_ui.gd`.

Add a deck parking method that hides/parks floating event cards and alert/modal surfaces while preserving the collapsed `◈ Dispatches (N)` pill, unread count and prior card/ticker state. `_sync_event_deck_visibility` parks while a full station overlay is open (including Town and Contact) and restores on close; existing benchmark/display-audit/suppression early returns remain behaviorally unchanged.

After a real composed send and on subsequent civic syncs, pass each arrived `contact.reply_events` item to a contact-specific deck ingress keyed by `tx_id`. Reuse the Contact-owned `stepped` subscription: deck ingress remains active while Contact is closed, although panel rendering stays visible-only. Repeated full snapshots carry the same one event entry per record; only the deck ingress suppresses repeat enqueue. Only the first valid item calls `VoyageEventDeck.push_event_json(event_json)` exactly once. Malformed JSON or empty/mismatched tx returns without enqueue and does not consume the ID; a later valid item with that ID can still enqueue. Dedupe repeated full/delta snapshots and the sim's duplicate refusal. No dispatch is generated for any M1/M2 refusal or before reply arrival.

| Test to write first | Fixture and assertion | One mutation that must turn it red |
|---|---|---|
| M4.1 `parking preserves the dispatch pill and restores the exact card` | Open a fixture modal, expand ticker, park/unpark; assert card hidden while parked, `Dispatches (N)` visible with unchanged N, then same card/unread/expanded state restored. | Hide the whole deck, clear the event log, or reopen the newest card instead of the prior one. |
| M4.2 `production station open and close drive parking` | Through real `open_strategy_station` open both Town and Contact with a live card, assert parked; close each and assert restoration; retain existing suppression cases. | Remove Contact from `_sync_event_deck_visibility`'s parking predicate or skip restoration on close. |
| M4.3 `real arrived exchange calls push_event_json once` | Extend the real production bridge test with a spy deck that calls through to `push_event_json`; send/duplicate/advance to arrival and assert one observed call and one event-log entry with the exchange tx, one reward/trust change/record. | Delete the production enqueue call, or remove the tx dedupe check. |
| M4.4 `repeated civic snapshots cannot redispatch old records` | Feed the same arrived last-eight contact output repeatedly through the production sync path; assert no new calls/log rows; a distinct tx adds exactly one. | Enqueue on every `stepped`/full snapshot without checking the ID. |
| M4.5 `malformed or mismatched event early returns do not consume an ID` | Table-drive empty tx, malformed JSON and event/record tx mismatch; assert zero calls/log rows, then a valid item with that tx succeeds once. | Mark the ID dispatched before JSON validation, or enqueue on parse failure. |
| M4.6 `pending replies and every refusal produce no deck event` | Before arrival and after each missing/empty/unknown/ambiguous/duplicate/unknown-speaker refusal, assert zero new `push_event_json` calls and unchanged event log; arrival alone adds one. | Dispatch on send/refusal rather than a newly arrived exchange record. |

**Gate order.** Red M4 tests → implement M4 → `make contact-reply-bridge-test AILANG=runtime/bin/ailang` (now full AC6b including the actual enqueue) → G8 (old two failures only; all new dispatch/parking checks green) → G9/G10 (all new production parking checks green; base failing sets unchanged) → all M4 mutations → `make ui-theme-check export-filter-audit AILANG=runtime/bin/ailang` (no new G14 failure; G15 green) → G11 → G12 → G13 → controller G16/G17 display audits, G18/GitHub fast tier and independent cross-family evaluation. Clean-host AC10 requires `new=0, failures=0`; sandbox-red categories never excuse a new Contact/dispatch binding.

## Acceptance coverage and integration handoff

- **AC5:** M3.1–M3.4 remove the hidden drawer and prove three-phase open/live sync; M4.1–M4.2 park and restore floating cards through production station visibility.
- **AC6:** M2 records real 2.23 output; M3.5–M3.7 render only its reply/reward/stage/dispatch evidence. Final command: `make contact-reply-fixture contact-reply-bridge-test town-crew-contact-ux-test AILANG=runtime/bin/ailang`.
- **AC6b:** M1/M2 prove one exchange/reward/trust change, typed refusals with zero state changes and one encoded event; M4.3–M4.6 prove one actual `push_event_json` per arrived tx and none on duplicates/refusals. Final command: `AILANG_BIN=runtime/bin/ailang godot --headless --path . --script tests/test_contact_reply_bridge.gd` (and its Make gate).
- **AC10:** controller runs GitHub fast tier and `make ci-fast ui-theme-check uid-guard export-filter-audit display-audit-comms display-audit-crew AILANG=runtime/bin/ailang`; compare all sandbox-red baselines by failing-name set and use clean-host display evidence. No GPU gate or publish is in W16-3.
- **AC11:** M1 keeps every <=2.22 fixture/replay byte-identical, `charterMinor()==23`, and emits no charter dividend/cost. Run G4/G5/G6 plus the G7 recording recipe where permitted and `git diff --exit-code -- tests/fixtures/`.
- Controller verifies the two new UIDs and granted-file diff after M4, runs integration gates and obtains a different-family evaluator. Mark's visual/layout acceptance remains separate on W16-5's combined dev build; this sprint neither publishes nor declares visual acceptance.

## Risks and mitigations

1. **Minor collision or accidental latest-minor adoption in the old gate.** Measure before M1, explicitly request 21 in the legacy Godot suite, keep old stdio/replay bytes unchanged and follow the stated next-free rule if the refs move.
2. **A payload fallback silently becomes a new game rule.** Validation precedes appraisal; every missing/empty/unknown/ambiguous branch has an independent mutation and full no-state-change assertions. Composite appraisal is expressly deferred.
3. **A helper-only test passes while production remains disconnected.** Real signal/open/bridge/deck tests delete the actual connection/call site as mutations; effects are records/trust/blueprints/visible UI/event log, never internal counters.
4. **A fixture shares the implementation's wrong key.** The Godot tool records the real sim at 23; M2 compares critical fields with an independent live send and M3 reruns the producer requiring zero diff.
5. **Duplicate trust/reward/dispatch.** Sim dedupe returns the original session; deck ingress dedupes by tx only after valid parse; duplicate and repeated-snapshot tests cover both layers.
6. **Early spoiler or local relativity arithmetic.** Reply and dispatch wait for the record's sim arrival; the old UI round trip and seeded reply are removed and mutation-tested.
7. **Lifecycle regression while parking.** Preserve the exact card/ticker/unread state, exercise both Town and Contact through production open/close, and derive extra mutations from every actual early return added by the diff.
8. **Pre-existing red gates hide regressions.** G8/G9/G14/G16/G17 are not called green. Require every new check green and no new normalized failing name; the controller supplies clean-host AC10 and fast-tier evidence.
