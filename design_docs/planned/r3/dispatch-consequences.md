# R3 Dispatch decisions and consequences

**Status** · Development authorised by Mark on 2026-12-11. Two choices for new incidents. Local implementation under review, pending human and independent acceptance.
**Release** · R3, new follow-up to [Strategy playtests and the Spire](strategy-playtest-and-spire-director.md). No separate roadmap row.
**Priority** · P1. Prove one playable chain alongside [Wave 16](wave16-live-ai-contact-and-charter-policies.md). Leave Contact, policy charters and F9 to that work.
**Implements** · [Voyage Life §§1–4](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/voyage-life-loop.md), [Inner Shapes Outer §§1–3](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/inner-shapes-outer.md), [pillars](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md), [ledger](../../stapledon-mission.md#decision-ledger) D-7, D-21, D-67, D-68, D-150.
**Depends on** · Existing civic session, dispatch deck and Spire candidate validation. Retain crew_core 0.6.1 and social_dynamics 0.4.1. No package bump.
**Estimate** · 1,050 lines including tests across three increments. [Verification log](#verification-log) at 4a2a3afe.

## Game vision alignment

| Pillar | Relevance | Score | Mechanism |
|---|---|---:|---|
| Choices Are Final | ++ | +2 | One acknowledged decision per occurrence, still readable next watch |
| The Game Doesn't Judge | ++ | +2 | Two crew members can disagree. Neither option gets a preferred badge |
| Time Has Emotional Weight | ++ | +2 | An earlier decision resurfaces after a skip with its original ship date |
| The Ship Is Home | ++ | +2 | A living watch member raises the consequences of the captain's order |
| Grounded Strangeness | + | +1 | A recorded instrument echo remains ambiguous |
| We Are Not Built For This | + | +1 | Keeping an unsettling observation costs crew confidence |
| Hard sci-fi authenticity (spec) | 0 | 0 | Reuse ship time under [relativity §2](https://github.com/sunholo-data/stapledons-design/blob/main/physics/relativity-spec.md). No new physics |
| **Net** | | **+10** | **Go to planning after review** |

## Problem

The existing six-persona matrix counts burn, stopover and compute decisions. The Godot bot can invoke station and speed commands directly. Both can pass while a person misses an actionable dispatch (V1–2).

There is also a concrete discrepancy to reproduce. The deck marks an order resolved before emitting it. The bridge handler sends only a matching active modal, although the sim accepts logged events too (V3–4). A deferred modal may still be active. Exercise a separate non-modal case before drawing conclusions.

The basalt bus incident offers a joint audit that promises a compute cost. Its civic handler applies mood, trust and related crisis changes. No compute debit appears in that path (V5). On the two advertised social axes the audit matches damping on mood and beats it on trust. This makes a useful test of whether a trade-off is real.

## Goals and non-goals

A first-time captain can find a decision, explain the sacrifice, defer it, return, issue one order and recognise its effect when another crew member responds. Keep the existing inbox. No new dashboard, general tutorial, live model requirement, automatic balance tuning or changes to the galaxy.

## Design

Follow one order from the bridge to a later watch and test whether a player can explain the connection.

### A. Trustworthy dispatches

Start with failing tests for an active civic modal, a logged civic choice outside the modal, a deferred order and a local-only announcement. Identify origin at ingestion. Only authoritative civic choices enter the civic command path. Keep local navigation actions local. Correlate by occurrence ID and choice ID, never by title.

Keep AILANG authoritative. Add an additive civic response carrying the accepted occurrence, choice, ship date and applied effects, or associate the existing indexed refusal with the submitted intent. Keep unresolved civic items addressable beyond the eight-item recent view. Test a ninth entry and explicit expiry beyond retention. Never silently discard a pending decision on rollover. Keep any additional state bounded and in replay.

Godot shows pending immediately, suppresses duplicate input and waits for acknowledgement before marking resolved or navigating. On refusal keep the card available with a reason. On disconnect reconcile before retry. A late reply cannot resolve another card. The inbox distinguishes unread news from orders owed even after opening or deferring. Coordinate modal suppression with Wave 16.

### B. One decision a human can read

Reuse the ticker and card. Example copy for the proposed two-choice pilot, subject to the sim preview and review.

> **Engineering needs an order** · The Archive recorded an echo before the instruments did. Do we keep listening?
>
> **Damp the conduit** · Reassure the watch. Lose the chance to examine this echo.
>
> **Keep recording** · The watch loses confidence. Preserve the trace for a later investigation.
>
> **Decide later** · This order stays in Dispatches.

Show the sim's projected mood and trust changes beside each action, including clamps. Separate certain changes from possible later requests. Preview and commit use the same pure transition. Keep the existing joint audit in historical records. For new incidents gate it behind a demonstrable compute debit or omit it per OQ1. No invented cost.

Use the existing pointer and numbered-key paths, with 0 ms movement requirement, visible shortcut, keyboard access to the inbox and no accidental input through another station. Restore focus after close. Show the accepted order and actual changes in place, then keep them in history. At low trust damping protects the crew. With a steady watch the unique trace can justify the cost. Test both preferences against identical information.

### C. A later choice shaped by the first

Add a bounded public incident record to the pure civic state, with source occurrence, order, ship date and trace availability. A later eligible watch consumes the opportunity once. Damping allows an engineering request about reopening the bus. Recording allows a linguist to ask for a joint reading of the trace. Include a shared alternative such as a crew debrief. Each follow-up offers a real second trade between confidence and access to evidence. Accepting a reading reveals only the recorded observation. Sealing the trace relinquishes access and reassures the watch. Document exact effects in the sprint fixtures. No assertion about the echo's true origin.

Use living speakers from the current crew, with an impersonal watch entry if none qualify. Link the earlier order from the later card, for example “After you kept the conduit open, we recorded a second echo.” Only use this line when a second observation actually exists. Skip and normal advance must agree at the same eligible watch.

The paced-event picker and Spire candidate API are separate paths (V6). Build an explicit adapter at this one decision point. Filter authored follow-ups by the incident, current confidence, living speakers and cooldowns before selection. Empty pool waits. Never relax prerequisites. Give the model only public context and legal IDs. Record the validated selection as a D-7 input. Reject stale, duplicate, malformed and out-of-pool replies. Use deterministic seeded selection offline or on timeout, with no network wait on the UI. A replay never calls a provider. Preserve existing pacing outside the pilot. Only the crew response and an existing Archive cue communicate influence.

## Acceptance criteria

New targets below are proposed. Run with the pinned runtime. Keep human evidence separate from automation.

| ID | Command | Evidence required |
|---|---|---|
| A1 | `make dispatch-roundtrip-test voyage-events-test` | Actual bridge and sim, active and logged cases, Later, rollover, local actions, delayed refusal and double input. Exactly one applied change on success and none on refusal |
| B1 | `make dispatch-ui-test` | Inject pointer and keyboard events through visible controls at 1280×720 and 1440×900. Fail on occluded actions, clipped costs, stolen focus or a missing deferred order. A deliberately covered action must fail the probe |
| B2 | `make dispatch-review` | Capture before, pending, accepted and later states. Validate a dated review record and linked captures. Require human review on the combined dev build before visual acceptance |
| C1 | `make dispatch-chain-test strict parity orchestrator-replay-test` | Same seed, opposite orders, different legal pools. Holding the order fixed, change crew state and show a changed option. Replay accepted and rejected AI fixtures byte-identically offline. Exercise skip, cooldown, death, empty pool and hidden-field mutation |
| C2 | `make strategy-guardrails strategy-illumination-check dispatch-personas-test` | Extend the existing matrix with actual civic transitions. Report reach, offers, deferrals, picks, second decisions and unavailable reasons per persona. Flag dead or dominant choices and early locks. Include a forced incident fixture separately from natural frequency |
| C3 | `make strategy-game-run dispatch-visible-run` | Preserve existing runs. New driver acts only on rendered labels and visible controls. Save observations, expected outcome and observed change. Blind reviewer traces the cause from public evidence alone |

For B2 give a new player one prompt, “You have the watch. What needs you?” Observe without pointing. After deferral ask them to return, explain what they will give up and act. After advancing ask “Why did this come up now?” Record missed cues and wrong predictions verbatim with consent. Revise the first misunderstood screen and repeat with a fresh player. Missing human evidence stays pending. No composite fun score.

## Sub-milestones and estimates

| Order | Work | Lines incl. tests | Dependency |
|---|---|---:|---|
| A | Reproduce and close the acknowledgement gap | 260 | Existing civic path |
| B | Dispatch visibility, preview and human review | 290 | A, OQ1 |
| C | Incident memory, bounded selection, paired runs and second human pass | 500 | A and B |

## Risks and mitigations

Repeated identical stories can masquerade as emergence. Compare paired runs with only the order changed, then only crew state changed, then only legal selection changed. Require a different available action or consequence. A paraphrase fails. Preserve uncertainty when no later opportunity occurs. Keep all diagnostics outside the fiction.

## Pilot decision

Use the approved two choices for new incidents. Restore the joint audit when it can preview and debit real compute. See the [local playtest report](../../reports/dispatch-consequences.md).

## Design-repo changes this needs

No new physics or lore. If accepted, add the dispatch review to the Voyage Life acceptance checklist and document the pilot choice set there.

## Deliverables

Civic round-trip tests, revised dispatch card and inbox, a replayable Spire incident, comparative persona report and a before/after human review record. Add a visual golden case and obtain Mark's combined-build review under the project gates.

## Verification log

Game 4a2a3afe, design 37f233d. Source inspection and committed evidence only except the viewer check.

| # | Claim | Command | Result |
|---|---|---|---|
| V1 | Existing coverage | `head -25 data/lab/strategy_illumination_report.md` | Six informed personas plus random, 56 campaigns, three choice categories |
| V2 | Bot bypasses some controls | `sed -n '288,300p;395,423p' tools/strategy_game_bot.gd` and `make strategy-runs-viewer-check` | Direct station and speed calls. Four stored runs pass schema checks |
| V3 | Local resolution precedes forwarding | `sed -n '1196,1216p' ui/voyage_event_deck.gd` and `sed -n '1827,1836p' demos/ship_consoles.gd` | Local mark and close, then signal. Active modal filter |
| V4 | Log lookup and window | `sed -n '507,518p;681,698p;1010,1015p' sim/protocol_civic.ail` | Log accepted, duplicate refused, eight recent entries exposed |
| V5 | Audit effects | `sed -n '1506,1548p;1797,1820p' sim/voyage_events.ail` and `sed -n '495,505p;687,696p' sim/protocol_civic.ail` | Damping +4/+6, recording −4/−2, audit +4/+8. Civic branch updates town and event state |
| V6 | Selection boundaries | `sed -n '1743,1778p' sim/voyage_events.ail` and `rg 'legalCandidates|resolveDirectorChoice' sim/orchestrator.ail` | Weighted paced draw, 32-entry log and separate legal selection functions |
| V7 | Package pins | `rg 'crew_core|social_dynamics' sim/ailang.toml` | 0.6.1 and 0.4.1 |
