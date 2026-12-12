# Voyage R0 · What slowed the crossing?

**Private review · 12 December 2026** · [Flight guide](voyage-r0-review.html) · [Flight recorder](voyage-r0-results.html) · [Reproduce the measurements](voyage-r0/reproduce.md) · [Design](../planned/r3/voyage-rewrite.md)

**Keep Godot 4 and AILANG 1.0.0. Keep this trial available for comparison. Hold the merge.** On the return at 4×, the typical frame went from **509 ms to 17 ms**. The trip took **56.7 seconds before and 63.9 seconds in the trial**. The ship still advanced close to 1×. Keeping the camera responsive while waiting for an update solved much of the visible hitching. Plotting a course and actually moving faster need separate work.

The smallest next step I recommend is to reuse the planet index already built by the AILANG session. A disposable test cut a full simulation replay from **103.3 to 50.8 seconds** with every reply byte identical. The package here still uses the original simulation. At 76 updates/s a 2,425-step replay would take 32 seconds. That is a scale comparison, since the actual target applies to steady cruising and the replay also includes orders and arrivals. Keep the 20 Hz physical steps and every decision boundary intact.

**The strongest strategy moment came from the clock.** The same crew member needed help on different sides of Alpha Centauri depending on the burn. On one flight her question was visible for only 1.82 seconds. [Replay those seconds](voyage-r0-results.html#watch). My next design priority is to protect the time to decide and make each answer do what it says. Across eight otherwise identical flights, changing the seed changed the crew and their observations but left all five offered civic cards unchanged.

## Play the comparison

Open **Flight review.html** in `build/voyage-r0`. Use **Fly trial.command** and **Fly control.command** in turn. Press **M**, switch targets, pan with **D** on and off, compare while paused with **P**, then restore Alpha Centauri A at 0.99c. Resume, press **Enter** to check the clocks and hold **Space** to depart. Try 4× and watch both the stars and the clock. Quit normally and use **Show reports.command** to load both local JSON summaries in the guide. The recorder also works without flying.

Both shortcuts use one app, the same seed, no provider and the same ship. Control uses the new reader with blocking waits. It isolates the scheduling change. To see the existing Dispatch choices, start a new game from the app itself. This honours the player’s AI settings and uses a fresh seed. **Try the Spire.command** opens the four recorded branches offline. Leave **Assign** alone for the comparison because it can issue an order on a single click.

For the human review, try one prediction before checking the guide. If you push the drive harder, how much time will it save on Earth, how much aboard, and how recent will the last film from home be when you stop? Then try **F6** on reaching a new star in a campaign. Does the survey option tell you what you will know immediately and what you still have to do? The answers are the most useful feedback for the next design pass.

The [private Mac export](voyage-r0/runtime.json) is ad hoc signed for Apple silicon. The existing `build/macos` app remains untouched. Its build `87dbc8c5` differs from the review base `3a4fbc06` by one HTML document. An [isolated launch](voyage-r0/export-check.tsv) confirmed its bundled rc.5 binary. The main comparison used trial code at `dd22e650`. The current app at `45e9c9a7` corrects when chart presses are timed. Both use the official v1.0.0 release with unchanged packages. [Both simulation entry points](../../bridge/sim_bridge.gd) request bytecode. The command-line interpreter is a separate comparison. Nothing was published.

## What changed on screen

### The ordinary Crew screen, twelve full round trips

This is the best estimate here of how a new game will feel once you are on the bridge. I used the menu’s direct start with a fixed seed, the painted ship and 335,189 stars at 1920 × 1080 on an M4 Max Mac Studio. The cap was 60 fps on a 100 Hz display. Each run opened and closed Crew, Contact, Archive, Voyage and pause three times, flew to Alpha Centauri at 1×, inspected and deferred the arrival question in Dispatch, processed a recorded news exchange and flew back at 4×. The tests used the same Godot version and `main` entry as the private export. These are native source runs. None qualify as a scored rig benchmark.

Three repetitions per row passed all 33 checks each. Medians are taken across run statistics. Counts pool all three runs. A is the earlier game, B changes only the binary, C uses the trial host with the earlier runtime, and D pairs the trial host with the release. All arms arrived twice at rest with the expected clocks and 15 monthly marks.

| Game and runtime | Out / home in real seconds | Typical home cruise frame | Home cruise frames over 50 ms | 1× / 4× cruise updates/s | Station key to frame, p95 |
|---|---:|---:|---:|---:|---:|
| A · original, rc.5 | 60.5 / 56.7 | 509 ms | 112 / 112 | 19.9 / 20.8 | 48 ms |
| B · original, 1.0.0 | 60.7 / 58.5 | 516 ms | 112 / 112 | 19.9 / 20.4 | 47 ms |
| C · trial, rc.5 | 63.7 / 63.7 | 17 ms | 0 / 3,839 | 18.4 / 18.8 | 42 ms |
| D · trial, 1.0.0 | 64.4 / 63.9 | 17 ms | 7 / 3,843 | 18.4 / 18.6 | 31 ms |

**A new frame can show the same simulation state.** In D, 2,643 of 3,843 home cruise frames showed the same tick as the previous frame. The typical gap between newly available states fell from 508 to 50 ms. At 1× the typical gap was about 50 ms on both hosts and the 95th percentile actually rose from 87 to 100 ms. At that speed the clearest benefit is that the camera can still respond while waiting.

**Some visible stalls remain.** During outbound cruise, 72 of 3,132 frames in A took over 50 ms. None of the 3,942 frames in D did. All seven slow frames on the home cruise in D were in the third run. They totalled 559 ms. The longest took 101 ms. No measured bridge work in those seven took more than 1.6 ms. A preflight check at 96% GPU use had stopped that series. It resumed after two idle checks and a fresh guard. The cause of those later delays is unresolved. The median 99th percentile for the *whole* transit in D was 20.4 ms out and 21.4 ms home, with worst intervals of 239 and 101 ms across all three runs.

**Thirty verified key transitions per run** measured press to next frame submission. Every D run came in below 32 ms at the 95th percentile. Opening Crew for the first time still took about 73 ms. B had one run at 148 ms for the 95th percentile. These are synthetic inputs. They do not measure display presentation or the time to a confirmed order. [Sessions](voyage-r0/panel-runs.tsv) · [Phases and state updates](voyage-r0/panel-phases.tsv) · [360 inputs](voyage-r0/panel-inputs.tsv) · [Conditions](voyage-r0/panel-conditions.tsv) · [Repeat the course](voyage-r0/flight-probe.md)

### Isolating the scheduling change with the same runtime

These are three pairs of live flights on the same Mac. The source sessions used the exported app’s simulation entry, the painted ship and 335,189 stars at 1920 × 1080. They used the older input recorder, which selects the Crew roster. The regular decision panel was measured separately above. All numbers below are medians of the three run statistics, except pooled counts. The 99th percentile is the frame interval exceeded about once per hundred frames.

| Live outbound flight | Blocking control | Trial |
|---|---:|---:|
| Whole flight, 95th / 99th percentile | 107 / 498 ms | 25 / 58 ms |
| Whole flight, longest interval | 829 ms | 644 ms |
| Over 50 ms, including first opens and orders | 155 | 72 |
| Of those, also over 50 ms inside the bridge | 110 | 4 |
| 1× cruise, 99th percentile | 129 ms | 25 ms |
| 1× cruise, frames over 50 ms across three flights | 36 / 1,040 | 0 / 1,386 |
| 1× cruise, updates per second, minimum 19 | 20.1 | 18.3 |
| 4× cruise, typical interval | 486 ms | 17 ms |
| 4× cruise, frames over 50 ms across three flights | 75 / 78 | 1 / 2,462 |
| 4× cruise, updates per second, minimum 76 | 21.5 | 18.9 |

The control often ran multiple steps during one long frame. It produced about 26 frames per 4× segment, making its 99th percentile the single worst interval. The trial keeps the last confirmed state visible. At 1×, about 70% of trial cruise frames repeated a state and the 95th percentile of time since the last update rose from 35 to 68 ms. Movement can still look uneven. [All flights](voyage-r0/flight-runs.tsv) · [Every phase](voyage-r0/flight-phases.tsv) · [Long intervals](voyage-r0/flight-slowest.tsv)

**Responsiveness depends on the action.** The 95th percentile from a synthetic press to the next frame submission was 31 → 32 ms across 30 verified station and pause transitions per run. First helm open went from 51 to 96 ms. From Space down to departure, including the required 1.5 s hold, took 2.35 → 1.93 s. Physical input, display presentation and time to a confirmed order are separate. [Station presses](voyage-r0/station-presses.tsv)

**A correction to the original six recordings.** Their all-key p95 was 155 → 112 ms. The local recorder could start after the chart handled a shortcut, missing some elapsed time or the change of view. Treat that figure as historical. The 30 scripted transitions above start before dispatch independently. The correction leaves the frame intervals and simulation receipts intact. The guide flags earlier recordings. New chart tests below include the shortcut handler.

**In the exported app** the first native trial reached the observer after 26.9 s and had a 622 ms peak. Across three warm pairs on the docked bridge the 99th percentile fell from 41.7 to 19.6 ms. All warm intervals over 50 ms occurred in the first 3.5 s. After that, an exploratory comparison gives 19.9 → 19.5 ms. Routine reply latency at the 95th percentile rose from 55 to 87 ms. These brief 1,230-frame tests did not include orders. [App traces](voyage-r0/app-bridge.tsv)

## Where the time went

### Drawing and simulation

I replayed the same 2,425 updates without a live simulator. The empty window uses the same timing loop. The minimal view keeps the camera, exposure, observer transform and star field. The full view adds the ship and stations. Raw playback also parses the reply text.

| Native playback | 1× frame p99 | 4× frame p99 | 4× updates/s |
|---|---:|---:|---:|
| Empty window | 18.6 ms | 18.6 ms | 80.0 |
| Sky | 18.6 ms | 18.6 ms | 79.9 |
| Whole ship, decoded | 18.9 ms | 23.8 ms | 79.9 |
| Whole ship, raw | 19.0 ms | 24.7 ms | 79.9 |

The full view sustained the requested rate here. It still missed the frame target at 4×. The sky alone was close to the empty window. Replacing the engine would leave the measured cost of producing the next state intact. Retain the renderer and retest after the measured work. [Playback](voyage-r0/view-runs.tsv) · [By phase](voyage-r0/view-phases.tsv)

**Launch conditions matter.** The same empty 60 fps headless loop had a 149 ms p99 from the development shell and 18.6 ms through macOS Launch Services. A 16 ms delay without a game had a 144 vs 18 ms p99. The report uses the latter launch path for Mac timings and retains the [shell results](voyage-r0/shell-runs.tsv) separately. The [timer control](voyage-r0/timers.tsv) establishes a difference in the environment. Its precise cause is unknown.

### Waiting for replies

Two launch methods, three repeats, two paces and six combinations of executable, reader and scheduling gave **72 matching two-leg replays**. Every run had 2,416 routine inputs and nine inputs with orders, with identical input, startup, reply and final-world digests across configurations. The complete response file was 93,637,185 bytes. The table shows the 36 Mac launches, without a window. A+ and B+ use the trial reader in blocking mode. B+ is the control in the app.

| Host and AILANG | Non-order work on host, p99 at 1× / 4× | Delivered updates/s at 1× / 4× | Typical order work at 4× |
|---|---:|---:|---:|
| A · original, rc.5 | 53.6 / 68.3 ms | 19.8 / 21.7 | 147 ms |
| B · original, 1.0.0 | 54.0 / 77.8 ms | 19.8 / 21.9 | 140 ms |
| A+ · new reader, rc.5 | 53.0 / 75.7 ms | 19.8 / 21.5 | 147 ms |
| B+ · new reader, 1.0.0 | 51.9 / 77.5 ms | 19.8 / 21.9 | 139 ms |
| C · trial, rc.5 | 1.16 / 1.18 ms | 18.7 / 19.2 | 142 ms |
| D · trial, 1.0.0 | 1.16 / 1.12 ms | 19.0 / 19.3 | 139 ms |

The scheduling change accounts for the large difference. The release alone produced no clear advantage. The non-order column counts every poll, including unsuccessful attempts and the terminal drain. An order can wait for a previous reply as well as its own. In D at 4× there were 7,578 missed opportunities per trip and routine send-to-application p95 was **60 ms**. In a separate [poll probe](voyage-r0/poll.tsv), 7,577 of 7,588 late polls had no data yet. A bigger read buffer is unlikely to solve this particular delay. [Runs](voyage-r0/host-runs.tsv) · [Confirmed intervals](voyage-r0/host-phases.tsv) · [Individual orders](voyage-r0/order-costs.tsv)

### Time inside AILANG

A direct pipe test lets the simulator run as quickly as it can, without rendering, pacing or competing requests. The [visibility query](../../sim/protocol_worlds.ail) rebuilds an observed-planet index, even though [the session](../../sim/protocol.ail) already has it. A short allocation profile including startup and 302 updates attributed 42.07 of 50.97 GiB of cumulative allocations to map insertion. These numbers measure allocation traffic. The live memory footprint was far smaller.

| Same inputs on v1.0.0, three paired runs | Current simulation | Reuse index in a test copy |
|---|---:|---:|
| Replay wall time / child CPU time | 103.3 / 137.1 s | 50.8 / 55.7 s |
| Peak resident memory | 1,290 MiB | 1,153 MiB |
| Ordinary step, typical | 38.6 ms | 17.4 ms |
| Crew decision day, 15 per trip | 85.0 ms | 66.8 ms |
| Evidence refresh, six per trip | 177 ms | 148 ms |
| Arrival, two per trip | 299 ms | 279 ms |

The short profile with index reuse measured 9.29 GiB of allocations, including 533 MiB in map insertion. The full replies matched byte for byte in all six runs. Prove ordering of multiple planets per star, blank host IDs, cache lifetime and version parity before considering integration. A separate [day log](voyage-r0/monthly.tsv) marks crew turns 1, 31, …, 421. These are decision opportunities. They do not all interrupt the captain. [Service runs](voyage-r0/service-runs.tsv) · [By kind of update](voyage-r0/service-ticks.tsv)

**What did that buy with the game clock running?** I put the same disposable change through the direct start and the ordinary Crew and Dispatch screens with no window. Across three pairs, the home leg at 4× fell from **64.1 to 41.5 seconds**. Cruise rose from 18.6 to 28.6 updates/s, equivalent to about **1.43×** at the requested 4×. Outbound at 1× went from 64.5 to 61.6 s, with cruise rising from 18.4 to 19.3 updates/s. All six sessions passed 33 checks. Live timings generate slightly different input counts, so the byte comparison comes from the fixed tape above. Faster service was useful, but a full 4× still needs a second improvement. [Sessions](voyage-r0/index-runs.tsv) · [Phases](voyage-r0/index-phases.tsv) · [How to repeat](voyage-r0/flight-probe.md)

### The chart, arrival and opening

**For the smoothest chart today, pause with P and toggle the gas overlay with D.** In eight new windows at `45e9c9a7`, the menu let the captain change the selection almost immediately. With the gas visible, none of 32 selections got a submitted frame before the requested course came back. A fast local selection alone can still feel like a frozen game. With gas hidden, the median pause shortcut dropped from 61 to 10 ms. Hiding gas only affects the display.

| Clock and chart | Selection to application | Selection to next frame | Selection to frame with confirmed course | Frame before receipt |
|---|---:|---:|---:|---:|
| Running, gas visible | 457 ms | 600 ms | 600 ms | 0 / 16 |
| Running, gas hidden | 426 ms | 526 ms | 534 ms | 4 / 16 |
| Paused, gas visible | 76 ms | 124 ms | 124 ms | 0 / 16 |
| Paused, gas hidden | 53 ms | 10 ms | 71 ms | 12 / 16 |

These are pooled medians across both scheduling modes, from the chart's selection method to the relevant callback. The first draw after application is a submission proxy. All 64 plan IDs and targets matched. The test switched between Barnard’s Star and Alpha Centauri A, alternated which clock setting came first and ran the visible batch first. The longest confirmation was 888 ms. Each of the 48 pause, resume and close keys registered once. [All plots](voyage-r0/chart-plots.tsv) · [Shortcut timings](voyage-r0/chart-presses.tsv) · [Reproduction and limitations](voyage-r0/chart-check.md)

- **Picking a course.** Nine target switches on v1 took a median **552 ms** while the observation time advanced, and **7.2 ms** while paused, measuring the sidecar alone. The older runtime took 543 ms while advancing. The [Finder cache](../../sim/finder.ail) includes position and time. A paused benchmark misses the ordinary live case. Account for the observation epoch on a pending plot and revalidate it at departure. Freezing evidence silently would give the captain stale information.
- **Catalogue size.** Both local exports use `main`. A source tree with the separate 297,123-row navigation registry can use `mainReach`. Its median switch was 1,608 ms live and 8.4 ms paused. One live v1 switch reached 2,957 ms, longer than the 2 s gameplay deadline. This test ran without that deadline. The navigation registry and rendered star field are different assets. [Switches](voyage-r0/chart-runs.tsv) · [Tapes and hashes](voyage-r0/chart-digests.tsv)
- **Panning.** With the world frozen, the typical native interval was 45.5 ms with gas visible and 16.6 ms with it hidden. Drawing the gas took about 26 ms. The Finder list alone took about 3.5 ms during a refresh, even in the hidden-panel control. Test retained chart geometry and updates only when inputs change. Keep the gas in the physical model. [Layer controls](voyage-r0/chart-layer.tsv)
- **First arrival.** In all six timed headless playback runs, step 1206 was slowest. Preparing Alpha Centauri’s planet took about 77 ms. Generating the three 256 × 128 textures alone took 75.8 ms. With identical maps already prepared from the confirmed arrival the view opened in 2.9 ms, compared with 78.7 ms cold. Both image and world digests match. Split this work after confirmation. It is unsafe to reveal a discovery early. [Step timing](voyage-r0/step-timing.tsv) · [Texture control](voyage-r0/arrival-texture.tsv)
- **Opening and interruptions.** The headless opening still peaked near 1.19 s on both paths. In six pause checks, a pending reply survived 2.28 s and the session resumed from tick 90 to 170. In separate controlled tests Dispatch preserved deferral and a real crew escalation remained held. The forced hold step still took about 108 ms on the trial. [Events](voyage-r0/events.tsv)

### Earlier return with the wire recorder

I flew the menu's direct start with a fixed seed, opened and closed five stations or controls 30 times, departed at 0.99c and opened Dispatch with **F6** at Alpha Centauri. The live arrival offered a survey or recovery. The game paused and the ship clock stayed fixed. Deferring preserved both pending items. I then sent the recorded news request and answer, plotted Sol and set 4×. The tests require the three stages of each crossing, consecutive replies, arrival at rest twice, 15 monthly marks and the correct final clocks. The original and trial builds both got home.

| Native session, first set | Out at 1× | Home at 4× | Transit p99 out / home | Home cruise frames over 50 ms |
|---|---:|---:|---:|---:|
| A · original, rc.5 | 60.5 s | 58.3 s | 52 / 681 ms | 37 of 37 |
| B · original, 1.0.0 | 60.5 s | 57.7 s | 64 / 651 ms | 37 of 37 |
| C · trial, rc.5 | 64.7 s | 63.9 s | 19 / 21 ms | 2 of 1,290 |
| D · trial, 1.0.0 | 65.0 s | 63.8 s | 19 / 20 ms | 1 of 1,290 |

In one original return frame the simulator advanced 12 ticks. The maximum in D was two. The trial drew many more frames while taking longer to reach the same destination. Absolute counts of slow frames alone can conceal half-second freezes.

The first native set and all 12 matched headless repetitions used the existing input recorder. That option also opens the older Crew roster and writes every request to disk. Median headless totals for the two legs were about 117.5 s in A and 126.8 s in D, summing the medians by leg. Each of the 12 runs passed 31 checks. An additional C display pass took 90 and 85 s while background work increased. It is included separately. The next GPU check read 100%, so I stopped native testing until the GPU was free. [Return runs](voyage-r0/return-runs.tsv) · [Transit and phases](voyage-r0/return-phases.tsv) · [Display conditions](voyage-r0/display-conditions.tsv)

## What is already a good decision?

### How much life to spend on the way out

These are three separate departures from the real helm to the same star, roughly 4.321 light years away. All reached rest at the target. Each row matched its forecast to within 0.000001 years and the forecast radiated energy to within six parts in ten billion. Both releases and the interpreter produced identical responses per profile. That establishes agreement inside this model, which assumes a fictional bubble. It does not establish that the drive is realizable.

| Existing profile | Days aboard | Earth years | Latest Earth broadcast received, since start | Drive energy in kg equivalent |
|---|---:|---:|---:|---:|
| Conserve mass | 756.0 | 4.791 | 171.7 days | 3.93 |
| Standard cruise | 224.9 | 4.365 | 15.9 days | 8.54 |
| Relativistic push | 10.7 | 4.321 | 58 minutes | 79.79 |

Pushing instead of standard cruise buys **214 days of life aboard**. It saves Earth **16 days** and costs an extra **71.25 kg equivalent**. What could a watch finish with those 214 days? Which observation is still worth making if the latest message you have from home was sent less than an hour after departure? These are good questions for a strategy game. Show them with the planned route's own quote. The generic Finder estimate can show 6.80 kg before a plan is returned. It should be clearly distinguished from that plan.

At the midpoint of the standard return, Earth was 6.47 years on. The newest possible light was from year 4.23, but the ship was out of the beam and the last broadcast was still from year 0.28. It caught up on reacquisition. At home the crew had aged 1.23 years while Earth aged 8.73. The [interactive guide](voyage-r0-review.html) lets you follow that delay. [Burns](voyage-r0/burns.tsv) · [Phases](voyage-r0/burn-phases.tsv) · [Signal](voyage-r0/signal.tsv)

**The missing constraint is real.** The current ledger showed 20,000 kg available after each of those very different flights. D-70 deliberately keeps the energy figure as a readout. A player can value speed today, but preserving those kilograms cannot yet buy a future journey. Spending mass in an isolated bot test does not address this. Keep the physics in AILANG, then make the player and the self-play agent ask the same session which flights remain legal.

### A choice made in orbit

I held the return orders fixed and tried all three answers at the same arrival. All 2,428 replies matched across both VMs and the interpreter for each answer.

| Order at Alpha Centauri | Mood / trust change | Change in content / aligned citizens | New watch candidates on receipt |
|---|---:|---:|---:|
| Defer | 0 / 0 | 0 / 0 | 0 |
| Survey | +4 / +6 | +16 / +24 | 0 |
| Recover first | +8 / +4 | +32 / +16 | 0 |

The civic consequences match the card. The [survey wording](../../sim/voyage_events.ail) also promises an immediate sweep. Removing only `changes.civic` gives **the same entire remaining reply stream** through Earth. The order by itself delivered no further evidence or different physical cost on this route. The client can navigate to a different panel and the captain can then do more. That is a distinct action. Use a receipt to tell the captain precisely what has happened and what remains to be ordered. [Decisions](voyage-r0/decision.tsv) · [Resolver](../../sim/protocol_civic.ail)

### The 19 days Meera had

On seed 107 the ship's medic, Meera Desai, hit stress 86 on day 241. She asked how a rest period fit with the captain's priorities. Her question disappeared on day 260, but the hold remained. At the measured return pace those 19 days took **1.82 real seconds**. After waiting at least 1.5 s to press **C**, the original game opened Crew on day 268, when the question had already gone. In the trial, Crew opened on day 257. By the time the check looked again 2.6 seconds later, it was day 281. The screen now offered a different card. [Play the four seconds](voyage-r0-results.html#watch) · [Watch timeline](voyage-r0/watch-days.tsv)

In free navigation this hold stops the automatic crew decision in question while the ship keeps travelling. This differs from a guided crossing hold. In the [earlier roster test](voyage-r0/crew-live.tsv), the first frame that noticed the hold was day 245 in A and day 241 in D. Neither resolved it for the player. These individual headless observations cannot establish how often this happens to players.

I paused in three fresh sessions and activated one of the three enabled buttons on **Meera Needs a Decision** once in each. I repeated the test with the same day-241 crew data in the old and new consoles. Each runtime replayed both resulting input streams.

| Button | Local assignment | Order to the simulation | Medic at Earth on day 449 |
|---|---|---|---|
| Clarify Scope · medic | In progress | Resume the watch immediately | Work complete, stress 71 |
| Second Voice · counselor | In progress | None | Still held, stress 86 |
| Staged Plan · analyst | In progress | None | Still held, stress 86 |

This is a specific mismatch between the [assignment card](../../ui/crew_decision_cards.gd), the [command selected for the member](../../ui/crew_console.gd) and the [ship's rules](../../sim/crew_auto.ail). The first option advertises a morale gain, town trust and a fatigue cost. The immediate receipt cleared the hold. Meera's work status became `declined` and the recovery concern was still open. Her stress, fatigue, morale and trust were unchanged at that instant. Her subsequent recovery was a later outcome. The other two choices changed client estimates and issued no command. A new AI story cannot make those promises reliable.

One outstanding movement reply arrived after the pause in each trial. I checked all 156–159 receipts during each pause. The clocks stayed at the first returned values and the card stayed put. I [repeated the five flights in a fresh copy](voyage-r0/instrument-check.tsv). The second look without pausing was on day 283. The three paused outcomes were unchanged. **P** buys time to consider the options. A valid order can still take effect while time is paused. [Normal Crew screen](voyage-r0/crew-buttons.tsv) · [Matched replies](voyage-r0/crew-choices.tsv)

### What changes on a replay?

Eight runs used the identical two-leg tape with no model request and only the seed changed. The 40 card records collapsed to **five distinct cards**. All eight offered the same harvest, arrival, loss of Earth's beam, recovery of the beam and arrival home in the same order, at the same ticks with the same choices. Four were tied to the journey. Only the harvest was a regular pacing event.

The world was more varied. Across the eight runs we saw 103–124 candidate entries at Alpha Centauri and five to fourteen crew concerns per voyage. The crew, received programmes, dust and visible evidence changed. The clocks, motion and energy ledger agreed. Only seed 107 raised a crew hold. Treat it as a reproducible case. A larger campaign sample would be needed to estimate frequency. [Seeds](voyage-r0/variety.tsv) · [Cards](voyage-r0/offers.tsv) · [Holds](voyage-r0/holds.tsv)

**The burn can change the story.** With Conserve Mass, Meera's day 241 came on the outbound crossing. Standard cruise got her to Alpha Centauri first. On the slow outbound leg the two tested seeds also offered different intervening events, a vigil for Earth and a disturbance in the interstellar medium. On the fast outbound leg, ten complete crew days elapsed. Neither seed saw that extra event. Test whether slower travel is worth choosing for work or relationships. Do not equate event counts with interest. [Crew by burn](voyage-r0/crew-burns.tsv)

### What the AI can safely control

Recorded news, a request left unanswered, and no request all returned the same flight, crew, observations, civic events and legacy additions after isolating the AI fields. A template was available immediately. The unanswered request remained open at Sol and expired once at tick 4807 in an extended zero-time control. This tests the fallback. It leaves the quality of a live writer unmeasured. No online provider or personal key was used. [News controls](voyage-r0/news.tsv)

The existing **Try the Spire** example has four recorded paths. Its [earlier campaign study](dispatch-consequences.md) found zero offers in 56 reference schedules. A separate controlled sweep reached the first order in 133 of 448 schedules. This is a reason to measure eligibility, offer, recognition, decision and later effect separately. R0 added no new narrative logic.

## Acceptance and outstanding risks

| Gate | Decision from this run |
|---|---|
| A0 · Baseline | **Reproduced.** Blocking 4× freezes appear in live flights. The 85 ms delay and frame counters are observable in tests. The [observer](voyage-r0/observer.tsv) took 6.4–7.3 µs per idle update in the main headless comparison and 5.5–5.7 µs in the retest. Both measured under 0.1 µs when disabled, its default. This excludes file I/O and drawing. An earlier idle sample took 9–15 µs. |
| A1 · Release | **Parity passed. Timing passed on the isolated retest.** The release, local CI pins and private app use v1.0.0, commit `32083c8`. The older app is still rc.5. The existing strict compilation and VM parity gates, 12 replay sessions and six crew cases passed. Both binaries matched all 2,427 historic responses and caught a one-bit negative control. Finder passed its byte check in all three sessions. Under load it missed the 10 ms limit at 11.10 and 17.44 ms per click. Once the other tests finished, the [same gate](voyage-r0/finder-gate.tsv) passed at 5.97 ms per click and 0.48 ms per evidence encode. These clicks keep time fixed. |
| A2 · Late receipts | **Partial.** Polling worked for delayed heartbeats. Tests exercised 85 and 250 ms, both paces, fragmented input, pause, failure, stale plan, queued refusal and exactly one commit. With [injected delays](voyage-r0/delays.tsv), the worst polling boundary was 2.03 ms versus 406 ms blocking. A synchronous order still took up to 413 ms. A late poll leaves confirmed time unchanged. A reply already in flight can arrive after a pause. Orders, explicit drains and several other paths still block. |
| A3 · 1080p laptop | **Unmeasured on a laptop.** On this Studio the whole flight misses the 17/20 ms p95/p99 and zero >50 ms goals. Routine input met 50 ms at p95 in the paired trials. Plotting and first use did not. Steady cruise missed the 19 and 76 updates/s goals. |
| A4 · AC12 | **Unmeasured.** The 2560 × 1440 test requires the quiet rig, sampler and post-check. Background work and remote-display processes ruled out scoring the Studio. No GPU test was initiated with an occupied GPU. No laptop or AC12 result can be inferred from these numbers. |

**Verification.** Local `make ci-fast` passed again after review. Additional passes included 1,112 physics checks, 110 bridge checks, eight pipeline cases, 134 guided departure checks, 205 map checks, 139 console checks, 107 reason-card checks, 12 late-reply cases, 67 boundary checks and 56 trace checks in each mode. Recorded Dispatch, orchestration, Earth feed, painted ship and launcher tests also passed. Timed scripts distinguish clean exits from parse failures and missing summaries.

**Review follow-up.** A separate agent in the same model family scored this comparison [85/100](../../.ailang/state/evaluations/eval_R3-VOYAGE-R0_round_1.json) and then [89/100](../../.ailang/state/evaluations/eval_R3-VOYAGE-R0_round_2.json). The second review found a malformed file could show a percentile for zero samples. The final guide rejects that case. The host, view and offline guide checks rejected 32, 30 and 19 deliberately damaged records respectively. The original host and view measurements still pass. The guide accepted all 30 real examples tested.

In a separate headless round trip with the recorder enabled, all 2,743 sent ticks matched replies. This included [seven orders](voyage-r0/review-trip-orders.tsv), two confirmed departures and a final empty heartbeat at shutdown. A late slot counts one missed poll. Use frame and receipt timestamps for elapsed time.

**Limits.** The full nightly and GPU golden suites were outside this comparison. Four lab cases still have strict bytecode exclusions under AILANG #2310/#2311. Some verification tools also report evaluator fallback for file I/O. Import still reports the existing starmap CSV translation errors. Godot also warned of resources left at shutdown in scripted sessions on both versions. Those messages remain unresolved. The app still needs Mark's visual and play review and an independent cross-family evaluation before any merge.

**Known failures.** The existing `no-twitch-test` returned 26 passes and ten failures. In [matched copies with uploads off](voyage-r0/input-guards.tsv), both A and D printed the same ten failed assertions. Some cases entered the story opening while asserting a quiet bridge or guided flight. With the direct start and controlled clock, both had 39 passes and the same two failures, a held roster row and the single-press Assign guard. Both also logged a freed lambda capture. The 600 seconds of fake time exercised 2,399 simulation ticks on the old host and only 15 in the trial. A real-time return or a fixed tape provides stronger evidence of delivery. Crew behaviour was left unchanged.

The existing [D-187 discrepancy](../planned/r3/wave16-w16-1-sprint.md#ac2--compare-failing-check-names) affects `ai-stub`, `ai-adapter`, `ai-godot` and `ai-relay`. Both builds had the same failing checks. The five normalized stub outputs, lane and prompts matched between releases and interpreters. The bridge had 92 passes and two failures and the relay 62 passes and four failures. Changing only the expected image-model literal in disposable test copies yielded 94/94 and 66/66. The original expectations, product configuration and reference files remain intact.

**Launch and packaging.** The first candidate could fail before the sidecar greeted the game. A cold extracted hello took 41.2 s, warm 8.8 s. The fix allows up to 75 s for first-time preparation in an exported app with no cache. The normal gameplay deadline remains 2 s. The final extracted package passed offline launch, signature, title, both schedules, assets, all 44 sounds through a dummy driver, four Spire paths and arrival at rest. Its single cold 120-callback check took 22.3 s. The [original paired checks](voyage-r0/export-check.tsv) took 41.5 s on the old app and 26.6 s on trial `dd22e650`, with peak resident memory of 4,851 and 4,120 MiB. Warm checks took 28.0 and 13.2 s. These include startup and shutdown. A controlled time to the first interactive frame remains to be measured.

## Recommended next decision

1. **Keep the current Godot presentation and use AILANG 1.0.0 bytecode for the world.** Both releases agreed on the outputs. The measured first win is less work per tick in game code. The comparison gives no case for replacing the engine.
2. **Approve a narrow R1 performance pass separately.** First test the observed-planet index against randomized ordering, duplicate hosts, seed changes and both catalogue sizes. Require byte identity and repeat the service, live and recorded comparisons. Next isolate what still costs more than the 12.5 ms available per 4× tick. Keep orders visible and pending until their own receipts. Revalidate each plot, keep pause and hold barriers and test the chart layers and first-arrival work independently. Do not mask late service with larger physics steps or a longer in-flight deadline.
3. **Before adding story volume, repair the link between a choice and its consequence.** Require a specific, confirmed command and a receipt for each crew option. Make the faster flight, the work left unfinished and the mass still available change the next real decision. Only then let a bounded AI select among legal prompts using evidence the crew could possess. An empty watch and a voyage without a provider must both work. Reuse the seeded tests, then test distinct play styles and ask a fresh captain what changed their mind.

The eight-seed probe does not replace the proposed self-play, diverse captain or human playtests in A7. R0 authorizes none of the further rule changes. The prior application and the blocking control remain available. No campaign, package rule, public build or shared branch was replaced.
