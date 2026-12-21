# Loop lab: one measured catalogue and two-name shell boundary

R3-LOOP-ONE-RULE-SET M3b (LL-21, D-224).

### Changed

- Closed the star catalogue boundary to exactly two ids: `reach-100pc-4` (default, with the
  pinned exoplanets snapshot, radio gate, thin-disc cells and far beacon layer) and `embedded`
  (the 32-star test sky with its own far field). Removed `catalogueAs` and `measuredId` from
  `sim/loop/catalogue.ail`, updated `measuredOf` to `planetsId()`, and shared the pure
  `catalogueRefusal` diagnostic formatter across the shell and tests.
- Tightened `sim/tools/loop_play.ail` (`catalogueFor`) and `mk/loop-tui.mk` so any unknown
  `STARS` value (including empty) is refused before asset prefetch or FS access with exit code 2
  and the exact two-name stderr line; trimmed `loadingNotice` to the single measured sky and
  updated `sim/tools/loop_sweep_real.ail` to attach and validate the exoplanets snapshot before
  returning a catalogue (failing closed on asset errors).
- For a retired or empty catalogue name, `make play` now skips picture downloads, baking
  and the live voice wrapper. The new `loop-stars-test` in `ci-loop` checks the refusal and
  verifies that both supported skies still prepare their assets.
- Added OR-16 (`oneMeasuredId`) as both a `chartVm` verdict and a strict named test in
  `sim/loop/chart_test.ail`, and updated `sim/loop/CONTRACT.md`, `sim/loop/types.ail` and
  `sim/loop/knowledge.ail`.
- Current games are unchanged: `kernelVersion()` (`loop-kernel-0.2.0`), `rulesFingerprint()`
  (`a529491958e80445`) and the committed Sol and canon goldens remain byte-identical.
