# Sprint R3-LOOP-LAB-L2A2: plan (L2 ship life, A2 Archive and crew voices)

**Design:** [loop-lab.md](loop-lab.md) §2, §3 (the Cruise row: `voyage_events`, crew_core, `earth_link`, the Archive voice), §4, §6.3, §6.4, §7, the slice table (L2, A2) and OQ6.
**Status:** **Approved by Mark, attended 2026-12-14** ("yes lets build this now"), with one change from the design: **the voices use cloud AI through the game's existing `ai/` service, with the OpenRouter and Gemini keys, the same way the Godot app's Live AI panel does**, not a local Ollama model. Executing straight after this plan.
**Scope:** L2 (ship life between and at stars: crew faces and cohorts, dilemmas and holds, the captain ageing, unrest and mutiny, every choice informed) and A2 (the Archive and crew speak in the run through `ai/`, every reply a recorded input with a deterministic offline line, an ask key, an offline leak check, corpus coverage).
**Progress file:** `.ailang/state/sprints/sprint_R3-LOOP-LAB-L2A2.json`
**Branch:** `loop/ship-life` off `origin/play/loop-lab` in the side clone `../stapledons-godot-loop-tui`. `origin/play/loop-lab` is merged in at the start of each milestone and before the end (`loop/bask` lands there meanwhile: Deep Harvest removed under D-188, a Bask action added). Each green milestone is pushed so it can go into Mark's play clone.
**AILANG:** v1.0.0 (`runtime/bin/ailang`), prompt v0.16.21.
**Spend:** none in tests (stub provider and a fake service only). Live calls only in Mark's attended games (`make play VOICES=live`), under a per-game ceiling of US$2 (OQ6's suggestion) through the `ai/` spend ledger.

## What Mark gets at the end

Legs and stays have life in them. A slow leg holds years aboard, and the crew raise things: a harvest to share or bank, grief when home's news has moved on, who may have children (and the drive mass each child costs, RES-43), a dispute between the founders' and the ship-born, a mutiny warning when too many have lost faith in the captain. Each comes as a card with a face, the crew member's words and, beside every option, what it costs: ship days, kilograms, how many people it calms or loses. A skip stops at the card. If the captain ignores the warnings and most of the ship stops trusting them, the run ends in mutiny. The crew age, die and are replaced from their departments; the founders thin out and the ship-born grow up.

He can ask the Archive at any time (`v`). With `make play VOICES=live` and his keys, the Archive and the crew speak through the same cloud models as the Godot app, a waiting cue shows while they think, and a slow or absent model falls back to the ship's own archived line. Every word spoken is in the run file, so `make play-replay` replays the game, voices included, offline.

## Rulings carried in

- D-7: every AI output enters the game only as a validated, recorded input, with a deterministic offline fallback. D-67 (in-world), D-68 (no truth the ship cannot know). D-71 (births are a captain's lever; losing the captaincy ends the run). D-75 (about 1,000 aboard in cohorts). D-185 to D-188 (the kernel, the play loop, pure physics first, matter at a stop).
- Archive voice canon (`archive-voice.md`, Mark 2026-10-27): the Archive is wrong only when damaged; Memory Health per D-113 (−1 per decade of ship time); a frame break that slips through plays as damage ("transmission damaged").
- Mark 2026-12-14: cloud voices through `ai/` replace the local-model idea of §6.3. Live calls stay attended only (AI_LIVE=1), now through an explicit opt-in on the play target.

## Registry reuse

Searched 2026-12-14 in the pinned registry cache (`runtime/cache/registry/sunholo/`) and in-repo modules.

| Milestone | Package or module | Action | Reason |
|---|---|---|---|
| L2a | `sunholo/crew_core` 0.6.1 `cohorts` (pinned) | **depend** (new import, no new pin) | D-75's cohorts: integer mood and trust bands, births, deaths, ageing, coming of age, generation splits, birth policy and its tension, promotion. Pure and cheap per year. The founders pack is authored here (crew-population CP-1's lab pack is not in this tree) |
| L2a | in-repo `crew_names`, `data/crew_faces`, `data/ai/cast/*.json` | reuse | The game's five featured crew with names that fit their faces (D-74, D-80) and their cast personas |
| L2a | `sunholo/crew_core` session (the per-day host) | **not used in the kernel** | One crew turn per ship-day costs about 11 s per busy ship-year (CLAUDE.md, ailang#1827); a 60-year voyage would take minutes per step. The cohort layer gives the same people at a yearly step |
| L2b | in-repo `voyage_events` (18 authored paced events, cooldowns, beat pacing), `strategy_decisions` (crises, `applyDilemmaChoice`) | reuse | Canon content and the decision plumbing the kernel already uses; no second dilemma engine |
| A2a, A2b | in-repo `ai/` (`service.ail` live entry, `prompt.ail` archive and crew_reply prompts, `route.ail`, `spend.ail`, `cache.ail`, `reply.ail` screen) | reuse unchanged | The Godot app's own path: same routing (OpenRouter mistral-nemo, then Gemini 2.5 Flash), ledger, cache and reply screen |
| A2c | in-repo `sim/loop/truth.ail` | reuse (offline evaluator only) | The leak check reads the truth offline, never a client |
| all | `sunholo/ollama_stream` | none | Mark chose cloud voices (2026-12-14) |

## Runs

Every run is test-first and headless. After each change `AILANG=runtime/bin/ailang make -s play-quick`. Per milestone: `make loop-tui-test loop-tui-parity loop-firewall loop-step-test loop-agent-test ai-live-guard-static`, the ai package tests touched, and `make loop-test loop-parity` when the kernel changes. Every new named kernel check joins `loopVm`. No `.gd`, no Python.

| ID | What | LOC | Depends | Acceptance (command) |
|---|---|---:|---|---|
| L2a | **People aboard.** `sim/loop/life.ail`: the founders' cohorts (about 1,000 in eight departments plus children, D-75), the five featured crew (named to fit their faces, each the voice of a department), yearly steps at every whole ship-year crossed in flight or at rest (births, deaths, ageing, coming of age), net growth costing free mass at 70 kg a person (RES-43), featured crew ageing and dying by the cohort mortality table with a promoted successor. `View.crew` (headcount, births, deaths, bands per cohort, the featured faces, unrest). Contract updated | 450 | — | `make loop-test` named checks `lifeYearly`, `birthsCostMass`, `crewViewOnlyShip`, `lifeReplays`; `make loop-parity` |
| L2b | **Dilemmas and holds, mutiny.** During legs and waits the crew raise dilemmas from `voyage_events`' authored library (paced by beat and cooldown), the crises of `strategy_decisions`, a birth-policy hold and a mutiny warning. A skip or a wait stops at one. Each option's card lists its bound costs: ship days, kilograms, people calmed or lost in each department, births a year, Archive trust. Choices move cohort bands. A majority without trust after a warning ends the run (`mutiny`) | 450 | L2a | `make loop-test` checks `lifeStopsSkip`, `lifeStopsWait`, `lifeCostsBound` (every number on the card is what the choice does), `lifeFlips` (the same dilemma's costs differ with the ship's state), `mutinyEnds`; `make loop-replay-test` |
| L2c | **The TUI.** A Crew panel (`u`): departments as mood and trust bars, the featured crew as faces with an emotion colour, births and deaths, unrest. The Bridge's crew line. A dilemma card leads with the speaker's face and words. Every new key in the action bar; 48 to 60 columns wrap, never clip | 300 | L2b | `make loop-tui-test` (goldens regenerated on purpose); `screens_test` `crewPanelNarrow` |
| A2a | **Voices in the kernel.** An ask action (`v`) and a voice request whenever a crew card is raised. The reply enters only through the run file: an input line with `reply` and `via` (`live`, `cache`, `offline`). The kernel validates it (in-world words, no digits, D-68 loop words) and otherwise speaks its own deterministic line ("transmission damaged" for a refused one). Memory Health per D-113 sets the Archive's tier. `record` reads and writes the new fields; old runs replay unchanged | 350 | L2b | `make loop-test` checks `voiceRecorded`, `voiceOfflineDeterministic`, `voiceRefused`, `askNeedsNoTime`; `make loop-replay-test` (a run with voices replays byte for byte) |
| A2b | **Live voices in the TUI.** `tools/loop_voices.sh` starts the unchanged `ai/service.ail` live entry behind the TUI, keys as files only (the app's saved key wins, then the environment, W16-1), `env -i`, AI_LIVE=1 only for `make play VOICES=live` on a terminal. The TUI writes requests, shows a waiting cue, reads the result or times out to the offline line, and shows the game's spend against its US$2 ceiling. `ai-live-guard` gains rule F for that one launcher, with mutants | 350 | A2a | `make ai-live-guard-static`; `make loop-voices-test` (the TUI against a fake service: live, timeout and refused paths, no network); `make play-replay` of that run offline |
| A2c | **Leak check and corpus.** `make loop-archive-leak`: every recorded reply in a set of runs checked offline against `truth.ail` (no hidden state, universe or world truth the ship has not seen). `make loop-corpus`: which dilemmas, crises, Archive topics and news reached, repeated or never reached over seeds 1..16 with a stub captain | 250 | A2a | `make loop-archive-leak` (its failing control is caught); `make loop-corpus` writes `design_docs/playtests/loop-lab/corpus-<commit>.md` |
| L2d | **Retire `strategy_runner`, or say why not; docs.** Design doc status, change log, §6.3 cloud voices; CONTRACT.md; changelog | 100 | all | `make loop-firewall`; the design doc's §9 row |

**Total:** about 2,250 LOC, inside the design's L2 + A2 range (1,500–2,100) plus the voice launcher.

## Day-by-day

One attended executor, milestones of one to two hours: L2a and L2b on the first block, L2c and A2a on the second, A2b and A2c on the third, L2d last. Each green milestone is pushed and offered for Mark's play clone.

## AILANG checklist

| Module | Contracts | Effects | Tests |
|---|---|---|---|
| `sim/loop/life.ail` | skip: orchestration over crew_core's contracted functions | pure (strict VM) | named checks in `loop_test.ail` |
| `sim/loop/voices.ail` | skip: validation tables | pure | named checks |
| `sim/tools/loop_play.ail` | skip: I/O shell | `! {IO, FS}` (files only: the voice service is a separate process) | `loop-tui-test`, `loop-voices-test` |
| `tools/loop_voices.sh` | n/a (glue) | shell | `ai-live-guard-static` rule F and its mutants |

## Success measures (no fun score)

- Mark plays a slow leg and meets a crew card; he can say what each option would cost before he presses it.
- A run with voices replays offline byte for byte.
- The leak check finds nothing, and its control is caught.

## Risks

| Risk | Mitigation |
|---|---|
| The bask branch changes `step.ail` and `actions.ail` meanwhile | Ship life lives in new modules with small hooks; `origin/play/loop-lab` merged at each milestone |
| Births cost more drive mass than the free mass can carry | Measured and reported, never tuned away. Resolved 2026-12-14: the loop starts with canon's 50 t (D-75; Mark, "lets move to 50t to be consistent") |
| A live call freezes the screen | The TUI polls with a waiting cue and a timeout (12 s), then speaks the offline line |
| A key leaks into a log or the run | Keys travel as 0600 files under `env -i`, as in the app; the run file carries replies, never request headers; the guard and a grep check |
| crew_core's weekly drift is slow over a century on the interpreter | Measured in L2a; if it is, drift runs at the yearly step only and the finding is reported upstream |
