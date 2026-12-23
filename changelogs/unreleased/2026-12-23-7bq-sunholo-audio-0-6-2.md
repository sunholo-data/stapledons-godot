### Fixed

- The offline tool that makes the game's sounds compiles again (row 7bq, D-183). AILANG v1.0.0 reads whole numbers in JSON as their own type, which `sunholo/audio` 0.6.0 did not handle, so the nightly check that regenerates every sound (`make sound-synth-check`) failed before it started. `tools/audio` now uses 0.6.2, which handles them. All 44 sounds regenerate byte for byte; only the package version and hash recorded beside each one in `data/audio/assets_synth.json` changed. Nothing in the game changes.
