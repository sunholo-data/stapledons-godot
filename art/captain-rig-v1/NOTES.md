# Captain painted rig, pilot v3 (profile walk, elder walk and idle)

Status: Mark accepted the side view, v3 (attended, 2026-12-22: "these are good to continue with"). The back, front and diagonal views are next. Not installed in the game.

The accepted paintings are cut into layers and moved on a Blender skeleton, instead of painting every frame (D-102 stands: painted captain, no mannequin).

- **Sources (Codex image paintings, unmodified):** `idle_profile_00` (captain-anim-v1) for the head, torso, coat and arm; `walk_profile_00` (captain-anim-v3) for the leg. Copies in `~/dev/blender/assets/stapledon/captain_rig_v1/`.
- **Scripts:** the two `.py.txt` files here run from `~/dev/blender/scripts/` through `blender.sh`; first `layers`, then `rig -- walk|elder|idle <out dir>`. Editable scenes: `~/dev/blender/scenes/stapledon_captain_cutout_{walk,elder,idle}_v3.blend`.
- **Filled in, not painted:** torso and coat behind the near arm, coat lining behind the legs, the top of the thigh behind the coat. The far arm and leg are darkened copies of the near ones.
- **Mark on v1 (2026-12-22):** leaning backwards when walking and standing, no visible breathing, not elegant; the coat sway is good. Causes: the feet sat about 45 px ahead of the painted stance, the coat was held at its widest flare, the breathing moved under half a screen pixel, the hips were too low for the knees to straighten.
- **Elder walk (was walk v2):** 24 frames, 1.07 m a cycle, torso 5 degrees forward, hip height solved so the standing leg straightens. Leg reach at most 1.012 of full length (a stretch of up to 1.35 % is allowed); the planted ball of the foot slides 0.0 px (canvas px, phase 0.12 to 0.34, computed from the bones).
- **Mark on v2 (2026-12-22):** the walk looks like an old man's, suitable once the captain has aged but not when young; the breathing is visible but the whole body elongates, which looks unnatural.
- **Walk v3 (young):** 24 frames, 1.22 m a cycle, torso 1.6 degrees forward, larger arm, elbow and shoulder swing, stronger push-off. Same leg-reach limit; planted ball slide 0.0 px.
- **Idle v3:** 48 frames at 12 fps (4 s), on the painting's own legs. Only a ribs bone moves: shoulders rise 10.3 canvas px (about 1.3 px on screen at 1440p), the head 0.2 px.
- **Rendering:** Cycles on the CPU, no GPU.

Known limits: sitting and turning need their own art; the game walks at 2.2 m/s (`WALK_SPEED_MPS`), which would play this cycle at about 216 steps a minute; the review plays it at 1.2 m/s, about 118, and the elder walk at 0.9 m/s, about 101, so installing it goes with a slower click-to-walk pace.


## Back, front and diagonal views (2026-12-22, accepted by Mark: "yeah thats great")

- **Scripts:** `stapledon_captain_views_v1` (cut lines and joints per view), `view_layers_v1 -- <view>`, then `view_rig_v1 -- walk|idle <out dir> <frames|all> <percent> <view>`; views are `back`, `front`, `back_34`, `front_34`. They reuse the side view's layer helpers and gait (v3 scripts above).
- **Method:** the accepted side walk is solved as before, then each joint is projected to the view (camera 29 degrees above level) and the painted limb between two joints is turned and shortened to fit. 24 walk frames and 96 idle frames a view (8 s at 12 fps; the side idle stays at 48). Ankle slide while planted: 0.0 px along the walking direction in all four views.
- **Sources:** `idle_back_00` (v1), `look_up_front_00` (v4) with the head of `seated_front_00` (v4), the one painting that faces straight ahead, `avatar_captain_y0_ne`, and `avatar_captain_y0_se` with its own head mirrored to face the walk. The front view is scaled by 0.963 to match the others' height.
- **Filled in, not painted:** the coat behind the hands, the far sleeve in `front_34`, and the hidden leg in `back` and `back_34` (a copy of the visible one).
- **Mark (2026-12-22):** "its good"; the angled view toward us had a thin neck, her face was always turned to one side when facing us, and she could shift from side to side when idle. Changed: a wider painted neck in `front_34`, the straight-on head in `front`, weight shifting between the legs in all four views, and slow glances left and right in `front` and `front_34` (see the next note for how).
- **Heights:** the side view was about 6 percent taller than the others; its camera now draws it at 0.94. Every view covers 827 canvas px (1.149 m) a cycle, so the side view's figures above are before this scale.
- **Mark, next round (2026-12-22):** fine from a distance, but close up her face got narrower as she glanced, and the angled view toward us still had too long a neck. Changed: the face, ears and jaw slide as one rigid piece (up to 14 px) and only the hair beside them gives way; in `front_34` the head sits 14 px lower and 4 px back, with the neck on its own layer behind it.
- **Mark, next round (2026-12-22):** "now it looks like her head is sliding off her neck". The sideways glance is removed: sliding or warping one flat face cannot stand in for a turned head. The idle head now only tilts, about 2 degrees either way, about the base of the neck, following the weight shift. A real look to the side needs its own painted head.
- **Mark, next round (2026-12-22):** "very close to done"; a neck tendon that did not match the face showed close up when facing us. It was a join between the seated painting's neck and the looking-up painting's strained throat. In `front` the face, throat and chest now all come from `seated_front_00`.

## Installed in the game (2026-12-22)

- **Speed:** Mark chose 1.6 m/s for the test build ("Brisk, 1.6 m/s (Recommended)"), down from 2.2 (D-138): 167 steps a minute with this 1.149 m cycle.
- **Render for the game:** `rig -- walk <dir>/walk_<facing> all 50 [view]` and `rig -- idle <dir>/idle_<facing> <every second frame> 50 [view]` (`profile` is the side view), then `tools/captain_rig_import.gd -- --src <dir>`, then `make import`. The importer keeps every second idle frame of those, played at 3 a second: she moves so little between them that it does not show, and her pictures stay inside the 3 MiB disk and 32 MiB decoded limits.
- **Toe fixed:** the trailing boot used to roll over the ball of the foot, so its stiff toe swung about 5 cm through the deck. It now rolls over the toe tip, in every view.
- **Feet in depth:** a foot in front is drawn below the walk point. `interior/captain_fx.gdshader` gives those pixels the deck's depth so the floor does not hide them.
