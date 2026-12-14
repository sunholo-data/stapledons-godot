# R3-WAVE16: Live Gemini Key & Nano-Banana-3 Pipeline, F9 Playtest Exporter, Unhidden Deep-Space Contact, and Ship Policy Charters with Reversal Costs

**Status:** **Approved for Mission-Loop Execution** 2026-12-11 (Mark, attended: *"I like the idea that we set policies that impact down the line, and it costs us to reverse political decisions - policies on first contact etc. lose trust of ship etc. nice event decisions. lots of interesting decisions in that"*; *"the deep space contact screen needs work - bit confusing that things are hidden but not sure what to do - clearer decisions here needed"*; *"I am at a planet and the UI was confusing but I think I sent a message, but nothing happened? can I export my game logs on laptop to you somehow via a hotkey?"*; *"it also seems to be stuck at 'painting scene'"*; *"I test it in game with a new key and it doesnt replace the old key and says its still rejected"*; *"just write down all the pending stuff and put it in the mission loop to take care of - we havent quota for another swarm at the moment"*).
**Revision 2** (iteration 165, 2026-12-11): answers every objection of the round-1 design quorum (claude-fable-5-2 REJECT, codex:gpt-6.2-astra REJECT). See [Quorum verification log](#quorum-verification-log). The direction, the five milestones and their order are unchanged.
**Release:** R2 / R3 cross-cutting · **Milestone:** Wave 16 follow-on to [R3-INNER-OUTER-PLAY](inner-outer-town-and-contact.md) (`Track K`), [AI Service Foundation](../r1/ai-service-foundation.md), and [Strategy Playtest & Spire Director](strategy-playtest-and-spire-director.md).
**Priority:** P0 playable dev-build tranche (`W16-1` → `W16-5`). Mark delegated all five milestones to unattended `mission-stapledon` execution, including the W16-3 Contact UI files and the W16-5 `make publish-dev` (charter Wave-16 tranche, "Explicit Loop Scope & File Grant", `design_docs/stapledon-mission.md:544`).
**Routing and visual acceptance.** The delegation stands, and CLAUDE.md merge rule 4 still applies to it: anything visible or audible merges only after Mark's OK on a dev build. Headless tests prove behaviour; they do not accept a layout. W16-3's Contact workspace, W16-2's F9 toast and button, and W16-4's charter cards are accepted by Mark on the W16-5 combined dev build (`tools/install_review_build.sh --dev`). The loop publishes that build (delegated); Mark's acceptance is a separate step, as the charter's "Keep visual acceptance distinct from publishing a combined review candidate" (CLAUDE.md, 2026-11-09) requires. Until Mark accepts, the visible parts of W16-3/W16-4 are a review candidate, not done.

**Implements** (`sunholo-data/stapledons-design` & charter rulings):
- [vision/core-pillars.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md) §§1–6: *Choices Are Final* (entrenched policies carry real political reversal and hypocrisy costs), *The Game Doesn't Judge* (no policy is globally optimal), *The Ship Is Home* (1,000-citizen social contract), *Grounded Strangeness* (`0.0 kg` light-only contact).
- [features/next/inner-shapes-outer.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/inner-shapes-outer.md) §§1–7 & [features/next/contact-console.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/contact-console.md) §§1–8: internal political charter governing external contact posture, in-system vs. interstellar light-lag replies, and unauthorized faction leaks/backlash when trust fractures.
- Ledger (`design_docs/stapledon-mission.md`): **D-7 / D-8** (player's own live AI key, generate-on-first-use and cache, recorded replay inputs), **D-11** (`0.0 kg` material firewall), **D-20 / D-21** (sim owns numbers and decisions; quantified stakes shown before confirm), **D-67 / D-68** (in-world diegetic voice; information firewall), **D-144** (Do-not-touch line, see [Conflict surface](#conflict-surface)), **D-150** (`0 ms` strategy console access), and **CLAUDE.md Gate 7** (Meier/Johnson decision structure, pathology guardrails, `MAP-Elites` persona diversity).

**Depends on** (measured on `main` @ `4a2a3afe`; `git diff --stat 312cc64c 4a2a3afe` touches only `design_docs/README.md`, this doc and `design_docs/stapledon-mission.md`, so every code line cited at `312cc64c` is unchanged):
- AILANG `v1.0.0-rc.5` (`runtime/bin/ailang`), `sunholo/relativity@0.14.1`, `sunholo/celestial@0.7.1`, `sunholo/worlds@0.3.1`, `sunholo/observe@0.2.2`, `sunholo/crew_core@0.6.1`, `sunholo/social_dynamics@0.4.1`, `sunholo/decisions@0.4.0`, `sunholo/content_library@0.1.0`.
- Existing modules, all verified in the [Verification log](#verification-log) (`V1`–`V12` re-checked, `V13`–`V59` new).
- Protocol: main serves up to minor **2.21** (`civicMinor`, `sim/protocol.ail:236`, attended Wave-10); open PR #532 (`mission/stapledon-iter158`) claims **2.22** (`workMinor`, that branch's `sim/protocol.ail:243`). Wave 16 claims **2.23** (V45–V47).

**Estimated:** ~2,500 LOC (code + tests across 5 ordered milestones `W16-1`..`W16-5`).
**Evidence:** the playtest premises (V1–V12) were measured during Mark's 2026-12-11 attended session; revision 2 re-checked them at `4a2a3afe` and added V13–V59, each with a file:line and the command used. What could not be measured offline is marked **UNMEASURED**.

---

## Game vision alignment

Scored with `.claude/skills/game-vision-designer/SKILL.md` against [vision/core-pillars.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md) and CLAUDE.md Gate 7.

| Pillar | Relevance | Score | Notes |
|---|---:|---:|---|
| **1. Choices Are Final** | ++ | +2 | Standing policies (First Contact, Information Transparency, Town School, Births/Reserves) entrench over proper ship-years once ratified. Reversing an entrenched charter or breaking it in orbit costs immediate, permanent Ship Trust and guild morale—no free toggle-scumming. |
| **2. The Game Doesn't Judge** | ++ | +2 | *Silent Witness*, *Open Lighthouse*, and *Sol-Shield Quarantine* each carry genuine dividends and severe blind spots depending on world regime and cohort mix; `MAP-Elites` guardrails verify no single doctrine dominates. |
| **3. Time Has Emotional Weight** | ++ | +2 | Live en-route Contact telemetry reflects actual relativistic cruise (`γ`, Doppler factor, `Earth +yr` lag, remaining ship years), while orbital replies arrive after the sim's own in-system light-lag (`appraiseAndReply`, `sim/contact_network.ail:613-614`) vs. centuries back to Sol. |
| **4. The Ship Is Home** | ++ | +2 | The 1,000-person Commons town ratifies a living social contract; breaking a 12-year First-Contact oath at an alien star shocks the guilds who raised their children under it and risks unauthorized broadcasts or defiance. |
| **5. Grounded Strangeness** | ++ | +2 | Unblocks real live `gemini-nano-banana-3` orbital and close-up codex illustrations (`D-7`/`D-8`) while enforcing strict `0.0 kg` light-only exchanges (`D-11`) with in-world decoded Lincos responses. |
| **6. We Are Not Built For This** | ++ | +2 | Generational petitions, Bridge Quarantine whistleblower crises, and orbital mercy temptations pit Founders' oaths against Ship-Native realities across multi-century legs. |
| **Hard sci-fi authenticity (spec)** | + | +1 | All light-lag, Doppler, and beam checks preserve `sunholo/relativity@0.14.1` and `sim/earth_link.ail` (`RS-26..37`); the round trip comes from the sim, never from GDScript (W16-3 removes `ui/contact_console.gd:1261`'s UI-side round trip). |
| **Net** | | **+13** | **Go.** Zero negative pillars; every decision ratified by Mark in the 2026-12-11 attended session. |

---

## Problem (Measured Root Causes from Mark's 2026-12-11 Playtest)

### P1. A newly saved Gemini key does not replace an env key, and live painting fails at five gates (`"Painting scene..."` hangs forever)
1. **Env var overrides the saved key (`V1`, `V13`–`V16`).** `ui/settings/ai_settings.gd:81-86` `key_source(p)` returns `"env"` whenever `GOOGLE_API_KEY`/`OPENROUTER_API_KEY` is set, before it looks at `user://ai_key_<p>`. The panel's `Replace` button (`ui/settings/ai_settings_panel.gd:349`) saves the new key to the file, but `masked_key` (`ai_settings.gd:170-181`) and the key check (`bridge/ai_key_check.gd:74,115`) keep reading the env key, so the masked tail does not change and the old key is tested again: Mark's "doesnt replace the old key and says its still rejected".
2. **A failed session never recovers (`V17`).** `AiSession.settings_changed()` (`bridge/ai_session.gd:70-74`) restarts the child once idle, but `AiBridge.service_down` (`bridge/ai_bridge.gd:112`, set at `:611`) and `failure_times` (`:122`) are never reset: `grep -n "service_down = false" bridge/ai_bridge.gd` finds nothing. After three failures in ten minutes (`FAIL_LIMIT`/`FAIL_WINDOW_MS`, `:47-48`), every later request is cancelled at `:170-171` even with a good new key.
3. **Vertex / `gcloud` ADC bleed risk (`V2`).** `bridge/ai_bridge.gd:78` (`LIVE_WRAP`) sets `GOOGLE_APPLICATION_CREDENTIALS=/nonexistent` but passes the real `HOME`, where `~/.config/gcloud` lives. `--ai-no-adc` is already passed on every live launch (`:274-279`); the fence adds defence in depth.
4. **Five gates block live painting (`V3`–`V6`, `V18`–`V24`):**
   - `sim/ai.ail` (`V3`): `keyError` (`:126-133`) needs `validEntityId` (`:107-110`, at most 32 chars) and, for `kind == "feed"`, `weekOk` (`:138-140`, 1–7 digits). `ui/orbital_visual_plate.gd:326` sends `"week": scene_stage` (e.g. `"arrival"`) and `:224` builds `"orbital_<slug>_<regime>"` (40 chars for `"orbital_vela_rim_beacon_29_technological"`): refused `ai_bad_key`. `ui/body_closeup_inspector.gd:908,954` uses `"closeup_" + current_slug`, unbounded.
   - `bridge/ai_relay.gd:168` (`V19`) calls `bridge.request(req)` and ignores its `false` return, so a request the bridge drops never gets an outcome.
   - `bridge/ai_bridge.gd:43-44,164-168` (`V4`): `PRIORITY`/`TIMEOUT_MS` lack `"feed"`, so `request()` logs `malformed request` and returns `false`.
   - `ai/provider.ail:57,141-143` (`V5`): the provider's `purposes()` lacks the purpose `"feed"` (which `sim/ai.ail:74` accepts), so `requestError` refuses every feed job. `"feed"` is already a **kind** in `ai/key.ail:24-25`.
   - `ai/reply.ail:155-162,208-213` (`V6`, `V22`) accepts only `image/png`; live `gemini-nano-banana-3` returns `image/jpeg` plus a `thoughtSignature` part. `ai/service.ail:160` uses `geminiImage` (`ai/adapters.ail:80`, `std/ai.callImageBase64`, fixed `1:1`), not the existing `geminiImageNet` (`ai/adapters.ail:98-99`), which honours `imageConfigForKind` (`ai/sprite_sheet.ail:85-89`). `okImage` hard-codes `ext: "png"`, `mime: "image/png"` (`ai/provider.ail:218-219`).
   - **Consequence measured in revision 2 (`V20`):** the Earth feed has the same two drops. `ui/earth_feed.gd:133` opens `relay.open("feed", "feed", …)`; since EL3b.6 (`6506e04b`, 2026-10-28) its live frames have been dropped at `AiBridge.request` and would be refused by `ai/provider.ail` too. Its library and painted-frame paths (`:139-145`) work; live painting of the Earth feed has never reached the provider.

### P2. No way to export laptop playtest logs, screenshot and game state via a hotkey (`V7`)
- `project.godot` (25 lines) does not enable `debug/file_logging/enable_file_logging`. A player testing the packaged macOS `--dev` app has no hotkey to send a screenshot, `godot.log`, recent sidecar/AI refusals and state JSON to the Studio. `demos/benchmark_upload.gd:47-56` shows the off-thread `gcloud storage cp` pattern, but it uploads to the **public** assets bucket (`const BUCKET:="stapledons-voyage-assets"`, `:4`; `allUsers` `objectViewer`, `infra/gcp/setup.sh:31-32`), so its bucket must not be copied (`V36`).

### P3. Deep-Space Contact hides state, traps dispatch cards, shows Earth orbit in transit, and a transmission in orbit does nothing visible (`V8`–`V10`, `V27`–`V34`)
1. **Stuck on `"Standing By in Earth Orbit"` in transit (`V8`):** `demos/ship_consoles.gd:611-614` opens `ContactConsole` without journey/clock telemetry; `set_orbital_target` (`ui/contact_console.gd:1028`) is called only on arrival (`ship_consoles.gd:1916-1918`).
2. **Hidden 5-pane drawer and occluded dispatch cards (`V9`):** `ui/contact_console.gd:131-172,656-657` (`Detailed 5-Pane Signal Console ▾`); `_sync_event_deck_visibility()` (`demos/ship_consoles.gd:1793`) leaves `VoyageEventCard` behind `ContactDeckPanel`.
3. **Silent transmit in orbit (`V10`, extended in revision 2 as `V27`–`V34`):** the full trace from the button to the sim is in [W16-3 §3](#3-orbital-reply-extend-the-existing-sim-path-no-gdscript-mirror). In short, the sim already computes a reply, a blueprint unlock and a network trust change (`appraiseAndReply`, `sim/contact_network.ail:599`; branch `sim/protocol_civic.ail:641-676`), but the forwarder throws the composed message away (`demos/ship_consoles.gd:1551-1552` sends a fixed `stance/share_map`), the reply never leaves the sim, nothing dispatches crew, and the same transmission sent twice compounds trust, links and philosophy shock.

### P4. Policies in `sim/town_governance.ail` have zero reversal cost, no First-Contact Charter, and no policy-driven event dilemmas (`V11`–`V12`)
- `setCurriculum` (`sim/town_governance.ail:574`) and `setBirthPolicy` (`:591`) flip at any time for free, with no entrenchment, no Ship Trust reversal cost, and no standing **First-Contact** or **Information Transparency** policy connecting Commons politics to orbital Contact actions or to `sim/voyage_events.ail` dilemmas (`PacingContext`, `:106`).

---

## Goals and non-goals

**Goals:**
1. **`W16-1`:** In the interactive app a key the player saves wins over an ambient env key; headless and automation runs keep env-first. A new key clears the failure latch. Vertex/ADC is fenced. A new image kind **`plate`** carries orbital and close-up paintings with its own validator, on `geminiImageNet` with `image/jpeg` and `image/png` both decoded; `portrait` and `avatar` stay on `geminiImage` unchanged; the Earth feed's `"feed"` kind stays exactly as it is (its unblock is a separate attended item, see W16-1 §4); `"Painting scene..."` always ends.
2. **`W16-2`:** Godot file logging plus an **F9** exporter that writes a local bundle, refuses to capture over the AI settings panel, runs a value-based secret guard over every bundle file, and uploads off-thread to the **private** dev bucket, with an honest success or failure toast.
3. **`W16-3`:** One phase-aware Contact workspace; parked dispatch cards; and an orbital reply driven by the **existing** sim contact path, extended where it is missing, with idempotent transmissions. No GDScript copy of sim decisions.
4. **`W16-4`:** First-Contact and Information-Transparency charters, entrenchment and reversal/breach costs in pure AILANG, all behind protocol **2.23** and a `charterRatified` flag that defaults to `false`; charter cards; 16+ policy dilemmas.
5. **`W16-5`:** Gate 7 policy self-play audit, the targeted gates on `main`, and the combined `--dev` build for Mark's review.

**Non-goals:**
- Changing any replay golden at protocol minor `<= 2.22` (AC11) or breaking `m4_playthrough_ship.gd` / `DisplayBinding` audits (new chrome is hidden while `_is_recording_display_audit()`, `demos/ship_consoles.gd:1394`, is true).
- Editing `ui/earth_feed.gd`: it is on the charter's Do-not-touch line (D-144, `design_docs/stapledon-mission.md:468`) and outside the Wave-16 file grant (`:544`). W16-1 is designed so the Earth feed needs no edit (V21).
- Resolving D-187 or editing the decision ledger (see [D-187 and the red AI gates](#d-187-and-the-red-ai-gates)).
- Logging or uploading any API key, token or environment value in an F9 bundle.
- Physical mass transfer across the Higgs wall (`D-11`: strictly `0.0 kg` light-only).

---

## Conflict surface

Every existing contract, test pin, golden, protocol minor and attended file each milestone touches, and what happens to it. "Kept" means byte-identical behaviour; "Changed" means the pin is edited in the same commit as the code, with the reason given.

### W16-1

| Existing item | Where | What happens |
|---|---|---|
| Env-first key order, pinned | `ui/settings/ai_settings.gd:9-12` (doc comment), `:81-86`; `tests/test_ai_settings.gd:110` ("keys: env var first"), `:119` ("the env var wins over the file") | **Changed, scoped.** Env still wins when `AiSettings.automation` is true, when Godot runs headless, or when `STAPLE_AI_KEY_PRECEDENCE=env`; otherwise a saved file wins. `:119` is kept as the headless case; a new interactive case and the stale-file case are added (AC1). Why env-first was pinned: [Key precedence](#1-key-precedence-file-wins-in-the-interactive-app-env-wins-headless). |
| AI.9 "as built" text | `design_docs/planned/r1/ai-service-foundation.md:492,723`; sprint `:786` | **Changed by the executor** (a one-line "superseded for the interactive app by R3-WAVE16 W16-1" note), not by this doc. |
| Automation never goes live | `ai_settings.gd:24-25,37,136-137`; `mk/ai.mk:514` (`ai-live-guard … env -u AI_LIVE -u GOOGLE_API_KEY -u OPENROUTER_API_KEY … --launch-default`) | **Kept.** Precedence never turns live on. |
| `service_down` latch, never reset | `bridge/ai_bridge.gd:112,122,170-171,212,598-620` | **Changed:** a key change through `AiSession.settings_changed()` calls a new `AiBridge.reset_failures()` (clears `service_down`, `failure_times`, `_next_launch_at`). `tests/test_ai_bridge.gd` latch checks (`ai-godot`, `mk/ai.mk:313`) stay; one reset case added. |
| `LIVE_WRAP` env allow-list | `bridge/ai_bridge.gd:78`; `tests/test_ai_bridge.gd:299-338` (allowed names `:315`); `tests/ai_bridge_mutants.sh:81` | **Changed:** `GOOGLE_GENAI_USE_VERTEXAI` and `CLOUDSDK_CONFIG` are added to the wrapper and to `:315`'s list; the mutant row at `:81` is unchanged (it targets the key-file read). |
| `PRIORITY` / `TIMEOUT_MS` | `bridge/ai_bridge.gd:43-44`; priority mutants in `tests/ai_bridge_mutants.sh` | **Changed (additive):** `"plate": 2`; `"plate": 120000`. Existing kinds' values kept; `feed` stays absent (round 2: the feed unblock is moved out of W16-1). |
| Relay ignores a dropped request | `bridge/ai_relay.gd:168` | **Changed:** `if not bridge.request(req): _cancel(r["req"], "provider_error")`. |
| AI kinds and purposes | `ai/key.ail:24-25,50-52`; `ai/provider.ail:57`; `sim/ai.ail:73-74,116-119` | **Changed (additive):** kind and purpose `plate` only. Provider purpose `feed` is NOT added in W16-1 (round 2). `ai/key_test.ail`, `sim/ai_test.ail` gain cases. |
| AI service hello golden | `tests/ai/results.{both,budget,gemini,none,textonly}.golden.ndjson` line 1 (`routes` object) | **Changed by hand edit, never re-recorded (round 2, V61).** Line 1 of `results.both` carries `gemini-2.5-flash-image` 3 times (the D-187 pins), so re-recording with `ai-stub-record` would write `gemini-nano-banana-3` over them and silently resolve D-187. W16-1 instead adds only the `plate` entry to each file's `routes` object by hand. AC2b: `git diff 4a2a3afe -- tests/ai/` contains no model-id change (no added or removed `gemini-2.5-flash-image` or `gemini-nano-banana-3`). |
| `imageConfigForKind` | `ai/sprite_sheet.ail:85-89` | **Changed (additive):** `plate` → `16:9`, `2K`, `OPAQUE`. `feed` stays `3:2` (the revision-1 text that said `16:9` for `feed` was wrong). |
| PNG-only reply, png ext | `ai/reply.ail:155-162,208-213`; `ai/provider.ail:218-219` | **Changed for kind `plate` only:** PNG or JPEG by magic bytes on the `plate` path; the blob's `ext`/`mime` follow the decoded type (`png`/`image/png` or `jpg`/`image/jpeg`). `portrait` and `avatar` keep the PNG-only parse, byte-for-byte. |
| Image transport | `ai/service.ail:160` → `ai/adapters.ail:80` (`callImageBase64`) | **Changed for kind `plate` only (round 2):** live `plate` jobs use `geminiImageNet` (`ai/adapters.ail:98-99`); `portrait` and `avatar` stay on `geminiImage` (fixed `1:1`), so their live transport is unchanged. The stub/adapter lane check `tests/ai/adapter.golden.txt:7` ("gemini image (std/ai.callImageBase64)", from `ai/adapter_lane.ail:64-69`) is untouched; a `geminiImageNet` loopback case for `plate` is added. `ai-adapter` is red at base (below). |
| Routing data | `data/ai/routing.json:15-17` (`feed` → `gemini-nano-banana-3`) | **Changed (additive):** a `plate` route reusing the existing image model entry, with no model-id or price change; `data/ai/prices.json:7` already prices it. `data/ai/routing.json` is outside the charter's Wave-16 file grant (`:544` lists only `data/ai/event_library.json`), so the PR names this one-entry change for Mark's dev-build review. |
| Earth feed cache keys and loader | `ui/earth_feed.gd:107,125-134,144,489`; `bridge/ai_cache.gd:20-22` (key = `kind/entity_id/emotion/variant`), `:56-58` (`blob_path` uses the entry's `ext`) | **Kept, file untouched (D-144), behaviour unchanged.** Keys stay `feed/<event>/-/<week>`, and its live requests stay dropped at `AiBridge.request` exactly as at `4a2a3afe` (W16-1 adds no `feed` entry anywhere). AC2 asserts the key dictionary for a fixture week is unchanged. |
| Orbital plate / close-up keys | `ui/orbital_visual_plate.gd:224,254,326-329`; `ui/body_closeup_inspector.gd:908,940-954,965` | **Changed:** kind `plate`, bounded hashed ids, stage-index variant. Old `feed/orbital_*` cache entries were never written (every request was refused), so nothing is orphaned. |
| `F9`/keys in the no-twitch test | `tests/test_no_twitch.gd:23` presses `KEY_F9` | Not W16-1; see W16-2. |
| `ai-godot`, `ai-stub`, `ai-adapter`, `ai-relay` | `mk/ai.mk:313,78,130,324` | **Red at base, measured (V60):** the failing check names at `4a2a3afe` are listed in [D-187](#d-187-and-the-red-ai-gates). Acceptance is "the set of failing check names on the branch is a subset of the base set, and every new W16-1 check passes" (AC2). |

### W16-2

| Existing item | Where | What happens |
|---|---|---|
| `project.godot` | 25 lines, no `[debug]` file-logging keys | **Changed (additive):** `file_logging/enable_file_logging=true`, `max_log_files=5`. |
| `F9` is pressed by the no-twitch test | `tests/test_no_twitch.gd:23` | **Kept:** the exporter is inert when `AiSettings.AUTOMATION_FLAGS` apply or Godot is headless, so the test's F9 press writes nothing and uploads nothing. AC4 asserts that. |
| Display audits | `_is_recording_display_audit()` `demos/ship_consoles.gd:1394`; `tests/display_audit.gd`; `display-audit-comms` (`mk/earth-link.mk:17`), `display-audit-crew` (`mk/m45.mk:180`) | **Kept:** the `F9` button is hidden while recording. |
| Benchmark uploader | `demos/benchmark_upload.gd:4,29-32,47-56` | **Kept, not reused for its bucket.** The exporter copies the gcloud discovery and Perl-alarm pattern only; the destination is the private dev bucket. |
| `LIVE_WRAP` `CLOUDSDK_CONFIG=/nonexistent` fence (W16-1) | `bridge/ai_bridge.gd:78` | **No conflict:** see [W16-2 §4](#4-upload-path-auth-and-the-w16-1-fence). |
| Secret guard | `tools/evidence_secret_guard.sh:6,8`; `tools/evidence_publish.sh:15-19`; `tools/test_evidence_secret_guard.sh` | **Kept;** mirrored in-app (the export excludes `tools/*`, `export_presets.cfg:10`) and run as-is on the Studio side. |

### W16-3

| Existing item | Where | What happens |
|---|---|---|
| Contact intent schema at 2.21 | `bridge/sim_bridge.gd:815-816,840` (`{"k":"civic_contact_action","host_id","action","arg"}`); `sim/protocol_civic.ail:85,297-307` | **Kept at 2.21; extended at 2.23** with an explicit `compose_send` action that requires `tx_id` and `payload_ids` (round 2), plus optional `speaker_id`, `hedged`. A 2.21 session decodes exactly as today, and the legacy `stance/share_map` command keeps its meaning. |
| 2.21 stdio session check | `mk/protocol-221.mk:5,18-45` pipes an inline `civic_contact_action … share_map` intent; `tests/test_protocol_221.gd` (`:61`) | **Kept byte-identical** (AC11). |
| Contact branch | `sim/protocol_civic.ail:599-678` (tech branch `:641-676`) | **Changed at >= 2.23 only:** payload from `payload_ids`, exchange record, dedupe, reply on the wire, dispatch. |
| Civic contact encoding | `encodeCivicContactJson`, `sim/protocol_civic.ail:959`; `contact.last_contact_outcome` `:987` | **Changed at >= 2.23 only:** adds `contact.exchanges`. |
| Protocol replay goldens | `tests/fixtures/protocol_2xx_*.expected.ndjson`, re-recorded by `Makefile:232-237` | **Kept:** every existing golden diffs to zero (AC11). |
| UI-side round trip and seeded reply | `ui/contact_console.gd:1261` (`0.001` or `2 × distance`), `:227-236` (hard-coded "received" entry) | **Removed:** the round trip and the reply come from the sim. |
| Unused signal | `transmission_sent` (`ui/contact_console.gd:1285`), connected nowhere | **Removed** or connected; the executor greps first. |
| Contact/UI tests | `tests/test_inner_outer_ui.gd:274`; `tests/test_town_crew_contact_ux.gd` (gate `mk/inner-outer-ui.mk:6`) | **Changed:** consume a recorded sim fixture (NEW `make contact-reply-fixture`). |
| Attended file `demos/ship_consoles.gd` | D-184 (`design_docs/stapledon-mission.md:322`) calls it attended | **Granted for Wave 16** by the tranche file grant (`:544`), which names it. W16-3 edits only `_forward_contact_action_to_sim` (`:1524-1577`), the Contact open path (`:611-614`) and `_sync_event_deck_visibility` (`:1793`). The M-key chart regression of D-184 (row 7br) is not W16's and is not touched. |

### W16-4

| Existing item | Where | What happens |
|---|---|---|
| `TownState`, `civic.town` | `sim/town_governance.ail:164-188`; `encodeTownStateJson` `:1293` | **Kept at <= 2.22;** charter fields exist and encode only at >= 2.23. |
| `setCurriculum`, `setBirthPolicy` | `sim/town_governance.ail:574,591` | **Kept** for sessions below 2.23 and while `charterRatified == false`; costs apply only after ratification. |
| `shiftTrustWorse`, `dissentWarningActive`, `UnauthorizedEvent` | `sim/town_governance.ail:362,176,154` | **Reused,** not duplicated. |
| Event library | `data/ai/event_library.json`; `sim/voyage_events.ail` (2,198 lines) | **Changed (additive):** 16+ dilemmas, conditioned on charter state, never offered below 2.23. |
| Protocol minor | `sim/protocol.ail:236` (2.21 civic, main); PR #532 `:243` (2.22 work) | **Claims 2.23** (`charterMinor`). |
| `civic_policy` intent | ABSENT at HEAD (`git grep civic_policy -- sim bridge` finds only this doc) | **NEW** intent at >= 2.23. |

### W16-5
`make publish-dev` (`Makefile:856`) overwrites the shared dev channel; the CLAUDE.md 2026-11-09 rule applies: build from `main` with all earlier delivered work merged.

---

## Design (by Sub-Milestone)

### Sub-milestone `W16-1`: Key precedence, failure-latch reset, Vertex fence, the `plate` kind with JPEG (the `feed` unblock moved out in round 2)

#### 1. Key precedence: file wins in the interactive app, env wins headless
**Why env-first was pinned (measured, V13–V16).** `git log -S'env var wins' -- tests/test_ai_settings.gd` points to `9de15779` (AI.9, 2026-10-03; `cf237db7` is a revert that re-applied the same lines). The commit message says "env-first keys" and nothing more. The plan it implements lists "Key sources, in order: the `GOOGLE_API_KEY` environment variable of the game process, or a key pasted into Settings" (`design_docs/planned/r1/ai-service-foundation.md:492`) and "each key from its env var first" (`ai-service-foundation-sprint.md:786`), and records it as built (`ai-service-foundation.md:723`). **No reason is given anywhere.** The comment that does say "env precedence" (`bridge/ai_bridge.gd:274-279`) is about a different order: gcloud ADC winning over `GOOGLE_API_KEY` inside the AILANG runtime, which `--ai-no-adc` fixes.

What env-first did protect, measured:
- **Automation never goes live regardless of key order:** `live_on()` is false for every `AUTOMATION_FLAGS` run (`ai_settings.gd:24-25,136-137`), no make target sets `AI_LIVE=1` (`grep -n "AI_LIVE=1" Makefile mk/*.mk` finds only refusal checks, `mk/ai.mk:119,139,141`), and `ai-live-guard` runs the launch path with the keys unset (`mk/ai.mk:514`).
- **Tests never read a real `user://` key:** `tests/test_ai_settings.gd` builds settings in a fresh dir (`fresh("keys")` then `settings_in(d)`, `:111-112`), and `tools/ai_panel_capture.gd:56` unsets the key env vars.
- **The one real effect:** a developer shell or the Studio rig with `GOOGLE_API_KEY` exported keeps using that key even when an old `user://ai_key_gemini` exists on the machine. That is the case to keep.

**Design.** `key_source(p)`:
- `"env"` first when any of: `automation` is true; `DisplayServer.get_name() == "headless"`; `OS.get_environment("STAPLE_AI_KEY_PRECEDENCE") == "env"`.
- Otherwise `"file"` first, then `"env"`, then `""`.
- New `has_env_key(p)`, `has_file_key(p)`. When both exist the panel shows `saved key · overrides env` (interactive) and `Remove` deletes the file and falls back to the env key, re-running `key_check()`.
- `ai_settings.gd:9-12`'s doc comment is updated to say this.

Tests (`tests/test_ai_settings.gd`, AC1): `:119` stays, run with headless precedence; a new interactive case (precedence forced to `"file"` through a test seam, since the suite itself runs headless) asserts file wins and `Remove` falls back; **stale-file case:** with a stale saved file holding `st-stale-0001` and `GOOGLE_API_KEY=st-env-gemini-91`, in headless mode and with `STAPLE_AI_KEY_PRECEDENCE=env`, `key_source("gemini") == "env"` and `key_files()["gemini"]` holds `st-env-gemini-91`, not the stale value.

#### 2. A new key clears the failure latch
`AiSession.settings_changed()` (`bridge/ai_session.gd:70-74`), when a key's fingerprint changed (`AiSettings.key_fingerprint`, `ai_settings.gd:184`), calls new `AiBridge.reset_failures()` (clears `service_down`, `failure_times`, `_next_launch_at`) and shuts down an idle or failed child. A queued request is never dropped by the reset.

#### 3. Vertex / ADC fence
`LIVE_WRAP` (`bridge/ai_bridge.gd:78`) adds `GOOGLE_GENAI_USE_VERTEXAI=false CLOUDSDK_CONFIG=/nonexistent` inside its `/usr/bin/env -i` environment. The fence exists only in the AI child's environment (see W16-2 §4).

#### 4. Image kind: a new kind `plate` (option a), not the week overload
**Measured reasons (V18–V21, V23):**
- The provider builds a `feed` job's prompt with `feedPrompt` (`ai/provider.ail`, added in `6506e04b`), whose style text says "this picture shows only home's own life on Earth, never the ship … No starship and nothing about a space voyage" (`ai/prompt.ail:189-195`). An orbital plate sent as `feed` would be painted as Earth news.
- `feed`'s variant is defined as the Earth week (`ai/key.ail` comment added in `6506e04b`; `sim/ai.ail:138-140`), and `imageConfigForKind("feed")` is `3:2` `2K` (`ai/sprite_sheet.ail:86`); plates are `16:9` stages.
- `EarthFeed` lists every `feed` entry of an entity (`ui/earth_feed.gd:144`, `AiCache.entries_for` `bridge/ai_cache.gd:67-75`); a separate kind keeps plates out of that namespace by construction rather than by an id prefix.
- Adding a kind is a known, bounded change: EL3b.6 did it for `feed` across the same files (`git show --stat 6506e04b`).

**Contract for `plate`:**
- `ai/key.ail`: `aiKinds()` and `isMedia` add `plate`; `variantOk` requires `isDecimal(variant)` (as for `feed`).
- `sim/ai.ail`: `aiKinds()`/`aiPurposes()` add `plate`; `kindError` pairs kind `plate` with purpose `plate` (as `feed` is paired, `:117`); new `plateOk(o)` in `keyError`: context `stage` is one of the six `VALID_STAGES` (`ui/orbital_visual_plate.gd:20-27`: `arrival`, `biosphere_scan`, `lincos_decoded`, `silent_witness`, `sky_primer`, `first_exchange`), the key's `variant` equals that stage's index as a decimal string `"0"`..`"5"`, and `entityId` matches `^(orb|cls)_[a-z0-9_]{1,18}_[0-9a-f]{8}$` (at most 31 chars).
- Entity id: `"orb_" + slugify(slug).substr(0, 18).rstrip("_") + "_" + sha256("<slug>|<regime>").substr(0, 8)`; close-up `"cls_" + … + sha256("<slug>").substr(0, 8)`. A test runs it over every star name in the 3,000 ly catalogue and asserts `validEntityId` and no collisions.
- `ai/provider.ail`: `purposes()` adds `plate` only; a `platePrompt` built from the stage, regime and star (new, in `ai/prompt.ail`); `PRIORITY`/`TIMEOUT_MS` add `plate` only; `data/ai/routing.json` adds `plate` (reusing the existing image model entry); `imageConfigForKind("plate")` = `16:9`, `2K`, `OPAQUE`.

**Earth feed (round 2: moved out of W16-1).** Once `plate` exists, unblocking `feed` is not needed for anything Mark asked for, and it would switch on live spend on a D-144 Do-not-touch surface that has never reached the provider, while `ai_relay.gd:168` changes what that surface receives on a dropped request (`ai_cancel` with `provider_error`) without a measured trace of how `ui/earth_feed.gd` handles it. So W16-1 adds no `feed` entry to `AiBridge.PRIORITY`/`TIMEOUT_MS` or to the provider's `purposes()`, and the Earth feed's behaviour is byte-identical to `4a2a3afe` (its live requests stay dropped at the bridge, so the relay's new cancel never reaches it with a real request). The feed unblock is filed as a **separately attended item** (new charter backlog row): it needs a row tracing how `ui/earth_feed.gd` handles `ai_cancel`/`provider_error`, and Mark's call on live Earth-feed spend. Its keys stay `feed/<event>/-/<week>` (`ui/earth_feed.gd:126`), `ui/earth_feed.gd` is not edited (D-144), and AC2 asserts the feed's key dictionary for a fixture week is byte-identical to `4a2a3afe`.

#### 5. JPEG and PNG
- `ai/reply.ail`: pure `jpegSize(b)` (SOF0–SOF2 `FF C0..C2`, height at +5..+6, width at +7..+8) beside `pngSize`; a `plate`-path parse accepts `image/png` or `image/jpeg` and skips `thoughtSignature` parts; the decoded type is checked by magic bytes, not by the declared MIME alone. The existing PNG-only parse used by `portrait`/`avatar` is unchanged.
- `ai/provider.ail:218-219` `okImage`: for `plate`, `ext`/`mime` follow the decoded type. `portrait`/`avatar` results are byte-identical to today.
- `ai/service.ail:160`: live `plate` jobs use `geminiImageNet(j, k.gemini, [])`; live `portrait` and `avatar` stay on `geminiImage` (round 2: limits the transport change to the new kind, so the red `ai-*` gates are not the only guard on a change to working kinds).
- Godot loads blobs with `Image.load_from_file(blob_path)` (`ui/orbital_visual_plate.gd:441,450`; `ui/earth_feed.gd:489`), which chooses the loader by the blob's extension, so no Godot magic-byte loader is needed. `_ingest_ai_blob` still saves a `.png` copy in `user://orbital_illustrations/`.

#### 6. One timeout, late results, no hang
- **One constant:** `AiBridge.TIMEOUT_MS["plate"] = 120000`. `OrbitalVisualPlate` and `BodyCloseUpInspector` read that constant for their backstop deadline (counted from `relay.open`); there is no separate 45 s value.
- **Outcomes end the wait:** the plate listens to the relay's outcomes for its `req` (`ai_fallback`, `ai_cancel`, `timeout`, `service_down`, `offline`, `no_key`; recorded in `relay.seen`, `bridge/ai_relay.gd:38,127`) and to `relay.open(...) == false`. Each returns the plate to the procedural image with a `Retry AI paint` badge and a tooltip with the reason. With `ai_relay.gd:168` now cancelling a dropped request, every accepted request ends in an outcome.
- **Late result:** a result that arrives after the backstop is written to the AI cache by the service as usual (`WriteBlob`, `ai/provider.ail:201`) but does **not** repaint the plate. The plate repaints only when the player presses `Retry AI paint`, which looks in the cache first and asks again only on a miss.

### Sub-milestone `W16-2`: `F9` Laptop → Studio Playtest Snapshot & Log Exporter

#### 1. Persistent file logging (`project.godot`)
`debug/file_logging/enable_file_logging=true`, `debug/file_logging/max_log_files=5`, so `user://logs/godot.log` exists on packaged builds.

#### 2. Redacted ring buffers (`bridge/sim_bridge.gd`, `bridge/ai_relay.gd`)
A bounded ring (last 100) of outbound intent kinds, inbound refusal/event summaries and AI request outcomes and error codes. It stores codes and ids only, never key text, env values or prompt bodies.

#### 3. `PlaytestExporter` (`ui/playtest_exporter.gd` + `.uid`, wired in `demos/ship_consoles.gd`)
- **Trigger:** `F9` in strategy play, and a compact `📤 F9` button in the top chrome, hidden while `_is_recording_display_audit()`.
- **Inert in automation:** when any `AiSettings.AUTOMATION_FLAGS` flag is set or Godot is headless, `F9` does nothing (so `tests/test_no_twitch.gd:23` stays clean).
- **Refuses over the AI settings panel:** if the `AiSettingsPanel` is visible, F9 writes nothing and shows `Close AI settings to export a playtest log`. The screenshot never contains the key card, even masked.
- **Bundle** `user://playtest_exports/<UTC-stamp>-<shortid>/`: `screenshot.png`, `state.json` (build version, OS summary, active station, clock, journey/orbit, Contact state, charter state, event deck, `AiSession` key-free status and recent outcome codes), `sim_trace.ndjson` (the ring), `godot_tail.log` (last 64 KB).
- **Scrub, then guard, over every file:**
  1. Regex scrub of `godot_tail.log`, `sim_trace.ndjson` and `state.json`: `AIza[0-9A-Za-z_-]+`, `AQ\.[0-9A-Za-z._-]+`, `sk-[0-9A-Za-z_-]+`, `Bearer\s+\S+`, `x-goog-api-key\S*`.
  2. **Value-based guard** over all four files including `screenshot.png`'s bytes: new `PlaytestSecretGuard`, a GDScript mirror of `tools/evidence_secret_guard.sh` (`NAME_FILTER='TOKEN|KEY|SECRET|PASSWD|PASSWORD|_PAT|AUTH|CREDENTIAL'`, `:8`; `MIN_LEN=8`, `:6`). Candidate values: every env var whose name matches, plus the contents of `user://ai_key_gemini`, `user://ai_key_openrouter` and any session key file. A hit blocks the upload. The mirror is needed because the shell guard is not in the export (`export_presets.cfg:10` excludes `tools/*`). **Parity:** `tests/test_playtest_exporter.gd` runs `tools/evidence_secret_guard.sh` (via `OS.execute`, harness only) and `PlaytestSecretGuard` over the same planted bundles and asserts the same verdict on each.
- **Toast (3 s, non-blocking), honest:**
  - upload rc 0: `✓ Playtest log uploaded: <id>`;
  - upload failed or timed out: `⚠ Upload failed (<reason>), saved locally: user://playtest_exports/<id>`; reason is one of `no gcloud`, `not signed in`, `permission denied`, `timeout`, `local error` (failed pointer write or thread start), `exit <rc>`;
  - guard hit: `⚠ Upload blocked (secret value found), saved locally: user://playtest_exports/<id>`.
  A success tick is shown only on rc 0.
- **Studio side:** NEW `tools/pull_playtest_log.sh` and `make pull-playtest-log` fetch `playtest-logs/latest.json` and its bundle into `.godot/tmp/playtest-latest/` and run `tools/evidence_secret_guard.sh` over it before anything else reads it.

#### 4. Upload path, auth and the W16-1 fence
- **Destination:** `gs://stapledons-voyage-dev-builds/playtest-logs/` only. The infra record creates that bucket with uniform access and **public access prevention enforced** (`infra/gcp/setup.sh:48-51`) and a lifecycle rule (`:53`). The live bucket policy is **UNMEASURED** (this revision may not run gcloud); AC4b is a read-only check the executor runs with gcloud before the first real upload.
- **Laptop auth:** the same gcloud CLI and login the review installer already needs (`tools/install_review_build.sh:5,21-22`: "needs gcloud auth"; it reads `gs://$DEV_BUCKET/macos/latest.json`). That proves read access only. **Write access for Mark's account to `playtest-logs/` is UNMEASURED**; if it is missing the toast says `permission denied`, the bundle stays local, and Mark can send the folder by hand.
- **The fence does not reach the exporter.** W16-1's `CLOUDSDK_CONFIG=/nonexistent` is set inside `LIVE_WRAP`'s `/usr/bin/env -i` (`bridge/ai_bridge.gd:78`): it exists only in the AI child's environment. The exporter runs `gcloud storage cp` in a separate process from a worker `Thread`, through `/usr/bin/perl -e 'alarm 60; exec …' /usr/bin/env PATH=… gcloud …` as `demos/benchmark_upload.gd:53-56` does, which inherits Godot's own environment with the default gcloud config. AC4 asserts both: `LIVE_WRAP` contains `CLOUDSDK_CONFIG=/nonexistent`, and the exporter's argv and environment do not.

### Sub-milestone `W16-3`: Unhidden Deep-Space Contact Workspace, Live Transit Sync & Orbital Reply

#### 1. Three-phase live sync (`demos/ship_consoles.gd`, `ui/contact_console.gd`)
`PHASE_SOL_STANDBY`, `PHASE_EN_ROUTE` (destination, distance, `γ`, Doppler, `Earth +yr`, Sol beam status, all read from sim output: `demo.sky_world`, `demo.journey_map`, `last_chart_handoff`, `_civic_sim()`), `PHASE_ORBITAL_CONTACT`. Synced when Contact opens (`ship_consoles.gd:611-614`) and on live ticks while it is open.

#### 2. One workspace, parked modals
- Remove `details_toggle_button` (`ui/contact_console.gd:132,656-657`) and the hidden sub-panes. Before arrival: the First-Contact Charter card (W16-4 fills it), the signal and pre-decode desk, the Sol disclosure and known-worlds ledger. In orbit: the `16:9` `OrbitalVisualPlate` with `Examine World Up Close`, and a three-step deck (scan/decode → compose `0.0 kg` exchange → reply and chronicle). Every number on a card is a sim-bound value (D-21).
- While any full station overlay is open, `_sync_event_deck_visibility()` (`ship_consoles.gd:1793`) collapses floating `VoyageEventCard`s into the `Dispatches (N)` ticker pill and restores them on close.
- Layout acceptance is Mark's, on the W16-5 dev build (merge rule 4).

#### 3. Orbital reply: extend the existing sim path, no GDScript mirror
**Trace at `4a2a3afe` of one orbital transmission (V27–V34):**
1. `ContactConsole.send_composed_transmission()` (`ui/contact_console.gd:1237`) builds `entry` (`:1262-1272`: `kind`, `speaker`, `speaker_id`, `payload`, `payload_ids`, `ship_year`, `galaxy_year_sent`, `galaxy_year_reply`, `hedged`), computes a round trip in the UI (`:1261`), logs it locally (`add_exchange_entry`, `:1273,1317-1319`) and emits `transmission_sent` (`:1285`, connected nowhere) and `contact_action {"kind":"compose_send","entry":entry}` (`:1286`).
2. `demos/ship_consoles.gd:1577` connects `contact_action` to `_forward_contact_action_to_sim` (`:1524`). For `compose_send` it calls `sb.civic_contact_action(host, "stance", "share_map")` (`:1551-1552`). **The entry is dropped here.**
3. `bridge/sim_bridge.gd:840` sends `{"k":"civic_contact_action","host_id":…,"action":"stance","arg":"share_map"}` (`:815-816`).
4. `sim/protocol.ail:1322-1326` (`resolveIntentsAt`, minor >= `civicMinor()`) → `decodeCivicIntent` → `ICivicContactAction` (`sim/protocol_civic.ail:85,297-307`) → `withCivicStep` (`protocol.ail:1360`) → `stepCivicWithIntents` (`protocol_civic.ail:760`) → `applyCivicIntentsLoop` (`:700`) → `applyOneCivicIntent`, tech branch `:641-676`.
5. That branch already calls `seedAlienValueProfile` (`sim/contact_network.ail:292`), builds a `PayStarMap` payload (`protocol_civic.ail:658`), **`appraiseAndReply`** (`contact_network.ail:599`; light lag `0.0002` yr in-system, else `2 × distance`, `:613-614`), `registerTechContact` (network trust, `:889`), `seedStarMapIntroduction` (`:937`), and `discoverBlueprint(reply.unlockedBlueprintId)` (`sim/blueprints.ail:395`). It sets `lastContactOutcome` and adds `0.03` (`0.12` if hostile) to `alienPhilosophyShock` (`protocol_civic.ail:672-675`).
6. Output: the `civic` section when its bytes changed (`protocol_civic.ail:892-896`, `protocol.ail:1367-1371`): `contact.last_contact_outcome` (`:987`), `known_hosts[].trust`, `town.blueprints.discovered`. The `ContactReply` (reply arrival year, blueprint id, trust delta) never leaves the sim, and Godot never reads `last_contact_outcome` (`ship_consoles.gd:2704,2741` only count `known_hosts`).
7. **Duplicates today:** no dedupe. A second identical intent re-adds `trustDelta` (`contact_network.ail:907-913`), re-increments outcome counters (`:917-920`), appends another link (`:950-965`) and adds philosophy shock again. Only the blueprint is safe (`appendUnique`, `blueprints.ail:376,395`). The only explicit guard in the civic path is for events (`civic:event_already_resolved`, `protocol_civic.ail:685`).

**Existing functions, and whether each is reused:**

| Function | Where | Reused? |
|---|---|---|
| `appraiseAndReply` → `ContactReply` | `sim/contact_network.ail:599` (type ends ~`:559`) | **Yes**, the reply resolver. No new `resolveOrbitalReply`. |
| `seedAlienValueProfile`, `observeAlienValues`, `initialDecoding`, `advanceDecoding` | `:292`, `:493`, `:431`, `:442` | Yes, unchanged. |
| `contactOutcomeName` | `:541` | Yes; the reply text is chosen from authored, in-world templates keyed by outcome name (D-67/D-68). |
| `alienBlueprints`, `pickAlienBlueprint` | `:563`, `:570` | Yes, the reward. |
| `biosphereBlueprints`, `studyBiosphere`, `excavateRemnant` | `:313`, `:321`, `:725` | Yes, for biosphere/remnant hosts (non-tech branches of `:599-678`). |
| `discoverBlueprint`, `blueprintById`, `screenUnlocksOf` | `sim/blueprints.ail:395,305,460` | Yes. |
| `registerTechContact`, `upsertNode` | `contact_network.ail:889,842` | Yes; made idempotent by the dedupe below. |
| `replyT`, `sendPlan`, `beamFrom` | `sim/earth_link.ail:90,78,87` | No: they model Earth messages, not alien contact. |
| `beamToSol`, `deliverSolTransmissions`, `queueSolBeamInNetwork`, `advanceGalacticNetwork` | `contact_network.ail:193,259,848,1067` | `Beam Discovery Back to Earth` reuses `queueSolBeamInNetwork`. |
| `sim/data/offers.ail` (`offerRow`, `allOfferRows`) | `:35,:79` | No: planet resource offers, unrelated to contact (revision 1 was wrong to cite it). |

**First missing step and its owner:** the forwarder and the intent schema. `demos/ship_consoles.gd:1551-1552` replaces the composed transmission with a fixed `stance/share_map`, and the 2.21 intent (`sim_bridge.gd:815-816`, `protocol_civic.ail:85,297`) has no field to carry it, so the sim cannot answer what was composed and has nothing to dedupe on. **Extensions, each in its owner, all at minor >= 2.23 (`charterMinor`):**
1. `bridge/sim_bridge.gd`: `civic_contact_action` gains, at 2.23, an explicit action `compose_send` carrying `tx_id` and `payload_ids` (both required) plus optional `speaker_id`, `hedged`. `tx_id` = `"tx" + str(transmission_seq)`, where `transmission_seq` is a counter the **sim** emits in `civic.contact` (so it is replayable and never wall-clock).
2. `demos/ship_consoles.gd:1551`: sends `compose_send` with those fields from `entry` instead of the fixed `stance/share_map`.
3. `sim/protocol_civic.ail`: decodes them (`:297-307`). **Round 2 (astra, fable):** in the existing civic intent handler, a 2.23 `compose_send` is checked BEFORE appraisal or any state change: a missing or empty `tx_id` is refused with `civic:transmission_missing_tx_id`; a missing, empty or unknown `payload_ids` selection is refused with a typed refusal (`civic:transmission_missing_payload`) — neither falls back to `PayStarMap`. `PayStarMap` is reserved for an explicitly selected map payload id or the existing legacy `stance/share_map` command. The branch builds the payload from `payload_ids`. `CivicSession` (`:90-109`) gains `exchanges: [ExchangeRecord]` (`txId`, `hostId`, `outcome`, `blueprintId`, `trustDelta`, `sentGalaxyYr`, `replyArriveGalaxyYr`) and `transmissionSeq`. **Dedupe:** a `tx_id` already in `exchanges` is refused with `civic:transmission_already_resolved` (the `:685` pattern) and changes nothing.
4. `encodeCivicContactJson` (`:959`): emits `transmission_seq` and the last 8 `exchanges`. The reply becomes visible when the sim clock passes `replyArriveGalaxyYr`; the UI shows the sim's arrival time, never its own (`:1261` removed).
5. **Crew dispatch (round 2, V63):** `sim/voyage_events.ail` has no enqueue function of its own; it builds and encodes events (`resolveEventChoice` `:1797`, `eventToJson` `:1845`, `encodeEventJson` `:1868`). The sim builds one `first_contact_reply` `VoyageEvent` per new exchange record and emits it encoded with `encodeEventJson` in the 2.23 `civic.contact` output; Godot enqueues it with `VoyageEventDeck.push_event_json` (`ui/voyage_event_deck.gd:1032`, which calls `push_event_dict` `:1047`), once per exchange record id, so dedupe covers it. "One dispatch" in AC6b means one `push_event_json` call for that record.
6. **Town trust:** W16-3 adds none (contact today changes network trust only). W16-4's charter check adds the Kept/Breach town trust delta, once per exchange.

**UI tests consume recorded sim output.** NEW `make contact-reply-fixture` runs NEW `tools/contact_reply_fixture.gd` (modelled on `tools/crossing_review_fixture.gd:17` and `make crossing-review-fixtures`, `Makefile:294-296`) against the real sim at 2.23 and writes `tests/fixtures/contact_reply/*.ndjson`. `ContactConsole` renders only what that output says; its standalone tests load the fixture. There is no GDScript copy of `appraiseAndReply` or of any trust or reward rule.

**Idempotency test (AC6b):** a headless bridge test (NEW `tests/test_contact_reply_bridge.gd`) starts the real sim at 2.23, sends the same `civic_contact_action` with the same `tx_id` twice through `SimBridge`, and asserts: one `contact.exchanges` record; one blueprint in `town.blueprints.discovered` from it; the host's network trust changed once (equal to the record's `trustDelta`); one `first_contact_reply` dispatch; and a `civic:transmission_already_resolved` refusal for the second. **Omitted-payload case (round 2, astra):** the same test sends a 2.23 `compose_send` with `payload_ids` omitted, and another with `tx_id` omitted, and asserts for each a typed refusal (`civic:transmission_missing_payload`, `civic:transmission_missing_tx_id`), unchanged trust, and zero exchanges, rewards or dispatches. The Transmit button is also disabled after a send, but correctness does not rely on it.

### Sub-milestone `W16-4`: Ship Policy Charters, Entrenchment, Reversal / Breach Costs & Policy Event Dilemmas

#### 1. Gating: protocol 2.23 and `charterRatified`
- `sim/protocol.ail`: `charterMinor() = 23`, with a comment that 2.22 is PR #532's `workMinor`. If #532 has merged when W16-3 starts (W16-3 is the first to need the minor), define `charterMinor() = workMinor() + 1`; if not, define it as `civicMinor() + 2` with the reservation comment, and `protocol_test.ail` asserts `charterMinor() == 23` either way. `helloFor` answers 2.23 to a client asking for >= 23.
- Every charter field, dividend, cost, event condition and encoding exists only for a session at >= 2.23. Within such a session, `TownState.charterRatified` defaults to **`false`**: until the player ratifies, no entrenchment grows, no dividend or cost applies, and the charter events are not offered. A replay at <= 2.22 cannot reach any of it.

#### 2. Policies and one pinned default
- `FirstContactPolicy = FcSilentWitness | FcOpenLighthouse | FcSolQuarantine`, default **`FcSilentWitness`** (provisional until ratified). Why that one: with ratification off it changes nothing, and it is the most restrained doctrine, so a player who never opens the charter is not committed to broadcasting.
- `InfoTransparencyPolicy = InfoOpenCommons | InfoBridgeQuarantine`, default `InfoOpenCommons`.
- `PolicyEntrenchment`: per-axis `[0.0, 1.0]`, set to `0.15` at the first ratification of that axis, growing `+0.10` per proper ship-year to `1.0`; `transitionFrictionYears: int`.
- The first ratification of each axis is free.

#### 3. Trade-offs (Gate 7, no dominant policy)
*Commitment dividends (scale with entrenchment):*
- `FcSilentWitness`: `+12%` cohort trust stability, `0%` external perturbation; forbids sky-primers, approach hails and unsolicited transmissions.
- `FcOpenLighthouse`: `+25%` Lincos handshake and carrier lock speed, `+10%` Linguists/Navigators morale; more perturbation risk and `+0.06` annual anxiety for Engineers/Preservers.
- `FcSolQuarantine`: `+15%` Founders/Engineers trust and signal discipline; forbids `star_map`, `earth_threat_warning`, `relay_sol_aid` payloads to unknown worlds.
- `InfoOpenCommons`: `+0.05/yr` trust healing, no censorship grievance; full `alienPhilosophyShock`.
- `InfoBridgeQuarantine`: `0.40×` philosophy shock and high-γ panic; `+0.08/yr` skepticism drift and higher Tier-1/Tier-2 leak risk.

*Reversal cost (`previewPolicyReversal` / `enactCharterPolicy`):* reversing a ratified axis at entrenchment E shifts town `TrustBuckets` worse by `round(4% + 18% × E)` (`shiftTrustWorse`, `sim/town_governance.ail:362`), the champion guild's `MoodBuckets` (`:83`) worse by `round(6% + 20% × E)`, sets `transitionFrictionYears = ceil(3 × E)`, and resets that axis to `0.15`. Cohort headcounts are conserved exactly.

*Breach cost (`applyCharterContactCheck`, called from the W16-3 exchange path):* a contact action the ratified doctrine forbids, without amending first, applies `1.8×` the reversal trust hit (capped at `30%`), raises `dissentWarningActive` (`:176`) and Tier-2 rogue-broadcast odds, and records an `UnauthorizedEvent` (`:154`). Keeping a charter at E >= 0.50 when choosing the restrained option gives `+6%` (Charter Kept). Once per exchange record.

#### 4. Protocol and UI
- `encodeTownStateJson` (`:1293`) adds `charter_ratified`, `first_contact_policy`, `info_transparency_policy`, `entrenchment`, `reversal_previews` at >= 2.23 only. NEW `civic_policy` intent (`charter`, `contact_policy`, `transparency` sub-intents) at >= 2.23.
- `TownCouncilPanel` and `ContactConsole`: doctrine, years held, entrenchment bar, active dividend, and `▼ Reversal Cost: −X% Ship Trust · −Y% <Guild> Mood` on every non-active option before the click (D-21), plus `✓ Honors Charter` / `⚠ Breaches Charter` on orbital protocols. Numbers are sim-bound. Accepted visually by Mark on the W16-5 build.

#### 5. 16+ policy dilemmas
In `sim/voyage_events.ail` and `data/ai/event_library.json`, conditioned on charter state (`PacingContext`, `sim/voyage_events.ail:106`): *Founders vs. Ship-Native Charter Petitions*, *Bridge Quarantine Whistleblower Stand-Off*, *Silent Witness Mercy Temptation at a Dying Biosphere*, *Sol-Quarantine Mutiny Threat*, *Curriculum Reform Backlash*, *First-Contact Oath Ratification*, and others. Strict-VM validated, D-21 stakes bound, D-67/D-68 clean.

### Sub-milestone `W16-5`: Gate 7 Policy Self-Play Audit and the combined `--dev` build
- Extend pure-AILANG self-play (`sim/inner_outer_illumination_test.ail`, `sim/town_governance_test.ail`) to check: entrenchment monotonic growth and exact headcount conservation across reversals and breaches; non-dominance across >= 3 archetypes (*Steward Witness*, *Open Emissary*, *Quarantine Pragmatist*); zero D-67/D-68 leaks in new templates and replies.
- Run the targeted gates (AC10) and publish the combined macOS `--dev` build (`make publish-dev AILANG=runtime/bin/ailang`) from `main` with all earlier delivered work merged (CLAUDE.md 2026-11-09). Then ask Mark for the visual OK on W16-2's toast, W16-3's workspace and W16-4's cards.

---

## D-187 and the red AI gates

The controller brief for this iteration states that charter row D-187 is OPEN and that main's nightly has `ai-stub`, `ai-adapter`, `ai-godot` and `ai-relay` red because `data/ai/*.json` name `gemini-nano-banana-3` while tests still pin `gemini-2.5-flash-image` (backlog row 7bv).
- **Measured at `4a2a3afe`:** the pin mismatch is real. `data/ai/models.json:7`, `data/ai/routing.json:10,13,16` and `data/ai/prices.json:7` name `gemini-nano-banana-3`; `gemini-2.5-flash-image` is still pinned in `tests/ai/adapter.golden.txt` (1), `tests/ai/results.both.golden.ndjson` (4), `results.budget` (2), `results.gemini` (4), `tests/ai_bridge_mutants.sh` (1), `tests/test_ai_bridge.gd` (3), `tests/test_ai_relay.gd` (1) (`git grep -c`), and `bridge/ai_bridge.gd:283` uses it as the fallback.
- **Not found at `4a2a3afe`:** the ledger rows end at D-184 (`design_docs/stapledon-mission.md:322`) and `git grep -n -E "D-187|7bv"` finds nothing. They live on the loop's record branch (PR #532, `mission/stapledon-iter158`, iteration 163).
- **Measured at `4a2a3afe` (V60, controller, pinned rc.5 and Godot 4.7.2, `make <t> AILANG=runtime/bin/ailang` in a fresh clone), failing checks by name:**
  - `ai-stub`: `ai-stub both: stdout differs from tests/ai/results.both.golden.ndjson` (`differ: char 342, line 1`, the hello line's `routes`).
  - `ai-adapter`: `ai-adapter: lane output differs from tests/ai/adapter.golden.txt` (`char 817, line 7`).
  - `ai-godot` (87 passed, 2 failures): `["gemini", "openrouter"]: --ai gemini-2.5-flash-image --ai-key-file /k/g.key` and `["gemini"]: --ai gemini-2.5-flash-image --ai-key-file /k/g.key`.
  - `ai-relay` (59 passed, 4 failures): `both keys read (the refusal is AI_LIVE, not a key): --ai bound to the image model`, `OPENROUTER_API_KEY read from its file: --ai bound to the image model`, `gemini only: GOOGLE_API_KEY read from its file: --ai bound to the image model`, `an OpenRouter route with its key env var empty refuses: --ai bound to the image model`.
  These match main's nightly on `ea98e78c` (charter row 7bv).
- **What W16-1 does:** these four targets are red at base. W16-1's acceptance for them (AC2, round 2) is: **the set of failing check names on the branch is a subset of the base set above, and every new W16-1 check passes.** A count comparison is not used, because a new regression could hide behind a base failure that goes away. Because the `ai-stub` base failure is a whole-file diff, the branch's `both.norm.out` is additionally diffed against the base output and may differ only in the added `plate` route (AC2b). Updating the model-id pins is **D-187's decision, not W16-1's**; W16-1 does not edit those pins and never runs `ai-stub-record` or `ai-adapter-record` (V61).
- **Evidence bearing on D-187 (not a resolution):** V6's attended live probe found `models/gemini-nano-banana-3` among the 70 models the key lists, and a `generateContent` call returning HTTP 200 with `image/jpeg`.

---

## Acceptance criteria

Every row is a command. `G` = `AILANG_BIN=runtime/bin/ailang godot --headless --path . --script`.

| ID | Criterion | Command |
|---|---|---|
| **AC1** | Headless/automation/`STAPLE_AI_KEY_PRECEDENCE=env`: env wins (`:119` kept); interactive: saved file wins, `Remove` falls back to env; stale-file case keeps the env key; a key change clears `service_down`/`failure_times` and restarts an idle child; `LIVE_WRAP` has `GOOGLE_GENAI_USE_VERTEXAI=false` and `CLOUDSDK_CONFIG=/nonexistent`. | `G tests/test_ai_settings.gd` (panel cases added there; `tests/test_ai_settings_panel.gd` does not exist at HEAD, V59) & `make ai-live-guard AILANG=runtime/bin/ailang` |
| **AC2** | `plate` kind/purpose with its validator (stage enum, variant = stage index, bounded hashed id) in `ai/key.ail`, `sim/ai.ail`, `ai/provider.ail`, `AiBridge`; no `feed` entry added; JPEG and PNG decode on the `plate` path with strict-VM parity; `portrait`/`avatar` unchanged; Earth feed key dictionary for a fixture week identical to `4a2a3afe`; for `ai-godot`/`ai-stub`/`ai-adapter`/`ai-relay`, **the set of failing check names on the branch is a subset of the base set (V60), and every new W16-1 check passes** (D-187). | `make strict-ai ai-test earth-feed-test AILANG=runtime/bin/ailang` & `make ai-godot ai-stub ai-adapter ai-relay AILANG=runtime/bin/ailang` (failing names on base and branch recorded and compared as sets) |
| **AC2b** | No model-id change in the AI goldens or tests: the hello goldens gain only the `plate` route by hand edit. | `git diff 4a2a3afe -- tests/ai/ tests/test_ai_bridge.gd tests/test_ai_relay.gd tests/ai_bridge_mutants.sh \| grep -E '^[+-][^+-].*(gemini-2\.5-flash-image\|gemini-nano-banana-3)'` prints nothing |
| **AC3** | Plate and close-up emit `plate` keys valid for every catalogue star; JPEG and PNG blobs load; every refusal, cancel, drop or backstop at `AiBridge.TIMEOUT_MS["plate"]` clears `Painting scene...`; a late result is cached and does not repaint until `Retry AI paint`. | `make kerr-exoplanet-arrival-test AILANG=runtime/bin/ailang` & `G tests/test_inner_outer_ui.gd` |
| **AC4** | File logging on; F9 writes the bundle; inert in automation/headless (no-twitch F9 writes nothing); refused while the AI settings panel is visible; regex scrub plus `PlaytestSecretGuard` over all four files, with the same verdicts as `tools/evidence_secret_guard.sh` on planted bundles; upload failure shows `⚠ Upload failed (<reason>), saved locally`, never `✓`; destination is the dev bucket; exporter env has no `CLOUDSDK_CONFIG`. | `G tests/test_playtest_exporter.gd` & `make no-twitch-test AILANG=runtime/bin/ailang` (`Makefile:1475`) |
| **AC4b** | Before the first real upload, read-only: the dev bucket's public access prevention is `enforced` and `allUsers` has no binding. | `gcloud storage buckets describe gs://stapledons-voyage-dev-builds --format='value(iamConfiguration.publicAccessPrevention)'` reads `enforced` (executor, attended gcloud) |
| **AC5** | No hidden 5-pane toggle; live sync across the three phases from sim output; floating cards parked while a station is open. | `G tests/test_inner_outer_ui.gd` & `make voyage-events-test AILANG=runtime/bin/ailang` |
| **AC6** | Contact UI renders the recorded sim fixture: reply, reward, `first_exchange` plate stage, dispatch. | `make contact-reply-fixture town-crew-contact-ux-test AILANG=runtime/bin/ailang` (both NEW/extended) |
| **AC6b** | Same transmission twice through the bridge: one exchange, one reward, one trust change, one dispatch (`push_event_json`), and a `transmission_already_resolved` refusal; a 2.23 `compose_send` without `payload_ids`, or without `tx_id`, gets a typed refusal with unchanged trust and zero exchanges, rewards or dispatches. | `G tests/test_contact_reply_bridge.gd` (NEW) |
| **AC7** | Charter rules in pure AILANG: policies, entrenchment, reversal and breach costs, headcount conservation; `--strict-bytecode` VM == interpreter. | `cd sim && ../runtime/bin/ailang test --bytecode town_governance_test.ail contact_network_test.ail protocol_test.ail` & `make strict parity AILANG=runtime/bin/ailang` |
| **AC8** | Charter cards show entrenchment, dividend and `▼ −X%` reversal cost before click; Honors/Breaches badges. | `G tests/test_inner_outer_ui.gd` |
| **AC9** | 16+ dilemmas pass strict-VM, D-21 and D-67/D-68 checks; >= 3 non-dominant archetypes. | `make voyage-events-test in-world-voice-check AILANG=runtime/bin/ailang` |
| **AC10** | Fast tier and targeted gates green; display audits `new=0, failures=0`. | `make ci-fast ui-theme-check uid-guard export-filter-audit display-audit-comms display-audit-crew AILANG=runtime/bin/ailang` |
| **AC11** | Every existing replay golden at minor <= 2.22 diffs to zero; `charterMinor() == 23`; a 2.23 session with `charterRatified == false` emits no charter dividend or cost. | `make protocol-221-parity AILANG=runtime/bin/ailang` & the replay-golden recipe at `Makefile:232-237` with `git diff --exit-code tests/fixtures/` & `cd sim && ../runtime/bin/ailang test --bytecode protocol_test.ail` |
| **AC12** | W16-5 publishes the combined build from `main`; Mark's visual OK is recorded separately. | `make publish-dev AILANG=runtime/bin/ailang` |

---

## Sub-milestones and estimates

| Order | ID | Scope | Est. LOC | Dependencies |
|---:|---|---|---:|---|
| 1 | **`W16-1`** | Scoped key precedence, latch reset, Vertex fence, `plate` kind with JPEG+PNG and `geminiImageNet` (plate only), one timeout and late-result rule. The `feed` unblock is NOT in W16-1 (separate attended item). | ~500 | None |
| 2 | **`W16-2`** | File logging, ring buffers, F9 exporter, `PlaytestSecretGuard` with shell-guard parity, honest toasts, `make pull-playtest-log`. | ~460 | None |
| 3 | **`W16-3`** | Phase-aware Contact, parked modals, contact intent extension at 2.23, exchange records, dedupe, reply on the wire, dispatch, fixture, AC6b. | ~640 | Protocol 2.23 claimed here |
| 4 | **`W16-4`** | Charters, entrenchment, reversal/breach costs behind 2.23 and `charterRatified`, cards, 16+ dilemmas. | ~720 | `W16-3` |
| 5 | **`W16-5`** | Gate 7 audit, targeted gates, combined `--dev` build, Mark's visual review. | ~160 | `W16-1`..`W16-4` |

---

## Risks and mitigations

1. **Replay goldens and display audits.** All new sim behaviour is behind 2.23 and `charterRatified`; AC11 diffs every older golden to zero; new chrome hides during display audits.
2. **Credentials in F9 bundles.** Regex scrub plus a value-based guard with shell parity over every file; refusal over the AI panel; the exporter never reads `ai_key_*` into the bundle (it reads them only as guard candidates).
3. **The Earth feed stays as it is.** W16-1 does not unblock it (round 2); live Earth-feed spend is a separate attended item for Mark.
4. **PR #532 and the minor.** If #532 changes its claim, `charterMinor` follows the next free minor and AC11's number changes with it; the executor re-runs the V45–V47 commands at W16-3 start.
5. **Early policy experimentation.** Ratification is free and nothing applies before it; reversal after 10–15 ship-years costs `15%–22%`.

---

## Open questions for Mark

None blocking. Pinned defaults: `FcSilentWitness` until ratified, `0.15` entrenchment at ratification ramping `+0.10/ship-yr`, `1.8×` breach multiplier, F9 to the private dev bucket. Two facts to check on the dev build, not decisions: whether your gcloud login can write `playtest-logs/` (UNMEASURED; the toast will say), and the one-entry `plate` route added to `data/ai/routing.json` (outside the Wave-16 file grant). Separately attended, not in Wave 16: unblocking live Earth-feed painting.

---

## Deliverables

- W16-1: `ui/settings/ai_settings.gd`, `ui/settings/ai_settings_panel.gd`, `bridge/ai_session.gd`, `bridge/ai_bridge.gd`, `bridge/ai_relay.gd`, `ai/key.ail`, `ai/provider.ail`, `ai/prompt.ail`, `ai/reply.ail`, `ai/service.ail`, `ai/sprite_sheet.ail`, `sim/ai.ail`, `data/ai/routing.json`, `ui/orbital_visual_plate.gd`, `ui/body_closeup_inspector.gd`, the AI hello goldens, tests. Not `ui/earth_feed.gd`.
- W16-2: `project.godot`, `ui/playtest_exporter.gd` (+ `.uid`), `ui/playtest_secret_guard.gd` (+ `.uid`), `tools/pull_playtest_log.sh`, `tests/test_playtest_exporter.gd` (+ `.uid`), Makefile target.
- W16-3: `ui/contact_console.gd`, `demos/ship_consoles.gd`, `bridge/sim_bridge.gd`, `sim/protocol_civic.ail`, `sim/protocol.ail`, `sim/voyage_events.ail`, `tools/contact_reply_fixture.gd` (+ `.uid`), `tests/fixtures/contact_reply/`, `tests/test_contact_reply_bridge.gd` (+ `.uid`).
- W16-4: `sim/town_governance.ail`, `sim/protocol.ail`, `sim/protocol_civic.ail`, `sim/voyage_events.ail`, `data/ai/event_library.json`, `ui/town_council_panel.gd`, `ui/contact_console.gd`, tests.
- W16-5: the combined macOS `--dev` build (`gs://stapledons-voyage-dev-builds/macos/latest.json`).

---

## Verification log

**V1–V12** were measured at `312cc64c` in the attended session. **Re-checked at `4a2a3afe` (revision 2):** `git diff --stat 312cc64c 4a2a3afe` changes only three docs, and spot reads confirm the cited lines (`sed -n 81,86p ui/settings/ai_settings.gd`, `sed -n 43,44p bridge/ai_bridge.gd`, `sed -n 611,614p demos/ship_consoles.gd`, `grep -n "Detailed 5-Pane" ui/contact_console.gd` → `:657`, `sed -n 164,165p sim/town_governance.ail`, `sed -n 106p sim/voyage_events.ail`, `wc -l sim/voyage_events.ail` → 2198). All twelve hold, with two corrections noted in V5 and V7.

| # | Claim | Command / Source | Result |
|---|---|---|---|
| **V1** | `key_source` checks env before the file; pinned by `tests/test_ai_settings.gd:119`. | `sed -n 81,86p ui/settings/ai_settings.gd`; `sed -n 110,128p tests/test_ai_settings.gd` | Holds at `4a2a3afe`. |
| **V2** | `LIVE_WRAP` sets `GOOGLE_APPLICATION_CREDENTIALS=/nonexistent`, passes `HOME`, no Vertex/`CLOUDSDK_CONFIG` fence. | `sed -n 78p bridge/ai_bridge.gd` | Holds. |
| **V3** | `sim/ai.ail` needs `validEntityId` (<= 32) and `weekOk` for `feed`; the plate sends a stage name and a long id. | `sed -n 100,145p sim/ai.ail`; `sed -n 223,224p ui/orbital_visual_plate.gd`; `sed -n 308,340p ui/orbital_visual_plate.gd` | Holds: `validEntityId` `:107-110`, `keyError` `:126-133`, `weekOk` `:138-140`; plate id `:224`, `"week": scene_stage` `:326`, `relay.open("feed",…)` `:329`. |
| **V4** | `PRIORITY`/`TIMEOUT_MS` lack `feed`; `request()` returns false. | `sed -n 38,50p;160,175p bridge/ai_bridge.gd` | Holds. |
| **V5** | Provider `purposes()` lacks `feed`. | `sed -n 57p;136,146p ai/provider.ail` | Holds. Correction: `feed` is already a **kind** (`ai/key.ail:24`) and a sim purpose (`sim/ai.ail:74`); only the provider's purpose list lacks it. |
| **V6** | Live `gemini-nano-banana-3` returns `image/jpeg` + `thoughtSignature`; `ai/reply.ail` is PNG-only. | Attended live probe 2026-12-11 (not re-run: offline revision); `sed -n 155,162p;208,213p ai/reply.ail` | Code half holds; live half stands as recorded. |
| **V7** | `project.godot` 25 lines, no file logging; `benchmark_upload.gd` has the off-thread pattern. | `wc -l < project.godot`; `grep -n file_logging project.godot`; `grep -n "BUCKET\|Thread\|alarm" demos/benchmark_upload.gd` | Holds. Correction: its `BUCKET` is the public assets bucket (`:4`), see V36. |
| **V8** | Contact opens without transit telemetry; `set_orbital_target` only on arrival. | `sed -n 611,614p;1916,1919p demos/ship_consoles.gd`; screenshot from the session | Holds. |
| **V9** | Hidden 5-pane drawer; trapped modal. | `grep -n "details_toggle_button\|Detailed 5-Pane" ui/contact_console.gd` (`:132,656-657`); `grep -n "func _sync_event_deck_visibility" demos/ship_consoles.gd` (`:1793`) | Holds. |
| **V10** | Transmit shows no reply, unlock or dispatch. | Extended by V27–V34. | Holds; root cause now traced into the sim. |
| **V11** | `setCurriculum`/`setBirthPolicy` free; no charter policies in `TownState`. | `grep -n "func setCurriculum\|func setBirthPolicy" sim/town_governance.ail` (`:574,591`); `sed -n 164,188p` | Holds. |
| **V12** | `PacingContext` ready for policy conditioning. | `sed -n 106,167p sim/voyage_events.ail` | Holds. |
| **V13** | Env-first came from AI.9 with no stated reason. | `git log -S'env var wins' -- tests/test_ai_settings.gd`; `git show -s 9de15779`; `git blame -L 81,90 ui/settings/ai_settings.gd` | `9de15779` (2026-10-03) "env-first keys"; `cf237db7` re-applied. No rationale in the message. |
| **V14** | The plans state the order without a reason. | `git grep -n "Key sources, in order\|env var first\|wins over a saved file" design_docs/planned/r1/` | `ai-service-foundation.md:492,723`; `ai-service-foundation-sprint.md:786`. |
| **V15** | The "env precedence" comment is about ADC vs `GOOGLE_API_KEY`. | `sed -n 270,285p bridge/ai_bridge.gd` | `:274-279`. |
| **V16** | Automation never goes live; no make target sets `AI_LIVE=1`; the guard unsets keys; tests use fresh dirs. | `sed -n 20,40p;136,137p ui/settings/ai_settings.gd`; `grep -n "AI_LIVE=1" Makefile mk/*.mk`; `grep -n launch-default mk/ai.mk`; `sed -n 110,112p tests/test_ai_settings.gd`; `sed -n 56p tools/ai_panel_capture.gd` | `AUTOMATION_FLAGS` `:24-25`, `live_on` `:136-137`; only refusal checks `mk/ai.mk:119,139,141`; guard `mk/ai.mk:514`. |
| **V17** | `service_down` is never reset; `settings_changed` only restarts when idle. | `grep -n "service_down = false\|failure_times.clear" bridge/ai_bridge.gd` (none); `sed -n 66,82p bridge/ai_session.gd` | `:70-74`, `_process` shutdown `:77-81`. |
| **V18** | `feed` kind's prompt is Earth-only. | `grep -n feed ai/prompt.ail`; `git show 6506e04b -- ai/provider.ail` | `feedStyle` `ai/prompt.ail:189-195`; provider uses `feedPrompt` for kind `feed`. |
| **V19** | The relay ignores a `false` from `bridge.request`. | `sed -n 140,168p bridge/ai_relay.gd` | `:168`. |
| **V20** | The Earth feed issues `feed` requests that hit the same drops. | `grep -n "relay.open\|entries_for\|variant" ui/earth_feed.gd` | `:126` key, `:133` open, `:144` listing. |
| **V21** | Earth feed loads blobs by extension; cache key includes kind; blob path uses the entry's ext. | `sed -n 489p ui/earth_feed.gd`; `sed -n 20,22p;56,58p bridge/ai_cache.gd` | `Image.load_from_file`; key `kind/entity_id/emotion/variant`; `blobs/…/<sha>.<ext>`. |
| **V22** | `okImage` hard-codes png. | `grep -n "func okImage" -A6 ai/provider.ail` | `:218-219`. |
| **V23** | `imageConfigForKind`: feed 3:2, no plate. | `grep -n imageConfigForKind -A6 ai/sprite_sheet.ail` | `:85-89`. |
| **V24** | `geminiImage` uses `callImageBase64` 1:1; `geminiImageNet` exists. | `grep -n "geminiImage" ai/adapters.ail`; `sed -n 158,162p ai/service.ail` | `ai/adapters.ail:80,98-99`; `ai/service.ail:160`. |
| **V25** | `isDecimal` and `variantOk` in `ai/key.ail`. | `sed -n 24,60p ai/key.ail` | `isDecimal` `:35-38`; `variantOk` `:50-52`; `keyError` `:55`. |
| **V26** | `ai/cache.ail` blob type carries `ext` and `mime`. | `grep -n ext ai/cache.ail` | `Blob` `:20`, `blobPath` `:29`, `indexLine` `:35`. |
| **V27** | Transmit builds `entry`, computes a UI round trip, emits two signals; `transmission_sent` unconnected. | `sed -n 1237,1290p ui/contact_console.gd`; `git grep -n transmission_sent -- demos ui` | `:1261,1262-1272,1273,1285,1286`; no connection. |
| **V28** | The forwarder drops `entry` and sends `stance/share_map`. | `sed -n 1524,1577p demos/ship_consoles.gd` | `:1551-1552`; connect `:1577`. |
| **V29** | Wire form of the intent. | `sed -n 810,842p bridge/sim_bridge.gd` | `:815-816`, `:840`. |
| **V30** | Sim handler chain. | `sed -n 1320,1372p sim/protocol.ail`; `grep -n "ICivicContactAction\|func applyOneCivicIntent\|func applyCivicIntentsLoop\|func stepCivicWithIntents" sim/protocol_civic.ail` | `protocol.ail:1322-1326,1360,1367-1371`; `protocol_civic.ail:85,297-307,599-678,700,760`. |
| **V31** | Existing reply, reward and trust functions. | `grep -n "func appraiseAndReply\|func registerTechContact\|func pickAlienBlueprint\|func alienBlueprints\|func seedStarMapIntroduction\|func upsertNode" sim/contact_network.ail`; `grep -n "func discoverBlueprint\|func blueprintById" sim/blueprints.ail` | `contact_network.ail:599,889,570,563,937,842`; light lag `:613-614`; `blueprints.ail:395,305`. |
| **V32** | `earth_link.ail` functions model Earth messages only. | `grep -n "func replyT\|func sendPlan\|func beamFrom" sim/earth_link.ail` | `:90,78,87`. |
| **V33** | No dedupe; duplicates compound. | `sed -n 900,965p sim/contact_network.ail`; `grep -n event_already_resolved sim/protocol_civic.ail` | Trust `:907-913`, counters `:917-920`, links `:950-965`; only guard `:685`. |
| **V34** | The reply never leaves the sim; Godot never reads `last_contact_outcome`. | `sed -n 955,990p sim/protocol_civic.ail`; `git grep -n last_contact_outcome -- demos ui` | `encodeCivicContactJson` `:959`, field `:987`; only `known_hosts` counted (`ship_consoles.gd:2704,2741`). |
| **V35** | A recorded-sim fixture pattern exists. | `sed -n 294,296p Makefile`; `grep -n OUT tools/crossing_review_fixture.gd`; `grep -n fixtures tests/test_crossing_review.gd` | `Makefile:294-296`, `tools/crossing_review_fixture.gd:17`, `tests/test_crossing_review.gd:14`. Contact fixture: NEW. |
| **V36** | Assets bucket is public; dev bucket has PAP enforced. | `grep -n "dev-builds\|allUsers\|public-access" infra/gcp/setup.sh` | Assets `:27-32` (`allUsers` viewer); dev `:48-53` (enforced, lifecycle). Live state UNMEASURED. |
| **V37** | The laptop already uses gcloud auth for the dev bucket (read). | `grep -n "gcloud\|gs://" tools/install_review_build.sh` | `:5,21-22`. Write access UNMEASURED. |
| **V38** | The value-based guard and its rules. | `sed -n 1,12p tools/evidence_secret_guard.sh`; `grep -n guard tools/evidence_publish.sh` | `MIN_LEN` `:6`, `NAME_FILTER` `:8`; called at `evidence_publish.sh:15-19`; tests `tools/test_evidence_secret_guard.sh`. |
| **V39** | `tools/*` is not in the export. | `grep -n exclude_filter export_presets.cfg` | `:10`. |
| **V40** | The no-twitch test presses F9. | `sed -n 20,26p tests/test_no_twitch.gd` | `:23`. |
| **V41** | `_is_recording_display_audit` exists. | `grep -n "func _is_recording_display_audit" demos/ship_consoles.gd` | `:1394`. |
| **V42** | `AiRelay.seen` exists. | `grep -n "var seen\|seen.append" bridge/ai_relay.gd` | `:38,127`. |
| **V43** | `ui/crew_chip.gd` exists; no W16 change needed (it does not load AI image blobs). | `git ls-files ui/crew_chip.gd`; `grep -n "load_from_file\|blob_path" ui/crew_chip.gd` | Exists; no blob loading. Dropped from W16-1 scope. |
| **V44** | `ui/earth_feed.gd` is Do-not-touch and outside the grant. | `grep -n -i "do-not-touch" design_docs/stapledon-mission.md`; `sed -n 544p` | `:468` (D-144 physics fixes list it); grant `:544` omits it. |
| **V45** | Main serves up to 2.21 (`civicMinor`). | `git grep -n "Minor() + 1" -- sim/protocol.ail`; `sed -n 228,240p sim/protocol.ail` | `civicMinor` `:236`; comment `:235-238`. |
| **V46** | PR #532's branch claims 2.22 (`workMinor`). | `git fetch origin mission/stapledon-iter158`; `git show origin/mission/stapledon-iter158:sim/protocol.ail \| grep -n "workMinor\|2\.22"` | `workMinor() = civicMinor() + 1` at `:243`; comment `:240-242`. |
| **V47** | 2.23 is free on main. | `git grep -n "2\.23" -- 'sim/protocol*.ail'` | No match. |
| **V48** | `shiftTrustWorse`, `dissentWarningActive`, `UnauthorizedEvent`, `TrustBuckets`, `MoodBuckets`, `encodeTownStateJson` exist. | `grep -n "shiftTrustWorse\|dissentWarningActive\|type UnauthorizedEvent\|type TrustBuckets\|type MoodBuckets\|func encodeTownStateJson" sim/town_governance.ail` | `:362,176,154,90,83,1293`. |
| **V49** | `civic_policy` intent does not exist. | `git grep -n civic_policy -- sim bridge` | No match: NEW. |
| **V50** | `sim/data/offers.ail` is about planet resources. | `grep -n "func offerRow\|func allOfferRows" sim/data/offers.ail` | `:35,79`. |
| **V51** | The four blueprint ids exist. | `git grep -n "bp_lincos_correlator\|bp_red_edge_pigments\|bp_quantum_lattice_slot4\|bp_spire_harmonic_baffle" -- sim/blueprints.ail` | `:165,179,272,285`. |
| **V52** | `tests/test_town_crew_contact_ux.gd` exists with a gate. | `git ls-files tests/test_town_crew_contact_ux.gd`; `grep -n town-crew-contact-ux mk/inner-outer-ui.mk` | Exists; gate `mk/inner-outer-ui.mk:6`. The make target name for AC6 is NEW or an alias. |
| **V53** | Make targets named in the ACs exist. | `git grep -n -E "^<target>:" -- Makefile 'mk/*.mk'` per target | `strict-ai` `mk/ai.mk:14`, `ai-test` `:9`, `ai-stub` `:78`, `ai-adapter` `:130`, `ai-godot` `:313`, `ai-relay` `:324`, `ai-live-guard` `:464`, `earth-feed-test` `mk/earth-link.mk:55`, `display-audit-comms` `mk/earth-link.mk:17`, `display-audit-crew` `mk/m45.mk:180`, `kerr-exoplanet-arrival-test` `mk/kerr-exoplanet-arrival.mk:4`, `voyage-events-test` `mk/voyage-events.mk:20`, `in-world-voice-check` `Makefile:1606`, `ui-theme-check` `mk/style.mk:8`, `uid-guard` `Makefile:1191`, `export-filter-audit` `:380`, `publish-dev` `:856`, `ci-fast` `:89`, `strict` `:571`, `parity` `:531`, `protocol-221-parity` `mk/protocol-221.mk:5`, `crossing-review-fixtures` `Makefile:294`. **NEW:** `pull-playtest-log`, `contact-reply-fixture`, `town-crew-contact-ux-test`. `no-twitch-test` `Makefile:1475`. |
| **V54** | `AiSession.settings_changed`, `AiSettings.key_fingerprint` exist. | `grep -n "func settings_changed" bridge/ai_session.gd`; `grep -n "func key_fingerprint" ui/settings/ai_settings.gd` | `:70`; `:184`. |
| **V55** | Plate stages. | `sed -n 20,27p ui/orbital_visual_plate.gd` | Six stages listed in W16-1 §4. |
| **V56** | Close-up inspector request path. | `grep -n "relay.open\|closeup_\|week" ui/body_closeup_inspector.gd` | `:908,940,951,954,965`. |
| **V57** | AI hello goldens changed when `feed` was added. | `git show --stat 6506e04b` | All five `tests/ai/results.*.golden.ndjson`. |
| **V58** | Model-id pin mismatch (D-187 context). | `git grep -c "gemini-2.5-flash-image" -- tests ai mk Makefile`; `git grep -n nano-banana-3 -- data/ai` | Counts as listed in [D-187](#d-187-and-the-red-ai-gates). D-187/7bv rows absent at `4a2a3afe`; nightly status UNMEASURED. |
| **V59** | Revision 1's AC1 named `tests/test_ai_settings_panel.gd`; it does not exist. | `git ls-files tests | grep -i -E "ai_(settings|panel)"` | Only `tests/test_ai_settings.gd` (+ `.uid`). AC1 now runs the panel cases there; the visual panel capture is `make ai-panel-capture` (`mk/ai.mk:558`, GPU, not a merge gate). |
| **V60** | (round 2, controller) The four AI targets are red at `4a2a3afe`; failing check names. | Fresh clone at `4a2a3afe`, `make ai-stub`, `ai-adapter`, `ai-godot`, `ai-relay` with `AILANG=runtime/bin/ailang` (rc.5), Godot 4.7.2, each rc 2 | Names listed in [D-187](#d-187-and-the-red-ai-gates): `ai-stub` both line 1 char 342; `ai-adapter` line 7 char 817; `ai-godot` 87/2 (two `--ai gemini-2.5-flash-image` launch checks); `ai-relay` 59/4 (four "`--ai` bound to the image model" checks). Same as main's nightly on `ea98e78c`. |
| **V61** | (round 2, controller) The model-id pins sit on the hello line the `plate` route changes. | `git grep -n gemini-2.5-flash-image -- 'tests/ai/*'`; `sed -n 1p tests/ai/results.both.golden.ndjson \| grep -o gemini-2.5-flash-image \| wc -l` | Hits on line 1 of `results.both`, `results.budget`, `results.gemini` (3 on `results.both` line 1), plus result lines 10–12, and `adapter.golden.txt:7`. So re-recording would rewrite D-187's pins; W16-1 hand-edits only the `plate` route (AC2b). |
| **V62** | (round 2, controller) `bridge/ai_key_check.gd` reads keys through `AiSettings`, not the env. | `grep -n "get_environment\|key_source\|key_files" bridge/ai_key_check.gd` | `:74` `s.key_source(provider)`, `:115` `s.key_files()`; the only `OS.get_environment` reads are `PATH` (`:48`) and `HOME` (`:117`). The key check inherits W16-1 §1's precedence with no edit, so it is not added to W16-1's files. |
| **V63** | (round 2, controller) Where a dispatch is enqueued. | `grep -n "export.*func" sim/voyage_events.ail`; `grep -n "func push_event" ui/voyage_event_deck.gd` | The sim has no enqueue: it builds and encodes events (`resolveEventChoice` `:1797`, `eventToJson` `:1845`, `encodeEventJson` `:1868`). Godot enqueues with `push_event_json` (`ui/voyage_event_deck.gd:1032`) → `push_event_dict` (`:1047`). |

---

## Quorum verification log

**Round 1 (2026-12-11, pick-time design quorum): BLOCKED.** claude-fable-5-2: REJECT. codex:gpt-6.2-astra: REJECT. oc-kimi-k3 and oc-glm-5-3: unreachable. Revision 2 answers every objection below; one re-quorum with the same reviewers follows.

| Reviewer | Objection (short quote) | Answer in revision 2 |
|---|---|---|
| fable | "no conflict-surface analysis" | New [Conflict surface](#conflict-surface) section, per milestone, with file:line and fate of each item. |
| fable | "`test_ai_settings.gd:119` asserts 'the env var wins over the file'. That is a tested design decision … W16-1 inverts it without saying why" | W16-1 §1: measured origin (V13–V16, no stated reason); env-first kept for headless/automation/`STAPLE_AI_KEY_PRECEDENCE=env`, file-first only in the interactive app (Mark: "I test it in game with a new key and it doesnt replace the old key"). `:119` kept. |
| fable | "a stale `user://ai_key_gemini` shadows the rig's env key" | Stale-file test in W16-1 §1 and AC1. |
| fable | "smuggles orbital scene stages in as fake weeks" / "never explains how `EarthFeed` works today" | W16-1 §4: new kind `plate` with its own validator; measured reasons V18, V20, V23; Earth feed's path traced (V20, V21) and its keys asserted unchanged (AC2); `ui/earth_feed.gd` untouched (D-144, V44). |
| fable | "`resolveOrbitalReply` … mirrored in `ContactConsole` … against D-20" / "existing reply, light-lag and blueprint-offer paths … not surveyed" | W16-3 §3: no new resolver and no mirror; function table with reuse decisions; UI tests use a recorded sim fixture (V35). |
| fable | "'every premise measured' claim is false" (unverified premises list) | V13–V59, each with command and file:line; NEW and UNMEASURED marked; V1–V12 re-checked at `4a2a3afe`. `ui/crew_chip.gd` dropped (V43); `sim/data/offers.ail` corrected (V50). |
| fable | "Golden contradiction … dividends from entrenchment 0.15" | W16-4 §1: everything behind 2.23 and `charterRatified = false`; AC11. "2.21+" replaced by 2.23 throughout (V45–V47). |
| fable | "Non-deterministic default" | W16-4 §2: `FcSilentWitness`, with the reason. |
| fable | "Mismatched waits … 45 s while `AiBridge` waits 120 s" / late result | W16-1 §6: one constant `AiBridge.TIMEOUT_MS["plate"]`; late result cached, repaint only on `Retry AI paint`; relay cancels dropped requests (V19). |
| fable | "Silent fallback … success tick" | W16-2 §3: `⚠ Upload failed (<reason>), saved locally`; `✓` only on rc 0; AC4. |
| fable | "Weak secret guard … `state.json` and `screenshot.png` … not scrubbed" | W16-2 §3: value-based `PlaytestSecretGuard` over all four files with shell-guard parity (V38, V39); refusal while the AI panel is visible. |
| fable | "Upload path unverified … bucket's privacy … fences `CLOUDSDK_CONFIG` … in the same wave" | W16-2 §4: infra record (V36), laptop auth (V37), live state and write access UNMEASURED with AC4b; fence scoped to `LIVE_WRAP`'s `env -i`, exporter separate process, asserted in AC4. Destination is not `benchmark_upload.gd`'s public bucket. |
| fable | "Routing … Contact redesign and `make publish-dev` … the charter keeps attended" | Status block: Mark delegated W16-1..W16-5 including these (charter `:544`); merge rule 4 applies, so the layout is accepted by Mark on the W16-5 dev build, not by headless tests. Delegation not removed, per Mark's grant. |
| astra | "V10 traces Transmit only as far as the Godot forwarding call" | W16-3 §3 trace steps 1–7 (V27–V34) into `applyOneCivicIntent` and its outputs. |
| astra | "Identify the first missing step and extend its owner" | Forwarder `ship_consoles.gd:1551-1552` and the intent schema; extensions listed per owner. |
| astra | "AC6 could pass against the Godot mirror" | Mirror removed; AC6 runs on a recorded sim fixture. |
| astra | "the same intent reaches the sim twice" | `tx_id` dedupe in `sim/protocol_civic.ail`; AC6b: one exchange, one reward, one trust change, one dispatch. |
| brief | D-187 interaction; `ai-godot` named as a gate | [D-187 and the red AI gates](#d-187-and-the-red-ai-gates): red at base (per brief, UNMEASURED here), "no new failures against the base count", pins are D-187's decision; ledger not edited. |

**Round 2 (2026-12-11T19:35:11Z, same seats): BLOCKED.** claude-fable-5-2: REJECT. codex:gpt-6.2-astra: REJECT. oc-kimi-k3 and oc-glm-5-3: unreachable. Neither reject disputes the design direction; each carries a concrete reviewer-authored fix (completeness, determinism and a scope cut). Under the mission's narrow-refinement carve-out the controller made this bounded revision 3, applying the reviewers' fixes as written (where a fix offered options, the option taken is named), and routed W16-1 to the planner without a third quorum round.

| Reviewer | Objection (short quote) | Fix applied in revision 3 (reviewer's own text, option named) |
|---|---|---|
| fable | "the red status and the base count are both UNMEASURED" | V60: the four gates run at `4a2a3afe`, failing check names recorded. AC2: "the set of failing check names on the branch is a subset of the base set, and every new W16-1 check passes". |
| fable | "re-records line 1 … silently resolves D-187" | V61: the pins are on line 1. Option (b): a hand edit adds only the `plate` entry to `routes`; AC2b: `git diff` on the goldens contains no model-id change. |
| fable | "`bridge/ai_key_check.gd:74,115` … keeps reading the env key" | V62: it reads keys through `key_source`/`key_files`; no direct env read of a key, so no file added. |
| fable | "moves the live transport for the already-working `portrait` and `avatar` kinds" | Option 1: `geminiImageNet` and JPEG limited to kind `plate`; `portrait` and `avatar` stay on `geminiImage`. |
| fable | "the `feed` unblock is not needed for anything Mark asked for … D-144 Do-not-touch surface" | Option 1: the `feed` bridge and provider unblock moved out of W16-1 into a separately attended item. |
| fable | "The crew-dispatch enqueue function is UNMEASURED" | V63: the sim encodes the event (`encodeEventJson`); Godot enqueues with `push_event_json`. W16-3 §3 step 5 and AC6b name it. |
| fable | "`tx_id` is optional at 2.23 … no dedupe" | At 2.23 a `compose_send` without `tx_id` is refused with `civic:transmission_missing_tx_id` rather than falling back. |
| astra | "converts a missing `payload_ids` field into `PayStarMap` at protocol 2.23" | An explicit 2.23 `compose_send` action in the existing civic intent handler; `tx_id` and a valid explicit payload selection required before appraisal or any state change; `PayStarMap` only for an explicitly selected map or the legacy `stance/share_map`; AC6b adds the omitted-payload bridge test (typed refusal, unchanged trust, zero exchanges, rewards or dispatches). |
