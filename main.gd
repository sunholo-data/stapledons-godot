extends Node3D
## Spike: AILANG ship sim (sidecar) + relativistic starfield (Godot).
##
## Interactive:  W / S thrust forward / reverse at 1 g, arrows look around,
##               Q / E roll, 1-4 look forward / starboard / astern / up (roll 0),
##               +/- time warp. The HUD shows the view-to-velocity angle.
##               Exposure (M1.5a): F fixed EV at the rest value, M eye / camera
##               metering, [ ] exposure bias (aid), G magnitude floor (aid).
## Title screen: godot --path .   (a plain launch, no user args: ui/title_screen.gd; New game /
##              Guided voyage / Galaxy map / Settings / Credits / Quit; Esc in the ship or map returns to it)
## Current ship: godot --path . -- --ship-demo (live navigation, expanded painted 3D ship, captain eye)
## Sgr A* aboard: godot --path . -- --ship-demo --scenario=sgr_a (make run-bh; M3.6)
## Interior reference: godot --path . -- --interior [--bundle=DIR] (M4.2: original fixed-view bridge with
##              the live sky; WASD walk, E use, M galaxy map, L log, K codex; --interior-capture=DIR the S1 review
##              captures (tools/interior_capture.gd); --m4-smoke [--bundle=DIR] the scripted slice (make m4-smoke))
## Galaxy map:  godot --path . -- --map[=INDEX|ID]   (M2.6a/b; --map-capture=renders [--map-commit])
## Sky flight:  godot --path . -- --voyage   (the M0/M1 relativistic voyage; W/S thrust, arrows + Q/E look and roll, 1-4 views, +/- warp)
## Headless-ish checks (need a GPU window, not --headless):
##   godot --path . -- --capture=renders   scripted voyage, PNG per speed/view
##   godot --path . -- --golden            shader vs CPU reference positions
##   godot --path . -- --bench[=SECONDS]   scripted flight, frame-time report (tools/bench.gd; make bench)
##   godot --path . -- --movie=voyage|hero|lookaround|cmb  [--map --movie=map]  website clips, PNG frames (tools/site_movie.gd; make site-media)
## Sky runs:  -- --tier=quick|medium|large  star tier (default: large if built, else medium; M1.3)
##            -- --exposure=eye|camera --fixed-ev --ev-bias=EV --ev-clamp=LO,HI --mag-floor  (M1.5a, sky/exposure.gd)
## Any run:  -- --record=path.ndjson  tees the sim's input log (replays headless).
## Interactive runs: Cmd/Ctrl + / - / 0 change the UI size (UiScale; HiDPI aware).
##
## The sim runs a protocol v2 diag session (seed 0, scenario "sol"): the ship
## is flown with `heading` and `thrust` intents and drawn from the bridge's
## mirrored world.

const TICK_HZ := 20.0
const HEADING := Vector3(0, 0, -1) # galactic centre
const GOLDEN_PEAK := 5.0 # goldens only: linear splat peak of a unit-flux test star (the sky uses sky/exposure.gd)
const SEED := 0
const ALPHA_CEN_A := "CNS5:3627" # stars.json id (M1.7): the CNS5 system row, HIP V -0.01; B is "HIP 71681"
## Extra map captures (M1.7 review): framed selections, catalogue id -> PNG.
const MAP_TOUR := [["HIP 71681", "galaxy_map_acen_b.png"], ["CNS5:1676", "galaxy_map_sirius.png"],
	["Gaia DR3 4472832130942575872", "galaxy_map_barnard.png"]]
const LOOK_RATE := 1.2 # rad/s for the yaw, pitch and roll keys
## Named views (FreeLookCamera yaw, positive = left), for KEY_1-3 and the captures. The ship
## faces the galactic centre with the NGP up, so with SkyFrame (D-28, a rotation) starboard
## (right, world +X) looks at l 270 (Vela, Canopus, alpha Cen, the LMC) and port (left, -X) at
## l 90 (Cygnus); tests/test_physics.gd test_sky_frame checks the longitudes.
const VIEW_YAW := {"forward": 0.0, "starboard": -PI / 2, "port": PI / 2, "astern": PI}
const STANDOFF_AU := Transit.STANDOFF_AU # M4.1/M4.3a: the M4 client plans to the 1,000 AU stand-off (the sim defaults to 0)
## Off-axis golden (M1.6b, AC5): a velocity off every axis, and three camera
## orientations ([label, yaw, pitch, roll] in degrees; null yaw/pitch = along v).
const OFF_AXIS := Vector3(0.5773502691896258, 0.5773502691896258, -0.5773502691896258) # (1,1,-1)/sqrt3
const GOLDEN_VIEWS := [["along v, rolled +30", null, null, 30.0], ["off-axis yaw 70 pitch -25", 70.0, -25.0, 0.0], ["yaw -120 pitch 40 rolled -65", -120.0, 40.0, -65.0]]

var sim := SimBridge.new()
var starfield := Starfield.new()
var background := SkyBackground.new()
var exposure := Exposure.new() # M1.5a: photometric EV, metering, fixed EV, aids
var eye_meter := SkyMeter.new() # M1.8: centre-weighted, sees stars and the CMB
var credits := Credits.new() # M5.2a (L-tex): third-party credits, C toggles
var system_view := SystemView.new() # M5.2a: planets and the Sun from the sim's `system` section
var has_background := false
var env := Environment.new()
var camera := FreeLookCamera.new() # yaw, pitch, roll; client state, never sent to the sim
var hud := Label.new()
## R2-SOUND §D2: the player's audio settings, applied to the buses at launch and on focus changes.
var sound_settings := GameSettings.new()
var heading := HEADING # the sim's, for the HUD's view-to-velocity angle
var warp := 0.2 # ship-years per real second
var _accum := 0.0
var _map_mode := false
var _fixed_scale := false # captures / goldens: no HiDPI stretch, no UI zoom, no sky note
var sky_note := Label.new()
const SKY_NOTE := "sky background not bundled in this build"


## One player entry; explicit legacy/capture modes remain reference tools.
static func current_ship_entry(args: Dictionary) -> bool:
	return args.is_empty() or args.has("ship-demo") or args.has("ship-demo-smoke") or args.has("ship-identification-smoke") or args.has("solar-departure-smoke") or args.has("ship-finish-review")
## What a launch opens: "title" (a plain launch, no user args), "ship" (an explicit
## current-ship flag or smoke) or "reference" (every other developer, capture,
## golden or smoke mode, unchanged). The menu is for a normal double-click only.
static func launch_route(args: Dictionary) -> String:
	if args.is_empty():return "title"
	return "ship" if current_ship_entry(args) else "reference"
## Tests only: extra TitleScreen options (settings_dir, sky) and ship setup options.
static var title_overrides := {}
static var demo_overrides := {}
var title: TitleScreen
var _from_menu := false # the galaxy map was opened from the title screen: Esc returns there
var menu_button: Button # the map's "Main menu [Esc]" button, when opened from the title screen
func _return_to_menu() -> void:
	if not _from_menu: return
	_from_menu = false
	get_tree().change_scene_to_file("res://main.tscn")
## D-68: the title screen's New game starts a new voyage with a fresh seed (never the fixed
## 424242 that tests, --ship launches and the guided tour keep).
static func new_game_seed() -> int:
	var s := int(Time.get_unix_time_from_system() * 1000.0) % 2147483647
	return s + 1 if s == 424242 else s
## guided: start the solar-departure tour as soon as the ship is ready (title screen).
func _start_current_ship(live_start: bool, extra := {}, guided := false) -> void:
	UiScale.configure(get_window(), not live_start and not guided, float(extra.get("ui_scale", sound_settings.ui_scale)))
	var demo: Node=load("res://demos/ship_geometry_demo.tscn").instantiate()
	if live_start:demo.setup_options={"live_start":true,"sky_state":"rest"}
	elif guided:demo.setup_options={"sky_state":"rest"}
	demo.setup_options["civic_art"]=true
	demo.setup_options.merge(extra,true)
	demo.set_meta("painted_levels_pending",bool(demo.setup_options.get("painted_levels",true)))
	get_tree().root.add_child(demo)
	get_tree().current_scene=demo
	if not await demo.await_civic_art():
		push_error("current ship: civic art could not load");get_tree().quit(1);return
	if demo.setup_options.get("painted_levels",true):
		await get_tree().physics_frame
		await get_tree().physics_frame
		var painted:Dictionary=preload("res://demos/painted_levels_finish.gd").install(demo)
		if not painted.ok:
			push_error("painted levels: "+str(painted.errors));get_tree().quit(1);return
		demo.set_meta("painted_levels_result",painted)
		demo.set_meta("painted_levels_pending",false)
	if live_start:
		var ok:bool=demo.ready_ok and demo.journey_map!=null and demo.sky_state=="live" and demo.sky.beta==0. and demo.director.level==2 and not demo.director.overridden # R2-CAMERA: the Z2 Deck view
		print("current-ship-startup: %s live-rest deck-view single-navigation" % ("OK" if ok else "FAIL"))
		if not ok:get_tree().quit(1)
	if guided:
		var ok:bool=demo.ready_ok and demo.start_solar_departure()
		print("guided-voyage-startup: %s" % ("OK" if ok else "FAIL"))
	if not extra.get("review_keep_launcher", false): queue_free()


func _show_title() -> void:
	UiScale.configure(get_window(), false, sound_settings.ui_scale)
	var opts := {"sky": DisplayServer.get_name() != "headless"}
	opts.merge(title_overrides, true)
	var layer := CanvasLayer.new()
	add_child(layer)
	title = TitleScreen.new(opts)
	layer.add_child(title)
	title.chosen.connect(_on_title_route)


## Tests only: {"enabled": true} runs the loading jump on a title without a sky,
## {"prefetch": false} without its worker-thread prefetch.
static var loading_overrides := {}
var loading_jump: LoadingJump = null


## The title screen's choice. Ship, guided and map go through the lightspeed loading
## view (ui/loading_jump.gd) when the title shows the sky; it takes the title's sky,
## prefetches on worker threads and then runs _route_now unchanged. A title without
## a sky (headless) routes at once, as before.
func _on_title_route(route: String) -> void:
	if route in LoadingJump.ROUTES and loading_jump == null and (title.sky != null or loading_overrides.get("enabled", false)):
		loading_jump = LoadingJump.new()
		loading_jump.enabled_prefetch = loading_overrides.get("prefetch", true)
		get_tree().root.add_child(loading_jump)
		loading_jump.finished.connect(func(_r: String) -> void: loading_jump = null)
		var s := title.sky
		title.sky = null
		title.process_mode = Node.PROCESS_MODE_DISABLED # no second press while it loads
		get_viewport().gui_release_focus()
		loading_jump.start(route, s, _route_now.bind(route))
		return
	await _route_now(route)


## The route itself. The ship's view setting goes to the ship; text-only
## is already in ai_settings.cfg, which the AI session reads.
func _route_now(route: String) -> void:
	var extra := {"from_menu": true, "auto_view": title.settings.auto_view, "confirm_mode": title.settings.confirm_mode, "camera_motion": title.settings.camera_motion, "ui_scale": title.settings.ui_scale, "settings_dir": title.settings.dir}
	extra.merge(demo_overrides, true)
	match route:
		"ship":
			if not extra.has("seed"):
				extra["seed"] = new_game_seed() # D-68: New game is a new voyage, a fresh seed
			await _start_current_ship(true, extra)
		"guided":
			await _start_current_ship(false, extra, true)
		"map":
			title.get_parent().queue_free()
			title = null
			_map_mode = true
			_from_menu = true
			# A visible way back, as in the ship's HUD (Mark, 2026-10-08: the faint
			# "Esc main menu" hint went unnoticed). Esc does the same.
			menu_button = Button.new()
			menu_button.text = "Main menu [Esc]"
			menu_button.add_theme_font_size_override("font_size", 14)
			menu_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_KEEP_SIZE, 14)
			menu_button.grow_vertical = Control.GROW_DIRECTION_BEGIN
			menu_button.pressed.connect(_return_to_menu)
			var layer := CanvasLayer.new()
			layer.layer = 5
			layer.add_child(menu_button)
			add_child(layer)
			await _run_map(extra)
		"quit":
			get_tree().quit()


## Opt-in developer rehearsal. Plain launches and New Game keep their normal seed and route.
func _start_orbit_review(which: String) -> void:
	set_process(false)
	var review = preload("res://demos/orbit_review.gd").new()
	var error: String = await review.start(self,which)
	if not error.is_empty():
		printerr("review-orbit: refused ",error)
		get_tree().quit(2)
	elif DisplayServer.get_name() == "headless":
		get_tree().quit(0)
	else:
		queue_free()


func _run_ship_finish_review(output: String) -> void:
	var result: Dictionary = await load("res://demos/ship_finish_review.gd").new().run(self, output)
	print("ship-finish-review: ", "OK" if result.ok else "REFUSED "+str(result.errors))
	get_tree().quit(0 if result.ok else 2)

func _ready() -> void:
	var args := _user_args()
	if args.has("dispatch-review"):
		set_process(false)
		set_process_unhandled_key_input(false)
		add_child(preload("res://ui/dispatch_review.gd").new())
		return
	if args.has("ship-finish-review"):
		_run_ship_finish_review.call_deferred(str(args["ship-finish-review"]))
		return
	if args.has("painted-levels-smoke"):
		_painted_levels_smoke.call_deferred();return
	# Deliberately supported in release and debug exports: this explicit,
	# headless-only diagnostic validates the shipped app without source path
	# overrides. The launcher requires fresh HOME and sandboxed network denial;
	# the probe rejects normal player environments before opening a new session.
	if args.has("telescope-app-probe"):
		set_process(false)
		await get_tree().process_frame # The root must finish adding the main scene before the probe adds the real ship.
		var probe = load("res://ui/telescope_app_probe.gd").new()
		get_tree().quit(await probe.run(get_tree(), OS.get_cmdline_user_args()))
		return
	sound_settings.load_settings()
	UiScale.settings_dir = sound_settings.dir
	SoundMix.apply(sound_settings)
	if args.has("sound-smoke"): # R2-SOUND AC13 (make sound-export-smoke): the export loads and plays its sounds
		await _sound_smoke()
		return
	if args.size() == 1 and args.has("review-orbit"):
		_start_orbit_review.call_deferred(str(args["review-orbit"]))
		return
	if launch_route(args) == "title":
		_show_title()
		return
	if current_ship_entry(args):
		if args.get("scenario", "") == "sgr_a": # make run-bh (M3.6): the Sgr A* demo aboard the ship
			_start_current_ship.call_deferred(false, {"sky_state": "rest", "scenario": "sgr_a"})
			return
		_start_current_ship.call_deferred(not (args.has("ship-demo-smoke") or args.has("ship-identification-smoke") or args.has("solar-departure-smoke")))
		return
	# Captures and goldens keep the 1:1 unstretched window (their PNGs and pixel
	# maths are pinned); interactive runs scale the UI for HiDPI (UiScale).
	_fixed_scale = args.has("capture") or args.has("map-capture") or args.has("golden") or args.has("bench") or args.has("movie") or args.has("interior-capture") or args.has("golden-m5") or args.has("golden-el") or args.has("capture-m5") or args.has("planet-smoke") or args.has("glow-eps-sheet") or args.has("ism-capture")
	UiScale.configure(get_window(), _fixed_scale, sound_settings.ui_scale)
	# Explicit --interior keeps the original painted reference/capture mode;
	# --map and --voyage remain dedicated developer modes.
	if args.is_empty() or (args.size() == 1 and args.has("record")):
		args["interior"] = ""
	if args.has("interior") or args.has("interior-capture") or args.has("glow-eps-sheet") or args.has("ism-capture") or args.has("m4-smoke"):
		await _run_interior(args)
		return
	if args.has("transit"):
		_map_mode = true # the harness owns the clock
		_run_transit(args)
		return
	if args.has("map") or args.has("map-capture"):
		_map_mode = true # the map owns the clock; no voyage ticks
		await _run_map(args)
		return
	_build_scene()
	if args.has("golden"):
		await _run_golden()
		return
	if args.has("planet-smoke"): # exported builds: the bundled planet textures load and draw (planets/planet_smoke.gd)
		get_tree().quit(await load("res://planets/planet_smoke.gd").new().run(self, args["planet-smoke"]))
		return
	if args.has("golden-el"): # R3-EARTH-LINK G-EL-1 alone (tools/earth_link_golden.gd)
		var el: GDScript = load("res://tools/earth_link_golden.gd")
		get_tree().quit(await el.new().run(self) if el != null and el.can_instantiate() else 2)
		return
	if args.has("golden-ss"): # R2-STAR-SURFACES goldens alone (tools/star_surface_golden.gd)
		var ss: GDScript = load("res://tools/star_surface_golden.gd")
		get_tree().quit(await ss.new().run(self) if ss != null and ss.can_instantiate() else 2)
		return
	if args.has("golden-m5") or args.has("capture-m5"): # M5 goldens / reference renders (tools/m5_golden.gd)
		var m5: GDScript = load("res://tools/m5_golden.gd")
		get_tree().quit(await m5.new().main(self, args) if m5 != null and m5.can_instantiate() else 2) # a broken script exits, not hangs
		return
	if not load_stars(args.get("tier", "")):
		get_tree().quit(2)
		return
	if args.has("starmap-smoke"): # exported builds: the default sky stack (large tier, make starmap-assets) loads and draws
		for i in 120: await get_tree().process_frame
		var tier: String = starfield.tiers[0] if not starfield.tiers.is_empty() else ""
		var c := StarCatalogue.load_tier(tier)
		var rows := c.count if c != null else -1
		print("starmap-smoke: tiers %s, %s rows %d, %d stars drawn, static memory %.0f MB, video %.0f MB" % [starfield.tiers, tier, rows, starfield.count,
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
		print("starmap-smoke: %s" % ("OK" if tier == "large" and rows == 331311 else "FAIL (want the large tier with 331311 rows)"))
		get_tree().quit(0 if tier == "large" and rows == 331311 else 1)
		return
	sim.record_path = args.get("record", "")
	sim.want_minor = SimBridge.SYSTEM_MINOR if not _fixed_scale else sim.want_minor # M5.2a: interactive flights draw the system
	var course := {"k": "heading", "heading": {"x": HEADING.x, "y": HEADING.y, "z": HEADING.z}}
	if not sim.start() or not sim.new_game(SEED, "sol", true) or not sim.send([course], 0.0):
		push_error("sim session failed: %s" % sim.last_error)
		get_tree().quit(2)
		return
	_apply_state()
	if args.has("capture"):
		await _run_capture(args["capture"])
	elif args.has("movie"):
		get_tree().quit(await load("res://tools/site_movie.gd").new().run_sky(self, args))
	elif args.has("bench"):
		var secs: float = float(args["bench"]) if args["bench"].is_valid_float() else 30.0
		# loaded by path: tools/ is excluded from exports, so main.gd must not name the class
		get_tree().quit(await load("res://tools/bench.gd").new().run(self, secs))


## The M4.3a sky-only transit harness: alpha Cen A planned and committed at the default speed, flown at
## real time under Transit (3 s burns, warp 1/2/3 = 0.002/0.01/0.05 ship-yr/s), HUD and arrival card on top.
## `--transit` interactive; `--record=path` tees the input log. The scripted flight is TransitHarness.run_session.
func _run_transit(args: Dictionary) -> void:
	sim.record_path = args.get("record", "")
	sim.want_minor = 2
	if not sim.start() or not sim.new_game(SEED, "sol", false, Transit.new_game_params()):
		push_error("sim session failed: %s" % sim.last_error)
		get_tree().quit(2)
		return
	var h := TransitHarness.new()
	h.auto = true
	add_child(h)
	h.attach(sim)
	h.queue({"k": "plan", "target": TransitHarness.TARGET, "cruise_phi": sim.world["params"]["cruise_phi_default"]})
	h.tick(h.TICK_DT)
	h.queue({"k": "commit", "plan_id": sim.world["journey"]["plan_id"]})


## Galaxy map (M2.6a) on a play session (not diag): `--map` interactive,
## `--map=INDEX` with a preselected star, `--map-capture=DIR` writes
## galaxy_map.png (alpha Cen A at the 0.99c default), one PNG per speed and
## galaxy_map_panel.json (every label with its sim field and raw value).
## `--map-commit` (M2.6b, R2) then commits alpha Cen A at 0.99c through the
## 1.5 s hold and captures galaxy_map_commit.png (dialog mid-hold),
## galaxy_map_transit.png (mid-cruise, after a refused Cancel) and
## galaxy_map_arrived.png, adding their readouts to the panel dump.
func _run_map(args: Dictionary) -> void:
	var capture: bool = args.has("map-capture") or args.has("movie")
	if not capture:sim.want_minor=SimBridge.SESSION_MINOR # R3-COMMS-V2: 2.18 (as the ship; 2.17 is R3-WORLDS); R3-EARTH-LINK: 2.16 (as the ship); D-113: 2.15 (as the ship, so it adopts the loading jump's prefetch); R2-STAR-SURFACES: 2.13; R2-HOME-TIERS: 2.12; R1-ISM-DUST: lism-1 (D-61); 2.10 (R2-INTERLUDE, as the ship) so it adopts the loading jump's prefetch; no crew on the map route
	if capture:
		get_window().size = Vector2i(1600, 900)
	sim.record_path = args.get("record", "")
	var ai := AiSession.new(args) # AI.9: settings, relay, service, indicator; live only by the player's tick
	add_child(ai)
	# Interactive map has the same real, stationary start as Board the ship.
	# Frozen capture/movie sessions retain their historical Sol configuration.
	var map_scenario:="sol" if capture else "free_nav"
	var map_params:Dictionary={} if capture else {"standoff_au":1000.,"stop_rule":54.}
	if not sim.start() or not sim.new_game(SEED, map_scenario, false, map_params, AiSession.ai_core()) or not ai.attach(sim):
		push_error("sim session failed: %s" % sim.last_error)
		get_tree().quit(2)
		return
	if ai.indicator != null: ai.indicator.place_left(true) # the map's star panel owns the top right
	var map: GalaxyMap = load("res://ui/galaxy_map.tscn").instantiate()
	map.auto_tick = not capture
	map.live_pacing = not capture
	map.show_hint = not capture # the committed capture PNGs predate the hint
	add_child(map)
	map.load_catalogue("res://data/starmap/stars.json")
	map.load_names("res://data/starmap/names.json")
	map.attach(sim)
	if not capture:
		var bh_entry:=Button.new()
		bh_entry.text="Sgr A* · separate black-hole demo"
		bh_entry.tooltip_text="Start the existing GR demo. Sgr A* is beyond this nearby-star chart; this does not fly the current journey."
		bh_entry.pressed.connect(func()->void:
			if map.journey_state()=="committed":return
			var opts:Dictionary={"scenario":"sgr_a","sky_state":"rest","from_menu":_from_menu}
			for setting:String in ["auto_view","confirm_mode","camera_motion","settings_dir"]:
				if args.has(setting):opts[setting]=args[setting]
			opts.merge(demo_overrides,true)
			_start_current_ship.call_deferred(false,opts),CONNECT_DEFERRED)
		map.special_destinations.add_child(bh_entry)
	if args.has("movie"): # website clip; loaded by path (tools/ is not exported)
		get_tree().quit(await load("res://tools/site_movie.gd").new().run_map(self, map, args))
		return
	if not capture:
		var want: String = args.get("map", "")
		var i := int(want) if want.is_valid_int() else map.index_of(want)
		if map.preselect(i):
			map.frame_star(map.selected_index)
		return
	var out := _out_dir(args["map-capture"])
	var dump := {"sim": sim.hello_reply, "params": sim.world["params"], "check_row_4_37ly": {}, "panels": []}
	# design check row 2 (alpha Cen at 4.37 ly on an axis), for comparison with the catalogue star
	var acen := map.index_of(ALPHA_CEN_A)
	map.plan_target({"index": acen, "id": ALPHA_CEN_A, "pos": {"x": 0.0, "y": 0.0, "z": -4.37}})
	map.tick()
	dump["check_row_4_37ly"] = _panel_dump(map, "0.99c")
	dump["tour"] = []
	for t in MAP_TOUR: # alpha Cen B, Sirius A, Barnard's Star at 0.99c, each framed
		var j := map.index_of(t[0])
		map.preselect(j)
		map.frame_star(j)
		map.set_cruise_phi(map.phi_default)
		map.tick()
		dump["tour"].append({"id": t[0], "title": map.title_text(), "subtitle": map.subtitle_text(), "panel": _panel_dump(map, "0.99c")})
		(await _grab()).save_png(out.path_join(t[1]))
		print("captured %s  %s  %s" % [t[1], map.title_text(), map.subtitle_text()])
	map.preselect(acen)
	map.pivot = Vector3.ZERO # the whole 25 pc catalogue around Sol, alpha Cen A selected
	map.dist = 220.0
	map._update_camera()
	map.tick()
	(await _grab()).save_png(out.path_join("galaxy_map_overview.png"))
	print("captured galaxy_map_overview.png  %d stars" % map.catalogue.size())
	map.frame_star(acen)
	for speed in [["0.9c", map.phi_min, "galaxy_map_b09.png"], ["cap", map.phi_max, "galaxy_map_cap.png"], ["0.99c", map.phi_default, "galaxy_map.png"]]:
		map.set_cruise_phi(speed[1])
		map.tick()
		if not sim.last_refused.is_empty() or sim.world["status"] != "ok":
			push_error("map capture: plan at %s not accepted (%s %s)" % [speed[0], sim.last_refused, sim.last_error])
			get_tree().quit(2)
			return
		dump["panels"].append(_panel_dump(map, speed[0]))
		var img := await _grab()
		img.save_png(out.path_join(speed[2]))
		print("captured %s  %s" % [speed[2], map.speed_text()])
	if args.has("map-commit") and not await _capture_commit(map, out, dump):
		get_tree().quit(2)
		return
	var f := FileAccess.open(out.path_join("galaxy_map_panel.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(dump, "  ", false, true) + "\n")
	f.close()
	sim.stop()
	get_tree().quit(0)


## The bridge interior (M4.2) on a play session at protocol 2.2 with the M4 stand-off. The
## galaxy map is the navigation console's screen: built here, attached to the same sim, and
## shown by the interior on demand. --interior-capture and --m4-smoke drive it by script.
func _run_interior(args: Dictionary) -> void:
	var capture := args.has("interior-capture") or args.has("glow-eps-sheet") or args.has("ism-capture")
	var smoke := args.has("m4-smoke")
	_map_mode = true # the interior and its map own the clock; no voyage ticks
	if capture:
		get_window().size = Vector2i(1600, 900)
	var dir: String = args.get("bundle", "")
	if dir == "":
		dir = AreaBundle.resolve_dir("bridge")
	elif not dir.begins_with("res://") and not dir.is_absolute_path():
		dir = "res://" + dir
	var bundle := AreaBundle.load_dir(dir)
	if not bundle.ok():
		push_error("interior: bundle %s refused: %s" % [dir, "; ".join(bundle.errors)])
		get_tree().quit(2)
		return
	sim.record_path = args.get("record", "")
	sim.want_minor = SimBridge.ISM_MINOR if args.has("ism-capture") else (2 if capture or smoke else SimBridge.ISM_MINOR) # R1-ISM-DUST: lism-1 (D-61)
	var ai := AiSession.new(args)
	add_child(ai)
	sim.archive_rows = LoreLoader.archive_rows(LoreLoader.load_entries()["entries"]) # M4.7: the codex table; the sim decides every unlock
	if not sim.start() or not sim.new_game(SEED, "sol", false, {"standoff_au": STANDOFF_AU}, AiSession.ai_core()) or not ai.attach(sim):
		push_error("sim session failed: %s" % sim.last_error)
		get_tree().quit(2)
		return
	var map: GalaxyMap = load("res://ui/galaxy_map.tscn").instantiate()
	map.auto_tick = not (capture or smoke)
	map.live_pacing = not (capture or smoke)
	add_child(map)
	map.load_catalogue("res://data/starmap/stars.json")
	map.load_names("res://data/starmap/names.json")
	map.attach(sim)
	var acen := map.index_of(ALPHA_CEN_A)
	if map.preselect(acen):
		map.frame_star(acen)
	remove_child(map) # the console shows it
	var it := Interior.new()
	it.name = "Interior"
	if not it.setup(bundle, {"size": get_window().size, "canvas": get_viewport().get_visible_rect().size, "background": not smoke, "tier": args.get("tier", "")}):
		push_error("interior: %s" % it.last_error)
		get_tree().quit(2)
		return
	add_child(it)
	it.auto = not (capture or smoke)
	it.attach(sim, map)
	get_viewport().size_changed.connect(func() -> void: it.resize(get_window().size, get_viewport().get_visible_rect().size))
	print("interior: bundle %s (%s), %d walk triangles, %d interactables, captain at %s" % [dir, bundle.manifest.get("version", "unversioned"), it.walk.triangle_count(), it.walk.interactables.size(), it.avatar_pos])
	if not capture and not smoke:
		var review_layer := CanvasLayer.new(); review_layer.layer = 30; add_child(review_layer)
		var review_button := Button.new(); review_button.text = "Open current ship (from art reference)"
		review_button.position = Vector2(18, 110); review_layer.add_child(review_button)
		review_button.pressed.connect(_open_ship_demo_review)
	if capture: # loaded by path: tools/ is excluded from exports
		if args.has("ism-capture"):
			get_tree().quit(await load("res://tools/ism_capture.gd").new().run(self, it, map, _out_dir(args["ism-capture"])))
		elif args.has("glow-eps-sheet"):
			get_tree().quit(await load("res://tools/glow_eps_sheet.gd").new().run(self, it, map, _out_dir(args["glow-eps-sheet"])))
		else:
			get_tree().quit(await load("res://tools/interior_capture.gd").new().run(self, it, map, _out_dir(args["interior-capture"])))
	elif smoke:
		get_tree().quit(await InteriorSmoke.new().run(self, it, map, sim))


## Commit ritual and transit for R2: dialog mid-hold, commit at 1.5 s (fake
## clock), a mid-cruise frame after a refused Cancel, the arrival.
func _capture_commit(map: GalaxyMap, out: String, dump: Dictionary) -> bool:
	if not map.open_commit_dialog():
		push_error("map capture: no plan to commit")
		return false
	map.hold_commit(0.9) # the hold bar part-filled in the frame
	dump["commit_dialog"] = {"plan_id": map.dialog_plan_id, "title": map.dialog_title.text, "rows": map.dialog_rows()}
	(await _grab()).save_png(out.path_join("galaxy_map_commit.png"))
	print("captured galaxy_map_commit.png  %s" % map.dialog_title.text)
	map.hold_commit(GalaxyMap.HOLD_S - 0.9)
	map.tick()
	if map.journey_state() != "committed":
		push_error("map capture: commit not accepted (%s)" % sim.last_refused)
		return false
	var distance: float = sim.world["journey"]["plan"]["distance"]
	while map.journey_state() == "committed" and not (sim.world["ship"]["phase"] == "cruising" and sim.world["ship"]["flown"] > 0.5 * distance):
		map.tick()
	map.press_cancel() # the sim refuses it; the frame shows "refused: committed"
	map.tick()
	dump["transit"] = _panel_dump(map, "transit")
	dump["transit"]["status"] = map.status_text()
	(await _grab()).save_png(out.path_join("galaxy_map_transit.png"))
	print("captured galaxy_map_transit.png  %s" % map.status_text())
	while map.journey_state() == "committed":
		map.tick()
	dump["arrived"] = _panel_dump(map, "arrived")
	dump["arrived"]["events"] = sim.last_events
	(await _grab()).save_png(out.path_join("galaxy_map_arrived.png"))
	print("captured galaxy_map_arrived.png  %s" % map.title_text())
	return map.journey_state() == "arrived"


func _panel_dump(map: GalaxyMap, speed: String) -> Dictionary:
	var rows := map.panel_rows()
	for r in rows:
		print("  %-6s %-30s %-22s %s = %s" % [speed, r["label"], r["text"], r["field"], SimBridge.encode(r["raw"])])
	return {"speed": speed, "tick": sim.world["tick"], "clock": sim.world["clock"], "title": map.title_text(), "subtitle": map.subtitle_text(), "target": sim.world["journey"]["plan"]["target"],
		"cruise_phi": sim.world["journey"]["plan"]["cruise_phi"], "speed_label": map.speed_text(), "rows": rows}


## M1.3: binary tier (+ bright on top when built) -> starfield. Catalogue E_v
## is in lux; the exposure (M1.5a) is photometric, set by _apply_state.
func load_stars(tier: String) -> bool:
	if tier == "":
		tier = Starfield.default_tier()
	if not starfield.load_tiers(tier):
		push_error("starfield: %s" % starfield.last_error)
		return false
	starfield.build()
	_push_exposure()
	print("starfield: tiers %s, %d stars drawn, %d without photometry skipped, rebase %s" % [
		starfield.tiers, starfield.count, starfield.skipped_missing, Starfield.Rebase.keys()[starfield.rebase_mode]])
	return true


func _out_dir(dir: String) -> String:
	# Absolute paths are used as-is; relative ones go under the project (editor)
	# or the user data dir (exported builds, where res:// is read-only).
	var base := ProjectSettings.globalize_path("user://" if OS.has_feature("template") else "res://")
	var out := dir if dir.is_absolute_path() else base.path_join(dir if dir != "" else "renders")
	DirAccess.make_dir_recursive_absolute(out)
	return out


func _user_args() -> Dictionary:
	return launch_args()


static func launch_args() -> Dictionary:
	var out := {}
	for a in OS.get_cmdline_user_args():
		if a == "--voyage-trace" or a == "--voyage-control":
			continue
		var kv := a.trim_prefix("--").split("=", true, 1)
		out[kv[0]] = kv[1] if kv.size() > 1 else ""
	return out


func _build_scene() -> void:
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	camera.fov = 70.0
	camera.near = 0.1
	camera.far = 1000.0
	add_child(camera)
	add_child(starfield)
	system_view.setup(starfield)
	add_child(system_view)
	if not _user_args().has("golden"):
		has_background = background.attach(env, get_viewport().get_visible_rect().size.y, camera.fov)
		if not has_background:
			# The M1.4 panorama is not in the repo (data/raw is ignored), so a
			# build without it flies over black. Say so instead of failing silently.
			push_warning("%s: %s and %s are missing; the sky flight renders stars over black" % [SKY_NOTE, SkyBackground.PHOTO, SkyBackground.MODEL])
	var layer := CanvasLayer.new()
	hud.position = Vector2(16, 12)
	hud.add_theme_font_size_override("font_size", 16)
	layer.add_child(hud)
	# On screen only in interactive runs, so --capture PNGs are unchanged.
	sky_note.text = SKY_NOTE
	sky_note.visible = not has_background and not _fixed_scale
	sky_note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_KEEP_SIZE, 16)
	sky_note.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sky_note.add_theme_font_size_override("font_size", 13)
	sky_note.add_theme_color_override("font_color", Color(1.0, 0.7, 0.4, 0.85))
	layer.add_child(sky_note)
	credits.visible = not _fixed_scale # attribution (C); captures, goldens and the bench stay unchanged
	layer.add_child(credits)
	add_child(layer)
	_configure_exposure(_user_args())
	get_viewport().size_changed.connect(_configure_pixel)


## M1.5a: the exposure model's pixel solid angle follows the 3D render size;
## M1.8: the angular PSF goes to the CMB profile (rebuilt on the next velocity).
func _configure_pixel() -> void:
	exposure.configure(camera.fov, get_viewport().get_texture().get_size().y)
	background.set_psf(exposure.psf_sigma_rad())


func _configure_exposure(args: Dictionary) -> void:
	_configure_pixel()
	exposure.mode = Exposure.Mode.CAMERA if args.get("exposure", "") == "camera" else Exposure.Mode.EYE
	exposure.bias = float(args.get("ev-bias", "0"))
	exposure.floor_on = args.has("mag-floor")
	if args.get("ev-clamp", "").contains(","):
		var lh: PackedStringArray = args["ev-clamp"].split(",")
		exposure.clamp_ev = Vector2(float(lh[0]), float(lh[1]))
	if args.has("fixed-ev"):
		_fix_exposure(true)


## Log-average seen luminance of the current view (cd/m^2); the dark sky when
## the panorama is not bundled. The camera mode's meter.
func _meter(beta: float) -> float:
	return background.meter(camera, heading, beta) if has_background else Exposure.dark_sky_luminance()


## The eye's meter (M1.8): centre-weighted, with the stars and, when moving,
## the forward CMB disc (beta = 0 meters the rest frame, no disc). It costs a
## few ms of GDScript, so interactive and bench frames reuse a reading for
## EYE_METER_MS (the eye adapts over seconds); captures meter every time.
const EYE_METER_MS := 100
var _eye_cache := [-100000, 0.0] # [msec, reading]


func _meter_eye(beta: float) -> float:
	var now := Time.get_ticks_msec()
	if not _user_args().has("capture") and now - int(_eye_cache[0]) < EYE_METER_MS:
		return _eye_cache[1]
	_eye_cache = [now, _meter_eye_now(beta)]
	return _eye_cache[1]


func _meter_eye_now(beta: float) -> float:
	if starfield.count > 0 and eye_meter.needs_build(starfield):
		eye_meter.build(starfield)
	var sky := func(n: Vector3) -> float: return background.seen_luminance(n, heading, beta) if has_background else Exposure.dark_sky_luminance()
	var size := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(960, 540) # tests instance main.gd off-tree
	return eye_meter.centre_weighted(camera, size, heading, beta, sky, starfield, background.cmb if beta > 0.0 and has_background else null)


## Fixed EV: lock at what the active mode's meter reads for this view at rest.
func _fix_exposure(on: bool) -> void:
	exposure.set_fixed(on, _meter(0.0) if on else 0.0, _meter_eye_now(0.0) if on else -1.0)


func _push_exposure() -> void:
	starfield.set_exposure(exposure.star_scale())
	starfield.set_psf(exposure.psf_sigma_px())
	starfield.set_floor(exposure.floor_params())
	if has_background:
		background.set_scene_exposure(exposure.k())


func _apply_state() -> void:
	var s: Dictionary = sim.world["ship"]
	var c: Dictionary = sim.world["clock"]
	var beta: float = s["beta"]
	var h: Dictionary = s["heading"]
	heading = Vector3(h["x"], h["y"], h["z"])
	starfield.set_velocity(heading, beta, s["gamma"])
	if has_background:
		background.set_velocity(heading, beta, s["gamma"])
	var x: float = s["x"]
	var p: Dictionary = s["pos"]
	starfield.set_ship_position(p["x"], p["y"], p["z"]) # float64; the starfield rebases (M1.3)
	exposure.update(_meter(beta), _meter_eye(beta))
	_push_exposure()
	system_view.set_view(exposure.pixel_rad, get_viewport().get_texture().get_size().y)
	system_view.update(sim.system, exposure.k())
	hud.text = "beta  %.6f c\ngamma %.4f\nship  %.3f yr\nEarth %.3f yr\ntravelled %.3f ly\nwarp %.2f ship-yr/s\n%s\n%s" % [
		beta, s["gamma"], c["tau"], c["t"], x, warp, camera.hud_line(heading), exposure.hud_line()]


func _process(delta: float) -> void:
	if _map_mode or _fixed_scale:
		return
	var look := Input.get_axis("ui_right", "ui_left")
	var tilt := Input.get_axis("ui_down", "ui_up")
	var spin := (1.0 if Input.is_key_pressed(KEY_Q) else 0.0) - (1.0 if Input.is_key_pressed(KEY_E) else 0.0)
	camera.turn_by(look * delta * LOOK_RATE, tilt * delta * LOOK_RATE, spin * delta * LOOK_RATE)
	_accum += delta
	var dt := 1.0 / TICK_HZ
	while _accum >= dt:
		_accum -= dt
		var thrust := 0.0
		if Input.is_key_pressed(KEY_W): thrust += 1.0
		if Input.is_key_pressed(KEY_S): thrust -= 1.0
		if sim.send([{"k": "thrust", "thrust": thrust}], warp * dt):
			_apply_state()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed:
		return
	if UiScale.is_zoom_event(event): # Cmd/Ctrl + / - / 0: UI size, never warp
		if not _fixed_scale:
			UiScale.handle(get_window(), event)
		get_viewport().set_input_as_handled()
		return
	if _from_menu and event.keycode == KEY_ESCAPE: # the map opened from the title screen
		get_viewport().set_input_as_handled()
		_return_to_menu()
		return
	if _map_mode:
		return
	match event.keycode:
		KEY_1: camera.look(VIEW_YAW["forward"], 0.0, 0.0)
		KEY_2: camera.look(VIEW_YAW["starboard"], 0.0, 0.0)
		KEY_3: camera.look(VIEW_YAW["astern"], 0.0, 0.0)
		KEY_4: camera.look(0.0, FreeLookCamera.PITCH_LIMIT, 0.0)
		KEY_EQUAL: warp *= 2.0
		KEY_MINUS: warp /= 2.0
		KEY_F: _fix_exposure(not exposure.fixed)
		KEY_M: exposure.mode = Exposure.Mode.CAMERA if exposure.mode == Exposure.Mode.EYE else Exposure.Mode.EYE
		KEY_BRACKETLEFT: exposure.bias -= 0.5
		KEY_BRACKETRIGHT: exposure.bias += 0.5
		KEY_G: exposure.floor_on = not exposure.floor_on
		_: return
	if sim.world.has("ship"):
		_apply_state()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		sim.stop()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		SoundMix.focus_changed(what == NOTIFICATION_APPLICATION_FOCUS_IN, sound_settings) # R2-SOUND: Mute when unfocused


func _grab() -> Image:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


## Accelerate at 1 g through the AILANG sim and photograph the sky at set speeds.
func _run_capture(dir: String) -> void:
	var out := _out_dir(dir)
	var targets := [0.0, 0.5, 0.9, 0.99, 0.999] # M1 AC9: 0, 0.5, 0.9, 0.99 and 0.999c
	# [yaw, pitch, roll]; M1.6b adds an off-axis view and a rolled one (R-a); M1.3 adds port.
	# D-28: starboard looks at l 270 (Canopus, alpha Cen, Sirius's side, the LMC), port at l 90
	var views := {"forward": [VIEW_YAW["forward"], 0.0, 0.0], "starboard": [VIEW_YAW["starboard"], 0.0, 0.0], "port": [VIEW_YAW["port"], 0.0, 0.0], "astern": [VIEW_YAW["astern"], 0.0, 0.0],
		"offaxis": [deg_to_rad(50.0), deg_to_rad(25.0), 0.0], "rolled": [deg_to_rad(-30.0), deg_to_rad(10.0), deg_to_rad(35.0)]}
	var tiles := []
	var exposure_tiles := []
	for target in targets:
		while sim.world["ship"]["beta"] < target:
			if not sim.send([{"k": "thrust", "thrust": 1.0}], 0.005):
				push_error("capture: sim stopped (%s)" % sim.last_error)
				get_tree().quit(2)
				return
		_apply_state()
		for view in views:
			camera.look(views[view][0], views[view][1], views[view][2])
			_apply_state() # the HUD's view/v line follows the view
			var img := await _capture_one(out, "sky_b%s_%s.png" % [str(target).replace(".", ""), view])
			tiles.append(img)
			if view == "starboard" and target in [0.0, 0.99]:
				exposure_tiles.append_array(await _capture_exposure_pair(out, target))
		if target == 0.0:
			await _capture_bright_audit(out.path_join("bright_audit"))
	_save_sheet(tiles, views.size(), out.path_join("contact_sheet.png"))
	_save_sheet(exposure_tiles, 3, out.path_join("exposure_sheet.png"))
	if not await _capture_cmb(out):
		get_tree().quit(2)
		return
	sim.stop()
	get_tree().quit(0)


func _capture_one(out: String, name: String) -> Image:
	var img := await _grab()
	img.save_png(out.path_join(name))
	var ship: Dictionary = sim.world["ship"]
	print("captured %s  beta=%.9f gamma=%.4f tau=%.4f t=%.4f  %s  EV %+.2f %s %s (meter %s, eye meter %s cd/m^2)" % [name, ship["beta"], ship["gamma"], sim.world["clock"]["tau"], sim.world["clock"]["t"],
		camera.hud_line(heading), exposure.ev, exposure.mode_name(), exposure.state_name(), String.num_scientific(_meter(ship["beta"])), String.num_scientific(_meter_eye(ship["beta"]))])
	return img


const AUDIT_V := 6.5 # tools/bright_star_audit.gd COUNT_V; tools/ stays out of the export


## M1.5b AC11 render gate: at rest, six 90 deg cube faces cover the sky once with the HUD
## hidden. Beside each face, <face>.audit.json lists every V < 6.5 catalogue star the camera
## projects into it (predicted pixel, origin top-left), the contract tools/bright_star_audit.gd reads.
func _capture_bright_audit(out: String) -> void:
	# V comes from each star's illuminance at Sol: refuse anywhere but at rest at Sol
	var off := Vector3(starfield.ship[0], starfield.ship[1], starfield.ship[2]).length()
	if sim.world["ship"]["beta"] > 0.0 or off > 1e-6:
		push_error("bright-audit: needs the ship at rest at Sol (beta %s, %s ly out)" % [sim.world["ship"]["beta"], off])
		return
	DirAccess.make_dir_recursive_absolute(out)
	var faces := {"forward": [0.0, 0.0], "starboard": [-PI / 2, 0.0], "astern": [PI, 0.0], "port": [PI / 2, 0.0], "up": [0.0, PI / 2], "down": [0.0, -PI / 2]}
	hud.visible = false
	camera.fov = 90.0
	_configure_pixel()
	for face: String in faces:
		camera.look(faces[face][0], faces[face][1], 0.0)
		_apply_state()
		var img := await _grab()
		img.save_png(out.path_join(face + ".png"))
		var scale := Vector2(img.get_size()) / get_viewport().get_visible_rect().size
		var stars := []
		for k in starfield.count:
			var v := Relativity.v_from_illuminance(starfield.custom[4 * k + 1])
			if v >= AUDIT_V:
				continue
			var n := Vector3(starfield.pos[3 * k] - starfield.ship[0], starfield.pos[3 * k + 1] - starfield.ship[1], starfield.pos[3 * k + 2] - starfield.ship[2]).normalized()
			var p := camera.global_position + n * 10.0
			if camera.is_position_behind(p):
				continue
			var px := camera.unproject_position(p) * scale
			if px.x < 0.0 or px.y < 0.0 or px.x > img.get_width() or px.y > img.get_height():
				continue
			var id := starfield.ids[k] if k < starfield.ids.size() else "row %d" % k
			stars.append({"id": id, "x": px.x, "y": px.y, "v": v})
		var f := FileAccess.open(out.path_join(face + ".audit.json"), FileAccess.WRITE)
		f.store_string(JSON.stringify({"face": face, "fov": camera.fov, "stars": stars}))
		f.close()
		print("bright-audit frame %s: %d predicted V < %.1f stars" % [face, stars.size(), AUDIT_V])
	camera.fov = 70.0
	_configure_pixel()
	camera.look(0.0, 0.0, 0.0)
	hud.visible = true
	_apply_state()


## M1.5a exposure honesty (corrected F5): beside the default (eye) starboard
## view, the camera-metered view auto-exposed and at the EV fixed at the rest
## value. At 0.99c the auto meter brightens the exposure for the redshifted
## sideways sky; the fixed pair shows the darkening as physics.
func _capture_exposure_pair(out: String, target: float, tag := "") -> Array:
	tag = tag if tag != "" else "sky_b%s_starboard" % str(target).replace(".", "")
	var eye := (await _grab())
	exposure.mode = Exposure.Mode.CAMERA
	_apply_state()
	var auto := await _capture_one(out, tag + "_camera_auto.png")
	_fix_exposure(true)
	_apply_state()
	var fixed := await _capture_one(out, tag + "_camera_fixed.png")
	_fix_exposure(false)
	exposure.mode = Exposure.Mode.EYE
	_apply_state()
	return [eye, auto, fixed]


## M1.8 (R-e): the forward CMB disc at gamma 275 and at the cap (707), on a
## real journey (D-11: boost in minutes, then cruise), so the ship stays near
## Sol. Forward and starboard, each as eye / camera auto / camera fixed at the
## rest EV; plus a 4 deg zoom on the disc (eye) and cmb_sheet.png.
func _capture_cmb(out: String) -> bool:
	var tiles := []
	var params: Dictionary = sim.world["params"]
	for g: float in [275.0, 707.0]:
		if not _cruise_at(g, params):
			return false
		var tag := "sky_g%d" % int(g)
		for view in [["forward", VIEW_YAW["forward"]], ["starboard", VIEW_YAW["starboard"]]]:
			camera.look(view[1], 0.0, 0.0)
			_apply_state()
			var img := await _capture_one(out, "%s_%s.png" % [tag, view[0]])
			var trio := await _capture_exposure_pair(out, 0.0, "%s_%s" % [tag, view[0]])
			trio[0] = img
			tiles.append_array(trio)
		camera.look(0.0, 0.0, 0.0)
		camera.fov = 4.0
		_configure_pixel()
		_apply_state()
		await _capture_one(out, tag + "_forward_zoom.png")
		camera.fov = 70.0
		_configure_pixel()
	_save_sheet(tiles, 3, out.path_join("cmb_sheet.png"))
	# fix/cmb-ring: gamma 40-60 through a 20 deg lens, where NaN profile texels drew a white ring
	var ring := []
	camera.look(0.0, 0.0, 0.0)
	camera.fov = 20.0
	_configure_pixel()
	for g: float in [40.0, 50.0, 60.0]:
		if not _cruise_at(g, params):
			return false
		_apply_state()
		ring.append(await _capture_one(out, "sky_g%d_forward_20deg.png" % int(g)))
	camera.fov = 70.0
	_configure_pixel()
	_save_sheet(ring, 3, out.path_join("cmb_ring_sheet.png"))
	return true


## A fresh diag game, a journey planned and committed at gamma g (clamped to
## the sim's cap), stepped through the boost until it cruises.
func _cruise_at(g: float, params: Dictionary) -> bool:
	var phi := minf(log(g + sqrt(g * g - 1.0)), params["cruise_phi_max"])
	var target := {"index": 0, "id": "cmb-capture", "pos": {"x": HEADING.x * 1000.0, "y": HEADING.y * 1000.0, "z": HEADING.z * 1000.0}}
	if not sim.new_game(SEED, "sol", true) or not sim.send([{"k": "plan", "target": target, "cruise_phi": phi}], 0.0) \
			or not sim.send([{"k": "commit", "plan_id": int(sim.world["journey"]["plan_id"])}], 0.0):
		push_error("capture: CMB journey refused (%s %s)" % [sim.last_refused, sim.last_error])
		return false
	while sim.world["ship"]["phase"] != "cruising":
		if not sim.send([], 1e-6):
			return false
	return true


func _save_sheet(tiles: Array, cols: int, path: String) -> void:
	var w: int = tiles[0].get_width() / 2
	var h: int = tiles[0].get_height() / 2
	var rows := int(ceil(tiles.size() / float(cols)))
	var sheet := Image.create(w * cols, h * rows, false, Image.FORMAT_RGBA8)
	for i in tiles.size():
		var t: Image = tiles[i].duplicate()
		t.convert(Image.FORMAT_RGBA8)
		t.resize(w, h, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(t, Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
	sheet.save_png(path)


## Render single synthetic stars and check the GPU puts them where the CPU
## reference (Relativity.aberrate + camera projection) says they should be.
func _run_golden() -> void:
	if _user_args().get("golden", "") == "gr": # M3.5 only (development; make golden runs everything)
		var f: int = await load("res://tools/gr_golden.gd").new().run(self)
		print("golden: %d failures" % f)
		get_tree().quit(1 if f > 0 else 0)
		return
	starfield.set_custom_stars([])
	starfield.build()
	starfield.set_exposure(GOLDEN_PEAK)
	camera.look(0.0, 0.0, 0.0)
	var cases := [
		{"label": "at rest, 20 deg starboard", "theta": 20.0, "beta": 0.0},
		{"label": "90 deg starboard at 0.9c -> 25.84 deg", "theta": 90.0, "beta": 0.9},
		{"label": "60 deg starboard at 0.9c -> 15.09 deg", "theta": 60.0, "beta": 0.9},
		{"label": "120 deg starboard at 0.99c", "theta": 120.0, "beta": 0.99},
		{"label": "150 deg starboard at 0.999c", "theta": 150.0, "beta": 0.999},
		{"label": "behind camera at rest must not render", "theta": 180.0, "beta": 0.0, "hidden": true},
		{"label": "astern at 0.5c stays astern, not drawn", "theta": 170.0, "beta": 0.5, "hidden": true},
		{"label": "looking astern at 0.99c: K star 178.5 deg is redshifted to ~330 K, invisible", "theta": 178.5, "beta": 0.99, "hidden": true, "yaw": PI, "t": 4500.0},
		{"label": "looking astern at 0.99c: 50,000 K star at 178.5 deg is dim red", "theta": 178.5, "beta": 0.99, "yaw": PI, "t": 50000.0},
		# the loading jump (ui/loading_jump.gd): beta, gamma from the rapidity mirror at its 50% and 100% speeds
		{"label": "loading jump 50%: 150 deg starboard at 0.9955c", "theta": 150.0, "phi": 0.5 * LoadingJump.phi_max()},
		{"label": "loading jump 100%: 90 deg at 0.99999c -> 0.256 deg", "theta": 90.0, "phi": LoadingJump.phi_max()},
	]
	var failures := 0
	for c in cases:
		var th := deg_to_rad(c["theta"])
		var n := Vector3(sin(th), 0.0, -cos(th)) # galaxy frame, starboard = +X
		camera.look(c.get("yaw", 0.0), 0.0, 0.0)
		starfield.set_custom_stars([{"name": "test", "pos": n * 1000.0, "t": c.get("t", 5700.0), "flux": 1.0}])
		starfield.set_ship_position(0.0, 0.0, 0.0)
		var b: float = c["beta"] if c.has("beta") else Relativity.beta_of_rapidity(c["phi"])
		starfield.set_velocity(HEADING, b, Relativity.gamma_of(b) if c.has("beta") else Relativity.gamma_of_rapidity(c["phi"]))
		var img := await _grab()
		if c.get("hidden", false):
			var peak := _peak(img)
			var hidden_ok := peak < 0.01
			if not hidden_ok: failures += 1
			print("%s  %-40s peak luminance %.4f (must be ~0)" % ["ok  " if hidden_ok else "FAIL", c["label"], peak])
			continue
		var expected_dir := Relativity.aberrate(n, HEADING, b)
		var expected := camera.unproject_position(expected_dir * 100.0)
		var got := _centroid(img)
		var err := got.distance_to(expected)
		var ok := err < 0.75
		if not ok: failures += 1
		print("%s  %-40s expected (%.2f, %.2f)  rendered (%.2f, %.2f)  error %.3f px  apparent angle %.3f deg" % [
			"ok  " if ok else "FAIL", c["label"], expected.x, expected.y, got.x, got.y, err,
			rad_to_deg(acos(expected_dir.dot(HEADING)))])
	failures += await _golden_offaxis()
	failures += await _golden_standoff(1000.0, 300.0)
	failures += await _golden_standoff(0.3, 0.2)
	failures += await _golden_cull()
	starfield.set_custom_stars([])
	starfield.set_ship_position(0.0, 0.0, 0.0)
	failures += await _golden_background_marker()
	failures += await _golden_background_colour()
	failures += await _golden_background_tint()
	failures += await _golden_hot_white_dwarf()
	# loaded by path: tools/ is excluded from exports, so main.gd must not name the class
	failures += await load("res://tools/exposure_golden.gd").new().run(self)
	failures += await load("res://tools/cmb_golden.gd").new().run(self)
	failures += await load("res://tools/interior_golden.gd").new().run(self) # M4.2: G-M4-1..4
	failures += await load("res://tools/ism_golden.gd").new().run(self) # R1-ISM-DUST: G-ISM-1..3
	failures += await load("res://tools/m5_golden.gd").new().run(self)
	failures += await load("res://tools/star_surface_golden.gd").new().run(self) # R2-STAR-SURFACES: G-SS-1..5
	failures += await load("res://tools/gr_golden.gd").new().run(self) # M3.5: GR1-GR9
	failures += await load("res://tools/m4_ship_golden.gd").new().run(self) # M4.6gR3: G-M4-S2..S4
	failures += await load("res://tools/earth_link_golden.gd").new().run(self) # R3-EARTH-LINK: G-EL-1
	print("golden: %d failures" % failures)
	get_tree().quit(1 if failures > 0 else 0)


## AC5 (stars, M1.6b): 12 star directions x 4 speeds x 3 camera orientations
## (one rolled, two off-axis), velocity along (1,1,-1)/sqrt3. Each star is
## placed so it APPEARS on a 4 x 3 grid of the view (deaberrated from the
## grid point), rendered alone, and its GPU centroid must land within 0.75 px
## of the CPU reference: Relativity.aberrate, then the camera's float64
## pinhole projection (FreeLookCamera.project, from the same yaw/pitch/roll
## the GPU view matrix comes from). The rest temperature is set so the star is
## seen at 5700 K and its flux so it renders at unit brightness at every
## speed (positions only; colour and beaming are AC6 and the physics tests).
func _golden_offaxis() -> int:
	var size := get_viewport().get_visible_rect().size
	var failures := 0
	var worst := 0.0
	var count := 0
	for view in GOLDEN_VIEWS:
		var yaw: float = atan2(-OFF_AXIS.x, -OFF_AXIS.z) if view[1] == null else deg_to_rad(view[1])
		var pitch: float = asin(OFF_AXIS.y) if view[2] == null else deg_to_rad(view[2])
		camera.look(yaw, pitch, deg_to_rad(view[3]))
		for b: float in [0.0, 0.5, 0.9, 0.99]:
			for ay: float in [-20.0, 0.0, 20.0]:
				for ax: float in [-36.0, -12.0, 12.0, 36.0]:
					var aim := camera.to_world(Vector3(tan(deg_to_rad(ax)), tan(deg_to_rad(ay)), -1.0).normalized())
					var n := Relativity.deaberrate(aim, OFF_AXIS, b)
					var d := Relativity.doppler(n, OFF_AXIS, b)
					var t := 5700.0 / d
					starfield.set_custom_stars([{"name": "test", "pos": n * 1000.0, "t": t, "flux": 1.0 / Relativity.point_flux_ratio(t, d)}])
					starfield.set_ship_position(0.0, 0.0, 0.0)
					starfield.set_velocity(OFF_AXIS, b, Relativity.gamma_of(b))
					var img := await _grab()
					var expected := camera.project(Relativity.aberrate(n, OFF_AXIS, b), size)
					var got := _centroid(img)
					var err := got.distance_to(expected)
					worst = maxf(worst, err)
					count += 1
					var ok := err < 0.75
					if not ok: failures += 1
					print("%s  off-axis %-28s beta %.2f aim (%+3.0f, %+3.0f) deg  D %7.4f  expected (%.2f, %.2f)  rendered (%.2f, %.2f)  error %.3f px" % [
						"ok  " if ok else "FAIL", view[0], b, ax, ay, d, expected.x, expected.y, got.x, got.y, err])
	print("off-axis golden: %d cases (12 directions x 4 speeds x %d orientations), worst error %.3f px (limit 0.75), %d failures" % [count, GOLDEN_VIEWS.size(), worst, failures])
	return failures


## M1.3 rebasing on the GPU: alpha Cen A (SIMBAD l 315.734, b -0.680, 4.37 ly)
## from the 1,000 AU stand-off (300 AU off the Sol line), in both rebase modes,
## at rest and 0.9c. The centroid must land within 0.75 px of the float64 CPU
## direction (Starfield.direction_to, aberrated) through the camera projection;
## the camera looks 8 deg to the side of the star so it is off the centre.
## At 1,000 AU this checks the projection, not the hi/lo pair (float32 from Sol
## is only ~1e-3 px off there), so a second geometry at ~0.36 AU makes the shader's
## lo terms matter: there float32 positions from Sol alone land >= 1.5 px off (2x the tolerance)
## (computed here per case and required, so the case keeps its power), and the
## GPU must still be within 0.75 px.
func _golden_standoff(along_au: float, side_au: float) -> int:
	var size := get_viewport().get_visible_rect().size
	var l := deg_to_rad(315.734)
	var b_gal := deg_to_rad(-0.680)
	var g := [4.37 * cos(b_gal) * cos(l), 4.37 * cos(b_gal) * sin(l), 4.37 * sin(b_gal)]
	var star := SkyFrame.to_world64(g)
	var au := 1.0 / 63241.07708426628
	var u := [star[0] / 4.37, star[1] / 4.37, star[2] / 4.37]
	var sn := sqrt(u[2] * u[2] + u[0] * u[0])
	# D-28: the side offset and the 8 deg look-aside are the exact mirror (world x -> -x) of the
	# pre-D-28 geometry, so every float32 rounding (and the case's power) is unchanged
	var ship := [star[0] - u[0] * along_au * au - u[2] / sn * side_au * au, star[1] - u[1] * along_au * au, star[2] - u[2] * along_au * au + u[0] / sn * side_au * au]
	var r2 := 0.0
	for a in 3:
		r2 += (star[a] - ship[a]) ** 2
	var failures := 0
	for mode in [Starfield.Rebase.GPU, Starfield.Rebase.CPU]:
		for b: float in [0.0, 0.9]:
			starfield.set_rebase_mode(mode)
			starfield.set_custom_stars([{"pos": star, "t": 5790.0, "flux": 1.0}])
			starfield.set_ship_position(ship[0], ship[1], ship[2])
			var d64 := starfield.direction_to(0)
			var n := Vector3(d64[0], d64[1], d64[2])
			var d := Relativity.doppler(n, HEADING, b)
			# unit brightness at the ship: undo |p|^2 / r^2 and the beaming
			var p2: float = star[0] * star[0] + star[1] * star[1] + star[2] * star[2]
			starfield.set_custom_stars([{"pos": star, "t": 5790.0, "flux": maxf(r2, 1e-6) / p2 / Relativity.point_flux_ratio(5790.0, d)}])
			starfield.set_ship_position(ship[0], ship[1], ship[2])
			starfield.set_velocity(HEADING, b, Relativity.gamma_of(b))
			var app := Relativity.aberrate(n, HEADING, b)
			camera.look(atan2(-app.x, -app.z) - deg_to_rad(8.0), asin(app.y), 0.0)
			var img := await _grab()
			var expected := camera.project(app, size)
			var got := _centroid(img)
			var err := got.distance_to(expected)
			# the same frame with float32 positions from Sol and no lo terms (what a shader dropping lo computes)
			var naive := Vector3(Starfield.f32(Starfield.f32(star[0]) - Starfield.f32(ship[0])), Starfield.f32(Starfield.f32(star[1]) - Starfield.f32(ship[1])), Starfield.f32(Starfield.f32(star[2]) - Starfield.f32(ship[2])))
			var naive_err := camera.project(Relativity.aberrate(naive.normalized(), HEADING, b), size).distance_to(expected)
			var ok := err < 0.75 and (along_au > 100.0 or naive_err >= 1.5)
			if not ok: failures += 1
			print("%s  stand-off alpha Cen A %s beta %.1f (%.1f AU, origin %.4f ly from ship)  expected (%.2f, %.2f)  rendered (%.2f, %.2f)  error %.3f px  (float32 from Sol, no lo: %.2f px off)" % [
				"ok  " if ok else "FAIL", Starfield.Rebase.keys()[mode], b, sqrt(r2) / au, Starfield._dist(starfield.origin, starfield.ship), expected.x, expected.y, got.x, got.y, err, naive_err])
	starfield.set_rebase_mode(Starfield.Rebase.GPU)
	starfield.set_velocity(HEADING, 0.0, 1.0)
	return failures


## M1.3 faint-star cull: with the production tonemapper (AgX + glow) a star
## whose linear splat peak is 2x the shader's cull_peak, drawn with the cull
## off, must still render as pure black (every 8-bit channel 0), so culling
## below cull_peak loses nothing on screen.
func _golden_cull() -> int:
	var cull: float = Starfield.CULL_PEAK
	starfield.material.set_shader_parameter("cull_peak", 0.0)
	camera.look(0.0, 0.0, 0.0)
	starfield.set_velocity(HEADING, 0.0, 1.0)
	starfield.set_custom_stars([{"pos": Vector3(0.1, 0.05, -1.0).normalized() * 1000.0, "t": 5700.0, "flux": 2.0 * cull / GOLDEN_PEAK}])
	starfield.set_ship_position(0.0, 0.0, 0.0)
	var img := await _grab()
	var top := 0.0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			top = maxf(top, maxf(c.r, maxf(c.g, c.b)))
	# and a star 40x brighter (peak 8e-3) must show, so the frame is live
	starfield.set_custom_stars([{"pos": Vector3(0.1, 0.05, -1.0).normalized() * 1000.0, "t": 5700.0, "flux": 80.0 * cull / GOLDEN_PEAK}])
	var live := _peak(await _grab())
	starfield.material.set_shader_parameter("cull_peak", cull)
	var ok := top * 255.0 < 0.5 and live > 0.0
	print("%s  faint-star cull: peak 2 x cull_peak (%s) renders max channel %.1f/255 (must be 0); 80 x renders %.4f (must be > 0)" % [
		"ok  " if ok else "FAIL", str(cull), top * 255.0, live])
	return 0 if ok else 1


## M1.3 (O-1): a 60 kK white dwarf dead ahead at 0.999c (D = 44.71, seen at
## 2.68 MK, beyond the old 1e6 K LUT end) with flux 1/pointFluxRatio(T, D) must
## render with the same integrated luminance as a unit star at rest (6000 K),
## within 2%, and with the CPU chromaticity of rgb(T D) within 0.01. Linear
## tonemapper, no glow; both splats sit on the same pixel.
func _golden_hot_white_dwarf() -> int:
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = false
	env.background_mode = Environment.BG_COLOR # drop the previous goldens' synthetic sky
	env.background_color = Color.BLACK
	camera.look(0.0, 0.0, 0.0)
	var n := HEADING
	var k := 0.04 # splat peak ~0.2: no channel clips
	starfield.set_custom_stars([{"pos": n * 1000.0, "t": 6000.0, "flux": k}])
	starfield.set_ship_position(0.0, 0.0, 0.0)
	starfield.set_velocity(HEADING, 0.0, 1.0)
	var ref := _window_sum(await _grab())
	var b := 0.999
	var d := Relativity.doppler(n, HEADING, b)
	var t := 60000.0
	starfield.set_custom_stars([{"pos": n * 1000.0, "t": t, "flux": k / Relativity.point_flux_ratio(t, d)}])
	starfield.set_velocity(HEADING, b, Relativity.gamma_of(b))
	var hot := _window_sum(await _grab())
	starfield.set_velocity(HEADING, 0.0, 1.0)
	var y_ref := 0.2126729 * ref.x + 0.7151522 * ref.y + 0.0721750 * ref.z
	var y_hot := 0.2126729 * hot.x + 0.7151522 * hot.y + 0.0721750 * hot.z
	var want := _xy(Blackbody.rgb_unit_luminance(t * d))
	var dxy := _xy(hot).distance_to(want)
	# the unit star integrates to ~peak 0.2 x 2 pi sigma^2 (5.1 px^2) = 1.0
	var ok := y_ref > 0.5 and absf(y_hot / y_ref - 1.0) < 0.02 and dxy < 0.01
	print("%s  hot white dwarf 60 kK at D %.2f (seen %.0f K): unit star sum %.3f, luminance / unit star %.4f (want 1 +- 0.02)  xy (%.4f, %.4f) want (%.4f, %.4f) dxy %.4f" % [
		"ok  " if ok else "FAIL", d, t * d, y_ref, y_hot / y_ref, _xy(hot).x, _xy(hot).y, want.x, want.y, dxy])
	return 0 if ok else 1


## Linear RGB summed over a 21 x 21 window at the frame centre.
func _window_sum(img: Image) -> Vector3:
	var c := Vector3.ZERO
	var cx := img.get_width() / 2
	var cy := img.get_height() / 2
	for yy in range(cy - 10, cy + 11):
		for xx in range(cx - 10, cx + 11):
			var p := img.get_pixel(xx, yy).srgb_to_linear()
			c += Vector3(p.r, p.g, p.b)
	return c


## AC5 (background): one bright texel of a synthetic panorama must land within
## 1 px of aberrate(texel-centre direction), at 4 speeds x 4 views (forward,
## starboard, astern and, since M1.6b, a pitched and rolled view).
func _golden_background_marker() -> int:
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = false
	var w := 2048
	var h := 1024
	var t_code := SkyModel.encode_t(6000.0)
	var failures := 0
	for b: float in [0.0, 0.5, 0.9, 0.99]:
		for view: Array in [[0.0, 0.0, 0.0], [-PI / 2, 0.0, 0.0], [PI, 0.0, 0.0], [deg_to_rad(-40.0), deg_to_rad(20.0), deg_to_rad(50.0)]]:
			camera.look(view[0], view[1], view[2])
			# aim 10 deg right and 6 deg up of the view centre, in the camera frame
			var aim := camera.to_world(Basis.from_euler(Vector3(deg_to_rad(6.0), deg_to_rad(-10.0), 0)) * Vector3(0, 0, -1))
			var uv := SkyModel.equirect_uv(Relativity.deaberrate(aim, HEADING, b))
			var tx := clampi(int(uv.x * w), 0, w - 1)
			var ty := clampi(int(uv.y * h), 0, h - 1)
			var n := SkyModel.equirect_dir(Vector2((tx + 0.5) / w, (ty + 0.5) / h))
			var photo := Image.create(w, h, false, Image.FORMAT_RGB8)
			photo.set_pixel(tx, ty, Color.WHITE)
			var model := Image.create(w, h, false, Image.FORMAT_RGBA8)
			model.fill(Color8(t_code, 0, 0, 255))
			var sb := SkyBackground.new()
			sb.attach(env, get_viewport().get_visible_rect().size.y, camera.fov, photo, model)
			var g := Relativity.gamma_of(b)
			sb.set_velocity(HEADING, b, g)
			var d := Relativity.doppler(n, HEADING, b)
			# a mip-averaged texel is dimmer by about (2^lod)^2; normalise so the peak lands near 1
			sb.set_exposure(4.0 * pow(maxf(d, 1.0), 2.0) / Relativity.surface_brightness_ratio(SkyModel.decode_t(t_code), d))
			var img := await _grab()
			var expected := camera.project(Relativity.aberrate(n, HEADING, b), get_viewport().get_visible_rect().size)
			var got := _centroid(img)
			var err := got.distance_to(expected)
			var ok := err < 1.0
			if not ok: failures += 1
			print("%s  background marker beta %.2f view %4.0f deg pitch %3.0f roll %3.0f  expected (%.2f, %.2f)  rendered (%.2f, %.2f)  error %.3f px" % [
				"ok  " if ok else "FAIL", b, rad_to_deg(view[0]), rad_to_deg(view[1]), rad_to_deg(view[2]), expected.x, expected.y, got.x, got.y, err])
	return failures


## AC6: a uniform Planck-coloured sky at T renders with the chromaticity of
## rgb(D T) (linear tonemapper) within 0.01, at D = 0.3, 1 and 3 (beta 0.9).
func _golden_background_colour() -> int:
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = false
	var b := 0.9
	var g := Relativity.gamma_of(b)
	var t_code := SkyModel.encode_t(5000.0)
	var t := SkyModel.decode_t(t_code)
	var rgb := Blackbody.rgb_unit_luminance(t) * 0.2
	var photo := Image.create(64, 32, false, Image.FORMAT_RGB8)
	photo.fill(Color(rgb.x, rgb.y, rgb.z).linear_to_srgb())
	var model := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	model.fill(Color8(t_code, 0, 0, 255))
	var sb := SkyBackground.new()
	sb.attach(env, get_viewport().get_visible_rect().size.y, camera.fov, photo, model)
	sb.set_velocity(HEADING, b, g)
	var failures := 0
	for d: float in [0.3, 1.0, 3.0]:
		var theta := acos((1.0 - 1.0 / (d * g)) / b) # apparent angle where dopplerApparent = d
		camera.look(-theta, 0.0, 0.0)
		var want := Blackbody.rgb_unit_luminance(t * d)
		var y_seen := 0.2 * Relativity.surface_brightness_ratio(t, d)
		sb.set_exposure(0.6 / (y_seen * maxf(want.x, maxf(want.y, want.z))))
		var img := await _grab()
		var c := Vector3.ZERO
		var cx := img.get_width() / 2
		var cy := img.get_height() / 2
		for yy in range(cy - 4, cy + 5):
			for xx in range(cx - 4, cx + 5):
				var p := img.get_pixel(xx, yy).srgb_to_linear()
				c += Vector3(p.r, p.g, p.b) / 81.0
		var err := _xy(c).distance_to(_xy(want))
		var ok := err < 0.01
		if not ok: failures += 1
		print("%s  background colour D %.1f (T %.0f K -> %.0f K)  xy rendered (%.4f, %.4f) want (%.4f, %.4f)  dxy %.4f" % [
			"ok  " if ok else "FAIL", d, t, t * d, _xy(c).x, _xy(c).y, _xy(want).x, _xy(want).y, err])
	return failures


## Tint carry: an off-locus (emission-pink) texel must render with the
## chromaticity SkyModel.radiance predicts, at D = 1 (= the photo) and D = 3.
func _golden_background_tint() -> int:
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = false
	var b := 0.9
	var g := Relativity.gamma_of(b)
	var t_code := SkyModel.encode_t(4000.0)
	var t := SkyModel.decode_t(t_code)
	var pink := Color8(200, 60, 110) # off the Planck locus, like an H II region
	var lin := Vector3(pink.srgb_to_linear().r, pink.srgb_to_linear().g, pink.srgb_to_linear().b)
	var photo := Image.create(64, 32, false, Image.FORMAT_RGB8)
	photo.fill(pink)
	var model := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	model.fill(Color8(t_code, 0, 0, 255))
	var sb := SkyBackground.new()
	sb.attach(env, get_viewport().get_visible_rect().size.y, camera.fov, photo, model)
	sb.set_velocity(HEADING, b, g)
	var failures := 0
	for d: float in [1.0, 3.0]:
		camera.look(-acos((1.0 - 1.0 / (d * g)) / b), 0.0, 0.0)
		var want := SkyModel.radiance(lin, t, d)
		sb.set_exposure(0.6 / maxf(want.x, maxf(want.y, want.z)))
		var img := await _grab()
		var c := Vector3.ZERO
		var cx := img.get_width() / 2
		var cy := img.get_height() / 2
		for yy in range(cy - 4, cy + 5):
			for xx in range(cx - 4, cx + 5):
				var p := img.get_pixel(xx, yy).srgb_to_linear()
				c += Vector3(p.r, p.g, p.b) / 81.0
		var err := _xy(c).distance_to(_xy(want))
		var ok := err < 0.01
		if not ok: failures += 1
		print("%s  background tint (off-locus texel) D %.1f  xy rendered (%.4f, %.4f) want (%.4f, %.4f)  dxy %.4f" % [
			"ok  " if ok else "FAIL", d, _xy(c).x, _xy(c).y, _xy(want).x, _xy(want).y, err])
	return failures


## CIE xy of a linear sRGB colour (IEC 61966-2-1).
func _xy(c: Vector3) -> Vector2:
	var x := 0.4124564 * c.x + 0.3575761 * c.y + 0.1804375 * c.z
	var y := 0.2126729 * c.x + 0.7151522 * c.y + 0.0721750 * c.z
	var z := 0.0193339 * c.x + 0.1191920 * c.y + 0.9503041 * c.z
	return Vector2(x, y) / (x + y + z)


func _peak(img: Image) -> float:
	var peak := 0.0
	for y in img.get_height():
		for x in img.get_width():
			peak = maxf(peak, img.get_pixel(x, y).get_luminance())
	return peak


## Intensity-weighted centroid of pixels above half the peak (sub-pixel).
func _centroid(img: Image) -> Vector2:
	var peak := _peak(img)
	var sum := Vector2.ZERO
	var wsum := 0.0
	for y in img.get_height():
		for x in img.get_width():
			var l := img.get_pixel(x, y).get_luminance()
			if l >= peak * 0.5:
				sum += Vector2(x + 0.5, y + 0.5) * l
				wsum += l
	return sum / wsum if wsum > 0.0 else Vector2(-1, -1)


## Open a separate review process; the active voyage and its clock keep running.
func _open_ship_demo_review(smoke := false) -> int:
	var launch:=PackedStringArray()
	if OS.has_feature("editor"):
		launch.append_array(PackedStringArray(["--path",ProjectSettings.globalize_path("res://")]))
	if smoke:launch.append("--headless")
	launch.append_array(PackedStringArray(["--","--ship-demo-smoke" if smoke else "--ship-demo"]))
	var pid:=OS.create_instance(launch)
	if pid<0:push_error("Could not launch ship geometry review window")
	return pid


## R2-SOUND AC13: from inside the exported .app, the cue table validates, every sound loads (from the
## staged QOA bundle when the sources are not shipped) and the bridge's loops play through the buses.
func _sound_smoke() -> void:
	var d := SoundDirector.new()
	add_child(d)
	var errs := d.setup()
	var loaded := 0
	var qoa := 0
	for id: String in d.assets:
		var s := d.stream(id)
		if s != null:
			loaded += 1
			if s.format == AudioStreamWAV.FORMAT_QOA:
				qoa += 1
	d.on_game("level_bridge")
	d.on_ui("click")
	await get_tree().create_timer(0.5).timeout
	var hum: AudioStreamPlayer = d.get_node_or_null("Loop_spire_hum")
	var ok := errs.is_empty() and loaded == d.assets.size() and hum != null and hum.playing
	print("sound-smoke: %s %d/%d sounds loaded, %d QOA%s, spire_hum %s, layout %s%s" % ["OK" if ok else "FAIL", loaded, d.assets.size(), qoa,
		" (sources)" if FileAccess.file_exists("res://" + str(d.assets.get("spire_hum", {}).get("path", ""))) else " (bundle)",
		"playing" if hum != null and hum.playing else "silent", "ok" if SoundMix.is_layout_ok().is_empty() else "wrong", "" if errs.is_empty() else "; " + "; ".join(errs)])
	get_tree().quit(0 if ok else 1)

## CPU-only packed-art smoke for the attended painted-deck review build (D-165).
func _painted_levels_smoke()->void:
	var demo:Node=load("res://demos/ship_geometry_demo.tscn").instantiate()
	demo.setup_options={"size":Vector2i(1280,720),"stars":false,"background":false,"sound":false,"sky_state":"rest","civic_art":true,"mouse_look":false,"settings_dir":"user://painted-smoke"}
	get_tree().root.add_child(demo);get_tree().current_scene=demo
	var ok:bool=demo.ready_ok and await demo.await_civic_art()
	await get_tree().physics_frame;await get_tree().physics_frame
	var result:Dictionary=preload("res://demos/painted_levels_finish.gd").install(demo) if ok else {"ok":false,"errors":["ship not ready"]}
	ok=ok and result.ok
	if ok:
		ok=result.bridge.changes.size()==141 and result.commons.changes.size()==JSON.parse_string(FileAccess.get_file_as_string("res://assets/levels/painted/commons/manifest.json")).meshes.size() and result.people.residents.size()==42 and result.people.crew.size()==2
		for p:Vector3 in [Vector3(-6.2,82.025,-7.3),Vector3(-6.2,82.025,7.3)]:ok=ok and demo.walk_bridge.is_walkable_near(p)
		for p:Vector3 in [Vector3(25,57.025,-11),Vector3(28,57.025,-19)]:ok=ok and demo.walk_lower.is_walkable_near(p)
	print("painted-levels-export-smoke: ","OK bridge=141 commons=%d painted-residents=42 unchanged-routes live-shader"%result.commons.changes.size() if ok else "FAIL "+str(result.get("errors",[])))
	get_tree().quit(0 if ok else 1)
