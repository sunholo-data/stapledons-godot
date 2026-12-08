# R2-2 sprint plan — Crew work and Archive NPC gates

## Goal

Run the existing Wave 4 checks in the nightly `make test` and run the AILANG parity check in GitHub's `make ci-fast`, following `CLAUDE.md`'s fast-tier and pure-sim requirements. The controller measured both standalone gates green on `34303e46` (~28 s for AILANG, ~24 s for Godot including import). Read-only dry runs with the recipe shell disabled found zero invocations of either check in either aggregate.

## Audit

Status reflects the design's player-facing acceptance. Wave 4 landed the W2/W4/A2/A3 components and their tests. The live paths below still have gaps.

| Slice | Status | Evidence |
|---|---|---|
| W1 · Crew console | shipped | `demos/ship_consoles.gd` mounts the Crew console. `make crew-console-test` checks work cards and refusals. |
| W2 · Stay at a stop | unshipped | `sim/crew_work_effects.ail` has `stayAWhile` and the Crew console emits `stay_a_while`. `sim/protocol.ail` has no handler for that intent. |
| W3 · Renewable work | unshipped | `data/crew/scenario.json` lists one departure recipe per member. The recurring pack and claims are outstanding. |
| W4 · Ship consequences | unshipped | The helpers and Crew readouts landed. `sim/core.ail` does not use the effect helpers, and `sim/protocol.ail` publishes baseline Archive health without work repairs. |
| W5 · Auto-run work loop | unshipped | `sim/crew_auto.ail` handles standing orders and holds. The recurring offers depend on the W3 pack. |
| A1 · Archive actor and parity | unshipped | `make crew-parity` uses the embedded `data/crew/scenario.json` roster through `sim/crew.ail`. The roster has no Archive actor. The six cases in `Makefile` and `sim/tools/crew_parity.ail` include no Archive-aboard comparison. Pinned `crew_core` 0.6.1's `archive_test.ail` tests journal retention. |
| A2 · Special crew card | unshipped | The live Crew console mounts the card. `ui/archive_crew_card.gd` supplies fallback trust and integrity, and `demos/ship_consoles.gd` supplies no live Archive NPC state or dispute wiring. The fixture checks are in `tests/test_crew_work_and_archive_npc.gd`. |
| A3 · Spire presence | unshipped | `ui/archive_presence_view.gd` and `ui/archive_ask.gd` provide five presence states. The live terminal answer panel in `demos/ship_consoles.gd` displays the question and answer as text. |
| A4 · Voice delivery | not-loop | `data/ai/cast/archive.json` marks Charon provisional pending Mark's audition. |

## M1 · Wire the existing gates

1. In `mk/ai.mk`, add `test: crew-work-effects-test` and `ci-fast: crew-work-effects-test` beside the sim target, and `test: archive-npc-ui-test` beside the UI target. Follow the local prerequisite style in `mk/star-surfaces.mk` and `mk/sound.mk`. The UI gate uses Godot import and belongs only to `test`.
2. Edit only the command cells in [crew-work.md](crew-work.md) and [archive-npc.md](archive-npc.md). Give W2 and W4 both `make crew-work-effects-test` and `make archive-npc-ui-test`. Give A2 and both A3 rows `make archive-npc-ui-test`, which exercises the card, presence states and two-press dispute confirmation.
3. Add one `CHANGELOG.md` bullet under `## Unreleased` naming the two gates and their tiers.

## Acceptance commands

| ID | Command | Expected result |
|---|---|---|
| AC1 | `make -n test \| grep -c 'crew_work_effects_test.ail'` | Count ≥ 1 |
| AC2 | `make -n test \| grep -c test_crew_work_and_archive_npc.gd` | Count ≥ 1 |
| AC3 | `make -n ci-fast \| grep -c crew_work_effects_test.ail` | Count ≥ 1 |
| AC4 | `make -n ci-fast \| grep -c test_crew_work_and_archive_npc.gd` | Count 0 |
| AC5 | `make crew-work-effects-test` | rc 0 and `crew-work-effects-ok (strict VM = interpreter)` |
| AC6 | `make archive-npc-ui-test` | rc 0 and `archive-npc-ui: 25 passed, 0 failures` |
| AC7 | `make uid-guard` | rc 0 |
| AC8 | `make script-gate-lint` | rc 0. Target exists in `mk/script-gates.mk`. |
| AC9 | `make crew-work-effects-test` with the mutation below | Nonzero rc and the named W2 test fails. After restoration, AC5 is green again. |

For AC9, save a temporary copy of `sim/crew_work_effects_test.ail`, change `r1.shipDays == 1` to `r1.shipDays == 2` in the one-day/one-week clock test, and run the target. Restore from the copy even if the run fails unexpectedly, verify equality with `cmp`, then rerun AC5. The evaluator repeats the control.

## Not in this sprint

- **W3 renewable work** requires crew-lab authoring, claims and a `crew_core` release.
- **W5 auto-run work** depends on the W3 recurring recipes.
- **A1 Archive-aboard parity** needs an Archive actor scenario and a parity recording that exercises it.
- **W2/W4/A2/A3 live integration** needs separate runtime changes. M1 routes the component tests already present.
- **A4 voice** requires an attended audition and API/TTS spend.
- **Moving either design to `implemented/r2/`** requires the outstanding design criteria to be met.
- **Wave 6's unwired `spire-director-test` and `orchestrator-replay-test`** belong to a separate row.

## Risks

- The fast tier adds about 28 s on the controller's host. Use the pinned AILANG and its package cache. Godot import remains part of the nightly path.
- GNU Make can execute recursive recipe lines even with `-n`. For a read-only count of these direct prerequisites, pass `SHELL=/usr/bin/true` to the dry runs. Run the actual gates on the qualified host.
- The existing green gates qualify the components listed above. Live voyage behavior remains open where the audit identifies missing integration.
