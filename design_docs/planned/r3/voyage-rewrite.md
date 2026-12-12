# R3 · Voyage rewrite — What will still be there when we arrive?

**Status** · Private R0 comparison ready for Mark's review on 2026-12-12. [Findings and recommendation](../../reports/voyage-rewrite-r0.md) · [Flight guide](../../reports/voyage-r0-review.html) · [Recorded crossings](../../reports/voyage-r0-results.html) · [Sprint](voyage-rewrite-sprint.md). The proposal below still describes the full design. R1–R4 await approval.

**Release** · R3, new integration proposal with no separate roadmap row. First Contact slice of [Signals and Contact][r3], with [R1 M4][r1] and [Voyage Life][r2] gates.

**Priority** · P0 proposal for the next playable build. No change to the mission queue or existing approvals.

**Implements** · [Premise §§2–7][loop], [journey planning and commitment, parts 1–2][journey], [voyage life §§1–4][life], [inner and outer consequences §§2–3][town], [signals §§2–4][signals], [AI §§5–7][ai], [bubble resources §§1–5][resources], [relativity §§2–7][rs], [bubble §§2–5, 8][hb] and [observation §§2, 4–5][ob].

**Depends on** · [ADR 0001][adr], the [ledger](../../stapledon-mission.md#decision-ledger), Godot 4 Forward+, AILANG sidecar. Retain relativity 0.14.1, observe 0.2.2, celestial 0.7.1, worlds 0.3.1, crew_core 0.6.1 and social_dynamics 0.4.1 until a demonstrated package gap.

**Estimated** · 650–1,200 lines for the first experiment, 5,000–9,300 total including tests across five increments. Planning ranges only. [Verification log](#verification-log) at game `3a4fbc06`, canon `37f233d`.

## Game vision alignment

| Pillar | Relevance | Score | What the captain experiences |
|---|---|---:|---|
| Choices Are Final | ++ | +2 | Inspect two plans, sign one. The spent years and emitted light never come back. |
| The Game Doesn't Judge | ++ | +2 | The log shows the voices heard, the work left undone and what happened to Earth. No best route or moral grade. |
| Time Has Emotional Weight | ++ | +2 | See Earth age on the trajectory while the received family film barely advances. Hear it catch up on the return. |
| The Ship Is Home | ++ | +2 | A named watch member asks for time to finish a task. Find them or their successor at the next watch. |
| Grounded Strangeness | ++ | +2 | A weak carrier is evidence from the past. An arrival with no answer is a valid discovery. |
| We Are Not Built For This | + | +1 | A crew hold can stop a skip. The captain must face dissent, with deeper generational outcomes outside the pilot. |
| Hard sci-fi authenticity (spec) | ++ | +2 | Reconcile drive light to mass and received messages to the light cone. Label the fictional bubble. |
| **Net** | | **+13** | **Go for a measured experiment after approval. Hold wider replacement until a playable comparison.** |

## Problem

**Keep Godot 4 for now. Rewrite how the game runs a voyage and presents decisions.** Keep the sky, painted ship, cameras, audio, data, physics packages and proven replay cases. Give the new path one flight session, one rule set shared with playtests and a frame loop that can always respond.

**Decision recorded** · Mark approved [R0 only](#sub-milestones-and-estimates), a local comparison using the existing game. In the [twelve round trips](../../reports/voyage-rewrite-r0.md#the-ordinary-crew-screen-twelve-full-round-trips), the typical return cruise frame at 4× fell from 509 to 17 ms while the ship still moved at about 1×. Keep Godot and test a narrow AILANG performance change next, subject to approval. The [playable example](#5-what-the-captain-plays) is a later design for making today's flight alter tomorrow's choices.

| Finding | Design consequence |
|---|---|
| A counted historical run had a 16.563 ms docked p99 and 17.338 ms transit p99. A later package improvement cut the isolated monthly decision step from 108–118 to 73–85 ms. These are different tests. Neither measures this laptop build. V2–V3 | The VM can matter on particular ticks. Even a very fast average tick cannot make a main-thread wait safe. Separate frame time, simulation throughput, state age and click latency. |
| Only empty heartbeats can pipeline. A decision, queued operation or AI intent can read synchronously. At 4× the host requests 80 ticks/s and the loop permits up to 16 steps in a frame. V4 | [#511][o3] addresses late heartbeats on two routes. Measure that first. Inspect commit, escape and dispatch separately. |
| Live flight reports energy while carrying 20,000 kg available unchanged, intentionally in R2 under D-70. Self-play spends mass but can skim external ice for 1,200 kg. That action appears 44 times in the informed tally while the physics guard passes. V6–V7 | The guard is testing a different economy. Make a route close a future option in actual flight and make the same thing happen to a bot. No evidence that this harvest is offered in live flight. |
| The Spire example appeared in 0 of 56 campaign schedules on two seeds. In a separate controlled sweep only the random policy tested the conduit. V8 | A good card in isolation does not establish a good campaign. Test opportunity, legibility, selection and later impact separately. |
| When no regular template qualifies, the picker can relax to minimum year alone. Contact has different UI and sim delays. V9–V10 | Empty can mean quiet. A plot beat cannot manufacture a signal, supply scarce matter or advance a clock. |

This extends [ship profiling](../r2/playable-ship-finish.md), [Reasons to Travel](reasons-to-travel.md), [strategy and Spire](strategy-playtest-and-spire-director.md), [town and contact](inner-outer-town-and-contact.md), [Dispatch](dispatch-consequences.md) and [Wave 16](wave16-live-ai-contact-and-charter-policies.md). Their owners retain their features. The new work connects a plan, its physical cost, a watch decision and the next legal plans through the same authoritative session, with end-to-end timing.

## Goals and non-goals

Prove a complete **two-leg strategy loop** after the existing return to Earth. The player can explain why they left, what speed bought them, what it cost someone and why their next choice changed. Test a fresh start where the same tactic is worse. Retain the full opening, the captain's seated view, the living Commons, the option to explore and the journey home. One combined app (D-151–152).

Defer new decks, larger catalogues, extra generators, new AI providers, engine migration and a replacement epilogue. Leave the existing campaign reachable. No player undo, alternative-outcome preview, walking gate, external material trade, hidden difficulty adjustment or live-service requirement. The fictional bubble remains explicit (D-11, D-69). The rogue hole is labelled scenario data (D-157). Realism means honest consequences under those assumptions. Removing the bubble would change the premise, propulsion and ship design.

## Design

Give the captain one question at departure, carry it through the crossing and answer it with observed consequences at arrival.

### 1. Physics that changes a decision

Use the existing planner, medium profile, brake feasibility, energy and observation packages. For any gap, first add a documented check value and independent reference, tests, changelog, release kind, package quality with no gates, published version and game pin. Keep precision as float64 scalars, transmit γ and 1−β, check every lookup-table entry for finiteness. Keep the §5 relativity audit as regression cases. No new equations in UI.

**A teaching example, never a hard-coded offer.** In the Archive's idealised 4.37 ly uniform example, 0.99c takes 227.4 days aboard and 4.414 Earth years. At 0.999999c it takes 2.26 days and 4.370 Earth years. The captain buys about 225 days of life but saves Earth only about 16 days. Drag alone rises from 1.52 to 154 kg equivalent (HB-20–26, 54, 56). Show the reserve after braking and the next reachable routes. A player protecting a colleague's remaining time may push. A player saving mass for a second crossing may decline. Actual cards use catalogue geometry, finite burns, approach and local gas, with infeasible profiles disabled and explained. Never substitute the example for the current plan.

Distinguish elapsed Earth-frame time, proper time aboard, and the date of the last signal **received**. Aft at 0.99c, the True 400 Hz beacon is heard at 28.355 Hz. Receiver can retune it, never speed up the news (RS-26, 41–43). Let the player predict which changes on the turn home, then see the matching film dates. Link the moment to [Two Clocks][clocks], [Photon Drive][drive], [Earth's Voice][voice] and the bubble entry. Add a checked Archive comparison for marginal time saved against drag. True and Processed stay clearly labelled.

For Contact reuse W16-3's transmission ID and authored resolver. Its in-system constant and same-position inputs cannot establish an exact light path. Require emission, target reception, any explicit processing delay and interception of the moving ship in a consistent frame. Use package light-cone results, including when leaving before the reply. Missing geometry gives an unknown ETA, never an invented timestamp or unlock. Acknowledge **sent** immediately after acceptance. Only expose reply content, learned blueprints and consequences knowable aboard at reception. Preserve distant actors' own causal event dates. Test silence and a departure before interception.

### 2. One pure AILANG session for flight and strategy

* Use the exact [v1.0.0 release][v1]. First compare the same recorded inputs on the bundled rc.5 and release with unchanged package pins. Move bundle, CI, Makefile, lock metadata, tool checks and documented pin together in an isolated change. Verify offline packaged startup and record binary hashes. Do not silently bless changed replays. The local PATH binary is newer than the release (V5).
* Keep pure `core.tick`, session transitions, planner, evidence, crew, civic choices, seeded pacing, replays and headless captains on bytecode. Run pure entry probes under strict bytecode and compare with the interpreter. Keep simulation I/O in `sim/ship.ail` and provider I/O in the existing separate AI service. Measure cold startup, ordinary ticks, decision days, finder/commit, skipped years and encoding separately. Report reduced versioned repros for VM discrepancies or DX issues upstream per CLAUDE.md.
* Use a new opt-in R3 rules version. Make `protocol.serve` the reference path for accepted inputs. Extract shared pure operations there and in core. Bots consume exactly the visible offer projection and submit normal intents. Retire the duplicate strategic ledger from acceptance once parity is proven. Preserve historical fixtures under their original versions.
* At commit revalidate rest, plan ID, origin, feasibility and free stock. Reserve the entire quoted cost including braking atomically. As flight emits energy, move that portion from reserved to spent. Never subtract it twice. At arrival reconcile the leg's radiated-energy delta to its quote, release only documented rounding residue, fail closed on unexplained differences. Derive and pin float tolerances from package reference runs before activation. Test a single tick crossing multiple phases. Keep effective inertia separate from stocked mass, including in Finder's scarcity denominator (V6).
* Track free, allocated, reserved and converted mass against opening stock for the modelled accounts. Fabrication locks internal stock in the same transaction, including partial 10 kg block boundaries. Reconcile crew allocations and civic work once. No fabricated parts paid from the drive reserve. Remove external harvest from the new rules. Foregoing work saves time, dismantling can recover only tracked internal material under approved yields. Exclude unsupported actions. This slice covers propulsion and competing allocations, not a complete household thermodynamics model.
* Preserve one crew day per turn and existing pacing modes. Advance long coasts in bounded deterministic chunks to the earliest mandatory hold, signal, decision or phase edge. Carry remaining **simulated** duration explicitly. Never step over an unresolved hold. An open panel alone grants no free ship time. Prove matching event order and clock/ledger outcomes against the fine-step reference. Keep byte identity for identical input streams.

### 3. Pacing and replay

Use the live civic event path. Adapt the existing orchestrator's bounded selection to it. Do not run two independent clocks for dramatic events.

| At a watch boundary | Authority and player effect |
|---|---|
| A physical arrival, warning, contact or crew hold is due | Sim applies it first, even during a skip. Presentation can queue a notice around a flyby. AI cannot cancel, postpone causality or resolve a player choice. |
| An earlier order has a consequence | Recheck surviving evidence, witness, duty, mood and cooldown. Prefer a relevant follow-up to a disconnected incident. Retain the original date and order in the log. |
| There is space for an optional beat | Filter authored cards by real preconditions, active modal, spacing, recent repetition and observable context. Zero legal options means quiet. One needs no model. For two to five, a seeded pick is always ready. |
| A model suggests an ID | Request ahead using redacted tags only. Validate request ID, revision, current eligibility and expiry at a logical boundary. Reject stale, duplicate, malformed and invented answers. Record choice or fallback, candidate IDs, seed stream, version and accepted words as inputs. Replay never calls a provider. |

Quiet, rising pressure, crisis and resolution follow the ship. Let a quiet crossing stay beautiful. Give the AI the narrow job of choosing which unresolved human concern is most interesting **now**. Use existing D-7/D-21 prose limits, numbers from the sim, Spire light/hum and ambiguous instrument readings only. No raw trust score, hidden truth, past-run hints or visible director. New games vary admissible worlds, evidence, crew and event opportunities, preserving measured stars and physics. The current voyage log ends with the run (D-68). Keep the 100 subjective years, Standard 100,000 Earth years and eventual factual Earth and society epilogue distinct from a two-leg review (D-154). No mid-run reseeding to rescue a story.

### 4. A responsive Godot host

Keep NDJSON v2 and the long-lived process. First run without protocol changes. Only after the experiment, negotiate the next unused minor after integration with [#532][work] (2.22) and Wave 16 (2.23). Require explicit support for new rules or stay on the old route. Preserve the current `changes` protocol. Add only missing order IDs, accepted/refused receipts, resource reservations and public observation timestamps.

```text
click / key → open immediately from latest confirmed view
            → pending order with plan or occurrence ID
            → one ordered queue → AILANG → validated change + receipt
            → publish confirmed view → redraw affected stations
camera / input / UI animation continue on every display frame
```

1. **Test the smallest fix.** Integrate #511 in a comparison build only, retain its send-anchored deadline and bounded reads. Follow D-180's proposed drop of missed wall slots, never an accepted tick or intent. Only the next legal fixed input advances the world. Count slowdowns. No oversized catch-up tick. Leave D-180 and merge approval open.
2. **If stalls remain in the bridge**, put pipe reads, writes, framing and expensive decode under one owner off the frame thread. Keep one request in flight. Transfer complete immutable results through a bounded mailbox. Only the main thread touches scene nodes. Process player orders before unsent heartbeats, preserve order between player inputs and validate against the current plan. Bound the queue, reject excess visibly, coalesce only unsent replaceable previews. A timeout is indeterminate. Never retry a commitment blindly. Discard old session replies on restart. Test launch, exit, EOF, partial bytes, stale ACK, double click, AI relay and a hung child.
3. **If simulation throughput limits 4×**, profile pure step vs encoding, cache unchanged projections, then test batches of identical logical steps with per-step event and interruption checks. Stop at input boundaries. No multiplied physics step or invented time. Report achieved speed separately. Maintain guided real-time boosts, cruise cut and braking (D-40).
4. **If motion still judders**, sample presentation between confirmed poses in the same continuous phase only. Interpolate camera and cosmetic motion first. Use a package-verified trajectory sample for physical views or hold at the last valid sample. Never blend across handoffs, holds, new headings or receipts. Clocks, light, sound and sky refer to the same sample. Measure the extra sample delay. Never predict a discovery.
5. **If UI or GPU dominates**, update stations on relevant changes, retain the mounted chart, defer offscreen work and stage first-use uploads. Measure sky, geometry, monitor views, UI layout and texture uploads individually. Preserve angular accuracy, legibility, the seated perspective and ambient motion. Run physics goldens on any affected effect.

**Engine decision.** Compare like for like on the target laptop. A recorded-state Godot run retains real frame-by-frame presentation with the sidecar removed. Compare with a minimal Godot view of the same stream and an empty-window control. A smooth recorded run directs work to scheduling or sim cost. A slow full view with a fast minimal view directs work to the measured rendering or UI pass. A slow empty window invalidates attribution to the game.

If a minimal representative scene still misses after the measured fix on two independent valid sessions, bring a separate decision for a small native Metal comparison on macOS. Match star count, HDR, sky transform, ship geometry, text, resolution, camera trace and input. Require it to meet the same budgets and goldens before considering migration. Price the rest of the UI, accessibility, audio, export and test rebuild separately. A web client suits a distribution change. A second general-purpose engine such as Unity or Bevy would also need the cockpit, shaders and tests ported. None removes a synchronous wait by itself. Keep ADR 0001 unless evidence and a replacement ADR justify changing it.

### 5. What the captain plays

Visual concept for the seated cockpit, using the existing [bridge routes](../../reports/bridge-routes.html). At a glance the player sees a tempting destination, a cost paid aboard and a home signal falling behind. The sky remains visible.

```text
 ┌ last image from home ─── received date ───── Earth now ──┐
 │       ⇠ old light           through the bow               │
 │     ◉ spectrum A  ─────── ship ───────── ◌ carrier B      │
 │        age / confidence                 age / confidence │
 ├──────────────────────────┬───────────────────────────────┤
 │ route and speed          │ watch portrait · current work │
 │ ship time   ━━━          │ what finishes before arrival? │
 │ Earth time  ━━━━━━━━━    │ pending order · return to log │
 │ free mass   ▓▓▓▓░░       │ review course → confirm       │
 └──────────────────────────┴───────────────────────────────┘
```

Use independent labelled units and accessible text equivalents. The bars compare like units between plans. Earth now is a clock estimate, never a picture from the future. Click or hotkey opens a station with 0 ms intentional delay. Remember focus, selected star, scroll and interrupted task across panels. Camera glides in the background. Keep cost and action visible above expandable conversations at both review sizes.

* **At Earth.** After bringing the warning, see two observed leads from the same survey. One has a possible biosignature. The other has a weak carrier whose source may have fallen silent. No guaranteed aliens. Automatic detection continues. Pin a lead, compare feasible burns, see last-light evidence and arrival uncertainty, then confirm. Start the pilot here for quick comparisons and also test entry from the opening.
* **On the crossing.** A named linguist wants time to decode the carrier. Compare remaining work with proper time to arrival. Fast travel can leave the task unfinished. A captain can choose a slower legal profile before commitment or stay afterwards where port work is enabled. Show the real task and opportunity cost. If the crew-work dependency is absent, use the existing crew hold and defer the decoding claim. Never simulate work in UI.
* **On a later watch.** In an eligible Spire incident, damping calms the watch but loses the trace. Recording preserves it at a social cost. Show the saved trace as prominently as the mood change. Allow deferral and recovery via F6. When eligible, a steady crew can compare clocks or risk a fresh pulse. A shaken one may demand an account instead. Explain the link through the original receipt. No guaranteed incident.
* **At arrival.** Place the old spectrum beside the new reading, and the quoted time and mass beside actuals. On a living world, evidence can justify study without contact. At a carrier, choose whether to transmit, who speaks and what knowledge leaves. Only light crosses. Use the same town policy and delayed response in the next departure briefing. Distinguish an unanswered call from a disproved hypothesis.
* **Leg two.** Recalculate routes from changed position, remaining stock, new information and crew needs. A direct high-speed hop can preserve a life yet leave too little for the desired onward burn. A quiet ship with time to spare can favour a slower crossing and keep the route open. Demonstrate both in real reachable states. End the review on a factual log, leave the campaign playable. A fresh game is the player's way to try another strategy.

## Acceptance criteria

R0 exercises the applicable comparison gates. The remaining targets describe proposed work. `late-reply-test` comes from #511. Use the matching bundled runtime on PATH. Report missing dependencies and invalid samples as unmeasured.

**Performance protocol.** Freeze base revision, package hashes, preset, seed, data, camera, inputs, build type, OS, power, display refresh, resolution, VSync and renderer. Record cold launch to first interactive frame separately. Compare the combined review base, runtime-only change and #511 independently, then together. Use the same input tape for delivery tests and a separate real-time interactive pass for speed. Include normal opening, docked bridge, chart pan and first open, plan/commit, boost, cruise across at least ten monthly decisions, 4×, crew hold, dispatch and arrival. Repeat three paired warm runs per arm, alternating order, at least 60 seconds of transit each. Record every run and report each scene separately.

Capture p50/p95/p99/max frame intervals, counts and runs over 33.3/50/100 ms, click to first visual feedback and to receipt, sim queue age, round trip, reply bytes, parse/apply, CPU and available GPU timings, repeated world samples, actual tick rate and memory. Compare local frame counters with display presentation timing where available. Leave unavailable GPU data blank. No public upload, credentials, raw prompts or personal content. Match local profiling to the installed build. Keep the rig gate independent.

| R0 comparison | Question answered | What to keep fixed |
|---|---|---|
| A · Review build with rc.5 | Where does play actually hitch? | Identify the installed build first. If it differs, retain its trace separately. |
| B · A with exact 1.0.0 | Did the release improve step time or introduce drift? | Same sim source, package content, input bytes and renderer |
| C · A with #511 | Does avoiding a late heartbeat wait resolve the hitch? | Same runtime and workload. Apply only the relevant PR delta to A. |
| D · B with #511 | Does the combination meet the goal and sustain 4×? | Compare against B and C individually. Check final tick and received events. |
| E · Confirmed snapshots replayed locally | What cost remains without a live sim? | Feed the same decoded states at the same logical cadence, retain view updates. Separately replay raw lines to isolate parsing. |

Use recorded AI traffic throughout, plus a no-provider control. Keep the review and proposed arm identical in quality settings. Leave the first slowdown visible in the report even if warm runs eliminate it. If the delay is specific to one interaction, add that interaction to the repeatable tape before changing anything.

| ID | Command | Evidence required |
|---|---|---|
| A0 baseline | `make ship-finish-profile-test sim-bridge sim-pipeline-test` and `make voyage-rewrite-trace` | Reproduce or bound the complaint with paired traces and a recorded-world control. A forced 85 ms delay appears in the trace. Instrumentation overhead measured with counters off. Report baseline failures separately. |
| A1 runtime | `runtime/bin/ailang --version`, `make strict parity replay crew-parity finder-perf-test` and `make voyage-rewrite-runtime` | Release v1.0.0, installed app and CI agree. Compare identical logs per runtime and mode, no unexplained byte changes, report time and memory by workload. |
| A2 responsiveness | `make late-reply-test voyage-rewrite-transport` | With 85/250 ms delayed replies, fragmented input, 4× and failure injection, UI still responds, no frame-thread blocking read, duplicate commit, dropped receipt, skipped hold or post-timeout mutation. Simulated delay cannot advance physics. |
| A3 native | `make ship-finish-review-report REPORT="$REPORT"` and `make voyage-rewrite-compare` | Proposed 1080p 60 Hz laptop goal in each warm run, p95 ≤17 ms, p99 ≤20 ms, no game-caused frame over 50 ms, p95 input feedback ≤50 ms across at least 30 interactions per run. In uninterrupted steady cruise sustain ≥95% of requested pace at both speeds, no unbounded backlog. Report all outliers and arrival/first-open hitches. |
| A4 rig | `make bench SCENE=bridge AILANG=runtime/bin/ailang` | Existing AC12, 2560×1440, transit p99 <16.7 ms with docked p99 ≤16.7 ms, quiet and sampler rules including D-147 post check at +3 s. Separate review evidence, no GPU wait for routine PRs. |
| A5 causal economy | `make finder-test evidence-test evidence-d68 inner-outer-parity voyage-rewrite-ledger` | Bot and app produce matching choices, refusals and stock per tick. Test exact funds, just short, duplicate commit, simultaneous fabrication, brake reserve, dense medium, skip and arrival. Mutants crediting ice, leaking hidden truth, double spending or releasing a reply early must fail. |
| A6 pacing | `make orchestrator-replay-test dispatch-roundtrip-test dispatch-chain-test voyage-rewrite-pacing` | Empty pool stays quiet, cooldown holds, no model stalls. Offline, recorded valid, late, malformed, duplicate and now-illegal cases reproduce. Compare intervention and seeded fallback on the same visible histories. |
| A7 strategy | `make strategy-guardrails strategy-illumination-check strategy-game-run voyage-rewrite-playtest` | Run the three layers below on real sessions. A review pack checks coverage and links observed choices to receipts. Human judgement remains required. |
| A8 physics and art | `make physics lint-precision m4-physics-probe lore-check`, `make golden`, `make capture` | Bind HB and RS examples in `tests/test_physics.gd`, CPU/GPU comparison for every changed SR/GR case, inspect reference renders and verify Archive unlocks. Use targeted free-GPU cases or nightly coverage per project rules. |
| A9 integration | `make ci-fast`, `make test`, `make voyage-rewrite-review` | Fast CI, targeted gates, nightly full results, independent cross-family evaluation ≥70/100, one combined review with Mark's explicit visual/audio OK. No publication or merge implied here. |

**Three layers for A7.** First run pure AILANG legality, conservation, hidden-field mutation, early-lock and dominance checks. Repeat the historical 56 schedules and add held-out seeds. Second, run MAP-Elites with Beacon-Sprinter, Ark-Shepherd, Earth-Tethered, Archive-Skeptic and random controls. Inspect viable differences in elapsed times, reserve, crew continuity and what was learned. For each main decision demand a pair of reachable situations where preference can reverse for a stated reason. Separate never eligible, offered, deferred, chosen and consequential. A forced incident only validates plumbing.

Finally observe fresh players using only what the screen shows. Start with “You have the watch.” Before confirmation ask what they give up. At arrival ask why home looks old and what they would do differently. Compare the same seed across builds in counterbalanced order, then a different seed. Record confusion, surprise, dead time, perceived agency and the decision they want to revisit. Block expansion if players cannot connect an order to a later consequence or explain why faster is sometimes worse. Never tune to a single score or a preferred choice split.

## Sub-milestones and estimates

| Order | Scope and stop | Estimated changed lines incl. tests |
|---|---|---:|
| R0 · First approval | Local baseline, exact v1.0.0 comparison, reversible #511 trial, recorded-state control, A0–A1 and applicable A2–A4 measurements. Bring traces and smallest recommended change back to Mark. | 650–1,200 |
| R1 · Only measured fixes | Resolve the identified waits or hot passes, prove A2–A4. Skip components already meeting targets. If rendering alone fails, stop for the engine decision. | 850–1,700 |
| R2 · Shared rules | One versioned planner, reservation and causal receipt path for captain and bots. A5, A8. | 1,400–2,500 |
| R3 · Two legs | Connect the seated bridge, contact and existing watch consequences. A6–A8. Dependency check on port work and W16-3 before promising a playable exchange. | 1,400–2,600 |
| R4 · Compare and decide | A7 and A9, compare to prior route, verify rollback and present findings before replacing any default. | 700–1,300 |

R0 is a **decision gate**, not permission for R1–R4. If #511 plus the release meets both performance tests, retain it subject to D-180 review and skip the transport rewrite. If unable to measure the laptop, report the gap. After approval, use the normal sprint plan and progress record before code, test first and evaluate independently. Preserve the old route behind an internal build switch until parity and acceptance. Roll back by selecting the previous code path for new sessions, never by rewinding a player's decision.

## Risks and mitigations

* Smooth rendering can mask stalled world time. Enforce delivered pace and log sample age alongside frame times.
* A strict economy could strand the captain early. Run reachable-route audits before enabling it. Explain when a return becomes infeasible. Never add matter quietly.
* Parallel branches can change protocol and UI assumptions. Recheck main, the combined review and PR heads at sprint start. Keep #543's AI work, #532's work semantics and Wave 16's contract in their own changes. Do not fast-forward the shared dev channel from this branch.
* Exact light-time may need new geometry and package work. Keep the contact claim out of acceptance until validated. The estimates exclude upstream package publication, engine ports and wait time for native or human review.

## Open questions for Mark

1. **R0 approved.** Keep Godot for the local comparison of the official runtime and #511. Merge and distribution decisions remain open.
2. **Target and late ticks?** Recommend the A3 laptop target plus unchanged AC12 and D-180 A for the experiment. Higher native resolution costs more GPU time. Carrying missed wall time into one step changes the replay stream. Default is measurement only, with no D-180 ruling.
3. **Which strategy pilot follows?** Recommend two legs with enforced internal mass and causal contact, retaining the fictional bubble. A presentation-only pass is smaller but cannot validate scarcity. Default keeps D-70 readout behaviour and defers the pilot until R0 review.

## Design-repo changes this needs

No canon edit for R0. Before R2, document activation of D-69 beyond the D-70 R2 readout, the budget scope, reference tolerances and contact timing checks. Reconcile the W16-3 near-field delay with [Signals §2][signals] and link the Archive comparison. Get approval for any new rule or check value. A renderer replacement requires a successor to ADR 0001. No change to measured star positions, the origin story or the secrecy of the loop.

## Deliverables

R0 returns a private comparison report, reproducible input tapes and a recommendation to stop, repair a measured path or compare a renderer. Later gates deliver the versioned two-leg build, player observations, reference renders and a migration or rollback decision.

## Verification log

Read on 2026-12-12. Local game `3a4fbc06`, GitHub main `4a2a3afe`, design main `37f233d`. Historical timings are reported observations. This section records the pre-implementation inspection. New measurements belong in the sprint report.

| # | Claim | Command | Result |
|---|---|---|---|
| V1 | Review scope | `git log --oneline origin/main..HEAD`, `gh pr list --repo sunholo-data/stapledons-godot` and same for design | Combined Dispatch and W16-1 M1–2 plus route prototype. Open #511, #532 and #543, design #49 Kerr. No competing whole rewrite among them. |
| V2 | Frame baseline | `rg 'D-147\|D-170' design_docs/stapledon-mission.md`, [7av iteration 107](../r1/m4-7av-transit-hitch-attribution.md) | b3 missed at 17.338 ms. Historical hidden-map optimisation alone did not resolve p99. |
| V3 | Decision day and late replies | `sed -n '253p' design_docs/stapledon-mission-log.md`, `gh pr view 511 --json body,headRefOid` | 108–118 → 73–85 ms on tick 460. #511 at `4d87f9c5` addresses map and guided boundaries. D-180 review open. |
| V4 | Host scheduling | `sed -n '345,410p;590,611p' bridge/sim_bridge.gd`, `sed -n '621,646p;1915,1920p' demos/ship_geometry_demo.gd`, `rg 'sim.drain' ui/galaxy_map.gd demos/{solar_departure,ergosphere_escape_controller}.gd` | 20 Hz, 1×/4×, accumulator cap 4 × pace. Synchronous path polls with 2 ms sleep and 2 s deadline. No drain_tick here. [Bench](../../../tools/m4_ship_bench.gd) enables auto ticks for transit. |
| V5 | Toolchain | `runtime/bin/ailang --version`, `ailang --version`, `gh release view v1.0.0 --repo sunholo-data/ailang`, `rg 'rc.5' .github/workflows/ci.yml Makefile mk/m45.mk sim/ailang.lock`, `tail -6 sim/ailang.toml` | Bundle 109f119 rc.5, PATH 830bd20 post-release, stable published 9 Dec. Package versions in header. |
| V6 | Available mass | `rg -n 'availableKg\|pieceLedger\|totalKg' sim/{core,finder,protocol_civic}.ail`, `sed -n '404,432p' sim/blueprints.ail` | Core 154–157 readout, 1021 quote. Finder 228–229, 444 and 654 use effective mass as nominal. Civic 579 checks blocks. D-70 OQ4 explains R2 scope. |
| V7 | Strategy discrepancy | `sed -n '333,340p;545,553p' sim/strategy_decisions.ail`, `sed -n '839,842p' sim/strategy_runner.ail`, `jq '.guardrails.g_phys, (.guardrails.g_dom.shares[] \| select(.option_id=="deep_harvest_90d"))' data/lab/strategy_illumination.json` | [Tally](../../../data/lab/strategy_illumination.json) reports 56 runs, 272 legs, physics pass, 44 harvest selections. External ice violates D-11, HB §8. |
| V8 | Decision visibility | `cat design_docs/reports/dispatch-consequences.md`, `sed -n '55,94p' design_docs/reports/bridge-routes.html` | [Local pilot](../../reports/dispatch-consequences.md) distinguishes 0/56 from controlled 133/448. Opened existing isolated dispatch-1280-choices.png. Three reactions precede two orders, numeric civic deltas beside qualitative evidence. No human acceptance inferred. |
| V9 | Pacing | `sed -n '1652,1657p;1811,1844p' sim/voyage_events.ail`, `rg 'beatFor\|stepPacedRecorded' sim/protocol_civic.ail` | Echo takes recorded lines. Regular fallback can bypass gamma, resonance and cooldown filters. Reachability of that branch in normal play remains to measure. |
| V10 | Signal arrival | `sed -n '599,614p' sim/contact_network.ail`, `rg 'appraiseAndReply' sim/protocol_civic.ail`, `sed -n '1261p' ui/contact_console.gd` | Sim uses 0.0002 yr below 0.01 ly, civic passes ship position twice, UI uses 0.001 yr for technological targets. W16-3 already owns removing the UI estimate. |
| V11 | Physics and goals | In design checkout `cat vision/core-pillars.md vision/premise-and-loop.md decisions/0001* lore/archive/{two-clocks,earths-voice,photon-drive}.md`, [HB][hb], [RS][rs] | HB uniform values differ from catalogue flights (D-23). 227.4 − 2.26 = 225.14 days, 0.044 × 365.25 ≈ 16.07 days. R3 First Contact pairs two leads. |
| V12 | Existing gate inventory | `rg '^[a-z0-9-]+:' Makefile mk/*.mk`, `rg 'RS-26\|RS-31' tests/test_physics.gd` | Bridge, ship profile, finder, physics, strategy, replay and dispatch targets present. Existing checks alone do not gate the proposed slice. |

[r1]: https://github.com/sunholo-data/stapledons-design/blob/main/roadmap/r1-foundations.md
[r2]: https://github.com/sunholo-data/stapledons-design/blob/main/roadmap/r2-voyage-life.md
[r3]: https://github.com/sunholo-data/stapledons-design/blob/main/roadmap/r3-signals-and-contact.md
[loop]: https://github.com/sunholo-data/stapledons-design/blob/main/vision/premise-and-loop.md
[journey]: https://github.com/sunholo-data/stapledons-design/blob/main/features/phase3-gameplay/journey-system.md
[life]: https://github.com/sunholo-data/stapledons-design/blob/main/features/next/voyage-life-loop.md
[town]: https://github.com/sunholo-data/stapledons-design/blob/main/features/next/inner-shapes-outer.md
[signals]: https://github.com/sunholo-data/stapledons-design/blob/main/features/next/signals-and-instruments.md
[ai]: https://github.com/sunholo-data/stapledons-design/blob/main/features/ai-showcase.md
[resources]: https://github.com/sunholo-data/stapledons-design/blob/main/features/next/bubble-resources.md
[rs]: https://github.com/sunholo-data/stapledons-design/blob/main/physics/relativity-spec.md
[hb]: https://github.com/sunholo-data/stapledons-design/blob/main/physics/higgs-bubble.md
[ob]: https://github.com/sunholo-data/stapledons-design/blob/main/physics/observation.md
[adr]: https://github.com/sunholo-data/stapledons-design/blob/main/decisions/0001-engine-and-architecture.md
[clocks]: https://github.com/sunholo-data/stapledons-design/blob/main/lore/archive/two-clocks.md
[drive]: https://github.com/sunholo-data/stapledons-design/blob/main/lore/archive/photon-drive.md
[voice]: https://github.com/sunholo-data/stapledons-design/blob/main/lore/archive/earths-voice.md
[o3]: https://github.com/sunholo-data/stapledons-godot/pull/511
[work]: https://github.com/sunholo-data/stapledons-godot/pull/532
[v1]: https://github.com/sunholo-data/ailang/releases/tag/v1.0.0
