# R3-LOOP-LAB: one rules kernel, played in text, by Mark and by bots

**Status:** Proposed 2026-12-13. Mark, attended, asked for the direction: *"we need to get a quick iteration of game mechanics going, to verify the game loops. no UI or 3D or godot getting in the way, so we can work on an interesting game loop that keeps in place all our vision and decisions"*. He then accepted the plan and the runner-retirement approach (*"ok yes proceed"*). OQ1–OQ5 below are still open. The sprint plan for L0–L1 comes after his answers.
**Release:** R3, cross-cutting. It serves G3 of R2 Voyage Life and the gameplay-evaluation discipline of [strategy and Spire](strategy-playtest-and-spire-director.md). No new roadmap row.
**Priority:** P0 for game design. Every mechanic after this one is tried here first, then given UI and graphics.

**Implements** (`sunholo-data/stapledons-design` at `37f233d`):
- [vision/premise-and-loop.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/premise-and-loop.md) §§1–7: the three clocks, the goal, the run's end, the Spire reset, selection and carry-over.
- [vision/core-pillars.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md) §§1–6.
- [features/next/destination-finder.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/destination-finder.md), [signals-and-instruments.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/signals-and-instruments.md) §7, [bubble-resources.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/bubble-resources.md) §§2, 5, [voyage-life-loop.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/voyage-life-loop.md) §§1–4, [inner-shapes-outer.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/inner-shapes-outer.md) §§1–5, [narrative-orchestrator.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/future/narrative-orchestrator.md), [spire-mystery.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/future/spire-mystery.md), [endgame-legacy.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/future/endgame-legacy.md).
- Physics: [relativity-spec.md](https://github.com/sunholo-data/stapledons-design/blob/main/physics/relativity-spec.md) §§2–7 (proper time, Earth time and the light cone, unchanged). This design adds no formula.
- Ledger: D-7 (AI output enters only as a recorded input, with an offline fallback), D-11 (only light crosses the wall), D-21 (numbers only from sim fields, bound before confirming), D-68 (never show what the ship cannot know), D-69 (the drive spends mass), D-153 and D-156 (honest draws; one model, two uses).

**Depends on:** AILANG v1.0.0 (pinned). Packages at today's pins: relativity 0.14.1, observe 0.2.2, celestial 0.7.1, worlds 0.3.1, crew_core 0.6.1, social_dynamics 0.4.1, decisions 0.4.0. No package bump and no protocol change.

**Estimated LOC:** 4,300–6,200 across L0–L5, including tests. That's a gross figure: retiring the runners removes about 4,400. Planning ranges only.

## Game vision alignment

Scored with the `game-vision-designer` skill (feature-validation mode, against `vision/core-pillars.md`), 2026-12-13. **ALIGNED.**

| Pillar | Relevance | Score | What the captain experiences in the lab |
|---|---|---:|---|
| Choices Are Final | ++ | +2 | `commit` is final. There's no undo command and no save. Replay exists only for designers, and it re-feeds the same inputs. Bots see no outcome previews. Regret is computed offline from `truth.ail`, never shown in play. |
| The Game Doesn't Judge | ++ | +2 | The run ends with a chronicle of facts: who aged, what Earth became, what the ship carried home. There's no score and no best route, and the sweep report deliberately has no fun number (gate 7). |
| Time Has Emotional Weight | ++ | +2 | All three clocks are on every screen. So is the date of the last news received from home, which differs from Earth's date. A skip shows what was missed on the way. |
| The Ship Is Home | + | +1 | Named crew members bring dilemmas and holds, and a decision resurfaces after a skip (L2). Text carries less of this than the bridge will, which is why this scores +1 and not +2. |
| Grounded Strangeness | ++ | +2 | Detections come from the existing photon budgets. A world can turn out to be silent, dead or late. Universes are honest draws (D-153). |
| We Are Not Built For This | + | +1 | Crew holds can stop a skip, and mutiny ends the run (L2). The deeper generational arc arrives with the chronicle (L3). |
| Hard sci-fi authenticity (spec) | ++ | +2 | Every cost comes from `sunholo/relativity` and `sunholo/observe` through existing pure modules. The kernel orchestrates them and never derives a formula. |
| **Net** | | **+12** | **Go.** No pillar is negative. The text shell is a development tool, not the player's UI, so the visual-UI standing order (2026-10-28) applies to what is later built on the kernel, not to the shell. |

**Decision-quality check (gate 7).** These are what the lab exists to test, not things it assumes:
- **Informed:** every legal action carries its costs, bound from sim fields, before `commit` (D-21). This is checked by AC4.
- **Incommensurable:** costs are kept apart, never summed into one currency. They are crew proper years, free mass, Earth years, the age of the newest light, and crew mood and trust.
- **Situational:** the sweep has to show that the option chosen flips with the ship's state and the star's state (AC9). A dominant option is a design finding, not something to tune away silently.
- **Persona diversity:** the six existing personas plus `UniformRandom` play the same kernel as Mark. MAP-Elites style illumination reports how far apart their voyages end up.
- **AI pacing:** L5 only, choosing among sim-legal, pre-written candidates. Each choice is recorded (D-7) and its tells are diegetic Spire and Archive signs.

## Problem

1. **There's no fast way to play the game's decisions.** A design question ("does a harder burn ever pay?") has to go through Godot, a dev build and Mark's laptop. The live session steps at 20 Hz (V2), and a full replay takes 50–100 s (V3). That cycle is too slow for game design.
2. **Self-play and live play disagree.** Five campaign drivers each run their own copy of the economy (V1). The R0 review found self-play skimming ice for 1,200 kg 44 times while live flight offers no such action (V4). The Spire turned up in 0 of 56 campaign schedules (V4). Changing the seed changed the crew but left all five civic cards the same (V4). A green self-play gate doesn't show that the player's game works.
3. **The pieces exist but aren't joined into one run.** Evidence and the finder, hindsight, burn profiles, stopovers, crises, blueprints, contact, universe selection and the chronicle all exist as pure modules (V5). Nothing plays them in order, as one captain, with each decision feeding the next.
4. **The goal isn't modelled.** "What you build changes the odds" (premise §3) has no state. Blueprints are recorded (V5), but no path towards saving Earth draws on them, so a run has no direction beyond its next leg.

## Goals and non-goals

**Goals:**
1. **One pure, turn-based rules kernel** (`sim/loop/`). Players, bots and, later, the live session all use the same `legal`, `step` and `observe`.
2. **A text shell Mark can play over Tailscale**, with a `note` command that ties his feedback to the exact game state.
3. **Bots on the same kernel**, with a sweep report agents can compare between changes.
4. **One complete run** (L0–L3): Sol, several legs, contact, then an ending (death, mutiny or Earth's fate sealed) and a chronicle. **Then the loop** (L4): the Spire reset into a new universe.
5. **Retire the five campaign drivers** onto the kernel, one per slice (§8).

**Non-goals:**
- No graphics, Godot scenes, sound or protocol change. Godot adopts the kernel later, under its own design (§7).
- No new physics. A gap goes into the package first (gate 3) under its own change.
- No live AI. The lab runs the offline deterministic fallbacks. Live prose comes later as a recorded input (D-7).
- No player-facing save or undo, and no hidden difficulty adjustment.
- No single fun KPI and no automatic tuning towards one.

## Design

### 1. The kernel

```
sim/loop/            pure; --strict-bytecode; VM = interpreter
  state.ail          GameState: the clocks (ship, Earth, captain's age, newest light from home),
                     the 8 bubble resources and free mass, crew and cohorts, the evidence ledger,
                     contacts and blueprints, the universe, the run log, the RNG key
  actions.ail        legal(state) -> [Action]; each Action carries its bound costs and reasons
  step.ail           step(state, action) -> Result[(GameState, [Event]), Refusal]
  view.ail           observe(state) -> View; the D-68 firewall: players and bots see only View
  truth.ail          hidden truth; read only by step, hindsight and the offline evaluator
sim/loop_cli.ail     text shell (IO, FS): print View, read a command, record the input
sim/loop_bots.ail    personas as View -> Action policies, the sweep, its report
```

- `step` is total. An action that isn't legal is refused with a reason, and the state is unchanged.
- **Determinism:** seed plus input log gives a byte-identical run (gate 6). A note goes into the transcript, never into `step`.
- **The firewall is checked twice.** `View` has no truth fields, so a policy cannot ask for them. A grep guard, like `lab-one-model`, also fails if `view.ail`, `loop_bots.ail` or `loop_cli.ail` import `truth.ail`, `stateAt` or `pkg/sunholo/worlds/history`.

### 2. Time moves decision to decision

There are no ticks. A cruise is one closed-form jump using the existing burn–coast–burn planner. During the jump the kernel gathers what happens on the way in time order: crew monthly checks (summarised), Earth signals arriving on the light cone, and dilemmas or holds. It **stops early at the first event that needs the captain**, so skipping can never pass a decision (the 1.82 s question in R0 can't happen here). One full run should take seconds on the strict VM, which is what makes the sweep cheap.

### 3. The loop it plays

| Stage | Player does | Kernel uses |
|---|---|---|
| Look | reads the sky (evidence, its age) and the ship (its needs) | `evidence`, `finder`, `crew_resources` |
| Choose a destination | picks from reason cards: Earth years, ship years, mass, light age on arrival | `finder`, core plan view |
| Choose a burn | trades life aboard against mass against Earth's clock | `strategy_decisions` burn profiles |
| Cruise | skips; answers dilemmas, holds, news from home | `voyage_events`, crew_core, `earth_link` |
| Arrive | reads hindsight; picks survey depth (flyby / 30 d / 90 d) | `hindsight`, stopover triage |
| Contact | receives efficiencies, minds, blueprint pieces (never atoms, D-11) | `contact_exchange`, `blueprints` |
| Next | another leg, or home | |
| End | the captain dies at 100 ship years, a mutiny, or Earth's fate is sealed (100,000 Earth years at Standard) | `endgame_chronicle` output functions |
| Reset (L4) | the Spire takes the ship to a new universe; selection weights and content carry over, memories don't | `universe` |

### 4. The text shell

`make play SEED=n` runs `sim/loop_cli.ail` on the bytecode VM. A screen is the `View` printed with simple ASCII pictures: bars for the three clocks, a small chart of candidate stars by distance and light age, and the resources against their needs. Commands for L0:

```
look            show the View again
plans           list legal actions, each with its costs
show <n>        one option in full: costs, reserve after braking, what it leaves reachable
commit <n>      sign it (final)
skip            run to the next decision
log             the voyage log so far
note <text>     a comment for the designers; recorded, never seen by the sim
quit
```

Each session writes `playtests/runs/<date>-<seed>.ndjson` (seed, kernel commit, inputs, notes) and a readable `.md` transcript. `playtests/runs/` is gitignored. `make play-replay RUN=<file>` re-feeds a run and checks that every View is byte-identical.

### 5. Bots and the sweep

The six personas and `UniformRandom` move from `strategy_runner` into `loop_bots.ail` as `View -> Action` policies. `make loop-sweep` plays 7 policies × 64 seeds and writes `design_docs/playtests/loop-lab/sweep-<commit>.{md,json}`. The report contains:
- **pathology flags:** options never chosen, options always chosen, early soft-locks, firewall or physics violations;
- **choice tables:** what each persona chose at each kind of decision, split by ship and star state;
- **illumination:** a MAP-Elites style grid over two descriptors (for example ship years used against Earth years used), showing which cells each persona reaches;
- **a diff** against the previous sweep, so a change shows what it did to the decisions.

There's no total, no ranking and no target percentage (gate 7).

### 6. How Mark plays and gives feedback

1. **Where:** a herdr session on the Studio, reached over Tailscale (`make play`). For the phone, a `ttyd` web terminal running the same command, registered on the Studio start page with a fixed tailnet port (OQ3; `ttyd` isn't installed today, V7).
2. **Feedback:** `note` lines in the run.
3. **The cycle:** an agent reads the notes and copies the run (with notes) to `design_docs/playtests/loop-lab/`. It records the proposed rule change in this doc's change log, makes the change test-first, runs `make loop-test` and `make loop-sweep`, and replies with the sweep diff and a seed to replay. Every check is headless and fast. Nothing waits on the GPU or a dev build.
4. **Rulings** go into the decision ledger as usual. A mechanic that settles here becomes the spec for its UI.

### 7. Later: Godot hangs on the kernel

Not in this design. When the loop settles, `protocol.ail` hands its decisions (commit, dilemma, survey, contact) to the same `step` and exposes `View`. Godot's screens map onto `View` and actions, and the 20 Hz motion stays for presentation. That needs its own design doc, a protocol minor and a replay re-record.

### 8. Retiring the campaign drivers

A driver goes in the slice that reproduces it. Its eval's checks either pass against the kernel or get a written reason they no longer apply. The driver, its test and its make target are removed in the same PR. **A driver doesn't outlive its replacing slice by more than one slice.** Until then it is frozen: a header comment says so, and it gets fixes only, no features. The headers land with this doc.

| Driver | Lines | Make targets | In `make test` | Replaced in | Keeps |
|---|---:|---|---|---|---|
| `sim/strategy_runner.ail` | 1,190 | `strategy-guardrails`, `strategy-illumination-*` (`mk/strategy-eval.mk`); `dispatch_eval` | no | L2 | personas and evaluators move to `loop_bots` |
| `sim/inner_outer_runner.ail` | 1,355 | `inner-outer-*` (`mk/contact-network.mk`) | no | L3 | |
| `sim/endgame_chronicle.ail` (campaign driver part) | 1,060 | `endgame-generations-*` | no | L3 | pure chronicle output functions, if the kernel uses them |
| `sim/epic_campaign.ail` | 893 | `epic-voyage-*` | no | L4 | |
| `sim/lab_voyage.ail` + `sim/lab_strategy.ail` | 923 | `lab-test`, `lab-agree`, `lab-determinism`, … (`mk/lab.mk`) | **yes** | L4 | see below |

`lab_voyage` and `lab_strategy` are not just a playtest runner. They are the voyage the universe lab's calibration flies (V6). Moving them onto kernel bots is the direct form of D-156's "one model, two uses". It will change calibration results, though, so it waits for L4 and for OQ5. The rest of the universe lab (`lab_scenario`, `lab_source`, `lab_stats`) is calibration, not a campaign driver, and stays.

The rules modules (`strategy_decisions`, `voyage_events`, `orchestrator`, `blueprints`, `universe`, `evidence`, `finder`, `hindsight`, `contact_exchange`) are live in the session and the UI (V5). The kernel imports them; nothing here retires them.

## Acceptance criteria

| # | Criterion | Command |
|---|---|---|
| AC1 | The kernel passes the strict VM, and VM equals interpreter on the loop tests | `make strict` · `make loop-parity` |
| AC2 | A run replays byte-identically from seed and inputs, and notes don't change it | `make loop-replay-test` |
| AC3 | Firewall: no player, bot or shell module imports truth, and the failing control is caught | `make loop-firewall` |
| AC4 | Every legal action carries bound costs: ship years, Earth years, mass, light age; the shell prints only sim fields | `make loop-test` (named check `costsBound`) |
| AC5 | A skip never passes a decision: a seeded dilemma halfway through a cruise stops the jump at its ship date | `make loop-test` (`skipStops`) |
| AC6 | Mark can play a full L0 leg in text, and `note` appears in the transcript | `make play SEED=1 < tests/fixtures/loop/l0-leg.txt` then diff against `l0-leg.golden.md` |
| AC7 | A full run reaches one of the three endings for every persona on 64 seeds, with no soft-lock (L3) | `make loop-sweep-check` |
| AC8 | The sweep runs 7 × 64 runs in under 60 s on the Studio, CPU only | `make loop-sweep` (timed in the report) |
| AC9 | Each slice's sweep report lists dead and dominant options and whether choices flip with state; the slice is reviewed with those findings, not tuned to hide them | `make loop-sweep-check` (report fields present) |
| AC10 | Each retired driver's eval checks pass on the kernel or have a written reason; the driver, test and target are gone in the same PR | `make loop-retire-check` (no frozen driver past its slice + 1) |
| AC11 | `make loop-test`, `loop-firewall` and `loop-parity` are in `ci-fast` and `make test` | `make ci-fast` |

## Sub-milestones and estimates

| # | Slice | LOC (incl. tests) | Depends on |
|---|---|---:|---|
| L0 | Kernel skeleton, text shell, one leg: Sol → a star → arrival; clocks, mass reserve, 2–3 burn profiles; replay, firewall, `make play` | 900–1,300 | — |
| L1 | Destination choice from evidence and the finder; hindsight; survey depth | 600–900 | L0 |
| L2 | Ship life: crew and cohorts, dilemmas, holds, captain ageing, mutiny; personas move to `loop_bots`; **retire `strategy_runner`** | 900–1,300 | L1 |
| L3 | Contact payoffs, the salvation paths (OQ4), Earth's fate sealed, the chronicle; **retire `inner_outer_runner` and the chronicle driver** | 900–1,300 | L2, OQ4 |
| L4 | Spire reset, the next universe, carry-over, the luck reveal; **retire `epic_campaign`, `lab_voyage`, `lab_strategy`** | 600–900 | L3, OQ5 |
| L5 | Spire-led pacing among pre-written candidates, recorded (D-7); checks Spire coverage per campaign | 400–500 | L4 |

L0 and L1 form the first sprint. Every slice ends with Mark playing a few runs and leaving notes before the next slice is planned.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| The lab drifts from live play, as the runners did | Godot adopting the kernel (§7) is the stated end state. Until then the lab is the source of truth for rules, and live-only mechanics are listed as gaps in each sweep report. |
| A text shell undersells the Ship Is Home and Time pillars | Judge those pillars on the dev build, not here. Use the lab for decision structure, pacing and consequence. |
| Tuning towards the sweep (Goodhart) | No total score. Pathology flags are findings for a design discussion, and a sweep diff is evidence, never a target (gate 7). |
| Retiring `lab_voyage` changes calibration results | Held to L4 and OQ5; the old and new results are compared before removal. |
| Kernel orchestration hides a physics shortcut | Gate 3: the kernel calls packages and existing modules only. A new formula is refused in review. |
| Running performance on the strict VM | AC8 measures it each slice. A VM slowdown is reported upstream, not worked around (standing rule). |

## Open questions for Mark

| # | Question | Recommendation |
|---|---|---|
| OQ1 | Build a new kernel, or a text client on today's 20 Hz session? | **New kernel.** The session is tick- and render-shaped, and a replay takes 50–100 s. The session adopts the kernel later (§7). |
| OQ2 | Should time move decision to decision, with the crew's monthly checks summarised during a skip? | **Yes.** Skips stop at the first event that needs the captain (AC5). |
| OQ3 | Where do you play: herdr over SSH only, or also a `ttyd` web terminal on the Studio start page for the phone? | **Both.** herdr from L0; `ttyd` (a Homebrew install) in L0 if you want phone play. |
| OQ4 | The salvation paths are new design: "what you build changes the odds" has no model yet. May L3 sketch two or three paths (for example move Earth, evacuate, counter the hole) as combinations of blueprint pieces from different contacts, for you to rule on? The canon goes into `endgame-legacy.md` first. | **Yes**, sketched in the design repo before code. |
| OQ5 | In L4, may the universe lab's calibration fly kernel bots instead of `lab_voyage`, accepting re-recorded calibration results (D-156's "one model, two uses")? | **Yes**, with the old and new results compared in the PR. |

## Deliverables

- `sim/loop/` (state, actions, step, view, truth), `sim/loop_cli.ail`, `sim/loop_bots.ail` and their tests.
- `mk/loop.mk`: `play`, `play-replay`, `loop-test`, `loop-parity`, `loop-replay-test`, `loop-firewall`, `loop-sweep`, `loop-sweep-check`, `loop-retire-check`.
- `design_docs/playtests/loop-lab/`: kept runs with notes, and sweep reports.
- Frozen headers on the five drivers (with this doc), then their removal per §8.
- A Studio start-page entry for the web terminal, if OQ3 says so.

## Verification log

At game `4a2a3afe` (`origin/main`), canon `37f233d`.

| # | Claim | Evidence |
|---|---|---|
| V1 | Five campaign drivers, line counts and targets as in §8; only the lab's are in `make test` | `wc -l sim/{strategy_runner,inner_outer_runner,endgame_chronicle,epic_campaign,lab_voyage,lab_strategy}.ail`; `grep -n '^test:' mk/lab.mk` (lines 20, 50, 149); no `test:` line in `mk/strategy-eval.mk`, `mk/epic-voyage.mk`, `mk/contact-network.mk`, `mk/endgame-generations.mk` |
| V2 | The live session is a line-by-line NDJSON server; Godot drives it at 20 Hz | `sim/ship.ail` `loop` → `protocol.serve`; R0 report §"Keep the 20 Hz physical steps" |
| V3 | A full session replay takes 103.3 s, or 50.8 s with the planet index reused | `design_docs/reports/voyage-rewrite-r0.md`, second paragraph (local branch `backup/dispatch-review-20261212` @ `0c790290`; not yet on `origin`) |
| V4 | Ice skimming in self-play only (44 times); the Spire in 0 of 56 schedules; seed changes left five civic cards unchanged | `design_docs/planned/r3/voyage-rewrite.md` Problem table rows V6–V8; R0 report "The strongest strategy moment" (same branch as V3) |
| V5 | The rules modules feed the live session and the UI | `git grep -l` hits: `orchestrator` and `voyage_events` in `sim/protocol_civic.ail` and `ui/voyage_event_deck.gd`; `blueprints` in `ui/town_council_panel.gd`, `ui/resource_top_bar.gd`; `universe` in `ui/title_screen.gd`, `ui/spire_endgame_panel.gd` |
| V6 | `lab_voyage` and `lab_strategy` are the universe lab's calibration voyage | `sim/tools/lab_main.ail` lines 14, 19 import them; `mk/lab.mk` `lab-determinism` runs `lab_main.ail --entry shard` |
| V7 | `ttyd` isn't installed on the Studio | `which ttyd` → not found |
| V8 | The six personas plus `UniformRandom` exist | `sim/strategy_runner.ail` lines 160–167 `PersonaKind` |
