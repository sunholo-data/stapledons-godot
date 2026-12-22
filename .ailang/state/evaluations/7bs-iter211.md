# Evaluation: row 7bs (iteration 211), commit f2c0a81e against 1ec3e9e5

**Verdict: PASS, 93/100.** No blocking findings.

| Category | Score |
|---|---|
| Correctness | 38/40 |
| Test quality | 22/25 |
| Scope and ruling compliance | 19/20 |
| Code clarity | 14/15 |

Change: `ui/galaxy_map.gd` (+3/-5) frees `commit_reason_card` on NOTIFICATION_PREDELETE instead of in `_exit_tree`;
`tests/test_galaxy_map.gd` (+47). Nothing else (7br untouched).

## Answers
1. **Base fails, head passes, for the stated reason.** Base: 52 passed but 1 SCRIPT ERROR, so the gate is red:
   `Invalid assignment of property or key 'visible' ... 'previously freed'` at `GalaxyMap.refresh (galaxy_map.gd:2702)`
   <- `open_commit_dialog` <- `ship_consoles.gd:469 _act` <- `test_captain_command_parity.gd:95 journey`, after the chair
   reparented the map. Head: 52 passed, 0 SCRIPT ERROR.
2. **Lifetime is correct in every state probed** (temporary `--script` probe, since deleted): `queue_free` of a map never
   in the tree, unparented card, parented card; ancestor `free` and `queue_free` (with a `refresh()` while the free was
   pending); `remove_child` then `free`; `galaxy_map.tscn` instantiate then free. The card was freed every time, with no
   SCRIPT ERROR. Clean quit with a live map: 0 leaked instances on head (both card states), 199 with the free removed
   (card unparented), so PREDELETE does fire at tree teardown. With the card parented, the script's PREDELETE runs
   before the children are deleted (no "previously freed" error). The card is a field initialiser, so it is never
   uninitialised. No subclass of GalaxyMap exists, and no other code frees `dialog`, `_dialog_box` or the card.
3. **The test is not vacuous** (table below). Order effects: the `ok` lines with and without the new test differ only by
   its own 9 lines (205 -> 214, everything else identical). See finding N3 for the leak it adds.
4. **No sent intent changes** (no send path is touched; parity test 52/52). No new visuals are authored. One
   consequence is visible, see N1.
5. All neighbouring suites pass (gate table).

## Findings
**Blocking:** none.

**N1 (non-blocking, pre-existing layout, newly reachable; worth a queue row for Mark).** In the chair's 1024x640
viewport the commit dialog with the reason card is taller than the screen. Before this fix the card was freed by the
first chair reparent, so it never drew there; now it draws, clipped.
Repro: a map in a `SubViewport` of `ChairScreenHost.PIXELS`, plan alpha Cen A, set `sim.world.evidence` to
`tests/fixtures/finder/candidates.json` `finder` with `candidates[0].host = 7627853719`, `open_commit_dialog()`, wait
5 frames. Result: `dialog=[P:(60,150), S:(744,721)]` (bottom 871 > 640); without the card `S:(460,291)`. Confirm and
Back stay on screen (`hold=[P:(72,390), S:(634,42)]`), so committing is not blocked. About the bottom 231 px is lost.
This is the intended card returning, not a layout change in this diff, and fixing it is outside 7bs.

**N2 (non-blocking).** The `is_instance_valid` guard was dropped. No current path frees the card early, and adding the
guard back is behaviourally identical (mutant M7 survives). No action needed.

**N3 (non-blocking, test hygiene).** The "never in the tree" leg builds a `GalaxyMap` whose `_ready` never runs, so its
other field-initialised nodes are orphaned: `ui` now ends with `WARNING: 788 ObjectDB instances were leaked at exit`
(plus RID leak errors). Repro: run `tests/test_galaxy_map.gd` headless; remove "never in the tree" from the state list
and the warning disappears (213 passed). It does not affect any result or the gate.

**N4 (non-blocking, note).** One commit holds test and fix, so test-first order cannot be read from history; M0 shows
the test does fail on the old code.

## Mutation table (tests/test_galaxy_map.gd through script_gate.sh)
| Mutant | Result |
|---|---|
| head | 214 passed, 0 failures |
| control: head, new test unregistered | 205 passed, 0 failures |
| M0: old galaxy_map.gd + new test | killed: 206/2 fail, 7 SCRIPT ERROR |
| M1: no free at all | killed: 212/2 (leak checks) |
| M2: free on EXIT_TREE if parentless | killed: 206/2, 12 SCRIPT ERROR |
| M3: keep old `_exit_tree` as well | killed: 206/2, rc 134 |
| M4: PREDELETE free only if parentless | survives, equivalent (a parented card dies with the map's children) |
| M5: `queue_free()` in PREDELETE | killed: 212/2 |
| M6: free on UNPARENTED | killed: 206/2, 12 SCRIPT ERROR |
| M7: add `is_instance_valid` guard | survives, equivalent |

## Gate table (pinned runtime, `make -o import`, temp HOME each, after one `make import`)
| Gate | rc | Summary |
|---|---|---|
| base captain-command-parity-test | 2 | 52 passed, 0 failures; FAIL on 1 SCRIPT ERROR |
| head captain-command-parity-test | 0 | 52 passed, 0 failures, no SCRIPT ERROR, 178 s |
| ui | 0 | galaxy map: 214 passed, 0 failures (sub-gates green) |
| captain-command-test | 0 | 54 passed |
| captain-command-guided-test | 0 | 10 passed |
| captain-command-contact-test | 0 | 15 passed |
| survey-map-test | 0 | 26 passed |
| telescope-map-test | 0 | 49 passed |
| map-origin-test | 0 | 58 passed |
| finder-ui-test | 0 | 45 passed |
| uid-guard | 0 | ok (566 .uid files) |
| script-gate-lint | 0 | ok (335 invocations; 9 prereq pairs) |

`ui` is in the `test:` prerequisites (Makefile:91), so the new test is reached by `make test`.

## Not measured
Full `make test`, `make golden` or any GPU render (N1 is from headless layout rects, not a screenshot), `ci-fast`, a
live hand-played chair session, and the N1 layout at other window sizes.

## Tree state
`git status --porcelain` in judge-1: `?? .ailang/state/evaluations/7bs-iter211.md` (this report only, not committed).
The `*.translation` rewrites from `make import` were restored and the probes deleted. base-1 already had 12 modified
entries (all `*.translation`) before my run; its status is unchanged by it.
