# R3-VOYAGE-R0 · Review retrospective

[Comparison](../../design_docs/reports/voyage-rewrite-r0.md) · [Sprint](../../design_docs/planned/r3/voyage-rewrite-sprint.md) · [Reproduction](../../design_docs/reports/voyage-r0/reproduce.md)

Mark approved a private timing comparison on 12 December at 15:19 UTC. The first signed Mac review and its blocking control were available at 17:15 UTC, ahead of the 21:19 review. The later offline companion pages and tests use the same `dd22e650` app. The old application passed a directory comparison against the saved pre-test copy. This handoff is local. It does not settle release readiness.

## What we learned

- **Production input recording changed the screen under test.** It selected the older Crew roster. We kept the results, identified the difference and repeated twelve complete journeys with the normal decision cards. Future profiling should verify the visible panel and identity of the loaded scene before recording a timing.
- **The view can be smooth while the ship runs slowly.** The new scheduling reduced visible delays substantially, but the ship advanced a little more slowly on the live return. The recorded-view controls held close to 80 updates/s. Profiling isolated repeated index construction in AILANG. Reusing the index in a throwaway copy roughly halved replay time. It did not deliver full 4×. Retain the old wire bytes as a test for any proposed change.
- **Elapsed ship days determine when decisions matter.** On seed 107 the same person needed help on different legs under different burns. Reading her question could take longer than the opportunity lasted. Two displayed assignments sent no order. A third immediately resumed the watch. This is a more useful next playtest than another count of generated events.
- **The launch path changes the result.** A cold export timed out in testing and the idle timing floor differed between a directly spawned process and Launch Services. Test both a fresh and reused application profile. Check the observed game output as well as the process exit code. Keep scheduling evidence separate from scored rig trials.

## Estimate and collaboration

The sprint estimated 1,260 added lines excluding the two inherited #511 test files. The diff from `3a4fbc06` through `dcb4773d` has 3,508 additions and 132 deletions outside documentation and status files. Of the additions, 698 are in six runtime scripts, 1,939 in tests and 871 in tools, metadata and build support. Subtracting the 1,140 additions in the two unchanged upstream fixtures leaves **2,368 additions**, about 88% above the sprint estimate. Scope growth came from launch recovery, stale selection and pause regression coverage, reproducible scene comparisons, packaging and testing the two offline pages. This estimate excludes the review pages themselves, the report and data tables.

The runtime and local trace work ran independently. Integration kept the existing Wave 16, Dispatch and menu changes. An early separate review caught the stale-plot commit, long-pause timeout, repeated guided finale updates and mismatched playback scenes. Each led to a regression check or a corrected experiment. Elapsed time includes concurrent work and waiting for tests. There is no measured serial baseline for a speedup claim.

## What remains

Keep this build available to Mark alongside the earlier app. The comparison missed performance goals and found pre-existing test failures. Laptop presentation, the AC12 rig score, an independent cross-family assessment and human play review remain open. R1 and any change to strategy, crew orders, physical law or campaign economics remain separate decisions.
