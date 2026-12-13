# R3 · From orbital survey to a reply

**Status** · Implemented in private Mac build 1158 on 13 December 2026. [Sprint](arrival-and-contact-sprint.md) · [Evaluation](../../../.ailang/state/evaluations/eval_R3-ARRIVAL-CONTACT_round_2.json) · [Retrospective](../../../docs/sprint-retros/R3-ARRIVAL-CONTACT-retro.md). Mark’s visual review is pending.

**Release** · R3 integration, no separate row in [Signals and Contact][r3]. This supplements [Wave 16](../../planned/r3/wave16-live-ai-contact-and-charter-policies.md) W16-1 and W16-3 and the [R0 comparison](../../planned/r3/voyage-rewrite.md). Larger rewrite phases and policy charters remain separate.

**Priority** · P0. A player can manufacture an alien relationship or lose access to the next journey.

**Implements** · [Contact §§2–7][contact], [Destination finder §§1, 5, 7][finder], [Living worlds §§1–2, 4][worlds], [Signals §§2, 4, 7][signals], [relativity §§2, 5, 7][rs], [bubble §2][hb] and [ADR 0001][adr].

**Depends on** · AILANG 1.0.0, worlds 0.3.1, observe 0.2.2, relativity 0.14.1, Godot 4.7.2, the applicable parts of draft #543 and the [ledger](../../stapledon-mission.md#decision-ledger). Estimated 3,200 lines with tests in five milestones, plus existing W16-1 work. Evidence pinned to `10596284` below.

## Game vision alignment

| [Pillar][pillars] | Relevance | Score | What the captain sees |
|---|---|---:|---|
| Choices Are Final | ++ | +2 | One signed packet costs one disclosure. Viewing a route never commits a crossing. |
| The Game Doesn't Judge | + | +1 | A quiet system is a finding. Staying silent remains available. |
| Time Has Emotional Weight | ++ | +2 | At Alpha, compare 225 ship days with 4.36 Earth years. Waiting for a reply consumes time. |
| The Ship Is Home | ++ | +2 | A named speaker and the crew's response outlast the open console. |
| Grounded Strangeness | ++ | +2 | Keep a ringed giant on screen. Report an unexplained signal separately from its possible source. |
| We Are Not Built For This | + | +1 | A crew can decipher a primer and still have no answer. |
| Hard sci-fi authenticity (spec) | ++ | +2 | A received packet follows the sim clock. No artificial surface features follow from a catalogue entry. |
| **Net** | | **+12** | **Go for the repair and a repeat of the flight.** |

## Problem

Two pictures show a world, a third shows an unrelated imagined scene. The panel calls a quiet arrival technological, hides the survey event, and accepts a different payload repeatedly. The next route's review button begins at y=727 inside a chart only 538–600 units high in the failing cases. See V1–V8. A captain cannot tell what the crew saw, what they sent or how to leave.

## Goals and non-goals

Show what changed, what remains uncertain and one immediate next action. Preserve route review, consent, silence, old replay minors and access by mouse or key. Preserve the physics, ship, star catalogue, existing appraisal and approved AI budgets. No automatic repair of old trust records, invented inhabitants, new canon, policy change, paid image requirement or new engine.

## Design

Use the observed host and body to explain a survey, the simulation receipt to explain a transmission and the returned signal to announce contact.

1. **Packages.** Retain the package graph. No new maths. Use sim clock, travel, viewing and delay values with float64 scalars. No independent light-lag or near-c subtraction in Godot.
2. **Pure AILANG.** Gate real decoding and exchange on crew-visible evidence for this host. Distinguish a detected planet, possible biology, a carrier and a response. Absence of a detection proves neither death nor life. Validate the composed order before mutation. Keep the sequence and dedupe in the session. Use the existing appraisal and light travel result. Hold the reply and its observable consequences until due. Respect D-7/8/11/20/21/67/68. No truth-table peeking or hidden random choice in the UI.
3. **Transport.** Follow W16-3 at additive minor 2.23, reserving 2.22. Include the actual speaker, supported payload selection, host and sim sequence. Show a rejection or waiting state. Reject repeats, missing or unsupported fields and stale targets. Preserve previous minors. Keep the eight recent receipts and a single dispatch per received exchange. Only a genuine first answer warrants a first-contact headline.
4. **Godot.** Bind the arrival model to the active body. Keep seed, rings, light, orientation and phase coherent across sky and inspection. Label any enhanced light. Keep the actual view available during optional illustration requests. Adapt #543's bounded failure and stale-callback handling to the R0 bridge. No claim about life from artwork.
5. **Interaction.** Show arrival and survey evidence even with a station open. Offer inspection and chart access. Separate the selected body from its route host. A fixed, reachable action opens a review for that same host, with a reason if blocked. Scroll the details when necessary. Keep departure a separate hold. Signing a packet gives immediate feedback, then a receipt with its real wait. The first received answer interrupts play with the crew's account and a record the player can read again. Use existing screen access with 0 ms walk requirement. Optional AI may illustrate or voice only recorded, sim-legal material. Offline play has the same decisions.

**Decision quality.** The card explains the message, speaker and disclosure risk before transmission. A map reveals locations, an efficiency design gives away knowledge, and waiting trades crew time against possible misunderstanding. A new uncertain carrier and a familiar high-trust host should prompt different discussions. Course review exposes Earth time, ship time and cost. Check guardrails, MAP-Elites captain variety and a player-visible think-aloud pass separately. Do not rank play by a single fun score.

## Acceptance criteria

| ID | Observable requirement | Check |
|---|---|---|
| A1 | Host and body survive selection. A real click at laptop size reaches review. Stale, unavailable and pending plans cannot commit a different host. | `make arrival-course-test voyage-rewrite-boundaries` |
| A2 | A silent giant never opens dialogue. A biological clue alone cannot unlock it. The same planet remains visible during offline, refused or expired art. | `make arrival-survey-test` |
| A3 | Missing, repeated and wrong-host orders refuse without effects. A valid selected message gets one receipt and a time-gated response. Historical minors remain playable. | `make contact-reply-test strict parity-v2 replay` |
| A4 | One real carrier progresses through decode, send, receipt and a prominent first reply. Check duplicate clicks, reopening, no carrier, stale state, and an unavailable image. | `make arrival-contact-test` |
| A5 | Repeat Alpha from a new flight with no reach pack, then review the next destination. Exercise real controls and inspect rendered views. Check decision quality and build metadata. | `make arrival-flight-test strategy-guardrails strategy-illumination-check strategy-game-run` and `make ci-fast` |

## Sub-milestones and estimates

| Step | Work | Estimate with tests |
|---|---|---:|
| M1 | Chart selection and reachable review | 430 |
| M2 | Identity, survey, lighting and bounded artwork | 620 plus W16-1 |
| M3 | Pure exchange and protocol, evidence and replay | 950 |
| M4 | Live controls, arrival briefing, receipt and crew event | 850 |
| M5 | Flight regression, independent evaluation and private packaging | 350 |

## Risks and mitigations

The old save can carry a mistaken relationship. Never infer a new first contact from it. Mixed hosts can contaminate a chart or a late illustration. Check both identities and reject stale callbacks. Legacy simulation fixtures and offline demonstrations may have intentional sample data. Keep those isolated from live sessions. The draft bridge has diverged from R0, so check the relay callback against both accepted and refused frames.

## Open questions for Mark

1. **Scope and distribution** · Mark approved this repair and updating shared private `--dev` after checks on 13 December. The private update is complete. Public release and later rewrite phases remain separate.

## Deliverables

Paired game and simulation, regression fixtures, a repeatable flight, independent evaluation, a changelog and a verified private macOS download.

## Verification log

The new build at `c9383ad0` passed the scripted cases, full-speed 4× flights, independent evaluation and installer verification. The evidence below describes the original problem.

Code pin `10596284` with the same affected sources as the exported `45e9c9a7`. Canon pin `37f233d`. Disposable runs used local profiles with AI off and the export's catalogue, on seeds 424242 and 424246. The player's save was never inspected.

| # | Claim | Command | Result |
|---|---|---|---|
| V1 | Arrival assumes technology. | `sed -n '1875,1927p' demos/ship_consoles.gd` | Default technological, overridden by stored chart labels without host verification. |
| V2 | An arrival event exists but disappears behind a station. | `godot --headless --script .godot/tmp/follow.gd -- --ship-demo` in the disposable export mirror | At CNS5:3627 after 4.3647 Earth years the survey is queued. X hides it. Esc and F6 open it. No matching evidence row. |
| V3 | The composer sends the wrong order repeatedly. | Same probe, selected Nadia and efficiency blueprint, three presses. `sed -n '1545,1557p' demos/ship_consoles.gd` | Three share_map orders. Trust 0.82, 1, 1. No button lock. |
| V4 | UI values appear before decoding. | `sed -n '175,250p' ui/contact_console.gd` and V2 | 742.6 years, 91% and 42% on entry, 66% after two clicks while the sim then reports 84.26%. |
| V5 | Appearance and evidence diverge. | `sed -n '723,859p' planets/exoplanet_arrival_view.gd` and V2 | Render fallback includes life and technology. Same acen-a-b, seed 1568231086, ring, 11.77 Earth radii in both views. The close-up substitutes another sun vector. |
| V6 | Image status can wait after rejection. | `sed -n '257,362p' ui/orbital_visual_plate.gd`, `git diff --stat d1407d33..ef7746f3` | Feed request with stage as week, polling the cache. Draft #543 supplies the plate path. 18 files, one bridge context conflict. |
| V7 | The chart conceals the control. | `godot --headless --script .godot/tmp/compact.gd -- --ship-demo` in the same mirror and V2 | At 1401×757 and 1280×720 y=745.5 misses the 600-unit viewport. Post-arrival map height 537.5. Emitting the button signal directly opens review. |
| V8 | The chart can drop a planet identity. | `sed -n '1543,1575p;2057,2063p' ui/observation_panel.gd` and V2 | Host-only spotlight, zero position fallback. Three Proxima bodies share one host and have no position in the candidate rows. |
| V9 | Package reuse and release scope. | `git rev-parse --short HEAD`, `rg 'sunholo/' sim/ailang.toml`, `ailang pkg search observe` | Existing observation, worlds and relativity graph. No additional dependency. |

[r3]: https://github.com/sunholo-data/stapledons-design/blob/main/roadmap/r3-signals-and-contact.md
[contact]: https://github.com/sunholo-data/stapledons-design/blob/main/features/next/contact-console.md
[finder]: https://github.com/sunholo-data/stapledons-design/blob/main/features/next/destination-finder.md
[worlds]: https://github.com/sunholo-data/stapledons-design/blob/main/features/next/living-worlds.md
[signals]: https://github.com/sunholo-data/stapledons-design/blob/main/features/next/signals-and-instruments.md
[rs]: https://github.com/sunholo-data/stapledons-design/blob/main/physics/relativity-spec.md
[hb]: https://github.com/sunholo-data/stapledons-design/blob/main/physics/higgs-bubble.md
[adr]: https://github.com/sunholo-data/stapledons-design/blob/main/decisions/0001-engine-and-architecture.md
[pillars]: https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md
