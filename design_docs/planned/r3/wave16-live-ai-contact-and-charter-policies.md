# R3-WAVE16: Live Gemini Key & Nano-Banana-3 Pipeline, F9 Playtest Exporter, Unhidden Deep-Space Contact, and Ship Policy Charters with Reversal Costs

**Status:** **Approved for Mission-Loop Execution** 2026-12-11 (Mark, attended: *"I like the idea that we set policies that impact down the line, and it costs us to reverse political decisions - policies on first contact etc. lose trust of ship etc. nice event decisions. lots of interesting decisions in that"*; *"the deep space contact screen needs work - bit confusing that things are hidden but not sure what to do - clearer decisions here needed"*; *"I am at a planet and the UI was confusing but I think I sent a message, but nothing happened? can I export my game logs on laptop to you somehow via a hotkey?"*; *"it also seems to be stuck at 'painting scene'"*; *"I test it in game with a new key and it doesnt replace the old key and says its still rejected"*; *"just write down all the pending stuff and put it in the mission loop to take care of - we havent quota for another swarm at the moment"*).
**Release:** R2 / R3 cross-cutting · **Milestone:** Wave 16 follow-on to [R3-INNER-OUTER-PLAY](inner-outer-town-and-contact.md) (`Track K`), [AI Service Foundation](../r1/ai-service-foundation.md), and [Strategy Playtest & Spire Director](strategy-playtest-and-spire-director.md).
**Priority:** P0 playable dev-build tranche (`W16-1` → `W16-5`), explicitly authorized by Mark for unattended `mission-stapledon` execution across both AILANG/bridge and headless-verifiable Godot UI files, concluding with a combined `make publish-dev` macOS update.

**Implements** (`sunholo-data/stapledons-design` & charter rulings):
- [vision/core-pillars.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md) §§1–6: *Choices Are Final* (entrenched policies carry real political reversal and hypocrisy costs), *The Game Doesn't Judge* (no policy is globally optimal), *The Ship Is Home* (1,000-citizen social contract), *Grounded Strangeness* (`0.0 kg` light-only contact).
- [features/next/inner-shapes-outer.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/inner-shapes-outer.md) §§1–7 & [features/next/contact-console.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/contact-console.md) §§1–8: internal political charter governing external contact posture, in-system vs. interstellar light-lag replies, and unauthorized faction leaks/backlash when trust fractures.
- Ledger (`design_docs/stapledon-mission.md`): **D-7 / D-8** (player's own live AI key, generate-on-first-use and cache, recorded replay inputs), **D-11** (`0.0 kg` material firewall), **D-20 / D-21** (sim owns numbers and decisions; quantified stakes shown before confirm), **D-67 / D-68** (in-world diegetic voice; information firewall), **D-150** (`0 ms` strategy console access), and **CLAUDE.md Gate 7** (Meier/Johnson decision structure, pathology guardrails, `MAP-Elites` persona diversity).

**Depends on** (measured on `main` @ `312cc64c`):
- AILANG `v1.0.0-rc.5` (`runtime/bin/ailang`), `sunholo/relativity@0.14.1`, `sunholo/celestial@0.7.1`, `sunholo/worlds@0.3.1`, `sunholo/observe@0.2.2`, `sunholo/crew_core@0.6.1`, `sunholo/social_dynamics@0.4.1`, `sunholo/decisions@0.4.0`, `sunholo/content_library@0.1.0`.
- Existing modules verified at `312cc64c` (`V1`–`V12`): `ui/settings/ai_settings.gd`, `ui/settings/ai_settings_panel.gd`, `bridge/ai_bridge.gd`, `bridge/ai_relay.gd`, `bridge/ai_cache.gd`, `ai/provider.ail`, `ai/reply.ail`, `ai/service.ail`, `sim/ai.ail`, `ui/orbital_visual_plate.gd`, `ui/body_closeup_inspector.gd`, `ui/contact_console.gd`, `ui/town_council_panel.gd`, `ui/voyage_event_deck.gd`, `demos/ship_consoles.gd`, `demos/benchmark_upload.gd`, `sim/town_governance.ail`, `sim/contact_network.ail`, `sim/voyage_events.ail`, `sim/protocol.ail`.

**Estimated:** ~2,400 LOC (code + tests across 5 ordered milestones `W16-1`..`W16-5`).
**Evidence:** every premise below was measured first-party on `main` @ `312cc64c` during Mark's 2026-12-11 attended playtest session and recorded in the [Verification log](#verification-log).

---

## Game vision alignment

Scored with `.claude/skills/game-vision-designer/SKILL.md` against [vision/core-pillars.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md) and CLAUDE.md Gate 7.

| Pillar | Relevance | Score | Notes |
|---|---:|---:|---|
| **1. Choices Are Final** | ++ | +2 | Standing policies (First Contact, Information Transparency, Town School, Births/Reserves) entrench over proper ship-years (`0% → 100%`). Reversing an entrenched charter or breaking it in orbit costs immediate, permanent Ship Trust and guild morale—no free toggle-scumming. |
| **2. The Game Doesn't Judge** | ++ | +2 | *Silent Witness*, *Open Lighthouse*, and *Sol-Shield Quarantine* each carry genuine dividends and severe blind spots depending on world regime and cohort mix; `MAP-Elites` guardrails verify no single doctrine dominates. |
| **3. Time Has Emotional Weight** | ++ | +2 | Live en-route Contact telemetry reflects actual relativistic cruise (`γ`, Doppler factor, `Earth +yr` lag, remaining ship years), while orbital replies arrive across seconds/hours of in-system light-lag vs. centuries back to Sol. |
| **4. The Ship Is Home** | ++ | +2 | The 1,000-person Commons town ratifies a living social contract; breaking a 12-year First-Contact oath at an alien star shocks the guilds who raised their children under it and risks unauthorized broadcasts or defiance. |
| **5. Grounded Strangeness** | ++ | +2 | Unblocks real live `gemini-nano-banana-3` orbital and close-up codex illustrations (`D-7`/`D-8`) while enforcing strict `0.0 kg` light-only exchanges (`D-11`) with immediate, in-world decoded Lincos responses. |
| **6. We Are Not Built For This** | ++ | +2 | Generational petitions, Bridge Quarantine whistleblower crises, and orbital mercy temptations pit Founders' oaths against Ship-Native realities across multi-century legs. |
| **Hard sci-fi authenticity (spec)** | + | +1 | All light-lag, Doppler, and beam checks preserve `sunholo/relativity@0.14.1` and `sim/earth_link.ail` (`RS-26..37`), and all telemetry/log exports pass strict secret-hygiene redaction. |
| **Net** | | **+13** | **Go.** Zero negative pillars; every decision ratified by Mark in the 2026-12-11 attended session. |

---

## Problem (Measured Root Causes from Mark's 2026-12-11 Playtest)

### P1. Pasting a new Gemini API key in-game is ignored when `GOOGLE_API_KEY` is set in the environment, and live `gemini-nano-banana-3` `"feed"` painting fails at 4 gates (`"Painting scene..."` hangs forever)
1. **Env var overrides user-pasted key (`V1`):** In `ui/settings/ai_settings.gd:81-86`, `key_source(p)` checks `OS.get_environment(KEY_ENV[p])` *before* `FileAccess.file_exists(key_path(p))`. Even though `ui/settings/ai_settings_panel.gd:349` renders a **`Replace`** button and saves the pasted key to `user://ai_key_gemini`, `key_source("gemini")` continues returning `"env"`, leaving the masked `•••• XXXX` unchanged and testing the old ambient `GOOGLE_API_KEY` (returning `rejected` when the ambient env holds a stale or GCP/Vertex-scoped key, even when the newly pasted key passes `ai/check.ail` HTTP 200).
2. **Vertex / `gcloud` ADC bleed risk (`V2`):** `bridge/ai_bridge.gd:78` (`LIVE_WRAP`) sets `GOOGLE_APPLICATION_CREDENTIALS=/nonexistent` while still passing `HOME="$h"`, where `~/.config/gcloud/application_default_credentials.json` lives.
3. **Four stacked bugs blocking `"Painting scene..."` (`V3`–`V6`):**
   - `sim/ai.ail:106-140` (`V3`) requires `validEntityId` (`^[a-z][a-z0-9_]{0,31}$`, max 32 chars) and `weekOk` (1–7 decimal digits `"0"`..`"9999999"` for `kind == "feed"`). `ui/orbital_visual_plate.gd:224,326` sends `"week": scene_stage` (e.g. `"arrival"`) and `> 32`-char `entity_id`s (e.g. `"orbital_vela_rim_beacon_29_technological"`, 40 chars), causing immediate silent `ai_bad_key` refusal in `sim/ai.ail` with zero refusal/timeout cleanup in `OrbitalVisualPlate` (`_pending_ai_key` stays set forever).
   - `bridge/ai_bridge.gd:43-44,167` (`V4`) defines `PRIORITY` and `TIMEOUT_MS` only for `{"text", "voice", "portrait", "avatar"}`—omitting `"feed"`, so `AiBridge.request()` logs `push_error("AiBridge: malformed request ...")` and drops every `"feed"` request without cancelling.
   - `ai/provider.ail:57,142` (`V5`) defines `purposes() = ["line", "news", "archive", "probe", "crew_reply", "director", "event_author"]`—omitting `"feed"`, so `requestError(r)` rejects every `"feed"` request as `bad_request`.
   - Live `gemini-nano-banana-3` returns `inlineData.mimeType = "image/jpeg"` (plus a trailing `thoughtSignature` part) (`V6`, measured live against `generativelanguage.googleapis.com/v1beta/models/gemini-nano-banana-3:generateContent`: HTTP 200, 813,964 base64 bytes, `image/jpeg`), whereas `ai/reply.ail:159,211` strictly rejects any MIME type other than `"image/png"` (`pngSize`) as `bad_output`, and `ai/service.ail:160` uses `std/ai.callImageBase64` instead of `geminiImageNet` (`x-goog-api-key`, which supports both `AIza...` and `AQ...` Gemini keys).

### P2. No way to export laptop playtest logs, screenshot, and game state via hotkey (`V7`)
- `project.godot` (`V7`) does not enable `debug/file_logging/enable_file_logging=true`, and players testing the packaged macOS `--dev` app on a laptop have no hotkey to ship their current screenshot, `godot.log`, recent sidecar/AI refusals, and world/UI state JSON to the Studio rig (`gs://stapledons-voyage-dev-builds/playtest-logs/`), even though `demos/benchmark_upload.gd` already demonstrates safe, non-blocking off-thread `gcloud storage cp` uploads.

### P3. Deep-Space Contact screen hides state, traps dispatch cards underneath, lies during transit, and does nothing visible when transmitting in orbit (`V8`–`V10`)
1. **Stuck on `"Standing By in Earth Orbit"` during relativistic transit (`V8`):** `demos/ship_consoles.gd:611-614` opens `ContactConsole` without pushing current journey/transit/clock telemetry; `set_orbital_target` is only called on arrival (`ship_consoles.gd:1918`). En route to `syn1:29` (`Vela-Rim Beacon 29`) at `γ 7.09` and `Earth +1,331 yr`, `ContactConsole` still displays `"Standing By in Earth Orbit"`, `"0 Alien Carriers"`, and `"Sol Beam Active · yr 0.0"`.
2. **Confusing hidden 5-pane drawer & occluded dispatch cards (`V9`):** `ui/contact_console.gd:131-172` tucks 5 duplicate/locked tabs (`Listen / Decode / Compose / Exchange Log / Worlds`) behind `Detailed 5-Pane Signal Console ▾`, while `demos/ship_consoles.gd:1793-1805` (`_sync_event_deck_visibility()`) leaves `VoyageEventCard` modal cards visibly trapped *underneath* `ContactDeckPanel`.
3. **Anticlimactic silent transmit in orbit (`V10`):** `ui/contact_console.gd:1237-1288` (`send_composed_transmission()`) and `demos/ship_consoles.gd:1551-1553` only rewrite an 11 pt status label and append to the hidden `Exchange Log` tab—no alien reply arrives, no blueprint/axiom exchange resolves, and no `VoyageEventDeck` crew-reaction dispatch fires, even though orbital light-lag is seconds/hours (`0.001 yr`).

### P4. Policies in `sim/town_governance.ail` have zero reversal cost, no First-Contact Charter, and no policy-driven event dilemmas (`V11`–`V12`)
- `sim/town_governance.ail:574-601` (`V11`) allows `setCurriculum` and `setBirthPolicy` to be flipped back and forth at any time for free, with zero institutional entrenchment, zero Ship Trust reversal cost, and no standing **First-Contact Policy** or **Information Transparency Policy** connecting Commons politics to orbital Contact actions or `sim/voyage_events.ail` (`V12`) faction dilemmas.

---

## Goals and non-goals

**Goals:**
1. **`W16-1` (Live Gemini Key & Nano-Banana-3 Pipeline):** In-game saved keys override ambient env vars cleanly; Vertex/ADC is isolated; `"feed"` and `image/jpeg` + `image/png` work end-to-end across `ai/`, `sim/ai.ail`, `AiBridge`, `AiCache`, `OrbitalVisualPlate`, `BodyCloseUpInspector`, and `EarthFeed`, with refusal/timeout recovery so `"Painting scene..."` never hangs.
2. **`W16-2` (`F9` Laptop Playtest Bundle Exporter):** Enable Godot file logging and add an `F9` hotkey (+ subtle top-bar trigger) that captures screenshot + `godot.log` + secret-scrubbed sidecar/AI trace + live state JSON locally and uploads off-thread to `gs://stapledons-voyage-dev-builds/playtest-logs/` with a `make pull-playtest-log` helper on the Studio rig.
3. **`W16-3` (Unhidden Deep-Space Contact & Orbital Reply Climax):** Replace the hidden 5-pane drawer with one clear, phase-aware Contact workspace synced live across Sol Orbit, En-Route Relativistic Cruise, and Orbital Arrival; park floating dispatch cards while full station overlays are open; and deliver an immediate, dramatic Orbital First-Contact Reply (alien response, blueprint/science unlock, visual plate transition, and crew-reaction dispatch) when transmitting in orbit.
4. **`W16-4` (Ship Policy Charters, Entrenchment, Reversal/Breach Costs & Policy Events):** Add ratified Ship Charter policies (**First-Contact Doctrine**, **Information Transparency**, plus **Entrenchment & Political Reversal Costs** across all town policies) in pure AILANG (`--strict-bytecode`), wire Charter Kept / Charter Breach consequences into Contact & Commons UI, and add 16+ policy-driven event dilemmas.
5. **`W16-5` (Gate 7 Policy Illumination & Combined `--dev` Release):** Verify Gate 7 non-dominance and all fast/display-audit gates on `main`, and publish the combined macOS `--dev` build (`make publish-dev`).

**Non-goals:**
- Changing replay goldens for older protocol minors (`<= 2.20`) or breaking `m4_playthrough_ship.gd` / `DisplayBinding` audits (guard new strategy HUD chrome behind `not _is_recording_display_audit()`, preserving `new=0, failures=0`).
- Logging or uploading any API key, token, or environment variable in `F9` playtest bundles (strict secret redaction required).
- Physical mass transfer across the Higgs wall (`D-11`: strictly `0.0 kg` light-only).

---

## Design (by Sub-Milestone)

### Sub-milestone `W16-1`: In-Game Key Override, Vertex Isolation & `gemini-nano-banana-3` JPEG / `"feed"` Pipeline
1. **Saved File Key Overrides Ambient Env (`ui/settings/ai_settings.gd`, `ui/settings/ai_settings_panel.gd`):**
   - `key_source(p)` returns `"file"` whenever `key_path(p)` exists and is non-empty, else `"env"` when `OS.get_environment(KEY_ENV[p])` (or `GEMINI_API_KEY` fallback for `"gemini"`) is non-empty, else `""`.
   - Add `has_env_key(p) -> bool` and `has_file_key(p) -> bool` on `AiSettings`. When both exist, `AiSettingsPanel` shows a clear source hint (`saved key · overrides env`; clicking `Remove` deletes the saved file key and reverts cleanly to the env key, re-triggering `key_check()`). Update `tests/test_ai_settings.gd` to test `file > env` override, `Remove -> env` fallback, and `AiSession.settings_changed()` child restart when replacing a key mid-session (immediately shutting down an idle or failed `AiBridge` child and clearing `service_down = false` + `failure_times.clear()` so a newly pasted valid key recovers a session!).
2. **Vertex / ADC Fence (`bridge/ai_bridge.gd`):**
   - Update `LIVE_WRAP` to pass `GOOGLE_GENAI_USE_VERTEXAI=false CLOUDSDK_CONFIG=/nonexistent GOOGLE_APPLICATION_CREDENTIALS=/nonexistent` so `~/.config/gcloud` ADC never intercepts Gemini API keys.
   - Add `"feed": 2` to `AiBridge.PRIORITY` and `"feed": 120000` to `AiBridge.TIMEOUT_MS`.
3. **AILANG AI Service `"feed"` + `image/jpeg` Support (`ai/provider.ail`, `ai/reply.ail`, `ai/service.ail`, `ai/cache.ail`, `bridge/ai_cache.gd`):**
   - Add `"feed"` to `purposes()` in `ai/provider.ail:57`.
   - In `ai/reply.ail`: add pure `jpegSize(b: bytes) -> Option[{w: int, h: int}]` (scanning `0xFF 0xD8` JPEG stream markers for SOF0/SOF1/SOF2 `0xFF 0xC0..0xC2`, big-endian height at `+5..+6`, width at `+7..+8`) alongside `pngSize(b)`. Update `Image` (`{ data: bytes, w: int, h: int, mime: string }` or magic-detected MIME in `cache.ail`) and `findInlineImage` / `parseGeminiImage` / `parseImage` to accept both `"image/png"` and `"image/jpeg"` (ignoring trailing `thoughtSignature` parts).
   - In `ai/service.ail:160`: route live `"portrait"`, `"avatar"`, and `"feed"` jobs through `geminiImageNet(j, k.gemini, [])` (over `std/net` `generateContent` with `x-goog-api-key`, which works with both `AIza...` and `AQ...` keys and honours `imageConfigForKind(j.r.kind)` aspect ratios such as `16:9` for `"feed"` and `1:1` for `"portrait"`!).
   - In `bridge/ai_cache.gd` and Godot texture loaders (`ui/orbital_visual_plate.gd`, `ui/body_closeup_inspector.gd`, `ui/earth_feed.gd`, `ui/crew_chip.gd`): detect magic bytes (`89 50 4E 47` → `load_png_from_buffer`, `FF D8 FF` → `load_jpg_from_buffer`, `52 49 46 46` WebP → `load_webp_from_buffer`) when loading cached image blobs, and convert/save cleanly to `.png` in `user://orbital_illustrations/`.
4. **Valid `sim/ai.ail` Feed Keys & Zero-Hang Timeout/Refusal Handling (`ui/orbital_visual_plate.gd`, `ui/body_closeup_inspector.gd`):**
   - Map `scene_stage` (`"arrival"`, `"biosphere_scan"`, `"lincos_decoded"`, `"silent_witness"`, `"sky_primer"`, `"first_exchange"`) to decimal digit strings `"0"`..`"5"` for `context.week` and `variant` so `sim/ai.ail:140` (`weekOk`) and `ai/key.ail:51` (`isDecimal`) pass 100%.
   - Bound `entity_id` to `<= 32` lowercase `[a-z0-9_]` chars (`"orb_" + slug.substr(0, 18) + "_" + sha256.substr(0, 8)` and `"cls_" + slug.substr(0, 18) + "_" + sha256.substr(0, 8)`) so `validEntityId` passes for every star name in the 3,000 ly catalogue.
   - Listen to `relay.seen` (`ai_fallback` / `ai_cancel`) and enforce a 45 s wall-clock timeout on `_pending_ai_key`, resetting `"Painting scene..."` back to the crisp procedural plate badge (`"✦ Retry AI Paint"`) with a tooltip explaining why if offline/cancelled.

### Sub-milestone `W16-2`: `F9` Laptop → Studio Playtest Snapshot & Log Exporter
1. **Persistent File Logging (`project.godot`):**
   - Enable `debug/file_logging/enable_file_logging=true` and `debug/file_logging/max_log_files=5` so `user://logs/godot.log` is always captured on packaged macOS builds.
2. **Redacted Ring Buffers (`bridge/sim_bridge.gd`, `bridge/ai_relay.gd`):**
   - Keep a lightweight bounded ring buffer (last 100 outbound intents + inbound sim error/refusal/event summaries + AI request/outcome/error codes, zero keys or raw env values).
3. **`PlaytestExporter` (`ui/playtest_exporter.gd` + `.uid`, wired in `demos/ship_consoles.gd`):**
   - Triggered by **`F9`** anywhere in strategy play (and an icon-compact `📤 [F9]` button in top chrome, hidden when `_is_recording_display_audit()` is true).
   - Writes a self-contained timestamped bundle `user://playtest_exports/<UTC-stamp>-<shortid>/`:
     - `screenshot.png` (current `Viewport.get_texture().get_image()`),
     - `state.json` (build version, OS/hardware summary, active station, `sky_world.clock`, journey/transit/orbit state, `ContactConsole` state, `TownCouncilPanel` charter/policy state, `VoyageEventDeck` open/pending dispatches, `AiSession` key-free status/routes/recent outcomes),
     - `sim_trace.ndjson` (ring-buffered protocol & AI events),
     - `godot_tail.log` (last 64 KB of `user://logs/godot.log`, scrubbed by regex against any `AIza[0-9A-Za-z_-]+`, `AQ\.[0-9A-Za-z._-]+`, `sk-[0-9A-Za-z_-]+`, `Bearer\s+\S+`).
   - Off-thread uploader (mirroring `demos/benchmark_upload.gd` via `gcloud storage cp` with 60 s Perl alarm) uploads `<bundle>.tar.gz` (or directory files) + `latest.json` to `gs://stapledons-voyage-dev-builds/playtest-logs/` and shows a non-blocking 3 s toast (`✓ Playtest log exported: <id>` or `✓ Saved locally to user://playtest_exports/<id>` if offline).
   - Add `tools/pull_playtest_log.sh` and `make pull-playtest-log` to fetch and unpack `gs://stapledons-voyage-dev-builds/playtest-logs/latest.json` into `.godot/tmp/playtest-latest/` on the Studio rig.

### Sub-milestone `W16-3`: Unhidden Deep-Space Contact Workspace, Live Transit Sync & Orbital Reply Climax
1. **Three-Phase Live Sync (`demos/ship_consoles.gd`, `ui/contact_console.gd`):**
   - Distinguish three explicit flight phases in `ContactConsole`:
     - `PHASE_SOL_STANDBY` (`in Sol/Earth orbit, no active course or alien orbit`),
     - `PHASE_EN_ROUTE` (`journey active / relativistic cruise toward destination star`, showing live destination name, distance remaining, `γ`, Doppler blueshift, `Earth +yr` clock, and Sol beam status),
     - `PHASE_ORBITAL_CONTACT` (`arrived in orbit around target world`).
   - Sync live from `demo.sky_world`, `demo.journey_map`, `last_chart_handoff`, and `_civic_sim()` both when opening Contact and on live ticks while open.
2. **Eliminate Hidden 5-Pane Drawer & Park Trapped Modals (`ui/contact_console.gd`, `demos/ship_consoles.gd`):**
   - Remove `details_toggle_button` (`Detailed 5-Pane Signal Console ▾`) and duplicate hidden sub-panes. Present **one** clean, unhidden workspace:
     - **Before Arrival (`PHASE_SOL_STANDBY` & `PHASE_EN_ROUTE`):**
       - Card 1: **Standing First-Contact Charter** (ratify/amend *Silent Witness*, *Open Lighthouse*, or *Sol-Shield Quarantine* with live Ship Trust & Reversal Cost preview).
       - Card 2: **Active Signal & En-Route Pre-Decode Desk** (lists detected sky-survey bio/tech leads or the active destination carrier; allocate **En-Route Lincos Pre-Decode** `[+15% Arrival Lincos · −1 Compute Slot]` vs. **Passive Dark Approach** `[0% Exposure Risk · +Power Margin]`, or 1-click `Sweep Sky [T]` / `Plot Course [M]`).
       - Card 3: **Sol Disclosure & Known Worlds Ledger** (beam en-route signal digest to Sol `0.0 kg` vs. hold under Bridge Quarantine, plus compact visible ledger of contacted worlds & exchanges).
     - **In Alien Orbit (`PHASE_ORBITAL_CONTACT`):**
       - Left: `16:9` `OrbitalVisualPlate` + `🔍 Examine World Up Close`.
       - Right: Unified 3-stage orbital decision deck (`1. Scan / Decode Lincos` → `2. Choose Orbital Protocol & Compose 0.0 kg Exchange` → `3. Alien Reply & Exchange Chronicle`), with visible recent exchanges & Charter alignment badges (`✓ Honors Charter` / `⚠ Breaches Charter`).
   - **Zero occluded dispatch modals:** In `demos/ship_consoles.gd` (`_sync_event_deck_visibility()` / `VoyageEventDeck`), whenever a full station overlay (`contact_console.visible`, `town_council.visible`, or `panel.visible`) is open, auto-collapse any floating `VoyageEventCard` modal into the bottom-left `Dispatches (N) · ⚡ K to decide` ticker pill (keeping the ticker clickable and restoring/allowing review cleanly when the station closes) and hide colliding background HUD labels behind `ContactConsole`.
3. **Dramatic Orbital First-Contact Reply Climax (`sim/contact_network.ail`, `ui/contact_console.gd`, `demos/ship_consoles.gd`):**
   - Add pure deterministic `resolveOrbitalReply` in `sim/contact_network.ail` (and mirror in `ContactConsole` when running standalone tests):
     - Given `(seed, starId, regime, alienAxes, payloadIds, speakerVoice, charterPolicy)`, transmitting in orbit (`round_trip_yr <= 0.01 yr`) immediately returns a structured **Orbital Reply** containing:
       - `alienReplyHeader` & `alienReplyBody` (in-world decoded Lincos mathematical/cultural response or haunting remnant echo, strictly `D-67`/`D-68` clean),
       - `unlockedBlueprintId` (from `sim/blueprints.ail` / `sim/data/offers.ail` matched to regime & payload, e.g. `bp_lincos_correlator`, `bp_red_edge_pigments`, `bp_quantum_lattice_slot4`, `bp_spire_harmonic_baffle`),
       - `philosophyShockDelta`, `solScienceBonus`, and `charterTrustDelta` (`+Trust` if Charter Kept, `−Trust` + dissent spike if Charter Breached).
     - Updates the Stage-3 **Alien Reply & Exchange Card** prominently, transitions `OrbitalVisualPlate` to `"first_exchange"`, disables repeat-spam on the exact same payload while offering follow-up dialogue / `Beam Discovery Back to Earth`, and pushes a milestone **`VoyageEventDeck` First-Contact Reply Dispatch** with 2–3 living crew reactions!

### Sub-milestone `W16-4`: Ship Policy Charters, Entrenchment, Reversal / Breach Trust Costs & Policy Event Dilemmas
1. **Pure AILANG Policy Charter & Entrenchment Mechanics (`sim/town_governance.ail`, `sim/protocol.ail`):**
   - Add two new standing policy axes to `TownState`:
     - `FirstContactPolicy`: `FcSilentWitness` | `FcOpenLighthouse` | `FcSolQuarantine` (default `FcSilentWitness` or `FcOpenLighthouse`—start at `0.15` initial entrenchment so early Turn-1 selection in Sol Orbit is cheap `~2%` friction, while reversing after 10+ ship-years at `0.85..1.0` entrenchment costs `15%–22%` Ship Trust!).
     - `InfoTransparencyPolicy`: `InfoOpenCommons` | `InfoBridgeQuarantine` (default `InfoOpenCommons`).
   - Add `PolicyEntrenchment` record tracking `[0.0 .. 1.0]` entrenchment (growing `+0.10 / proper ship-year` up to `1.0`) for `curriculumEntrenchment`, `birthEntrenchment`, `firstContactEntrenchment`, and `transparencyEntrenchment`, plus `transitionFrictionYears: int`.
   - **Meier/Johnson Trade-Off Matrix (Gate 7 — No Dominant Policy):**
     - *Commitment Dividends (scale with entrenchment):*
       - `FcSilentWitness`: `+12%` cohort trust stability & `0%` external perturbation; **forbids** active sky-primers, approach hails, and unsolicited transmissions.
       - `FcOpenLighthouse`: `+25%` Lincos handshake & carrier lock speed, `+10%` Linguists/Navigators morale; raises perturbation risk and adds `+0.06` annual anxiety to cautious Engineers/Preservers.
       - `FcSolQuarantine`: `+15%` Founders/Engineers trust & strict signal discipline; **forbids** `star_map`, `earth_threat_warning`, or `relay_sol_aid` outbound payloads to unknown worlds.
       - `InfoOpenCommons`: `+0.05/yr` trust healing & zero censorship grievance; `1.0×` full `alienPhilosophyShock`.
       - `InfoBridgeQuarantine`: `0.40×` damped `alienPhilosophyShock` & high-$\gamma$ panic; `+0.08/yr` skepticism drift and heightened Tier-1/Tier-2 unauthorized archive leak risk.
     - *Quantified Political Reversal Cost (`previewPolicyReversal` / `enactCharterPolicy`):*
       - Reversing any policy at entrenchment $E \in [0, 1]$ shifts `TrustBuckets` worse by `round(4% + 18% * E)` across the town (`shiftTrustWorse`), shifts the champion guild's `MoodBuckets` worse by `round(6% + 20% * E)`, sets `transitionFrictionYears = ceil(3 * E)` (temporarily suspending the new policy's dividend while cohorts adjust), and resets that axis's entrenchment to `0.0`.
     - *Hypocrisy / Charter Breach Cost (`applyCharterContactCheck`):*
       - Executing a Contact action prohibited by the active `FirstContactPolicy` without amending the Charter first applies **`1.8×` the reversal trust hit** (`up to −30% Ship Trust`), bumps `dissentWarningActive` / Tier-2 rogue-broadcast odds, and logs a permanent `UnauthorizedEvent` / civic grievance entry. Honoring an entrenched Charter (`E >= 0.50`) when choosing the restrained option awards a **`+6%` Charter Kept** trust dividend.
   - **Additive Protocol Wiring (`sim/protocol.ail`, `bridge/sim_bridge.gd`):**
     - Expose `first_contact_policy`, `info_transparency_policy`, `entrenchment`, and `reversal_previews` in `encodeTownStateJson` (`civic.town`) and add `"charter"` / `"contact_policy"` / `"transparency"` sub-intents on `civic_policy` (preserving byte-identical behavior on all existing protocol `<= 2.20` replay goldens!).
2. **Commons & Contact Charter UI + 16+ Policy Event Dilemmas (`ui/town_council_panel.gd`, `ui/contact_console.gd`, `sim/voyage_events.ail`, `data/ai/event_library.json`):**
   - Add **`4. Ship Charter`** (or integrate First-Contact & Transparency Charter cards cleanly into `TownCouncilPanel` and `ContactConsole`) showing:
     - Active doctrine, years held & **Entrenchment % bar**, active **Commitment Dividend**, and exact **`▼ Reversal Cost: −X% Ship Trust · −Y% <Guild> Mood`** on every non-active policy button before click (`D-21`).
   - Add **16+ Policy-Driven Event Dilemmas** to `sim/voyage_events.ail` and `data/ai/event_library.json` (strict-VM validated, zero numerals in prose where prohibited, zero `D-67`/`D-68` violations), conditioned on active policies & entrenchment:
     - *Founders vs. Ship-Native Charter Petitions*, *Bridge Quarantine Whistleblower Stand-Off*, *Silent Witness Mercy Temptation at a Dying Biosphere*, *Sol-Quarantine Mutiny Threat*, *Curriculum Reform Backlash*, and *First-Contact Oath Ratification*.

### Sub-milestone `W16-5`: Gate 7 Policy Self-Play Audit, Display-Audit Regression Check & `--dev` Build Publication
- Extend Gate 7 pure-AILANG self-play checks (`sim/inner_outer_illumination_test.ail` / `sim/town_governance_test.ail`) to verify:
  1. Entrenchment monotonic growth & exact integer cohort headcount conservation across reversals and charter breaches,
  2. Non-dominance across ≥ 3 Captain policy archetypes (*Steward Witness*, *Open Emissary*, *Quarantine Pragmatist*),
  3. Zero `D-67`/`D-68` leaks across all new event templates and orbital replies.
- Run `make ci-fast`, `display-audit-comms`, `display-audit-crew`, and targeted Wave-16 UI suites, then publish the combined macOS `--dev` build via `make publish-dev AILANG=runtime/bin/ailang`.

---

## Acceptance criteria

Every row is verifiable headlessly by command:

| ID | Criterion | Command |
|---|---|---|
| **AC1** | Saved in-game AI key (`"file"`) overrides ambient `GOOGLE_API_KEY` / `OPENROUTER_API_KEY` (`"env"`); removing file key falls back to `"env"`; saving a key resets `AiBridge` failure latch and restarts idle child; `LIVE_WRAP` fences Vertex/ADC (`GOOGLE_GENAI_USE_VERTEXAI=false`, `CLOUDSDK_CONFIG=/nonexistent`). | `AILANG_BIN=runtime/bin/ailang godot --headless --path . --script tests/test_ai_settings.gd` & `tests/test_ai_settings_panel.gd` |
| **AC2** | `"feed"` is present in `ai/provider.ail` `purposes()` and `AiBridge.PRIORITY`/`TIMEOUT_MS`; `ai/reply.ail` decodes both `image/png` (`pngSize`) and `image/jpeg` (`jpegSize` + trailing `thoughtSignature` parts) with strict-VM parity. | `make strict-ai ai-test ai-godot AILANG=runtime/bin/ailang` |
| **AC3** | `OrbitalVisualPlate` and `BodyCloseUpInspector` emit `sim/ai.ail`-valid `feed` keys (`entity_id <= 32` chars, decimal digit `week` `"0".."5"`), load both JPEG and PNG blobs into persistent `user://orbital_illustrations/`, and clear `"Painting scene..."` on refusal/cancel/timeout so it never sticks. | `make kerr-exoplanet-arrival-test AILANG=runtime/bin/ailang` & `AILANG_BIN=runtime/bin/ailang godot --headless --path . --script tests/test_inner_outer_ui.gd` |
| **AC4** | `project.godot` enables file logging; pressing `F9` writes a secret-scrubbed bundle (`screenshot.png`, `state.json`, `sim_trace.ndjson`, `godot_tail.log`) to `user://playtest_exports/` and tests stubbed off-thread upload + key-redaction guard (planted `AIza...` and `AQ...` tokens never appear in any exported file). | `AILANG_BIN=runtime/bin/ailang godot --headless --path . --script tests/test_playtest_exporter.gd` |
| **AC5** | `ContactConsole` has zero hidden 5-pane disclosure toggle, syncs live across Sol Standby, En-Route Relativistic Cruise (showing live destination, `γ`, and `Earth +yr`), and Orbital Contact, and parks floating `VoyageEventCard` modals while open so `0 px` of trapped modal card sits behind `ContactDeckPanel`. | `AILANG_BIN=runtime/bin/ailang godot --headless --path . --script tests/test_inner_outer_ui.gd` & `make voyage-events-test AILANG=runtime/bin/ailang` |
| **AC6** | Clicking Transmit in Alien Orbit immediately resolves a deterministic alien reply (or remnant echo), unlocks a regime-appropriate blueprint/science reward, updates Stage 3 & `OrbitalVisualPlate` (`"first_exchange"`), applies Charter Kept/Breach trust delta, and pushes a `VoyageEventDeck` reply dispatch with living crew reactions. | `AILANG_BIN=runtime/bin/ailang godot --headless --path . --script tests/test_town_crew_contact_ux.gd` |
| **AC7** | Pure AILANG `sim/town_governance.ail` implements `FirstContactPolicy`, `InfoTransparencyPolicy`, `0..1` entrenchment, quantified reversal trust/mood costs, and `1.8×` Charter Breach penalties with exact cohort bucket conservation and `--strict-bytecode` VM == interpreter parity. | `cd sim && ../runtime/bin/ailang test --bytecode town_governance_test.ail contact_network_test.ail protocol_test.ail` & `make strict parity AILANG=runtime/bin/ailang` |
| **AC8** | `TownCouncilPanel` and `ContactConsole` display live policy Entrenchment, Commitment Dividends, quantified `▼ −X% Ship Trust` Reversal Cost badges before click (`D-21`), and `✓ Honors Charter` / `⚠ Breaches Charter` badges on orbital protocols. | `AILANG_BIN=runtime/bin/ailang godot --headless --path . --script tests/test_inner_outer_ui.gd` |
| **AC9** | 16+ policy-driven event dilemmas in `sim/voyage_events.ail` / `data/ai/event_library.json` pass strict-VM validation, `D-21` stakes checks, and `D-67`/`D-68` in-world voice & spoiler checks, with ≥ 3 viable non-dominant policy archetypes in Gate 7 self-play. | `make voyage-events-test in-world-voice-check AILANG=runtime/bin/ailang` |
| **AC10** | All fast CI, theme, `.uid`, export-pack, and display-audit gates remain 100% green (`new=0, failures=0`), and `W16-5` publishes the combined macOS `--dev` build. | `make ci-fast ui-theme-check uid-guard export-filter-audit display-audit-comms display-audit-crew AILANG=runtime/bin/ailang` |

---

## Sub-milestones and estimates

| Order | ID | Scope | Est. LOC | Dependencies |
|---:|---|---|---:|---|
| 1 | **`W16-1`** | In-game AI key override (`file > env`), Vertex/ADC isolation, `"feed"` in `AiBridge` & `ai/provider.ail`, JPEG+PNG support in `ai/reply.ail` + `AiCache`, `geminiImageNet` live routing, valid `<=32`-char numeric-week keys & timeout recovery on `OrbitalVisualPlate` / `BodyCloseUpInspector`. | ~480 | None |
| 2 | **`W16-2`** | `project.godot` file logging, secret-redacted protocol/AI ring buffer, `F9` `PlaytestExporter` (`screenshot.png` + `state.json` + `sim_trace.ndjson` + `godot_tail.log` → `gs://stapledons-voyage-dev-builds/playtest-logs/`), `tools/pull_playtest_log.sh` + `make pull-playtest-log`, redaction unit test. | ~420 | None |
| 3 | **`W16-3`** | Unhidden phase-aware `ContactConsole` (Sol Standby / En-Route Relativistic Cruise / Orbital Contact), park floating `VoyageEventCard` modals behind open stations, pre-decode & approach posture choices en route, immediate Orbital First-Contact Reply + blueprint/crew-dispatch climax. | ~620 | None (`W16-4` plugs charter badges into its hooks) |
| 4 | **`W16-4`** | Pure AILANG `FirstContactPolicy` + `InfoTransparencyPolicy` + Entrenchment & Reversal/Breach Trust Costs (`sim/town_governance.ail`, `sim/contact_network.ail`, `sim/protocol.ail`), Charter UI cards & reversal badges (`TownCouncilPanel`, `ContactConsole`), 16+ policy event dilemmas (`sim/voyage_events.ail`, `data/ai/event_library.json`). | ~720 | `W16-3` |
| 5 | **`W16-5`** | Gate 7 policy non-dominance self-play audit, full `ci-fast` + `display-audit-*` verification on `main`, and `make publish-dev AILANG=runtime/bin/ailang` combined `--dev` build publication. | ~160 | `W16-1`..`W16-4` |

---

## Risks and mitigations

1. **Replay golden & `DisplayBinding` audit regressions (`m4_playthrough_ship.gd`):**
   - *Mitigation:* Keep all existing protocol `<= 2.20` outputs byte-identical; emit new charter fields additively in `civic.town` (`protocol 2.21+`); guard new `PlaytestExporter` HUD controls behind `not _is_recording_display_audit()`; never place raw unbound digits `0-9` inside audited `GalaxyMap` / `CommsStation` labels.
2. **Accidental credential leakage in `F9` playtest log bundles:**
   - *Mitigation:* Never read or dump `OS.get_environment` or `ai_key_*` files; scrub `godot.log` and trace lines through a strict token-redaction pass (`AIza*`, `AQ.*`, `sk-*`, `Bearer *`, `x-goog-api-key*`) and enforce a dedicated negative-control unit test that plants fake keys in log lines and fails if any survive into the bundle.
3. **Early-game policy experimentation punished too harshly:**
   - *Mitigation:* Start initial policies at low entrenchment (`0.15` at `yearTau = 0`) so setting your preferred initial Ship Charter in Sol Orbit costs negligible friction (`≤ 4%`), while reversing a 10–15 ship-year doctrine (`entrenchment >= 0.85`) carries serious political weight (`15%–22%` Ship Trust).

---

## Open questions for Mark

None blocking execution—all four areas were directed and ratified by Mark in the 2026-12-11 attended playtest session, with sensible defaults pinned above (`0.15` initial entrenchment ramping `+0.10/ship-yr`, `1.8×` hypocrisy multiplier on unamended Charter Breaches, `F9` hotkey uploading to the private `gs://stapledons-voyage-dev-builds/playtest-logs/` bucket).

---

## Deliverables

- `ui/settings/ai_settings.gd`, `ui/settings/ai_settings_panel.gd`, `bridge/ai_bridge.gd`, `bridge/ai_cache.gd`, `ai/provider.ail`, `ai/reply.ail`, `ai/service.ail`, `ui/orbital_visual_plate.gd`, `ui/body_closeup_inspector.gd` (+ updated AI tests).
- `project.godot`, `ui/playtest_exporter.gd` (+ `.uid`), `tools/pull_playtest_log.sh`, `tests/test_playtest_exporter.gd` (+ `.uid`).
- `ui/contact_console.gd`, `demos/ship_consoles.gd`, `sim/contact_network.ail` (+ orbital reply & transit-sync tests).
- `sim/town_governance.ail`, `sim/protocol.ail`, `sim/voyage_events.ail`, `data/ai/event_library.json`, `ui/town_council_panel.gd` (+ policy entrenchment, reversal, breach & Gate 7 tests).
- Updated combined macOS `--dev` build in `gs://stapledons-voyage-dev-builds/macos/latest.json`.

---

## Verification log

Pinned to `main` @ `312cc64c` (2026-12-11):

| # | Claim | Command / Source | Result |
|---|---|---|---|
| **V1** | `AiSettings.key_source(p)` checks `OS.get_environment(KEY_ENV[p])` before `key_path(p)`, causing saved in-game keys to be ignored whenever `GOOGLE_API_KEY` is set in env; pinned by `tests/test_ai_settings.gd:119`. | `read_file ui/settings/ai_settings.gd:81-86` & `grep -n "key_source" tests/test_ai_settings.gd` | Line 82 returns `"env"` before line 84 checks `"file"`; test line 119 asserts `"the env var wins over the file"`. |
| **V2** | `AiBridge.LIVE_WRAP` sets `GOOGLE_APPLICATION_CREDENTIALS=/nonexistent` while passing real `HOME="$h"` without `GOOGLE_GENAI_USE_VERTEXAI=false` or `CLOUDSDK_CONFIG=/nonexistent`. | `read_file bridge/ai_bridge.gd:78` | Verified verbatim on line 78. |
| **V3** | `sim/ai.ail` requires `validEntityId` (`<= 32` chars) and `weekOk` (`1..7` decimal digits) for `kind == "feed"`, whereas `OrbitalVisualPlate` passes `"week": scene_stage` (e.g. `"arrival"`) and `entity_id` `"orbital_" + slug + "_" + regime` (`> 32` chars). | `read_file sim/ai.ail:106-140` & `ui/orbital_visual_plate.gd:223-225,320-335` | `sim/ai.ail:133` returns `Some("ai_bad_key")`; `_pending_ai_key` has no refusal or timeout reset. |
| **V4** | `AiBridge.PRIORITY` and `TIMEOUT_MS` omit `"feed"`, so `AiBridge.request()` rejects `"feed"` requests at line 167. | `read_file bridge/ai_bridge.gd:43-44,164-170` | `PRIORITY = {"text": 0, "voice": 1, "portrait": 2, "avatar": 2}`; `"feed"` missing. |
| **V5** | `ai/provider.ail` `purposes()` omits `"feed"`, causing `requestError(r)` at line 142 to return `bad_request` on every `"feed"` job. | `read_file ai/provider.ail:57,141-143` | `purposes()` has 7 items, `"feed"` absent. |
| **V6** | Mark's `STAPLE_GOOGLE_API_KEY` (`AQ...`, 53 chars) passes `ai/check.ail` (`{"check":"gemini","status":"ok"}`, HTTP 200, 70 models incl. `models/gemini-nano-banana-3`), and live `gemini-nano-banana-3:generateContent` returns `inlineData.mimeType = "image/jpeg"` + `thoughtSignature`, which `ai/reply.ail:159,211` rejects as `bad_output` (`image/png`-only). | Live attended probe against `ai/check.ail` & `generativelanguage.googleapis.com/v1beta/models/gemini-nano-banana-3:generateContent` | HTTP 200, `finish: STOP`, `mimeType: "image/jpeg"`, `813,964` base64 chars; `ai/service.ail` returned `code: "bad_output"`. |
| **V7** | `project.godot` has 25 lines and no `enable_file_logging=true`; `demos/benchmark_upload.gd:47-57` provides the existing non-blocking `Thread` + Perl `alarm 60` `gcloud storage cp` pattern. | `read_file project.godot` & `demos/benchmark_upload.gd` | Confirmed. |
| **V8** | Opening Contact via `demos/ship_consoles.gd:611-614` never syncs active transit telemetry, so `ContactConsole` displays `"DEEP-SPACE CONTACT · STANDING BY IN EARTH ORBIT"` while cruising at `γ 7.09` / `Earth +1331.07 yr` to `syn1:29`. | `read_file demos/ship_consoles.gd:611-614,1916-1923` & Mark's playtest screenshot `uploaded_media_1797010545262.jpg` | Confirmed in code and screenshot. |
| **V9** | `ContactConsole` hides 5 tabs under `Detailed 5-Pane Signal Console` (`ui/contact_console.gd:131-172`), and `_sync_event_deck_visibility()` (`demos/ship_consoles.gd:1793-1805`) leaves `VoyageEventCard` modal trapped behind `ContactDeckPanel`. | `read_file ui/contact_console.gd:131-172`, `demos/ship_consoles.gd:1793-1805` & `uploaded_media_1797010545262.jpg` | Confirmed in code and screenshot. |
| **V10** | `ContactConsole.send_composed_transmission()` (`ui/contact_console.gd:1237-1288`) and `_forward_contact_action_to_sim` (`demos/ship_consoles.gd:1551-1553`) emit no alien reply, blueprint unlock, or `VoyageEventDeck` dispatch. | `read_file ui/contact_console.gd:1237-1288` & `demos/ship_consoles.gd:1551-1553` | Confirmed. |
| **V11** | `setCurriculum` and `setBirthPolicy` in `sim/town_governance.ail:574-593` mutate `TownState` with zero entrenchment or reversal trust cost, and `TownState` (`:164-188`) has no `FirstContactPolicy` or `InfoTransparencyPolicy`. | `read_file sim/town_governance.ail:164-188,574-593` | Confirmed. |
| **V12** | `sim/voyage_events.ail` (`2,198` LOC) supports `PacingContext` conditioned on `primaryCurriculum`, `inEarthBeam`, `cruiseGamma`, `moodPct`, and living `FeaturedVoice` reactions, ready for policy-charter conditioning. | `read_file sim/voyage_events.ail:106-167` | Confirmed. |
