# Captain painted rig, pilot v1 (profile walk and idle)

Status: awaiting Mark's look. Not installed in the game.

The accepted paintings are cut into layers and moved on a Blender skeleton, instead of painting every frame (D-102 stands: painted captain, no mannequin).

- **Sources (Codex image paintings, unmodified):** `idle_profile_00` (captain-anim-v1) for the head, torso, coat and arm; `walk_profile_00` (captain-anim-v3) for the leg. Copies in `~/dev/blender/assets/stapledon/captain_rig_v1/`.
- **Scripts:** the two `.py.txt` files here run from `~/dev/blender/scripts/` through `blender.sh`; first `layers`, then `rig -- walk|idle <out dir>`. Editable scenes: `~/dev/blender/scenes/stapledon_captain_cutout_{walk,idle}_v1.blend`.
- **Filled in, not painted:** torso and coat behind the near arm, coat lining behind the legs, the top of the thigh behind the coat. The far arm and leg are darkened copies of the near ones.
- **Walk:** 24 frames, 1.25 m a cycle. Leg reach at most 0.9975 of full length; the planted ball of the foot slides 0.0 px (canvas px, phase 0.12 to 0.34, computed from the bones).
- **Idle:** 48 frames at 12 fps (4 s).
- **Rendering:** Cycles on the CPU, no GPU.

Known limits: knees are a little bent at push-off; sitting and turning need their own art; the game walks at 2.2 m/s (`WALK_SPEED_MPS`), which would play this cycle at about 211 steps a minute, so installing it goes with a slower click-to-walk pace.
Not run yet: `make captain-frames-check` (it checks installed frames only).
