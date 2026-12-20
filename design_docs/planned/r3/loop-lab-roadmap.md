# Loop lab roadmap and handover (2026-12-20)

**Status:** Handover. Mark stopped the attended agents on 2026-12-20 and asked for a write-up so other agents can take the work over cleanly. Each workstream below stands alone. It says where the code is, what is done, what is left, which rulings bind it, and how to check it.

**Read first:**
- `CLAUDE.md` (gates, the D-68 firewall, D-7, determinism, Python policy, filesystem rules).
- `design_docs/planned/r3/loop-lab.md` (the kernel and the TUI).
- The decision ledger in `design_docs/stapledon-mission.md`, rows D-219 to D-239. All were ruled by Mark in attended sessions on 2026-12-19/20 and recorded with `mission_answer.sh`.

## 0. Where things stand

| Item | State |
|---|---|
| Play branch | `play/loop-lab`. Mark plays the text game from the clone `~/dev/sunholo-data/stapledons-godot-loop-lab` with `stapledon` (tmux; ttyd page on the tailnet). |
| Tern client | Tern 1.0.0 is installed on the Studio (`/Applications/Tern.app`, `~/.local/bin/tern`). The remote service runs (launchd `so.stencil.tern.remote`, UDP 8376). `tern web serve` was started by hand on 127.0.0.1:8377 and registered on the start page as "Tern (Studio sessions)" (tailnet port 8486; its token gives a full shell). Mark plays the rich version with `stapledon-tern` (`~/.local/bin/stapledon-tern`, which defaults to the clone `~/dev/sunholo-data/stapledons-godot-screens`). |
| Draft PR #568 | Tern spike (TSP renderer, `sim/loop/tern.ail`, `tools/play/tern_input.zsh`). Superseded by #570. |
| Draft PR #570 | `feat/six-screens` @ 19ea89f3. D-234 six screens in the text game and Tern, the loading card, frame diffs, and the lag fix (idle CPU about 0). All targeted gates passed (see the PR). |
| Branch `wip/six-screens-round2` | @ dd09fbd9, pushed. Unfinished round 2 on top of #570: live voices in Tern, browsing while the game advances, the commit card, the quit fix, empty states, column sizing. Mid-way, `play-quick` and `loop-firewall` passed; nothing else was run. **Start W1 from here.** |
| Mission loop | launchd `dev.ailang.mission-stapledon` every 2 h, executor Gemini Neon. It works the `[LOOP]` items in the charter queue (LL-1 to LL-27). |
| Upstream AILANG reports (this session) | `std/terminal` cannot read APC strings (inbox_1797767326856_b0d910da). An aliased import still binds the original name (inbox_1797774350805_7855183e). |

**Rules every workstream keeps:**
- No compatibility flags or legacy setups during development (D-224).
- GameState stays at 42 fields (VM register limit).
- AI output enters only as recorded D-7 input with a deterministic offline fallback.
- Screens see only the View (`make loop-firewall`).
- Visual or audible changes wait for Mark's look before they merge into play.
- Gates run one at a time, under `nice -n 15`, with `PATH=$PWD/runtime/bin:$PATH`: `make play-quick`, `loop-tui-golden`, `loop-firewall`, `loop-chart-test`, `loop-counsel-test`, `companion-page-check`, `play-replay`, `python-guard`, `uid-guard`. Never run locally: `make test`, `loop-test`, `loop-parity`, Godot (CI and the nightly run them).
- Side work goes in full clones named `../stapledons-godot-<topic>`; no worktrees. Don't touch the main checkout or Mark's play clone.

## W1. Tern client, round 2 (attended; visual)

**Rulings:** D-234 (screens), D-237 (Talk and Log merged), D-235, D-236. **Branch:** `wip/six-screens-round2` (from #570). **Files:** `sim/loop/tern.ail`, `sim/loop/screens.ail`, `sim/tools/loop_play.ail`, `tools/play/stapledon-tern.example`, `tools/play/tern_input.zsh`, goldens under `tests/fixtures/loop/`.

Mark's feedback, in priority order:
1. **Live AI voices in Tern.** The launcher ran `VOICES=off MEDIA=off`, so Tern showed only archived lines. Make `VOICES=live` the default, with the same US$2 ceiling and key handling as `~/.local/bin/stapledon`. Voices are fetched in the background: show the archived line first and swap in the live one when it lands. `stapledon-tern VOICES=off` plays offline. The WIP was mid-way through this; it noted that the voice wrapper must not swallow the game's stdin, which is the fifo.
2. **Reading stays live while the game works.** While a step, skip, cruise or fetch runs, grey out only the actions that change the game (commit, burn, scan, decide, skip, ask), and show a spinner or progress ("ship year 1.23 → 1.50"). Tabs, filters, rows, cards, the Log and the voyage view stay usable. Run long advances in chunks and handle UI-only input between chunks. Kernel inputs must stay identical to a run with no browsing; add a replay test for that.
3. **Committing a voyage is a big action.** After a burn is picked, show a prominent commit card pinned at the top of the Chart. It carries the destination, the burn, the costs as large tiles (crew years, Earth years, mass, the light's age and the chance of life on arrival), and a line saying it can't be undone. It has one primary button, "Commit to <star> · y", plus "Change burn". `y` and the D-56 confirm rule are unchanged. The text mode gets a boxed commit line that fits 60 columns.
4. **Quit leaves the pane stuck.** On `q`, game over, a crash, or SIGINT/SIGHUP, close every TSP surface, restore stty, end the reader, remove the fifo, and print "Game saved to …". Test in headless Tern that the prompt comes back live.
5. **Lens & sweep flashes, then goes blank** (at Sol, 0 finds). Find which frame diff removes the content. Give every Chart filter a designed empty state with the actions that fill it. Make the filter, sort and search controls real Tern controls, never text keycaps.
6. **Find tables overflow** at Mark's width (about 2,550 px): Life is cut and Minds is hidden. Size the columns. Replace the "minds?" badge with what was observed ("signal heard") and put the chance beside it. Check whether a techno/heard find can have `techNow` 0 in the View, and report it as a View bug if so.
7. **Clicking a find shows nothing.** Every Chart row (destinations, every find, heard, lens & sweep, arrived) opens that world's card (W2). Fix the click-to-key wiring first.
8. **Loading card:** use the sharp 1,024 px hole model (`camera=model|mode=processed`, sha a1160b96cfdb…) with a "model view" chip, not the 512 px telescope True picture.
9. **D-237: Talk and Log merge into one Log** with the filters All, Chats, Events, Stops and Notes. That leaves five screens plus Help: `b` Bridge, `o` Orbit, `m` Chart, `f` Crew, `l` Log; capital `T` is freed. The Log is never blank: it starts with "emerged at the rogue black hole", "thrown to Sol" and Earth's first answer. Chats are threads per correspondent with a composer (W3). At the end of the voyage the Log opens on the Chronicle.
10. Known rough edges: Orbit at Sol has no picture (W2 fixes it); Help is still text; Tern uppercases key labels, so `w` and `W` both read "W".

**Done when:** all ten items are in, targeted gates pass, and screenshots of each screen exist in dark and light. Mark looks at it, then it merges into `play/loop-lab` and `stapledon` (text) gets the screens too. Replace #568 and #570 with one PR.

## W2. One world card: Model and True views and the evidence (attended; visual)

**Ruling:** D-235; LL-25. **Builds on:** W1. **Files:** `sim/loop/tern.ail`, `sim/loop/screens.ail`, `sim/loop/picture.ail` (pattern: `holeModelOf`, `holeModelConds`).

- **One component** for the body the ship is at (Orbit, always pictured; at Sol, the Sun and Earth) and for any world picked on the Chart. For a visited world, show two labelled layers: "when we were there (Earth year N)" and "what the light says now".
- **Model view** (the default): the ship's reconstruction from what the light says, labelled, built from View fields only. Where no model picture exists, use the nearest corpus picture labelled "a similar world (model)".
- **True view:** what the best instrument recorded.
  - From the 10 m telescope: an unresolved point, drawn as an Airy pattern in the star's colour (SVG), with the planet as a faint companion where a coronagraph applies. Give the real angular sizes: an Earth at 10 ly is about 500 times below the diffraction limit.
  - Through the solar gravitational lens: a coarse resolved image at the physics' resolution.
  - After arrival: the orbital photograph.
  - Model and True switch through a Tern `carousel`, one key or click apart.
- **Evidence panel:** spectrum, light curve and colour as live SVG, showing only what the ship measured.
- **Archive entries** for each physics point (the diffraction limit, the gravitational lens), per the 2026-10-28 standing order. Use the design repo's lore conventions and check values first.
- **Voyage view (`V`) in Tern:** a live SVG route map, the ship/Earth/light time ribbon, and legs as cards.

**Done when:** screenshots exist of Orbit at Sol, Orbit on arrival, the Chart card (Model and True) and the voyage view. A firewall test shows the Model view built only from View fields.

## W3. Conversations: the Log feed, crew chat, calibrated counsel (attended for the words, kernel parts loop-able)

**Rulings:** D-236, D-237; counsel follows D-217 (`design_docs/planned/r3/loop-search-and-advisors.md` §B1–B8, H9, H13) and D-220 (the psychology scale).

1. **Crew talk.** Talking to a crew member is a new kernel action (kernel first, D-185). It moves no clock. The reply is a recorded D-7 input with an archived-line fallback chosen by mood and topic. Clicking a crew card on Crew opens a call panel (portrait with mood, plus the thread), the same thread as Log › Chats. The reply prompt comes from the View only: personality (OCEAN on the D-220 scale), mood, trust, calm, the department's state, recent events, and the thread so far. Crew know only what the ship knows, so they can be wrong in character. Whether a conversation moves morale or trust is an **open question for Mark**: don't add it silently.
2. **Earth thread.** Light-delayed: a sent message shows when it reaches Earth and the earliest reply year. If the kernel has no send-to-Earth action, the thread is read-only and the report says what it would take.
3. **Counsel: same phrasing.** Mark: "why do all the crew have the same phrasing?" Cause, in `sim/loop/counsel.ail` (the H13 offline words, about line 522 on): every line is `pitch + "<Subject>: <confidence>" + costClause`, and `costClause` is one template for every candid voice ("It does cost X. I won't pretend otherwise."). Every face is `(^_^)`, and speakers are role names, not the named crew. Counsel never goes through the voice path. Fix:
   - a voice per person (personality, mood, candour) with varied sentence shapes and no shared stock phrases;
   - several variants per voice, picked deterministically (seed, input count, speaker);
   - named crew with mood faces;
   - a test that no two voices on one card share a sentence or a 5-word run.
4. **Counsel: calibration.** Mark: "they should be a lot more worried about spending the majority of their lifespan… 56 years is the majority of our budget – we would all die!" A deep survey G2 costs 56.6 ship years with the captain about 30 of 100, roughly 80 % of their remaining life, yet the counsel was calm and the Analyst backed G3 (41 ship years) without remark. Fix:
   - **Severity bands:** fine, notable, heavy, most of a life, beyond a life. Measure each cost against what remains: ship years against the captain's remaining years and the founders who wouldn't see the end (from the cohorts, if the View has them); Earth years against Earth's clock; mass against free mass. Make the thresholds named Design constants.
   - **Tone rises with the band**, per voice, up to refusal level. The Analyst must admit the human cost at the heavy bands. At extreme bands an advisor whose cause is hurt doesn't back the option.
   - **Tests:** tone rises monotonically with the band, and nobody is mild at 50 % or more of a remaining life.
   - **The card itself:** if it doesn't show the captain's age at the end and the founders lost before confirm (D-21), add those if they are View fields, otherwise list them as a gap for Mark.
5. **Counsel worded by AI.** Mark: "this should be an ai response." With `VOICES=live`, each line is worded by the model in that person's voice through the existing voice path (`tools/loop_voices.sh`, `ai/voice.ail`, VoiceAsk/VoiceField, the `.voices` run files).
   - The prompt carries the fixed backing, the costs, the severity band with its plain facts, the chance in words, and recent events.
   - Reject the reply, falling back to the authored calibrated line, if it contradicts the backing, under-states a heavy band, adds digits, runs too long, or leaks anything not in the prompt. Accepted lines are recorded and replay byte for byte.
   - Batch one card's five voices in one request if possible. Show the authored line first and swap in the live one.
   - Mark approved one live check on the Deep-survey card, capped at US$0.50.
6. **Advisors speak up unasked** (D-238, LL-26): kernel triggers over the View, cooldowns, pre-authored candidates, a deterministic pick and a D-7 live pick. They appear as a face card on the current screen and in the Log feed. They never choose for the captain and stay diegetic (gate 7). Twin-truth and spam tests. The loop takes the kernel; the cards wait for Mark's look.

No branch exists yet: the counsel agent was stopped before it committed anything.

## W4. Fast typed decisions: Gemini Decision 2 (optional stream)

**Ruling:** D-239; LL-27. Mark: speed and cost efficiency are the point, and spend comes from our own keys.

- **API facts to verify from Google only.** Decision 2 was announced 2026-12-15. It answers typed yes/no, choice and score questions over text, images, video, audio and PDF in one pass, with calibrated probabilities and no output tokens. Up to about 1,000 questions per request is reported. A third-party page gives the price as $0.10 per 1M input tokens; that is unconfirmed. Sources:
  - https://blog.google/innovation-and-ai/technology/developers-tools/gemini-decisions-api/
  - https://blog.google/innovation-and-ai/models-and-research/gemini-models/gemini-decision-2/
  - https://codelabs.developers.google.com/getting-started-with-gemini-decisions-api
- **The package:** `sunholo/decisions` 0.4.0 in `~/dev/sunholo-data/ailang-packages/packages/decisions` binds TypeSafe Jev (OpenRouter and direct transports; Noul/Choice/Score ADTs; analytics; `decideOrFallback`). The game pins it in `sim/ailang.lock`, but no module imports it. AILANG World does not use it either (its `approve_decide` is the human-approval flow).
- **DS1:** add a Gemini transport and image inputs, with pure request building and parsing tests, then publish (standing approval). Note: the `ailang-packages` checkout has someone else's uncommitted changes; use a fresh clone.
- **DS2:** write the design doc `design_docs/planned/r3/loop-fast-decisions.md` (pillar table, command-checkable criteria). The game's optional decide path: the pure builder from the View, the effectful shell in the I/O layer, recorded input, fallback, a run option like VOICES, and spend under the per-game ceiling. First users: interjection picks (W3.6), crew reply choice, and checking a model picture against the belief (W2). Integration waits for Mark's approval of the doc and for LL-26.
- **DS3:** measure latency (p50/p95), cost per decision, and agreement on real game moments. Compare Decision 2, the current std/ai Gemini chat path, and Jev via OpenRouter if that key works. Mark approved spend; cap the measurement at US$2. Find a valid `GOOGLE_API_KEY` without printing it (the ambient copy was once invalid; see the onepassword-vault skill).

Nothing was committed: the agent was stopped while reading.

## W5. Physics and world (loop; headless)

These are the charter's `[LOOP]` items, in the queue's priority order:
- LL-18: the dish at its physics reach (D-219).
- LL-21: remove the compatibility flags (D-224).
- LL-19: the exposure report.
- LL-20: alien temperament, AM0–AM12 (D-220 to D-223; strikes stay off until Mark sees AM10).
- LL-22: saving Earth, SB0–SB7 (D-225).
- LL-23: search and advisors H5, H7, H15 (D-233).
- LL-10 to LL-17, and LL-1, LL-2, LL-4, LL-5, LL-6.

Draft PRs #550 (LL-2) and #552 (LL-4) are open on play.

## W6. Main game (Godot) housekeeping

Rulings of 2026-12-19:
- **Repair main's nightly:** D-181 map numerals; D-182 helm commit with the 100 pc registry; D-183 `audio` 0.6.2; D-184; D-229 (revert the image model name, update the prologue tests); D-232 (the loop-lab suites leave main's nightly).
- **Design choices:** D-180 (#511, drop the skipped tick); D-227 (#532 readouts); D-228 (Assign confirm); D-230/D-231 (Wave 16 scope).
- **Drafts:** #543, #544, #545, #532, #511.
- **Later:** play → main.

## W7. Infrastructure left running

- **Tern remote service:** `tern remote install --user --start`; launchd `so.stencil.tern.remote` and `…remote-login`.
- **`tern web serve`:** started by hand, so it stops on reboot. If Mark keeps Tern, make it a launchd job. If not, stop it and run `register.py remove tern-web`.
- **Uninstall Tern:** `sh tern.sh --uninstall`, then boot out the two plists.
- **Launcher backup:** the spike's `stapledon-tern` is saved at `/private/tmp/claude-501/s/293232181295/scratchpad/stapledon-tern.spike.bak` (scratch; may be cleared).

## Order

1. **W1** first, since Mark is playing it now; items 1–4 lead.
2. **W3.3–W3.5:** counsel phrasing, calibration and AI wording. Mark called these out.
3. **W2:** the world card.
4. **W3.1/W3.2:** crew talk and the Earth thread.
5. **W3.6 and W4:** advisors unasked and fast decisions.
6. **W5** runs in the loop throughout. **W6** is as the loop and Mark's dev builds allow.
