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

## VF: how the ship feels (draft, 2026-12-23)

Mark: "the NPCs are one thing, but its the general feel of the game we are also looking totackle". Seen in the 12 December flight pictures (`bridge`, `cruising`) and in the code. The sky and the painted floor are strong. What is around them is not alive yet.

| Id | What feels wrong | Evidence | Change | State |
|---|---|---|---|---|
| VF1 | People are frozen | 42 Commons residents drawn from 5 paintings, all still, including the 9 marked as walking | They breathe and shift their weight (`interior/resident_life.gdshader`, no new files). Then rigged walks for the walkers, then more faces | breathing built |
| VF2 | The captain is alone on the bridge | no resident is placed there; the medic and the engineer stand in the Commons | two or three crew at their stations, working and glancing up | built: medic and chief engineer (Mark, 2026-12-23) |
| VF3 | People are pasted on | painted figures ignore the light: she is the same grey facing the star as in the dark | room and star light tint figures and give them a bright edge, in both light settings | built: a gentle display-referred tint with a floor, and a lit edge (Mark, 2026-12-23) |
| VF4 | Flight is a spreadsheet | the Transit card opens by itself on every voyage (`_update_cards`), ten or so rows over about a fifth of the screen | closed by default, one small icon to open it; the sky, the clocks and the monitors carry the flight | built |
| VF5 | Nothing marks the big moments | departure, light-speed cruise and arrival use the same still frame | light sweeps the deck, crew look up, the camera eases in, sound swells | after VF2 and VF3 |
| VF6 | Rough finish | speckled shadow edges on the deck; the near star is a flat white disc | smoother shadows; a star with an edge and a glow | measure frame time first (V3) |
| VF7 | The Commons is nearly black | photo tour, 23 December: deck and slabs close to black while the star fills the sky; the spire's bare wall fills half of the whole-level view, and one spot puts the camera inside a wall | the ship's own lamps light the Commons so faces and gardens read; views that a wall blocks are moved | built: a sage deck instead of brighter lamps, a camera that comes closer or rises, two shadow zones |
| VF8 | Heavy | same tour: 3.0 million triangles and 2,964 draws a frame in the Commons | V3, before more is added there | next |

Order: VF1, VF4, VF2, VF3 make the first "feel" build; VF5 and VF6 follow.

**V5 assets, first list:** planet globes from orbit (rock, ocean, ice, gas giant; clouds, night side, rings); the descent through air; a small kit of ground and horizon pieces reused across worlds; the wall resting on the ground. The rules above still hold: the ship lands but the wall stays closed, so the crew look out and never step outside. Physics visuals need check values, a golden case and opened reference renders before merging.

**Disk:** source paintings and `.blend` files stay out of this repo; only what the game loads is committed.
