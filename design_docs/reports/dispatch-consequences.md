# The Spire echo · local playtest · 11 December 2026

[Design](../planned/r3/dispatch-consequences.md) · [Sprint](../planned/r3/dispatch-consequences-sprint.md) · Base 4a2a3afe

Run `make dispatch-review AILANG=runtime/bin/ailang`. This puts a known incident into the real dispatch overlay using precomputed simulation branches. No save or provider needed. For normal flight use `make run`. The incident can be rare in flight.

**First play** · Give a fresh player only “You have the watch. What needs you?” Observe whether they can defer and recover the order, predict a sacrifice and read the outcome. After advancing ask “Why did this come up now?” Record missed cues with consent. Human observations and combined Wave 16 laptop sign-off remain open.

**Replay guide** · Use the beacon or F6. Decide Later keeps the order pending. Pick an order with the pointer or a number, compare the receipt, then advance three ship years. Select Replay from ship year 4 to compare the other order. Damping protects confidence and leaves no trace to study. Recording costs confidence and preserves evidence. A public debrief can occur on either branch. The model may select only an eligible response. Tests used offline selection and a recorded input. No live provider was called.

## What the simulation found

None of the 56 campaign schedules on seeds 42 and 107 offered this incident. To separate opportunity from preference, a controlled sweep sampled 64 seeds across seven policies for 24 ship years each. It used annual checks, fixed resonance 0.35, a mood proxy and first choices outside the pilot. These are diagnostic results, not estimates of player behaviour.

19 seeds offered the incident for every policy. Out of 448 schedules, 133 reached the first order (51 damped, 82 kept recording). 126 reached a second order (39 readings, 24 reopening requests, 63 debriefs). Seven first orders arrived too late for the next watch. Four informed policies always kept recording. ArkShepherd and EarthTethered always damped. Only the random baseline tested the conduit. Before tuning frequency, test whether a cautious captain can see a reason to reopen it. The probe makes immediate decisions and cannot estimate deferral.

## Reproduction and limits

Use the pinned runtime. Local logs and captures below live in `.godot/tmp/`.

| Check | Result |
|---|---|
| dispatch-roundtrip-test | 19 bridge checks and 18 identical protocol replies. Separate pure civic tests cover a ninth logged order. Synchronous receipt and refusal. See daccept.log and dcivic.log |
| dispatch-chain-test, dispatch-ui-test, dispatch-review-test, voyage-events-ui-test | 8 simulation tests, byte-identical fixture across VM and interpreter, 22 control assertions at two sizes, four paths and 51 deck assertions in dproof.log |
| dispatch-capture | 32 assertions in dispatch-visual.log. Inspect dispatch-{1280,1440}-{inbox,choices,receipt,return,watch}.png. Isolated overlay only |
| movable-icons-hud-test | 99 checks in dhudfinal.log |
| strategy-guardrails, strategy-illumination-check, orchestrator-replay-test | 56 campaigns, 272 legs, zero early locks and 12 replay beats in dguard.log |
| dispatch-personas-test | dispatch-matrix.json and dispatch-sweep.json contain per-policy decisions |
| strategy-game-run | 26 assertions and 354 replies. Fixed a failed final-state comparison by using the game's Reach registry for this replay. Final state matched and repeated VM streams matched. See dfinal.log. A subsequent stale fixture-length assertion was corrected and rerun in dproof.log |

The replay button and the displayed second-order findings passed on all four paths in drestart.log. These checks cover the pilot. Full CI, exhaustive hidden-field mutations, a blind causal review, cross-family judgement and combined-build acceptance are outstanding.
