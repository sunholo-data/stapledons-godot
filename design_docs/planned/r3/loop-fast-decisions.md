# R3-LOOP-FAST-DECISIONS: Fast typed decisions via Gemini Decision 2 (multimodal, optional)

**Status:** Planned (DS2 design doc, awaiting Mark's approval and answers to OQ-D1..OQ-D6). Created 2026-12-20 for handover roadmap W4 (D-239, LL-27).
**Release:** r3 (loop lab, `play/loop-lab`) · **Milestone:** W4 (`DS1`, `DS2`, `DS3`) of `design_docs/planned/r3/loop-lab-roadmap.md` (`f1dbed5f`); [R1 foundations](https://github.com/sunholo-data/stapledons-design/blob/main/roadmap/r1-foundations.md) has no row for this optional AI stream yet.
**Priority:** P2 (optional stream). Does not block W1, W2, W3.1–W3.5, or W5; game integration (DS2) waits for Mark's approval of this doc and for LL-26 (W3.6).
**Implements:**
- Ledger **D-239** (fast typed decisions via Gemini Decision 2, multimodal, optional, recorded D-7 input, offline fallback, spend ceiling).
- Ledger **D-7** (AI outputs enter the sim strictly as recorded inputs with deterministic offline fallback; AI calls stay outside the sim tick).
- Ledger **D-67 / D-68** (in-world voice only; firewall: AI inputs are built from `View` only, never hidden truth).
- Ledger **D-238** / LL-26 (W3.6 unasked advisor & Archive interjections — first user a).
- Ledger **D-236** / D-237 (W3.1 crew talk & Log threads — first user b).
- Ledger **D-235** / LL-25 (W2 model-picture vs. belief consistency check — first user c, multimodal image input).
- `CLAUDE.md` gate 6 (determinism) & gate 7 ([strategy-playtest-and-spire-director.md](strategy-playtest-and-spire-director.md): diegetic Spire-coupled AI pacing, no director UI, sim-legal pre-authored candidates only).
- **Canon refs (`sunholo-data/stapledons-design`):** [vision/core-pillars.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md), [features/next/archive-voice.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/archive-voice.md) §§4–7 (Archive never contradicts an instrument, keeps the secret), [vision/living-worlds.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/living-worlds.md) §1 (no picture from light-years away; orbital views photometric). *(No canon text is copied here; W4 is an implementation mechanism and requires no canon change.)*
**Depends on:**
- `sunholo/decisions` `0.4.0` (pinned in `sim/ailang.lock`, not yet declared in `sim/ailang.toml` or `ai/ailang.toml`; cached source inspected at `.../runtime/cache/registry/sunholo/decisions/0.4.0/`). DS1 upgrades it to **`0.5.0`** in a fresh clone of `sunholo-data/ailang-packages`.
- AILANG **v1.0.0** (`runtime/bin/ailang`).
- W3.6 (LL-26) for interjection live integration; W3.1 (`chat.ail`) for crew reply selection; W2 (`picture.ail` + rendered picture files) for image checks.
- Live benchmark (DS3) requires Mark's approval of DS2, an unsandboxed key injected via the `onepassword-vault` skill (`GOOGLE_API_KEY`, plus optional `OPENROUTER_API_KEY`), and stays capped at **US$2.00**.
**Estimated:** ~950–1,400 LOC (code + tests) across 3 implementation sub-milestones (DS1 package ~400–550 LOC, DS2 game seam ~350–550 LOC, DS3 benchmark harness ~200–300 LOC). Zero `GameState` fields added (stays at 42).
**Evidence:** every codebase and API claim has a row in the [Verification log](#verification-log), pinned to `07284c80` (branch `design/loop-fast-decisions`, based on `origin/play/loop-lab`) and roadmap `f1dbed5f`.

## Game vision alignment

Scored against `sunholo-data/stapledons-design` `vision/core-pillars.md` (format of [loop-search-and-advisors.md](loop-search-and-advisors.md)).

| Pillar | Relevance | Score | Notes |
|---|---:|---:|---|
| Choices Are Final | + | +1 | Every typed decision only picks among pre-authored, sim-legal candidates (`D-7` recorded input) or flags an image defect; it never chooses for the captain, never undoes a commit, and never changes simulation outcomes on replay. |
| The Game Doesn't Judge | ++ | +1 | Zero "recommended option" flags, zero director UI (gate 7). Decision probabilities stay internal to candidate selection and QA image screening; the only risk is an interjection trigger feeling nudgy — mitigated by cooldowns (`>= 2.0` ship years in `interject.ail`) and pure View triggers. |
| Time Has Emotional Weight | 0 | 0 | No clock rules or aging mechanics change. Faster decisions (~hundreds of ms vs. seconds on chat LLMs) reduce wait friction without shortening diegetic ship/Earth time. |
| The Ship Is Home | ++ | +2 | Directly supports W3.6 (proactive Archive/crew interjections that feel alive) and W3.1 (in-character crew reply tone/topic selection), bounded to the ship's known `View` records. |
| Grounded Strangeness | + | +1 | Multimodal picture checks (W2) catch unphysical artifacts — e.g., recognisable Earth geography on an alien world (`picture.ail` `/2` bug) or Sun-white lighting under a K-dwarf (`picture.ail` `/3` bug) — before the player sees them. |
| We Are Not Built For This | 0 | 0 | Preserves human friction and advisor agendas; never automates governance or smooths away crew strain. |
| Hard sci-fi authenticity (spec) | + | +1 | No physics formulas live here. Image consistency checks enforce photometric/spectral-tint fidelity against `WorldLookView` buckets (`star`, `tint`, `life`, `air`, `cover`). |
| **Net** | — | **+6** | **Go.** No negative pillar scores. Purely optional, offline-safe, firewall-clean. |

**Decision quality & gate 7 check:**
- **Strategy-first UX:** `DECISIONS=live` runs asynchronously outside the sim tick (ADR 0001) and never blocks `0 ms` hotkey/mouse navigation; if a decision call has not landed or fails, the deterministic pure-AILANG fallback answers immediately.
- **Meier/Johnson structure:** fast typed decisions never alter cost numbers on a card (`D-21`), never hide currencies, and never invent a dominant choice. They select *which pre-authored diegetic line plays* or *whether a generated picture matches its `WorldLookView` conditions*.
- **Goodhart-safe evaluation:** DS3 measures technical fidelity (latency, cost, agreement, calibration on labeled moments) — never a scalar "fun KPI".
- **Diegetic Spire-coupled AI:** W3.6 interjections are restricted strictly to `candidatePool` (`recall`, `point`, `doubt`, `spire`) built from `View` + ship records; fourth-wall Director/Orchestrator strings remain barred by `voice.accept`.

## Problem

1. **No fast, multimodal typed-decision path exists in the game today.**
   - `sim/ailang.lock` pins `sunholo/decisions` `0.4.0` (V2), which is **not** declared in `sim/ailang.toml` or `ai/ailang.toml` (V3) and **not** imported by any module in the repo (V4).
   - `sunholo/decisions` `0.4.0` (`decide.ail`, 949 LOC) binds only TypeSafe Jev (`OpenRouter` and `TypeSafeDirect`), is **text-only** (`state: Json`), and has no Google Gemini transport (V5).
2. **Existing live AI calls use generative chat LLMs for bounded judgements.**
   - `data/ai/models.json` and `data/ai/routing.json` route `text` through `openrouter:mistralai/mistral-nemo` or `gemini-2.5-flash` (V7). Even with `questionsToJsonSchema`, a chat LLM emits output tokens, takes longer, lacks calibrated probabilities (so `decideOrFallback` rightly forces degraded `confidence = 0.0`), and bills output tokens (`gemini-2.5-flash` listed at `$0.30/MTok` in, `$2.50/MTok` out in `data/ai/prices.json`, V7).
3. **Three upcoming W2/W3 features want fast, cheap, calibrated yes/no (`noul`), `choice`, and `score` judgements — one of them multimodal:**
   - **W3.6 (D-238):** choosing whether an advisor/Archive speaks unasked and which pre-authored candidate in `interject.ail`'s `candidatePool` plays (currently pure hash `pickCandidatePure`).
   - **W3.1 (D-236):** choosing the tone/template slot for a crew member's reply from `View` state and recent thread history.
   - **W2 (D-235):** checking whether a generated world picture actually matches `WorldLookView` / `picture.ail` buckets — preventing regressions of the real `/2` (Earth geography on an alien world) and `/3` (Sun-white K-star daylight) defects recorded in `sim/loop/picture.ail:30-33` (V6).

### Verified Google API facts vs. unconfirmed gaps (official Google sources only)

Per W4 / D-239, API facts were checked against official Google domains (`blog.google`, `codelabs.developers.google.com`, `ai.google.dev`) via `search_web` (no outbound `curl` in sandbox). Facts appearing only on third-party sites are explicitly flagged **unconfirmed**.

| Fact | Status | Source & Notes |
|---|---|---|
| Announcement date: Gemini Decisions API (Decision 1) Nov 11, 2026; **Gemini Decision 2** (`gemini-decision-2`) Dec 15, 2026 | **Verified (Google)** | `blog.google` announcements (`gemini-decisions-api`, `gemini-decision-2`) — V10, V11. |
| Endpoint: `POST https://generativelanguage.googleapis.com/v1beta/decisions` | **Verified (Google)** | `ai.google.dev` & `codelabs.developers.google.com` — V12, V13. |
| Auth header: `x-goog-api-key: <key>` (Python SDK uses `api_version="v1beta"`) | **Verified (Google)** | `ai.google.dev` & `codelabs.developers.google.com` — V12, V13. |
| Model IDs: `"gemini-decision-1"`, `"gemini-decision-2"` | **Verified (Google)** | `ai.google.dev` & `blog.google` — V11, V12. |
| Question types: `noul` (yes/no probability + confidence), `choice` (2–255 options), `score` (2–255 ordered rubric levels; expected score + spread-aware confidence) | **Verified (Google)** | `ai.google.dev` & `codelabs.developers.google.com` — V12, V13. |
| Multimodal shared input: text, images, audio, video, PDFs; up to **262,144 input tokens** and up to **1,000 independent questions** per request; zero output tokens | **Verified (Google)** | `blog.google` & `ai.google.dev` — V10, V11, V12. |
| Pricing: **$0.10 per 1M input tokens**, **$0.00 output tokens** (shared input billed once per request) | **Verified (Google blog snippet)** | `blog.google` `gemini-decision-2` announcement — V11. *(Re-verify exact tier/billing page & image token formula on `ai.google.dev` before editing `data/ai/prices.json`.)* |
| Response usage fields: `usage.total_input_tokens`, `usage.total_output_tokens`, `usage.total_tokens`, `usage.input_tokens_by_modality[]` | **Verified (Google)** | `ai.google.dev` (`usage` schema) — V14. *(One snippet showed `usageMetadata`; DS1 MUST pin against a live response fixture.)* |
| Inline payload ceiling: 100 MB per request (50 MB PDFs), real image MIME types (`image/jpeg`, `image/png`, `image/webp`) | **Verified (Google snippet)** | `ai.google.dev` / `google.com` — V14. *(Re-check per-image token cost & exact REST block key before shipping DS1.)* |
| **Exact REST multimodal `input` block shape** (`{"inline_data": {"mime_type", "data"}}` vs `{"type": "image", "mime_type", "data"}`) | **Unconfirmed / conflicting** | Search excerpts showed both shapes (and `{"type": "document", "data", "mime_type"}` in SDK) — V15. **Must verify against live `POST /v1beta/decisions` before publishing DS1.** |
| **Exact REST `noul` boundary field names** (`criteria.true`/`false` vs `criteria.true_description`/`false_description`) and `choice`/`score` keys (`criteria` vs `options`/`levels`) | **Unconfirmed / conflicting** | Official `ai.google.dev` snippets show `criteria.true_description`/`false_description`, `criteria` map for `choice`, `criteria` list for `score`; TypeSafe Jev uses `criteria.true`/`false` — V15. **Pin with live fixture in DS1.** |
| Latency **120–170 ms** end-to-end | **Unconfirmed (3rd-party)** | Reported by third-party summaries (`apidog.com`, `rezolve.ai`), not directly confirmed on primary Google doc text in this sandbox — V16. **Measure directly in DS3.** |
| Free-tier rate limits (**200 RPM, 50,000 TPM, 10,000 RPD**) & free-tier data-usage terms | **Unconfirmed (3rd-party)** | Reported on `apidog.com` / `marktechpost.com` — V16. Never rely on free tier for player data; confirm AI Studio paid-tier status with Mark's key. |

## Goals and non-goals

**Goals:**
1. Extend `sunholo/decisions` from `0.4.0` to `0.5.0` with a first-class Gemini Decision 2 transport + multimodal image inputs while preserving every existing TypeSafe Jev / OpenRouter / `Noul` / `Choice` / `Score` / `NoulR` / `ChoiceR` / `ScoreR` / `decideOrFallback` / analytics export.
2. Add an optional, D-68-firewall-clean, D-7-recorded fast-decision path for `sim/loop/` with deterministic offline fallback and `DECISIONS=live|off` (default `off`).
3. Enforce spend under the existing single per-game `US$2.00` ceiling (`ai/spend.ail` nano-dollar ledger) and keep live calls strictly inside `tools/ai_live_guard.sh` isolation (`env -i`, `--ai-no-adc`, 0600 key files, allowed domains only).
4. Define concrete schemas, cut points, and fallback behaviour for the three first users: W3.6 interjections, W3.1 crew reply choice, and W2 model-picture consistency checks.
5. Define a hard-capped (`US$2.00`) DS3 benchmark measuring p50/p95 latency, cost/decision, agreement, and calibration across Decision 2, `std/ai` Gemini chat (`gemini-2.5-flash`), and Jev/OpenRouter (`typesafe/jev-1.13`).

**Non-goals:**
- No prose generation in `sunholo/decisions` (prose stays on `std/ai` / `ai/voice.ail`, validated by `voice.accept`).
- No replacing the ship's physics, probabilities, or numbers (`D-21`: instruments own numbers).
- No new `GameState` fields (stays at 42 fields; VM register limit).
- No silent fallback to uncalibrated chat LLM confidence (`decideOrFallback` keeps degraded `confidence = 0.0`).
- No compatibility flags or legacy modes (`D-224`).
- No paid API calls, no edits to `ailang-packages`, and no code edits in this DS2 design task.
- No audio/video/PDF inputs in DS1–DS2 (out of scope until a game user needs them; DS1 leaves `InputPart` extensible).

## Design

One sentence: **A pure `View -> DecisionRequest` builder in `sim/loop/` produces typed, D-68-clean decision asks; an isolated I/O shell in `ai/` sends them to `sunholo/decisions` `0.5.0` (`GeminiDecision`) under the shared `ai/spend.ail` ceiling; validated answers return solely as recorded `D-7` inputs with deterministic pure-AILANG fallbacks when `DECISIONS=off`, offline, or rejected.**

### Architecture & firewall flow

```mermaid
flowchart LR
  subgraph PURE["sim/loop/ (pure, --strict-bytecode, D-68 clean)"]
    V["View (no truth!)"]
    B["decisions.ail: View -> DecisionRequest"]
    F["Offline deterministic fallback"]
    R["Validate & record D-7 DecisionInput"]
  end
  subgraph SHELL["ai/ (effectful I/O shell, env -i, --ai-no-adc)"]
    S["ai/decisions.ail / ai/service.ail"]
    L["ai/spend.ail (US$2.00 nano-USD ledger)"]
    P["sunholo/decisions 0.5.0 (GeminiDecision)"]
  end
  V --> B
  B -->|DECISIONS=live, NDJSON| S
  S --> L
  L -->|admitted| P
  P -->|POST /v1beta/decisions| G["generativelanguage.googleapis.com"]
  G -->|answers + usage| S
  S -->|recorded JSON| R
  L -->|budget refused| F
  B -->|DECISIONS=off / error / timeout| F
  F --> R
```

### DS1: `sunholo/decisions` `0.5.0` (fresh clone of `sunholo-data/ailang-packages`)

Do **not** edit the dirty `~/dev/sunholo-data/ailang-packages` checkout; use a fresh clone per roadmap W4. Keep `ailang.toml` effect ceiling at `["Net", "Env", "IO"]` (no `Clock` — `retryAfterMs` stays pure).

1. **Additive types & transport (keeping 0.4.0 intact):**
   - Extend `Transport` with a third constructor:
     ```ailang
     export type Transport =
       | OpenRouter        -- OPENROUTER_API_KEY, "typesafe/jev-1.13", Broadcast-traced, usage.cost
       | TypeSafeDirect    -- TYPESAFE_API_KEY, "jev-latest" | "jev-preview"
       | GeminiDecision    -- GOOGLE_API_KEY (or GEMINI_API_KEY fallback? see OQ-D1), "gemini-decision-2" | "gemini-decision-1"
     ```
     `defaultModel(GeminiDecision) = "gemini-decision-2"`.
     *Note:* adding a constructor to `Transport` is a breaking change for exhaustive matches on `Transport` (document in `CHANGELOG.md` and set `[release] kind = "breaking"` or follow `ailang pkg quality` guidance; existing `decide`, `decideDirect`, `decideOrFallback` callers remain source-compatible).
   - Add multimodal input ADT (preserving `buildRequest(model, state, questions)` unchanged for Jev/OpenRouter):
     ```ailang
     export type InputPart =
       | TextPart(string)
       | ImagePart({ mimeType: string, dataBase64: string })   -- validated: image/jpeg | image/png | image/webp
     ```
   - Pure MIME & size validation helper (`validateParts(parts: [InputPart]) -> Result[[InputPart], DecideError]`): rejects empty MIME, generic `application/octet-stream`, non-image MIME, and payload > conservative cap (e.g. 20 MB per image; official limit cited at 100 MB/request).
2. **Gemini wire builders & parsers (pure, fixture-pinned):**
   - `buildGeminiRequest(model: string, parts: [InputPart], questions: [{ name: string, q: Question }]) -> Result[string, DecideError]`
     - Single text part simplifies to `"input": "<text>"` (or array — pin against live fixture in DS1).
     - Multimodal parts serialize using the **live-verified** REST content-block shape (resolving the `inline_data` vs `type: "image"` conflict above before tagging `0.5.0`!).
     - Maps `Noul`/`NoulR` → `type: "noul"`, `Choice`/`ChoiceR` → `type: "choice"`, `Score`/`ScoreR` → `type: "score"`, using live-verified `criteria` keys (`true`/`false` vs `true_description`/`false_description`).
   - `parseGeminiAnswers(body: string, questions: [{ name: string, q: Question }]) -> Result[Decision, DecideError]`
     - Reads `answers.<name>` into existing `NoulA` / `ChoiceA` / `ScoreA` (same distributions & confidence fields; `model` defaults to requested model id when omitted on the wire; `id` from wire or `""`).
     - Reads `usage.total_input_tokens`, `usage.total_output_tokens` (asserted `0` in test fixtures; never fail on missing optional fields), and stores optional `input_tokens_by_modality` breakdown if useful in a non-breaking helper or metadata field.
     - `Decision.cost_usd = 0.0` (Gemini wire returns no billed USD), so `listPriceUsdFor(GeminiDecision, d)` computes `input_tokens * 0.0000001` (`$0.10 / 1M` input tokens, provisional pending billing-page check). Keep existing `listPriceUsd(d)` untouched for Jev (`$0.042 / 1M`) so 0.4.0 callers see zero drift!
3. **Effectful functions (`! {Net, Env}`):**
   - `decideGemini(model: string, parts: [InputPart], questions: ...) -> Result[Decision, DecideError] ! {Net, Env}`
   - `decideGeminiWith(endpoint: string, apiKey: string, model: string, parts: [InputPart], questions: ...) -> Result[Decision, DecideError] ! {Net, Env}`
     - Sends `POST https://generativelanguage.googleapis.com/v1beta/decisions`
     - Headers: `x-goog-api-key: <key>`, `Content-Type: application/json`, `x-sunholo-sdk: sunholo-decisions/0.5.0`
     - `decideVia(GeminiDecision, model, state, qs)` wraps `encode(state)` as `[TextPart(encode(state))]` and calls `decideGemini`.
     - `decideOrFallbackVia(GeminiDecision, ...)` keeps the existing OpenRouter chat fallback when `OPENROUTER_API_KEY` is present; degraded confidence remains forced to `0.0`.
4. **Tests & publish checklist (DS1):**
   - Pure unit tests in `decide_test.ail` (offline, zero network):
     - `buildGeminiRequest` for text-only, text+image, `Noul`/`NoulR`, `Choice`/`ChoiceR`, `Score`/`ScoreR`;
     - `validateParts` rejecting bad MIME / empty base64 / oversized image;
     - `parseGeminiAnswers` against **live-captured** redacted fixtures (`gemini_noul.json`, `gemini_choice.json`, `gemini_score.json`, `gemini_image.json`, plus malformed bodies & missing answer);
     - `listPriceUsdFor(GeminiDecision, d)` exact math;
     - All 33 existing 0.4.0 tests green (`OpenRouter`, `TypeSafeDirect`, `detect`, `compositeScore`, `featuresOf`, `noulSpread`, `choiceVotes`, `retryable`).
   - Run `ailang test --package`, `_smoke.ail`, `ailang pkg quality .` (zero gates), bump `CHANGELOG.md`, publish `sunholo/decisions` `0.5.0` (standing approval per W4).
   - Game side pins `"sunholo/decisions" = "0.5.0"` in `ai/ailang.toml` (NOT `sim/ailang.toml`! Wait: pure question/answer types could live in `sim/loop/decisions.ail` with zero `Net`/`Env` import, OR `sim/loop/decisions.ail` stays dependency-free emitting pure JSON request specs matching `VoiceAsk` — see below! **Keeping `sunholo/decisions` in `ai/ailang.toml` only keeps `sim/` 100% free of `Net`/`Env` effects!**).

### DS2: Game architecture (`sim/loop/` pure builder + `ai/` shell)

1. **Zero `Net`/`Env` in `sim/`.** Mirror the proven `VoiceAsk` / `VoiceReply` pattern (`sim/loop/voice.ail` ↔ `ai/service.ail`):
   - **New pure module `sim/loop/decisions.ail`** (exported in `sim/ailang.toml`, strict-bytecode clean):
     - Imports **only** `./types`, `./picture` (for `Cond`/buckets), `./interject` (for `InterjectCandidate`), and `std/*`. **Never** imports `truth.ail`, `state.ail`, `society.ail`, `cells.ail`, or `worlds/history` (enforced by a new `tools/loop_firewall.sh` rule + negative controls).
     - Defines `DecisionAsk` (purpose, targetId, textState, imageRef `Option[string]` — a path/sha inside `PICTURES_DIR`, never raw bytes inside the kernel — typed question specs, offline fallback id, seed, inputCount) and `DecisionRecord` (purpose, targetId, model, via `"gemini-decision-2" | "openrouter-jev" | "fallback:<m>" | "offline"`, full answers JSON with distributions, inputTokens, outputTokens, costNusd, accepted `bool`, fellBack `bool`).
     - Pure validators for each consumer (reject unknown candidate IDs, missing answers, wrong variants, out-of-range probabilities, or `fellBack` flags) so a tampered or stale recorded decision fails closed to the deterministic offline fallback.
     - Wait: `imageRef` carries only the content key (e.g. `picture.shortKey`), so the `ai/` shell resolves the PNG/JPEG bytes on disk and base64-encodes them; `sim/` never touches `FS`.
2. **Effectful shell in `ai/` (`ai/decisions.ail` + `ai/ailang.toml` pin `"sunholo/decisions" = "0.5.0"`):**
   - Exposes a dedicated NDJSON entry or request kind `"decision"` inside `ai/service.ail` (or sibling `ai/decisions_service.ail` sharing `ai/spend.ail` ledger file `<dir>/cache/usage.ndjson`).
   - **Spend & pricing:** add `"gemini-decision-2": {"in_per_mtok": 0.10, "out_per_mtok": 0.0}` to `data/ai/prices.json` (once DS1 confirms exact billing), add `"decision"` to `ai/route.ail` `aiKinds` (routes: `gemini` → `gemini-decision-2`, optional fallback `openrouter` → `typesafe/jev-1.13`), and call `spend.admit(ledger, worstCaseNusd)` **before** every HTTP call. Worst-case estimate uses input byte length → conservative token bound + fixed image token ceiling (e.g., 1,500 tokens/image, verified in DS3) so a call can never overshoot `CEILING` (default `US$2.00` in `mk/loop-tui.mk`).
   - **Key & sandbox hygiene (`tools/ai_live_guard.sh`):** extend `tools/loop_voices.sh` (or pair it with `tools/loop_decisions.sh` under the exact same rule F in `ai_live_guard.sh`):
     - `env -i PATH="$PATH" HOME="$HOME" GOOGLE_APPLICATION_CREDENTIALS=/nonexistent GOOGLE_GENAI_USE_VERTEXAI=false CLOUDSDK_CONFIG=/nonexistent AI_LIVE=1 ...`
     - `--ai-no-adc`, `--net-allow-domains generativelanguage.googleapis.com,openrouter.ai`, `--net-timeout 15s`, `--net-max-bytes 2MB` (Decision 2 returns tiny JSON, zero output text).
     - Key read from saved app file (`ai_key_gemini` / `ai_key_openrouter`, W16-1 `file > env`) or env copied to a `0600` temp file deleted on trap. **Never** on command line, never logged.
     - Note: check `ai/service.ail` `text_only` flag — `decision` (text) runs even with `text_only=true`; `decision_image` (W2 picture check) runs only when `PICTURES != off`.
3. **Run option `DECISIONS=live|off` (`mk/loop-tui.mk`):**
   - Default: **`DECISIONS ?= off`** (offline, CI, tests, and replays send zero bytes and never read keys).
   - Attended play: `make play VOICES=live DECISIONS=live` (or `DECISIONS=live` standalone; `CEILING ?= 2.00` covers voices + pictures + decisions combined!).
   - Guarded identically to `VOICES=live`: requires `[ -t 0 ] && [ -t 1 ]` and a present key; otherwise prints a one-line notice and stays `offline`.
4. **D-7 recording & replay (`sim/loop/record.ail`):**
   - No `GameState` fields added (stays at 42).
   - Record every accepted or fallback decision as an additive NDJSON line in the run file (either a new optional `kind: "decision"` record line tied to `inputIndex` or an optional `decision` field on `record.Input` — preferred: **separate `{"kind":"decision","at":<n>,...}` line** so `Input` stays lean and `record.ail`'s `decodeLines` already ignores unknown line kinds safely? Wait — per **D-224**, no legacy compat flags; bump `rulesFingerprint` once when wiring DS2 and record full `DecisionRecord` with distribution so replays are byte-identical offline and re-auditable under D6!).
   - Every replay asserts byte-identical output with zero network access and zero key present.

### First three consumers: concrete question schemas & cut points

Per `sunholo/decisions` rule D4, **no default thresholds live in the package** — every cut point below is a named Design constant in `sim/loop/decisions.ail` and tunable without republishing `sunholo/decisions`.

#### (a) W3.6 — Unasked advisor / Archive interjection pick (D-238, LL-26)

*Context (View-only, D-68):* trigger id (from `interject.eligibleTriggers`), recent `View.recent` event summaries (no digits leaked beyond View), ship/Earth clock ratio, `memoryHealth` band, crew mood/trust labels (words, never hidden numbers per `archive-crew-trust.md`), and the sim-legal `candidatePool` (2–5 entries: `recall`, `point`, `doubt`, `spire`).

| Question name | Type | Instructions / Options | Consumer rule & fallback |
|---|---|---|---|
| `should_speak` | `NoulR` | Does this moment genuinely merit an unasked interjection right now without interrupting the captain needlessly? (`yes`: timely gap/warning/contradiction; `no`: routine or repetitive.) | `detect(a, presentAt=0.60, absentAt=0.35)`. `Absent` → suppress (unless trigger is mandatory new-candidate alert); `Uncertain` or error → pure cooldown rule. |
| `pick_candidate` | `ChoiceR` | One option per legal `c.id` in `candidatePool`, `desc` = `{kind, lineSummary}` (exact sim-legal ids only). | `gate(a, minConfidence=0.45)`. `Act(id)` → passed to `interject.resolveInterjectPick` as `LivePick{candidateId: id, text: None, via: "gemini-decision-2"}` (invalid id automatically falls back!). `Escalate` / error → `pickCandidatePure`. |
| `tone_urgency` | `Score` | 4 ordered levels: `["0: quiet aside", "1: calm observation", "2: pointed caution", "3: urgent warning"]`. | Logged in `DecisionRecord` for calibration & future UI emphasis (never blocks skips: `stopsSkip` stays `false`). |

#### (b) W3.1 — Crew reply choice / tone selection (D-236)

*Context (View-only, D-68):* speaker's named crew role, OCEAN / D-220 5-trait profile words, current mood/calm/trust bands, department state summary, last 3 thread turns, and the captain's typed message (capped at 400 chars, screened for prompt-injection before display).

| Question name | Type | Instructions / Options | Consumer rule & fallback |
|---|---|---|---|
| `topic` | `Choice` | `["nav_risk", "lifespan_time", "earth_news", "finds_science", "morale_ship", "personal", "off_topic"]` | Routes which authored template bank (or wording prompt slice) answers. `gate(a, 0.50)`; `Escalate` → `"general"`. |
| `tone` | `Choice` | `["warm", "measured", "guarded", "frank", "strained"]` | Selects mood-consistent reply variant **without** modifying trust or morale (respecting W3.1 rule: trust/morale side-effect stays an open question for Mark!). `gate(a, 0.45)`; `Escalate` → crew's deterministic mood tone. |
| `asks_truth_leak` | `NoulR` | Is the captain asking about facts the ship has not yet measured (future arrivals, unvisited interiors, hidden galaxy counts)? | `detect(a, 0.65, 0.30)`. `Present` → steer reply bank to `"only what our light shows"` (`D-68`). |
| `reply_candidate` | `Choice` | Pre-authored sim-legal reply template IDs (`2..8` options) matching speaker + mood + topic. | `gate(a, 0.40)`. Recorded as `D-7` input; error/timeout → deterministic hash over the same pool. |

#### (c) W2 — Model-picture vs. belief consistency check (D-235, LL-25; **multimodal**)

*Context:* `ImagePart` (the baked PNG/JPEG of the orbital model picture, resized ≤ 1,024 px, `image/png` or `image/jpeg`) + `TextPart` containing the canonical `picture.ail` `Cond` buckets (`star`, `tint`, `light`, `size`, `spin`, `life`, `air`, `cover`, `traits`) and **zero** hidden truth fields.

| Question name | Type | Instructions / Options | Consumer rule & fallback |
|---|---|---|---|
| `earth_leak` | `NoulR` | Does the planet show recognisable Earth geography (continents like Africa/Europe/Americas) or modern Earth-like city layouts when the world is an alien world? (`yes`: recognisable Earth; `no`: alien/unfamiliar landmasses.) | `detect(a, 0.65, 0.25)`. `Present` → quarantine image (flag `picture_flagged`, show caption/fallback, never silently display; prevents `picture.ail` `/2` bug). |
| `night_lights_honest` | `NoulR` | Are artificial city lights visible on the dark night side? | Expected `false` when `life != "technological"`, `true` when `life == "technological"`. Mismatch at `p >= 0.75` (or `<= 0.25` for technological) → flag! |
| `star_tint_match` | `Choice` | `["deep_orange_red", "orange", "warm_peach", "white_sunlight", "cool_blue_white", "indeterminate"]` | Compare against `Cond.tint` bucket (`M-*`, `K-late`, `K-early`/`G`, `F`/`A`). Catches the `picture.ail` `/3` bug (Sun-white clouds on an M/K star) when mismatch confidence ≥ `0.65`. |
| `atmosphere_plausible` | `Noul` | Does the image show a whole planet disc against black space with no text labels, UI frame, lens flare, or spacecraft in the foreground? | `detect(a, 0.70, 0.40)`. `Absent` → flag as presentation defect. |
| `consistency` | `Score` | 5 ordered levels: `["0: contradicts conditions", "1: major mismatch", "2: minor mismatch", "3: plausible match", "4: strong match"]`. | Recorded alongside the picture's `shortKey` in a local audit log; `expectedScore < 2.0` flags the picture for Mark's review before pinning into the shared corpus. |

*Note:* W2 image check runs **once per newly painted or un-audited picture key** (cached by `sha256` of `(pictureKey, schemaVersion, modelId)`), so a cached corpus world costs `$0.00` on replay and repeat visits.

### DS3: Benchmark plan (capped at **US$2.00**)

**Gate:** Do **not** execute DS3 until Mark approves DS2 and provides an unsandboxed key via the `onepassword-vault` skill (`op run` / `op read`, **never** printed, logged, or committed; note the ambient `GOOGLE_API_KEY` was previously observed invalid per roadmap W4).

1. **Arms compared (identical question lists & golden moments):**
   - **Arm A:** `gemini-decision-2` via `sunholo/decisions` `0.5.0` (`POST /v1beta/decisions`).
   - **Arm B:** current `std/ai` Gemini chat path (`gemini-2.5-flash`, `data/ai/models.json`) using `questionsToJsonSchema` + `parseFallback`.
   - **Arm C (optional, if `OPENROUTER_API_KEY` is valid):** TypeSafe Jev (`typesafe/jev-1.13`) via OpenRouter (text moments only, since Jev 1.13 is text-only).
2. **Real-moment dataset (frozen local fixture, no hidden truth in prompts):**
   - 15 W3.6 interjection moments (mixed triggers: `sweep_empty`, `dark_lens`, `minds_halved`, `dry_spell`, `milestone`, healthy vs. damaged Archive, high vs. low resonance);
   - 15 W3.1 crew-reply moments (5 crew roles × 3 states: calm, strained, low-trust);
   - 10 W2 world-picture moments (incl. known good pictures + known `/2` Earth-leak and `/3` Sun-white tint bad fixtures if available locally; Arm A only, Arm B if multimodal chat enabled, Arm C skipped).
   - **3 repeats per moment** to measure D6 non-determinism (`noulSpread`, `choiceVotes`).
   - Total budget: ~120 calls × Arm A (`$0.10/MTok` input, zero output → est. `< $0.03`), ~120 calls × Arm B (`$0.30/MTok` in, `$2.50/MTok` out → est. `< $0.25`), ~90 calls × Arm C (`$0.042/MTok` → est. `< $0.01`). **Hard ledger cap: `US$2.00` total across all arms** (stops immediately if headroom runs out).
3. **Metrics reported (in `design_docs/reports/` or follow-up report doc):**
   - Latency: **p50**, **p95**, min/max wall-clock ms (single cold + warm steady state).
   - Cost: billed/estimated **US$ per decision**, `total_input_tokens`, `total_output_tokens` (verify `== 0` for Arm A), `input_tokens_by_modality`.
   - Reliability: HTTP error rate, `BadResponse` / `MissingAnswer` / JSON parse failures, fallback rate.
   - Agreement: pairwise top-choice agreement (%) & Cohen's κ between Arm A, Arm B, Arm C, and Mark/human-labeled golden tags.
   - Consistency & calibration: mean `noulSpread` (`high - low`), `choiceVotes` unanimity %, Brier score on binary W2 `earth_leak` / `night_lights_honest` checks.
4. **Go/no-go decision rule after DS3:**
   - Adopt `gemini-decision-2` as default `DECISIONS=live` backend if p95 latency < Arm B, cost/decision ≤ Arm B, parse failures == 0 on valid HTTP 200, and agreement/Brier ≥ Arm B on labeled moments. Otherwise retain `std/ai` or keep `DECISIONS=off`.

## Acceptance criteria

| ID | Criterion | Check command |
|---|---|---|
| AC-D1 | This doc exists, follows `design_docs/README.md`, and repo hygiene guards pass | `test -f design_docs/planned/r3/loop-fast-decisions.md && make python-guard && make uid-guard && git diff --check` |
| AC-D2 | **(DS1)** `sunholo/decisions` `0.5.0` builds valid Gemini text + image requests, rejects invalid MIME/size, parses live-captured `noul`/`choice`/`score`/`usage` fixtures, and keeps all 0.4.0 exports & tests green | In fresh `ailang-packages/packages/decisions`: `ailang test --package` and `ailang pkg quality .` (zero gates) |
| AC-D3 | **(DS1)** Live fixture confirms REST multimodal `input` block key, `noul`/`choice`/`score` `criteria` keys, and `usage` fields (resolving V15) | `git grep -n "inline_data\|true_description\|total_input_tokens" packages/decisions/decide.ail packages/decisions/fixtures/` (in `ailang-packages`) |
| AC-D4 | **(DS2)** `sim/loop/decisions.ail` is pure, strict-bytecode clean, and adds zero `GameState` fields | `PATH=$PWD/runtime/bin:$PATH ailang check --package sim && make play-quick` (plus `GameState` field count == 42 check) |
| AC-D5 | **(DS2)** D-68 firewall enforces that `sim/loop/decisions.ail` never imports `truth`, `state`, `society`, `cells`, or `worlds/history`, with negative controls | `make loop-firewall` |
| AC-D6 | **(DS2)** `tools/ai_live_guard.sh` passes with `DECISIONS=live` confined to `env -i`, `--ai-no-adc`, allowed domains, and 0600 key files | `sh tools/ai_live_guard.sh && make ai-live-guard-static` |
| AC-D7 | **(DS2)** `DECISIONS=off` (default) replays byte-identically offline with zero network calls; recorded live `DecisionRecord` lines replay byte-identically offline | `make loop-replay-test && make play-replay` |
| AC-D8 | **(DS2)** Invalid `candidateId`, missing answer, wrong variant, or budget refusal falls back cleanly to deterministic offline choice (`fellBack = true`, `stopsSkip = false`) | New `make loop-decisions-test` (`ailang test --strict-bytecode` on `sim/loop/decisions_test.ail`) |
| AC-D9 | **(DS2)** Shared `ai/spend.ail` ledger refuses calls exceeding `CEILING` (default `US$2.00`) | `ailang check --package ai` + strict-VM test in `ai/spend_test.ail` |
| AC-D10 | **(DS3)** Benchmark completes under `US$2.00` total ledger cap, zero printed keys, outputting p50/p95 latency, cost/decision, agreement, and Brier report | Attended DS3 benchmark command (via `onepassword-vault` `op run`, asserting `totals.all <= 2.00` in `<run>/cache/usage.ndjson`) |

## Sub-milestones and estimates

| Milestone | Scope | Est. LOC | Depends on | Status |
|---|---|---:|---|---|
| **DS0 (this doc)** | Verify official Google API facts, write `loop-fast-decisions.md` | doc only | `07284c80`, `f1dbed5f` | Done (awaiting review) |
| **DS1** | `sunholo/decisions` `0.5.0`: `GeminiDecision` transport, `InputPart`, live fixture verification (resolving V15), tests, `CHANGELOG`, `ailang pkg quality`, publish | ~400–550 | Fresh `ailang-packages` clone + key for 1 fixture probe | Planned |
| **DS2** | `sim/loop/decisions.ail` (pure builders + validators + firewall controls), `ai/decisions.ail` shell + `prices.json` + `routing.json` + `DECISIONS=live\|off` + `record.ail` codec + 3 consumer hooks | ~350–550 | DS1 published, Mark's approval of DS2, W3.6 (LL-26), W3.1, W2 | Planned |
| **DS3** | Benchmark harness & report (Decision 2 vs `gemini-2.5-flash` vs `typesafe/jev-1.13`), capped at `US$2.00` | ~200–300 | DS1 + DS2 (or DS1 standalone harness), Mark's approval, `onepassword-vault` key | Planned |

## Risks and mitigations

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| **REST wire-schema mismatch** (`inline_data` vs `type: "image"`, `criteria.true` vs `true_description`, `usage` vs `usageMetadata`) | High | High | Explicitly flagged unconfirmed in V15. Capture one live `POST /v1beta/decisions` request/response fixture in DS1 (cost < `$0.001`) before coding `parseGeminiAnswers` or publishing `0.5.0`. |
| **Dirty `ailang-packages` checkout** has another session's uncommitted edits | Certain | Medium | Always branch and publish DS1 from a **fresh clone** of `sunholo-data/ailang-packages`. |
| **Breaking `Transport` ADT** in `0.5.0` | Medium | Low | Existing repo has zero imports of `sunholo/decisions`; document breaking constructor in `CHANGELOG.md` and keep `decide`/`decideDirect`/`decideOrFallback` signatures unchanged. |
| **Invalid/stale `GOOGLE_API_KEY`** in ambient env (noted in roadmap W4) | High | Medium | DS1/DS3 read keys via `onepassword-vault` (`op run`) or the app's saved key file (`file > env`, W16-1), never printing values; check validity with a single free/tiny probe first. |
| **Free-tier data usage** (search notes free tier may train Google models) | Medium | Medium | Default to paid-tier API key under the `US$2.00` ceiling; document in DS3 report whether the key is paid-tier. |
| **Non-determinism on identical calls** (D6: ±0.04 on Jev; Decision 2 unmeasured yet) | Certain | Medium | Bank full `DecisionRecord` with full distributions (never argmax alone). DS3 runs 3 repeats per moment to measure `noulSpread`/`choiceVotes`. |
| **Image-token cost overrun** in W2 checks | Low | Medium | Enforce conservative pre-call `worstCaseNusd` estimate (cap image dimensions ≤ 1,024 px, cache checks by `(pictureKey, schemaVersion, modelId)`), share the single `US$2.00` `ai/spend.ail` ledger. |
| **`GameState` 42-field VM register limit** | Low | High | W4 adds **zero** fields to `GameState`. All decision records live in run NDJSON files. |
| **Unwanted `Net`/`Env` creeping into `sim/`** | Low | High | Pin `sunholo/decisions` `0.5.0` in `ai/ailang.toml` only, never `sim/ailang.toml`. Keep `sim/loop/decisions.ail` pure and guarded by `make loop-firewall`. |
| **Upstream AILANG defect** while implementing DS1/DS2 | Low | Medium | Per `CLAUDE.md`, shrink to minimal repro and report via `ailang messages` (`--from stapledons_godot`, `AILANG_STORAGE_MESSAGING=gcp`, `AILANG_MESSAGES_PROJECT=ailang-multivac`). |

## Open questions for Mark

1. **OQ-D1 — API key env var name in `sunholo/decisions` `0.5.0`.** `GOOGLE_API_KEY` (matching `tools/loop_voices.sh` and `ai/key.ail`) vs. `GEMINI_API_KEY` (matching Google's `curl` docs).
   - *Recommendation:* read `GOOGLE_API_KEY` first, fall back to `GEMINI_API_KEY` only if unset (documented explicitly; `decideGeminiWith` always accepts an explicit key).
   - *Cost of choosing otherwise:* requiring `GEMINI_API_KEY` alone breaks parity with `tools/loop_voices.sh` and `stapledon.example`; ignoring `GEMINI_API_KEY` surprises external `sunholo/decisions` users.
   - *Default if unanswered:* `GOOGLE_API_KEY` (matching repo convention).
2. **OQ-D2 — Package boundary (`ai/ailang.toml` only vs. also `sim/ailang.toml`).**
   - *Recommendation:* pin `sunholo/decisions` `0.5.0` in `ai/ailang.toml` only; `sim/loop/decisions.ail` emits pure `DecisionAsk` records (mirroring `VoiceAsk`). Zero `Net`/`Env` in `sim/`.
   - *Cost of choosing otherwise:* importing `sunholo/decisions` into `sim/` drags `Net`/`Env` declarations into the sim package's lock graph even if unused.
   - *Default if unanswered:* `ai/ailang.toml` only.
3. **OQ-D3 — Default value of `DECISIONS` in `stapledon` / `stapledon-tern`.**
   - *Recommendation:* keep `DECISIONS=off` in `mk/loop-tui.mk`, CI, and offline play until DS3 reports latency/cost/agreement; flip attended launchers to `DECISIONS=live` only after DS3 passes its go/no-go rule.
   - *Cost of choosing otherwise:* enabling `DECISIONS=live` before DS3 risks shipping slower or worse-calibrated picks before measuring them.
   - *Default if unanswered:* `DECISIONS=off`.
4. **OQ-D4 — W2 flagged-picture behaviour.** When `earth_leak` or `night_lights_honest` or `star_tint_match` flags a generated world picture: hide it immediately behind the caption/fallback, or show it with an in-world "reconstruction unverified" chip?
   - *Recommendation:* quarantine (`picture_flagged`, show caption/nearest clean corpus picture) for `earth_leak` (`p >= 0.65`) and log-only review chip for `star_tint_match` / `consistency < 2.0`.
   - *Cost of choosing otherwise:* hiding on minor tint drift loses useful visuals; showing a leaked Earth breaks canon immersion.
   - *Default if unanswered:* log-only flag + quarantine on `earth_leak` only.
5. **OQ-D5 — Spend cap split between Voices, Pictures, and Decisions.**
   - *Recommendation:* share the single per-game `CEILING` (`US$2.00` default in `mk/loop-tui.mk`) via `ai/spend.ail` — Decision 2 calls cost fractions of a cent, so a separate cap adds clutter.
   - *Cost of choosing otherwise:* two ceilings can confuse the player-facing spend readout in the TUI.
   - *Default if unanswered:* single shared `CEILING`.
6. **OQ-D6 — Live `noul`/`choice` thresholds (`presentAt`, `absentAt`, `minConfidence`).**
   - *Recommendation:* accept the provisional Design constants in §DS2 above (`0.60/0.35`, `0.45`, `0.65/0.25`, etc.) for DS2, then recalibrate once from DS3's labeled real-moment set.
   - *Cost of choosing otherwise:* guessing tighter cuts early causes excessive fallback to offline hash; looser cuts allow weak interjections or false-positive image quarantines.
   - *Default if unanswered:* provisional §DS2 constants.

## Deliverables

- **This file only (DS0/DS2 doc PR):** `design_docs/planned/r3/loop-fast-decisions.md`.
- **Follow-up (after Mark approves DS2):**
  - DS1 PR in `sunholo-data/ailang-packages`: `packages/decisions/` `0.5.0`, live redacted fixtures, `CHANGELOG.md`, published registry artifact.
  - DS2 PR(s) in `sunholo-data/stapledons-godot`: `sim/loop/decisions.ail`, `sim/loop/decisions_test.ail`, `mk/loop-decisions.mk`, `ai/decisions.ail`, `ai/ailang.toml` pin, `data/ai/prices.json` & `data/ai/routing.json` entries, `tools/loop_firewall.sh` & `tools/ai_live_guard.sh` updates, `mk/loop-tui.mk` `DECISIONS=live|off`, `sim/loop/record.ail` codec.
  - DS3 report: latency/cost/agreement/calibration table under `design_docs/reports/`.

## Verification log

Pinned to commit `07284c80` (branch `design/loop-fast-decisions`, tracking `origin/play/loop-lab`) and roadmap `f1dbed5f`.

| # | Claim | Command / Tool | Result |
|---|---|---|---|
| V1 | Branch checked out at `07284c80` (`origin/play/loop-lab`); roadmap W4 read from `f1dbed5f` | `git checkout -B design/loop-fast-decisions origin/play/loop-lab && git rev-parse HEAD`; `git show f1dbed5f:design_docs/planned/r3/loop-lab-roadmap.md` | `07284c80a0f7dd5d371a7653a878cd5c70a9c35c`; W4 section read (D-239, LL-27, DS1/DS2/DS3). |
| V2 | `sim/ailang.lock` pins `sunholo/decisions` `0.4.0` | `read_file sim/ailang.lock` (lines 88–99) | Confirmed: `"name": "sunholo/decisions"`, `"version": "0.4.0"`, exports `["sunholo/decisions/decide"]`, effects `["Env", "IO", "Net"]`. |
| V3 | Neither `sim/ailang.toml` nor `ai/ailang.toml` directly declares `sunholo/decisions` | `read_file sim/ailang.toml`; `read_file ai/ailang.toml` | Confirmed: absent from `[dependencies]` in both files. |
| V4 | No source module imports `sunholo/decisions` today | `git grep -n "sunholo/decisions\|decisions/decide\|decideOrFallback"` | Matches only docs, `.ailang/state/sprints/sprint_R2-CREW.json`, logs, and `sim/ailang.lock`. Zero `.ail` imports. |
| V5 | `sunholo/decisions` `0.4.0` is text-only Jev (`OpenRouter \| TypeSafeDirect`), 949 LOC + 625 LOC tests | `read_file .../runtime/cache/registry/sunholo/decisions/0.4.0/{AGENT.md,ailang.toml,CHANGELOG.md,decide.ail}`; `wc -l` | Confirmed: `decide.ail` = 949 lines, `decide_test.ail` = 625 lines; `Transport = OpenRouter \| TypeSafeDirect`; `state: Json`; `ailang.toml` `[effects] max = ["Net", "Env", "IO"]`, `[release] kind = "breaking"`. |
| V6 | `sim/loop/interject.ail` has 2–5 pre-authored candidates, `minCooldownYears() = 2.0`, `damageThreshold() = 75`, `LivePick`, `stopsSkip = false`; `sim/loop/picture.ail` records `/2` Earth leak & `/3` K-star tint fixes | `read_file sim/loop/interject.ail` (lines 1–424); `read_file sim/loop/picture.ail` (lines 1–300) | Confirmed verbatim. `View` fields verified in `sim/loop/types.ail` (lines 540–899). |
| V7 | `data/ai/models.json`, `routing.json`, `prices.json` define `gemini-2.5-flash` (`$0.30` in / `$2.50` out per MTok) and `openrouter:mistralai/mistral-nemo` | `read_file data/ai/{models,routing,prices}.json` | Confirmed (`prices.json` itself notes list prices are marked `UNVERIFIED` from 2026-10-02). |
| V8 | `ai/spend.ail` uses integer nano-dollars over `["gemini", "openrouter"]` under a single ceiling (`mk/loop-tui.mk` default `CEILING ?= 2.00`); `VOICES ?= off` | `read_file ai/spend.ail`; `read_file mk/loop-tui.mk` (lines 45–80) | Confirmed. `tools/loop_voices.sh` & `tools/ai_live_guard.sh` enforce `env -i`, `--ai-no-adc`, `--net-allow-domains`, 0600 key files, terminal + `VOICES=live`. |
| V9 | Ledger rulings D-7, D-68, D-185, D-217, D-220, D-234..D-239 verified | `git show f1dbed5f:design_docs/stapledon-mission.md \| grep ...` | All cited rows RESOLVED at `f1dbed5f` (D-239 ruled 2026-12-20). |
| V10 | Gemini Decisions API announcement (Nov 11, 2026): multimodal single-pass closed-set API, zero output tokens, up to 1,000 questions, 262,144-token context | `search_web` (`domain: blog.google`, `gemini-decisions-api`) | Verified via official Google blog excerpt (`blog.google/innovation-and-ai/technology/developers-tools/gemini-decisions-api/`). |
| V11 | Gemini Decision 2 announcement (Dec 15, 2026): `gemini-decision-2`, `$0.10 / 1M input tokens`, `$0.00` output tokens, shared input billed once, 262,144 context, up to 1,000 questions | `search_web` (`domain: blog.google`, `gemini-decision-2`) | Verified via official Google blog excerpt (`blog.google/innovation-and-ai/models-and-research/gemini-models/gemini-decision-2/`). *(Note: `search_web` returns summarized excerpts; re-check live pricing page before updating `data/ai/prices.json`.)* |
| V12 | Endpoint `POST https://generativelanguage.googleapis.com/v1beta/decisions`, header `x-goog-api-key`, `model: "gemini-decision-2" \| "gemini-decision-1"`, `noul` / `choice` (2–255) / `score` (2–255) | `search_web` (`domain: ai.google.dev`, `v1beta/decisions`, `x-goog-api-key`) | Verified via official `ai.google.dev` excerpts. |
| V13 | Official codelab `getting-started-with-gemini-decisions-api` exists and uses `POST /v1beta/decisions`, `client.decisions.create(model="gemini-decision-2", ...)`, `noul`/`choice`/`score` | `search_web` (`domain: codelabs.developers.google.com`) | Verified URL returned: `https://codelabs.developers.google.com/getting-started-with-gemini-decisions-api`. |
| V14 | Response `usage` object exposes `total_input_tokens`, `total_output_tokens` (`0`), `total_tokens`, `input_tokens_by_modality[]`; inline payload limit 100 MB (50 MB PDFs), real image MIME types required | `search_web` (`domain: ai.google.dev`, `input_tokens_by_modality`, `inlineData`) | Verified via `ai.google.dev` excerpts (`usageMetadata` appeared in one snippet → pin live fixture in DS1). |
| V15 | **Unconfirmed / conflicting REST field names:** `inline_data: {mime_type, data}` vs `{type: "image", mime_type, data}`; `noul` `criteria.true/false` vs `criteria.true_description/false_description`; `choice`/`score` `criteria` vs `options`/`levels` | Cross-check across V12–V14 `search_web` excerpts | Conflicting across excerpts. **Action:** capture one real `POST /v1beta/decisions` request/response fixture during DS1 before publishing `sunholo/decisions` `0.5.0`. |
| V16 | **Unconfirmed 3rd-party claims:** latency `120–170 ms` and free-tier limits (`200 RPM`, `50k TPM`, `10k RPD`) | `search_web` results citing `apidog.com`, `rezolve.ai`, `marktechpost.com` | **Not verified from primary Google docs** in this sandbox. Measure latency directly in DS3; verify rate limits & free-tier privacy on AI Studio before production use. |
| V17 | Hygiene checks (`python-guard`, `uid-guard`, `git diff --check`) pass on final doc | `make python-guard && make uid-guard && git diff --check` | `python-guard: ok (29 allowlisted, 0 awaiting AILANG port)`; `uid-guard: ok (568 .uid files)`; `git diff --check` clean; only `design_docs/planned/r3/loop-fast-decisions.md` added. |
