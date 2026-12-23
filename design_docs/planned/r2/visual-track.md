# Visual track: the ship, then orbit and landing

**Status:** Roadmap. Order V1 to V4 agreed by Mark (attended, 2026-12-22, D-242); V5 is for later. Each item gets its own design doc or uses the one named here before it is built.

The text game settles the rules (D-185). This track makes them beautiful, separately, without holding up the game loop.

| Id | Item | Existing doc | First check |
|---|---|---|---|
| V1 | **Captain and residents move, from rigged paintings.** Pilot: profile walk and idle (`art/captain-rig-v1/`). Then the other views, then the 42 residents. | [captain-animation.md](captain-animation.md) (D-102) | Mark's look at the pilot |
| V2 | **Click to go places.** The captain is there to show what travelling on the ship is like, not to be steered. Click a place and the captain walks there at a calm pace; direct steering and its collision problems go. `demos/ship_consoles.gd` already has click-to-walk to consoles. | needs a short design doc | every place on both decks is reachable by a click, with no stuck captain |
| V3 | **Cheaper decks.** About 980,000 triangles in 1,141 meshes across the bridge and Commons. Measure first, then merge and simplify. | [playable-ship-finish.md](playable-ship-finish.md) | frame time before and after on Mark's laptop |
| V4 | **Room polish.** Contact shadows, lighting, edges, empty areas. Bridge first. | [levels.md](levels.md) | Mark's look on a dev build |
| V5 | **Orbit and landing.** See the world from orbit, come down, and see the surface through the bubble wall. | `r3/loop-landing-contact.md` on `design/landing-contact-rulings` (D-203, D-204, D-207) and `r1/m5-planets.md` | after V1 to V4 |

**V5 assets, first list:** planet globes from orbit (rock, ocean, ice, gas giant; clouds, night side, rings); the descent through air; a small kit of ground and horizon pieces reused across worlds; the wall resting on the ground. The rules above still hold: the ship lands but the wall stays closed, so the crew look out and never step outside. Physics visuals need check values, a golden case and opened reference renders before merging.

**Disk:** source paintings and `.blend` files stay out of this repo; only what the game loads is committed.
