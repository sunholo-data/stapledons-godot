# R3 · From survey to first reply

[Design](../../design_docs/implemented/r3/arrival-and-contact.md) · [Sprint](../../design_docs/implemented/r3/arrival-and-contact-sprint.md) · [First evaluation](../../.ailang/state/evaluations/eval_R3-ARRIVAL-CONTACT_round_1.json)

The 13 December laptop flight reached a gas giant, showed an unrelated picture and accepted repeated clicks. A chart confirmation lay outside the visible control. The repair keeps Godot and AILANG 1.0.0, including the existing R0 flight transport. The largest mistake was semantic. An entry for a possible planet had been presented to the captain as an invitation to talk.

## What changed in play

| Rehearsal | Local evidence on the live ship | Captain's next decision |
|---|---|---|
| `quiet` · seed 424246 | Alpha Centauri A b, banded giant, planet candidate. No carrier detected. 0.616 years on board, 4.365 years on Earth. | Inspect the actual giant or review another course. Its status concerns its orbit. |
| `bio` · seed 424242 | Proxima Centauri b, O₂ and CH₄, red edge. 0.605 years on board, 4.289 years on Earth. | Investigate possible life. There is no channel for a message. |
| `radio` · seed 1170324 | A local carrier at Proxima b. The receiver starts at 8% comprehension. | Decode, stay silent or leave. Choose what to reveal and who will speak. A signed receipt precedes a response. |

These are separate seeded runs. Each shortcut flies a real course in one large advance. The regular 4× crossing can include different crew interruptions. Both variants begin without a conversation. A first reply can arrive in flight. Its record stays attached to its source. The sender can forward a returned plan to Earth once, with light time from where the ship is now. Exact orbital phase is unavailable for that delay. The simulation uses the catalogue host position.

## What review uncovered

The first evaluation of `ce222ca3` failed. A focused station could swallow the arrival. Leaving before a reply opened the receiver at the wrong place. The regression cases now exercise arrivals through Crew, Contact and the chart, F6 from six stations, a reply on the way to Alpha, the historical receipt and a single report to Earth. Repeat encounters show existing trust. Live transmissions use protocol 2.23. Replaying a legacy session keeps its old contract. An old save may still contain a relationship recorded in error.

I repeated a first message on the radio seed with every pairing of five messages and eight speakers. All 40 started with the same digest of visible state after decoding. All 40 received the same offer, Magnetic Dust Deflector, an alliance, a relay favour and a 0.32 trust increase. No relay beam had been sent to Sol yet. That is one controlled example. It does not show that every encounter plays the same. It gives us a practical standard for a strategy review tool. Hold the starting facts fixed, change one choice, and show what actually changed after the reply and the next leg. No rewards were rebalanced in this repair.

A further check on `589813d8` caught a misleading success. The interior test printed OK after a script error. Leaving the helm had freed an unused course card. A new embedded-window case failed, then passed once the card stayed a hidden child of the layout. The smoke test also passed a refusal list as formatting arguments. Both bridge layouts now reject either a script error or a formatting error. The 71 course checks and 67 voyage boundary checks passed at `c9383ad0`.

## Verification and cost

- `make arrival-flight-test` passed 49, 32 and 53 checks with each catalogue configuration. Without Reach, `make arrival-moving-reply-test arrival-rehearsal-test` added 44, 47, 46 and 28 checks. The local fast tier passed again at `c9383ad0`, including twelve replays, once the new profile had the pinned audio dependency.
- Guardrails covered 56 voyages and 272 legs. Three of four agency checks and six of sixteen persona cells were active. The three-leg visible-state bot passed. These checks cover pathologies and give no assurance that every message creates an interesting choice.
- The strict export inventory verified 3,128 items with zero skips. The signed app passed cold start, controls, sound, Spire, voyage and all three rehearsal launches after an archive round trip. A local installer rehearsal used the original checksum and extraction code against staged files with process termination and auto-launch disabled.
- The change from `10596284` through `c9383ad0` adds 5,459 lines and removes 691 across 91 files. The estimate was 3,200 additions plus adaptation of the 1,403-line illustration change. More coverage was needed for interruptions, timing and travel. No live paid provider call, full nightly or player acceptance is implied. The exported app still reports pre-existing catalogue importer diagnostics during its build and Godot reports resources at process exit.

## Artwork and continuity

The 1152 counter included procedural scenes. On the Studio the 11 indexed orbital views were all procedural. In 1158 the live inspector starts with the surface model and offers a separate impression when image generation is enabled. Three isolated launches with a JPEG fixture showed that a successful impression persists in the library, a second request can read it entirely locally and offline play hides the button. The legacy stage-based gallery is separate. The live receiver does not yet accumulate pictures of the message, its speaker or the answer. The offline review paths intentionally spend nothing.

## Private build

[Independent review](../../.ailang/state/evaluations/eval_R3-ARRIVAL-CONTACT_round_2.json) scored 94/100. The installer returned `StapledonsVoyage-v0.4.0-dev.37-living-bridge-1158-gc9383ad0-macos.zip`, SHA-256 `548a39cfb1e8db55f447c75e51dd21e314c4570e3edfebf014550eadbe8a44d1`. Its complete app tree and signature matched after independent download. To rehearse, quit the game, then run the following from the checkout.

```sh
NO_OPEN=1 tools/install_review_build.sh --dev
open -n "$HOME/Applications/Stapledons Voyage.app" --args -- --review-orbit=radio
```

Check the version in the title or the download name. The existing macOS bundle field is 0.1.0. Use the survey, decode, transmit once and wait. Answer any crew call before advancing, then return with X. F6 recalls the dispatch. The ship can leave before the answer. In that case, review the receipt in flight.

## Handoff

The repair is limited to this flow. The dedicated design roadmap has broader K2–K4 criteria for contested translations, consent and civilisations. Keep those rows open pending a separate review. Mark's laptop and visual review remain outstanding.
