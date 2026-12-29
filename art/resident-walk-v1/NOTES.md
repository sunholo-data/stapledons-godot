# Residents' rigged walk, v1

The captain's method (`art/captain-rig-v1/NOTES.md`) on one resident's own painting: her side view is cut into arm, body, leg and the coat's far side, and moved on a Blender skeleton. Residents stroll across the ship and the Commons cameras look along it, so the side view is the only one needed.

- **Source:** `art/npc-painted-v1/sources/grove.png`, lower left cell, mirrored to face right, 720 px a metre.
- **Script:** the `.py.txt` here runs from `~/dev/blender/scripts/` through `blender.sh -- <id> <profile png> <out dir> all 50`. The cut lines in it are for the grove resident; the others need their own.
- **Bring in:** `tools/npc_painted_assets.gd -- --walk <id> <out dir>`, copy the sheet to its `.png.bin`, then re-pin `art/content-pipeline/catalog.json`.
- **Gait:** 24 frames, 1.11 m a cycle, played at 1.1 m/s (119 steps a minute). Planted foot slide 0.0 px; leg reach at most 1.012.
- **Filled in, not painted:** coat, sash and back behind the near arm, the thigh behind the coat, the coat's far side. The far arm and leg are darkened copies.
- **Status:** first look, waiting for Mark.
