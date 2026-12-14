### Added

- **Pictures of worlds in the loop lab (D-193, loop-lab §4.2).** An arrival at a world with life now carries what the ship sees in orbit (the star's true colour, the light, tidal locking, the life found, the air and the red edge) and shows a generated picture of it on the arrival report, from a shared corpus. The picture's key is the sha256 of the world's bucketed conditions, so the same conditions show the same picture in every game, and a new combination adds one picture to the corpus. Pictures are drawn photometric, as from orbit (canon living-worlds.md), with vegetation coloured by the host star's light (Kiang et al. 2007) and city lights only on the night side.
- **The corpus** is shared through the public bucket like the sky: `make pictures-assets` fetches and bakes it, `make pictures-publish` (maintainers) scans new pictures for secret values and uploads them. With `VOICES=live` a missing picture is painted through the game's `ai/` service (a new `world` image kind, at most 8 a game, inside the game's ceiling); offline the nearest similar picture stands in, labelled, or the caption alone.
- Every picture shown is recorded in the run by its key and sha256, so `make play-replay` shows the same pictures offline. `PICTURES=cells` (24-bit half-block art, the default), `sixel` or `off`. New: `make loop-pictures` (the step 0 measurement), `make loop-pictures-test`; named checks `pictureAtArrival`, `pictureSameConditions`, `pictureLockPhysics`.
- The picture key has a versioned trait slot for D-194's biospheres: the schema id (`biosphere-0.1.1`) and the buckets visible from orbit (energy, pigment colour, realm, biome) join the key, and the prompt then draws the biosphere's own pigment and spread. Worlds without a biosphere keep their keys. Named check `pictureTraitSlot`.
- **A rejected AI key fails at once and visibly.** When a provider refuses the key (401 or 403, or Gemini's 400 `API_KEY_INVALID`), the ai service logs the provider and HTTP status (never the key), drops that provider for the session, and answers `key_rejected` naming it or tries the next route. The loop's TUI stops waiting and says "picture: key rejected (gemini), using block art" (or which voice). World pictures fall back to OpenRouter's Gemini image model when the Gemini key is missing or rejected.

### Fixed

- Gemini image requests no longer send `imageConfig.task: "DEFAULT"`, which the API refuses with 400 INVALID_ARGUMENT. Live image calls through std/net get 120 s and 24 MB, since one picture takes 20 to 60 s and about 2 MB.
- World pictures from Gemini, which answers image/jpeg, are no longer refused: they are stored as JPEG with their own sha256, and the corpus tools and the terminal bake take PNG or JPEG. Portraits stay PNG-only.

### Changed

- World pictures are lit in their star's own colour (prompt `world-picture/3`): the daylight's blackbody colour under a Sun-balanced camera (Charity's table via Helland's fit) is in the picture key and the prompt, from deep orange-red under M dwarfs to blue-white under F stars. Named check `pictureDaylight`.
