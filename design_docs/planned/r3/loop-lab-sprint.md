# Sprint R3-LOOP-LAB: plan (L0, L1 and A1)

**Design:** [loop-lab.md](loop-lab.md), direction approved by Mark 2026-12-13 (ledger D-185; OQ1–OQ5 answered).
**Status:** Approved by Mark, attended 2026-12-13 ("good sprint plan then execute - you can use sub agents as needed"; he wants to iterate through an entire game; herdr is enough). Executing.
**Scope:** L0 (the kernel, one leg, the TUI), L1 (destinations from evidence, hindsight, survey depth, a second leg) and A1 (machine step mode, agent captains on the stub provider, screen experiments). L2 onwards, A2–A3 and E1 get their own plans after Mark has played this one.
**Progress file:** `.ailang/state/sprints/sprint_R3-LOOP-LAB.json`
**Branches:** the design and this plan on `design/loop-lab`. Execution in the full clone `../stapledons-godot-loop-lab` (never the main checkout), one PR per group: G1 (L0), G2 (L1), G3 (A1).
**AILANG:** pin v1.0.0 (`runtime/bin/ailang`). Active prompt version **v0.16.21** (`runtime/bin/ailang prompt --version-active`, 2026-12-13). The executor loads the prompt with `ailang prompt` before the first `.ail` edit of each session.
**Spend:** none. Every model call in this sprint goes to the `ai/` stub provider. Live models are A3, after OQ6.

## What Mark gets at the end

A game he can play in a herdr session: `make play SEED=7`. He sees three clocks and the newest light from home, a chart of nearby stars with what the ship has seen of each and how old that light is, and a reason card per destination with its ship years, Earth years, mass and the age of the picture on arrival. He picks a burn profile, watches the crossing as a ribbon of months and years, arrives, reads what the light got right and wrong, chooses how long to survey, and goes on to a second star or home. He leaves notes with `n`.

He also gets the first agent playtest: seven stub captains playing the same screens on fixed seeds, with a decision log, and a comparison of two screen profiles showing which fields were used, which weren't, and what the captains wished they knew. With stub replies this proves the machinery, not the opinions. Real opinions come with A3.

## Rulings carried in (not gates)

- OQ1: a new pure kernel. OQ2: decision to decision, with the time ribbon, `wait` and a `watch tick` to explore what tick the game needs. OQ3: herdr. OQ4: salvation paths are L3. OQ5: calibration on kernel bots is L4.
- The TUI is built to the standard of a client that could ship (D-185). Pictures and sound are E1, not this sprint, but the Screen already names its enhancement slots so nothing has to be reworked later.
- The five campaign drivers stay frozen. None is retired in this sprint (L2 is the first).

## Open questions this sprint touches

- **OQ8 (pictures in herdr)** is answered by run M0's probe, not by Mark. No gate waits on it.
- OQ6 and OQ7 don't block anything here.

## Registry reuse

Searched 2026-12-13 with the pinned binary: `ailang pkg search` for `tui`, `terminal`, `ansi`. One hit: `sunholo/terminal_ui` 0.3.0.

| Run | Package | Action | Reason |
|---|---|---|---|
| L0d, L0e, L1c, A1a | `sunholo/terminal_ui` 0.3.0 | **depend** (new pin) | Pure rendering, selection and confirmation, paging, transcripts, deterministic replay, native, line and plain adapters. A missing widget is contributed to the package, not copied |
| L0b, L1a, L1b | `sunholo/relativity` 0.14.1, `sunholo/worlds` 0.3.1, `sunholo/observe` 0.2.2 | depend (unchanged pins), through `core`, `strategy_decisions`, `finder`, `evidence`, `hindsight` | The kernel orchestrates them and adds no formula |
| A1b | in-repo `ai/` (prompt, route, cache, spend, stub) | none (not a package) | The game's own AI service |
| all | `sunholo/ollama_stream` | none this sprint | Stub only until OQ6 |

## Dependencies on other work

| Dependency | State | Runs | Before it lands |
|---|---|---|---|
| `sunholo/terminal_ui` on the v1.0.0 bytecode VM inside herdr | unproven | L0d, L0e | M0 probes it first. If it fails, the bug goes upstream with a repro and the TUI runs in line mode until it's fixed (standing rule: no downstream workaround) |
| PR #511 and #532 (open, protocol work) | unrelated | none | This sprint changes no protocol file, bridge or `.gd` |
| Wave 16 draft PRs #543, #544 | touch `ai/` key handling and logging | A1b | A1b adds a new tool file only. If either merges first, A1b rebases |

## Runs

Each run is sized for one executor session of 60–90 minutes. **Gates are targeted and headless.** No `make test`, `make golden`, rig run or GPU run is a merge gate (CLAUDE.md, 2026-11-03 and 2026-11-06). Every `.ail` run also passes `ailang check --package sim` (or `--package ai`) beside its tests, because only `check` enforces STRICT_FALLBACK_001. **No `.gd` and no Python are added.**

Routing: **attended** throughout. The lab is a visible, Mark-facing feature, so it stays attended (memory: mission-loop routing). The evaluator is a different model family from the executor (generator ≠ judge).

### G1 · L0: the kernel, one leg, the TUI

| ID | What | LOC | Depends | Gates |
|---|---|---:|---|---|
| M0 | **Probe.** `spike/loop_probe.ail` (not shipped): `terminal_ui`'s native adapter on the bytecode VM, in herdr on the Studio and in a plain SSH session: raw keys, alternate screen, 256 and true colour, Unicode half-blocks and braille, resize, clean exit on Ctrl-C. Then check whether herdr passes a kitty, iTerm2 or sixel image through (OQ8). Then time a `std/process.exec` round trip of a tiny AILANG program (the agent's step cost). Results go in the sprint JSON. Install and lock `terminal_ui` 0.3.0 in `sim/ailang.toml` | 60 | — | `ailang install` then `ailang lock` (`make deps` clean); probe notes recorded; any AILANG or package defect reported with `ailang messages` and a repro |
| L0a | **Kernel types.** `sim/loop/state.ail`, `view.ail`, `truth.ail`, `actions.ail` (Action, Cost, Refusal), `step.ail` with a total `step`; seeding via `sim/rng`; `sim/loop/loop_test.ail`. `mk/loop.mk` with `loop-test`, `loop-parity` (strict VM = interpreter on the named checks), `loop-firewall` (grep guard plus failing control, like `lab-one-model`); `strict` covers `sim/loop/` | 300 | M0 | `make loop-test` · `make loop-parity` · `make loop-firewall` · `make strict` · `ailang check --package sim` |
| L0b | **One leg.** Sol's opening state (Standard: 100,000 Earth years, captain 30 of 100 years, free mass from `defaultParams`). Legal plans to a small set of nearby stars from `sim/data/stars.ail` via `burnProfilesForTarget`, each with bound costs. `commit` is final. The cruise jumps in closed form and gathers events in time order: monthly marks, Earth signals received on the light cone (`earth_link`), and one seeded test dilemma that must stop the jump. Arrival | 350 | L0a | `loop-test` named checks `costsBound` (AC4), `skipStops` (AC5), `commitFinal` (no action undoes a commit), `refusedUnchanged`; `loop-parity` |
| L0c | **Inputs, replay and the ribbon.** The run record (`playtests/runs/*.ndjson`: seed, kernel commit, inputs, notes) and its decoder. `replay(seed, inputs)` gives the same states and events byte for byte. The time ribbon as a pure function: events → lines per month or year by leg length; `wait <span>`; the `watch tick` setting. `make loop-replay-test` | 200 | L0b | `make loop-replay-test` (AC2: notes don't change a replay); `ribbonStable` check |
| L0d | **Screens.** `sim/loop/screens.ail`: View → Screen through `terminal_ui`. Bridge (clock bars, newest light, mass gauge), the plans card (keys `1..n` with costs), the ribbon, Log, Notes. A named enhancement slot on each screen, empty until E1. One screen profile, `default`. Line-mode rendering for tests. Visual first: bars and colour before words (standing order) | 300 | L0c | `loop-test` checks `screensFromViewOnly` (the module imports no truth; the firewall covers it) and `oneKeyEach` (every screen reachable in one key); goldens of line-mode screens |
| L0e | **The shell.** `sim/tools/loop_play.ail` on the native adapter, falling back to line mode without a TTY. Keys, `n` notes, transcripts (`.ndjson` plus `.md`) to `playtests/runs/` (gitignored). `make play SEED=n`, `make play-replay RUN=…`, `make loop-tui-test` (a key script through line mode against a golden transcript). Add `loop-test`, `loop-firewall`, `loop-parity`, `loop-tui-test` to `ci-fast` and `make test` (AC11) | 250 | L0d | `make loop-tui-test` (AC6) · `make ci-fast` targets above · a manual `make play` in herdr, recorded in the JSON notes |
| ⏸ A | **Mark plays L0** in herdr and leaves notes. A feedback stop, not a merge block: G1's PR can merge on its gates and the cross-family evaluation. L1a may start, but L1c (the screens) waits for his notes | — | L0e | Mark's notes copied to `design_docs/playtests/loop-lab/` |

### G2 · L1: destinations, hindsight, survey, a second leg

| ID | What | LOC | Depends | Gates |
|---|---|---:|---|---|
| L1a | **What the ship can see.** At each stop, `evidence.observeAtStop` with `shipSuite` over the same world source the strategy runner uses. Observations become the ship's evidence and beliefs (ship-knowable only, D-68). The finder gives a candidate list with light age, belief, offer and the three costs. `shipNeeds` from the ship's resources. All of it in `View`, none of the truth | 350 | L0e | `loop-test` checks `viewHasNoTruth` (a structural test over View's fields), `candidatesMatchFinder` (same costs as `finder.candidate` for three seeds); `loop-firewall` (`truth.ail` is the only kernel module importing `stateAt`) |
| L1b | **Arrival and going on.** `hindsight.captureAtCommit` at commit; `resolveArrival` at arrival (truth read inside `step` only). The report goes into View. Survey depth from `stopoverDilemma` (flyby, 30 days, 90 days) costing ship time and adding evidence. Then a second leg from the new star, or home. The run ends at the captain's 100 years or Earth's clock (L1 has no other ending) | 300 | L1a | `loop-test` checks `hindsightFrozenAtCommit` (the prediction shown at arrival equals the one captured at commit), `surveyCostsShipTime`, `secondLegFromArrival`; `loop-replay-test` over a two-leg run |
| L1c | **Screens for choosing.** The Chart (candidates by distance against light age, as a braille or block scatter with keys), reason cards (Earth years, ship years, mass and light age on arrival, offer against need, as gauges first), the Hindsight screen (what the light said, what was predicted, what is there). Revised by Mark's stop-A notes | 300 | L1b, ⏸ A | goldens; `oneKeyEach`; `loop-tui-test` extended to a two-leg key script |

### G3 · A1: agent captains and screen experiments (stub provider only)

| ID | What | LOC | Depends | Gates |
|---|---|---:|---|---|
| A1a | **Machine step mode.** `loop_play --entry step` reads a run file and an optional new input, replays, appends the input, and prints one JSON line: the rendered Screen text (the same text a person sees in line mode), the legal keys, and whether the run has ended. Stateless per call | 150 | L1c | `loop-test` check `stepEqualsInteractive` (a key script played interactively and through `step` gives the same transcript); round-trip time recorded |
| A1b | **Agent captains.** `ai/tools/loop_agent.ail` (ai package; Process, FS): loops `exec(step)` → prompt → reply → append. Briefs in `data/loop/briefs/*.json` (the six personas in plain words, plus a first-time player with no brief). The prompt is built only from the Screen text and the legal keys, through `ai/prompt`. The stub provider gives deterministic, fixture-backed replies. The reply `{action, think, used, wish}` is validated (an illegal key is refused and retried once, then falls back to the first legal key and is logged). The choice is recorded as an input. `think`, `used` and `wish` go to the decision log (`design_docs/playtests/loop-lab/decisions-*.ndjson`). `make loop-agent-test`: stub run, then offline replay from the recorded replies with no network (AC12). `loop-firewall` extends to `ai/tools/loop_agent.ail` | 350 | A1a | `make loop-agent-test` · `make loop-firewall` · `ailang check --package ai` |
| A1c | **Screen experiments.** A second screen profile, `lean` (the reason card without light age and offer), to prove the comparison works. `make loop-screens A=default B=lean SEEDS=1..16 PROVIDER=stub` writes `design_docs/playtests/loop-lab/screens-<commit>.md` with decision changes per seed, fields used and never used, a wish tally, and the explanation-check field (the judge is also the stub this sprint, labelled so). No totals | 250 | A1b | `make loop-screens … PROVIDER=stub` (AC13: report fields present; the stub's report is byte-stable across two runs) |
| ⏸ B | **End of sprint.** Mark plays L1 runs and reads the stub screen report. A cross-family evaluation scores the sprint (`sprint-evaluator`, 70 to pass). The plan for L2 + A2 is drafted from his notes | — | A1c | `.ailang/state/evaluations/eval_R3-LOOP-LAB_round_1.json` |

**Total:** 3,160 LOC across 11 runs (G1 1,460 · G2 950 · G3 750), inside the design's L0 + L1 + A1 range of 2,700–3,800.

## Day-by-day

Velocity: 62 commits touched `sim/` in the last 14 days. Recent attended sprints land about 2 executor runs a day once a probe has passed. Planned with a 25% buffer:

| Day | Runs |
|---|---|
| 1 | M0, L0a |
| 2 | L0b |
| 3 | L0c, L0d |
| 4 | L0e; G1 PR; ⏸ A (Mark plays) |
| 5 | L1a |
| 6 | L1b; L1c once Mark's notes are in |
| 7 | A1a, A1b |
| 8 | A1c; G3 PR; ⏸ B |

Eight working days, or about six if nothing needs an upstream report.

## AILANG checklist

| Module | Contracts | Effects | Tests |
|---|---|---|---|
| `sim/loop/step.ail` | include: `requires` that the action is in `legal(state)` on the internal apply; `step` itself is total and refuses instead | pure (strict VM) | `sim/loop/loop_test.ail` named checks, repo convention |
| `sim/loop/view.ail`, `screens.ail` | skip: projections, no numeric invariants worth a solver | pure | named checks plus line-mode goldens |
| `sim/loop/truth.ail` | skip: thin adapters over `worlds/history` | pure | through `step` checks |
| `sim/tools/loop_play.ail` | skip: I/O shell | `! {IO, FS, Env}` | `loop-tui-test`, `loop-replay-test` |
| `ai/tools/loop_agent.ail` | skip: I/O harness | `! {IO, FS, Process}` with the stub (Net and AI only for live providers, A3) | `loop-agent-test` |

## Success measures (no fun score)

- Mark plays a full two-leg run in herdr and says whether he could tell why he chose what he chose (his notes, not a number).
- Every acceptance criterion in the table below passes on its command.
- The stub agent run and the screen report are byte-stable, so A3's live runs differ only in the replies.

## Acceptance criteria covered by this sprint

AC1, AC2, AC3, AC4, AC5, AC6, AC11, AC12, AC13 from the design. AC7–AC10, AC14 and AC15 belong to later slices.

## Risks

| Risk | Mitigation |
|---|---|
| `terminal_ui` or `std/terminal` misbehaves on the bytecode VM or in herdr | M0 comes first. Report upstream with a repro. Line mode carries the sprint meanwhile |
| The kernel grows a second economy, as the runners did | Every cost comes from `burnProfilesForTarget`, `finder.candidate` and `hindsight`, checked by `candidatesMatchFinder` |
| Stub agents make the screen report look meaningful | The report labels the provider and judge on every page. Conclusions wait for A3 |
| Replay-per-step is slow for agents | A1a records the round trip. Runs take seconds, and if a long run gets slow the step mode can cache by input prefix in the run file's directory |
| Wave 16 PRs touch `ai/` | A1b adds one file and rebases if needed |

## Handoff

After Mark approves: run M0 in `../stapledons-godot-loop-lab` with the `sprint-executor` skill, progress in the sprint JSON, one PR per group. The evaluation uses `sprint-evaluator` on a different model family.
