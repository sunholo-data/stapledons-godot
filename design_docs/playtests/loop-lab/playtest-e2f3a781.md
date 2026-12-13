# Loop lab agent playtest · e2f3a781

R3-LOOP-LAB A1b (design_docs/planned/r3/loop-lab.md §6.1, §6.5). Agent captains play the screens a person sees, through `loop_play --entry step`, and think aloud. No score: the decisions, the explanations, the wishes and the ending, with the seed to replay each run.

**Provider: stub.** The stub captain proves the machinery, not opinions: its choices are seeded picks shaped by each brief, its words are templates and its wishes come from the brief's list of fields it cares about. Read nothing into what it prefers. Real opinions come with live captains (A3).

## Beacon-Sprinter · seed 7 · screen profile default

Ending: the voyage ended at Sol (25 decisions). Provider stub (stub-captain-1).

Replay: `make loop-agents SEEDS=7 BRIEFS=beacon-sprinter PROVIDER=stub DATE=20261214` plays it again; `make loop-agent-replay LOG=design_docs/playtests/loop-lab/decisions-20261214-beacon-sprinter-7.ndjson` replays it from this log with no provider; `make play-replay RUN=design_docs/playtests/loop-lab/runs/beacon-sprinter-7-default.ndjson` replays the run file with no AI at all.

| turn | key | what it does | think | wish |
|---:|---|---|---|---|
| 1 | `b` | Bridge | Before I burn anything I want the Bridge. |  |
| 2 | `m` | Chart | Before I burn anything I want the Chart. |  |
| 3 | `2p` | Relativistic Push to Lalande21185 hz | Relativistic Push to Lalande21185 hz. A loud world may not stay loud; speed buys us the contact. | how old that signal will be by the time we get there |
| 4 | `y` | Commit: Relativistic Push to Lalande21185 hz | Commit: Relativistic Push to Lalande21185 hz. No second thoughts. |  |
| 5 | `1` | Flyby Scan | Flyby Scan: enough to say we were here, then on to the next beacon. |  |
| 6 | `b` | Bridge | Before I burn anything I want the Bridge. |  |
| 7 | `m` | Chart | Before I burn anything I want the Chart. |  |
| 8 | `3p` | Relativistic Push to DeltaPav hz | Relativistic Push to DeltaPav hz. A loud world may not stay loud; speed buys us the contact. | which of these signals is fading fastest |
| 9 | `y` | Commit: Relativistic Push to DeltaPav hz | Commit: Relativistic Push to DeltaPav hz. No second thoughts. |  |
| 10 | `1` | Flyby Scan | Flyby Scan: enough to say we were here, then on to the next beacon. |  |
| 11 | `b` | Bridge | Before I burn anything I want the Bridge. |  |
| 12 | `m` | Chart | Before I burn anything I want the Chart. |  |
| 13 | `3p` | Relativistic Push to 61Cygni hz | Relativistic Push to 61Cygni hz. A loud world may not stay loud; speed buys us the contact. | which of these signals is fading fastest |
| 14 | `y` | Commit: Relativistic Push to 61Cygni hz | Commit: Relativistic Push to 61Cygni hz. No second thoughts. |  |
| 15 | `1` | Flyby Scan | Flyby Scan: enough to say we were here, then on to the next beacon. |  |
| 16 | `b` | Bridge | Before I burn anything I want the Bridge. |  |
| 17 | `m` | Chart | Before I burn anything I want the Chart. |  |
| 18 | `1p` | Relativistic Push to AlphaCenA sag13-1 | Relativistic Push to AlphaCenA sag13-1. A loud world may not stay loud; speed buys us the contact. | which of these signals is fading fastest |
| 19 | `y` | Commit: Relativistic Push to AlphaCenA sag13-1 | Commit: Relativistic Push to AlphaCenA sag13-1. No second thoughts. |  |
| 20 | `1` | Flyby Scan | Flyby Scan: enough to say we were here, then on to the next beacon. |  |
| 21 | `b` | Bridge | Before I burn anything I want the Bridge. |  |
| 22 | `hp` | Relativistic Push to Sol | Relativistic Push to Sol. We have chased enough signals; time to bring the news home. | how old the light from each star is right now |
| 23 | `y` | Commit: Relativistic Push to Sol | Commit: Relativistic Push to Sol. No second thoughts. | how old the light from each star is right now |
| 24 | `b` | Bridge | Before I burn anything I want the Bridge. |  |
| 25 | `e` | End the voyage at Sol | End the voyage at Sol. We made our contacts. |  |

## Ark-Shepherd · seed 7 · screen profile default

Ending: the captain's years ran out (17 decisions). Provider stub (stub-captain-1).

Replay: `make loop-agents SEEDS=7 BRIEFS=ark-shepherd PROVIDER=stub DATE=20261214` plays it again; `make loop-agent-replay LOG=design_docs/playtests/loop-lab/decisions-20261214-ark-shepherd-7.ndjson` replays it from this log with no provider; `make play-replay RUN=design_docs/playtests/loop-lab/runs/ark-shepherd-7-default.ndjson` replays the run file with no AI at all.

| turn | key | what it does | think | wish |
|---:|---|---|---|---|
| 1 | `b` | Bridge | Let me see how the ship is doing on the Bridge. |  |
| 2 | `4c` | Conserve Mass to DeltaPav hz | Conserve Mass to DeltaPav hz. A gentle burn; the crew comes first. | whether that star can restock what the ship is short of |
| 3 | `y` | Commit: Conserve Mass to DeltaPav hz | Commit: Conserve Mass to DeltaPav hz. Slow and whole. |  |
| 4 | `3` | Deep Harvest (90d) | Deep Harvest (90d): we take the time to restock and rest. |  |
| 5 | `b` | Bridge | Let me see how the ship is doing on the Bridge. |  |
| 6 | `1c` | Conserve Mass to ZetaTuc hz | Conserve Mass to ZetaTuc hz. A gentle burn; the crew comes first. | whether that star can restock what the ship is short of |
| 7 | `y` | Commit: Conserve Mass to ZetaTuc hz | Commit: Conserve Mass to ZetaTuc hz. Slow and whole. |  |
| 8 | `3` | Deep Harvest (90d) | Deep Harvest (90d): we take the time to restock and rest. |  |
| 9 | `b` | Bridge | Let me see how the ship is doing on the Bridge. |  |
| 10 | `5c` | Conserve Mass to far farbio 1,-1,-4 0 hz | Conserve Mass to far farbio 1,-1,-4 0 hz. A gentle burn; the crew comes first. | whether that star can restock what the ship is short of |
| 11 | `y` | Commit: Conserve Mass to far farbio 1,-1,-4 0 hz | Commit: Conserve Mass to far farbio 1,-1,-4 0 hz. Slow and whole. |  |
| 12 | `2` | Honor Sanctuary Pledge | Honor Sanctuary Pledge: the safer path for the people aboard. |  |
| 13 | `3` | Deep Harvest (90d) | Deep Harvest (90d): we take the time to restock and rest. |  |
| 14 | `b` | Bridge | Let me see how the ship is doing on the Bridge. |  |
| 15 | `hc` | Conserve Mass to Sol | Conserve Mass to Sol. The crew has given enough years. | whether that star can restock what the ship is short of |
| 16 | `y` | Commit: Conserve Mass to Sol | Commit: Conserve Mass to Sol. Slow and whole. | whether that star can restock what the ship is short of |
| 17 | `2` | Honor Sanctuary Pledge | Honor Sanctuary Pledge: the safer path for the people aboard. |  |

## Earth-Tethered · seed 7 · screen profile default

Ending: the voyage ended at Sol (10 decisions). Provider stub (stub-captain-1).

Replay: `make loop-agents SEEDS=7 BRIEFS=earth-tethered PROVIDER=stub DATE=20261214` plays it again; `make loop-agent-replay LOG=design_docs/playtests/loop-lab/decisions-20261214-earth-tethered-7.ndjson` replays it from this log with no provider; `make play-replay RUN=design_docs/playtests/loop-lab/runs/earth-tethered-7-default.ndjson` replays the run file with no AI at all.

| turn | key | what it does | think | wish |
|---:|---|---|---|---|
| 1 | `b` | Bridge | Every choice costs Earth time; show me the Bridge. |  |
| 2 | `o` | Plans | Every choice costs Earth time; show me the Plans. |  |
| 3 | `1s` | Standard Cruise to AlphaCenA sag13-1 | Standard Cruise to AlphaCenA sag13-1. Short, so home still knows us. | what home has been saying while we flew |
| 4 | `y` | Commit: Standard Cruise to AlphaCenA sag13-1 | Commit: Standard Cruise to AlphaCenA sag13-1. The Earth clock is running. | what home has been saying while we flew |
| 5 | `1` | Flyby Scan | Flyby Scan: no lingering, every day here is longer at home. |  |
| 6 | `b` | Bridge | Every choice costs Earth time; show me the Bridge. |  |
| 7 | `hs` | Standard Cruise to Sol | Standard Cruise to Sol. Turning for home while it is still home. | the Earth years of every destination side by side |
| 8 | `y` | Commit: Standard Cruise to Sol | Commit: Standard Cruise to Sol. The Earth clock is running. | what home has been saying while we flew |
| 9 | `b` | Bridge | Every choice costs Earth time; show me the Bridge. |  |
| 10 | `e` | End the voyage at Sol | End the voyage at Sol. Home again. |  |

## Archive-Loyalist · seed 7 · screen profile default

Ending: the voyage ended at Sol (20 decisions). Provider stub (stub-captain-1).

Replay: `make loop-agents SEEDS=7 BRIEFS=archive-loyalist PROVIDER=stub DATE=20261214` plays it again; `make loop-agent-replay LOG=design_docs/playtests/loop-lab/decisions-20261214-archive-loyalist-7.ndjson` replays it from this log with no provider; `make play-replay RUN=design_docs/playtests/loop-lab/runs/archive-loyalist-7-default.ndjson` replays the run file with no AI at all.

| turn | key | what it does | think | wish |
|---:|---|---|---|---|
| 1 | `b` | Bridge | I want the Archive's figures: the Bridge. |  |
| 2 | `o` | Plans | I want the Archive's figures: the Plans. |  |
| 3 | `3s` | Standard Cruise to 61Cygni hz | Standard Cruise to 61Cygni hz. The figures support it. | the Archive's forecast of what we will find |
| 4 | `y` | Commit: Standard Cruise to 61Cygni hz | Commit: Standard Cruise to 61Cygni hz. The Archive and I agree. |  |
| 5 | `2` | Orbital Survey (30d) | Orbital Survey (30d): calibration now makes every later choice better. |  |
| 6 | `b` | Bridge | I want the Archive's figures: the Bridge. |  |
| 7 | `o` | Plans | I want the Archive's figures: the Plans. |  |
| 8 | `1s` | Standard Cruise to AlphaCenA sag13-1 | Standard Cruise to AlphaCenA sag13-1. The figures support it. | how sure the Archive is of each forecast |
| 9 | `y` | Commit: Standard Cruise to AlphaCenA sag13-1 | Commit: Standard Cruise to AlphaCenA sag13-1. The Archive and I agree. |  |
| 10 | `2` | Orbital Survey (30d) | Orbital Survey (30d): calibration now makes every later choice better. |  |
| 11 | `b` | Bridge | I want the Archive's figures: the Bridge. |  |
| 12 | `o` | Plans | I want the Archive's figures: the Plans. |  |
| 13 | `4s` | Standard Cruise to ZetaTuc hz | Standard Cruise to ZetaTuc hz. The figures support it. | how sure the Archive is of each forecast |
| 14 | `y` | Commit: Standard Cruise to ZetaTuc hz | Commit: Standard Cruise to ZetaTuc hz. The Archive and I agree. |  |
| 15 | `2` | Orbital Survey (30d) | Orbital Survey (30d): calibration now makes every later choice better. |  |
| 16 | `b` | Bridge | I want the Archive's figures: the Bridge. |  |
| 17 | `hs` | Standard Cruise to Sol | Standard Cruise to Sol. The record is complete enough to bring home. | the Archive's estimate of how old each star's light will be when we arrive |
| 18 | `y` | Commit: Standard Cruise to Sol | Commit: Standard Cruise to Sol. The Archive and I agree. | the Archive's forecast of what we will find |
| 19 | `b` | Bridge | I want the Archive's figures: the Bridge. |  |
| 20 | `e` | End the voyage at Sol | End the voyage at Sol. The Archive has its record. |  |

## Archive-Skeptic · seed 7 · screen profile default

Ending: the voyage ended at Sol (15 decisions). Provider stub (stub-captain-1).

Replay: `make loop-agents SEEDS=7 BRIEFS=archive-skeptic PROVIDER=stub DATE=20261214` plays it again; `make loop-agent-replay LOG=design_docs/playtests/loop-lab/decisions-20261214-archive-skeptic-7.ndjson` replays it from this log with no provider; `make play-replay RUN=design_docs/playtests/loop-lab/runs/archive-skeptic-7-default.ndjson` replays the run file with no AI at all.

| turn | key | what it does | think | wish |
|---:|---|---|---|---|
| 1 | `b` | Bridge | Forecasts are cheap; let me look at the Bridge myself. |  |
| 2 | `m` | Chart | Forecasts are cheap; let me look at the Chart myself. |  |
| 3 | `1c` | Conserve Mass to AlphaCenA sag13-1 | Conserve Mass to AlphaCenA sag13-1. Near enough to check with my own eyes. | how often the forecasts were wrong before |
| 4 | `y` | Commit: Conserve Mass to AlphaCenA sag13-1 | Commit: Conserve Mass to AlphaCenA sag13-1. We will see what is really there. | how often the forecasts were wrong before |
| 5 | `2` | Orbital Survey (30d) | Orbital Survey (30d): a proper look beats any forecast. |  |
| 6 | `b` | Bridge | Forecasts are cheap; let me look at the Bridge myself. |  |
| 7 | `m` | Chart | Forecasts are cheap; let me look at the Chart myself. |  |
| 8 | `2c` | Conserve Mass to 61Cygni hz | Conserve Mass to 61Cygni hz. Near enough to check with my own eyes. | how often the forecasts were wrong before |
| 9 | `y` | Commit: Conserve Mass to 61Cygni hz | Commit: Conserve Mass to 61Cygni hz. We will see what is really there. | how often the forecasts were wrong before |
| 10 | `2` | Orbital Survey (30d) | Orbital Survey (30d): a proper look beats any forecast. |  |
| 11 | `b` | Bridge | Forecasts are cheap; let me look at the Bridge myself. |  |
| 12 | `hc` | Conserve Mass to Sol | Conserve Mass to Sol. I have seen enough to judge. | how stale each star's light already is |
| 13 | `y` | Commit: Conserve Mass to Sol | Commit: Conserve Mass to Sol. We will see what is really there. | how stale each star's light already is |
| 14 | `b` | Bridge | Forecasts are cheap; let me look at the Bridge myself. |  |
| 15 | `e` | End the voyage at Sol | End the voyage at Sol. We know what we found. |  |

## Adaptive Opportunist · seed 7 · screen profile default

Ending: the voyage ended at Sol (20 decisions). Provider stub (stub-captain-1).

Replay: `make loop-agents SEEDS=7 BRIEFS=adaptive-opportunist PROVIDER=stub DATE=20261214` plays it again; `make loop-agent-replay LOG=design_docs/playtests/loop-lab/decisions-20261214-adaptive-opportunist-7.ndjson` replays it from this log with no provider; `make play-replay RUN=design_docs/playtests/loop-lab/runs/adaptive-opportunist-7-default.ndjson` replays the run file with no AI at all.

| turn | key | what it does | think | wish |
|---:|---|---|---|---|
| 1 | `b` | Bridge | What does the situation look like? The Bridge. |  |
| 2 | `o` | Plans | What does the situation look like? The Plans. |  |
| 3 | `4s` | Standard Cruise to DeltaPav hz | Standard Cruise to DeltaPav hz. It fits what the ship has right now. | what each star offers against what we need |
| 4 | `y` | Commit: Standard Cruise to DeltaPav hz | Commit: Standard Cruise to DeltaPav hz. Good enough for now; I can change course at the next star. |  |
| 5 | `2` | Orbital Survey (30d) | Orbital Survey (30d): it depends on what we are short of. |  |
| 6 | `b` | Bridge | What does the situation look like? The Bridge. |  |
| 7 | `o` | Plans | What does the situation look like? The Plans. |  |
| 8 | `4s` | Standard Cruise to Lalande21185 hz | Standard Cruise to Lalande21185 hz. It fits what the ship has right now. | the trade between mass and time for each burn, side by side |
| 9 | `y` | Commit: Standard Cruise to Lalande21185 hz | Commit: Standard Cruise to Lalande21185 hz. Good enough for now; I can change course at the next star. |  |
| 10 | `2` | Orbital Survey (30d) | Orbital Survey (30d): it depends on what we are short of. |  |
| 11 | `b` | Bridge | What does the situation look like? The Bridge. |  |
| 12 | `o` | Plans | What does the situation look like? The Plans. |  |
| 13 | `5s` | Standard Cruise to Ross128 sag13-0 | Standard Cruise to Ross128 sag13-0. It fits what the ship has right now. | the trade between mass and time for each burn, side by side |
| 14 | `y` | Commit: Standard Cruise to Ross128 sag13-0 | Commit: Standard Cruise to Ross128 sag13-0. Good enough for now; I can change course at the next star. |  |
| 15 | `2` | Orbital Survey (30d) | Orbital Survey (30d): it depends on what we are short of. |  |
| 16 | `b` | Bridge | What does the situation look like? The Bridge. |  |
| 17 | `hs` | Standard Cruise to Sol | Standard Cruise to Sol. The odds now favour home. | what each star offers against what we need |
| 18 | `y` | Commit: Standard Cruise to Sol | Commit: Standard Cruise to Sol. Good enough for now; I can change course at the next star. | what each star offers against what we need |
| 19 | `b` | Bridge | What does the situation look like? The Bridge. |  |
| 20 | `e` | End the voyage at Sol | End the voyage at Sol. A good place to stop. |  |

## First-time player · seed 7 · screen profile default

Ending: the voyage ended at Sol (15 decisions). Provider stub (stub-captain-1).

Replay: `make loop-agents SEEDS=7 BRIEFS=first-timer PROVIDER=stub DATE=20261214` plays it again; `make loop-agent-replay LOG=design_docs/playtests/loop-lab/decisions-20261214-first-timer-7.ndjson` replays it from this log with no provider; `make play-replay RUN=design_docs/playtests/loop-lab/runs/first-timer-7-default.ndjson` replays the run file with no AI at all.

| turn | key | what it does | think | wish |
|---:|---|---|---|---|
| 1 | `b` | Bridge | I don't know what I'm doing yet; let me read the Bridge. |  |
| 2 | `?` | Help (asked again: 'enter' is not one of the keys offered) | I don't know what I'm doing yet; let me read the Help. |  |
| 3 | `4s` | Standard Cruise to DeltaPav hz | Standard Cruise to DeltaPav hz. That one looks reasonable. | a map of where the stars are |
| 4 | `y` | Commit: Standard Cruise to DeltaPav hz | Commit: Standard Cruise to DeltaPav hz. Here goes. | a map of where the stars are |
| 5 | `1` | Flyby Scan | Flyby Scan: I'll try this one. |  |
| 6 | `b` | Bridge | I don't know what I'm doing yet; let me read the Bridge. |  |
| 7 | `?` | Help | I don't know what I'm doing yet; let me read the Help. |  |
| 8 | `5s` | Standard Cruise to Gl581_Outer hz | Standard Cruise to Gl581_Outer hz. That one looks reasonable. | a map of where the stars are |
| 9 | `y` | Commit: Standard Cruise to Gl581_Outer hz (asked again: 'enter' is not one of the keys offered) | Commit: Standard Cruise to Gl581_Outer hz. Here goes. | a map of where the stars are |
| 10 | `2` | Orbital Survey (30d) (asked again: the reply is not one JSON object) | Orbital Survey (30d): I'll try this one. |  |
| 11 | `b` | Bridge | I don't know what I'm doing yet; let me read the Bridge. |  |
| 12 | `hs` | Standard Cruise to Sol | Standard Cruise to Sol. I think it's time to go back. | a map of where the stars are |
| 13 | `y` | Commit: Standard Cruise to Sol | Commit: Standard Cruise to Sol. Here goes. | a map of where the stars are |
| 14 | `b` | Bridge (asked again: 'enter' is not one of the keys offered) | I don't know what I'm doing yet; let me read the Bridge. |  |
| 15 | `e` | End the voyage at Sol | End the voyage at Sol. I think that's the end. |  |
