# Evaluation: row 7cm (no-twitch test), commit dc5cd5e9, iteration 212

## Verdict: PASS, 89/100. No blocking findings.

| Criterion | Max | Score |
|---|---|---|
| Meets requirements (a) and (b) | 35 | 33 |
| Test strength | 30 | 24 |
| No regression or weakened check | 15 | 15 |
| Clarity | 10 | 9 |
| Honesty of commit-message claims | 10 | 8 |

## What was run

`make no-twitch-test` (judge-1, pinned runtime): exit 1 (expected), **no-twitch: 50 passed, 4 failures**, 0 SCRIPT ERROR.

```
FAIL NT1 the opening: no player decision intent from any key, click, gesture or button [["M", [{ "k": "crew_orders", "line": "{\"command\":\"orders\",\"preset\":\"critical_only\"}" }]], ["TitleButton", [same]], ["Dock_navigation", [same]]]
FAIL NT1 the opening: nothing but Skip intro and the guide's own steps ends it [["M", "player intents 1", "own [\"finish_escape_prologue\"]"], ["TitleButton", ...same], ["Dock_navigation", ...same]]
FAIL NT3 the Crew console shows the held row
FAIL NT3 no crew decision on one press, the offer included [["Assign_concern_issue-q-t1-engineer_engineer", "crew_resume"], ["..._counselor", "crew_reply"], ["..._analyst", "crew_offer"]]
```

(The two FAIL lines for the opening are abbreviated with "same" for the repeated intent.)

All four state checks (before and after) pass. Opening: 226 inputs, 47 of them buttons, each with the opening playing. Paused or moved on without ending: P, CompassPauseButton, CompassNextButton, Dock_pace, EmergenceNextFlybyButton, the Tab "Pause / resume" button.

Old test (HEAD~1, own settings_dir): 26 passed, 10 failures, matching the stated baseline.

The first full run may have overlapped a controller run sharing `user://test_no_twitch`. All section runs used unique settings_dirs, and the unmutated opening section reproduced the full run's opening lines identically.

## Are the remaining reds true findings?

- **Ends the opening (M, radar title, dock navigation): TRUE.** `open_navigation` calls `escape_controller.skip_to_earth_orbit()` on purpose, so one press irreversibly ends the opening. Whether that is allowed is a design ruling for Mark.
- **Player decision intent: TRUE by the test's existing rule (a player-sourced intent), with a caveat for Mark.** The intent is the default order queued by `_apply_navigation_orders` (`demos/ship_geometry_demo.gd`, about line 1285) when navigation first opens. The player did not choose it. The substance is that a default is journalled as the player's.
- **NT3 (two):** identical to the baseline lines. The diff does not touch `sweep_crew` or `CREW_CONFIRMED`. It only changes the opening mode under it (required by (a)). Not judged further here (row 7bt).

## Mutations (all restored; `git status --porcelain` empty before this report)

| # | Mutation | Family | Result |
|---|---|---|---|
| A | Sweeps run with `opening_mode: emergence` | state assertions | Caught: before-input fails (at rest, in transit, guided voyage), after-input fails (in transit, guided) |
| B | "in transit" entry without commit | state assertions | Caught: both in-transit state checks fail |
| C | Key Z (after M in order) queues crew orders | player intent in opening, inputs after an ending one | Caught: `["Z", hands_on]` |
| D | Key O skips to Earth orbit | ends the opening | Caught: `["O", "player intents 0", ...]` |
| E | Never renew the demo after an ending input | each input in the opening | Caught: unready list from "M (release)" onward |
| F | Key Y (exempt) skips and starts the guided voyage | exemption | **NOT caught.** The mutation printed `started guided voyage: true`; the output was identical to the unmutated run |
| G | CompassSkipButton also queues crew orders | exempt skip with intent | Caught |
| H | Key Q queues `cancel` in the map | unsent map queue | Caught |

## Findings

### 1. NON-BLOCKING: the opening sweep has no "no session started or dropped" check
NT1 includes starting or dropping a session, and the other four sweeps check it. In `after_opening_input`, an exempt or skip input that starts the guided voyage (or Sgr A*) passes unseen (mutation F). Its plan and commit would be `tour`-sourced, and `OPENING_OWN` accepts any `plan`/`commit` from `tour` whatever the target. Nothing in the game does this today, and non-exempt inputs would still be caught by the "ends" check. Suggested fix: assert `solar_tour == null and black_hole == null` after every opening input, exempt ones included.

### 2. NON-BLOCKING: the exemption is mostly honest, but "2" is weakly justified
`EmergenceAckButton`, `EmergencePrimaryButton` and record_event("open_comms") are pinned to settle the escape in `tests/test_spire_prologue.gd` (about lines 781-813, with a mock controller). Keys Y and 2 are not pressed there. At Stage 1 the card offers Acknowledge and "Open Archive [Y]" (`target_hotkey: "Y"`). Nothing offers "2" at Stage 1, so calling it the guide's own step is a stretch, although the Stage 1 to 3 transition on open_comms is explicit code. Its effect (one press ends the opening) is the same as M's, so Mark's ruling on M should cover 2 as well.

The exemption cannot hide a queued or player-sourced intent (mutations C, G, H exercise the same path, which runs before the exemption). Labels do not collide: button labels are node names or "button ...", and release events carry "(release)" so they are not exempt.

### 3. NON-BLOCKING: the button floor is weak
`done.size() >= 5` (plus the two skips) would still pass if the whole Tab-panel layout were lost. Today 47 distinct buttons are pressed. I found no `button_key` collision in fresh compass (18), card (24) or panel (42) layouts. The key keeps only the last child index, so two generated-name siblings in different generated containers could collide silently in future.

### 4. NON-BLOCKING: "every visible button" omits two
The menu and help buttons are excluded without saying so (as the older sweeps do). "Every key" means the fixed `KEYS` list.

### 5. NON-BLOCKING: new engine error noise
The opening section logs `ERROR: Lambda capture at index 0 was freed` from the dropped demos. The baseline log has none. The script gate only counts `SCRIPT ERROR`, so it does not affect the result.

## Coverage compared with the old setup
The only check label missing is "guided voyage: journey state and plan unchanged". It is conditional on `tour == null`, and the guided voyage now really starts, so "no session started or dropped" applies instead. This is not a weakening. NT2 and NT4 (five old failures) now run and pass. NT4's later checks, previously skipped, now execute. The old opening-state M findings are now reported by the opening sweep.

No game code changed.
