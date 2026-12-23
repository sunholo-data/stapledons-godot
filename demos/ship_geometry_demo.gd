extends Node
## Isolated native-material spatial review; its optional voyage is a separate normal simulation.
const Lift := preload("res://demos/ship_demo_lift.gd")
const Camera := preload("res://demos/ship_demo_camera.gd")
const Benchmark := preload("res://demos/ship_demo_benchmark.gd")
const Commons := preload("res://demos/ship_commons.gd")
const Identification := preload("res://ui/ship_star_identification.gd")
const Lighting := preload("res://demos/ship_lighting.gd")
const StarLight := preload("res://demos/ship_star_light.gd")
const SolarDeparture := preload("res://demos/solar_departure.gd")
const Attitude:=preload("res://demos/ship_attitude.gd")
const BlackHoleVisit:=preload("res://demos/black_hole_visit.gd")
const BodyInfo:=preload("res://ui/body_info.gd")
## M3.6 (R1-M3-BLACK-HOLES): the Sgr A* demo, its own sgr_a session (null = flat space, GR off).
var black_hole:RefCounted=null
var codex:Codex # the Archive codex (M4.7), built on first use; unlocks only from the sim
var _bh_accum:=0.
var tour_attitude:=Attitude.new()
var _attitude_stop:=-99
var _attitude_pending:=-99
var _attitude_mode:=""
var _tour_view_from:=Vector2.ZERO
var _tour_view_to:=Vector2.ZERO
var _tour_view_elapsed:=0.
var _tour_view_active:=false
const WALK_SPEED_MPS := ShipConsoles.WALK_SPEED_MPS # one pace for WASD and Walk to (D-243)
## D-92 (camera-forward.md §D1.5): the developer free camera's first-person turn at a departure
## (level, toward the bow) and at a stop (level, toward the body 30 deg off the bow, kinematic +X
## = glTF -X): Vector2(tilt deg, yaw rad, ShipCamera's convention).
const TOUR_VIEW_DEPARTURE := Vector2(0.,-PI*.5)
const TOUR_VIEW_STOP := Vector2(0.,-PI*2./3.)
var lighting:Dictionary={}
var star_light:=StarLight.new() # R1-SHIP-STAR-LIGHT: the real star's light on the geometry
var star_identification: Control
var benchmark := Benchmark.new()
var frame_check := FrameCheck.new()
var audit_link:=LinkButton.new()
var audit_local:=Button.new()
var setup_options := {}
## D-136: the reviewed civic treatment, enabled by normal player entry or explicit tests.
var civic_art:Dictionary={}
var civic_art_ready:=false
var civic_art_errors:Array=[]
var _civic_art_started:=false
var camera: Camera3D = Camera.new()
var sky := InteriorSky.new()
var geometry_view := SubViewport.new()
var geometry := Node3D.new()
var walk_bridge: WalkArea
var walk_lower: WalkArea
var walk: WalkArea
var avatar := CaptainAvatar.new()
var avatar_shadow:Node3D
var avatar_pos := Vector3(8,82,-4.8)
## R2-BRIDGE-STYLE S1: the level the captain is on; the lights follow it (the broad key is retired on
## the bridge, 0, where the spire keys the deck).
var active_level := 0:
	set(v):
		active_level=v
		if not lighting.is_empty():Lighting.set_level(lighting,v)
		if level_runtime!=null:level_runtime.set_active(v==1)
var label := Label.new() # retired (R1-SHIP-UI U1); never shown
var hud: Control # the status strip (ShipHud.strip)
var ship_hud: ShipHud
var dwell_on := true
var hint_dismissed := false
var confirm_button := Button.new()
## R1-SHIP-UI §C4: every irreversible decision confirms by a 1.5 s hold, or (accessibility
## setting, title Settings and Tab) by pressing twice. Neither has a deadline.
var confirm_mode := "hold"
## R1-SHIP-UI U3: the bridge consoles (demos/ship_consoles.gd); every captain decision goes
## through consoles.use(station, action).
var consoles: ShipConsoles
## R2-STAR-SURFACES D-111 A1: the helm's telescope (ui/telescope_view.gd), T at the navigation console.
var telescope: TelescopeView
## Wave 10 W10-2 / Wave 11 W11-2: GPU Kerr black-hole lensing backdrop, 3-act escape controller & arrival exoplanet globe.
var arrival_kerr_backdrop: ArrivalKerrBackdrop
var escape_controller: ErgosphereEscapeController = null
var _escape_startup_frames := 0
var exoplanet_arrival_view: ExoplanetArrivalView
## Wave 15 Slice F: Interactive fine-detail 3D close-up inspector for nearby planets, exoplanets, stars & Kerr black holes.
var body_closeup_inspector: BodyCloseUpInspector = null
var _body_closeup_layer: CanvasLayer = null
var _telescope_layer: CanvasLayer
var _telescope_opened_nav_window := false
var _loading_banner: PanelContainer = null
var _loading_label: Label = null
var _loading_bar: ProgressBar = null
var last_loading_message := ""
## Tests: Esc's last resort (main menu or quit) can be switched off.
var escape_exits := true
## R2-CAMERA D7: mouse look is the developer free camera's only (F8 / --free-camera, command-line
## launches); players never have it, and the pointer is never captured for them.
var mouse_look_enabled := true
## R2-CAMERA D0: the one owner of the player camera's pose (demos/camera_director.gd).
var director: CameraDirector
## The developer free camera (F8 / --free-camera): today's look, dolly and presets, dev launches only.
var free_camera := false
## R2-CAMERA: the captain's facing, separate from the camera (consoles' reach-and-facing reads it).
var captain_yaw := .47
## D2: while a move key is held across a view change, the walk keeps its world direction.
var _walk_hold_yaw := NAN
var _walking := false # a move key or the stick is held this frame (the facing rule)
var camera_motion := "full"
var fade_rect := ColorRect.new()
## D1: at Z3 (Whole level) the captain is marked with a small ring in the accent colour.
var captain_ring := MeshInstance3D.new()
var _mouse := Vector2(-1, -1)
var _aim_t := 0.0
var _dwell_pose := Transform3D()
var _dwell_still := 0.0
var _dwell_done := false
var auto := true
var ready_ok := false
var caption := ""
var camera_mode := "player"
var _rects: Array[TextureRect] = []
var _walk_nodes: Array[Node3D] = []
var lift: Node3D = null
var guides := MeshInstance3D.new()
var manifest: Dictionary = {}
var monitors: Array[BridgeMonitor] = [] ## R3-COMMS-V2 CV6: the ambient bridge monitors
var sky_states: Dictionary = {}
var sky_world: Dictionary = {}
var sky_state := "rest"
var sky_only := false
var controls: Control # the Tab panel (ShipHud.tab_panel)
var commons: Dictionary = {}
var level_runtime: ShipLevelRuntime
const BRIGHTNESS_STOPS := [-24,-16,-8,0,1,2,4,6]
var brightness_stops := 2
var view_button := Button.new()
var motion_button := Button.new()
var crossing_review: CrossingReview ## R2-INTERLUDE I3: the crossing review (replaces the D-41 interlude card)
var archive_narration := ArchiveNarration.new() ## R2-INTERLUDE I4: the Archive's telling of the crossing (live AI only)
var archive_voice: AudioStreamPlayer ## I4: the telling's voice, played once per crossing
var wait_hint := Label.new() ## dev.31: one centred line while the game waits on the player (the review, the arrival card)
var _voice_played := ""
var journey_sim: SimBridge
var _navigation_orders_pending := false
var journey_map: GalaxyMap
## R1-ARCHIVE-VOICE: the AI wiring for this voyage (AiSession: settings, relay, service), made only
## for a game launched from the title screen (or a test asking for it with setup_options["ai"]), so
## captures, goldens and benchmarks never see it. Live only by the captain's tick with a key (D-8).
var ai_session: AiSession = null
var navigation_window: Window
var live_journey := false
## Free navigation: where the committed leg left from and the last stop reached (HUD names).
var leg_from := "Earth"
var last_stop := "Earth"
var journey_auto_tick := true
var strategy_pace_mult := 1.0 # Wave 5: 1x / 4x strategy sim tick pacing multiplier
var _strategy_paused := false
var _journey_accum := 0.
var _in_live_tick_loop := false
var solar_tour: RefCounted
## Launched from the title screen (main.gd): Esc and the HUD's menu button return
## there. Every command-line launch keeps Esc = quit.
var menu_return := false
var settings_dir := "user://" # where the title screen keeps settings.cfg (tests redirect it)
var menu_button := Button.new()
var ai_keys_button := Button.new() ## AI.9: the live AI keys panel, beside Main menu (Mark 2026-10-30: "in game I can't find it")
var ai_keys_panel: PanelContainer = null ## the panel when no AiSession runs yet (the voyage's session has its own)
var _local_trace := OS.get_cmdline_user_args().has("--voyage-trace")
signal navigation_input_started(event: InputEvent, window: Window)
func _ready() -> void:
	if _local_trace: frame_check.upload_enabled = false # B also stays local during private reviews.
	add_child(frame_check)
	frame_check.status_changed.connect(note)
	setup(setup_options)
	if ready_ok and _local_trace:
		add_child(preload("res://demos/voyage_trace.gd").new())
	if OS.get_cmdline_user_args().has("--ship-demo-smoke"):_export_smoke.call_deferred()
	if OS.get_cmdline_user_args().has("--civic-playtest-smoke"):_civic_playtest_smoke.call_deferred()
	if OS.get_cmdline_user_args().has("--ship-identification-smoke"):_identification_smoke.call_deferred()
	if OS.get_cmdline_user_args().has("--solar-departure-smoke"):_solar_departure_smoke.call_deferred()
	if ready_ok and setup_options.get("scenario",scenario_arg(OS.get_cmdline_user_args()))==BlackHoleVisit.SCENARIO:start_black_hole.call_deferred()
## make run-bh: --scenario=sgr_a starts the Sgr A* demo aboard (the only scenario this launch takes).
static func scenario_arg(args:PackedStringArray)->String:
	for a in args:
		if a.begins_with("--scenario="):return a.trim_prefix("--scenario=")
	return ""
## R2-DECK-LAYOUT: setup option "asset_dir" loads another deck (the evaluator's pinned baseline,
## review captures); any file it lacks comes from the shipped assets.
var asset_dir := ""
func asset(file: String) -> String:
	if asset_dir!="" and FileAccess.file_exists(asset_dir.path_join(file)):return asset_dir.path_join(file)
	var source := "res://assets/ship_demo/"+file
	return source if FileAccess.file_exists(source) else "res://ship_demo_bundle/"+file+".bin"
func setup(opts := {}) -> bool:
	if ready_ok:return true
	setup_options=opts.duplicate(true)
	menu_return=opts.get("from_menu",false);asset_dir=str(opts.get("asset_dir",""))
	settings_dir=opts.get("settings_dir",settings_dir)
	manifest=JSON.parse_string(FileAccess.get_file_as_string(asset("manifest.json")))
	StapledonTheme.install(get_window()) # R2-BRIDGE-STYLE ST4: the HUD theme on every panel
	var px: Vector2i=opts.get("size",get_window().size)
	var visual := AreaBundle.load_glb(asset("ship.glb"))
	if visual==null:push_error("ship demo missing GLB");return false
	geometry_view.size=px;geometry_view.own_world_3d=true;geometry_view.transparent_bg=true
	geometry_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(geometry_view);geometry_view.add_child(geometry);geometry.add_child(visual)
	_collision(visual)
	_install_props()
	_install_monitor_frames()
	_style_bridge(visual)
	geometry_view.add_child(camera);camera.current=true
	CameraDirector.ensure_actions();director=CameraDirector.new(self)
	if props_visual!=null: # R2-BRIDGE-STYLE S5: the bridge dressed for its views (fronds as painted cards, below-rail silhouettes, foreground)
		dressing=ShipDressing.new();geometry.add_child(dressing)
		dressing.build(manifest,director.data.get("levels",{}).get("bridge",{}),props_visual)
	camera_motion=str(opts.get("camera_motion","full"));director.set_motion(camera_motion)
	lighting=Lighting.install(geometry);star_light.install(lighting)
	Lighting.set_mast(lighting,(manifest.get("style",{}).get("spire_nodes",[]) as Array).map(func(n:String)->Node:return visual.find_child(n,true,false)).filter(func(n:Node)->bool:return n is GeometryInstance3D))
	Lighting.set_level(lighting,active_level)
	set_lighting(opts.get("lighting","moody"))
	for file in ["walk_bridge.glb","walk_lower.glb"]:
		var n:=AreaBundle.load_glb(asset(file));_walk_nodes.append(n)
	walk_bridge=WalkArea.from_scene(_walk_nodes[0],.35);walk_lower=WalkArea.from_scene(_walk_nodes[1],.35);walk=walk_bridge
	if opts.get("commons",true):
		commons=Commons.install(self)
		if commons.is_empty():return false
		if opts.get("level_greybox",true):
			level_runtime=ShipLevelRuntime.install(self,str(director.levels.commons.manifest.layout_asset))
			if level_runtime==null:return false
			Lighting.install_level(lighting,1,level_runtime.layout,geometry)
	geometry.add_child(avatar);avatar.load_dir("res://assets/characters/captain");avatar.load_anim("res://assets/characters/captain");avatar.effect="echo";captain_anim.use_gait(avatar.anim.get("clips",{}).get("walk",{}));avatar.position=avatar_pos
	avatar_shadow=avatar.install_grounded_shadow();avatar_shadow.reparent(geometry)
	var ring_mesh:=TorusMesh.new();ring_mesh.inner_radius=.55;ring_mesh.outer_radius=.7;ring_mesh.rings=48;ring_mesh.ring_segments=6
	var ring_mat:=StandardMaterial3D.new();ring_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;ring_mat.albedo_color=Color(1.,.78,.32)
	captain_ring.mesh=ring_mesh;captain_ring.material_override=ring_mat;captain_ring.scale=Vector3(1,.15,1);captain_ring.visible=false;geometry.add_child(captain_ring)
	sky.setup({"position_m":[8,4.8,83.7],"forward":[1,0,0],"up":[0,0,1]},78.,px,opts)
	add_child(sky)
	arrival_kerr_backdrop=ArrivalKerrBackdrop.new();arrival_kerr_backdrop.attach_sky(sky);sky.add_child(arrival_kerr_backdrop)
	exoplanet_arrival_view=ExoplanetArrivalView.new();sky.add_child(exoplanet_arrival_view)
	sky.system_view.set_meta("exoplanet_arrival_view",exoplanet_arrival_view)
	_draw_layer(sky.get_texture(),-40);_draw_layer(geometry_view.get_texture(),-20)
	var fade_canvas:=CanvasLayer.new();fade_canvas.layer=-10;add_child(fade_canvas) # R2-CAMERA D6: reduced-motion cut fade
	fade_rect.color=Color(0,0,0,0);fade_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);fade_canvas.add_child(fade_rect)
	lift=Lift.new();geometry.add_child(lift);lift.setup(self)
	_mark_occluders(visual)
	_guides();_hud();get_viewport().size_changed.connect(_resize)
	_reset_captain()
	if dev_controls() and (opts.get("free_camera",false) or OS.get_cmdline_user_args().has("--free-camera")):set_free_camera(true)
	else:director.advance(0.)
	var review_path:=asset("sky_review.json")
	if FileAccess.file_exists(review_path):sky_states=JSON.parse_string(FileAccess.get_file_as_string(review_path)).get("states",{})
	if not set_sky_state(opts.get("sky_state","cruise")):
		push_error("ship demo missing simulation sky review states");return false
	ready_ok=true
	if opts.get("sound",true):add_child(ShipSound.new().attach(self)) # R2-SOUND S1: self-contained (audio/ship_sound.gd)
	mouse_look_enabled=opts.get("mouse_look",true)
	get_window().focus_exited.connect(func()->void:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE)
	set_brightness_trial(opts.get("brightness_stops",2))
	set_auto_view(opts.get("auto_view",false))
	confirm_mode=opts.get("confirm_mode","hold") if opts.get("confirm_mode","hold") in GameSettings.CONFIRM_MODES else "hold"
	confirm_button.text="Confirm decisions: "+("press twice" if confirm_mode=="twice" else "hold")
	consoles.set_confirm_mode(confirm_mode)
	set_camera_motion(camera_motion)
	if menu_return:
		consoles.set_glow(true);ship_hud.show_hint(ShipConsoles.HINT)
	var identify_canvas := CanvasLayer.new();identify_canvas.layer = 11;add_child(identify_canvas)
	var interlude_canvas := CanvasLayer.new();interlude_canvas.layer = 12;add_child(interlude_canvas)
	_interlude_canvas = interlude_canvas
	crossing_review = CrossingReview.new();crossing_review.visible = false;interlude_canvas.add_child(crossing_review)
	crossing_review.narration = archive_narration
	archive_voice = AudioStreamPlayer.new();archive_voice.name = "ArchiveVoice";archive_voice.bus = &"Voice";add_child(archive_voice) # R2-SOUND: voices duck the ship (§D2)
	wait_hint.name = "WaitHint";wait_hint.visible = false;wait_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wait_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE;wait_hint.add_theme_font_size_override("font_size", 15)
	wait_hint.theme_type_variation = "HUDOverlay";interlude_canvas.add_child(wait_hint) # R2-BRIDGE-STYLE ST4: text over the world
	crossing_review.brake_pressed.connect(func()->void:continue_interlude())
	crossing_review.open_crew.connect(_review_open_crew)
	crossing_review.intents.connect(func(list:Array)->void:if journey_sim!=null:journey_sim.queue(list))
	star_identification = Identification.new();identify_canvas.add_child(star_identification)
	star_identification.setup(self);star_identification.open_map.connect(open_identified_star)
	star_identification.open_telescope.connect(open_telescope_reference)
	var run_escape := _should_run_ergosphere_escape(opts)
	if run_escape and (bool(opts.get("live_start",false)) or bool(opts.get("prologue",false))):
		start_ergosphere_escape()
	elif opts.get("live_start",false):
		sky_state="live";open_navigation();close_navigation()
		if journey_map==null:sky_state="rest"
	print("ship-demo-ready: OK")
	if opts.get("civic_art",false) and not commons.is_empty():_install_civic_art.call_deferred()
	return true

func _install_civic_art()->void:
	if _civic_art_started:return
	_civic_art_started=true
	# Static level collisions must reach the physics server before resident floor checks.
	await get_tree().physics_frame
	await get_tree().physics_frame
	var path:=str(setup_options.get("civic_art_config","res://assets/levels/commons/civic/placements.json"))
	if not setup_options.has("civic_art_config") and not FileAccess.file_exists(path):path="res://art/commons-grown-pilot/placements.json"
	civic_art=load("res://demos/commons_civic_pilot.gd").install_world(self,path)
	civic_art_ready=bool(civic_art.ok)
	if not civic_art_ready:
		civic_art_errors.assign(civic_art.errors)
		push_error("Commons civic art failed: "+str(civic_art_errors))
	else:print("commons-civic-playtest: ready, reviewed art and live activity installed")

func await_civic_art()->bool:
	if not setup_options.get("civic_art",false):return true
	for frame in 180:
		if civic_art_ready or not civic_art_errors.is_empty():break
		await get_tree().physics_frame
	return civic_art_ready
func _draw_layer(texture: Texture2D, layer: int) -> void:
	var canvas:=CanvasLayer.new();canvas.layer=layer;add_child(canvas)
	var rect:=TextureRect.new();rect.texture=texture;rect.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	canvas.add_child(rect);_rects.append(rect)
func _resize() -> void:
	var px:=get_window().size
	geometry_view.size=px;_sync_observer()
	for rect in _rects:rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
## R1-SHIP-UI (D-56): the HUD informs (ui/ship_hud.gd); display controls stay instant in
## the Tab panel; developer controls only on command-line launches (menu_return false).
func _hud() -> void:
	var canvas:=CanvasLayer.new();canvas.layer=10;add_child(canvas)
	ship_hud=ShipHud.new();canvas.add_child(ship_hud);ship_hud.setup(not menu_return)
	hud=ship_hud.strip
	ship_hud.view_tag_pressed.connect(toggle_auto_view)
	ship_hud.walk_to_requested.connect(walk_to)
	ship_hud.hint_dismissed.connect(func()->void:hint_dismissed=true)
	controls=ship_hud.tab_panel
	menu_button.text="Main menu [Esc]";menu_button.visible=menu_return;menu_button.focus_mode=Control.FOCUS_NONE
	menu_button.add_theme_font_size_override("font_size",12)
	menu_button.pressed.connect(return_to_menu);ship_hud.corner.add_child(menu_button)
	ai_keys_button.name="AiKeys";ai_keys_button.text="AI keys";ai_keys_button.visible=menu_return;ai_keys_button.focus_mode=Control.FOCUS_NONE
	ai_keys_button.add_theme_font_size_override("font_size",12)
	ai_keys_button.pressed.connect(open_ai_keys);ship_hud.corner.add_child(ai_keys_button)
	var display:=ship_hud.display_box
	view_button.pressed.connect(toggle_auto_view);display.add_child(view_button)
	var brightness_row:=GridContainer.new();brightness_row.columns=4;display.add_child(brightness_row)
	for stops in BRIGHTNESS_STOPS:
		var button:=Button.new();button.text="Reference sky" if stops==0 else ("Dim %d stops"%(-stops) if stops<0 else "%d× brighter"%int(pow(2.,stops)))
		button.pressed.connect(set_brightness_trial.bind(stops));brightness_row.add_child(button)
	var pause_button:=Button.new();pause_button.text="Pause / resume time [P]";pause_button.pressed.connect(toggle_tour_pause);display.add_child(pause_button)
	var sky_button:=Button.new();sky_button.text="Sky only [H]";sky_button.pressed.connect(toggle_sky_only);display.add_child(sky_button)
	var dwell_button:=CheckButton.new();dwell_button.text="Name what I look at (dwell label)";dwell_button.button_pressed=true
	dwell_button.toggled.connect(func(on:bool)->void:dwell_on=on;ship_hud.set_dwell("",Vector2.ZERO));display.add_child(dwell_button)
	confirm_button.text="Confirm decisions: hold";confirm_button.pressed.connect(toggle_confirm_mode);display.add_child(confirm_button)
	motion_button.text="Camera motion: full";motion_button.pressed.connect(toggle_camera_motion);display.add_child(motion_button)
	# R2-CAMERA-FORWARD (D-93): the bridge's views are Bow and Astern; a console zooms in.
	var look_row:=HBoxContainer.new();display.add_child(look_row)
	for pair in [["Bow [7]","bow"],["Astern [9]","astern"]]:
		var button:=Button.new();button.text=pair[0];button.pressed.connect(func()->void:if director.walk_level():director.walk(pair[1]));look_row.add_child(button)
	var reset_button:=Button.new();reset_button.text="Back to Bow [R]";reset_button.pressed.connect(set_preset.bind("reset"));look_row.add_child(reset_button)
	var dev:=ship_hud.dev_box
	var dev_title:=Label.new();dev_title.text="Developer (command-line launches only)";dev.add_child(dev_title)
	var row:=HBoxContainer.new();dev.add_child(row) # the developer presets Z1-Z3 (D-93)
	for pair in [["Close [1]",1],["Deck [2]",2],["Whole level [3]",3]]:
		var button:=Button.new();button.text=pair[0];button.pressed.connect(func()->void:director.set_level(pair[1]));row.add_child(button)
	if not _local_trace:
		var benchmark_button:=Button.new();benchmark_button.text="Scripted benchmark at 1920×1080 (uploads public summary)";benchmark_button.pressed.connect(func() -> void: await benchmark.run(self));dev.add_child(benchmark_button)
	audit_local.text="Show local audit in Finder"
	audit_local.pressed.connect(func()->void:OS.shell_show_in_file_manager(ProjectSettings.globalize_path(Benchmark.OUTPUT)))
	dev.add_child(audit_local)
	var sky_row:=HBoxContainer.new();dev.add_child(sky_row)
	for pair in [["Rest sky [5]","rest"],["Mid-journey 0.99c sky [6]","cruise"]]:
		var button:=Button.new();button.text=pair[0];button.pressed.connect(set_sky_state.bind(pair[1]));sky_row.add_child(button)
	var guides_button:=Button.new();guides_button.text="Orbit guides [G]";guides_button.pressed.connect(func()->void:guides.visible=not guides.visible);dev.add_child(guides_button)
	var free_button:=Button.new();free_button.text="Free camera: look, dolly, presets 1-4 [F8]";free_button.pressed.connect(func()->void:set_free_camera(not free_camera_on()));dev.add_child(free_button)
	_consoles_setup()
func toggle_controls() -> void:
	if not benchmark.running:
		ship_hud.toggle_tab()
		_sync_pointer()
func set_brightness_trial(stops: int) -> bool:
	if benchmark.running or not stops in BRIGHTNESS_STOPS:return false
	brightness_stops=stops
	sky.exposure.bias=-float(stops)
	# Demo display choice: fixed dark-sky reference plus explicit player aid.
	# Scene motion, bright bodies and camera pans never adjust this exposure.
	sky.set_temporal_exposure(false)
	sky.exposure.fixed=true
	sky.exposure.fixed_ev=sky.exposure.ev_dark()-float(stops)
	sky.update_exposure()
	return true
## D-38: Realistic = one physical exposure for sky and bodies (sunlit bodies
## clip at a star-friendly setting); Auto = the same manual sky exposure, with
## each resolved body faded on its own so planets and stars show together.
## The player's toggle (V or the button): in a ship launched from the title screen the
## choice is saved, so the next session starts the same way (D-55).
func toggle_auto_view() -> void:
	set_auto_view(not sky.system_view.body_fader)
	if menu_return:
		var gs:=GameSettings.new();gs.dir=settings_dir;gs.load_settings();gs.auto_view=sky.system_view.body_fader;gs.save_settings()
func set_auto_view(on: bool) -> void:
	sky.system_view.body_fader=on
	# R3-TRUE-PROCESSED (D2.6): the star light follows the view: Realistic shows the true starlight,
	# Auto the ship's light controller (Processed, its lamps following the star, compressed to fit).
	star_light.set_mode("processed" if on else "true")
	if lighting.has("star"):star_light.apply_rig(lighting)
	view_button.text="View: Auto (Processed): bodies faded to fit, ship lamps follow the star [V]" if on else "View: Realistic (True): one exposure, true starlight [V]"
	sky.update_exposure()
func brightness_label() -> String:
	var manual:String="Manual sky exposure EV %.2f · %s"%[sky.exposure.fixed_ev,"calibrated reference" if brightness_stops==0 else ("%d stops dimmer · display aid"%(-brightness_stops) if brightness_stops<0 else "%d× display aid"%int(pow(2.,brightness_stops)))]
	if not sky.system_view.body_fader:return "REALISTIC view · "+manual
	var faded:=sky.system_view.fader_stops(sky.exposure.k())
	return "AUTO view · "+manual+(" · bodies dimmed up to %.0f stops (composite) · star colours enhanced"%faded if faded>=0.5 else " · no body needs dimming")
## Tools, captures and the developer free camera: the old presets, through CameraDirector.override.
## "reset" (R) puts the captain at the spawn and the player camera on its default view.
func set_preset(name: String) -> void:
	if name=="reset":
		_reset_captain()
		if not free_camera_on():
			camera.reference=false;guides.visible=false;director.default_view();director.advance(0.);_sync_observer();return
		name="bridge"
	if lift!=null and lift.travelling():return
	director.override()
	camera.reference=false
	guides.visible=name=="overview"
	match name:
		"bridge":
			camera_mode="player";camera.follow(avatar_pos,-18,.47,0.)
		"overlook":
			if active_level==0:avatar_pos=walk.closest_walkable(Vector3(18,82,9),3.)
			camera_mode="player";camera.follow(avatar_pos,-30,.47,0.)
		"overview":
			camera_mode="external review";camera.position=Vector3(145,90,145);camera.look_at(Vector3(0,5,0));camera.external=true
		"rim":
			camera_mode="diagnostic rim — not reachable";camera.reference=true
			camera.follow(Vector3(19.0513,82,9.52565),-30,.463648,0.)
	_sync_observer()
func reference_view(radius: float, tilt: float) -> void:
	director.override()
	camera_mode="diagnostic reference — not a standing location";camera.reference=true
	camera.follow(Vector3(radius*2/sqrt(5.),82,radius/sqrt(5.)),-tilt,.463648,0.)
	_sync_observer()
func set_sky_state(name: String) -> bool:
	if benchmark.running or live_journey or solar_tour!=null or black_hole!=null or not sky_states.has(name):return false
	sky_state=name;sky_world=sky_states[name].duplicate(true)
	var h:Dictionary=sky_world.ship.heading
	camera.heading=PackedFloat64Array([h.x,h.y,h.z])
	sky.apply(sky_world);_sync_observer()
	return true
func _sync_observer() -> void:
	camera.sync_sky(sky,geometry_view.size)
	if not commons.is_empty():Commons.update_detail(commons,camera.position)
	if not sky_world.is_empty():
		var pole:float=0. if camera.position.length()>=100. else ForwardGlow.pole_of(sky_world)
		var temperature:float=ForwardGlow.temperature_of(sky_world)
		if sky.glow_pole!=pole or sky.glow_t_pole!=temperature:sky.set_glow(pole,temperature)
func look_direction(direction: String) -> void:
	_tour_view_active=false
	if benchmark.running:return
	# D-92: travel runs along the deck toward the bow (glTF -z): forward, side and aft are level
	# looks at yaw 270 / 0 / 90 deg (ShipCamera's convention, forward = (cos, ., sin)).
	var yaw_deg:float={"forward":270.,"side":0.,"aft":90.}.get(direction,270.)
	director.override() # developer free camera and tools: the captain's eye
	camera_mode="player";camera.reference=false
	camera.follow(avatar_pos,0.,deg_to_rad(yaw_deg),0.);_sync_observer()
func toggle_sky_only() -> void:
	if benchmark.running:return
	sky_only=not sky_only;geometry_view.render_target_update_mode=SubViewport.UPDATE_DISABLED if sky_only else SubViewport.UPDATE_ALWAYS
	_rects[1].visible=not sky_only
## WASD is screen-relative (W up the screen). D2: the walk direction is held in world space while
## any move key stays down, so a view change mid-stride never reverses the captain.
func walk_motion(move: Vector2,delta: float) -> void:
	if consoles != null and consoles.command.visible:
		_walking=false;return
	if seated(): # CA2: a move key stands the captain first (CaptainAnim plays the stand), then walking resumes
		if move!=Vector2.ZERO:_chair_stand=true
		_walking=false;return
	_walking=move!=Vector2.ZERO
	if move==Vector2.ZERO:
		_walk_hold_yaw=NAN;return
	# R2-CAMERA-FORWARD §D6: the yaw is fixed; the captain's facing follows the motion on screen
	# (R2-CAPTAIN-ANIMATION, _animate_captain).
	if not director.situation.is_empty() or not director._pending.is_empty():director.end_situation() # C2: a move key ends a sky view
	if is_nan(_walk_hold_yaw) or director.overridden:_walk_hold_yaw=director.walk_yaw()
	var forward:=Vector3(cos(_walk_hold_yaw),0.,sin(_walk_hold_yaw))
	var right:=Vector3(-sin(_walk_hold_yaw),0.,cos(_walk_hold_yaw))
	var displacement:Vector3=(right*move.x+forward*move.y).normalized()*WALK_SPEED_MPS*maxf(delta,0.)
	if displacement.length()>1e-9:captain_yaw=atan2(displacement.z,displacement.x)
	# Endpoint-only stepping can tunnel across the lift opening after a stall.
	var steps:int=maxi(1,ceili(displacement.length()/maxf(.05,walk.radius*.5)))
	for step in steps:
		avatar_pos=level_runtime.step(avatar_pos,displacement/steps) if active_level==1 and level_runtime!=null else walk.step(avatar_pos,displacement/steps)
func set_lighting(profile:String)->void:
	Lighting.apply(lighting,profile)
func lighting_manifest()->Dictionary:
	return Lighting.manifest(lighting)
## D-111 A1: true at the navigation console's close-up (where the telescope belongs).
func at_helm_closeup() -> bool:
	return camera_mode == "console" and consoles != null and consoles.focused == "navigation"


## Show or hide the telescope; returns whether it is now shown. It refreshes every frame while shown
## and hides itself when the captain leaves the helm's close-up.
func toggle_telescope(on: Variant = null) -> bool:
	if journey_map != null and journey_map.observation_panel != null and journey_map.observation_panel.visible: return false
	# T cycles: off -> whole disc -> close -> off
	var want: bool = (telescope == null or not telescope.visible or telescope.level == 1) if on == null else bool(on)
	if on == null and telescope != null and telescope.visible and telescope.level == 1:
		telescope.level = 2
	elif want and (telescope == null or not telescope.visible):
		if telescope != null:telescope.level = 1
	if want and telescope == null:
		_telescope_layer = CanvasLayer.new();_telescope_layer.layer = 15;add_child(_telescope_layer)
		telescope = TelescopeView.new();telescope.sv = sky.system_view;telescope.exoplanet_view = exoplanet_arrival_view;telescope.view_fov_deg = sky.camera.fov
		telescope.position = Vector2(24, 140);_telescope_layer.add_child(telescope)
	if telescope != null:
		telescope.visible = want
		if want:telescope.refresh(sky_world)
	if consoles != null and consoles.strategy_dock != null:
		consoles.strategy_dock.refresh()
	return want


## Wave 9 W9-2: StrategyDock Telescope [T] opens the interactive ObservationPanel in
## "sky_survey" mode (with movable/targetable "live" mode and "archive" tabs) instead of
## the unmovable legacy 240x240 Sun box. Preserves toggle_telescope() for legacy helm tests.
func toggle_sky_survey_telescope() -> bool:
	if telescope != null and telescope.visible:
		telescope.visible = false
	if journey_map != null and journey_map.observation_panel != null and journey_map.observation_panel.visible:
		journey_map.close_observation()
		if _telescope_opened_nav_window:
			_telescope_opened_nav_window = false
			if consoles == null or (consoles.focused != "navigation" and not consoles.command.visible):
				close_navigation()
		if consoles != null and consoles.strategy_dock != null:
			consoles.strategy_dock.refresh()
		return false
	var nav_was_visible := navigation_window != null and navigation_window.visible
	if not _open_observation_host():
		return false
	_telescope_opened_nav_window = not nav_was_visible and (consoles == null or (consoles.focused != "navigation" and not consoles.command.visible))
	if consoles != null and consoles.has_method("connect_observation_panel") and journey_map.observation_panel != null:
		consoles.connect_observation_panel(journey_map.observation_panel)
	if journey_map.observation_panel != null and not journey_map.observation_panel.closed.is_connected(_on_sky_survey_telescope_closed):
		journey_map.observation_panel.closed.connect(_on_sky_survey_telescope_closed)
	journey_map.set_observer_context(sky_world, sky.system_view)
	if _telescope_opened_nav_window and navigation_window != null:
		navigation_window.title = "Telescope · Sky Survey · T / Esc close"
	var opened: bool = journey_map.open_observation({}, "sky_survey")
	if not opened and _telescope_opened_nav_window:
		_telescope_opened_nav_window = false
		close_navigation()
	if consoles != null and consoles.strategy_dock != null:
		consoles.strategy_dock.refresh()
	return opened


func _on_sky_survey_telescope_closed() -> void:
	if _telescope_opened_nav_window:
		var transitioning := journey_map != null and bool(journey_map.get("_closing_for_map"))
		_telescope_opened_nav_window = false
		if not transitioning and (consoles == null or (consoles.focused != "navigation" and not consoles.command.visible)):
			close_navigation()
	if consoles != null and consoles.strategy_dock != null:
		consoles.strategy_dock.refresh()


func show_loading_banner(message: String) -> void:
	last_loading_message = message
	if _loading_banner == null:
		var host_layer: Node = consoles.panel_layer if consoles != null and consoles.panel_layer != null else null
		if host_layer == null:
			var layer := CanvasLayer.new()
			layer.layer = 35
			add_child(layer)
			host_layer = layer
		_loading_banner = PanelContainer.new()
		_loading_banner.name = "ActivityLoadingBanner"
		_loading_banner.theme = StapledonTheme.theme()
		_loading_banner.theme_type_variation = "HUDPanel"
		_loading_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		_loading_banner.add_child(vb)
		_loading_label = Label.new()
		_loading_label.name = "ActivityLoadingLabel"
		_loading_label.theme_type_variation = "HUDAccent"
		_loading_label.add_theme_font_size_override("font_size", 13)
		vb.add_child(_loading_label)
		_loading_bar = ProgressBar.new()
		_loading_bar.name = "ActivityLoadingBar"
		_loading_bar.theme_type_variation = "HUDProgress"
		_loading_bar.show_percentage = false
		_loading_bar.min_value = 0.0
		_loading_bar.max_value = 100.0
		_loading_bar.value = 45.0
		_loading_bar.custom_minimum_size = Vector2(360, 8)
		vb.add_child(_loading_bar)
		host_layer.add_child(_loading_banner)
	_loading_label.text = message
	var view: Vector2 = ship_hud.size if ship_hud != null and ship_hud.size.x > 0.0 else Vector2(1280.0, 720.0)
	_loading_banner.reset_size()
	var w := maxf(380.0, _loading_banner.size.x)
	var top := (ship_hud.strip_bottom() if ship_hud != null else 48.0) + 12.0
	_loading_banner.position = Vector2(maxf(12.0, (view.x - w) * 0.5), top)
	_loading_banner.visible = true


func hide_loading_banner() -> void:
	if _loading_banner != null:
		_loading_banner.visible = false


func is_loading_banner_visible() -> bool:
	return _loading_banner != null and _loading_banner.visible


func _process(delta: float) -> void:
	if telescope != null and telescope.visible:
		if at_helm_closeup() or telescope.get_meta("pinned", false) or (consoles != null and consoles.strategy_mode):telescope.refresh(sky_world)
		else:telescope.visible = false
	var uploaded:Dictionary=benchmark.upload.poll()
	if not uploaded.is_empty():
		caption=uploaded.status
		if uploaded.ok:
			audit_link.text="Open public performance audit"
			audit_link.uri=uploaded.url
			if audit_link.get_parent()==null:ship_hud.dev_box.add_child(audit_link)
	if not ready_ok:return
	_sync_pointer()
	sky.set_temporal_exposure(false)
	_update_tour_attitude(delta)
	_walking=false
	# Performance pass: the live game pipelines heartbeat ticks (SimBridge.pipelined); tests and
	# scripted runs drive ticks themselves and stay synchronous.
	var pace:float=maxf(1.,strategy_pace_mult)
	if journey_sim!=null:journey_sim.pipelined=journey_auto_tick and not benchmark.running
	var escape_running:bool=escape_controller!=null and escape_controller.is_active()
	var escape_ready:=true
	if escape_running:
		if get_meta("painted_levels_pending",false):
			_escape_startup_frames=0
			escape_ready=false
		else:
			_escape_startup_frames+=1
			escape_ready=_escape_startup_frames>2
	if journey_map!=null and journey_auto_tick and not benchmark.running and (not escape_running or escape_ready):
		_journey_accum=minf(_journey_accum+delta*pace,(4.*pace)/GalaxyMap.TICK_HZ)
		_in_live_tick_loop=true
		while _journey_accum>=1./GalaxyMap.TICK_HZ:
			_journey_accum-=1./GalaxyMap.TICK_HZ
			journey_tick()
		_in_live_tick_loop=false
	if black_hole!=null and journey_auto_tick and not benchmark.running:
		_bh_accum=minf(_bh_accum+delta*pace,(4.*pace)/BlackHoleVisit.TICK_HZ)
		while _bh_accum>=1./BlackHoleVisit.TICK_HZ and black_hole!=null:
			_bh_accum-=1./BlackHoleVisit.TICK_HZ
			bh_tick()
	if auto and not pointer_required() and (navigation_window==null or not navigation_window.visible) and camera_mode=="player" and (lift==null or not lift.travelling()) and not get_viewport().gui_get_focus_owner() is LineEdit:
		var move:=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_W))-float(Input.is_physical_key_pressed(KEY_S)))
		var stick:=Vector2(Input.get_joy_axis(0,JOY_AXIS_LEFT_X),-Input.get_joy_axis(0,JOY_AXIS_LEFT_Y)) # D5: left stick, screen-relative
		if stick.length()>.25:move+=stick
		if move!=Vector2.ZERO:consoles.cancel_walk() # WASD takes over an auto-walk
		walk_motion(move,delta)
	consoles.advance(delta)
	_aim_t+=delta
	if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:_mouse=get_viewport().get_visible_rect().size*.5
	if _aim_t>=.1 and _mouse.x>=0.:_aim_t=0.;consoles.aim(_mouse)
	if lift!=null:lift.advance(delta if auto else 0.)
	if level_runtime!=null:level_runtime.set_active(active_level==1 or (lift!=null and lift.travelling()))
	if avatar.get_parent()==geometry:avatar.position=avatar_pos
	if dressing!=null:dressing.update(camera,director.view_id if not director.overridden else "",active_level) # R2-BRIDGE-STYLE S5: per-view dressing
	if director.overridden:
		if camera_mode=="player":camera.follow(avatar_pos,camera.tilt,camera.yaw,camera.pullback)
		avatar.visible=camera.pullback>.5 or camera.external
	else:
		director.advance(delta)
		avatar.visible=camera_mode!="console" # chair command uses the captain's seated eyes
		# C2: looking up from below, the full billboard (drawn for the -14 deg play view) would lean
		# back into a giant card; the sky views stand the captain upright (a silhouette on the sky).
		var upright:bool=str(director.views.get(director.view_id,{}).get("billboard",""))=="upright"
		avatar.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y if upright else BaseMaterial3D.BILLBOARD_ENABLED
	captain_ring.visible=not director.overridden and director.view_id.begins_with("z3") and camera_mode=="player"
	captain_ring.global_position=avatar.global_position+Vector3.UP*.03
	fade_rect.color.a=.85*director.fade
	avatar_shadow.global_position=avatar.global_position
	_animate_captain(delta)
	if escape_controller!=null and escape_controller.is_active() and escape_ready and journey_auto_tick and not benchmark.running:
		escape_controller.apply_visual_substep(_journey_accum)
	_sync_observer()
	if arrival_kerr_backdrop!=null:arrival_kerr_backdrop.advance(delta)
	if exoplanet_arrival_view!=null:exoplanet_arrival_view.advance(delta)
	if body_closeup_inspector!=null and body_closeup_inspector.visible:body_closeup_inspector.advance(delta)
	sky.finish_exposure_frame(delta)
	if arrival_kerr_backdrop!=null:arrival_kerr_backdrop.apply_sky_guards()
	star_light.update(lighting,sky,delta)
	avatar.set_light(FigureLight.on_ship(self,avatar_pos))
	var view_name: String="external pullback review — not captain eye" if camera.external and camera_mode=="player" else camera_mode
	if free_camera_on():view_name="FREE CAMERA · developer"
	elif not director.overridden and camera_mode=="player" and director.walk_active():view_name="%s view · fixed, slides with the captain" % level_name()
	elif not director.overridden and camera_mode=="player":view_name="%s view (Z%d) · sector %d" % [level_name(),director.level,director.sector]
	var details:String="CURRENT SHIP · seven tiers · "+gr_status()+"\n%s\n%s · deck %d · eye %.2f m · view/travel %.1f° · 78° perspective\n%s%s" % [journey_label(),view_name+((" · third-person camera" if camera.pullback>0.01 else " · captain eye") if camera_mode=="player" else " · reference camera"),active_level,camera.position.y,sky.camera.view_velocity_angle(sky.heading_world),"SKY ONLY DIAGNOSTIC — opaque ship hidden; travel is toward the bow, aft is astern\n" if sky_only else ("Stationary ship attitude turn; simulation time held.\n" if solar_tour!=null and solar_tour.attitude_hold else ("Stationary turn: the body ahead off the bow; floors remain opaque.\n" if solar_tour!=null and not live_journey else "Travel is toward the bow; the hull correctly blocks the aft sky.\n")),brightness_label()+" · J cycles brightness · V Realistic/Auto\n"+star_light.hud_line()+"\n"+caption]
	_update_hud(delta,details)
	_update_wait_hint()
	_update_dwell(delta)
func _unhandled_input(event: InputEvent) -> void:
	if benchmark.running:return
	if body_closeup_open() and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		close_body_closeup();get_viewport().set_input_as_handled();return
	if consoles != null and consoles.dispatch_shortcut(event):
		get_viewport().set_input_as_handled()
		return
	if consoles != null and consoles.command.visible and consoles.command.key(event):
		get_viewport().set_input_as_handled();return
	if event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode == KEY_T or event.keycode == KEY_T) and at_helm_closeup() and (consoles == null or not consoles.strategy_mode):
		toggle_telescope();get_viewport().set_input_as_handled();return
	if UiScale.handle(get_window(),event):
		_resize();get_viewport().set_input_as_handled();return
	if navigation_window!=null and navigation_window.visible:return
	# D4: at a console the wheel, scroll and pinch belong to the panel; the camera never moves.
	if (camera_mode=="console" or (consoles!=null and consoles.focused!="")) and (event is InputEventPanGesture or event is InputEventMagnifyGesture or (event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN])):return
	if free_camera_on():_free_camera_input(event)
	else:
		# R2-CAMERA D1/D5: fixed zoom levels. One wheel notch, one accumulated trackpad unit or one
		# pinch step is one level (then a 0.3 s cooldown); mouse motion never moves the camera.
		if event is InputEventPanGesture:director.pan(event.delta)
		if event is InputEventMagnifyGesture:director.pinch(event.factor)
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP:director.wheel(true)
			if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:director.wheel(false)
	if event is InputEventMouseMotion:_mouse=event.position
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not event.alt_pressed:
		# D5: clicks aim at the pointer; only the developer free camera captures it (screen centre).
		var aim:Vector2=get_viewport().get_visible_rect().size*.5 if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED else event.position
		if consoles.click(aim):get_viewport().set_input_as_handled();return
		if ship_hud.has_card("arrival"):dismiss_arrival()
	# R2-CREW-CONSOLE-V2 V6: at the Crew console its keys and the pad are the console's first
	# (focus, answers 1-4, Ask/Order, Esc disarms then ends a call); what it leaves falls through.
	if consoles.focused=="crew" and consoles.crew_console!=null and consoles.crew_console.key(event):
		get_viewport().set_input_as_handled();return
	if consoles!=null and consoles.strategy_dock!=null and consoles.strategy_dock.key(event):
		get_viewport().set_input_as_handled();return
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index==JOY_BUTTON_A:use_nearest()
		elif event.button_index==JOY_BUTTON_B:escape()
	if _camera_action(event):return
	if event is InputEventKey and event.pressed and not event.echo:
		# R2-INTERLUDE I3: while the crossing review is read, the arrows and Enter turn its pages.
		if crossing_review!=null and crossing_review.visible and crossing_review.key(event.physical_keycode):return
		match event.physical_keycode:
			KEY_4:
				if free_camera_on():set_preset("rim")
			KEY_5:
				if dev_controls():set_sky_state("rest")
			KEY_6:
				if dev_controls():set_sky_state("cruise")
			KEY_H:toggle_sky_only()
			KEY_V:toggle_auto_view()
			KEY_ENTER:dismiss_arrival()
			KEY_K:
				if lift!=null and lift.travelling():lift.skip()
				elif black_hole!=null:bh_finish_approach()
				else:skip_stage()
			KEY_P:toggle_tour_pause()
			KEY_N:skip_dwell()
			KEY_J:set_brightness_trial(BRIGHTNESS_STOPS[(BRIGHTNESS_STOPS.find(brightness_stops)+1)%BRIGHTNESS_STOPS.size()])
			KEY_TAB:toggle_controls()
			KEY_G:
				if dev_controls():guides.visible=not guides.visible
			KEY_B:frame_check.start(self) # a measurement of what the player is doing, in any launch (Mark, 2026-10-14)
			KEY_M:
				if consoles!=null and consoles.strategy_mode and solar_tour==null and consoles.strategy_dock!=null:consoles.strategy_dock.trigger("navigation")
				else:open_chart()
			KEY_E:use_nearest()
			KEY_ESCAPE:escape()
## R2-CAMERA D5: the named camera actions (CameraDirector.ACTIONS: keys and joypad buttons).
## At a console they are ignored (D4); F8 exists only on command-line launches (D7).
func _camera_action(event: InputEvent) -> bool:
	if not (event is InputEventKey or event is InputEventJoypadButton) or not event.is_pressed() or event.is_echo():return false
	for action:String in CameraDirector.ACTIONS:
		if not event.is_action_pressed(action):continue
		if action=="camera_free_toggle":
			if dev_controls():set_free_camera(not free_camera_on())
			return dev_controls()
		if camera_mode=="console" or (consoles!=null and consoles.focused!=""):return true
		match action:
			"camera_level_in":
				if free_camera_on():_zoom(-2.)
				else:director.step_level(-1)
			"camera_level_out":
				if free_camera_on():_zoom(2.)
				else:director.step_level(1)
			"camera_level_1","camera_level_2","camera_level_3":
				var n:=int(action.right(1))
				if free_camera_on():set_preset(["bridge","overlook","overview"][n-1])
				else:director.set_level(n)
			"camera_default":set_preset("reset")
			"camera_sky_forward":
				if free_camera_on():look_direction("forward")
				elif director.walk_level():director.walk("bow") # R2-CAMERA-FORWARD: 7 is Bow
				else:director.sky(under_way_view() if black_hole!=null else "sky_forward")
			"camera_sky_side":
				if free_camera_on():look_direction("side")
				elif director.walk_level():pass # OQ3 (D-93): no player side view; 8 is reserved
				else:director.sky("sky_side")
			"camera_sky_aft":
				if free_camera_on():look_direction("aft")
				elif director.walk_level():director.walk("astern") # R2-CAMERA-FORWARD: 9 is Astern
				else:director.sky("sky_aft")
		return true
	return false
## D7: the developer free camera's look and dolly (today's behaviour, command-line launches only).
## Free look when nothing needs the pointer; while something does (the crossing review, Tab, a card
## held open), right-drag or Alt+move still looks.
func _free_camera_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and camera_mode!="console" and ((not pointer_required() and mouse_look_enabled) or event.alt_pressed or event.button_mask&MOUSE_BUTTON_MASK_RIGHT):
		_tour_view_active=false
		if camera_mode=="external review":
			var offset:=camera.position-Vector3(0,5,0)
			offset=offset.rotated(Vector3.UP,-event.relative.x*.004).rotated(camera.basis.x,-event.relative.y*.004)
			camera.position=Vector3(0,5,0)+offset;camera.look_at(Vector3(0,5,0));return
		camera.yaw-=event.relative.x*.004;camera.tilt=clampf(camera.tilt-event.relative.y*.22,-89.5,89.5)
		if camera_mode!="player":
			var eye:=camera.position;camera.follow(eye-Vector3.UP*1.7,camera.tilt,camera.yaw,0.)
	if event is InputEventPanGesture:
		_zoom(-event.delta.y*2.)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:_zoom(2.*event.factor)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:_zoom(-2.*event.factor)
func free_camera_on() -> bool:
	return free_camera and director.overridden
## F8 / --free-camera (developer launches only): on, the camera takes today's free look at the
## captain's eye; off, the player camera returns to its level view.
func set_free_camera(on: bool) -> void:
	if on and not dev_controls():return
	free_camera=on
	if on:
		director.override();camera_mode="player";camera.reference=false
		camera.follow(avatar_pos,-18.,captain_yaw,0.);_sync_observer()
	else:
		director.release();director.advance(0.);_sync_observer()
	_sync_pointer()
## R2-DECK-LAYOUT §D2: the bridge spawn (glTF), from the manifest's spawn_captain (ship metres,
## authored in Blender as SPAWN_captain), else the R1 walk.bridge_spawn_gltf_m.
func bridge_spawn() -> Vector3:
	var sc: Variant=manifest.get("spawn_captain")
	if sc is Dictionary:return Vector3(float(sc.position_m[0]),82.,-float(sc.position_m[1]))
	var w: Array=manifest.get("walk",{}).get("bridge_spawn_gltf_m",[8,82,-4.8])
	return Vector3(float(w[0]),float(w[1]),float(w[2]))
## The captain at the bridge spawn, facing the bow (D-92).
func _reset_captain() -> void:
	if lift!=null:lift.reset()
	active_level=0;walk=walk_bridge;avatar_pos=bridge_spawn();captain_yaw=-PI*.5;_walk_hold_yaw=NAN # D-92: facing the bow
	if consoles!=null:consoles.cancel_walk()
func level_name() -> String:
	return str(director.level_view(director.level,director.area).get("name","Deck"))
## Tab and the title Settings (D6): full or reduced camera motion; saved from a menu launch.
func toggle_camera_motion() -> void:
	set_camera_motion("reduced" if camera_motion=="full" else "full")
	if menu_return:
		var gs:=GameSettings.new();gs.dir=settings_dir;gs.load_settings();gs.camera_motion=camera_motion;gs.save_settings()
func set_camera_motion(mode: String) -> void:
	camera_motion=mode if mode in GameSettings.CAMERA_MOTIONS else "full"
	director.set_motion(camera_motion)
	if camera_motion=="reduced" and lift!=null and lift.travelling():lift.skip()
	motion_button.text="Camera motion: "+("reduced (cuts)" if camera_motion=="reduced" else "full")
## R2-CAMERA C2: the ship is under way (committed, turning to depart, or at Sgr A*); the default
## view (R) is then Sky forward, so the forward sky is in frame.
func under_way() -> bool:
	return live_journey or black_hole!=null or (solar_tour!=null and solar_tour.pending_index>=0) or (escape_controller!=null and escape_controller.is_active())
## The sky view under way: at Sgr A* the hole (sky_hole, aimed from the GR state), else the forward sky.
func under_way_view() -> String:
	return "sky_hole" if black_hole!=null else "sky_forward"
## Mark, attended 2026-10-20: the guided voyage's last stop is Sgr A*. After the final leg's stop dwells like every
## other (SolarDeparture.DWELL_SECONDS of tour ticks, counted only while time runs: not paused,
## turning, held or in the review), or at Skip dwell [N], the tour hands over to the Sgr A* visit.
var guided_finale := false
var _finale_ticks := 0
func finale_ticks_total() -> int:
	return int(round(SolarDeparture.DWELL_SECONDS*SolarDeparture.TICK_HZ))
## One tour tick at the completed final stop; true when the Sgr A* finale has started.
func _finale_tick() -> bool:
	if solar_tour.paused or solar_tour.attitude_hold or solar_tour.pending_index>=0 or solar_tour.crew_held() or (crossing_review!=null and crossing_review.visible):return false
	_finale_ticks+=1
	return _finale_ticks>=finale_ticks_total() and start_guided_finale()
func start_guided_finale() -> bool:
	if solar_tour==null or not solar_tour.complete or live_journey:return false
	if not start_black_hole():return false
	guided_finale=true
	note("Guided voyage, final stop: Sgr A*, the black hole at the centre of the galaxy. A demonstration jump, not a flight; the ship holds its nose on the hole. The stops are at the navigation station (K finishes an approach).")
	return true
## The black hole's direction in the ship's glTF axes (zero without a Sgr A* session): the sim's
## gr.hole_dir taken into the ship frame by the attitude the sky is oriented with.
func hole_direction() -> Vector3:
	if black_hole==null:return Vector3.ZERO
	var g:Dictionary=black_hole.gr()
	if not g.get("hole_dir") is Dictionary:return Vector3.ZERO
	var h:=PackedFloat64Array([float(g.hole_dir.x),float(g.hole_dir.y),float(g.hole_dir.z)])
	var b:PackedFloat64Array=camera.attitude_basis if not camera.attitude_basis.is_empty() else ShipFrame.ship_basis(camera.heading)
	var s:=[b[0]*h[0]+b[1]*h[1]+b[2]*h[2],b[3]*h[0]+b[4]*h[1]+b[5]*h[2],b[6]*h[0]+b[7]*h[1]+b[8]*h[2]]
	return ShipCamera.gltf_from_ship(s).normalized() # D-92: the kinematic frame -> glTF
## Developer review controls (B, G, 5, 6, the audit buttons): command-line launches only (AC11).
func dev_controls() -> bool:
	return not menu_return
## Esc closes the top panel or card; otherwise the main menu (menu launch) or quit.
func escape() -> void:
	_escape_top()
	_sync_pointer()
func _escape_top() -> void:
	if body_closeup_open():close_body_closeup();return
	if consoles.escape():return
	if journey_map != null and journey_map.observation_panel != null and journey_map.observation_panel.visible:
		journey_map.close_observation()
		if consoles != null and consoles.strategy_dock != null:consoles.strategy_dock.refresh()
		return
	if telescope!=null and telescope.visible:
		telescope.visible=false
		if consoles!=null and consoles.strategy_dock!=null:consoles.strategy_dock.refresh()
		return
	if ai_keys_open():close_ai_keys();return
	if codex!=null and codex.panel.visible:codex.close()
	elif ship_hud.tab_panel.visible:ship_hud.toggle_tab()
	elif star_identification!=null and star_identification.card.visible:star_identification.close_card()
	elif ship_hud.has_card("medium_here"):ship_hud.hide_card("medium_here")
	elif ship_hud.has_card("arrival"):dismiss_arrival()
	elif not escape_exits:return
	elif menu_return:return_to_menu()
	else:get_tree().quit()
## E: the console or the lift in reach and facing (the nearest wins; the prompt names it),
## or, at a console, step back.
func use_nearest() -> bool:
	if level_runtime!=null and level_runtime.transfer():return true
	return consoles.press_e()
## Back to the title screen (main.tscn on a plain launch); _exit_tree stops the voyage's sim.
func return_to_menu() -> void:
	if not menu_return or benchmark.running:return
	menu_return=false # once: the scene change is deferred
	if consoles!=null and consoles.strategy_dock!=null:consoles.strategy_dock.visible=false
	get_tree().change_scene_to_file("res://main.tscn")
func _zoom(amount: float) -> void:
	if amount==0. or benchmark.running or (lift!=null and lift.travelling()):return
	if camera_mode=="external review":
		var target:=Vector3(0,5,0)
		var offset:=camera.position-target
		camera.position=target+offset.normalized()*clampf(offset.length()+amount,60.,650.)
		camera.look_at(target)
	else:
		camera.pullback=clampf(camera.pullback+amount,0.,300.);camera_mode="player"
func centre_hit() -> Dictionary:
	var forward: Vector3=-camera.basis.z
	var query:=PhysicsRayQueryParameters3D.create(camera.position,camera.position+forward*500.)
	return camera.get_world_3d().direct_space_state.intersect_ray(query)
## R2-CAMERA-FORWARD §D2: the stage's occluders, which fade (never turn the camera) while they
## cross the line to the captain or the journey, or hold the eye: the spire's meshes (the mast,
## its needle and vents), the tall props the Bow view looks through (the Archive shrine's ribs and terminal at
## the mast, the rim fronds at the rail; the dense Bow sweep in make camera-test found them) and the
## lift's visible boxes. R2-DECK-LAYOUT §D3: the list is data, views.json levels.bridge.occluders
## (node-name substrings; "lift" names the lift's boxes).
func _mark_occluders(visual: Node) -> void:
	var names: Array=director.data.get("levels",{}).get("bridge",{}).get("occluders",[])
	var stack: Array=[visual]
	if props_visual!=null:stack.append(props_visual) # R2-DECK-LAYOUT DL3: the dressed shrine, terminal and fronds
	if monitor_frames!=null:stack.append(monitor_frames) # R3-COMMS-V2 CV6: the monitors fade like the fronds
	while not stack.is_empty():
		var n:Node=stack.pop_back()
		if n is MeshInstance3D and names.any(func(w:String)->bool:return w!="lift" and String(n.name).to_lower().contains(w)):n.add_to_group(CameraDirector.OCCLUDER_GROUP)
		stack.append_array(n.get_children())
	if not names.has("lift"):return
	stack=[lift]
	while not stack.is_empty():
		var n:Node=stack.pop_back()
		if n is MeshInstance3D:n.add_to_group(CameraDirector.OCCLUDER_GROUP)
		stack.append_array(n.get_children())
## R2-DECK-LAYOUT §D5 (DL2): the dressed hero props (the navigation arc, the chair) ship in their own
## GLB beside ship.glb (manifest assets.props), painted (WebP), with the engine's ink outline
## (interior/outline.gdshader) as each surface's next pass (since R2-BRIDGE-STYLE S2, the toon
## material's: StapledonStyle). Light is never baked into them: the
## spire and the star light them live (§D5a).
var props_visual: Node3D
var dressing: ShipDressing
func _install_props() -> void:
	var file: String=manifest.get("assets",{}).get("props","")
	if file=="":return
	props_visual=AreaBundle.load_glb(asset(file))
	if props_visual==null:push_error("ship demo missing "+file);return
	props_visual.name="BridgeProps";geometry.add_child(props_visual);_collision(props_visual)
	StapledonStyle.apply([props_visual]) # R2-BRIDGE-STYLE S2: the toon material, the ink as its next_pass
## R3-COMMS-V2 CV6: the ambient monitors' frames and stands (manifest assets.monitors, the Blender
## bridge_monitor prop, grown, D-104), lit live and inked like the props; their live faces are
## BridgeMonitor's (the manifest's monitors). The level's occluder list ("monitor") fades them.
var monitor_frames: Node3D
func _install_monitor_frames() -> void:
	var file: String=manifest.get("assets",{}).get("monitors","")
	if file=="":return
	monitor_frames=AreaBundle.load_glb(asset(file))
	if monitor_frames==null:push_error("ship demo missing "+file);return
	monitor_frames.name="BridgeMonitors";geometry.add_child(monitor_frames);_collision(monitor_frames)
	StapledonStyle.apply([monitor_frames])
## R2-BRIDGE-STYLE S2: the ship.glb meshes on the bridge level (manifest style.bridge_nodes) take the
## same toon material and ink as the props; the lower decks keep their look until their own passes.
func _style_bridge(visual: Node) -> void:
	var nodes:Array=(manifest.get("style",{}).get("bridge_nodes",[]) as Array).map(func(n:String)->Node:return visual.find_child(n,true,false)).filter(func(n:Node)->bool:return n is Node3D) # meshes, or a parent of meshes (the deck's quadrants)
	StapledonStyle.apply(nodes)
func _collision(n: Node) -> void:
	if n is MeshInstance3D and n.mesh!=null:n.create_trimesh_collision()
	for child in n.get_children():
		if not child is StaticBody3D:_collision(child)
func _exit_tree() -> void:
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if journey_sim!=null:journey_sim.stop()
	if black_hole!=null:black_hole.stop()
	for n in _walk_nodes:if is_instance_valid(n):n.free()

func _guides() -> void:
	var mesh:=ImmediateMesh.new();mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for axis in 3:
		for i in 128:
			for a in [TAU*i/128.,TAU*(i+1)/128.]:
				var v:=Vector3(100*cos(a),100*sin(a),0)
				if axis==1:v=Vector3(v.x,0,v.y)
				if axis==2:v=Vector3(0,v.x,v.y)
				mesh.surface_add_vertex(v)
	mesh.surface_end();guides.mesh=mesh
	var material:=StandardMaterial3D.new();material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;material.albedo_color=Color(.18,.55,.62)
	guides.material_override=material;guides.visible=false;geometry.add_child(guides)

func _export_smoke() -> void:
	auto=false
	if not await await_civic_art():
		print("ship-demo-export-smoke: FAIL civic art");get_tree().quit(1);return
	await get_tree().process_frame
	var ok:=ready_ok and not avatar.stages.is_empty()
	var manual_ev:float=sky.exposure.ev_dark()-brightness_stops
	ok=ok and sky.exposure.fixed and not sky.temporal_exposure and sky.exposure.ev==manual_ev
	print("ship-demo-smoke-stage manual exposure: ",ok," EV=",sky.exposure.ev)
	ok=ok and not commons.is_empty() and commons.visual.get_parent()==geometry
	print("ship-demo-smoke-stage assets: ",ok)
	# The exported app must carry the GR lens tables (dev.23 shipped without them: Sgr A*
	# drew nothing). Load and check them from the bundle, as the lensed sky does.
	var lens_ok:=Schwarzschild.load_tables()
	ok=ok and lens_ok
	print("ship-demo-smoke-stage lens tables: ",lens_ok," ",Schwarzschild.load_error)
	if ok:
		avatar_pos=Vector3(8,82,-4.8) # the lift's landing (R2-DECK-LAYOUT: the spawn is behind the helm)
		for direction in 2:
			ok=ok and lift.board()
			lift.advance(.81);lift.advance(11.01);lift.advance(.81)
		ok=ok and lift.state=="bridge_ready" and walk==walk_bridge and avatar_pos.distance_to(Vector3(8,82,-4.8))<.01
	print("ship-demo-smoke-stage lift: ",ok)
	if ok:
		journey_auto_tick=false
		consoles.go_to("navigation")
		ok=consoles.use("navigation","open") and journey_map!=null and journey_map.mode=="helm"
		print("ship-demo-smoke-stage navigation: ",ok," ",caption)
		if ok:
			ok=consoles.use("navigation","commit") and journey_tick()
			ok=ok and live_journey and not navigation_window.visible and sky.beta>0.
			print("ship-demo-smoke-stage commit: ",ok," refused=",journey_sim.last_refused)
			for i in 1220:
				if not live_journey:break
				ok=journey_tick() and ok and sky.exposure.fixed and not sky.temporal_exposure and sky.exposure.ev==manual_ev
			ok=ok and journey_map.journey_state()=="arrived" and sky.beta==0.
			print("ship-demo-smoke-stage arrival: ",ok," phase=",sky_world.ship.phase)
	print("ship-demo-export-smoke: %s" % ("OK" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)

func _civic_playtest_smoke()->void:
	auto=false;journey_auto_tick=false
	var ok:=await await_civic_art()
	if not ok:print("civic-playtest-smoke: FAIL art load");get_tree().quit(1);return
	# Let the normal entry finish its live-rest assertions and painted presentation.
	await get_tree().physics_frame
	while get_meta("painted_levels_pending",false):await get_tree().process_frame
	ok=ok and str(civic_art.source_config)=="res://assets/levels/commons/civic/placements.json"
	var life:Node=civic_art.node.find_child("CommonsLifePilot",true,false)
	ok=ok and life!=null and life._people.size()==42
	set_sky_state("rest")
	await _civic_playtest_shot("bridge")
	avatar_pos=Vector3(8,82,-4.8)
	ok=ok and lift.board()
	lift.advance(.81);lift.advance(5.);lift.advance(.81)
	ok=ok and active_level==1 and lift.state=="lower_ready"
	avatar_pos=Vector3(26,57.025,-4)
	var before:=avatar_pos
	walk_motion(Vector2(1,0),.2)
	ok=ok and avatar_pos.distance_to(before)>.05 and absf(avatar_pos.y-57.025)<.04
	avatar_pos=before;camera_mode="player";director.release();director.zoom_preset=false
	for view:String in ["bow","astern"]:
		director.deck_view=view;director.mapping_view=view;director.has_pose=false
		director.advance(0.)
		await _civic_playtest_shot("commons_"+view)
	var elapsed:float=life.elapsed
	set_camera_motion("full");life.advance(.25)
	if has_meta("painted_levels_result"):
		var residents:Dictionary=get_meta("painted_levels_result").people.residents
		ok=ok and residents.size()==42 and not life.visible and life.elapsed==elapsed
	else:ok=ok and life.elapsed>elapsed
	elapsed=life.elapsed;set_camera_motion("reduced");life.advance(.25)
	ok=ok and life.elapsed==elapsed
	set_camera_motion("full")
	ok=ok and walk_to("navigation")
	for step in 1200:
		if consoles.walking.is_empty():break
		consoles._advance_walk(.05)
	ok=ok and avatar_pos.distance_to(Vector3(8,57,-4.8))<.1 and lift.board()
	lift.advance(.81);lift.advance(5.);lift.advance(.81)
	ok=ok and active_level==0 and lift.state=="bridge_ready"
	print("civic-playtest-smoke: %s packed-art %s walk lift-roundtrip"%["OK" if ok else "FAIL","painted-residents" if has_meta("painted_levels_result") else "live-activity"])
	get_tree().quit(0 if ok else 1)

func _civic_playtest_shot(name:String)->void:
	var output:=""
	for arg:String in OS.get_cmdline_user_args():
		if arg.begins_with("--civic-capture="):output=arg.trim_prefix("--civic-capture=")
	for frame in 6:await get_tree().process_frame
	if output.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(output)
	get_viewport().get_texture().get_image().save_png(output.path_join(name+".png"))
func _identification_smoke() -> void:
	auto=false;journey_auto_tick=false
	set_sky_state("rest");look_direction("forward")
	var key := InputEventKey.new();key.physical_keycode=KEY_I;key.pressed=true
	Input.parse_input_event(key)
	for frame in 3:await get_tree().process_frame
	var ok: bool = ready_ok and star_identification.held and not star_identification.candidates.is_empty()
	print("ship-identification-smoke-stage candidates: ",ok," count=",star_identification.candidates.size())
	var guides: Control=star_identification.constellations
	guides.resolve(sky.starfield)
	ok=ok and guides.figures.size()==4 and guides.missing_count==0 and guides.visible
	print("constellation-export-smoke: ","OK" if ok else "FAIL")
	if ok:
		var candidate: Dictionary = star_identification.candidates[0]
		for option in star_identification.candidates:
			if star_identification.at_point(option.point).size()==1 and not hud.get_global_rect().has_point(option.point) and not ship_hud.column.get_global_rect().has_point(option.point) and not ship_hud.corner.get_global_rect().has_point(option.point):
				candidate=option;break
		var click := InputEventMouseButton.new();click.button_index=MOUSE_BUTTON_LEFT;click.pressed=true;click.position=candidate.pixel;click.global_position=candidate.pixel
		print("identify-smoke-pixel: ",candidate.pixel," UI=",candidate.point," transform=",get_viewport().get_stretch_transform()," window=",get_window().position)
		get_viewport().push_input(click,false)
		await get_tree().process_frame
		click.pressed=false;get_viewport().push_input(click,false)
		await get_tree().process_frame
		if star_identification.card.visible and star_identification.selected_id.is_empty():
			# A real catalogue blend opens its choice list, exactly as normal play.
			var list: VBoxContainer=star_identification.content.get_child(1).get_child(0)
			for button in list.get_children():
				if button.text.ends_with(candidate.id):
					var point: Vector2=get_viewport().get_stretch_transform()*button.get_global_rect().get_center()
					for pressed in [true,false]:
						var choice:=InputEventMouseButton.new();choice.button_index=MOUSE_BUTTON_LEFT;choice.pressed=pressed;choice.position=point;choice.global_position=point
						get_viewport().push_input(choice,false);await get_tree().process_frame
					break
		ok=star_identification.selected_id==candidate.id and star_identification.card.visible and journey_map==null
		print("ship-identification-smoke-stage card: ",ok," picked=",star_identification.selected_id," want=",candidate.id)
		key.pressed=false;Input.parse_input_event(key);await get_tree().process_frame
		ok=ok and not star_identification.held and star_identification.card.visible
		print("ship-identification-smoke-stage release: ",ok)
		star_identification.open_map.emit(candidate.id)
		ok=ok and journey_map!=null and not live_journey
		if journey_map!=null:
			var inspected := {"kind":"catalogue", "id":str(candidate.id)}
			var plan: Variant = journey_sim.world.get("journey", {}).get("plan")
			ok=ok and journey_map.mode=="chart" and journey_map.observation_selection==inspected
			ok=ok and journey_map._pending.is_empty() and journey_map._queue.is_empty()
			ok=ok and (plan==null or (plan is Dictionary and plan.is_empty()))
		print("ship-identification-smoke-stage map: ",ok)
	print("ship-star-identification-export-smoke: %s" % ("OK" if ok else "FAIL"))
	var tree := get_tree()
	# A coroutine owned by this Node is cancelled when queue_free completes.
	# Connect the surviving SceneTree itself for shutdown after cleanup instead.
	tree.create_timer(.1).timeout.connect(tree.quit.bind(0 if ok else 1),CONNECT_ONE_SHOT)
	queue_free()

## The helm (R1-SHIP-UI §D): the full map in helm mode, the navigation station's panel.
## consoles.use("navigation", "open") calls it; tests and tools call it directly as the
## console action's target. Separate session: this demo never touches main.gd's voyage.
func open_navigation() -> void:
	if black_hole!=null:
		refuse("Navigation is for flat space: leave Sgr A* first.");return
	if escape_controller!=null and escape_controller.is_active():
		escape_controller.skip_to_earth_orbit()
	_telescope_opened_nav_window = false
	_create_navigation("sol")
	if navigation_window==null:return
	_apply_navigation_orders()
	journey_map.set_observer_context(sky_world, sky.system_view)
	journey_map.set_confirm_twice(confirm_mode=="twice")
	journey_map.set_mode("helm", not (consoles != null and (consoles.command.visible or consoles.interaction_origin == "strategy")))
	var entry:Control=navigation_window.find_child("SgrAEntry",true,false)
	if entry!=null:entry.visible=solar_tour==null or solar_tour.complete
	navigation_window.borderless=true;navigation_window.title="Navigation station · E / Esc steps back"
	_place_navigation(consoles.command.content_rect().grow(-8.) if consoles!=null and consoles.command.visible else (consoles.panel_rect().grow_individual(-8.,-46.,-8.,-8.) if consoles!=null and consoles.focused=="navigation" else Rect2()))
## M (anywhere, instant): the read-only star chart. It never plans, commits or pauses the
## voyage (D-57 Q2); plotting and commit are at the navigation station.
func open_chart() -> void:
	if black_hole!=null:
		note("The star chart is for flat space; at Sgr A* the stop ladder is at the navigation station.");return
	_telescope_opened_nav_window = false
	_create_navigation("sol", false)
	if navigation_window==null:return
	journey_map.set_observer_context(sky_world, sky.system_view)
	journey_map.set_mode("chart")
	var entry:Control=navigation_window.find_child("SgrAEntry",true,false)
	if entry!=null:entry.visible=false
	navigation_window.borderless=false;navigation_window.title="Star chart (read only) · M / Esc close"
	_place_navigation(Rect2())
## The map host (R1-SHIP-UI U4a): an embedded window over the console panel (helm), or
## centred (the chart, and direct calls).
func _place_navigation(rect: Rect2) -> void:
	if consoles != null and consoles.command.visible:
		consoles.command.screen_host.host_navigation()
		return
	var vis:=get_viewport().get_visible_rect().size
	if rect.size==Vector2.ZERO: # centred below the status strip (the title bar sits above the rect)
		var top:float=(ship_hud.strip_bottom() if ship_hud!=null else 0.)+40.
		var sz:=Vector2(minf(1280.,vis.x*.86),minf(800.,vis.y-top-56.))
		rect=Rect2(Vector2((vis.x-sz.x)*.5,top),sz)
	navigation_window.position=Vector2i(rect.position);navigation_window.size=Vector2i(rect.size)
	# The map's own panel needs about 700 units of height: scale its content to the host.
	navigation_window.content_scale_factor=clampf(rect.size.y/600.,.56,1.)
	navigation_window.show();navigation_window.grab_focus()
func _create_navigation(scenario:String, initialise_plan := true, playback:SimBridge=null) -> void:
	if benchmark.running:return
	if journey_map==null:
		show_loading_banner("Initialising star chart & 100 pc Gaia ephemeris…")
		journey_sim=playback if playback!=null else SimBridge.new();journey_sim.want_minor=SimBridge.SESSION_MINOR # R3-COMMS-V2: 2.18 (the received-frame log, the history wall); R3-EARTH-LINK: 2.16 (Earth's link, the comms station); D-113: 2.15 (the Archive's Memory Health for the spire's sound); R2-STAR-SURFACES: 2.13; R2-HOME-TIERS: 2.12; R2-CREW C4: the crew aboard (2.9); R2-INTERLUDE: the chunked crossing (2.10); R2-CREW-CONSOLE-V2: the console (2.11)
		# D-66 H1: setup_options["record"] tees this session's NDJSON (M4.5's playthrough audit
		# replays it). A recording session never adopts the loading jump's prefetched sim
		# (SimBridge._adopt_warm), so the tee opens with the real start().
		journey_sim.record_path=str(setup_options.get("record",""))
		# R1-SHIP-UI: the Archive terminal shows what this session has unlocked (protocol 2.2 table).
		journey_sim.archive_rows=LoreLoader.archive_rows(LoreLoader.load_entries()["entries"])
		# D-54: free navigation stops at a finite star where it shows its size, and Sol at Earth.
		var params:Dictionary={"standoff_au":1000.,"stop_rule":54.}
		if scenario=="solar_departure" or scenario=="ergosphere_escape":params=SolarDeparture.guided_params()
		var live_scenario:String="free_nav" if scenario=="sol" else scenario
		var ai_core:=""
		if setup_options.get("ai",setup_options.get("from_menu",false)) and ai_session==null:
			ai_session=AiSession.new({},str(setup_options.get("settings_dir","user://")));add_child(ai_session)
			ai_core=AiSession.ai_core()
		# R2-CREW C4: a consent crew by default (D-70 OQ5); setup_options["crew"] = "orders", or "" for none.
		var crew_captaincy:=str(setup_options.get("crew","consent"))
		var started_ok:=journey_sim.start()
		var game_ok:=started_ok and journey_sim.new_game(int(setup_options.get("seed",424242)),live_scenario,false,params,ai_core,crew_captaincy)
		if started_ok and not game_ok and live_scenario=="ergosphere_escape":
			# Graceful standalone fallback if running against a sim build without "ergosphere_escape".
			live_scenario="free_nav"
			params={"standoff_au":1000.,"stop_rule":54.}
			if journey_sim._pid<0:
				started_ok=journey_sim.start()
			game_ok=started_ok and journey_sim.new_game(int(setup_options.get("seed",424242)),live_scenario,false,params,ai_core,crew_captaincy)
		if not game_ok:
			hide_loading_banner()
			refuse("Navigation unavailable: "+journey_sim.last_error)
			journey_sim.stop();journey_sim=null;return
		# C8: the voyage auto-runs the crew and stops only for critical moments (the lab's rules).
		_navigation_orders_pending = not journey_sim.crew.is_empty()
		if initialise_plan: _apply_navigation_orders()
		if ai_session!=null:ai_session.attach(journey_sim)
		journey_sim.stepped.connect(archive_narration.on_events) # I4: the telling's request, answer and voice
		if consoles!=null:consoles.follow(journey_sim) # the Voyage log and Ask the Archive read its steps
		if setup_options.has("seed"):print("voyage seed %d (%s)" % [journey_sim.last_seed,live_scenario]) # D-68: a New game run can be replayed from its seed
		navigation_window=Window.new();navigation_window.hide();navigation_window.title="Ship navigation"
		navigation_window.size=Vector2i(1280,800);navigation_window.min_size=Vector2i(320,200)
		# R1-SHIP-UI U4a: embedded in the ship's window (its own 3D world and input), laid
		# over the navigation station's panel at the helm.
		navigation_window.force_native=false;navigation_window.own_world_3d=true;navigation_window.transient=true
		navigation_window.close_requested.connect(_navigation_key.bind(KEY_ESCAPE))
		navigation_window.window_input.connect(_navigation_input)
		add_child(navigation_window)
		journey_map=load("res://ui/galaxy_map.tscn").instantiate()
		journey_map.observation_opened.connect(func():
			if telescope != null: telescope.visible = false)
		journey_map.auto_tick=false;journey_map.live_pacing=true
		navigation_window.add_child(journey_map)
		journey_map.load_catalogue("res://data/starmap/stars.json");journey_map.load_names("res://data/starmap/names.json")
		journey_map.attach(journey_sim)
		var bh_entry:=Button.new();bh_entry.name="SgrAEntry";bh_entry.text="Sgr A* (black hole) · demo"
		bh_entry.tooltip_text="Start a separate GR demo at the Galactic Centre; this is not a journey on the nearby-star chart. Unavailable during a committed journey."
		bh_entry.pressed.connect(func()->void:consoles.use("navigation","sgr_a"),CONNECT_DEFERRED) # helm only; the window is freed by the switch
		journey_map.special_destinations.add_child(bh_entry)
		var acen:=journey_map.index_of("CNS5:3627")
		if initialise_plan and journey_map.preselect(acen):journey_map.frame_star(acen)
		if scenario=="sol":
			sky_state="live"
			_apply_journey_world()
			journey_tick()
		elif scenario=="ergosphere_escape":
			sky_state="live"
			_apply_journey_world()
		_reset_hud_session()
		hide_loading_banner()
func _apply_navigation_orders() -> void:
	if not _navigation_orders_pending or journey_sim == null: return
	journey_sim.queue([SimBridge.crew_intent("crew_orders", {"command":"orders", "preset":"critical_only"})])
	_navigation_orders_pending = false

func start_ergosphere_escape() -> bool:
	if benchmark.running:return false
	if black_hole!=null:leave_black_hole()
	if exoplanet_arrival_view!=null:exoplanet_arrival_view.clear()
	_drop_navigation()
	_escape_startup_frames=0
	_create_navigation(ErgosphereEscapeController.SCENARIO,false)
	if journey_map==null or journey_sim==null:
		sky_state="rest"
		return false
	if arrival_kerr_backdrop==null:
		arrival_kerr_backdrop=ArrivalKerrBackdrop.new();arrival_kerr_backdrop.attach_sky(sky);sky.add_child(arrival_kerr_backdrop)
	else:
		arrival_kerr_backdrop.attach_sky(sky)
	escape_controller=ErgosphereEscapeController.new()
	escape_controller.attach(self,journey_sim,arrival_kerr_backdrop)
	escape_controller.escape_completed.connect(_on_escape_completed)
	sky_state="live"
	_apply_journey_world()
	close_navigation()
	return true

func _on_escape_completed() -> void:
	last_stop="Earth"
	leg_from="Earth"
	if arrival_kerr_backdrop!=null:arrival_kerr_backdrop.deactivate()
	if journey_map!=null:
		_apply_journey_world()
		journey_map.refresh()

func start_solar_departure() -> bool:
	if escape_controller!=null and escape_controller.is_active():
		escape_controller.abort();escape_controller=null
	if benchmark.running or live_journey or (journey_sim!=null and journey_sim.world.get("journey",{}).get("state","")=="committed"):
		refuse("Finish the committed journey first.");return false
	if black_hole!=null:leave_black_hole()
	if arrival_kerr_backdrop!=null:arrival_kerr_backdrop.set_active(false)
	if exoplanet_arrival_view!=null:exoplanet_arrival_view.clear()
	_drop_navigation()
	_create_navigation("solar_departure")
	if journey_map==null:return false
	solar_tour=SolarDeparture.new();_finale_ticks=0
	solar_tour.reviewed=true # R2-INTERLUDE I3: the player reads the crossing review; only its Brake ends it
	solar_tour.deferred_commit=true
	_attitude_stop=-99;_attitude_pending=-99;_attitude_mode=""
	var initial_heading:Dictionary=journey_sim.world.ship.heading
	tour_attitude.reset(ShipFrame.ship_basis(PackedFloat64Array([initial_heading.x,initial_heading.y,initial_heading.z])))
	camera.attitude_basis=tour_attitude.current.duplicate()
	if not solar_tour.attach(journey_sim,journey_map.catalogue):
		refuse("The guided voyage could not attach to the new session.");solar_tour=null;return false
	solar_tour.pin_destinations(sky.starfield)
	journey_map.guided_read_only=true
	sky_state="live";note("Guided voyage: Earth to Aldebaran. P pauses, N skips a dwell, K skips a stage.")
	_apply_journey_world();close_navigation() # the tour's own turns cue the sky views (R2-CAMERA C2)
	return true
## The normal navigation session and its window, gone (a guided tour or the Sgr A* demo replaces them).
func _drop_navigation() -> void:
	if escape_controller!=null:
		escape_controller.abort();escape_controller=null
	if consoles != null and consoles.command.visible: consoles.command.screen_host.release_navigation()
	if journey_sim!=null:journey_sim.stop()
	if navigation_window!=null:
		remove_child(navigation_window);navigation_window.queue_free()
	journey_sim=null;journey_map=null;navigation_window=null;solar_tour=null
	camera.attitude_basis=PackedFloat64Array() # the attitude belongs to the session that set it (AC-V13)
	if ai_session!=null:ai_session.queue_free();ai_session=null
	if consoles!=null:consoles.archive_ask.abandon() # the question's session is gone
func close_navigation() -> void:
	if navigation_window==null:return
	journey_map.close_observation()
	journey_map.set_survey_context(false)
	journey_map.close_commit_dialog();navigation_window.hide()
	get_window().grab_focus()
	# Outside the helm the map plans nothing (NT1): it rests in chart mode; any commit the
	# helm already queued still goes out on the next tick.
	# A chair tab change is display-only: a deliberate selection already waiting for the
	# next tick remains pending. The hidden window cannot receive player input.
	if journey_map.mode=="helm" and not (consoles != null and consoles.command.visible):journey_map.set_mode("chart")
func _navigation_input(event: InputEvent) -> void:
	# Record the prior view before a shortcut can handle the press or hide the chart.
	navigation_input_started.emit(event, navigation_window)
	if consoles != null and consoles.dispatch_shortcut(event):
		navigation_window.set_input_as_handled()
		return
	if consoles != null and consoles.command.visible and consoles.command.key(event):
		navigation_window.set_input_as_handled()
		return
	if consoles != null and consoles.strategy_dock != null and consoles.strategy_dock.key(event, true):
		navigation_window.set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_navigation_key(event.physical_keycode)

## Keys inside the map window: M / Esc close the chart; at the helm E / Esc step back (an
## armed press-twice confirm backs out first). V, J, H stay instant.
func _navigation_key(key: int) -> void:
	if journey_map==null:return
	if key==KEY_ESCAPE and journey_map.close_observation():return
	if key==KEY_ESCAPE and journey_map.armed:journey_map.disarm();return
	if key==KEY_ESCAPE and journey_map.dialog.visible:journey_map.close_commit_dialog();return
	if key==KEY_ESCAPE and journey_map.reason_card_sheet.visible:journey_map.reason_card_sheet.hide();return
	if journey_map.mode=="chart":
		if key in [KEY_M,KEY_ESCAPE]:close_navigation()
	elif key in [KEY_E,KEY_ESCAPE]:
		if consoles.focused=="navigation":consoles.leave()
		else:close_navigation()
	if key==KEY_V:toggle_auto_view()
	if key==KEY_P:toggle_tour_pause()
func open_identified_star(id: String) -> void:
	if _open_observation_host():
		journey_map.close_observation()
		if not journey_map.focus_object({"kind":"catalogue","id":id}, true):
			journey_map.open_observation({"kind":"catalogue","id":id}, "archive")
func open_telescope_reference(reference: Dictionary) -> void:
	if _open_observation_host():
		journey_map.set_observer_context(sky_world, sky.system_view)
		journey_map.open_observation(reference)
func _open_observation_host() -> bool:
	if black_hole != null:
		refuse("The star chart is unavailable at Sgr A*.")
		return false
	if journey_map == null: open_chart()
	elif consoles != null and consoles.command.visible:
		if consoles.command.selected != "navigation": consoles.command.select_system("navigation")
	elif not navigation_window.visible: _place_navigation(Rect2())
	return journey_map != null
func journey_tick() -> bool:
	if journey_map==null:return false
	if journey_sim.contact_order_pending:return true
	var late_before := journey_sim.late_skips
	if escape_controller!=null and escape_controller.is_active():
		var player_committing:bool=journey_map._queue.any(func(q:Dictionary)->bool:return str(q.get("k",""))=="commit")
		if player_committing:
			escape_controller.abort()
		elif navigation_window!=null and navigation_window.visible:
			var map_ok:bool=journey_map.tick()
			if not map_ok:
				refuse("Navigation step failed: "+journey_sim.last_error);return false
			if journey_sim.late_skips != late_before:return true
			_apply_journey_world()
			return true
		else:
			var esc_ok:bool=escape_controller.step()
			if not esc_ok:
				refuse("Escape navigation step failed: "+escape_controller.failed);return false
			journey_map.refresh()
			_apply_journey_world()
			return true
	var was_committed:=live_journey
	var ok:bool=solar_tour.step() if solar_tour!=null else journey_map.tick()
	if not ok:
		refuse("Navigation step failed: "+journey_sim.last_error);return false
	# No world or tour time advanced at a skipped boundary. In particular,
	# counting it as a finale tick could leave the last stop early.
	if journey_sim.late_skips != late_before:return true
	if solar_tour!=null:journey_map.refresh()
	_apply_journey_world()
	_show_interlude()
	if solar_tour!=null and solar_tour.complete and not live_journey and _finale_tick():return true # the guided finale: the tour handed over
	if live_journey and not was_committed:
		leg_from=last_stop
		if arrival_kerr_backdrop!=null and arrival_kerr_backdrop.is_active():
			if journey_auto_tick:arrival_kerr_backdrop.dismiss_receding(1.8)
			else:arrival_kerr_backdrop.set_active(false)
		if exoplanet_arrival_view!=null and exoplanet_arrival_view.is_active():
			exoplanet_arrival_view.clear()
		if consoles == null or not consoles.command.visible:
			if consoles!=null and consoles.focused=="navigation":consoles.leave() # watch the departure
			else:close_navigation()
			director.sky("sky_forward",true) # a chair session remains under the captain's control
	if was_committed and not live_journey and solar_tour==null:
		last_stop=stop_name()
		_on_non_sol_arrival_visuals(journey_sim.world if journey_sim!=null else sky_world)
	return true
## The free-navigation stop's display name: the catalogue name of the plan's target.
func stop_name() -> String:
	var id:=""
	var plan=journey_sim.world.get("journey",{}).get("plan") if journey_sim!=null else null
	if plan is Dictionary and plan.get("target") is Dictionary:id=str(plan.target.get("id",""))
	if star_identification!=null and star_identification.info.names.has(id):return star_identification.info.display_name(id)
	if plan is Dictionary and plan.get("hold") is Dictionary:
		for b:Dictionary in journey_sim.world.get("system",{}).get("bodies",[]):
			if b.get("id","")==str(plan.hold.get("body","")):return body_name(b,star_identification.info.names if star_identification!=null else {})
	return star_identification.info.display_name(id) if star_identification!=null and not id.is_empty() else (id if not id.is_empty() else "last stop")
## D-41 / R2-INTERLUDE I3: the crossing review, over the live cruise sky while the interlude is on
## (the progress view between chunks, the Hold page while a hold is open, the pages once it is
## over). It steps aside while the captain is at the Crew console.
func _show_interlude() -> void:
	if crossing_review == null:return
	var card:CardInterlude=solar_tour.interlude as CardInterlude if solar_tour!=null else null
	var chair:bool=consoles!=null and consoles.command.visible
	crossing_review.visible=card!=null and (consoles.focused=="voyage" if chair else not (consoles!=null and consoles.focused=="crew"))
	_interlude_canvas.layer=15 if chair else 12
	# C2 interlude hold: Sky forward behind the review, still while it is open.
	if crossing_review.visible and not chair and not director.hold:
		if director.walk_level():director.hold=director.walk("bow",true,true) # Bow behind the review (the journey ahead)
		else:
			director.sky("sky_forward",true,true);director.hold=director.situation=="sky_forward" or director._pending=="sky_forward"
	elif not crossing_review.visible and director.hold:director.hold=false
	if crossing_review.visible:
		if consoles!=null and consoles.crew_console!=null:crossing_review.ai_text=consoles.crew_console.ai_text
		var view:=hud_view()
		# I4: once the crossing is over, the Archive is asked for its telling (live AI with a key only).
		archive_narration.maybe_open(view,ai_session.relay if ai_session!=null else null,card.crossed())
		crossing_review.show_review(view,card.crossed())
		_play_archive_voice()
## I4: the telling's voice, once per crossing, when its clip is in the cache.
func _play_archive_voice() -> void:
	if archive_narration.voice.is_empty() or _voice_played == archive_narration.crossing or ai_session == null: return
	var path := archive_narration.voice_path(ai_session.cache)
	if path.is_empty(): return
	_voice_played = archive_narration.crossing
	archive_voice.stream = AudioStreamWAV.load_from_buffer(FileAccess.get_file_as_bytes(path))
	if archive_voice.stream != null: archive_voice.play()
## The Hold page's "Answer at the Crew console": the captain goes to it (the review waits).
func _review_open_crew() -> void:
	if consoles==null:return
	if consoles.command.visible:consoles.command.select_system("crew")
	else:consoles.go_to("crew");consoles.use("crew","open")
	_show_interlude()
## Skip to the next stage of the leg (labelled; the sim is stepped exactly to the boundary).
func skip_stage() -> void:
	if solar_tour!=null and solar_tour.skip_stage():_apply_journey_world();_show_interlude()
func continue_interlude() -> bool:
	if solar_tour!=null and solar_tour.interlude is CardInterlude:
		(solar_tour.interlude as CardInterlude).finish();return true
	return false
static func _shallow_sky_world(src:Dictionary)->Dictionary:
	var out:Dictionary=src.duplicate(false)
	var clk:Variant=src.get("clock")
	if clk is Dictionary:out["clock"]=(clk as Dictionary).duplicate(false)
	var ship_v:Variant=src.get("ship")
	if ship_v is Dictionary:
		var ship_c:Dictionary=(ship_v as Dictionary).duplicate(false)
		var pos_v:Variant=ship_c.get("pos")
		if pos_v is Dictionary:ship_c["pos"]=(pos_v as Dictionary).duplicate(false)
		var hd_v:Variant=ship_c.get("heading")
		if hd_v is Dictionary:ship_c["heading"]=(hd_v as Dictionary).duplicate(false)
		out["ship"]=ship_c
	var cons_v:Variant=src.get("consequence")
	if cons_v is Dictionary:out["consequence"]=(cons_v as Dictionary).duplicate(false)
	var sys_v:Variant=src.get("system")
	if sys_v is Dictionary:
		var sys_c:Dictionary=(sys_v as Dictionary).duplicate(false)
		var bodies_v:Variant=sys_c.get("bodies")
		if bodies_v is Array:
			var bodies_src:Array=bodies_v as Array
			var bodies_c:Array=[]
			bodies_c.resize(bodies_src.size())
			for i in bodies_src.size():
				var row_v:Variant=bodies_src[i]
				if row_v is Dictionary:
					var row_c:Dictionary=(row_v as Dictionary).duplicate(false)
					var rk_v:Variant=row_c.get("rel_km")
					if rk_v is Dictionary:row_c["rel_km"]=(rk_v as Dictionary).duplicate(false)
					var sd_v:Variant=row_c.get("sun_dir")
					if sd_v is Dictionary:row_c["sun_dir"]=(sd_v as Dictionary).duplicate(false)
					bodies_c[i]=row_c
				else:
					bodies_c[i]=row_v
			sys_c["bodies"]=bodies_c
		out["system"]=sys_c
	return out
func _apply_journey_world()->void:
	var escape_active:bool=escape_controller!=null and escape_controller.is_active()
	var was_committed:=live_journey
	live_journey=false if escape_active else (journey_map.journey_state()=="committed")
	if live_journey or was_committed or sky_state=="live" or escape_active:
		sky_state="live"
		sky_world=_shallow_sky_world(journey_sim.world) if escape_active else journey_sim.world.duplicate(true)
		var h:Dictionary=sky_world.ship.heading
		camera.heading=PackedFloat64Array([h.x,h.y,h.z])
		if escape_active and escape_controller.has_custom_attitude():
			camera.attitude_basis=escape_controller.current_attitude_basis()
		elif solar_tour!=null and live_journey:
			tour_attitude.reset(ShipFrame.ship_basis(camera.heading))
			camera.attitude_basis=tour_attitude.current.duplicate()
		elif solar_tour==null and black_hole==null:
			camera.attitude_basis=PackedFloat64Array()
		sky.apply(sky_world);_sync_observer()
		if arrival_kerr_backdrop!=null:
			if escape_active and escape_controller.has_custom_attitude() and arrival_kerr_backdrop.is_active():
				arrival_kerr_backdrop.set_sky_direction(escape_controller.current_hole_dir_world(), escape_controller.current_spin_axis_world())
			arrival_kerr_backdrop.apply_sky_guards()
	if journey_map != null:journey_map.set_observer_context(sky_world, sky.system_view)
## view: the developer free camera's first-person look at the turn's end (tilt deg, yaw rad).
func _begin_tour_turn(target:PackedFloat64Array,view:Vector2,mode:String)->void:
	tour_attitude.turn_to(target,3.)
	_attitude_mode=mode
	solar_tour.attitude_hold=true
	# R2-CAMERA C2: the player camera is cued, never turned. Tools and the developer free camera
	# (the director overridden) keep the old first-person turn.
	if director.overridden:
		_tour_view_from=Vector2(camera.tilt,camera.yaw)
		_tour_view_to=view
		_tour_view_elapsed=0.;_tour_view_active=true
	elif mode=="departure" and not (consoles!=null and consoles.command.visible):director.sky("sky_forward",true)
func _update_tour_attitude(delta:float)->void:
	if solar_tour==null or benchmark.running:return
	if solar_tour.paused:return
	if solar_tour.pending_index>=0:
		if _attitude_pending!=solar_tour.pending_index:
			_attitude_pending=solar_tour.pending_index
			var h:Dictionary=solar_tour.pending_heading
			_begin_tour_turn(ShipFrame.ship_basis(PackedFloat64Array([h.x,h.y,h.z])),TOUR_VIEW_DEPARTURE,"departure")
	elif not live_journey and _attitude_stop!=solar_tour.leg_index:
		_attitude_stop=solar_tour.leg_index
		var id:String="earth" if solar_tour.leg_index<0 else solar_tour.itinerary[solar_tour.leg_index].id
		var held_body:String=str(sky_world.get("journey",{}).get("plan",{}).get("hold",{}).get("body",""))
		for body:Dictionary in sky_world.get("system",{}).get("bodies",[]):
			if body.id==id or body.id==held_body or str(body.get("catalogue_id",""))==id:
				var v:Dictionary=body.rel_km
				_begin_tour_turn(Attitude.side_basis(PackedFloat64Array([v.x,v.y,v.z])),TOUR_VIEW_STOP,"stop")
				break
	tour_attitude.advance(delta)
	camera.attitude_basis=tour_attitude.current.duplicate()
	if _tour_view_active:
		_tour_view_elapsed=minf(3.,_tour_view_elapsed+maxf(delta,0.))
		var t:float=_tour_view_elapsed/3.;t=t*t*(3.-2.*t)
		camera.tilt=lerpf(_tour_view_from.x,_tour_view_to.x,t)
		camera.yaw=lerp_angle(_tour_view_from.y,_tour_view_to.y,t)
		if _tour_view_elapsed>=3.:_tour_view_active=false
	if not tour_attitude.turning() and not _attitude_mode.is_empty():
		var finished:=_attitude_mode;_attitude_mode=""
		solar_tour.attitude_hold=false
		if finished=="stop" and not director.overridden and not (consoles!=null and consoles.command.visible):director.sky("sky_side",true) # C2 cue: the body beyond the rail
		if finished=="departure":
			if solar_tour.commit_prepared():_apply_journey_world()
			else:refuse("Tour departure failed: "+solar_tour.failed)
## R1-SHIP-UI (D-56) U1/U2: the HUD's view and its contextual cards. Every value the strip and
## the cards show is a DisplayBinding on this view: the sim's world, plus a "hud" section of
## lines formatted from sim fields (where, distance, speed, the gravity lines) and "client"
## (the live pacing rate, shown as the transit card's warp; there is no warp control).
const PHASE_WORDS := {"at_rest":"at rest","boosting":"ACCELERATING","cruising":"CRUISE","braking":"BRAKING","approaching":"FINAL APPROACH"}
var _hud_phase := ""
var _hud_state := ""
var _hud_session: Object = null
var _unlocked_seen: Array = []
var _monitor_refresh_accum := 0.10
func hud_view() -> Dictionary:
	var world: Dictionary = sky_world if sky_world is Dictionary else {}
	var view := world.duplicate(false)
	var ship: Dictionary = world.get("ship", {})
	var hud := {
		"where": where_text(),
		"speed": speed_text(ship) if float(ship.get("beta", 0.0)) > 0.0 else "",
		"home_caption": "home (far-away)" if black_hole != null else "Earth",
		"eta": "",
		"progress": 0.0,
	}
	if black_hole != null:
		var g: Dictionary = black_hole.gr()
		hud["distance"] = "r = %s r_s" % BlackHoleVisit.r_text(float(g.get("r", 0.0)))
		var lines := BlackHoleVisit.hud_lines(g)
		var gravity := {}
		for i in lines.size(): gravity[str(i)] = lines[i]
		hud["gravity"] = gravity
	elif escape_controller != null and escape_controller.is_active():
		hud["where"] = escape_controller.short_where_text()
		hud["distance"] = escape_controller.distance_hud_text(world)
		hud["eta"] = escape_controller.eta_hud_text(strategy_pace_mult)
		hud["progress"] = escape_controller.progress_fraction()
		hud["suppress_toast_cards"] = true
	else:
		var dworld := world
		if sky_state != "live": # a review snapshot: where the ship is, not its frozen plan
			dworld = world.duplicate(false); dworld.erase("journey")
		hud["distance"] = distances_text(dworld, solar_tour, star_identification.info.names if star_identification != null else {}, leg_from)
		if live_journey:
			if is_time_paused():
				hud["eta"] = "PAUSED"
			else:
				var course_v: Variant = world.get("course")
				var ship_left := float((course_v as Dictionary).get("ship_years_left", 0.0)) if course_v is Dictionary else 0.0
				if ship_left <= 0.0:
					var cons_v: Variant = world.get("consequence")
					ship_left = float((cons_v as Dictionary).get("phase_remaining_yr", 0.0)) if cons_v is Dictionary else 0.0
				var rate := (journey_map.pacing.rate if journey_map != null else 0.0) * maxf(1.0, strategy_pace_mult)
				if ship_left > 0.0 and rate > 1.0e-12:
					hud["eta"] = "ETA " + ErgosphereEscapeController.format_wait_s(clampf(ship_left / rate, 0.0, 35999.0))
			var prog_cons_v: Variant = world.get("consequence")
			hud["progress"] = clampf(float((prog_cons_v as Dictionary).get("progress", 0.0)) if prog_cons_v is Dictionary else 0.0, 0.0, 1.0)
	view["hud"] = hud
	view["client"] = {"warp": journey_map.pacing.rate if journey_map != null else 0.0}
	# R2-INTERLUDE I3: the crossing review's leg (the itinerary's name for the plan's target).
	if solar_tour != null and solar_tour.interlude != null:
		view["review"] = {"leg": solar_tour.leg_name(), "target": solar_tour.leg_name()}
	return view
## The strip's where / phase slot.
func where_text() -> String:
	var ship: Dictionary = sky_world.get("ship", {}) if sky_world is Dictionary else {}
	var phase := str(ship.get("phase", ""))
	var word: String = PHASE_WORDS.get(phase, phase.to_upper())
	if black_hole != null:
		var g: Dictionary = black_hole.gr()
		return "Sgr A* · " + {"hover": "hovering", "orbit": "orbiting", "approach": "approaching"}.get(str(g.get("mode", "")), str(g.get("mode", "")))
	if escape_controller != null and escape_controller.is_active():
		return escape_controller.short_where_text()
	if solar_tour != null:
		if solar_tour.interlude != null: word = "CRUISE INTERLUDE"
		if not live_journey and solar_tour.leg_index < 0: return "Earth standoff · guided voyage ready"
		return ("→ %s · %s" if live_journey else "%s · %s") % [solar_tour.leg_name(), word]
	if sky_state != "live":
		return "Review snapshot · " + ("cruise" if sky_state == "cruise" else "at rest")
	if live_journey:
		return "→ %s · %s%s" % [stop_name(), word, " · PAUSED" if journey_map!=null and journey_map.paused else ""]
	return ("Near Earth" if last_stop == "Earth" else last_stop) + " · at rest" + (" · PAUSED" if journey_map!=null and journey_map.paused else "")
## The view tag: one word (details in Tab), plus the camera when it is not the captain's eye.
func view_tag_text() -> String:
	var t := "AUTO" if sky.system_view.body_fader else "REALISTIC"
	if free_camera_on(): t += " · FREE CAMERA"
	elif camera_mode == "player" and not director.overridden: t += " · " + level_name()
	elif camera_mode == "player" and camera.pullback > 0.01: t += " · third-person camera"
	if active_level == 1: t += " · lower deck"
	return t
func walk_for_level(id: String) -> WalkArea:
	return walk_bridge if id=="bridge" else (walk_lower if id=="commons" else null)

func active_stage_id() -> String:
	return str(director.stage_at("commons" if active_level==1 else "bridge",avatar_pos).get("id","")) if director!=null else ""
func level_context() -> Dictionary:
	var lower:=active_level==1
	return {"id":"commons" if lower else "bridge","name":"Commons" if lower else "Bridge","stage":active_stage_id(),
		"view":str(director.deck_view) if director!=null else "bow","legacy_views":false,
		"can_walk_to_lift":not lower or absf(avatar_pos.y-57.0)<=WalkArea.STEP_M,
		"route_hint":level_runtime.route_hint() if lower and level_runtime!=null else ""}

func _update_hud(delta: float, details: String) -> void:
	if ship_hud != null and ship_hud.has_method("set_top_right_gutter"):
		var has_ai_badge := (ai_session != null and ai_session.indicator != null and ai_session.indicator.visible)
		ship_hud.set_top_right_gutter(204.0 if has_ai_badge else 0.0)
	var view := hud_view()
	ship_hud.set_level_context(level_context())
	ship_hud.details.text = details
	ship_hud.set_view_tag(view_tag_text())
	_update_cards(view)
	if crossing_review != null and crossing_review.visible: crossing_review.refresh(view) # the numbers this frame's HUD shows
	_place_interlude()
	# While the crossing review is open the waiting line owns the bottom centre: no console prompt under it
	# (#277 review: "Voyage console · E use" was drawn over "Press Enter to read on").
	var prompt:String="" if crossing_review!=null and crossing_review.visible else consoles.prompt_text()
	if prompt.is_empty() and active_level==1 and level_runtime!=null:prompt=level_runtime.route_hint()
	if director!=null and not director.cue_prompt.is_empty(): # C2: a cue under reduced motion is a prompt (10 s)
		prompt=director.cue_prompt+(" · "+prompt if not prompt.is_empty() else "")
	ship_hud.set_prompt(prompt)
	ship_hud.advance(delta)
	ship_hud.update(view)
	var reading_survey := consoles.reading_survey()
	ship_hud.column.visible = not (reading_survey or body_closeup_open())
	if reading_survey or body_closeup_open():
		ship_hud.set_prompt("")
	consoles.refresh_view(view) # R3-EARTH-LINK EL3: the comms panes from this frame's view
	var esc_busy := escape_controller != null and escape_controller.is_active()
	_monitor_refresh_accum += delta
	if not esc_busy or _monitor_refresh_accum >= 0.10:
		_monitor_refresh_accum = 0.0
		_refresh_monitors(view)
## A new sim session (navigation, the guided voyage, Sgr A*): its cards start clean, and
## what it opens with (its own world's unlocks, phase, journey state) is not news.
func _reset_hud_session() -> void:
	if ship_hud == null: return
	_hud_session = black_hole if black_hole != null else journey_sim
	var w: Dictionary = black_hole.sim.world if black_hole != null else (journey_sim.world if journey_sim != null else {})
	for id in ["arrival", "refusal", "unlock"]: ship_hud.hide_card(id) # about the session that ended
	var u: Variant = GalaxyMap.field_value(w, "consequence.archive.unlocked")
	_unlocked_seen = u.duplicate() if u is Array else []
	_hud_phase = str(GalaxyMap.field_value(w, "ship.phase"))
	_hud_state = str(GalaxyMap.field_value(w, "journey.state"))
	ship_hud.reset_medium(w)

## I on empty forward sky is information only: no intent, hold or deadline.
func show_medium_at(point: Vector2) -> bool:
	if not IsmHud.supported(hud_view()) or star_identification.suppressed: return false
	if not Rect2(Vector2.ZERO, ship_hud.size).has_point(point): return false
	if ship_hud.strip.get_global_rect().has_point(point) or ship_hud.column.get_global_rect().has_point(point) or ship_hud.corner.get_global_rect().has_point(point) or ship_hud.tab_panel.visible: return false
	if not star_identification.at_point(point).is_empty(): return false
	var pixel: Vector2 = (get_viewport().get_stretch_transform() * ship_hud.get_global_transform_with_canvas()) * point
	var ray := camera.project_ray_normal(pixel)
	var observed: Vector3 = camera.to_sky_direction(ray, camera.heading)
	if observed.dot(sky.heading_world) <= 0.0: return false
	if not sky_only:
		star_identification.occlusion.refresh(camera)
		if star_identification.occlusion.blocked(camera.global_position, ray): return false
	if sky.system_view != null and sky.system_view.visible and sky.system_view.occludes_direction(PackedFloat64Array([observed.x, observed.y, observed.z])): return false
	return ship_hud.show_medium_here(hud_view())
## Cards by their §A2 triggers. Every card here only shows; none changes game state.
func _update_cards(view: Dictionary) -> void:
	if (black_hole if black_hole != null else journey_sim) != _hud_session: _reset_hud_session()
	var phase := str(GalaxyMap.field_value(view, "ship.phase"))
	var state := str(GalaxyMap.field_value(view, "journey.state"))
	# Transit (M4.3b's readouts in the 3D ship): committed, until arrival.
	if live_journey and black_hole == null:
		if not ship_hud.has_card("transit"):
			ship_hud.show_card("transit", "Transit")
			for r in JourneyHud.ROWS:
				if r[1] in ShipHud.TRANSIT_COMPACT:
					# The 3D ship's warp is the live pacing rate (shown only; no warp control, D-57 Q3).
					ship_hud.card_line("transit", r[0], r[1], "sci ship-yr/real-s" if r[1] == "client.warp" else r[2])
	else:
		ship_hud.hide_card("transit")
	# Brake and final-approach notices (D-46, D-49). R2-INTERLUDE: while the crossing's review waits
	# at the braking boundary (the sim's phase already reads braking) the player has not braked yet,
	# so no notice: the phase is noted only once the interlude is over (the review's Brake).
	var review_waits: bool = solar_tour != null and solar_tour.interlude != null
	var escape_active: bool = escape_controller != null and escape_controller.is_active()
	if phase != _hud_phase and not review_waits:
		if phase == "braking":
			if not (consoles!=null and consoles.command.visible):director.sky("sky_forward", true) # C2 cue
			if not escape_active:
				ship_hud.show_card("notice", "Braking", 8.0)
				_notice_text(JourneyHud.BRAKE_NOTICE)
		elif phase == "approaching":
			if not escape_active:
				ship_hud.show_card("notice", "Final approach", 8.0)
				_notice_text("Final approach to %s" % (solar_tour.leg_name() if solar_tour != null else stop_name()))
	# Arrival: the M4.3a arrival card; dismissed (Enter, Esc, click) or by the next commit.
	if state == "arrived" and _hud_state == "committed" and not consoles.orbital_brief_open():
		ship_hud.hide_card("arrival")
		ship_hud.show_card("arrival", "Arrived")
		var body := ship_hud.card_body("arrival")
		if body.get_child_count() == 0:
			for r in ArrivalCard.ROWS: ship_hud.card_line("arrival", r[0], r[1], r[2])
			ship_hud.card_button("arrival", "Dismiss [Enter]", dismiss_arrival)
	elif state == "committed":
		ship_hud.hide_card("arrival")
	if not review_waits: _hud_phase = phase
	_hud_state = state
	# Gravity (mockup C): the Sgr A* session's sim lines.
	if black_hole != null:
		if not ship_hud.has_card("gravity"):
			ship_hud.show_card("gravity", "Gravity · Sgr A*")
			for i in BlackHoleVisit.hud_lines(black_hole.gr()).size():
				var b := DisplayBinding.new().bind("hud.gravity.%d" % i, "text")
				b.add_theme_font_size_override("font_size", 12);b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				b.custom_minimum_size.x = ship_hud.card_width() - 20.0
				ship_hud.card_body("gravity").add_child(b)
			ship_hud._bindings_dirty = true
	else:
		ship_hud.hide_card("gravity")
	# Tour: leg, stage, dwell left, PAUSED, and the instant pacing buttons (D-57 Q3).
	if solar_tour != null:
		if not ship_hud.has_card("tour"):
			ship_hud.show_card("tour", "Guided voyage")
			ship_hud.card_text("tour", "tour", "")
			ship_hud.card_button("tour", "Pause [P]", toggle_tour_pause).name = "Pause"
			ship_hud.card_button("tour", "Skip dwell", skip_dwell).name = "SkipDwell"
			ship_hud.card_button("tour", "Skip stage [K]", skip_stage).name = "SkipStage"
		ship_hud.set_card_value("tour", tour_line())
		var row: Node = ship_hud.card_body("tour").get_node_or_null("Buttons")
		if row != null:
			(row.get_node("Pause") as Button).text = "Resume [P]" if solar_tour.paused else "Pause [P]"
			(row.get_node("SkipDwell") as Button).disabled = live_journey or solar_tour.attitude_hold or solar_tour.pending_index >= 0 # at the final stop it goes to Sgr A*
			(row.get_node("SkipStage") as Button).disabled = not live_journey or solar_tour.paused or solar_tour.attitude_hold
	else:
		ship_hud.hide_card("tour")
	# I3: the chip names the review; it dismisses nothing (only the review's Brake does, G1).
	if crossing_review != null and crossing_review.visible:
		if not ship_hud.has_card("interlude"):
			ship_hud.show_card("interlude", "Crossing review")
	else:
		ship_hud.hide_card("interlude")
	# Archive unlocks (the codex's toast, moved into the stack).
	var u: Variant = GalaxyMap.field_value(view, "consequence.archive.unlocked")
	if u is Array and u.size() > _unlocked_seen.size():
		var titles := PackedStringArray()
		_ensure_codex()
		for id in u:
			if not _unlocked_seen.has(id): titles.append(codex._title_of(id))
		_unlocked_seen = u.duplicate()
		ship_hud.show_card("unlock", "New in the Archive", 10.0)
		if ship_hud.card_body("unlock").get_child_count() == 0: ship_hud.card_text("unlock", "unlock", "")
		ship_hud.set_card_value("unlock", "%s, at the Archive terminal" % ", ".join(titles))
## dev.31 (Mark): when the game waits on the player, one centred line says what to press. R2-CAMERA:
## players have no look, so the line names only the key (the developer free camera adds its look).
func _update_wait_hint() -> void:
	var text := ""
	if crossing_review != null and crossing_review.visible:
		var card: CardInterlude = solar_tour.interlude as CardInterlude if solar_tour != null else null
		if crossing_review.current() == "hold":
			text = "Answer the crew or resume the crossing to go on"
		elif card != null and card.crossed():
			text = ("Press Enter to brake" if crossing_review.last_page() else "Press Enter to read on")
		# R2-CAMERA: players have no mouse look; only the developer free camera names it.
		if text != "" and free_camera_on(): text += " · right-drag to look around"
	elif ship_hud != null and ship_hud.has_card("arrival"):
		text = "Press Enter to continue" + (" · move the mouse to look around" if free_camera_on() else "")
	wait_hint.text = text
	wait_hint.visible = text != ""
	if wait_hint.visible and ship_hud != null:
		wait_hint.size = Vector2(ship_hud.size.x, 0)
		wait_hint.position = Vector2(0, ship_hud.size.y - ShipHud.MARGIN - wait_hint.get_combined_minimum_size().y)
## The crossing review sits in the space left of the card column, below the strip, so the stack
## (tour, transit) stays readable beside it. One size for every page, 3:2 (CrossingReview.ASPECT, the
## home picture's; as wide as CrossingReview.WIDTH and the room allow; a longer page scrolls), so the
## home picture covers the panel uncropped and the dots and the page buttons stay put.
var _interlude_canvas: CanvasLayer
func _place_interlude() -> void:
	if crossing_review == null or not crossing_review.visible: return
	if consoles!=null and consoles.command.visible:
		consoles.command.screen_host.sync_layers()
		ChairReadingViewport.fit(crossing_review, consoles.command.content_rect().grow(-8.))
		return
	ChairReadingViewport.restore(crossing_review)
	var left: float = ship_hud.column.position.x - ShipHud.MARGIN
	var top: float = ship_hud.strip_bottom() + 8.0
	var room_h: float = maxf(200.0, ship_hud.size.y - top - 2.0 * ShipHud.MARGIN)
	var w: float = minf(minf(CrossingReview.WIDTH, left - 2.0 * ShipHud.MARGIN), room_h * CrossingReview.ASPECT)
	var h: float = w / CrossingReview.ASPECT
	crossing_review.custom_minimum_size = Vector2(w, h)
	crossing_review.reset_size()
	crossing_review.position = Vector2(maxf(ShipHud.MARGIN, (left - crossing_review.size.x) * 0.5), maxf(top, (ship_hud.size.y - crossing_review.size.y) * 0.5))
func _notice_text(text: String) -> void:
	if ship_hud.card_body("notice").get_child_count() == 0: ship_hud.card_text("notice", "notice", "")
	ship_hud.set_card_value("notice", text)
## The tour card's line: leg, stage, dwell left, PAUSED.
func tour_line() -> String:
	var ship: Dictionary = sky_world.get("ship", {}) if sky_world is Dictionary else {}
	var stage: String = "cruise interlude" if solar_tour.interlude != null else str(PHASE_WORDS.get(str(ship.get("phase", "")), "")).to_lower()
	var parts := PackedStringArray()
	if solar_tour.pending_index >= 0 or solar_tour.attitude_hold: parts.append("turning to " + solar_tour.pending_name if solar_tour.pending_index >= 0 else "attitude turn")
	elif live_journey: parts.append("→ %s · %s" % [solar_tour.leg_name(), stage])
	elif solar_tour.complete: parts.append("At %s · final stop next: Sgr A* in %.0f s" % [solar_tour.leg_name(), maxf(0.0, (finale_ticks_total() - _finale_ticks) / SolarDeparture.TICK_HZ)])
	else: parts.append("At %s · next stop in %.0f s" % [solar_tour.leg_name(), solar_tour.dwell_left])
	if solar_tour.leg_index >= 0: parts.append("Leg %d of %d" % [solar_tour.leg_index + 1, solar_tour.itinerary.size()])
	if solar_tour.skips > 0: parts.append("skipped %d stage%s" % [solar_tour.skips, "" if solar_tour.skips == 1 else "s"])
	if solar_tour.paused: parts.append("PAUSED")
	return " · ".join(parts)
func refuse(text: String) -> void:
	caption = text
	if ship_hud == null: return
	ship_hud.show_card("refusal", "Not now", 8.0)
	if ship_hud.card_body("refusal").get_child_count() == 0: ship_hud.card_text("refusal", "refusal", "")
	ship_hud.set_card_value("refusal", text)
func note(text: String) -> void:
	caption = text
	if ship_hud == null: return
	ship_hud.show_card("notice", "Ship's log", 8.0)
	_notice_text(text)
func dismiss_arrival() -> void:
	ship_hud.hide_card("arrival")
	_sync_pointer()
## P and the details button: pause or resume presentation time (pacing; D-57 Q3).
func toggle_tour_pause() -> void:
	if solar_tour != null: solar_tour.paused = not solar_tour.paused
	elif escape_controller != null and escape_controller.is_active():
		escape_controller.toggle_pause()
	elif journey_map!=null:
		journey_map.paused=not journey_map.paused
		if not consoles.reading_survey():
			note("Time paused [P]. The ship keeps its course; resume to reach the stop before changing destination." if journey_map.paused else "Time resumed [P].")
	else:
		_strategy_paused = not _strategy_paused
	if consoles != null and consoles.strategy_dock != null: consoles.strategy_dock.refresh()
func is_time_paused() -> bool:
	if solar_tour != null: return bool(solar_tour.paused)
	if escape_controller != null and escape_controller.is_active(): return bool(escape_controller.paused)
	if journey_map != null: return bool(journey_map.paused)
	return _strategy_paused
func set_strategy_pace(mult: float) -> float:
	strategy_pace_mult = 4.0 if mult >= 2.0 else 1.0
	if consoles != null and consoles.strategy_dock != null: consoles.strategy_dock.refresh()
	return strategy_pace_mult
func toggle_strategy_pace() -> float:
	return set_strategy_pace(4.0 if strategy_pace_mult < 2.0 else 1.0)
## Wave 5 Track 1: 1-click Bridge <-> Commons deck switch without walking 30 m to the lift.
func switch_deck(target_level: int = -1) -> bool:
	if benchmark.running or lift == null or lift.stops.size() < 2: return false
	if consoles != null and consoles.command != null and consoles.command.visible: consoles.command.close()
	if seated(): stand_chair()
	if consoles != null and not consoles.focused.is_empty(): consoles.leave()
	elif navigation_window != null and navigation_window.visible: close_navigation()
	if lift.travelling():
		lift.skip()
		if consoles != null and consoles.strategy_dock != null: consoles.strategy_dock.refresh()
		return true
	var dest_level: int = (1 if active_level == 0 else 0) if target_level < 0 else target_level
	if dest_level == active_level or dest_level < 0 or dest_level >= lift.stops.size(): return false
	var dest_id := str(lift.stops[dest_level].id)
	if walk_for_level(dest_id) == null: return false
	if consoles != null: consoles.cancel_walk()
	var board_pt := Lift.BOARD_POINT
	board_pt.y = float(lift.stops[active_level].z_m)
	avatar_pos = board_pt
	_anim_pos = avatar_pos
	if not lift.board(dest_id): return false
	lift.skip()
	_anim_pos = avatar_pos
	if avatar.get_parent() == geometry: avatar.position = avatar_pos
	if level_runtime != null: level_runtime.set_active(active_level == 1)
	_sync_observer()
	if consoles != null and consoles.strategy_dock != null: consoles.strategy_dock.refresh()
	return true
## The tour card's Skip dwell: the itinerary's own next leg comes forward (pacing).
func skip_dwell() -> bool:
	if solar_tour != null and solar_tour.complete and not live_journey: return start_guided_finale() # the final stop: Sgr A* now
	if solar_tour == null or live_journey or not solar_tour.prepare_next(): return false
	_apply_journey_world()
	return true
func toggle_confirm_mode() -> void:
	confirm_mode = "twice" if confirm_mode == "hold" else "hold"
	confirm_button.text = "Confirm decisions: " + ("press twice" if confirm_mode == "twice" else "hold")
	if menu_return:
		var gs := GameSettings.new(); gs.dir = settings_dir; gs.load_settings(); gs.confirm_mode = confirm_mode; gs.save_settings()
## Tab "Walk to": walk to a station along the walk mesh at the shared pace; WASD takes over.
func walk_to(station: String) -> bool:
	if active_level==1 and level_runtime!=null:
		if absf(avatar_pos.y-57.)>WalkArea.STEP_M:
			note(level_runtime.route_hint());return false
		var full_walk:=walk
		walk=walk_lower.floor_view(57.)
		var accepted: bool=consoles.walk_to(station)
		walk=full_walk
		return accepted
	return consoles.walk_to(station)
## R3-COMMS-V2 CV6: the monitors follow this frame's view and the comms station's setting.
func _refresh_monitors(view: Dictionary) -> void:
	var cs: CommsStation = consoles.comms_station if consoles != null else null
	var rx: bool = cs.feed.receiver if cs != null else true
	# The bed from the frame's sim fields, from the start and after the station closes; while the station
	# is open its held bed leads (the taps are shared, so the two never fight).
	var bed: String = str(cs.feed.home_sound.get("cue", "")) if cs != null and cs.is_visible_in_tree() else EarthFeed.bed_of(view)
	for m: BridgeMonitor in monitors:
		m.refresh(view, rx, bed)
## The bridge consoles (R1-SHIP-UI U3): stations from ship.glb, use points, prompt, panels.
func _consoles_setup() -> void:
	consoles = ShipConsoles.new(); add_child(consoles); consoles.setup(self)
	# R3-COMMS-V2 CV6: the bridge's ambient monitors (the manifest's monitors, wall R on the bow rail)
	var mons: Variant = manifest.get("monitors", {})
	if mons is Dictionary:
		var spec: Dictionary = (mons as Dictionary).duplicate()
		spec.erase("about")
		monitors = BridgeMonitor.build(geometry, spec)
	consoles.used.connect(func(_s:String,_a:String)->void:ship_hud.hint.visible=false)
## The dwell label (§A3): when the view rests 0.5 s, name the star or body at the screen
## centre (the I card's own pick, read only) with its distance and "I · details".
func _update_dwell(delta: float) -> void:
	# Not at Sgr A*: its stars are the Sol sky lensed (design OQ5), so a name and distance mislead.
	if not dwell_on or black_hole!=null or camera_mode!="player" or star_identification==null or star_identification.held or star_identification.suppressed or sky_only or star_identification.card.visible or (crossing_review!=null and crossing_review.visible) or body_closeup_open() or (consoles!=null and consoles.reading_survey()):
		_dwell_done=false;ship_hud.set_dwell("",Vector2.ZERO);return
	var pose:Transform3D=camera.global_transform
	if not pose.is_equal_approx(_dwell_pose):
		_dwell_pose=pose;_dwell_still=0.;_dwell_done=false;ship_hud.set_dwell("",Vector2.ZERO);return
	_dwell_still+=delta
	if _dwell_still>=.5 and not _dwell_done:
		_dwell_done=true
		var centre:=ship_hud.size*.5
		ship_hud.set_dwell(dwell_text_at(centre),centre)
func dwell_text_at(point: Vector2) -> String:
	# Named stars and resolved bodies only: an unnamed catalogue row is the I card's job.
	var hits:Array=star_identification.probe(point).filter(func(h:Dictionary)->bool:return h.has("body") or star_identification.info.names.has(h.id))
	if hits.is_empty():return ""
	var c:Dictionary=hits[0]
	if c.has("body"):return "%s · %s · I details" % [str(c.body.get("name",c.body.get("id",""))),BodyInfo.distance_text(float(c.distance_km))]
	var row:Dictionary=star_identification.info.records.get(c.id,{})
	var pos:Dictionary=sky_world.get("ship",{}).get("pos",{}) if sky_world is Dictionary else {}
	var d:=""
	if row.has("x") and not pos.is_empty():
		d=" · "+distance_text(sqrt(pow(float(row.x)-float(pos.x),2.)+pow(float(row.y)-float(pos.y),2.)+pow(float(row.z)-float(pos.z),2.)))
	return star_identification.info.display_name(c.id)+d+" · I details"

## Speed from the sim's exact fields: beta with as many nines as 1 - beta needs, gamma, km/s.
static func speed_text(ship: Dictionary) -> String:
	var beta: float = float(ship.get("beta", 0.0))
	if beta <= 0.0: return "At rest"
	# The sim emits one_minus_beta in every phase (R1-SHIP-UI AC2); never computed here.
	if not ship.has("one_minus_beta"): return "β %s c" % str(beta)
	var omb: float = float(ship.one_minus_beta)
	var n := -log(maxf(omb, 1e-15)) / log(10.0)
	var digits := clampi(int(round(n)) if absf(n - round(n)) < 1e-9 else int(ceil(n)), 4, 15)
	var km_s := String.num_int64(int(round(beta * 299792.458)))
	var grouped := ""
	for i in km_s.length():
		if i > 0 and (km_s.length() - i) % 3 == 0: grouped += ","
		grouped += km_s[i]
	return ("%." + str(digits) + "fc · γ %s · %s km/s") % [beta, ("%.2f" % float(ship.get("gamma", 1.0))) if float(ship.get("gamma", 1.0)) < 1000.0 else "%.0f" % float(ship.get("gamma", 1.0)), grouped]

## Distances (Mark, 2026-10-06): to the destination (the sim's distance_remaining), from
## the last stop where the leg was committed (plan.departure), and from Earth (the
## system section's Earth, else Sol). Only vector lengths of sim positions, in float64.
## Stopped after a leg (Mark, 2026-10-08: free navigation showed only "from Earth"): at
## the plan's target (the system body standing for it, else its catalogue position), from
## the stop the leg left (when that is not Earth) and from Earth. `names` maps catalogue
## ids to display names; `from_name` names the free-navigation departure ("" = last stop).
static func distances_text(world: Dictionary, tour, names: Dictionary = {}, from_name: String = "") -> String:
	var parts := PackedStringArray()
	var journey: Dictionary = world.get("journey", {})
	var ship: Dictionary = world.get("ship", {})
	var plan: Dictionary = journey.get("plan", {}) if journey.get("plan") is Dictionary else {}
	var state: String = journey.get("state", "")
	var target: Dictionary = plan.get("target", {}) if plan.get("target") is Dictionary else {}
	var target_id: String = str(target.get("id", "destination"))
	var target_name: String = tour.leg_name() if tour != null and tour.leg_index >= 0 else str(names.get(target_id, target_id))
	var pos: Dictionary = ship.get("pos", {})
	var dep: Dictionary = plan.get("departure", {}) if plan.get("departure") is Dictionary else {}
	var dep_name: String = from_name if not from_name.is_empty() else "last stop"
	if tour != null: dep_name = "Earth" if tour.leg_index <= 0 else str(tour.itinerary[tour.leg_index - 1].get("name", "last stop"))
	var from_dep := -1.0
	if not dep.is_empty() and not pos.is_empty():
		from_dep = sqrt(pow(float(pos.x) - float(dep.x), 2.0) + pow(float(pos.y) - float(dep.y), 2.0) + pow(float(pos.z) - float(dep.z), 2.0))
	if state == "committed":
		parts.append("To %s %s" % [target_name, distance_text(float(world.get("consequence", {}).get("distance_remaining", 0.0)))])
		if from_dep >= 0.0: parts.append("from %s %s" % [dep_name, distance_text(from_dep)])
	elif state == "arrived" and not target.is_empty():
		var at_ly := -1.0
		# A body plan (D-54 stop at a finite star, Earth for Sol, an in-system body) names
		# the body it holds beside (plan.hold.body).
		var hold_id: String = str(plan.get("hold", {}).get("body", "")) if plan.get("hold") is Dictionary else ""
		for b: Dictionary in world.get("system", {}).get("bodies", []):
			if (not hold_id.is_empty() and b.get("id", "") == hold_id) or (hold_id.is_empty() and (b.get("id", "") == target_id or (not str(b.get("catalogue_id", "")).is_empty() and str(b.get("catalogue_id", "")) == target_id))):
				at_ly = Planets.length64(Planets.world_of(b.rel_km)) / 9460730472580.8
				if tour == null and not names.has(target_id): target_name = body_name(b, names)
				break
		var tp = target.get("pos")
		if at_ly < 0.0 and tp is Dictionary and not pos.is_empty():
			at_ly = sqrt(pow(float(pos.x) - float(tp.x), 2.0) + pow(float(pos.y) - float(tp.y), 2.0) + pow(float(pos.z) - float(tp.z), 2.0))
		parts.append("At %s %s" % [target_name, distance_text(at_ly)] if at_ly >= 0.0 else "At %s" % target_name)
		if from_dep >= 0.0 and dep_name != "Earth": parts.append("from %s %s" % [dep_name, distance_text(from_dep)])
	var earth_ly := -1.0
	for b: Dictionary in world.get("system", {}).get("bodies", []):
		if b.get("id", "") == "earth": earth_ly = Planets.length64(Planets.world_of(b.rel_km)) / 9460730472580.8
	if earth_ly < 0.0 and not pos.is_empty(): earth_ly = sqrt(pow(float(pos.x), 2.0) + pow(float(pos.y), 2.0) + pow(float(pos.z), 2.0))
	var at_earth: bool = state == "arrived" and plan.get("hold") is Dictionary and str(plan.hold.get("body", "")) == "earth"
	var from_earth_shown: bool = state == "committed" and from_dep >= 0.0 and dep_name == "Earth"
	if earth_ly >= 0.0 and not at_earth and not from_earth_shown: parts.append("from Earth %s" % distance_text(earth_ly))
	return " · ".join(parts)

## A finite body's display name: the catalogue name of the star it is ("Alpha Centauri B"),
## else the sim's name.
static func body_name(b: Dictionary, names: Dictionary) -> String:
	return str(names.get(str(b.get("catalogue_id", "")), b.get("name", b.get("id", ""))))

## A distance in light-years, shown in km, AU or ly as it reads best.
static func distance_text(ly: float) -> String:
	var km := ly * 9460730472580.8
	if km < 1.0e6: return "%s km" % _grouped(int(round(km)))
	var au := km / 149597870.7
	if ly < 0.1: return ("%.3f AU" if au < 10.0 else "%.1f AU" if au < 1000.0 else "%.0f AU") % au
	return ("%.2f ly" if ly < 100.0 else "%.1f ly") % ly

static func _grouped(n: int) -> String:
	var t := String.num_int64(n);var out := ""
	for i in t.length():
		if i > 0 and (t.length() - i) % 3 == 0: out += ","
		out += t[i]
	return out

## Years as a readable duration: seconds through years.
static func duration_text(years: float) -> String:
	return ShipHud.duration_text(years)

func journey_label() -> String:
	if black_hole!=null:return ("GUIDED VOYAGE · FINAL STOP · SGR A*" if guided_finale else "SGR A* DEMO")+" · stop %d of %d · %s" % [black_hole.stops_taken,BlackHoleVisit.STOPS.size(),"next: "+black_hole.next_label() if not black_hole.next_label().is_empty() else "last stop"]
	if solar_tour!=null:return solar_tour.status_text()+ (" · PAUSED" if solar_tour.paused else "")
	if sky_state!="live":return "FROZEN MID-JOURNEY SNAPSHOT %.4fc" % sky.beta if sky_state=="cruise" else "AT REST SNAPSHOT"
	return "LIVE %s · %.6fc\nEarth +%.8f yr / ship +%.8f yr · Variable time compression · %s ship-yr/real-s \nM navigation · 7 look forward" % [sky_world.ship.phase,sky.beta,sky_world.clock.year,sky_world.clock.tau,GalaxyMap.sci(journey_map.pacing.rate)]

func _solar_departure_smoke()->void:
	auto=false;journey_auto_tick=false
	if not await await_civic_art():
		print("solar-departure-smoke: FAIL civic art");get_tree().quit(1);return
	var ok:=start_solar_departure()
	print("solar-departure-smoke-stage start: ",ok," ",caption)
	if ok:
		ok=solar_tour.advance() and journey_tick() and live_journey
		print("solar-departure-smoke-stage commit: ",ok," ",solar_tour.failed)
		var before:Dictionary=journey_sim.world.duplicate(true)
		ok=not start_solar_departure() and journey_sim.world==before and ok
		open_chart()
		ok=not solar_tour.paused and journey_map.mode=="chart" and journey_map.guided_read_only and not journey_map.open_commit_dialog() and ok
		close_navigation()
		for tick in 20:ok=journey_tick() and ok
		# drawn_points belongs to the renderer; let the committed world reach a drawn frame first.
		for frame in 12:await get_tree().process_frame
		ok=sky.system_view.drawn_points.has("saturn") and sky_world.ship.phase=="boosting" and sky_world.clock.tau>before.clock.tau and ok
		print("solar-departure-smoke-stage rendered: ",ok," saturn=",sky.system_view.drawn_points.has("saturn")," phase=",sky_world.ship.phase)
	print("solar-departure-smoke: %s" %("OK" if ok else "FAIL"))
	var tree:=get_tree()
	solar_tour=null
	tree.create_timer(.1).timeout.connect(tree.quit.bind(0 if ok else 1),CONNECT_ONE_SHOT)
	queue_free()

# ------------------------------------------------------------ M3.6: Sgr A* aboard the ship
## "GR on" with the sim's radius, or "GR off": the details line and the benchmark report.
func gr_status() -> String:
	if black_hole != null and sky.gr_lens != null and sky.gr_lens.active:
		return "GR on: Schwarzschild sky from the sim's gr section (r = %s r_s) · exposure fixed (manual; an auto meter would not see the shadow)" % BlackHoleVisit.r_text(float(sky.gr_lens.state.r))
	if arrival_kerr_backdrop != null and arrival_kerr_backdrop.is_active():
		return "GR on: Kerr sky (s = %.2f, r = %.1f r_s)" % [arrival_kerr_backdrop.spin, arrival_kerr_backdrop.r_rs]
	return "GR off (flat space; GR in the Sgr A* demo)"
## The navigation entry, the HUD button and --scenario=sgr_a: a new sgr_a session replaces the
## normal navigation session (refused while a committed journey is under way).
func start_black_hole() -> bool:
	if benchmark.running:return false
	if black_hole != null:return true
	if escape_controller!=null and escape_controller.is_active():
		escape_controller.abort();escape_controller=null
	if live_journey or (journey_sim!=null and journey_sim.world.get("journey",{}).get("state","")=="committed"):
		refuse("Finish the committed journey before visiting Sgr A*.");return false
	if arrival_kerr_backdrop!=null:arrival_kerr_backdrop.set_active(false)
	if exoplanet_arrival_view!=null:exoplanet_arrival_view.clear()
	_drop_navigation()
	var v:=BlackHoleVisit.new()
	if not v.start(LoreLoader.archive_rows(LoreLoader.load_entries()["entries"])):
		refuse("Sgr A* unavailable: "+v.last_error);return false
	black_hole=v;_bh_accum=0.;guided_finale=false
	_ensure_codex()
	sky_state="black_hole"
	_apply_bh_world()
	if not (consoles!=null and consoles.command.visible):director.sky("sky_hole",true) # C2 cue: the hole (shadow, ring) framed
	_reset_hud_session()
	note("Sgr A*, 10⁶ r_s out (1.34 ly). The next stop is an approach to 10 r_s at β 0.1.")
	return true
## The sim's world on the sky. The ship holds its nose on the hole (client attitude, like the
## guided tour's turns), so look forward / side / aft are toward, across and away from it.
func _apply_bh_world() -> void:
	var g:Dictionary=black_hole.gr()
	sky_world=black_hole.sim.world.duplicate(true)
	var h:Dictionary=g.hole_dir
	sky_world.ship.heading={"x":h.x,"y":h.y,"z":h.z}
	camera.heading=PackedFloat64Array([h.x,h.y,h.z])
	# The nose on the hole is the session's attitude: an earlier session's (the guided voyage's
	# turns) must not orient this sky (AC-V13: after the tour the hole sat 170 deg astern).
	camera.attitude_basis=ShipFrame.ship_basis(camera.heading)
	sky.apply(sky_world);_sync_observer()
	if codex!=null:codex.show_world(sky_world)
## One live tick of the visit; the first ring star (the sky's ring path) is reported to the sim.
func bh_tick() -> bool:
	if black_hole==null:return false
	if sky.gr_lens!=null and sky.gr_lens.active and not sky.gr_lens.ring.is_empty():black_hole.report_ring()
	var was:bool=black_hole.approaching()
	if not black_hole.step():
		refuse("Sgr A* step failed: "+black_hole.last_error);return false
	if was and not black_hole.approaching():_arrived()
	_apply_bh_world()
	return true
func bh_next_stop() -> bool:
	if black_hole==null:return false
	var label:String=black_hole.next_label()
	if not black_hole.next_stop():
		refuse("Approach under way (K finishes it)." if black_hole.approaching() else ("Last stop reached; leave Sgr A* when ready." if label.is_empty() else "Refused by the sim: "+black_hole.last_error))
		return false
	note(label+".")
	_apply_bh_world()
	return true
func bh_finish_approach() -> bool:
	if black_hole==null or not black_hole.finish_approach():return false
	_arrived()
	_apply_bh_world()
	return true
func _arrived() -> void:
	if not (consoles!=null and consoles.command.visible):director.sky("sky_hole",true) # each Sgr A* stop: the hole framed again (a cue; any key takes over)
	note("Arrived: hovering at r = %s r_s. Next: %s." % [BlackHoleVisit.r_text(float(black_hole.gr().r)),black_hole.next_label() if not black_hole.next_label().is_empty() else "last stop reached"])
## Back to Sol at rest: the sgr_a session ends and the sky is flat again (GR off).
func leave_black_hole() -> void:
	if black_hole==null:return
	black_hole.stop();black_hole=null;guided_finale=false
	camera.attitude_basis=PackedFloat64Array()
	if codex!=null:codex.close()
	sky_state="rest";set_sky_state("rest")
	note("Back at Sol (rest snapshot).")
func _ensure_codex() -> void:
	if codex!=null:return
	var layer:=CanvasLayer.new();layer.layer=13;add_child(layer)
	codex=load("res://ui/archive/codex.tscn").instantiate();layer.add_child(codex)
	codex.load_lore()
	codex.toast_box.visible=false # R1-SHIP-UI: unlocks are announced in the HUD's card stack
## C: the Archive codex (what the sim has unlocked this session).
func toggle_codex() -> void:
	_ensure_codex()
	if codex.panel.visible:codex.close()
	else:codex.open()

## An open panel or card that owns the pointer (pointer_required() without console focus itself).
func panel_open() -> bool:
	return benchmark.running or body_closeup_open() or (navigation_window!=null and navigation_window.visible) or (ship_hud!=null and ship_hud.tab_panel.visible) or (codex!=null and codex.panel.visible) or (crossing_review!=null and crossing_review.visible) or (star_identification!=null and (star_identification.held or star_identification.card.visible))
## Pointer belongs to an open interactive surface (clicks reach consoles and panels through it).
func pointer_required() -> bool:
	return ai_keys_open() or body_closeup_open() or camera_mode=="console" or (consoles!=null and consoles.focused!="") or benchmark.running or (navigation_window!=null and navigation_window.visible) or (ship_hud!=null and ship_hud.tab_panel.visible) or (codex!=null and codex.panel.visible) or (crossing_review!=null and crossing_review.visible) or (star_identification!=null and (star_identification.held or star_identification.card.visible))
## R2-CAMERA D7: only the developer free camera captures the mouse, and only when no panel needs
## it; a player's pointer is always visible.
func wants_capture() -> bool:
	return free_camera_on() and mouse_look_enabled and not pointer_required()
func _sync_pointer() -> void:
	# Returning to the title detaches this scene during the same Esc event.
	var window:Window=get_window() if is_inside_tree() else null
	var capture:bool=is_instance_valid(window) and window.has_focus() and wants_capture()
	var desired:int=Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode!=desired:Input.mouse_mode=desired
## R2-CAPTAIN-ANIMATION CA0 (§D2): the captain's clip, frame and facing from CaptainAnim, fed by the
## captain's ground velocity (the walk position's change, so WASD, walk-to and the lift all count; a
## jump of more than 1 m in a frame is a teleport, not motion), the walk view's yaw, the focused
## station and the lift. Facing comes from motion on screen in 8 sectors; it replaces the front/back
## rule (D3) that showed a sideways walk with the back (the moonwalk). The bow is -z (spawn, D-92).
signal captain_event(e: Dictionary) ## foot_down and clip changes (the sound hook, §D5)
var captain_anim := _new_captain_anim()
func _new_captain_anim() -> CaptainAnim:
	var a := CaptainAnim.new();a.heading=Vector3(0,0,-1);return a # the spawn faces the bow
var _anim_pos := Vector3(NAN, NAN, NAN)
var captain_anim_auto := true ## false: a review tool drives avatar.show_anim itself
func _animate_captain(delta: float) -> void:
	if not captain_anim_auto:return
	var v := Vector3.ZERO
	if delta > 0.0 and not is_nan(_anim_pos.x) and avatar_pos.distance_to(_anim_pos) < 1.0:
		v = (avatar_pos - _anim_pos) / delta
	_anim_pos = avatar_pos
	var station := ""
	if consoles != null and consoles.focused != "":
		station = CaptainAnim.STATION_CLIP.get(consoles.focused, "use_mid")
	var o := captain_anim.step({"velocity": v, "view_yaw": director.walk_yaw(), "station": station,
		"face_dir": chair_facing() if seated() else Vector3(0, 0, -1), "lift": lift != null and lift.state in ["descending", "ascending"],
		"reduced": camera_motion == "reduced", "chair": "sit" if _chair_sit else "", "move_request": _chair_stand,
		"cue": _look_up_cue()}, delta)
	_chair_sit = false
	_chair_stand = false
	if _chair_return != Vector3.INF and captain_anim.chair == "":
		avatar_pos = _chair_return # stood up: back to the walkable side of the chair
		_anim_pos = avatar_pos
		_chair_return = Vector3.INF
	avatar.show_anim(o)
	for e: Dictionary in o.events:
		captain_event.emit(e)
## CA2 (OQ9): the captain's chair. E in reach sits (the captain moves onto the seat, facing the bow);
## E again or a move key stands, back to the walkable point beside the chair.
var _chair_sit := false
var _chair_stand := false
var _chair_return := Vector3.INF
func chair_seat() -> Variant:
	var contact := CaptainChairContact.measure(props_visual)
	if not contact.is_empty():return contact.foot
	var c: Variant = manifest.get("captain_chair")
	if not c is Dictionary:return null
	return Vector3(float(c.position_m[0]),82.,-float(c.position_m[1]))
func chair_facing() -> Vector3:
	var contact := CaptainChairContact.measure(props_visual)
	return contact.forward if not contact.is_empty() else Vector3(0, 0, -1)
func seated() -> bool:
	return captain_anim.chair != "" or _chair_sit
func sit_chair() -> bool:
	var seat: Variant = chair_seat()
	if seat == null or seated() or active_level != 0:return false
	consoles.cancel_walk()
	_chair_return = walk.closest_walkable(avatar_pos, 2.0)
	avatar_pos = seat
	_anim_pos = avatar_pos
	_chair_sit = true
	consoles.command.begin_sit()
	return true
func stand_chair() -> bool:
	if not seated():return false
	consoles.command.close()
	_chair_stand = true
	return true
## CA2: the captain looks up when the ship arrives at a stop or the starbow forms (beta past 0.9).
var _was_under_way := false
var _was_starbow := false
var _cue_primed := false # the first frame only records the state (a voyage that starts at speed is no cue)
func _look_up_cue() -> String:
	var under: bool = under_way() if has_method("under_way") else false
	var starbow: bool = sky != null and float(sky.beta) >= 0.9
	var cue := "look_up" if _cue_primed and ((_was_under_way and not under) or (starbow and not _was_starbow)) else ""
	_cue_primed = true
	_was_under_way = under
	_was_starbow = starbow
	return cue
## AI.9 aboard: the live AI panel (keys, opt-in, text-only, ceiling). The voyage's AiSession owns
## it once the AI has started (its indicator's panel, so every change reconfigures the service at
## once); before that, a panel over the saved AiSettings that the session will start from.
func open_ai_keys() -> void:
	if ai_session!=null and ai_session.indicator!=null:
		ai_session.indicator.toggle_panel()
	else:
		if ai_keys_panel==null:
			ai_keys_panel=load(AiIndicator.PANEL).instantiate()
			var s:=AiSettings.new();s.dir=str(setup_options.get("settings_dir","user://"));s.load_settings()
			ai_keys_panel.settings=s
			ai_keys_panel.theme_type_variation="HUDSheet"
			ai_keys_panel.closed.connect(_sync_pointer)
			var layer:=CanvasLayer.new();layer.layer=12;add_child(layer);layer.add_child(ai_keys_panel)
		else:
			ai_keys_panel.visible=not ai_keys_panel.visible
		ai_keys_panel.settings.load_settings() # settings.cfg is shared with the title's settings: start from what is saved
		ai_keys_panel.refresh()
	_sync_pointer()
func ai_keys_open() -> bool:
	if ai_session!=null and ai_session.indicator!=null and ai_session.indicator.panel!=null and ai_session.indicator.panel.visible:return true
	return ai_keys_panel!=null and ai_keys_panel.visible
func close_ai_keys() -> void:
	if ai_session!=null and ai_session.indicator!=null and ai_session.indicator.panel!=null:ai_session.indicator.panel.close()
	if ai_keys_panel!=null:ai_keys_panel.close()

# ------------------------------------------------------------ Wave 10 W10-2 / Wave 11 W11-2: Kerr Sky & Ergosphere Escape
func _should_run_ergosphere_escape(opts: Dictionary) -> bool:
	var cli_args := OS.get_cmdline_user_args()
	var is_smoke := cli_args.has("--ship-demo-smoke") or cli_args.has("--m4-smoke") or cli_args.has("--civic-playtest-smoke") or cli_args.has("--ship-identification-smoke") or cli_args.has("--solar-departure-smoke")
	var scenario_name := str(opts.get("scenario", scenario_arg(cli_args)))
	if scenario_name.is_empty():
		scenario_name = "sol"
	var is_sgr_a := scenario_name == BlackHoleVisit.SCENARIO or black_hole != null
	if is_smoke or is_sgr_a or scenario_name != "sol" or solar_tour != null:
		return false
	var explicit: Variant = opts.get("prologue", null)
	if explicit is bool:
		return bool(explicit) and str(opts.get("opening_mode", "")) != "direct"
	if bool(opts.get("from_menu", false)):
		var opening_mode := str(opts.get("opening_mode", TitleScreen.chosen_opening_mode))
		return opening_mode != "direct"
	return false

func _should_enable_emergence_kerr(opts: Dictionary) -> bool:
	return _should_run_ergosphere_escape(opts)

func _sky_dir_from_gltf(gltf_dir: Vector3) -> Vector3:
	var ship_v := PackedFloat64Array(ShipCamera.ship_vector(gltf_dir.normalized()))
	var basis: PackedFloat64Array = camera.attitude_basis if camera.attitude_basis.size() == 9 else ShipFrame.ship_basis(camera.heading)
	var gal := ShipFrame.to_galactic(basis, ship_v)
	return SkyFrame.to_world(Vector3(gal[0], gal[1], gal[2])).normalized()

func _ship_up_world() -> Vector3:
	return _sky_dir_from_gltf(Vector3.UP)

func _kerr_bow_direction() -> Vector3:
	return _sky_dir_from_gltf(ArrivalKerrBackdrop.DEFAULT_BOW_DIR)

func set_emergence_kerr_active(active: bool, mass_msun := 10.0, spin := 0.9, r_rs := 18.0) -> bool:
	if arrival_kerr_backdrop == null:
		arrival_kerr_backdrop = ArrivalKerrBackdrop.new()
		arrival_kerr_backdrop.attach_sky(sky)
		sky.add_child(arrival_kerr_backdrop)
	else:
		arrival_kerr_backdrop.attach_sky(sky)
	if active:
		var lbl := "10 M_sun Kerr Ergosphere" if is_equal_approx(mass_msun, 10.0) else "%.1f M_sun Kerr Black Hole" % mass_msun
		arrival_kerr_backdrop.configure(mass_msun, spin, r_rs, lbl)
		arrival_kerr_backdrop.set_sky_direction(_kerr_bow_direction(), _ship_up_world())
		arrival_kerr_backdrop.set_active(true)
	else:
		arrival_kerr_backdrop.deactivate()
	return arrival_kerr_backdrop.is_active()

func show_dormant_black_hole(mass_or_spec: Variant = 10.0, spin := 0.7, bh_label := "Gaia BH") -> bool:
	var mass_msun := 10.0
	var s_val := spin
	var lbl := bh_label
	if mass_or_spec is Dictionary:
		var d: Dictionary = mass_or_spec
		mass_msun = float(d.get("mass_msun", 10.0))
		s_val = float(d.get("spin", spin))
		lbl = str(d.get("name", d.get("label", bh_label)))
	else:
		mass_msun = float(mass_or_spec)
	if arrival_kerr_backdrop == null:
		arrival_kerr_backdrop = ArrivalKerrBackdrop.new()
		arrival_kerr_backdrop.attach_sky(sky)
		sky.add_child(arrival_kerr_backdrop)
	else:
		arrival_kerr_backdrop.attach_sky(sky)
	if exoplanet_arrival_view != null:
		exoplanet_arrival_view.clear()
	arrival_kerr_backdrop.configure(mass_msun, s_val, 16.0, lbl)
	arrival_kerr_backdrop.set_sky_direction(_kerr_bow_direction(), _ship_up_world())
	arrival_kerr_backdrop.set_active(true)
	return arrival_kerr_backdrop.is_active()

func show_arrival_exoplanet(world: Dictionary, target_id := "", target_name := "") -> bool:
	if exoplanet_arrival_view == null:
		exoplanet_arrival_view = ExoplanetArrivalView.new()
		sky.add_child(exoplanet_arrival_view)
		sky.system_view.set_meta("exoplanet_arrival_view", exoplanet_arrival_view)
	var body_id := journey_map.committed_world_id(target_id) if journey_map != null else ""
	var spec := ExoplanetArrivalView.derive_arrival_spec(world, target_id, target_name, int(setup_options.get("seed", 424242)), body_id)
	if spec.is_empty() or bool(spec.get("is_sol", false)) or bool(spec.get("unresolved", false)):
		exoplanet_arrival_view.clear()
		return false
	if bool(spec.get("is_black_hole", false)):
		exoplanet_arrival_view.clear()
		return show_dormant_black_hole(float(spec.get("mass_msun", 10.0)), float(spec.get("spin", 0.72)), str(spec.get("label", target_name)))
	var planet_dir := ExoplanetArrivalView.bow_offset_sky_direction(camera.heading, camera.attitude_basis)
	var star_dir := Vector3.ZERO
	var best_star_d := INF
	for b_row: Variant in world.get("system", {}).get("bodies", []):
		if b_row is Dictionary and str(b_row.get("kind", "")) == "star" and b_row.has("rel_km"):
			var w := Planets.world_of(b_row["rel_km"])
			var d := Planets.length64(w)
			if d > 1.0 and d < best_star_d:
				best_star_d = d
				star_dir = Vector3(w[0] / d, w[1] / d, w[2] / d).normalized()
	exoplanet_arrival_view.configure_from_spec(spec, planet_dir, star_dir, _ship_up_world())
	return exoplanet_arrival_view.is_active()

func clear_arrival_exoplanet() -> void:
	if exoplanet_arrival_view != null:
		exoplanet_arrival_view.clear()

func _on_non_sol_arrival_visuals(world: Dictionary) -> void:
	var plan: Variant = world.get("journey", {}).get("plan") if world.get("journey") is Dictionary else null
	var tid := str(plan.target.get("id", "")) if plan is Dictionary and plan.get("target") is Dictionary else ""
	var tname := last_stop if not last_stop.is_empty() and last_stop != "last stop" else tid
	show_arrival_exoplanet(world, tid, tname)

# ------------------------------------------------------------ Wave 15 Slice F: Interactive Close-Up Body Inspector
func body_closeup_open() -> bool:
	return body_closeup_inspector != null and body_closeup_inspector.visible

func close_body_closeup() -> bool:
	if body_closeup_inspector == null or not body_closeup_inspector.visible:
		return false
	body_closeup_inspector.close()
	_sync_pointer()
	return true

func open_body_closeup(spec: Dictionary = {}) -> bool:
	if not str(setup_options.get("record", "")).is_empty():
		return false
	var target_spec := spec.duplicate(true)
	if target_spec.is_empty():
		if exoplanet_arrival_view != null and exoplanet_arrival_view.is_active():
			target_spec = exoplanet_arrival_view.target_descriptor()
		elif arrival_kerr_backdrop != null and arrival_kerr_backdrop.is_active():
			var kslug := arrival_kerr_backdrop.label.to_lower().replace(" ", "_")
			target_spec = {
				"id": "kerr:" + kslug,
				"name": arrival_kerr_backdrop.label,
				"kind": "black_hole",
				"mass_msun": arrival_kerr_backdrop.mass_msun,
				"spin": arrival_kerr_backdrop.spin,
				"r_rs": arrival_kerr_backdrop.r_rs,
			}
		elif sky != null and sky.system_view != null:
			var best_body: Dictionary = {}
			var best_ang := 0.0
			var best_dist := 0.0
			for b_row: Variant in sky.system_view.last_system.get("bodies", []):
				if not (b_row is Dictionary) or not (b_row as Dictionary).has("rel_km"):
					continue
				var b: Dictionary = b_row as Dictionary
				var d := Planets.length64(Planets.world_of(b["rel_km"]))
				if not is_finite(d) or d <= 0.0:
					continue
				var ang := Planets.angular_radius(float(b.get("radius_km", 6371.0)), d)
				if ang > best_ang:
					best_ang = ang
					best_body = b
					best_dist = d
			if not best_body.is_empty():
				target_spec = {
					"id": str(best_body.get("id", "body")),
					"body_id": str(best_body.get("id", "body")),
					"name": str(best_body.get("name", best_body.get("id", "Body"))),
					"kind": str(best_body.get("kind", "planet")),
					"radius_km": float(best_body.get("radius_km", 6371.0)),
					"teff_k": float(best_body.get("teff_k", 5772.0)),
					"distance_km": best_dist,
					"catalogue_id": str(best_body.get("catalogue_id", "")),
				}
	if target_spec.is_empty():
		return false
	if body_closeup_inspector == null:
		_body_closeup_layer = CanvasLayer.new()
		_body_closeup_layer.name = "BodyCloseUpLayer"
		_body_closeup_layer.layer = 16
		add_child(_body_closeup_layer)
		body_closeup_inspector = BodyCloseUpInspector.new()
		body_closeup_inspector.closed.connect(_sync_pointer)
		body_closeup_inspector.visibility_changed.connect(_sync_survey_under_inspector)
		body_closeup_inspector.open_contact_requested.connect(_on_closeup_open_contact)
		body_closeup_inspector.open_telescope_requested.connect(_on_closeup_open_telescope)
		_body_closeup_layer.add_child(body_closeup_inspector)
	var ok := body_closeup_inspector.open_body(target_spec, self)
	if ok:
		_sync_pointer()
	return ok

func _sync_survey_under_inspector() -> void:
	if consoles != null and consoles.focused == "contact" and consoles.contact_console != null:
		consoles.contact_console.visible = not body_closeup_open()

func _on_closeup_open_contact(_spec: Dictionary) -> void:
	close_body_closeup()
	if consoles != null and consoles.focused != "contact":
		if consoles.strategy_dock != null:
			consoles.strategy_dock.trigger("contact")
		else:
			consoles.use("contact", "open")

func _on_closeup_open_telescope(spec: Dictionary) -> void:
	close_body_closeup()
	var bid := str(spec.get("body_id", spec.get("id", ""))).trim_prefix("body:").trim_prefix("exoplanet:")
	if not bid.is_empty():
		open_telescope_reference({"kind": "body", "id": bid})
	else:
		toggle_sky_survey_telescope()
