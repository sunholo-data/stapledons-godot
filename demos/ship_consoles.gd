class_name ShipConsoles
extends Node
## R1-SHIP-UI (D-56, D-57) §B-§C: the bridge consoles decide. Every captain decision (plot,
## set speed, commit, cancel, approach, leave, the guided voyage, the Archive) is made at a
## console of ship.glb: walk there (WASD, click-to-walk, or Tab "Walk to"), E or click to
## use it, the camera eases to a framed panel (D-57 Q4; R2-CAMERA D4: through the CameraDirector, which
## remembers the zoom level), Esc or E steps back to that level.
##
## use(station, action, arg) is the single entry for the player's panels, the tests and the
## M4.5 bot. A decision action needs that station focused; focus needs the captain in reach
## (2.5 m). Irreversible actions confirm by a 1.5 s hold or by pressing twice (the
## accessibility setting, §C4); neither has a deadline.
##
## Time comes from advance(dt) only (the fake-clock seam): no wall-clock reads (AC13).

signal used(station: String, action: String)

const BlackHoleVisit := preload("res://demos/black_hole_visit.gd")

const REACH_M := 2.5
const FACING_DEG := 60.0
const DOLLY_S := 0.6 # the director's "console" view ease (data/camera/views.json)
## D-138 (2026-10-29) raised it from 1.3 to 2.2 for quicker traversal; D-243 (Mark, attended, 2026-12-22)
## sets a brisk 1.6 to suit the rigged walk's shorter stride.
## Both manual movement and Walk to use this pace; the painted gait follows distance travelled.
const WALK_SPEED_MPS := 1.6
const PATH_CEILING_M := 40.0
const HOLD_S := 1.5
const CHAIR_REACH_M := 2.6 ## the chair's E reach from its seat point: the walk keeps 0.5 m clear of the chair, so the nearest
## walkable point is 1.9-2.2 m from the seat (measured round it, CA2)
## The stations, from ship.glb node names (§B, D-57 Q5). The navigation station is the arc
## of three consoles; "walk" names the mesh Walk-to aims for.
const STATIONS := {
	"navigation": {"name": "Navigation station", "meshes": ["console_navigation_0", "console_navigation_1", "console_navigation_2"], "walk": "console_navigation_1", "active": true},
	"voyage": {"name": "Voyage console", "meshes": ["console_decision_0"], "walk": "console_decision_0", "active": true},
	"archive": {"name": "Archive terminal", "meshes": ["archive_terminal"], "walk": "archive_terminal", "active": true},
	"crew": {"name": "Crew console", "meshes": ["console_decision_1"], "walk": "console_decision_1", "active": true}, # crew-work W1 (Mark 2026-10-14)
	"comms": {"name": "Comms station", "meshes": ["console_decision_2"], "walk": "console_decision_2", "active": true}, # R3-EARTH-LINK EL3 (K1): the spare console (OQ1)
	"reserved_3": {"name": "Crew console", "meshes": ["console_decision_3"], "walk": "console_decision_3", "active": false},
}
## Actions use() accepts per station (ShipControls.CONSOLE names each decision's action).
const ACTIONS := {
	"navigation": ["open", "select", "speed", "commit", "cancel", "home", "sgr_a", "approach", "leave"],
	"voyage": ["open", "begin"],
	"crew": ["open"],
	"comms": ["open", "listen", "log"], # R3-EARTH-LINK EL3: Earth's Listen pane and the Exchange log
	"archive": ["open", "news", "log", "ask", "codex"], # D-66 H2 + D-68: news from home and this voyage's log; starting over is the title screen's New game, never a console. R1-ARCHIVE-VOICE: ask the Archive; codex returns to the entries
}
## Wave 8 IO4: translucent 3D-framing workspaces mounted directly on panel_layer (never opaque HUDSheet).
const OVERLAY_WORKSPACES := {
	"town": "Commons Town Council",
	"contact": "Orbital Contact Console",
}
const ITINERARY := "Earth → Sun → Jupiter → Callisto → Saturn → α Centauri → α Cen A → TRAPPIST-1 → Aldebaran"
const HINT := "Run the ship from the captain's chair, or use the individual bridge consoles. Tab · Walk to."

var demo: Node
var now_s := 0.0
var stations := {} # id -> {id, name, active, meshes: [{name, node, origin, box, use}], use, path_len}
var mesh_station := {} # mesh name -> station id
var focused := ""
var interaction_origin := "station" # D-150: chair authority is separate from the active system; "strategy" = 0 ms dock/click access.
var strategy_mode := true
var command: CaptainCommand
var strategy_dock: StrategyDock
var resource_top_bar: ResourceTopBar
var spire_prologue: SpirePrologueOverlay
var voyage_event_deck: VoyageEventDeck
var mini_star_map: Control = null
var panel_window: MovableHudWindow = null
var _bound_ai_indicator: AiIndicator = null
var _event_deck_enabled := false
var _orbital_place: Dictionary = {}
var _pending_arrival_id := ""
var _delivered_exchanges: Array = []
var _event_deck_paused_by_us := false
var _announced_discoveries: Dictionary = {}
var _last_pacing_tau := -1.0
var _prologue_was_live_journey := false
var _prologue_telescope_seen := false
var _prologue_last_level := 0
var _escape_controller_wired: Object = null
var _escape_was_active := false
var _escape_paused_by_consoles := false
var _prologue_quiet_events_fired: Dictionary = {}
var _quiet_stretch_dwell_s := 0.0
var _quiet_stretch_key := ""
var focus_mesh := ""
var used_once := false
var confirm_mode := "hold"
var walking := PackedVector3Array()
var walk_target := ""
var _open_on_arrival := "" # D-132: finish the short real approach before reaching onto a low desk
var _ambient_glide := false # Wave 5: non-blocking background Captain motion while a strategy panel stays open
var _waypoint_glide := {}
var _waypoints_script: Variant = null
var _waypoints_engine: Variant = null
var _confirm := {} # {id, action, held_s, holding, armed, button, label}
var _aimed := ""
var _glow: Array = [] # [MeshInstance3D, StandardMaterial3D]
var screens := {} # station -> {viewport, label, text}
var panel_layer := CanvasLayer.new()
# D-66 H2: the news from home and the legacy log, read at the Archive terminal (M4.4's panels).
var news_panel: NewsPanel
var legacy_screen: LegacyScreen
var _reading_layer: CanvasLayer
## R1-ARCHIVE-VOICE: the question in flight and its answer; the field and the answer panel.
var archive_ask := ArchiveAsk.new()
var ask_field: LineEdit
var ask_button: Button
var answer_panel: PanelContainer
var answer_question: Label
var answer_text: Label
var panel := PanelContainer.new()
var panel_title := Label.new()
var panel_body := VBoxContainer.new()
var body_scroll := ScrollContainer.new()
## R2-CREW C6, R2-CREW-CONSOLE-V2 V3: the Crew console (only while a crew is aboard, protocol 2.11):
## the roster board and the two-panel call (ui/crew_console.gd). It persists across refreshes, so a
## pending confirm and an open call survive them.
var crew_console: CrewConsole
var comms_station: CommsStation ## R3-EARTH-LINK EL3b: kept across refreshes and visits, so the feed and the chosen pane survive
var comms_panel: CommsPanel ## the station's words layer (EL3's Listen pane and Exchange log)
var earth_uplink_bar: EarthUplinkBar ## Wave 15 Slice B: interactive Downlink controls + 0.0 kg optical Uplink cards above CommsStation
var town_council: TownCouncilPanel ## Wave 8 IO4: Commons Town Governance & Biodome overlay
var contact_console: ContactConsole ## Wave 8 IO4: Bridge 5-Pane Orbital Contact Console overlay
var spire_endgame_panel: SpireEndgamePanel = null ## Wave 10 W10-4: Spire Convergence endgame overlay
var spire_endgame_window: MovableHudWindow = null
var _unlocked_blueprints: Dictionary = {}
var _wired_obs_panels: Array = []
var last_chart_handoff: Dictionary = {}
var crew_summary: Label ## the Voyage console's one-line crew summary (crew-work W1)
var _crew_sim: SimBridge
var step_back := Button.new()


func setup(owner_demo: Node) -> void:
	demo = owner_demo
	name = "ShipConsoles"
	for id: String in STATIONS:
		var spec: Dictionary = STATIONS[id]
		var st := {"id": id, "name": spec.name, "active": spec.active, "meshes": [], "use": Vector3.ZERO, "path_len": -1.0}
		for mesh_name: String in spec.meshes:
			var n := demo.geometry.find_child(mesh_name, true, false) as MeshInstance3D
			if n == null:
				continue
			var box: AABB = n.global_transform * n.mesh.get_aabb()
			var origin: Vector3 = n.global_transform.origin
			var use: Vector3 = demo.walk_bridge.closest_walkable(Vector3(origin.x, 82.0, origin.z), REACH_M)
			var authored: Variant = authored_use(demo.manifest, id) if mesh_name == spec.walk else null
			if authored is Vector3:
				# R2-DECK-LAYOUT §D2: the operator point authored in Blender (INTERACT_<id>_use), so
				# "faces the bow" is a property of the asset.
				use = demo.walk_bridge.closest_walkable(authored, 1.0)
			else:
				# Stand a step back from the console's edge (still in reach) so it is in view.
				var out := Vector3(use.x - origin.x, 0.0, use.z - origin.z)
				if out.length() > 1e-3:
					var back: Vector3 = demo.walk_bridge.closest_walkable(use + out.normalized() * 0.9, 0.4)
					if demo.walk_bridge.is_walkable(back) and footprint_distance(box, back) <= REACH_M - 0.5:
						use = back
			st.meshes.append({"name": mesh_name, "node": n, "origin": origin, "box": box, "use": use})
			mesh_station[mesh_name] = id
			if mesh_name == spec.walk:
				st.use = use
		stations[id] = st
	_build_panel()
	command = CaptainCommand.new(self)
	panel_layer.add_child(command)
	panel.move_to_front() # system content above the shell, confined to its content rectangle
	strategy_dock = StrategyDock.new(self)
	panel_layer.add_child(strategy_dock)
	resource_top_bar = ResourceTopBar.new(self)
	panel_layer.add_child(resource_top_bar)
	spire_prologue = SpirePrologueOverlay.new(self)
	panel_layer.add_child(spire_prologue)
	voyage_event_deck = VoyageEventDeck.new()
	voyage_event_deck.visible = false
	panel_layer.add_child(voyage_event_deck)
	voyage_event_deck.pause_requested.connect(_on_event_deck_pause_requested)
	voyage_event_deck.choice_selected.connect(_on_event_deck_choice_selected)
	if ResourceLoader.exists("res://ui/mini_star_map.gd"):
		var MiniMapScript := load("res://ui/mini_star_map.gd") as GDScript
		if MiniMapScript != null:
			mini_star_map = MiniMapScript.new(self)
			panel_layer.add_child(mini_star_map)
	strategy_dock.move_to_front()
	if not strategy_dock.action_triggered.is_connected(_on_strategy_dock_action):
		strategy_dock.action_triggered.connect(_on_strategy_dock_action)
	_configure_prologue_from_demo()
	_sync_ai_indicator_spire_hook()
	_build_screens()


## A station's authored operator point (glTF), from the manifest's stations.<id>.use_m (ship
## metres; R2-DECK-LAYOUT §D2), else null (the closest-walkable rule).
static func authored_use(manifest: Dictionary, id: String) -> Variant:
	var u: Variant = manifest.get("stations", {}).get(id, {}).get("use_m")
	if u is Array and (u as Array).size() == 2:
		return Vector3(float(u[0]), 82.0, -float(u[1]))
	return null


## Walked path length from the bridge spawn to each station's use point (AC8; printed by
## the console test, 40 m ceiling).
func path_length(id: String) -> float:
	var spawn: Vector3 = demo.bridge_spawn()
	var p: PackedVector3Array = demo.walk_bridge.path(spawn, stations[id].use)
	if p.is_empty():
		return -1.0
	var length := spawn.distance_to(p[0])
	for i in range(1, p.size()):
		length += p[i - 1].distance_to(p[i])
	stations[id].path_len = length
	return length


## Plan-view distance from p to a console mesh's footprint.
static func footprint_distance(box: AABB, p: Vector3) -> float:
	var dx := maxf(0.0, maxf(box.position.x - p.x, p.x - box.end.x))
	var dz := maxf(0.0, maxf(box.position.z - p.z, p.z - box.end.z))
	return sqrt(dx * dx + dz * dz)


## The console in reach (2.5 m) and faced (within 60 deg of the view, plan view): {id, mesh, d}.
func in_reach(p: Vector3, forward: Vector3) -> Dictionary:
	var best := {}
	if demo.active_level != 0:
		return best
	var f := Vector2(forward.x, forward.z)
	for id: String in stations:
		for m: Dictionary in stations[id].meshes:
			var d := footprint_distance(m.box, p)
			if d > REACH_M:
				continue
			var c: Vector3 = m.box.get_center()
			var to := Vector2(c.x - p.x, c.z - p.z)
			if f.length() > 1e-6 and to.length() > 1e-6 and absf(rad_to_deg(f.angle_to(to))) > FACING_DEG:
				continue
			if best.is_empty() or d < best.d:
				best = {"id": id, "mesh": m.name, "d": d}
	return best


## The captain's facing (R2-CAMERA: separate from the camera's yaw, which the director owns).
func captain_forward() -> Vector3:
	var yaw: float = demo.captain_yaw
	return Vector3(cos(yaw), 0.0, sin(yaw))


## What E uses now: the nearest interactable in reach and facing, the lift landing included
## (§F "E priority"; the prompt names it). {kind: "station"/"lift", id, d} or {}.
func e_target() -> Dictionary:
	if focused != "" or demo.lift == null or demo.lift.travelling():
		return {}
	var best := {}
	var st := in_reach(demo.avatar_pos, captain_forward())
	if not st.is_empty():
		best = {"kind": "station", "id": st.id, "d": st.d}
	var point: Vector3 = demo.lift.BOARD_POINT
	point.y = 82.0 if demo.active_level == 0 else 57.0
	var dl: float = demo.avatar_pos.distance_to(point)
	if dl <= 1.5 and (best.is_empty() or dl < best.d):
		best = {"kind": "lift", "id": "lift", "d": dl}
	# CA2 (OQ9): the captain's chair, from its walkable side (the bridge only).
	if demo.active_level == 0 and demo.has_method("chair_seat"):
		var seat: Variant = demo.chair_seat()
		if seat is Vector3:
			var dc: float = Vector2(demo.avatar_pos.x - seat.x, demo.avatar_pos.z - seat.z).length()
			if dc <= CHAIR_REACH_M and (best.is_empty() or dc < best.d):
				best = {"kind": "chair", "id": "chair", "d": dc}
	return best


func press_e() -> bool:
	if command.visible:
		return escape()
	if focused != "":
		leave()
		return true
	if demo.has_method("seated") and demo.seated():
		return command.open()
	var t := e_target()
	if t.is_empty():
		return false
	if t.kind == "lift":
		return demo.lift.board()
	if t.kind == "chair":
		return demo.sit_chair()
	return use(t.id, "open")


func prompt_text() -> String:
	if command.visible:
		return "Captain's chair · Esc close · Ctrl+Tab or shoulder buttons change system"
	if focused != "":
		var focus_name: String = str(OVERLAY_WORKSPACES[focused]) if OVERLAY_WORKSPACES.has(focused) else str(stations[focused].name)
		return "%s · E or Esc steps back" % focus_name
	if demo.has_method("seated") and demo.seated():
		return "Captain's chair · E command · a move key stands"
	if not walk_target.is_empty():
		if walk_target == "chair": return "Walking to the captain's chair · WASD takes over"
		if walk_target.begins_with("point:"):
			return "Walking to the %s · WASD takes over" % walk_target.trim_prefix("point:")
		return "Walking to the %s · WASD takes over" % stations[walk_target].name if stations.has(walk_target) else "Walking to the lift · WASD takes over"
	if demo.lift != null and demo.lift.travelling():
		return "Lift in motion"
	var t := e_target()
	if not t.is_empty():
		if t.kind == "lift":
			return "Lift · E " + ("to the lower deck" if demo.active_level == 0 else "to the bridge")
		if t.kind == "chair":
			return "Captain's chair · E sit"
		var st: Dictionary = stations[t.id]
		return "%s · E use" % st.name if st.active else "%s · offline (reserved)" % st.name
	if demo.active_level == 1:
		return ""
	if not _aimed.is_empty():
		return "%s · click to open" % stations[_aimed].name if strategy_mode else "%s · click to walk there" % stations[_aimed].name
	return ""


# ------------------------------------------------------------------ the single entry

## The single decision entry (player panels, tests, the M4.5 bot). Returns true when the
## action ran; a refusal says why on the HUD's refusal card.
func use(id: String, action: String, arg: Variant = null) -> bool:
	if interaction_origin == "chair" and not command.authorized():
		command.close()
		return false
	if not stations.has(id):
		return false
	var st: Dictionary = stations[id]
	if not st.active:
		demo.refuse("The %s is offline (reserved for the crew)." % st.name)
		return false
	if not ACTIONS[id].has(action):
		return false
	if action == "open":
		if command.visible and command.authorized():
			return command.select_system(id)
		if focused == id:
			return true
		if not focused.is_empty(): # another station's panel closes first (the bot can switch)
			var was := focused
			focused = ""
			_cancel_confirm()
			_close_panel(was)
		if demo.active_level != 0:
			demo.refuse("Decisions are made on the bridge: take the lift.")
			return false
		var reach := in_reach(demo.avatar_pos, captain_forward())
		var near := false
		for m: Dictionary in st.meshes:
			near = near or footprint_distance(m.box, demo.avatar_pos) <= REACH_M
		if not near:
			demo.refuse("Walk to the %s first (Tab · Walk to)." % st.name)
			return false
		# E/click may be in reach while still away from the working edge. Walk the physical
		# captain into place before playing a contact pose or opening the console panel.
		if id in ["voyage", "crew"] and demo.avatar_pos.distance_to(st.use) > 0.025:
			if not walk_to(id):
				return false
			_open_on_arrival = id
			return true
		if id in ["voyage", "crew"]:
			face(id)
		focus(id, reach.get("mesh", "") if reach.get("id", "") == id else "")
		used.emit(id, action)
		return true
	if focused != id:
		demo.refuse("Use the %s first." % st.name)
		return false
	var ok := _act(id, action, arg)
	if ok:
		used.emit(id, action)
	_refresh_panel()
	return ok


func _act(id: String, action: String, arg: Variant) -> bool:
	match [id, action]:
		["archive", "news"]:
			var w: Dictionary = demo.sky_world if demo.sky_world is Dictionary else {}
			if not NewsPanel.new().has_news(w):
				demo.refuse("No news from home has reached the ship yet.")
				return false
			_reading().show_world(w); news_panel.open(); legacy_screen.visible = false; answer_panel.visible = false
			if demo.journey_sim != null and demo.journey_sim.ai_relay is AiRelay:
				news_panel.request_ai(demo.journey_sim.ai_relay, w)
			return true
		["archive", "ask"]:
			var q: String = ask_field.text if ask_field != null else ""
			var relay: AiRelay = demo.ai_session.relay if demo.get("ai_session") != null else null
			var w: Dictionary = demo.sky_world if demo.sky_world is Dictionary else {}
			var where: String = "" if demo.live_journey or demo.journey_sim == null else demo.stop_name()
			if archive_ask.state == "waiting":
				demo.refuse("The Archive is still answering.")
				return false
			if not archive_ask.ask(q, relay, w, where):
				demo.refuse("Ask the Archive a question first.")
				return false
			if archive_ask.state == "offline":
				# Out of world, in the HUD's own voice (D-56): the in-world line stays on the terminal.
				demo.note("Live AI is off: switch it on in the AI indicator, with a key, to hear the Archive answer.")
			follow(demo.journey_sim)
			_reading(); news_panel.close(); legacy_screen.visible = false
			_show_answer()
			return true
		["archive", "log"]:
			_reading(); news_panel.close(); answer_panel.visible = false
			legacy_screen.show_world(demo.sky_world if demo.sky_world is Dictionary else {})
			legacy_screen.visible = true
			_fit_archive() # show_world re-centres the log; it belongs over the codex like the others
			return true
		["archive", "codex"]:
			# Back to the entries from news, the log or an answer (the answer stays for later).
			if news_panel != null:
				news_panel.close(); legacy_screen.visible = false; answer_panel.visible = false
			return true
		["comms", "listen"], ["comms", "log"]:
			_comms().show_words(action)
			return true
		["voyage", "begin"]:
			return demo.start_solar_departure()
		["navigation", "sgr_a"]:
			var ok: bool = demo.start_black_hole()
			_refresh_panel()
			return ok
		["navigation", "approach"]:
			return demo.bh_next_stop()
		["navigation", "leave"]:
			if demo.black_hole == null:
				return false
			demo.leave_black_hole()
			return true
	var map: GalaxyMap = demo.journey_map
	if map == null or demo.black_hole != null:
		demo.refuse("Navigation is for flat space: leave Sgr A* first.")
		return false
	if map.guided_read_only:
		demo.refuse("The guided voyage owns the course; it plots and commits each leg itself.")
		return false
	# The sim answers attempts against a committed course, without advancing the journey.
	if map.journey_state() == "committed" and action in ["select", "cancel", "commit"]:
		if action == "select" and map.index_of(str(arg)) < 0: return false
		var intent: Dictionary = map.plan_intent(map.index_of(str(arg))) if action == "select" else {"k": action}
		if action == "commit": intent["plan_id"] = int(demo.journey_sim.world.journey.plan_id)
		var ok: bool = demo.journey_sim.send([intent], 0.0)
		if ok: demo._apply_journey_world()
		return ok
	match action:
		"select":
			if str(arg) == "Sol":
				map.plan_home()
				return true
			var i: int = map.index_of(str(arg))
			if i >= 0:
				return map.select(i)
			map.plan_body(str(arg))
			return true
		"speed":
			map.set_cruise_phi(float(arg))
			return true
		"home":
			map.plan_home()
			return true
		"cancel":
			map.press_cancel()
			return true
		"commit":
			# The completed confirm: the map's own commit dialog on the sim's current plan.
			if not map.open_commit_dialog():
				demo.refuse("Plot a course first: select a star, Sol or a body, then commit.")
				return false
			var committed := map.hold_commit(GalaxyMap.HOLD_S)
			if committed:
				notify_prologue("journey_committed")
			return committed
	return false


# ------------------------------------------------------------------ focus and the dolly

## The camera's pose framing a console screen: in front of the mesh, on the captain's side,
## looking down onto its face.
func focus_pose(mesh_name: String) -> Transform3D:
	var m := _mesh(mesh_name)
	var c: Vector3 = m.box.get_center()
	var top := Vector3(c.x, m.box.end.y, c.z)
	var sid: String = mesh_station.get(mesh_name, "")
	if stations.has(sid) and stations[sid].has("screen") and STATIONS[sid].walk == mesh_name:
		top = stations[sid].screen # frame the station's screen
	var out := Vector3(m.use.x - c.x, 0.0, m.use.z - c.z)
	if out.length() < 1e-3:
		out = Vector3(demo.avatar_pos.x - c.x, 0.0, demo.avatar_pos.z - c.z)
	out = out.normalized()
	var eye := top + out * 1.25 + Vector3.UP * 0.55
	return Transform3D(Basis.looking_at(top - eye + Vector3.UP * -0.1, Vector3.UP), eye)


func _mesh(mesh_name: String) -> Dictionary:
	for id: String in stations:
		for m: Dictionary in stations[id].meshes:
			if m.name == mesh_name:
				return m
	return {}


func focus(id: String, mesh_name := "") -> void:
	interaction_origin = "station"
	cancel_walk()
	if mesh_name.is_empty():
		var best := INF
		for m: Dictionary in stations[id].meshes:
			var d := footprint_distance(m.box, demo.avatar_pos)
			if d < best:
				best = d
				mesh_name = m.name
	focused = id
	focus_mesh = mesh_name
	if id == "comms": # EL3b.6: a new visit may paint a few more weeks
		_comms().feed.begin_visit()
	if not used_once:
		used_once = true
		set_glow(false)
		demo.ship_hud.hint.visible = false
	demo.director.focus_console(focus_pose(mesh_name))
	demo.camera_mode = "console"
	_cancel_confirm()
	_open_panel(id)
	notify_prologue("open_" + id)


## Step back: the camera eases back to the remembered level and sector view; the panel closes.
func leave(keep_call := false) -> void:
	if command.visible:
		command.close()
		return
	if focused.is_empty():
		return
	var id := focused
	var was_strategy := interaction_origin == "strategy"
	focused = ""
	interaction_origin = "station"
	_cancel_confirm()
	if id == "crew" and crew_console != null:
		crew_console.armed = ""
		if not keep_call: # an arriving dispatch should not end a conversation
			crew_console.call_id = ""
	_close_panel(id)
	if resource_top_bar != null:
		resource_top_bar.advance()
	if not was_strategy:
		demo.director.restore()
	if strategy_dock != null:
		strategy_dock.refresh()


## Wave 5 Track 1 + Wave 8 IO4: instant 0 ms strategy-origin station & overlay access from anywhere
## on Bridge or Commons without REACH_M or chair-seat bottlenecks.
func open_strategy_station(id: String) -> bool:
	var is_overlay: bool = OVERLAY_WORKSPACES.has(id)
	if not is_overlay and (not stations.has(id) or not ACTIONS.has(id)):
		return false
	if not is_overlay:
		var st: Dictionary = stations[id]
		if not st.active:
			demo.refuse("The %s is offline (reserved for the crew)." % st.name)
			return false
	if command != null and command.visible:
		command.close()
	if id == "navigation" and demo.solar_tour != null:
		if not focused.is_empty():
			leave()
		demo.open_chart()
		if strategy_dock != null:
			strategy_dock.refresh()
		return true
	if focused == id and interaction_origin == "strategy" and (panel.visible or (id == "town" and town_council != null and town_council.visible) or (id == "contact" and contact_console != null and contact_console.visible)):
		return true
	if not focused.is_empty():
		var was := focused
		focused = ""
		_cancel_confirm()
		if was == "crew" and crew_console != null:
			crew_console.armed = ""
			crew_console.call_id = ""
		if demo.crossing_review != null:
			demo.crossing_review.armed = false
			demo.crossing_review._resume_text()
		if demo.journey_map != null:
			demo.journey_map.disarm()
			demo.journey_map.release_commit()
			demo.journey_map.close_commit_dialog()
		_close_panel(was)
	elif id != "navigation" and demo.navigation_window != null and demo.navigation_window.visible:
		demo.close_navigation()
	interaction_origin = "strategy"
	focused = id
	focus_mesh = ""
	if not used_once:
		used_once = true
		set_glow(false)
		if demo.ship_hud != null:
			demo.ship_hud.hint.visible = false
	_cancel_confirm()
	if is_overlay:
		if resource_top_bar != null:
			resource_top_bar.advance()
		panel.visible = false
		if id == "town":
			var tc := _ensure_town_council()
			tc.open_panel()
		elif id == "contact":
			var cc := _ensure_contact_console()
			_sync_contact_voices()
			_refresh_contact(_civic_sim())
			if cc.flight != null:
				if demo.ship_hud != null and demo.ship_hud.has_card("arrival"):
					demo.dismiss_arrival()
				cc.flight.viewing_log = false
				cc.flight._render()
			cc.open_panel()
	else:
		if id == "comms":
			_comms().feed.begin_visit()
		_open_panel(id)
	_keep_chrome_z_order()
	if strategy_dock != null:
		strategy_dock.refresh()
	notify_prologue("open_" + id)
	used.emit(id, "open")
	return true


## D-150: a seated command origin hosts the same panel/handlers without desk reach or dolly.
func open_chair_system(id: String) -> void:
	if not command.visible or not command.authorized() or not ACTIONS.has(id): return
	interaction_origin = "chair"
	focused = id
	focus_mesh = ""
	_open_panel(id)


func close_chair_system() -> void:
	_cancel_confirm()
	if demo.crossing_review != null:
		demo.crossing_review.armed = false
		demo.crossing_review._resume_text()
	if demo.journey_map != null:
		demo.journey_map.disarm()
		demo.journey_map.release_commit()
		demo.journey_map.close_commit_dialog()
	if crew_console != null and crew_console.armed != "":
		var on_deck := crew_console.armed.begins_with(CrewConsole.ASSIGN)
		crew_console.armed = ""
		if not on_deck: # the situations deck redraws in place; a rebuild would drop its Hold marks
			crew_console._build()
	if focused != "":
		var was := focused
		focused = ""
		_close_panel(was)


func dolly_active() -> bool:
	return demo.director.blending()


# ------------------------------------------------------------------ walking

## Walk to a station's use point along WalkArea.path (WALK_SPEED_MPS, the WASD speed). From the
## lower deck it walks to the lift landing and says decisions need the bridge.
func walk_to(id: String) -> bool:
	if (not stations.has(id) and id != "chair") or not focused.is_empty() or demo.lift.travelling() or demo.seated():
		return false
	cancel_walk()
	var target: Vector3
	if demo.active_level != 0:
		target = demo.lift.BOARD_POINT
		target.y = 57.0
		walk_target = "lift"
		demo.note("Decisions are made on the bridge: take the lift (E at the landing).")
	else:
		target = demo.walk_bridge.closest_walkable(demo.chair_seat() - demo.chair_facing(), 3.) if id == "chair" else stations[id].use
		walk_target = id
	walking = demo.walk.path(demo.avatar_pos, target)
	if walking.is_empty():
		walk_target = ""
		demo.refuse("No walkable path to the %s from here." % ("captain's chair" if id == "chair" else stations[id].name))
		return false
	demo.camera_mode = "player"
	return true


## R2-CAMERA C2: walk to a point on the bridge (a sky view's anchor), same path and speed; WASD
## takes over. The walk target reads "point:<label>".
func walk_to_point(target: Vector3, label: String) -> bool:
	if not focused.is_empty() or demo.lift.travelling() or demo.active_level != 0 or demo.seated():
		return false
	cancel_walk()
	walking = demo.walk.path(demo.avatar_pos, target)
	if walking.is_empty():
		return false
	walk_target = "point:" + label
	demo.camera_mode = "player"
	return true


func cancel_walk() -> void:
	walking = PackedVector3Array()
	walk_target = ""
	_open_on_arrival = ""
	_ambient_glide = false
	_waypoint_glide = {}


## Non-blocking ambient Captain motion toward a station while a strategy panel stays open.
## Uses ShipWaypoints if available on disk, else falls back to WalkArea.path without delaying
## or closing the active screen.
func ambient_glide_to(id: String) -> bool:
	if demo == null or demo.active_level != 0 or (demo.lift != null and demo.lift.travelling()) or (demo.has_method("seated") and demo.seated()):
		return false
	if not stations.has(id) and id != "chair":
		return false
	_open_on_arrival = ""
	_waypoint_glide = {}
	if ResourceLoader.exists("res://demos/ship_waypoints.gd"):
		if _waypoints_script == null:
			_waypoints_script = ResourceLoader.load("res://demos/ship_waypoints.gd")
		if _waypoints_engine == null and _waypoints_script != null:
			if _waypoints_script.has_method("shared"):
				_waypoints_engine = _waypoints_script.call("shared")
			elif _waypoints_script.has_method("new"):
				_waypoints_engine = _waypoints_script.new()
		if _waypoints_engine != null and _waypoints_engine.has_method("plan_to_anchor"):
			var plan: Dictionary = _waypoints_engine.call("plan_to_anchor", demo.active_level, demo.avatar_pos, id)
			var pts: Variant = plan.get("points")
			if pts is PackedVector3Array and not (pts as PackedVector3Array).is_empty():
				_waypoint_glide = _waypoints_script.call("start_glide", plan) if _waypoints_script != null and _waypoints_script.has_method("start_glide") else plan
				walking = PackedVector3Array()
				walk_target = id
				_ambient_glide = true
				return true
	var target: Vector3 = demo.walk_bridge.closest_walkable(demo.chair_seat() - demo.chair_facing(), 3.0) if id == "chair" else stations[id].use
	if demo.avatar_pos.distance_to(target) <= 0.05:
		if stations.has(id):
			_face_captain_only(id)
		return true
	var p: PackedVector3Array = demo.walk.path(demo.avatar_pos, target)
	if p.is_empty():
		return false
	walking = p
	walk_target = id
	_ambient_glide = true
	return true


func is_ambient_gliding() -> bool:
	return _ambient_glide and (not walking.is_empty() or not _waypoint_glide.is_empty())


func _face_captain_only(id: String) -> void:
	var m := _mesh(STATIONS[id].walk)
	if m.is_empty():
		return
	var c: Vector3 = m.box.get_center()
	demo.captain_yaw = atan2(c.z - demo.avatar_pos.z, c.x - demo.avatar_pos.x)


func _advance_walk(dt: float) -> void:
	if demo.seated():
		cancel_walk()
		return
	if not _waypoint_glide.is_empty():
		var stepper: Variant = _waypoints_script if _waypoints_script != null and _waypoints_script.has_method("step_glide") else (_waypoints_engine if _waypoints_engine != null and _waypoints_engine.has_method("step_glide") else null)
		if stepper != null:
			var step_out: Dictionary = stepper.call("step_glide", _waypoint_glide, demo.avatar_pos, demo.captain_yaw, dt, WALK_SPEED_MPS, demo.camera_motion == "reduced")
			if step_out.get("state") is Dictionary:
				_waypoint_glide = step_out.state
			if step_out.get("pos") is Vector3:
				demo.avatar_pos = step_out.pos
			if step_out.has("yaw"):
				demo.captain_yaw = float(step_out.yaw)
			if bool(step_out.get("arrived", false)):
				_waypoint_glide = {}
				walk_target = ""
				_ambient_glide = false
			return
	if walking.is_empty():
		return
	var budget := WALK_SPEED_MPS * dt
	while budget > 0.0 and not walking.is_empty():
		var next: Vector3 = walking[0]
		var flat := Vector3(next.x - demo.avatar_pos.x, 0.0, next.z - demo.avatar_pos.z)
		var d := flat.length()
		var at_endpoint := d <= budget
		var p: Vector3 = next if at_endpoint else demo.avatar_pos + flat / d * budget
		# Execute on the surface reachable from this segment's current floor. A terrace
		# overhead is never an auto-walk destination merely because it is the highest hit.
		var floor_y: float = demo.walk.height_at_near(p.x, p.z, demo.avatar_pos.y)
		if is_nan(floor_y) or (at_endpoint and absf(floor_y - next.y) > WalkArea.STEP_M):
			cancel_walk()
			return
		demo.avatar_pos = Vector3(p.x, floor_y, p.z)
		if at_endpoint:
			walking.remove_at(0)
			budget -= d
		else:
			demo.captain_yaw = atan2(flat.z, flat.x)
			budget = 0.0
	if walking.is_empty():
		var id := walk_target
		var was_ambient := _ambient_glide
		var open_after_walk := _open_on_arrival == id and not id.is_empty()
		walk_target = ""
		_open_on_arrival = ""
		_ambient_glide = false
		if was_ambient:
			if stations.has(id):
				_face_captain_only(id)
			return
		if id == "chair": demo.sit_chair()
		if stations.has(id):
			face(id)
			if open_after_walk:
				use(id, "open")


## Turn the captain to face a station's walk mesh.
func face(id: String) -> void:
	var m := _mesh(STATIONS[id].walk)
	if m.is_empty():
		return
	var c: Vector3 = m.box.get_center()
	demo.captain_yaw = atan2(c.z - demo.avatar_pos.z, c.x - demo.avatar_pos.x)
	demo.camera.yaw = demo.captain_yaw # the developer free camera / tools' eye faces it too
	demo.camera.tilt = -18.0
	demo.camera_mode = "player"


## Tests and tools: stand at a station's use point, facing it (no walking time).
func go_to(id: String) -> void:
	cancel_walk()
	demo.avatar_pos = stations[id].use
	face(id)
	if demo.director.overridden:
		demo.camera.follow(demo.avatar_pos, demo.camera.tilt, demo.camera.yaw, 0.0)


## The console a canvas point is on (camera ray against the console collision), or "".
func station_at(canvas_point: Vector2) -> String:
	var px: Vector2 = demo.get_viewport().get_stretch_transform() * canvas_point
	var cam: Camera3D = demo.camera
	var from := cam.project_ray_origin(px)
	var q := PhysicsRayQueryParameters3D.create(from, from + cam.project_ray_normal(px) * 80.0)
	var hit: Dictionary = cam.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit.collider == null:
		return ""
	var n: Node = hit.collider
	while n != null and not mesh_station.has(String(n.name)):
		n = n.get_parent()
	return mesh_station.get(String(n.name), "") if n != null else ""


## A click: in strategy_mode, open the clicked console in 0 ms while gliding the Captain
## ambiently in the background; in legacy mode, use in reach else walk there.
func click(canvas_point: Vector2) -> bool:
	if not focused.is_empty() or demo.active_level != 0 or demo.seated():
		return false
	var id := station_at(canvas_point)
	if id.is_empty():
		return false
	if not stations[id].active:
		demo.refuse("The %s is offline (reserved for the crew)." % stations[id].name)
		return true
	if strategy_mode:
		var opened := open_strategy_station(id)
		if opened:
			ambient_glide_to(id)
		return opened
	for m: Dictionary in stations[id].meshes:
		if footprint_distance(m.box, demo.avatar_pos) <= REACH_M:
			return use(id, "open")
	return walk_to(id)


func aim(canvas_point: Vector2) -> void:
	_aimed = "" if not focused.is_empty() or demo.active_level != 0 else station_at(canvas_point)
	if not _aimed.is_empty() and not stations[_aimed].active:
		_aimed = ""


# ------------------------------------------------------------------ confirm (§C4)

## A confirm button for an irreversible action. Hold mode: hold 1.5 s; releasing restarts
## with no penalty. Press-twice mode: the first press relabels it "Confirm: <label>", the
## second runs it; Esc backs out. No deadline in either mode (NT2, NT3).
func confirm_button(id: String, action: String, label: String) -> Button:
	var b := Button.new()
	b.text = label + (" (hold)" if confirm_mode == "hold" else "")
	b.name = "Confirm_" + action
	b.button_down.connect(func() -> void: confirm_press(id, action, label, b))
	b.button_up.connect(func() -> void: confirm_release())
	return b


func confirm_press(id: String, action: String, label := "", button: Button = null) -> bool:
	if confirm_mode == "twice":
		if _confirm.get("armed", false) and _confirm.action == action:
			_cancel_confirm()
			return use(id, action)
		_cancel_confirm()
		_confirm = {"id": id, "action": action, "armed": true, "holding": false, "held_s": 0.0, "button": button, "label": label}
		if button != null:
			button.text = "Confirm: " + label
		return false
	_confirm = {"id": id, "action": action, "armed": false, "holding": true, "held_s": 0.0, "button": button, "label": label}
	return false


func confirm_release() -> void:
	if confirm_mode == "hold" and not _confirm.is_empty():
		_confirm.holding = false
		_confirm.held_s = 0.0
		_set_confirm_progress(0.0)


func confirm_armed() -> bool:
	return _confirm.get("armed", false)


func confirm_held_s() -> float:
	return _confirm.get("held_s", 0.0)


func _cancel_confirm() -> void:
	if not _confirm.is_empty() and _confirm.get("button") != null and is_instance_valid(_confirm.button):
		(_confirm.button as Button).text = _confirm.label + (" (hold)" if confirm_mode == "hold" else "")
	_confirm = {}


func _set_confirm_progress(f: float) -> void:
	if not _confirm.is_empty() and _confirm.get("button") != null and is_instance_valid(_confirm.button):
		(_confirm.button as Button).text = _confirm.label + (" (hold %d%%)" % int(f * 100.0) if f > 0.0 else " (hold)")


func set_confirm_mode(mode: String) -> void:
	confirm_mode = mode if mode in ["hold", "twice"] else "hold"
	_cancel_confirm()
	if demo.journey_map != null:
		demo.journey_map.set_confirm_twice(confirm_mode == "twice")
	_refresh_panel()


## Esc while a press-twice confirm is armed backs out of it (and nothing else).
func escape() -> bool:
	if not _open_on_arrival.is_empty():
		cancel_walk()
		return true
	if focused == "navigation" and demo.journey_map != null and demo.journey_map.armed:
		demo.journey_map.disarm()
		return true
	if confirm_armed():
		_cancel_confirm()
		return true
	if command.visible:
		if focused == "crew" and crew_console != null:
			var back := InputEventKey.new()
			back.physical_keycode = KEY_ESCAPE; back.pressed = true
			if crew_console.key(back): return true
		if focused == "archive" and news_panel != null:
			if news_panel.visible or legacy_screen.visible or answer_panel.visible:
				news_panel.close(); legacy_screen.visible = false; answer_panel.visible = false
				return true
		if focused == "navigation" and demo.journey_map != null and demo.journey_map.dialog.visible:
			demo.journey_map.close_commit_dialog()
			return true
		if command.selected != "overview": command.select_system("overview")
		else: command.close()
		return true
	if not focused.is_empty():
		leave()
		return true
	return false


# ------------------------------------------------------------------ the fake clock

func advance(dt: float) -> void:
	dt = maxf(dt, 0.0)
	now_s += dt
	command.advance()
	var escape_active := _is_escape_flight_active()
	if demo != null and demo.ship_hud != null and demo.ship_hud.has_method("set_top_right_gutter"):
		demo.ship_hud.call("set_top_right_gutter", 204.0 if has_ai_badge() else 0.0)
	if strategy_dock != null:
		strategy_dock.set_intro_flight_mode(escape_active)
		strategy_dock.advance()
	if resource_top_bar != null:
		resource_top_bar.advance()
	if mini_star_map != null and mini_star_map.has_method("advance"):
		mini_star_map.call("advance", dt)
	if panel.visible and (command == null or not command.visible):
		if panel_window == null or not panel_window.has_custom_position:
			var want_top := top_chrome_bottom() + 8.0
			if absf(panel.position.y - want_top) > 1.0:
				_layout_panel()
		_keep_chrome_z_order()
	_sync_bottom_hint_layout()
	_sync_ai_indicator_spire_hook()
	_advance_prologue_hooks(dt)
	_sync_top_right_chrome_layout()
	if demo != null and demo.journey_map != null and demo.journey_map.observation_panel != null:
		connect_observation_panel(demo.journey_map.observation_panel)
	if archive_ask.check_timeout():
		_show_answer()
	_advance_walk(dt)
	if focused == "comms" and comms_station != null and comms_station.is_inside_tree():
		comms_station.advance(dt)
	if _confirm.get("holding", false):
		_confirm.held_s += dt
		_set_confirm_progress(minf(1.0, _confirm.held_s / HOLD_S))
		if _confirm.held_s >= HOLD_S:
			var c := _confirm
			_confirm = {}
			use(c.id, c.action)
	if not _glow.is_empty():
		var a := 0.18 + 0.14 * sin(now_s * TAU / 2.4)
		for g in _glow:
			(g[1] as StandardMaterial3D).albedo_color.a = a
	_refresh_screens()


# ------------------------------------------------------------------ onboarding glow

## The Voyage console and the navigation station glow softly until the first console use
## (a display cue, not a timer: it ends only on use).
func set_glow(on: bool) -> void:
	for g in _glow:
		(g[0] as MeshInstance3D).material_overlay = null
	_glow = []
	if not on:
		return
	for id in ["voyage", "navigation"]:
		for m: Dictionary in stations[id].meshes:
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			mat.albedo_color = Color(0.35, 0.75, 1.0, 0.2)
			(m.node as MeshInstance3D).material_overlay = mat
			_glow.append([m.node, mat])


func glowing() -> bool:
	return not _glow.is_empty()


# ------------------------------------------------------------------ idle screens (display only)

func _build_screens() -> void:
	for id: String in stations:
		var st: Dictionary = stations[id]
		if st.meshes.is_empty():
			continue
		var m: Dictionary = _mesh(STATIONS[id].walk)
		var vp := SubViewport.new()
		vp.size = Vector2i(384, 128)
		vp.transparent_bg = false
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var bg := ColorRect.new()
		bg.color = Color(0.02, 0.05, 0.09) if st.active else Color(0.01, 0.01, 0.012)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vp.add_child(bg)
		var l := ComposedBinding.new() if id in ["archive", "crew", "comms"] else Label.new()
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 26)
		l.theme = StapledonTheme.theme() # the screen's own viewport: the theme set on the label (R2-BRIDGE-STYLE ST4)
		l.theme_type_variation = "HUDAccent" if st.active else "HUDDisabled"
		vp.add_child(l)
		add_child(vp)
		var quad := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.84, 0.28)
		quad.mesh = qm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture = vp.get_texture()
		quad.material_override = mat
		quad.name = "IdleScreen_" + id
		var c: Vector3 = m.box.get_center()
		var out := Vector3(m.use.x - c.x, 0.0, m.use.z - c.z)
		out = out.normalized() if out.length() > 1e-3 else Vector3(1, 0, 0)
		# On the console's face toward its use point, at about chest height.
		var half: float = absf(out.x) * m.box.size.x * 0.5 + absf(out.z) * m.box.size.z * 0.5
		# A rotated console's axis-aligned box overstates its depth: stay well in front of the
		# captain's use point.
		half = minf(half, Vector2(m.use.x - c.x, m.use.z - c.z).length() - 1.0)
		var pos: Vector3 = Vector3(c.x, m.box.position.y + minf(1.3, m.box.size.y * 0.75), c.z) + out * (half + 0.04)
		# The screen belongs to its authored housing; a closer working point must not bury it.
		var screen: Variant = demo.manifest.get("stations",{}).get(id,{}).get("screen_ship_m")
		if screen is Array and screen.size()==3 and screen.all(func(value: Variant)->bool:return (value is float or value is int) and is_finite(float(value))):
			pos = ShipFrame.gltf_from_structure(screen)
		demo.geometry.add_child(quad)
		quad.global_transform = Transform3D(Basis.looking_at(-out, Vector3.UP), pos)
		screens[id] = {"viewport": vp, "label": l, "text": "", "quad": quad}
		st["screen"] = pos
	_refresh_screens()


func screen_text(id: String) -> String:
	if not stations[id].active:
		return "offline"
	match id:
		"navigation":
			if demo.black_hole != null:
				var nl: String = demo.black_hole.next_label()
				return "Sgr A*\n" + ("next: " + nl if not nl.is_empty() else "last stop reached")
			if demo.live_journey:
				return "→ " + demo.stop_name()
			if demo.solar_tour != null:
				return "Guided voyage holds the course"
			return "No course set" if demo.journey_map == null or demo.journey_map.journey_state() != "planned" else "Course plotted · commit here"
		"voyage":
			if demo.solar_tour != null:
				return "Guided voyage\n" + ("→ " + demo.solar_tour.leg_name() if demo.live_journey else "at " + demo.solar_tour.leg_name())
			return "Guided voyage ready"
		"crew":
			var sim = demo.get("journey_sim") if demo != null else null
			var c: Dictionary = (sim as SimBridge).crew if sim is SimBridge else {}
			if c.is_empty():
				return "Crew console\nno crew aboard yet"
			if not c.get("holds", []).is_empty():
				return "Crew console\nneeds you"
			return "Crew console\n%s working" % DisplayBinding.format_field(crew_screen_view(), "client.crew.working", "%d")
		"archive":
			var view := archive_screen_view()
			return "Archive\n%s entries open" % DisplayBinding.format_field(view, "client.archive.unlocked_count", archive_count_format(view))
		"comms":
			var w: Dictionary = demo.sky_world if demo.sky_world is Dictionary else {}
			if not w.get("earth") is Dictionary: return CommsPanel.copy().screen_no_link
			return "Comms\n" + (DisplayBinding.format_field(w, "earth.at_home", "comms_home_short") if w.earth.get("at_home") == true else "Earth at " + DisplayBinding.format_field(w, "earth.newest_light_year", "comms_clock"))
	return ""


func archive_screen_view() -> Dictionary:
	var unlocked: Variant = GalaxyMap.field_value(demo.sky_world, "consequence.archive.unlocked") if demo.sky_world is Dictionary else null
	return {"client": {"archive": {"unlocked_count": unlocked.size() if unlocked is Array else "no", "empty": ""}}}


## The Crew console screen's count, as a bound field (the display audit traces it to the crew).
func crew_screen_view() -> Dictionary:
	var sim = demo.get("journey_sim") if demo != null else null
	var c: Dictionary = (sim as SimBridge).crew if sim is SimBridge else {}
	var working: int = c.get("members", []).filter(func(m): return m.get("work") is Dictionary and str(m["work"].get("status", "")) == "working").size()
	return {"client": {"crew": {"working": working, "status": "no crew aboard yet" if c.is_empty() else ("needs you" if not c.get("holds", []).is_empty() else ""), "empty": ""}}}


func archive_count_format(view: Dictionary) -> String:
	# JSON replay reads integer counts as floats; %d preserves the original size() text.
	return "%s" if view.client.archive.unlocked_count is String else "%d"


func _refresh_screens() -> void:
	for id: String in screens:
		var t := screen_text(id)
		if id == "archive":
			var binding := screens[id].label as ComposedBinding
			var view := archive_screen_view()
			binding.record_context = true
			binding.compose(["Archive\n", ["client.archive.unlocked_count", archive_count_format(view)], " entries open"] if stations[id].active else ["offline", ["client.archive.empty", "text"]])
			binding.update_from(view)
		if id == "crew":
			var binding := screens[id].label as ComposedBinding
			var view := crew_screen_view()
			binding.record_context = true
			var words: String = view.client.crew.status
			binding.compose(["offline", ["client.crew.empty", "text"]] if not stations[id].active else (["Crew console\n", ["client.crew.status", "%s"]] if not words.is_empty() else ["Crew console\n", ["client.crew.working", "%d"], " working"]))
			binding.update_from(view)
		if id == "comms": # R3-EARTH-LINK EL3: Earth's newest light, from the sim; no link in a black hole's session
			var binding := screens[id].label as ComposedBinding
			var w: Dictionary = demo.sky_world if demo.sky_world is Dictionary else {}
			var linked: bool = w.get("earth") is Dictionary
			binding.record_context = true
			binding.compose((CommsPanel.copy().screen_home if w.earth.get("at_home") == true else CommsPanel.copy().screen) if linked else [CommsPanel.copy().screen_no_link, ["client.comms.empty", "text"]])
			binding.update_from(w if linked else {"client": {"comms": {"empty": ""}}})
		if t != screens[id].text:
			screens[id].text = t
			if id not in ["archive", "crew", "comms"]: (screens[id].label as Label).text = t
			(screens[id].viewport as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


# ------------------------------------------------------------------ the focused panel

func _build_panel() -> void:
	panel_layer.layer = 14
	add_child(panel_layer)
	panel.name = "ConsolePanel"
	panel.visible = false
	panel.theme = StapledonTheme.theme()
	panel.theme_type_variation = "HUDSheet"
	panel_layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	panel_title.add_theme_font_size_override("font_size", 18)
	panel_title.theme_type_variation = "HUDCardTitle"
	panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(panel_title)
	step_back.text = "Step back [Esc]"
	step_back.focus_mode = Control.FOCUS_NONE
	step_back.pressed.connect(leave)
	head.add_child(step_back)
	panel_window = MovableHudWindow.attach(panel, "Console", head, {
		"minimize_insert_index": 1,
		"keep_on_top": func() -> void:
			_keep_chrome_z_order(),
		"on_dragged": func() -> void:
			if focused == "archive":
				_fit_archive(),
		"on_minimized_changed": _on_console_panel_minimized,
	})
	panel_body.add_theme_constant_override("separation", 6)
	panel_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(body_scroll)
	body_scroll.add_child(panel_body)


## The panel's rect: below the status strip, left of the card column, above the prompt.
## The navigation station's map takes the full width (the cards wait under it).
func panel_rect() -> Rect2:
	if command != null and command.visible:
		return command.content_rect()
	var hud: ShipHud = demo.ship_hud
	var bottom := 64.0
	var top_chrome := top_chrome_bottom()
	if focused == "crew":
		if interaction_origin == "strategy" and strategy_dock != null and strategy_dock.visible:
			var top_c := top_chrome + 8.0
			return Rect2(Vector2(ShipHud.MARGIN, top_c), Vector2(maxf(240.0, hud.size.x - 2.0 * ShipHud.MARGIN), maxf(160.0, hud.size.y - top_c - bottom)))
		return crew_panel_rect(hud.size, top_chrome)
	var top := top_chrome + 8.0
	var right := hud.size.x - ShipHud.MARGIN if focused == "navigation" else hud.column.position.x - ShipHud.MARGIN
	return Rect2(Vector2(ShipHud.MARGIN, top), Vector2(maxf(240.0, right - ShipHud.MARGIN), maxf(160.0, hud.size.y - top - bottom)))


## R2-CREW-CONSOLE-V2 V3: the Crew console takes the whole width under the HUD strip, as the helm
## does, and the height down to the prompt line (the board and the two-panel call both need it).
const CREW_BOTTOM := 24.0
static func crew_panel_rect(view: Vector2, strip_bottom: float) -> Rect2:
	var top := strip_bottom + 8.0
	return Rect2(Vector2(ShipHud.MARGIN, top), Vector2(maxf(240.0, view.x - 2.0 * ShipHud.MARGIN), maxf(160.0, view.y - top - CREW_BOTTOM)))


func has_ai_badge() -> bool:
	if demo == null:
		return false
	var ind: Variant = demo.get("ai_indicator")
	if ind == null:
		var ai_sess: Variant = demo.get("ai_session")
		if ai_sess != null:
			ind = ai_sess.get("indicator")
	if ind is AiIndicator:
		var ai := ind as AiIndicator
		return is_instance_valid(ai) and ai.visible and (ai.button == null or ai.button.visible)
	return ind != null


func top_chrome_bottom() -> float:
	var b := 56.0
	if demo != null and demo.ship_hud != null:
		b = demo.ship_hud.strip_bottom()
	if resource_top_bar != null and resource_top_bar.visible:
		b = maxf(b, resource_top_bar.bar_bottom())
	return b


func top_right_chrome_bottom() -> float:
	var has_ai := has_ai_badge()
	if demo == null or demo.ship_hud == null:
		return 64.0 if has_ai else 56.0
	var hud: ShipHud = demo.ship_hud
	var y: float = maxf(hud.strip_bottom() + 8.0, 64.0 if has_ai else 0.0)
	if resource_top_bar != null and resource_top_bar.visible:
		y = maxf(y, resource_top_bar.bar_bottom() + 8.0)
	if spire_prologue != null and spire_prologue.visible and spire_prologue.compass_panel != null and spire_prologue.compass_panel.visible:
		var comp := spire_prologue.compass_panel
		var hud_w: float = hud.size.x if hud.size.x > 0.0 else 1280.0
		var comp_w := maxf(comp.size.x, comp.get_combined_minimum_size().x)
		var comp_h := maxf(comp.size.y, comp.get_combined_minimum_size().y)
		if comp.position.x + comp_w > hud_w - hud.card_width() - 24.0:
			y = maxf(y, comp.position.y + comp_h + 8.0)
	return y


func _sync_top_right_chrome_layout() -> void:
	if demo == null or demo.ship_hud == null:
		return
	var hud: ShipHud = demo.ship_hud
	if hud.has_method("set_top_right_gutter"):
		hud.call("set_top_right_gutter", 204.0 if has_ai_badge() else 0.0)
	if hud.has_method("set_top_right_clearance"):
		hud.call("set_top_right_clearance", top_right_chrome_bottom())


## Wave 10 Slice 6 (W10-UX): 0 ms direct entry to Speak to the Spire / Archive Ask terminal.
func open_spire_dialogue() -> bool:
	if not open_strategy_station("archive"):
		return false
	if ask_field != null and is_instance_valid(ask_field):
		ask_field.placeholder_text = "Speak to the Spire..."
		if ask_field.is_inside_tree():
			ask_field.grab_focus()
	return focused == "archive" and panel.visible and ask_field != null


## Wave 10 Slice 6 (W10-UX): Rebinds the shipboard top-right AiIndicator badge to open Speak to
## the Spire without editing ui/ai_indicator.gd (keeping ai_bridge_mutants.sh intact).
## Top-left [AI keys] continues invoking ind.toggle_panel() directly for key/budget settings.
func bind_ai_indicator_to_spire(ind: AiIndicator) -> bool:
	if ind == null or not is_instance_valid(ind) or ind.button == null:
		return false
	if _bound_ai_indicator != ind:
		_bound_ai_indicator = ind
		if ind.button.pressed.is_connected(ind.toggle_panel):
			ind.button.pressed.disconnect(ind.toggle_panel)
		if not ind.button.pressed.is_connected(_on_ai_indicator_spire_pressed):
			ind.button.pressed.connect(_on_ai_indicator_spire_pressed)
		if ind.button.get_child_count() > 0 and ind.button.get_child(0) is HBoxContainer:
			var row_box := ind.button.get_child(0) as HBoxContainer
			if row_box.get_node_or_null("SpireSpeakGlyph") == null:
				var sp_glyph := ConsoleIcons.Glyph.new("spire_speak", Vector2(18, 18), StapledonTheme.TEAL_LIGHT, StapledonTheme.OCHRE_LIGHT)
				sp_glyph.name = "SpireSpeakGlyph"
				sp_glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				row_box.add_child(sp_glyph)
		ConsoleIcons.bind_hover(
			ind.button,
			"Speak to the Spire",
			"4",
			func() -> String:
				var base := ind.text() if ind.session != null else "Archive voice"
				return "Open the Spire dialogue terminal · %s (use top-left AI keys for settings)" % base
		)
	var base_tip := ind.text() if ind.session != null else "AI live"
	var want_tip := "Speak to the Spire [4] · %s" % base_tip
	if ind.button.tooltip_text != want_tip:
		ind.button.tooltip_text = want_tip
	return true


func _on_ai_indicator_spire_pressed() -> void:
	open_spire_dialogue()


func _sync_ai_indicator_spire_hook() -> void:
	if demo == null:
		return
	if strategy_mode:
		var mb: Variant = demo.get("menu_button")
		if mb is Button:
			var mbtn := mb as Button
			if mbtn.text != "≡":
				mbtn.text = "≡"
				mbtn.tooltip_text = "Main menu [Esc]"
				mbtn.custom_minimum_size = Vector2(28.0, 26.0)
				mbtn.add_theme_font_size_override("font_size", 12)
		var akb: Variant = demo.get("ai_keys_button")
		if akb is Button:
			var kbtn := akb as Button
			if kbtn.text != "✦":
				kbtn.text = "✦"
				kbtn.tooltip_text = "AI & Spire link"
				kbtn.custom_minimum_size = Vector2(28.0, 26.0)
				kbtn.add_theme_font_size_override("font_size", 12)
	var ai_sess: Variant = demo.get("ai_session")
	if ai_sess == null:
		return
	var ind: Variant = ai_sess.get("indicator")
	if ind is AiIndicator:
		bind_ai_indicator_to_spire(ind as AiIndicator)


func _on_console_panel_minimized(minimized: bool) -> void:
	if focused == "archive":
		if demo != null and demo.codex != null and demo.codex.panel != null:
			demo.codex.panel.visible = not minimized
		if minimized:
			if news_panel != null:
				news_panel.visible = false
			if legacy_screen != null:
				legacy_screen.visible = false
			if answer_panel != null:
				answer_panel.visible = false
		else:
			_fit_archive()


func _is_recording_display_audit() -> bool:
	if demo != null and demo.get("setup_options") is Dictionary:
		return not str((demo.setup_options as Dictionary).get("record", "")).is_empty()
	return false


func _keep_chrome_z_order() -> void:
	if resource_top_bar != null and is_instance_valid(resource_top_bar):
		resource_top_bar.move_to_front()
	if strategy_dock != null and is_instance_valid(strategy_dock):
		strategy_dock.move_to_front()


func _open_panel(id: String) -> void:
	if panel_window != null:
		panel_window.sync_host_closed()
		panel_window.set_title(stations[id].name)
	if resource_top_bar != null:
		resource_top_bar.advance()
	panel_title.text = stations[id].name
	panel.visible = true
	_refresh_panel()
	_layout_panel()
	_keep_chrome_z_order()
	_layout_panel.call_deferred() # wrapped labels know their height a frame later


## The helm and the Archive take the whole region; the Voyage console's panel is compact
## at the left, so its console stays in view beside it.
func _layout_panel() -> void:
	var r := panel_rect()
	var keep_pos := panel_window != null and panel_window.has_custom_position and (command == null or not command.visible)
	if not keep_pos:
		panel.position = r.position
	if command != null and command.visible:
		var compact: StyleBox = panel.get_theme_stylebox("panel").duplicate()
		compact.content_margin_left = 4.
		compact.content_margin_right = 4.
		panel.add_theme_stylebox_override("panel", compact)
		panel.custom_minimum_size = Vector2.ZERO
		panel.size = r.size
		step_back.visible = false
	elif focused == "voyage":
		panel.custom_minimum_size = Vector2(minf(r.size.x * 0.42, 420.0), 0.0)
		panel.size = Vector2(panel.custom_minimum_size.x, panel.get_combined_minimum_size().y)
	elif focused == "crew":
		panel.custom_minimum_size = r.size
		panel.size = r.size
	else:
		panel.custom_minimum_size = r.size
		panel.size = r.size
	if command == null or not command.visible:
		panel.remove_theme_stylebox_override("panel")
		step_back.visible = true
	if focused == "archive":
		_fit_archive()
	_keep_chrome_z_order()


## The codex and the reading panels fill the Archive terminal below its two rows, laid out with
## the terminal (again a frame later, when the HUD strip above has its final height).
func _fit_archive() -> void:
	if demo.codex != null and demo.codex.panel != null:
		_fit_reading(demo.codex.panel)
	if news_panel != null:
		for c: Control in [news_panel, legacy_screen, answer_panel]:
			_fit_reading(c)


func _close_panel(id: String) -> void:
	if panel_window != null:
		panel_window.sync_host_closed()
	panel.visible = false
	if id == "town" and town_council != null:
		if town_council.window_ctrl != null:
			town_council.window_ctrl.sync_host_closed()
		town_council.visible = false
	if id == "contact" and contact_console != null:
		if contact_console.window_ctrl != null:
			contact_console.window_ctrl.sync_host_closed()
		contact_console.visible = false
	for c in panel_body.get_children():
		panel_body.remove_child(c)
		if c != comms_station and c != crew_console and c != earth_uplink_bar: # persistent systems keep pending responses and selection
			c.queue_free()
	if id == "navigation":
		demo.close_navigation()
	if id == "archive" and demo.codex != null:
		demo.codex.close()
		(demo.codex.get_parent() as CanvasLayer).layer = 13
	if id == "archive" and news_panel != null:
		news_panel.close(); legacy_screen.visible = false; answer_panel.visible = false


func _civic_sim() -> SimBridge:
	if demo == null:
		return null
	var sim: Variant = demo.get("journey_sim")
	if not (sim is SimBridge):
		return null
	var sb := sim as SimBridge
	if not sb.has_method("civic_curriculum"):
		return null
	var minor := int(sb.hello_reply.get("proto", {}).get("minor", 0))
	if minor < SimBridge.CIVIC_MINOR and sb.civic.is_empty():
		return null
	return sb


func _forward_town_policy_to_sim(change: Dictionary) -> void:
	var sb := _civic_sim()
	if sb == null or town_council == null:
		return
	var kind := str(change.get("kind", ""))
	match kind:
		"curriculum", "minor_curriculum":
			sb.civic_curriculum(town_council.primary_curriculum, town_council.minor_curriculum)
		"birth_policy":
			sb.civic_birth_policy(str(change.get("birth_policy", town_council.birth_policy)))
		"garden_mix":
			var bm: Dictionary = change.get("bed_mix", town_council.bed_mix) if change.get("bed_mix") is Dictionary else town_council.bed_mix
			var food := clampi(int(round(float(bm.get("staple_pct", 45.0)))), 0, 100)
			var oxy := clampi(int(round(float(bm.get("water_membrane_pct", 20.0)))), 0, 100 - food)
			var med := clampi(int(round(float(bm.get("xeno_trial_pct", 10.0)))), 0, 100 - food - oxy)
			var mem := maxi(0, 100 - food - oxy - med)
			sb.civic_beds(food, oxy, med, mem)
		"ritual":
			sb.civic_festival(str(change.get("ritual", "founding_day")))


func _refresh_contact(sb: SimBridge) -> void:
	if contact_console == null or sb == null:
		return
	var current: Dictionary = sb.civic.get("contact",{})
	if not current.has("transmission_seq"):
		return
	var voices: Array = sb.civic.get("town",{}).get("voices",[])
	contact_console.present_flight(_orbital_place,current,voices)
	var panel := contact_console.flight
	panel.submitted = sb.contact_order_pending
	var holds: Array = sb.crew.get("holds",[])
	panel.hold_reason = ""
	if not holds.is_empty():
		panel.hold_reason = "%s %s" % [holds[0].name, holds[0].line]
	if not panel.resolve_hold.is_connected(_open_contact_hold):
		panel.resolve_hold.connect(_open_contact_hold)
	panel.inbox_button.visible = _event_deck_enabled and voyage_event_deck != null and voyage_event_deck.has_dispatches()
	panel._render()


func _open_contact_hold() -> void:
	var sb := _civic_sim()
	if sb == null:
		return
	var holds: Array = sb.crew.get("holds",[])
	if holds.is_empty():
		_refresh_contact(sb)
		return
	if open_strategy_station("crew") and crew_console != null:
		crew_console.press("call:"+str(holds[0].actor))


func _forward_contact_action_to_sim(act: Dictionary) -> void:
	var sb := _civic_sim()
	if contact_console == null:
		return
	var kind := str(act.get("kind",""))
	if kind == "inspect_body_closeup":
		return
	if sb == null:
		contact_console.flight_failed("Ship link unavailable")
		return
	var info: Dictionary = sb.civic.get("contact",{})
	var host := str(act.get("target", ""))
	var live := contact_console.flight != null
	if sb.contact_order_pending:
		return
	var ok := false
	var feedback := ""
	var order := {}
	var duration := 0.0
	match kind:
		"beam_earth":
			if live and not host.is_empty():
				order = SimBridge.civic_contact_action_intent(host,"beam_exchange",str(act.get("tx_id","")))
		"decode_assign":
			if live and host == info.get("carrier_host_id") and not host.is_empty():
				order = SimBridge.civic_contact_action_intent(host,"decode","deep")
				duration = float(info.get("decode_dtau",0.0))
				feedback = "Linguists completed %d days of work." % int(info.get("decode_days",0))
		"compose_send":
			var ids: Array = act.get("payload_ids",[])
			if live and ids.size() == 1 and not host.is_empty():
				order = SimBridge.compose_contact_intent(host,str(act.get("body_id","")),
					str(act.get("tx_id","")),str(ids[0]),str(act.get("speaker_id","")),bool(act.get("hedged",false)))
		"wait_for_reply":
			if live and not host.is_empty():
				order = SimBridge.civic_contact_action_intent(host,"wait_for_reply",str(act.get("tx_id","")))
	if not live:
		return
	if not order.is_empty() and sb.begin_contact_order(order,duration):
		var result := SimBridge.DRAIN_LATE
		while result == SimBridge.DRAIN_LATE:
			await demo.get_tree().process_frame
			if not is_instance_valid(demo) or sb != _civic_sim():
				return
			result = sb.poll_contact_order()
		ok = result == SimBridge.DRAIN_OK
	_refresh_contact(sb)
	var refused := sb.caller_refused()
	if not ok:
		contact_console.flight_failed(sb.last_error if not sb.last_error.is_empty() else "Channel unavailable")
	elif not refused.is_empty():
		contact_console.flight_failed(str(refused[0].get("reason","Order refused")))
	else:
		contact_console.flight.report(feedback)
		if demo.journey_map != null:
			demo.journey_map.refresh()
		demo._apply_journey_world()
		_sync_event_deck_visibility()


## Give a dispatch the keyboard as well as a visible card. A chart has its
## own child window, so rendering a card above the station alone is insufficient.
func _focus_dispatch() -> void:
	if demo.sky_only:
		demo.toggle_sky_only()
	if demo.body_closeup_open():
		demo.close_body_closeup()
	if command != null and command.visible:
		command.close()
	if not focused.is_empty():
		leave(true)
	if demo.navigation_window != null and demo.navigation_window.visible:
		demo.close_navigation()
	voyage_event_deck.station_open = false


func dispatch_shortcut(event: InputEvent) -> bool:
	if not event is InputEventKey or not event.pressed or event.echo or event.alt_pressed or event.is_command_or_control_pressed():
		return false
	if event.keycode != KEY_F6 and event.physical_keycode != KEY_F6:
		return false
	if not strategy_mode or not _event_deck_enabled or voyage_event_deck == null or not voyage_event_deck.has_dispatches():
		return false
	if demo.crossing_review != null and demo.crossing_review.visible:
		return false
	_open_contact_inbox()
	return true


func _open_contact_inbox() -> void:
	if voyage_event_deck == null or not voyage_event_deck.has_dispatches():
		return
	_focus_dispatch()
	_sync_event_deck_visibility()
	if not voyage_event_deck.is_card_open() and not voyage_event_deck.open_pending_alert():
		voyage_event_deck.open_dispatch(str(voyage_event_deck._ordered_dispatches()[0].id))
	if voyage_event_deck._orbital_brief():
		voyage_event_deck.complete_stream()
	_sync_event_deck_visibility()

func _show_contact_receipts(sb: SimBridge) -> void:
	if sb == null or voyage_event_deck == null:
		return
	var state: Dictionary = sb.civic.get("contact",{})
	var exchanges: Array = state.get("exchanges",[])
	if exchanges.is_empty() or is_same(exchanges,_delivered_exchanges):
		return
	var pending := false
	for packet: Dictionary in exchanges:
		if str(packet.get("event_json","")).is_empty() or voyage_event_deck.has_contact_reply(packet):
			continue
		if packet.get("first_contact",false):
			if voyage_event_deck.is_card_open():
				pending = true
				continue
			_focus_dispatch()
		if voyage_event_deck.accept_contact_reply(packet):
			var bp := str(packet.get("blueprint_id",""))
			var reg: Dictionary = sb.civic.get("town",{}).get("blueprints",{})
			if not bp.is_empty() and bp in reg.get("discovered",[]) and bp not in reg.get("fabricated",[]):
				_ensure_town_council().apply_blueprint_registry(reg)
				notify_prologue("blueprint_discovered")
			_refresh_contact(sb)
	if not pending:
		_delivered_exchanges = exchanges


func _ensure_town_council() -> TownCouncilPanel:
	if town_council == null:
		town_council = TownCouncilPanel.new()
		town_council.closed.connect(func() -> void:
			if focused == "town": leave())
		town_council.policy_changed.connect(func(change: Dictionary) -> void:
			notify_prologue("town_curriculum_set")
			_forward_town_policy_to_sim(change))
		town_council.blueprint_fabricated.connect(_on_blueprint_fabricated)
		town_council.voice_status_changed.connect(func(_vid: String, _alive: bool) -> void:
			_sync_contact_voices())
		panel_layer.add_child(town_council)
		if strategy_dock != null:
			strategy_dock.move_to_front()
	return town_council


func _ensure_contact_console() -> ContactConsole:
	if contact_console == null:
		contact_console = ContactConsole.new()
		contact_console.closed.connect(func() -> void:
			if focused == "contact": leave())
		contact_console.contact_action.connect(_forward_contact_action_to_sim)
		contact_console.inbox_requested.connect(_open_contact_inbox)
		contact_console.blueprint_discovered.connect(func(bp: Dictionary) -> void:
			_ensure_town_council().add_discovered_blueprint(bp)
			notify_prologue("blueprint_discovered"))
		if contact_console.has_signal("sky_survey_requested"):
			contact_console.connect("sky_survey_requested", func() -> void:
				if strategy_dock != null:
					strategy_dock.trigger("telescope"))
		if contact_console.has_signal("star_chart_requested"):
			contact_console.connect("star_chart_requested", func() -> void:
				open_strategy_station("navigation"))
		for bp_id: String in _unlocked_blueprints:
			if bool(_unlocked_blueprints[bp_id]):
				contact_console.unlock_blueprint(bp_id)
		panel_layer.add_child(contact_console)
		if strategy_dock != null:
			strategy_dock.move_to_front()
	return contact_console


func _sync_contact_voices() -> void:
	if town_council != null and contact_console != null:
		contact_console.sync_voices(town_council.get_all_voices())


func _on_blueprint_fabricated(bp_id: String) -> void:
	_unlocked_blueprints[bp_id] = true
	var sb := _civic_sim()
	if sb != null:
		sb.civic_fabricate(bp_id)
	notify_prologue("blueprint_fabricated")
	if _event_deck_enabled and voyage_event_deck != null:
		var bp_title := bp_id
		if town_council != null:
			for bp: Dictionary in town_council.blueprints:
				if str(bp.get("id", "")) == bp_id:
					bp_title = str(bp.get("name", bp_id))
					break
		voyage_event_deck.sync_civic(sb)
		voyage_event_deck.announce_blueprint_completed(bp_id, bp_title, _event_deck_context())
		_sync_event_deck_visibility()
	if contact_console != null:
		contact_console.unlock_blueprint(bp_id)
	if demo != null and demo.journey_map != null and demo.journey_map.observation_panel != null:
		connect_observation_panel(demo.journey_map.observation_panel)
	for obs in _wired_obs_panels:
		if is_instance_valid(obs) and obs.has_method("unlock_blueprint"):
			obs.unlock_blueprint(bp_id)


func connect_observation_panel(obs: Control) -> void:
	if obs == null:
		return
	if demo != null and demo.journey_map != null and obs.has_method("attach_finder_overlay"):
		obs.call("attach_finder_overlay", demo.journey_map.finder_overlay)
	if not _wired_obs_panels.has(obs):
		_wired_obs_panels.append(obs)
		# GalaxyMap's shared observation_panel already owns its single open_map callback (CaptainCommand AC);
		# only attach _on_observation_open_map to standalone panels without an open_map listener.
		if obs.has_signal("open_map") and obs.open_map.get_connections().is_empty():
			obs.open_map.connect(_on_observation_open_map)
		var dwell_cb := _on_observation_dwell.bind(obs)
		if obs.has_signal("dwell_requested") and not obs.dwell_requested.is_connected(dwell_cb):
			obs.dwell_requested.connect(dwell_cb)
	for bp_id: String in _unlocked_blueprints:
		if bool(_unlocked_blueprints[bp_id]) and obs.has_method("unlock_blueprint"):
			obs.unlock_blueprint(bp_id)


func _on_observation_dwell(_dwell_mode: String, obs: Control = null) -> void:
	notify_prologue("sky_survey_dwell")
	if obs != null:
		announce_observation_discoveries(obs)


func announce_observation_discoveries(obs: Control) -> void:
	if not _event_deck_enabled or voyage_event_deck == null or obs == null:
		return
	if not obs.has_method("visible_sky_detections"):
		return
	var dets: Array = obs.call("visible_sky_detections")
	var ctx := _event_deck_context()
	# Prioritize biosignature, then technosignature, then Gaia DR4 dormant dark mass discoveries.
	for pass_kind: String in ["bio", "tech", "bh"]:
		for det_var in dets:
			if not (det_var is Dictionary):
				continue
			var det: Dictionary = det_var
			var snr := float(det.get("snr", 0.0))
			if snr < 5.0:
				continue
			var star_id := str(det.get("star_id", ""))
			if star_id.is_empty():
				continue
			var star_name := str(det.get("label", star_id))
			var dist_ly := float(det.get("distance_ly", 0.0))
			var channel := str(det.get("channel", ""))
			var ch_low := channel.to_lower()
			var kind_low := str(det.get("kind", "")).to_lower()
			var is_bh := kind_low == "dormant_bh" or ch_low.contains("dark mass") or star_name.to_lower().begins_with("gaia bh")
			var is_bio := (not is_bh) and (kind_low == "biosignature" or ch_low.contains("o2") or ch_low.contains("red_edge") or ch_low.contains("red edge") or ch_low.contains("bio"))
			var is_tech := (not is_bh) and (not is_bio) and (kind_low == "technosignature" or ch_low.contains("narrowband") or ch_low.contains("beacon") or ch_low.contains("thermal") or ch_low.contains("mid-ir") or ch_low.contains("leakage") or ch_low.contains("carrier"))
			if pass_kind == "bio" and is_bio:
				var bkey := "bio:" + star_id
				if not _announced_discoveries.has(bkey):
					_announced_discoveries[bkey] = true
					var is_hint := str(det.get("sure", "")).to_lower() == "hint" or str(det.get("ambiguity", "")).to_lower().contains("abiotic")
					voyage_event_deck.announce_biosignature(star_id, star_name, dist_ly, snr, is_hint, ctx)
					_sync_event_deck_visibility()
					return
			elif pass_kind == "tech" and is_tech:
				var tkey := "tech:" + star_id
				if not _announced_discoveries.has(tkey):
					_announced_discoveries[tkey] = true
					voyage_event_deck.announce_technosignature(star_id, star_name, dist_ly, channel, snr, ctx)
					_sync_event_deck_visibility()
					return
			elif pass_kind == "bh" and is_bh:
				var hkey := "bh:" + star_id
				if not _announced_discoveries.has(hkey):
					_announced_discoveries[hkey] = true
					var bh_ev := {
						"id": "ev_disc_bh_%s" % star_id.replace(":", "_"),
						"template_id": "disc_dormant_bh",
						"stream": "discovery",
						"category": "cosmic_transit",
						"eyebrow": "◉ DARK MASS · GAIA DR4",
						"title": "◉ Dormant Black Hole Astrometry — %s" % star_name,
						"summary": "Astrometric wobble on %s (%.0f ly) isolates a dark compact companion through %s. Plotting its orbital stand-off unlocks relativistic frame-dragging telemetry." % [star_name, dist_ly, channel],
						"ticker_line": "◉ Dark mass logged · %s (%.0f ly)" % [star_name, dist_ly],
						"badge_kind": "cosmic",
						"is_modal": true,
						"star_id": star_id,
						"origin": "authored",
						"model": "authored-canon",
						"reactions": voyage_event_deck._materialize_reactions([
							{"guild": "navigation", "stance": "curious", "line": "That reflex orbit around %s is clean textbook astrometry. Give me the bearings and I will check our braking margins." % star_name},
							{"guild": "engineering", "stance": "cautious", "line": "Keep stand-off clearance wide at %s. Tidal gradients forgive nothing if we drift inside the photon belt." % star_name},
						], ctx),
						"choices": [
							{
								"id": "chart_bh_target",
								"label": "Inspect on 3D Star Chart →",
								"stakes_tag": "Astrometric Lead · Focuses dark-mass beacon on Star Chart",
								"mood_delta": 0.04,
								"trust_delta": 0.06,
								"follow_up_action": "focus_star:" + star_id,
							},
							{
								"id": "archive_bh_catalog",
								"label": "Log Companion in Spire Archive",
								"stakes_tag": "Archive Study · Keeps current course undisturbed",
								"mood_delta": 0.02,
								"trust_delta": 0.04,
								"follow_up_action": "",
							},
						],
					}
					voyage_event_deck.push_event_dict(bh_ev)
					_sync_event_deck_visibility()
					return


func _on_observation_open_map(ref: Dictionary) -> void:
	last_chart_handoff = ref.duplicate(true)
	notify_prologue("examine_on_star_chart")
	if demo == null:
		return
	if focused != "navigation":
		open_strategy_station("navigation")
	# The chart's own plot handler already selected the precise host and body.
	# A second star-only focus here would silently change that selection.
	if bool(ref.get("plot_course", false)):
		return
	if demo.journey_map != null:
		var kind := str(ref.get("kind", ""))
		if kind == "catalogue":
			demo.journey_map.focus_object(ref, true)
		elif kind == "syn1":
			demo.journey_map.observation_selection = ref.duplicate(true)


func _configure_prologue_from_demo() -> void:
	if spire_prologue == null or demo == null:
		return
	var opts: Dictionary = demo.setup_options if demo.setup_options is Dictionary else {}
	var explicit: Variant = opts.get("prologue", null)
	var scenario_name := str(opts.get("scenario", ""))
	var is_sgr_a := scenario_name == BlackHoleVisit.SCENARIO or demo.black_hole != null
	var is_guided := demo.solar_tour != null
	var cli_args := OS.get_cmdline_user_args()
	var is_smoke := cli_args.has("--ship-demo-smoke") or cli_args.has("--m4-smoke") or cli_args.has("--civic-playtest-smoke") or cli_args.has("--ship-identification-smoke") or cli_args.has("--solar-departure-smoke")
	if explicit is bool:
		var direct_explicit := str(opts.get("opening_mode", "")) == "direct"
		spire_prologue.set_enabled(bool(explicit), direct_explicit)
		_event_deck_enabled = bool(opts.get("events", bool(explicit))) and not is_smoke and not is_sgr_a and not is_guided
		_sync_event_deck_visibility()
		return
	if bool(opts.get("from_menu", false)) and not is_sgr_a and not is_guided and not is_smoke:
		var mode := str(opts.get("opening_mode", TitleScreen.chosen_opening_mode))
		spire_prologue.set_enabled(true, mode == "direct")
		_event_deck_enabled = bool(opts.get("events", true))
	else:
		spire_prologue.set_enabled(false, false)
		_event_deck_enabled = bool(opts.get("events", false)) and not is_smoke and not is_sgr_a and not is_guided
	_sync_event_deck_visibility()


func _event_deck_context() -> Dictionary:
	var ctx := {}
	if town_council != null:
		ctx["voices"] = town_council.get_all_voices()
	if demo != null and demo.sky_world is Dictionary:
		var w: Dictionary = demo.sky_world
		var cl: Variant = w.get("clock", null)
		if cl is Dictionary:
			ctx["ship_year"] = float(cl.get("tau", 0.0))
			ctx["earth_year"] = float(cl.get("year", 0.0))
	return ctx


func _sync_event_deck_visibility() -> void:
	if voyage_event_deck == null:
		return
	if not _event_deck_enabled or not strategy_mode or demo == null or not demo.is_inside_tree():
		voyage_event_deck.visible = false
		return
	if (demo.benchmark != null and demo.benchmark.running) or (demo.crossing_review != null and demo.crossing_review.visible) or demo.solar_tour != null or demo.black_hole != null:
		voyage_event_deck.visible = false
		return
	voyage_event_deck.station_open = not focused.is_empty() or (demo.navigation_window != null and demo.navigation_window.visible)
	var session := _civic_sim()
	voyage_event_deck.sync_civic(session)
	if not _pending_arrival_id.is_empty() and not voyage_event_deck.is_card_open():
		var id := _pending_arrival_id
		_pending_arrival_id = ""
		_focus_dispatch()
		if voyage_event_deck.open_dispatch(id):
			voyage_event_deck.complete_stream()
			demo.dismiss_arrival()
	_show_contact_receipts(session)
	if demo.sky_only or (command != null and command.visible):
		voyage_event_deck.visible = false
		return
	if voyage_event_deck.station_open and voyage_event_deck.is_card_open() and voyage_event_deck.get_active_event().has("order_id"):
		voyage_event_deck.dismiss_card()
	if voyage_event_deck.station_open and not voyage_event_deck.is_card_open():
		voyage_event_deck.visible = false
		return
	var has_alert := voyage_event_deck.has_method("is_alert_active") and bool(voyage_event_deck.call("is_alert_active"))
	var has_content := voyage_event_deck.is_card_open() or has_alert or voyage_event_deck.has_dispatches()
	voyage_event_deck.visible = has_content


func orbital_brief_open() -> bool:
	return voyage_event_deck != null and voyage_event_deck.visible and voyage_event_deck.is_card_open() and voyage_event_deck._orbital_brief()


func reading_survey() -> bool:
	return orbital_brief_open() or (focused == "contact" and contact_console != null and contact_console.flight != null and contact_console.flight.is_visible_in_tree())


func _on_event_deck_pause_requested(want_pause: bool) -> void:
	if demo == null:
		return
	if _is_escape_flight_active():
		var ec_v: Variant = demo.get("escape_controller")
		if ec_v is Object:
			_sync_escape_controller_pause(ec_v as Object)
		return
	if not demo.has_method("is_time_paused"):
		return
	if want_pause:
		if not demo.is_time_paused():
			demo.toggle_tour_pause()
			_event_deck_paused_by_us = true
	elif _event_deck_paused_by_us:
		_event_deck_paused_by_us = false
		if demo.is_time_paused():
			demo.toggle_tour_pause()


func _on_event_deck_choice_selected(_event_id: String, _choice_id: String, follow_up_action: String) -> void:
	_sync_event_deck_visibility()
	var act := follow_up_action.strip_edges()
	if _choice_id == "begin_orbital_survey" and act == "focus_star:"+str(_orbital_place.get("star_id","")):
		act = "open_contact"
	if not act.is_empty():
		if act.begins_with("focus_star:"):
			var star_id := act.trim_prefix("focus_star:").strip_edges()
			open_strategy_station("navigation")
			if demo != null and demo.journey_map != null and not star_id.is_empty():
				if star_id.begins_with("syn1:"):
					demo.journey_map.observation_selection = {"kind": "syn1", "star_id": star_id}
				else:
					var idx: int = demo.journey_map.index_of(star_id)
					if idx >= 0:
						demo.journey_map.preselect(idx)
						demo.journey_map.frame_star(idx)
		else:
			match act:
				"open_town":
					open_strategy_station("town")
				"open_contact":
					if open_strategy_station("contact") and _choice_id == "read_exchange" and contact_console.flight != null:
						for entry in voyage_event_deck.get_event_log():
							if entry.id == _event_id and entry.get("template_id") in ["first_contact_reply","contact_follow_up"]:
								contact_console.flight.review_exchange(entry)
								break
				"beam_earth", "open_comms":
					open_strategy_station("comms")
				"open_crew":
					open_strategy_station("crew")
				"open_navigation":
					open_strategy_station("navigation")
				"open_archive":
					open_strategy_station("archive")
				"open_telescope":
					if strategy_dock != null:
						strategy_dock.trigger("telescope")
					elif demo != null and demo.has_method("toggle_sky_survey_telescope"):
						demo.call("toggle_sky_survey_telescope")
	if _is_escape_flight_active() and demo != null:
		var ec_v: Variant = demo.get("escape_controller")
		if ec_v is Object:
			_sync_escape_controller_pause(ec_v as Object)


func _handle_non_sol_arrival() -> void:
	if demo == null:
		return
	var star_id := ""
	var star_name := ""
	var dist_ly := 0.0
	var plan: Variant = null
	if demo.journey_sim != null and demo.journey_sim.world is Dictionary:
		plan = demo.journey_sim.world.get("journey", {}).get("plan", null)
	elif demo.sky_world is Dictionary:
		plan = demo.sky_world.get("journey", {}).get("plan", null)
	if plan is Dictionary:
		var t: Variant = (plan as Dictionary).get("target", null)
		if t is Dictionary:
			star_id = str((t as Dictionary).get("id", ""))
			star_name = str((t as Dictionary).get("name", ""))
		elif t is String:
			star_id = str(t)
		dist_ly = float((plan as Dictionary).get("distance", 0.0))
	if star_name.is_empty() and demo.has_method("stop_name"):
		star_name = str(demo.stop_name())
	if star_name.is_empty() or star_name == "last stop":
		star_name = str(demo.get("last_stop"))
	var low_name := star_name.strip_edges().to_lower()
	var low_id := star_id.strip_edges().to_lower()
	var is_sol := (low_name.is_empty() or low_name == "earth" or low_name == "sol" or low_name == "sun" or low_name == "solar system" or low_name == "last stop") and (low_id.is_empty() or low_id == "sol" or low_id == "earth")
	if is_sol:
		return
	if star_id.is_empty():
		star_id = str(last_chart_handoff.get("star_id", star_name))
	var sb := _civic_sim()
	var contact: Dictionary = sb.civic.get("contact",{}) if sb != null else {}
	var actual_host := str(contact.get("survey_host_id",""))
	var is_bh_arrival: bool = low_name.begins_with("gaia bh") or low_id.begins_with("dr4:") or (last_chart_handoff.get("star_id") == star_id and last_chart_handoff.get("kind") == "dormant_bh")
	if is_bh_arrival and demo.has_method("show_dormant_black_hole"):
		demo.call("show_dormant_black_hole", {"name": star_name, "id": star_id, "distance_ly": dist_ly})
	var cc := _ensure_contact_console()
	if not contact.has("transmission_seq"):
		# A historical replay has no local receiver. It must not enable a transmission.
		cc.present_flight({},contact,[])
		return
	if not actual_host.is_empty() and actual_host != star_id:
		return
	var view: ExoplanetArrivalView = demo.exoplanet_arrival_view
	_orbital_place = {}
	if view != null and view.is_active() and view.target_id == star_id:
		_orbital_place = view.survey.duplicate(true)
	else:
		_orbital_place = {"unresolved":true, "is_black_hole":is_bh_arrival}
	if not plan is Dictionary:
		plan = {}
	_orbital_place.merge({"star_id":star_id,"name":star_name,"distance_ly":dist_ly,
		"ship_years":float(plan.get("ship_years",0.0)), "earth_years":float(plan.get("earth_years",0.0))},true)
	_refresh_contact(sb)
	if _event_deck_enabled and voyage_event_deck != null:
		voyage_event_deck.sync_civic(sb)
		var brief := cc.flight.arrival_summary()
		_pending_arrival_id = voyage_event_deck.describe_orbital_arrival(_orbital_place,brief)
		_sync_event_deck_visibility()


func notify_prologue(event_tag: String) -> void:
	if spire_prologue != null and spire_prologue.enabled:
		spire_prologue.record_event(event_tag)


func _on_strategy_dock_action(id: String) -> void:
	if id == "telescope":
		notify_prologue("open_telescope")
	elif id == "deck" and demo != null and demo.active_level == 1:
		notify_prologue("deck_commons")


func _is_escape_flight_active() -> bool:
	if demo == null:
		return false
	var ec_v: Variant = demo.get("escape_controller")
	if not (ec_v is Object):
		return false
	var ec: Object = ec_v as Object
	if _escape_controller_wired != ec:
		_escape_controller_wired = ec
		_escape_paused_by_consoles = false
		_prologue_quiet_events_fired.clear()
		_quiet_stretch_dwell_s = 0.0
		_quiet_stretch_key = ""
		if ec.has_signal("escape_completed") and not ec.is_connected("escape_completed", _on_escape_controller_completed):
			ec.connect("escape_completed", _on_escape_controller_completed)
	if spire_prologue != null:
		return spire_prologue.is_escape_flight_active(ec)
	if ec.has_method("is_complete") and bool(ec.call("is_complete")):
		return false
	var ph := str(ec.get("escape_phase") if ec.get("escape_phase") != null else ec.get("phase")).strip_edges().to_lower()
	if ph in ["complete", "earth_arrival", "done"]:
		return false
	var act: Variant = ec.get("active")
	if act is bool:
		return bool(act)
	return ec.has_method("is_complete") or (not ph.is_empty() and ph != "idle")


func _on_escape_controller_completed() -> void:
	_escape_was_active = false
	_escape_paused_by_consoles = false
	_prologue_was_live_journey = false
	_quiet_stretch_dwell_s = 0.0
	_quiet_stretch_key = ""
	if voyage_event_deck != null and voyage_event_deck.has_method("set_spectacle_suppressed"):
		voyage_event_deck.call("set_spectacle_suppressed", false)
	if spire_prologue != null and spire_prologue.enabled and spire_prologue.current_stage_id() == SpirePrologueOverlay.STAGE_1:
		notify_prologue("earth_arrival")


func _is_escape_close_spectacle(ec: Object) -> bool:
	if ec == null:
		return false
	if ec.has_method("is_close_flyby_spectacle") and bool(ec.call("is_close_flyby_spectacle")):
		return true
	var pl := _escape_phase_and_leg(ec)
	var ph := pl[0]
	var leg := pl[1]
	if ph in ["solar_flyby", "flyby"]:
		if leg.contains("saturn") or leg.contains("jupiter") or leg.contains("mars"):
			return true
	return false


func _escape_phase_and_leg(ec: Object) -> Array[String]:
	if ec == null:
		return ["", ""]
	var p_v: Variant = ec.get("escape_phase")
	if p_v == null or str(p_v).is_empty():
		p_v = ec.get("phase")
	var ph := str(p_v).strip_edges().to_lower() if p_v != null else ""
	var leg := ""
	if ec.has_method("current_leg_id"):
		var lv: Variant = ec.call("current_leg_id")
		if lv != null:
			leg = str(lv).strip_edges().to_lower()
	if leg.is_empty():
		for prop: String in ["current_leg", "leg_id", "current_body", "active_leg"]:
			var pv: Variant = ec.get(prop)
			if pv != null and not str(pv).strip_edges().is_empty():
				leg = str(pv).strip_edges().to_lower()
				break
	return [ph, leg]


## Wave 13 Slice 4: Well-paced, concise alert-first interludes during calm stretches of
## the intro escape flight (D-67 / D-68 clean; zero dispatches during close planet flybys).
func _maybe_dispatch_prologue_quiet_event(ec: Object) -> void:
	if ec == null or spire_prologue == null or not spire_prologue.enabled:
		return
	if spire_prologue.current_stage_id() != SpirePrologueOverlay.STAGE_1:
		return
	if not _event_deck_enabled or voyage_event_deck == null:
		return
	if voyage_event_deck.is_card_open() or _is_escape_close_spectacle(ec):
		return
	var pl := _escape_phase_and_leg(ec)
	var ph := pl[0]
	var leg := pl[1]
	var dwell_s := _quiet_stretch_dwell_s
	if ec.has_method("phase_focus_elapsed_s"):
		dwell_s = maxf(dwell_s, float(ec.call("phase_focus_elapsed_s")))
	var ctx := _event_deck_context()
	if ph in ["kerr_orbit", "kerr_escape", "orbit"]:
		if _prologue_quiet_events_fired.has("kerr_orbit") or dwell_s < 8.0:
			return
		_prologue_quiet_events_fired["kerr_orbit"] = true
		var ev_kerr := {
			"id": "ev_prologue_kerr_horizon",
			"template_id": "prologue_kerr_horizon_lock",
			"stream": "cosmic",
			"category": "cosmic_transit",
			"eyebrow": "KERR ORBIT · TELEMETRY",
			"title": "Ergosphere Horizon Lock",
			"summary": "A ten-solar-mass spinning black hole curves the Milky Way four light-years from Sol. Periapsis frame-dragging will sling our hundred-metre Higgs bubble homeward.",
			"ticker_line": "Kerr orbit · Periapsis frame-dragging slingshot aligned for Sol",
			"badge_kind": "cosmic",
			"alert_first": true,
			"is_modal": true,
			"origin": "authored",
			"model": "authored-canon",
			"reactions": voyage_event_deck._materialize_reactions([
				{"guild": "navigators", "stance": "curious", "line": "Frame-dragging aligns cleanly at periapsis; hold orbit as long as you wish before firing homeward."},
				{"guild": "linguists", "stance": "reflective", "line": "Four years are missing from the logs, yet the Spire hums steady beneath our deck."},
			], ctx),
			"choices": [
				{
					"id": "hold_course_slingshot",
					"label": "Hold Course for Slingshot",
					"stakes_tag": "Kerr Trajectory · Continue prograde spiral to periapsis",
					"mood_delta": 0.01,
					"trust_delta": 0.01,
					"follow_up_action": "",
				},
				{
					"id": "open_spire_archive",
					"label": "Open Spire Archive [Y] →",
					"stakes_tag": "Spire Core · Flight holds while consulting Archive",
					"mood_delta": 0.02,
					"trust_delta": 0.03,
					"follow_up_action": "open_archive",
				},
			],
		}
		voyage_event_deck.push_event_dict(ev_kerr)
		_sync_event_deck_visibility()
	elif ph in ["relativistic_return", "starbow_cruise", "cruise"]:
		if _prologue_quiet_events_fired.has("quiet_starbow") or dwell_s < 8.0:
			return
		_prologue_quiet_events_fired["quiet_starbow"] = true
		var ev1 := {
			"id": "ev_prologue_quiet_starbow",
			"template_id": "prologue_four_years_sol_clock",
			"stream": "civic",
			"category": "civic",
			"eyebrow": "STARBOW CROSSING · SHIP RECORD",
			"title": "Four Years on the Sol Clock",
			"summary": "At extreme Lorentz factor, hours aboard cost four full years along the Sol light-cone. One thousand citizens wake inside the sealed bubble while the Starbow burns ahead.",
			"ticker_line": "Starbow crossing · Hours aboard cost four years on Earth",
			"badge_kind": "commons",
			"alert_first": true,
			"is_modal": true,
			"origin": "authored",
			"model": "authored-canon",
			"reactions": voyage_event_deck._materialize_reactions([
				{"guild": "gardeners", "stance": "cautious", "line": "Every biometric log missed four Sol years; the thousand citizens inside are waking with urgent questions."},
				{"guild": "engineers", "stance": "steady", "line": "Hull seals hold at full Lorentz factor—our photon drive is already lining up for Saturn."},
			], ctx),
			"choices": [
				{
					"id": "watch_starbow_crossing",
					"label": "Watch the Starbow Crossing",
					"stakes_tag": "Continue Crossing · Resume live flight toward Saturn's rings",
					"mood_delta": 0.01,
					"trust_delta": 0.01,
					"follow_up_action": "",
				},
				{
					"id": "inspect_crew_watch",
					"label": "Inspect Crew Watch [C] →",
					"stakes_tag": "Bridge Roster · Flight holds while speaking with crew",
					"mood_delta": 0.02,
					"trust_delta": 0.02,
					"follow_up_action": "open_crew",
				},
			],
		}
		voyage_event_deck.push_event_dict(ev1)
		_sync_event_deck_visibility()
	elif ph in ["solar_flyby", "flyby"] and leg.contains("quiet_outer"):
		if _prologue_quiet_events_fired.has("quiet_outer") or dwell_s < 5.0:
			return
		_prologue_quiet_events_fired["quiet_outer"] = true
		var ev_mid := {
			"id": "ev_prologue_quiet_outer_sol",
			"template_id": "prologue_town_behind_wall",
			"stream": "spire",
			"category": "spire_archive",
			"eyebrow": "OUTER SOL · COMMONS WALL",
			"title": "The Town Behind the Wall",
			"summary": "Saturn's rings drop astern as we bank toward Jupiter. Only light crosses the Higgs boundary—every harvest, school policy, and mass gram is governed within.",
			"ticker_line": "Outer Sol · Only light crosses our sealed Higgs boundary",
			"badge_kind": "spire",
			"alert_first": true,
			"is_modal": true,
			"origin": "authored",
			"model": "authored-canon",
			"reactions": voyage_event_deck._materialize_reactions([
				{"guild": "gardeners", "stance": "hopeful", "line": "Our terraces and classrooms thrive behind the wall; balanced beds will carry us a full century."},
				{"guild": "engineers", "stance": "cautious", "line": "Every workshop build shares the same finite reaction mass budget that drives our interstellar burns."},
			], ctx),
			"choices": [
				{
					"id": "continue_toward_jupiter",
					"label": "Continue Toward Jupiter",
					"stakes_tag": "Resume Flight · Curve smoothly into giant Jupiter flyby",
					"mood_delta": 0.01,
					"trust_delta": 0.01,
					"follow_up_action": "",
				},
				{
					"id": "inspect_commons_town",
					"label": "Inspect Commons Town [G] →",
					"stakes_tag": "Commons Council · Flight holds while inspecting the town",
					"mood_delta": 0.02,
					"trust_delta": 0.02,
					"follow_up_action": "open_town",
				},
			],
		}
		voyage_event_deck.push_event_dict(ev_mid)
		_sync_event_deck_visibility()
	elif ph in ["solar_flyby", "flyby"] and (leg.contains("quiet_inner") or leg.contains("earth")):
		if _prologue_quiet_events_fired.has("quiet_inner_sol") or dwell_s < 5.0:
			return
		_prologue_quiet_events_fired["quiet_inner_sol"] = true
		var ev2 := {
			"id": "ev_prologue_quiet_inner_sol",
			"template_id": "prologue_sol_carrier_locked",
			"stream": "discovery",
			"category": "discovery",
			"eyebrow": "BOW OPTICS · SOL CARRIER",
			"title": "Sol Carrier Locked",
			"summary": "Four years older, Earth's optical carrier locks onto our bow receivers. Telemetry confirms a dark gravitational wake trailing from the outer dark toward Sol.",
			"ticker_line": "Sol carrier locked · Dark gravitational wake tracked toward Sol",
			"badge_kind": "discovery",
			"alert_first": true,
			"is_modal": true,
			"origin": "authored",
			"model": "authored-canon",
			"reactions": voyage_event_deck._materialize_reactions([
				{"guild": "linguists", "stance": "curious", "line": "Earth's optical carrier is bright and unsuspecting; bow optics holds the only parallax record."},
				{"guild": "navigators", "stance": "urgent", "line": "Braking burn lines up cleanly for Earth's fifty-thousand-kilometre stand-off orbit."},
			], ctx),
			"choices": [
				{
					"id": "brake_earth_orbit",
					"label": "Brake Into Earth Orbit",
					"stakes_tag": "Final Approach · Settle cleanly into Earth 50,000 km orbit",
					"mood_delta": 0.01,
					"trust_delta": 0.02,
					"follow_up_action": "",
				},
				{
					"id": "open_sky_survey",
					"label": "Open Sky Survey [T] →",
					"stakes_tag": "Bow Survey Array · Flight holds while sweeping the sky",
					"mood_delta": 0.02,
					"trust_delta": 0.04,
					"follow_up_action": "open_telescope",
				},
			],
		}
		voyage_event_deck.push_event_dict(ev2)
		_sync_event_deck_visibility()


## Wave 12: Never miss a flyby while reading a backstory dispatch or inspecting a station/telescope.
func _sync_escape_controller_pause(ec: Object) -> void:
	if ec == null:
		return
	var cur_paused_v: Variant = ec.get("paused")
	if not (cur_paused_v is bool):
		return
	var card_open: bool = voyage_event_deck != null and voyage_event_deck.is_card_open()
	var station_open: bool = not focused.is_empty()
	var tele_open: bool = demo != null and (
		(demo.telescope != null and bool(demo.telescope.visible))
		or (demo.journey_map != null and demo.journey_map.observation_panel != null and bool(demo.journey_map.observation_panel.visible))
	)
	var nav_open: bool = demo != null and demo.navigation_window != null and bool(demo.navigation_window.visible)
	var want_pause: bool = card_open or station_open or tele_open or nav_open
	if want_pause:
		if not bool(cur_paused_v):
			_escape_paused_by_consoles = true
		ec.set("paused", true)
	elif _escape_paused_by_consoles:
		_escape_paused_by_consoles = false
		var map_paused: bool = demo != null and demo.journey_map != null and bool(demo.journey_map.paused)
		if not map_paused:
			ec.set("paused", false)


## Wave 11 Slice 3: Keep ShipHud's bottom hint banner & prompt cleanly above StrategyDock
## (zero overlap), and suppress the redundant walk-to-console HINT while SpirePrologueOverlay guides the opening.
func _sync_bottom_hint_layout() -> void:
	if demo == null or demo.ship_hud == null:
		return
	var hud: ShipHud = demo.ship_hud
	if strategy_mode and hud.hint.visible:
		var is_chair_hint := hud.hint_label.text == HINT or hud.hint_label.text.to_lower().contains("captain's chair")
		if is_chair_hint:
			hud.hint.visible = false
	var dock_active: bool = strategy_mode and strategy_dock != null and strategy_dock.visible
	if not dock_active:
		return
	var h: float = hud.size.y if hud.size.y > 0.0 else 720.0
	var dock_h: float = maxf(88.0, strategy_dock.dock_height() + 12.0)
	var dock_top: float = strategy_dock.frame.position.y if strategy_dock.frame.position.y > 0.0 else (h - dock_h)
	var clearance_top: float = minf(dock_top, h - 88.0)
	if hud.prompt.position.y + hud.prompt.size.y > clearance_top - 6.0:
		hud.prompt.position.y = maxf(8.0, clearance_top - 6.0 - hud.prompt.size.y)
	if hud.hint.visible:
		hud.hint.reset_size()
		var hint_h: float = maxf(hud.hint.size.y, hud.hint.get_combined_minimum_size().y)
		var max_hint_bottom: float = minf(clearance_top - 10.0, hud.prompt.position.y - 8.0)
		if hud.hint.position.y + hint_h > max_hint_bottom:
			hud.hint.position.y = maxf(8.0, max_hint_bottom - hint_h)


func _advance_prologue_hooks(dt: float) -> void:
	if spire_prologue == null:
		return
	if demo != null:
		var escape_active := _is_escape_flight_active()
		if escape_active:
			_escape_was_active = true
			_prologue_was_live_journey = false
			var ec_v: Variant = demo.get("escape_controller")
			if ec_v is Object:
				var ec_obj: Object = ec_v as Object
				var is_close_spectacle := _is_escape_close_spectacle(ec_obj)
				if voyage_event_deck != null and voyage_event_deck.has_method("set_spectacle_suppressed"):
					voyage_event_deck.call("set_spectacle_suppressed", is_close_spectacle)
				var ec_paused := bool(ec_obj.get("paused")) if ec_obj.get("paused") is bool else false
				var pl := _escape_phase_and_leg(ec_obj)
				var stretch_key := "%s:%s" % [pl[0], pl[1]]
				if is_close_spectacle or stretch_key != _quiet_stretch_key:
					_quiet_stretch_key = stretch_key
					_quiet_stretch_dwell_s = 0.0
				elif not ec_paused:
					_quiet_stretch_dwell_s += maxf(dt, 0.0)
				_maybe_dispatch_prologue_quiet_event(ec_obj)
				_sync_escape_controller_pause(ec_obj)
		else:
			if _escape_was_active:
				_escape_was_active = false
				_escape_paused_by_consoles = false
				_prologue_was_live_journey = false
				_quiet_stretch_dwell_s = 0.0
				_quiet_stretch_key = ""
				if voyage_event_deck != null and voyage_event_deck.has_method("set_spectacle_suppressed"):
					voyage_event_deck.call("set_spectacle_suppressed", false)
				if spire_prologue.enabled and spire_prologue.current_stage_id() == SpirePrologueOverlay.STAGE_1:
					notify_prologue("earth_arrival")
			var live_now := bool(demo.live_journey)
			if live_now and not _prologue_was_live_journey:
				_prologue_was_live_journey = true
				_orbital_place = {}
				_pending_arrival_id = ""
				if contact_console != null and contact_console.flight != null:
					_refresh_contact(_civic_sim())
				notify_prologue("journey_committed")
			elif not live_now and _prologue_was_live_journey:
				_prologue_was_live_journey = false
				notify_prologue("journey_arrived")
				_handle_non_sol_arrival()
		var tele_now: bool = (demo.telescope != null and demo.telescope.visible) or (demo.journey_map != null and demo.journey_map.observation_panel != null and demo.journey_map.observation_panel.visible)
		if tele_now and not _prologue_telescope_seen:
			notify_prologue("open_telescope")
		_prologue_telescope_seen = tele_now
		if demo.active_level == 1 and _prologue_last_level != 1:
			notify_prologue("deck_commons")
		_prologue_last_level = demo.active_level
		if _event_deck_enabled and voyage_event_deck != null and demo.sky_world is Dictionary:
			var cl: Variant = (demo.sky_world as Dictionary).get("clock", null)
			if cl is Dictionary:
				var tau := float((cl as Dictionary).get("tau", 0.0))
				if _last_pacing_tau < 0.0:
					_last_pacing_tau = tau
				elif tau > _last_pacing_tau + 0.01:
					var delta_tau := tau - _last_pacing_tau
					_last_pacing_tau = tau
					# Keep library stories in quiet intervals between civic orders.
					var civic_sim := _civic_sim()
					var pending: Array = civic_sim.civic.get("events", {}).get("pending", []) if civic_sim != null else []
					if pending.is_empty():
						voyage_event_deck.advance_pacing(delta_tau, _event_deck_context())
	spire_prologue.advance(dt)
	_sync_event_deck_visibility()


## The news and legacy panels over the Archive terminal's panel (made once; M4.4's ui, unchanged).
func _reading() -> NewsPanel:
	if news_panel == null:
		_reading_layer = CanvasLayer.new(); _reading_layer.layer = panel_layer.layer + 2; add_child(_reading_layer)
		news_panel = NewsPanel.new(); _reading_layer.add_child(news_panel); news_panel.visible = false
		legacy_screen = LegacyScreen.new(); _reading_layer.add_child(legacy_screen)
		legacy_screen.build()
		legacy_screen.visible = false
		answer_panel = PanelContainer.new(); answer_panel.name = "ArchiveAnswer"; answer_panel.visible = false
		answer_panel.theme = StapledonTheme.theme(); answer_panel.theme_type_variation = "HUDSheet"
		var box := VBoxContainer.new(); box.add_theme_constant_override("separation", 10); answer_panel.add_child(box)
		var head := _label("The Archive", 20); box.add_child(head)
		answer_question = _label("", 14, "HUDHint"); box.add_child(answer_question)
		answer_text = _label("", 17); box.add_child(answer_text)
		_reading_layer.add_child(answer_panel)
		_fit_archive()
	return news_panel


## Below the terminal's two rows (news and log; the reading buttons and Ask), over the codex.
const READING_TOP := 140.0


func _fit_reading(c: Control) -> void:
	if command != null and command.visible:
		var room := panel_rect()
		var reading := Rect2(room.position + Vector2(12.0, READING_TOP), Vector2(room.size.x - 24.0, maxf(48.0, room.size.y - READING_TOP - 12.0)))
		ChairReadingViewport.fit(c, reading)
		return
	ChairReadingViewport.restore(c)
	var r := Rect2(panel.position, panel.size) if panel.visible and panel.size.y > 0.0 else panel_rect()
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.grow_horizontal = Control.GROW_DIRECTION_END # the log grows both ways from its centre otherwise
	c.grow_vertical = Control.GROW_DIRECTION_END
	c.custom_minimum_size = Vector2(r.size.x - 24.0, r.size.y - READING_TOP - 12.0)
	if c is LegacyScreen and (c as LegacyScreen).scroll != null: # its list scrolls inside the room left
		(c as LegacyScreen).scroll.custom_minimum_size = Vector2(c.custom_minimum_size.x - 32.0, maxf(48.0, c.custom_minimum_size.y - 110.0))
	c.size = c.custom_minimum_size
	c.position = r.position + Vector2(12.0, READING_TOP)


## The ship's journey session (each new one): its steps feed the Voyage log and the open question.
func follow(sim: SimBridge) -> void:
	if sim != null and not sim.stepped.is_connected(_on_sim_stepped):
		sim.stepped.connect(_on_sim_stepped)
		_orbital_place = {}
		_delivered_exchanges = []
		_pending_arrival_id = ""
		if voyage_event_deck != null:
			voyage_event_deck.reset_contact_log()
		_reading()
		legacy_screen.fold(sim.world) # the new game's own entries came before any step


## The sim stepped: fold this voyage's new log entries (D-68; the log section carries only the
## entries since the last step); the open question (R1-ARCHIVE-VOICE) may have its answer now.
func _on_sim_stepped(events: Array) -> void:
	var sim: SimBridge = demo.journey_sim
	if sim != null:
		if not sim.last_refused.is_empty() and str(sim.last_refused[0].reason) == "committed":
			demo.refuse(GalaxyMap.refusal_text(str(sim.last_refused[0].reason)))
		_reading()
		legacy_screen.fold(sim.world)
		news_panel.on_events(events)
	var before := archive_ask.state
	archive_ask.on_events(events, sim.last_refused if sim != null else [], sim.relay_intents if sim != null else [], sim.relay_from if sim != null else 0)
	if archive_ask.state != before:
		_show_answer()


func _show_answer() -> void:
	if answer_panel == null:
		return
	answer_question.text = "You asked: " + archive_ask.question
	answer_text.text = archive_ask.answer
	answer_panel.visible = focused == "archive" and not archive_ask.question.is_empty()
	if is_instance_valid(ask_button):
		ask_button.disabled = archive_ask.state == "waiting"


## A console label; `kind` is its meaning (a StapledonTheme label variation), never a colour (ST4).
func _label(text: String, size := 14, kind := "HUDLabel") -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.theme_type_variation = kind
	return l


## Rebuild the focused panel's body for the current state.
func _refresh_panel() -> void:
	if focused.is_empty() or not panel.visible:
		return
	for c in panel_body.get_children():
		panel_body.remove_child(c)
		if c != crew_console and c != comms_station and c != earth_uplink_bar: # the Crew console persists, so a pending confirm and an open call survive a refresh
			c.queue_free()
	_cancel_confirm()
	match focused:
		"navigation":
			_navigation_panel()
		"voyage":
			_voyage_panel()
		"crew":
			_crew_panel()
		"comms":
			_comms_panel()
		"archive":
			_archive_panel()


func _navigation_panel() -> void:
	if demo.black_hole != null:
		demo.close_navigation()
		panel_body.add_child(_label("Sgr A* · the stop ladder", 15))
		var bh = demo.black_hole
		var stops: Array = BlackHoleVisit.STOPS
		for i in stops.size():
			var mark := "✓ " if i < bh.stops_taken else ("→ " if i == bh.stops_taken else "· ")
			panel_body.add_child(_label(mark + str(stops[i].label), 13, "HUDHint" if i < bh.stops_taken else "HUDLabel"))
		var row := HFlowContainer.new()
		panel_body.add_child(row)
		var nl: String = bh.next_label()
		if not nl.is_empty() and not bh.approaching():
			row.add_child(confirm_button("navigation", "approach", nl))
		elif bh.approaching():
			panel_body.add_child(_label("Approach under way · K finishes it (pacing).", 13))
		row.add_child(confirm_button("navigation", "leave", "Leave Sgr A*"))
		return
	panel_title.text = "Navigation station · plot, set speed, commit"
	demo.open_navigation()


func _voyage_panel() -> void:
	panel_body.add_child(_label("The guided voyage (D-46, D-47, D-49)", 15))
	panel_body.add_child(_label(ITINERARY, 14))
	panel_body.add_child(_label("Each leg is flown in real time; at each stop the ship turns to show the body and holds for a dwell. Pause (P), Skip dwell (N) and Skip stage (K) only change how fast you watch.", 13, "HUDHint"))
	if demo.solar_tour != null:
		panel_body.add_child(_label("Under way: " + demo.tour_line(), 14))
	else:
		panel_body.add_child(_label("The guided voyage replaces the current course. It cannot be undone.", 13, "HUDWarn"))
		panel_body.add_child(confirm_button("voyage", "begin", "Begin guided voyage"))
	# crew-work W1: the crew live at the Crew console; here, one line and any moment that needs you.
	var sim = demo.get("journey_sim") if demo != null else null
	if sim is SimBridge and not (sim as SimBridge).crew.is_empty():
		crew_summary = _label(crew_summary_text((sim as SimBridge).crew), 13, "HUDHint")
		crew_summary.name = "CrewSummary"
		panel_body.add_child(crew_summary)


## The crew in one line for the Voyage console: how many aboard and working, auto-run, and who
## needs the captain (at the Crew console).
static func crew_summary_text(c: Dictionary) -> String:
	var members: Array = c.get("members", [])
	var working := members.filter(func(m): return m.get("work") is Dictionary and str(m["work"].get("status", "")) == "working").size()
	var auto := str(CrewPage.PRESETS.get(str(c.get("auto", "off")), c.get("auto", "off")))
	var line := "Crew: %d aboard, %d working · auto-run %s · the Crew console has the rest." % [members.size(), working, auto.to_lower()]
	var holds: Array = c.get("holds", [])
	if not holds.is_empty():
		var h: Dictionary = holds[0]
		var who := str(h.get("name", h.get("actor", "The crew")))
		line = "Needs you at the Crew console: %s\n%s" % [CrewPage.hold_text(who, h), line] # the sim's hold words (2.10 holds[].line)
	return line


func _crew_panel() -> void:
	panel_title.text = CrewConsole.TITLE_BOARD
	var sim = demo.get("journey_sim") if demo != null else null
	if not (sim is SimBridge) or (sim as SimBridge).crew.is_empty():
		panel_body.add_child(_label("No crew aboard yet: they join when a voyage begins.", 14))
		if interaction_origin == "strategy":
			demo.note("Solo voyage: no crew aboard yet.")
		return
	_crew_section()


## The crew aboard the journey sim, if any: the board and the call. The console's intents ride the
## sim's next tick (SimBridge.queue); each tick refreshes it, and the tick that carried them answers
## them (the `sending` lock lifts, a refusal says why).
func _crew_section() -> void:
	var sim = demo.get("journey_sim") if demo != null else null
	if not (sim is SimBridge) or (sim as SimBridge).crew.is_empty():
		return
	if crew_console == null:
		crew_console = CrewConsole.new()
		if strategy_mode and not _is_recording_display_audit() and crew_console.has_method("enable_decisions_default"):
			crew_console.enable_decisions_default()
		crew_console.size_flags_vertical = Control.SIZE_EXPAND_FILL
		crew_console.title_changed.connect(func(t: String) -> void:
			if focused == "crew": panel_title.text = t)
	if _crew_sim != sim:
		if _crew_sim != null and _crew_sim.stepped.is_connected(_on_crew_step):
			_crew_sim.stepped.disconnect(_on_crew_step)
		for c in crew_console.intents.get_connections():
			crew_console.intents.disconnect(c["callable"])
		_crew_sim = sim
		_crew_sim.stepped.connect(_on_crew_step)
		crew_console.intents.connect(_crew_sim.queue)
	crew_console.show_crew(_crew_sim.crew)
	_sync_crew_decision_resource_hook()
	panel_title.text = crew_console.title()
	panel_body.add_child(crew_console)


func _sync_crew_decision_resource_hook() -> void:
	if crew_console == null or resource_top_bar == null:
		return
	if crew_console.has_signal("resource_impact_changed") and not crew_console.is_connected("resource_impact_changed", resource_top_bar.set_crew_assignment_deltas):
		crew_console.connect("resource_impact_changed", resource_top_bar.set_crew_assignment_deltas)
	var dc: Variant = crew_console.get("decision_cards")
	if dc is Object:
		var dc_obj := dc as Object
		if dc_obj.has_signal("resource_impact_changed") and not dc_obj.is_connected("resource_impact_changed", resource_top_bar.set_crew_assignment_deltas):
			dc_obj.connect("resource_impact_changed", resource_top_bar.set_crew_assignment_deltas)


func _on_crew_step(events: Array) -> void:
	if crew_console == null or _crew_sim == null:
		return
	crew_console.on_events(events)
	if not _crew_sim.last_queued.is_empty(): # only a tick that carried the console's intents answers them
		crew_console.on_refused(_crew_sim.queued_refused(), _crew_sim.last_queued)
	if focused == "crew" and crew_console.get_parent() == panel_body:
		crew_console.show_crew(_crew_sim.crew)
		_sync_crew_decision_resource_hook()
	if focused == "voyage" and is_instance_valid(crew_summary):
		crew_summary.text = crew_summary_text(_crew_sim.crew)


## R3-EARTH-LINK EL3b (K1; Mark 2026-10-28, "visual first, words last"): the comms station, Earth
## only: Earth's feed and the twin clocks, with EL3's Listen pane and Exchange log behind Details.
func _comms() -> CommsStation:
	if comms_station == null:
		comms_station = CommsStation.new()
		comms_station.size_flags_vertical = Control.SIZE_EXPAND_FILL
		comms_station.pane_requested.connect(func(p: String) -> void: use("comms", p))
		comms_station.weeks_requested.connect(_ask_weeks)
		comms_panel = comms_station.words
	return comms_station


## R3-COMMS-V2 D1.3: a stack's weeks, asked of the journey sim (the read-only `earth_weeks` intent on a
## zero-length tick; it changes nothing in the world). The answer lands in its world as earth_weeks.
func _ask_weeks(a: int, b: int) -> void:
	var sim = demo.get("journey_sim") if demo != null else null
	if sim is SimBridge and int((sim as SimBridge).hello_reply.get("proto", {}).get("minor", 0)) >= SimBridge.EARTH_LOG_MINOR:
		(sim as SimBridge).send([{"k": "earth_weeks", "from": a, "to": b}], 0.0)


func _exit_tree() -> void:
	if crew_console != null and not crew_console.is_inside_tree():
		crew_console.free()
		crew_console = null
	if comms_station != null and not comms_station.is_inside_tree(): # kept out of the tree between visits
		comms_station.free()
		comms_station = null
		comms_panel = null
	if earth_uplink_bar != null and not earth_uplink_bar.is_inside_tree():
		earth_uplink_bar.free()
		earth_uplink_bar = null


func _ensure_earth_uplink_bar() -> EarthUplinkBar:
	if earth_uplink_bar == null:
		earth_uplink_bar = EarthUplinkBar.new(_comms())
		earth_uplink_bar.packet_beamed.connect(_on_earth_uplink_beamed)
	else:
		earth_uplink_bar.bind_station(_comms())
	return earth_uplink_bar


func _on_earth_uplink_beamed(_packet_id: String, deltas: Dictionary) -> void:
	if resource_top_bar != null:
		resource_top_bar.apply_action_deltas(deltas)


func _comms_panel() -> void:
	panel_title.text = CommsPanel.copy().title
	var st := _comms()
	var sim = demo.get("journey_sim") if demo != null else null
	st.feed.relay = (sim as SimBridge).ai_relay if sim is SimBridge and (sim as SimBridge).ai_relay is AiRelay else null
	var view: Dictionary = demo.hud_view()
	if strategy_mode and not _is_recording_display_audit():
		var uplink := _ensure_earth_uplink_bar()
		panel_body.add_child(uplink)
		uplink.refresh(view, _active_world_dict())
	panel_body.add_child(st)
	st.refresh(view)


## Every presented frame (the demo's _update_hud): the station from the frame's HUD view, the view
## the display audit replays.
func refresh_view(view: Dictionary) -> void:
	_sync_top_right_chrome_layout()
	_sync_bottom_hint_layout()
	if focused == "comms" and comms_station != null and comms_station.get_parent() == panel_body:
		comms_station.refresh(view)
		if earth_uplink_bar != null and earth_uplink_bar.get_parent() == panel_body:
			earth_uplink_bar.refresh(view, _active_world_dict())


func _archive_panel() -> void:
	follow(demo.journey_sim)
	demo._ensure_codex()
	var world: Dictionary = demo.sky_world if demo.sky_world is Dictionary else {}
	demo.codex.show_world(world)
	demo.codex.open()
	(demo.codex.get_parent() as CanvasLayer).layer = panel_layer.layer + 1 # over the console panel
	_fit_reading(demo.codex.panel) # below the reading row, so Ask stays reachable
	var news := HBoxContainer.new()
	news.add_theme_constant_override("separation", 12)
	panel_body.add_child(news)
	var nl := _label("News and voyage log", 14)
	nl.autowrap_mode = TextServer.AUTOWRAP_OFF
	news.add_child(nl)
	for spec in [["log entries", "consequence.legacy.count", "%d"], ["latest news from", "consequence.news.star_id", "%s"]]:
		var cap := _label(spec[0], 12, "HUDCaption")
		cap.autowrap_mode = TextServer.AUTOWRAP_OFF
		news.add_child(cap)
		var b := DisplayBinding.new().bind(spec[1], spec[2])
		b.update_from(world)
		news.add_child(b)
	var reading := HBoxContainer.new()
	reading.add_theme_constant_override("separation", 10)
	panel_body.add_child(reading)
	var read_news := Button.new(); read_news.text = "Read news from home"; read_news.name = "ReadNews"
	read_news.disabled = not NewsPanel.new().has_news(world)
	read_news.pressed.connect(func() -> void: use("archive", "news"))
	reading.add_child(read_news)
	var read_log := Button.new(); read_log.text = "Voyage log"; read_log.name = "VoyageLog"
	read_log.pressed.connect(func() -> void: use("archive", "log"))
	reading.add_child(read_log)
	var codex_b := Button.new(); codex_b.text = "Codex"; codex_b.name = "ArchiveCodex"
	codex_b.pressed.connect(func() -> void: use("archive", "codex"))
	reading.add_child(codex_b)
	# R1-ARCHIVE-VOICE: ask the Archive (Enter or the button).
	ask_field = LineEdit.new(); ask_field.name = "ArchiveQuestion"; ask_field.placeholder_text = "Ask the Archive..."
	ask_field.max_length = ArchiveAsk.MAX_QUESTION; ask_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ask_field.custom_minimum_size = Vector2(260, 0)
	ask_field.text_submitted.connect(func(_t: String) -> void: use("archive", "ask"))
	reading.add_child(ask_field)
	var ask_b := Button.new(); ask_b.text = "Ask"; ask_b.name = "AskArchive"
	ask_b.pressed.connect(func() -> void: use("archive", "ask"))
	reading.add_child(ask_b)
	ask_button = ask_b
	ask_b.disabled = archive_ask.state == "waiting"
	if is_spire_endgame_eligible(world):
		var conv_b := Button.new()
		conv_b.name = "SpireConvergenceButton"
		conv_b.text = "Spire Convergence"
		conv_b.theme_type_variation = "HUDSelected"
		conv_b.focus_mode = Control.FOCUS_NONE
		conv_b.pressed.connect(func() -> void: open_spire_endgame())
		reading.add_child(conv_b)
	# Back at the terminal: the last question and its answer (it may have arrived while away).
	if not archive_ask.question.is_empty():
		_reading()
		_show_answer.call_deferred()


func _active_world_dict() -> Dictionary:
	if demo != null and demo.journey_sim != null and demo.journey_sim.world is Dictionary and not (demo.journey_sim.world as Dictionary).is_empty():
		return demo.journey_sim.world
	if demo != null and demo.sky_world is Dictionary:
		return demo.sky_world
	return {}


## Canonical Wave-10 Spire Convergence eligibility matching sim/endgame_chronicle.ail.
func is_spire_endgame_eligible(world: Dictionary = {}) -> bool:
	var w := world if not world.is_empty() else _active_world_dict()
	var cl: Dictionary = w.get("clock", {}) if w.get("clock") is Dictionary else {}
	var tau := float(cl.get("tau", 0.0))
	var earth_yr := float(cl.get("year", 0.0))
	if tau >= 95.0 or earth_yr >= 95000.0:
		return true
	var has_slot3 := bool(_unlocked_blueprints.get("bp_quantum_lattice_slot3", false))
	var civic_d: Dictionary = w.get("civic", {}) if w.get("civic") is Dictionary else {}
	if civic_d.get("town") is Dictionary:
		var bps: Dictionary = (civic_d["town"] as Dictionary).get("blueprints", {})
		if bps.get("unlocks") is Dictionary and bool((bps["unlocks"] as Dictionary).get("compute_slot_3", false)):
			has_slot3 = true
	var contacts := 0
	if civic_d.get("contact") is Dictionary and (civic_d["contact"] as Dictionary).get("known_hosts") is Array:
		contacts = ((civic_d["contact"] as Dictionary)["known_hosts"] as Array).size()
	elif contact_console != null:
		contacts = contact_console.known_worlds.size()
	return has_slot3 and tau >= 35.0 and contacts >= 2


func _ensure_spire_endgame_panel() -> SpireEndgamePanel:
	if spire_endgame_panel == null:
		spire_endgame_panel = SpireEndgamePanel.new()
		spire_endgame_panel.visible = false
		spire_endgame_panel.continue_voyage_requested.connect(func() -> void:
			if spire_endgame_window != null:
				spire_endgame_window.sync_host_closed()
			spire_endgame_panel.visible = false)
		spire_endgame_panel.return_to_title_requested.connect(func() -> void:
			if spire_endgame_window != null:
				spire_endgame_window.sync_host_closed()
			spire_endgame_panel.visible = false
			if demo != null and demo.has_method("return_to_menu"):
				demo.call("return_to_menu"))
		panel_layer.add_child(spire_endgame_panel)
		var head_row := spire_endgame_panel.sheet_panel.get_node_or_null("SpireEndgameRootBox/SpireEndgameHeader") as Control
		spire_endgame_window = MovableHudWindow.attach(spire_endgame_panel.sheet_panel, "Spire Convergence", head_row)
	return spire_endgame_panel


func _build_live_chronicle_payload(world: Dictionary) -> Dictionary:
	var cl: Dictionary = world.get("clock", {}) if world.get("clock") is Dictionary else {}
	var tau := float(cl.get("tau", 0.0))
	var earth_yr := float(cl.get("year", 0.0))
	var seed_val := int(demo.journey_sim.last_seed) if demo != null and demo.journey_sim != null else 424242
	var civic_d: Dictionary = world.get("civic", {}) if world.get("civic") is Dictionary else {}
	var civic_town: Dictionary = civic_d.get("town", {}) if civic_d.get("town") is Dictionary else {}
	var civic_contact: Dictionary = civic_d.get("contact", {}) if civic_d.get("contact") is Dictionary else {}
	var readiness := float(civic_contact.get("earth_salvation_readiness", 0.45))
	var beams_delivered := int(civic_contact.get("sol_beams_delivered", 0))
	var known_count := (civic_contact.get("known_hosts", []) as Array).size() if civic_contact.get("known_hosts") is Array else (contact_console.known_worlds.size() if contact_console != null else 0)
	var curriculum := str(civic_town.get("primary_curriculum", town_council.primary_curriculum if town_council != null else "earth_heritage"))
	var era_id := "centennial" if tau >= 88.0 else ("ship_native" if tau >= 58.0 else ("first_handoff" if tau >= 28.0 else "founders"))
	var voices_arr: Array = town_council.get_all_voices() if town_council != null else []
	var earth_outcome := "EarthOrbitalDeflection" if readiness >= 0.42 else ("EarthScatteredArks" if readiness >= 0.22 else "EarthLongSilence")
	return {
		"schema": SpireEndgamePanel.CHRONICLE_SCHEMA,
		"seed": seed_val,
		"tau_yr": tau,
		"earth_yr": earth_yr,
		"mode_tag": "select",
		"spire_convergence": {
			"trigger_reason": "Spire Convergence threshold reached",
			"headline": "The Basalt Spine Unseals Its Record",
			"summary": "A century of shipboard witness and light-cone astrometry converges inside the Spire core.",
			"draw_index_n": 1,
			"expected_one_in_n": 26.73,
			"luck_over_median_dex": 0.42,
			"biosphere_count": maxi(1, known_count),
			"civilization_count": known_count,
		},
		"generations": {
			"era_id": era_id,
			"era_title": era_id.capitalize().replace("_", " "),
			"era_summary": "Generations raised inside the hundred-metre Higgs bubble carry the voyage onward.",
			"primary_curriculum": curriculum,
			"roster": voices_arr,
			"memorial": [],
		},
		"earth_epilogue": {
			"outcome_id": earth_outcome,
			"outcome_title": "Earth Orbital Deflection" if readiness >= 0.42 else ("Earth Scattered Arks" if readiness >= 0.22 else "Earth Long Silence"),
			"readiness": readiness,
			"beamed_blueprints": beams_delivered,
			"summary": "Light-cone packets exchanged along the Sol optical corridor shaped Earth's long century-scale response.",
		},
		"galaxy_epilogue": {
			"outcome_title": "Perturbed Galactic Contact Web",
			"worlds_contacted": known_count,
			"summary": "Every world reached by light carries the cultural imprint of the bubble's cohorts.",
		},
	}


## Wave 10 W10-4: Opens the Spire Convergence Endgame panel (respects D-68 sealed guard unless eligible or force_unseal).
func open_spire_endgame(force_unseal := false) -> bool:
	var p := _ensure_spire_endgame_panel()
	var w := _active_world_dict()
	var eligible := force_unseal or is_spire_endgame_eligible(w)
	var payload := _build_live_chronicle_payload(w) if eligible else {}
	p.set_climax_state(payload, eligible)
	if spire_endgame_window != null:
		spire_endgame_window.sync_host_closed()
	p.sheet_panel.visible = true
	p.visible = true
	p.move_to_front()
	return p.visible
