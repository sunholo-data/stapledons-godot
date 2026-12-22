# 7bl instrumentation-only load runs (iteration 146 controller, quorum round 1 premise check)

Source: `22986075` with ONE temporary line added before the stream arm's `late_stream begin` print
(`tests/test_sim_late_reply.gd`, removed afterwards; sha256 restored and verified):

    print("instr_wake %d W=%d n=%d late=%d" % [call_index, (wake_lateness.max() if not wake_lateness.is_empty() else 0), wake_lateness.size(), late])

W = running maximum of actual sleep lateness sampled so far in the run (the doc's round-0 W_i).
Load: 16 `yes` workers, 1-min load 14.1 -> 28.4 across runs 1-6; workers_left=0. Script: /tmp/instr_load_iter146.sh (copied below in instr-load-summary.txt output).
Quiet control (load ~6.6) was 12/0 with 40 instr_wake lines.

Results (pre-expiry stream polls only; call 40 is the expiry poll with its own 300 ms limit):
- run 1 RED: call 20 elapsed 56,478 us, bound 32,222, prefix W 24,727 (2W = 49,454: NOT covered), local late 11,176.
- run 2 RED: `late_poll_stimulus: application age_us=1313879` (the fixed 1,300,000 cutoff, residual b).
- runs 3-6 green. Per run, pre-expiry polls > 10 ms: 2,2,1,1,2,2; > 30 ms: 1,1,0,0,0,0; > 50 ms: 1,0,0,0,0,0.

## Round 2 premise check: uncensored overrun distribution (Fable's proposed V18)

Source `22986075` with a temporary patch (removed afterwards; sha256 restored and verified) that LOGS rather
than fails over-bound pre-expiry polls: stimulus arm prints `instr_stim <boundary> <result> <elapsed> <bound> <late>`
for every poll and `instr_app <boundary> <age>` at application (its 1,300,000 cutoff relaxed to 2,000,000 for the
measurement); stream arm prints `instr_over stream <call> <elapsed> <bound>` and its `> bound` failure clause was
removed (the fixture watchdog still flags the same poll, which is why runs with an overrun end rc 2).
16 runs, 16 `yes` workers, 1-min load at run start 11.2 -> 44.0 (ambient load from other rig work was high);
workers_left=0. Files: uncensored-run-1..16.log, uncensored-summary.txt.

| run | stream over-bound polls | stream max pre-expiry elapsed (us) | overrun -> successor (elapsed/bound) | stimulus over-bound | stimulus max (us) | application age (us) |
|---|---|---|---|---|---|---|
| 1 | 0 | 3,701 | | 0 | 188 | 1,202,432 |
| 2 | 0 | 33,532 | | 0 | 427 | 1,272,144 |
| 3 | 0 | 5,010 | | 0 | 406 | 1,303,856 |
| 4 | 0 | 9,571 | | 0 | 1,160 | 1,255,732 |
| 5 | 0 | 14,048 | | 0 | 379 | 1,263,253 |
| 6 | 0 | 28,079 | | 0 | 169 | 1,305,780 |
| 7 | 0 | 15,962 | | 0 | 4,310 | 1,263,737 |
| 8 | 0 | 15,485 | | 0 | 598 | 1,261,579 |
| 9 | 0 | 6,290 | | 0 | 401 | 1,262,084 |
| 10 | 0 | 19,820 | | 0 | 7,329 | 1,310,565 |
| 11 | 0 | 15,924 | | 0 | 134 | 1,302,714 |
| 12 | 0 | 4,828 | | 0 | 26,398 | 1,266,118 |
| 13 | 1 | 39,520 | call 12: 39,520/31,608 -> 22,913/50,000 | 0 | 2,005 | 1,267,845 |
| 14 | 0 | 30,427 | | 0 | 22,297 | 1,256,784 |
| 15 | 1 | 74,541 | call 8: 74,541/46,638 -> 6,638/46,638 | 0 | 330 | 1,171,570 |
| 16 | 0 | 4,841 | | 0 | 120 | 1,117,345 |

Summary: no arm had two over-bound polls (0 of 32 arm-runs); both overruns recovered on the next poll; the
largest pre-expiry poll was 74,541 us; stimulus polls never exceeded their bound; application age exceeded 1,300,000 us in 4 of 16 runs (corrected from 6 by the round-2 designer; recount: runs 3, 6, 10, 11) (max 1,310,565 us; round 1 run 2: 1,313,879 us).
