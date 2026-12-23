class_name GalaxyMap
extends Node3D
## Galaxy map, plan panel, commit ritual and transit readout (design
## m2-journey-core §M2.6, sprints M2.6a and M2.6b).
##
## Pick a star, choose a cruise speed, read the sim's plan, commit, watch the
## transit. The map has no physics: every number shown is a sim field
## (`journey`, `clock`, `ship`, `ledger`, `params`) and Godot only formats it.
## Selection sends `plan` with the star's catalogue index, id and float64
## position taken from the parsed JSON dictionary (never from a Vector3),
## plus the slider's rapidity. The catalogue (M1.7, Q7) is the quick + bright
## tier rows within 25 pc; ids are stable ("Gaia DR3 n", "CNS5:n", "HIP n"), one
## per star, so alpha Cen A (CNS5:3627) and B (HIP 71681) are two rows.
##
## The slider is linear in rapidity between the bounds the sim echoes in
## `params` (cruise_phi_min/max; default cruise_phi_default = 0.99c, D-14).
## At rest the clock runs at a fixed host rate and never pauses (D-12).
## Commit is one dialog with both clocks and the years left, sent only after a
## 1.5 s hold (D-12). After the commit the Cancel button stays enabled: the
## sim, not the UI, refuses it (`committed`) and the panel shows the refusal.
## Star names come from data/starmap/names.json (D-17), keyed by catalogue id;
## the subtitle is the catalogue id and the catalogue's own distance.
## Mouse: drag to orbit, wheel to zoom, click a star to select it.
## Trackpad: pinch (InputEventMagnifyGesture) or two-finger scroll
## (InputEventPanGesture, one unit of delta.y = one wheel notch, same
## direction) zooms; two-finger scroll never orbits. Keys + / = and - zoom by
## one notch. Cmd/Ctrl with those keys is the window's UI zoom (UiScale), not
## the camera.

signal target_selected(star_id: String)
signal telescope_requested(reference: Dictionary)
signal inspect_requested(reference: Dictionary)
signal observation_opened
signal enable_course_plotting_requested

const ObjectReference = preload("res://ui/object_reference.gd")
const ObservationIndex = preload("res://ui/observation_index.gd")
const TelescopePanel = preload("res://ui/observation_panel.gd")
const ObservationStarInfo = preload("res://ui/star_info.gd")
const SurveyLayer = preload("res://ui/survey_map_layer.gd")
var survey_layer := SurveyLayer.new()
var survey_button := CheckButton.new()
var survey_context := false
var _local_camera: Dictionary = {}
var observation_selection: Dictionary = {}
var observation_index := ObservationIndex.new()
var observation_star_info := ObservationStarInfo.new()
var observation_panel: Control
var _map_canvas: CanvasLayer
var observer_world: Dictionary = {}
var observation_metadata: Dictionary = {}
var observation_pack_available := true
var observer_system_view
var telescope_button := Button.new()
var inspect_button := Button.new()
var plot_inspection_button := Button.new()

const STAR_SHADER := preload("res://ui/star_point.gdshader")
const TICK_HZ := 20.0
## Fixed host clock rate at rest (D-12): one ship-day per real second.
const HOST_RATE := 1.0 / 365.25
const HOST_DTAU := HOST_RATE / TICK_HZ
## Ship-years per real second while committed (transit is not planning; D-12
## fixes the rate at rest). Alpha Cen at 0.99c takes about 6 s.
const TRANSIT_RATE := 0.1
const TRANSIT_DTAU := TRANSIT_RATE / TICK_HZ
## Commit hold (D-12): the commit is sent only after the button has been held
## this long without release.
const HOLD_S := 1.5
## Largest frame delta one frame may add to the hold, so a frame stall
## (>= HOLD_S) cannot commit in a single frame.
const MAX_HOLD_DT := 0.1
const PICK_RADIUS_PX := 12.0
const NAME_SPACING_PX := 16.0
const RINGS_LY := [5.0, 10.0, 20.0, 50.0]
const PANEL_WIDTH := 430
## Camera distance limits and one zoom notch (wheel, key, pan-gesture unit).
const DIST_MIN := 2.0
const DIST_MAX := FarFieldMapLod.EPIC_DIST_MAX
const ZOOM_NOTCH := 0.9
const REACH_RINGS_LY := [59.0, 81.5391, 168.0, 326.1564]
const EPIC_RINGS_LY := FarFieldMapLod.EPIC_RINGS_LY
const BURN_PROFILES := [
	{"id": "conserve_mass", "card_label": "Conserve Mass", "panel_label": "Mass-saver", "factor": 0.56, "tip": "Lower cruise rapidity: conserves drive mass and shielding"},
	{"id": "standard_cruise", "card_label": "Standard Cruise (0.99c)", "panel_label": "Balanced 0.99c", "factor": 1.0, "tip": "Nominal 0.99c cruise: balanced crew time, Earth time, and mass burn"},
	{"id": "relativistic_push", "card_label": "Relativistic Push", "panel_label": "High-γ Push", "factor": 2.15, "tip": "Higher Lorentz factor: shorter crew proper time at greater mass and ISM load"},
]

## Panel rows in display order: [label, sim field, format]. Both clocks first,
## then arrival, the crew-age placeholders, then speed, energy, ISM and CMB.
const ROWS := [
	["Ship time", "journey.plan.ship_years", "sci ship-yr"],
	["Earth time", "journey.plan.earth_years", "%.3f Earth-yr"],
	["Arrival, if committed now", "journey.plan.arrive_year", "Earth +%.3f yr"],
	["Age on arrival (placeholder)", "journey.plan.age_on_arrival", "%.2f yr"],
	["Years left (placeholder)", "journey.plan.years_left", "%.2f yr"],
	["Distance", "journey.plan.distance", "%.3f ly"],
	["Cruise speed", "journey.plan.cruise_beta", "%.6fc"],
	["Cruise 1 - beta", "journey.plan.cruise_one_minus_beta", "sci"],
	["Cruise gamma", "journey.plan.cruise_gamma", "%.4f"],
	["Boost, each end", "journey.plan.boost_minutes", "%.2f min"],
	["Boost energy", "journey.plan.energy.boost_j", "sci J"],
	["Brake energy", "journey.plan.energy.brake_j", "sci J"],
	["Drag energy", "journey.plan.energy.drag_j", "sci J"],
	# R1-ISM-DUST (protocol 2.7, lism-1): the route's media and what they cost; absent under uniform
	["Media crossed", "journey.plan.media", "media"],
	["Peak density", "journey.plan.peak_n_h_cm3", "sci H/cm3"],
	["Top speed the drive holds", "journey.plan.hold_beta", "%.9fc"],
	["  its 1 - beta", "journey.plan.hold_one_minus_beta", "sci"],
	["Grains swept (>= 1 um)", "journey.plan.grains_swept", "sci"],
	["Expected visible flashes", "journey.plan.visible_flashes", "sci"],
	["Total radiated", "journey.plan.energy.total_j", "sci J"],
	["Total as mass", "journey.plan.energy.total_kg", "%.3f kg"],
	["ISM load", "journey.plan.ism.load_w_m2", "sci W/m2"],
	["Glow, inward", "journey.plan.ism.glow_w_m2", "sci W/m2"],
	["Drag force", "journey.plan.ism.drag_n", "sci N"],
	["Hold power", "journey.plan.ism.hold_w", "sci W"],
	["Forward CMB", "journey.plan.cmb_forward_k", "%.2f K"],
	["Profile", "journey.plan.profile", "%s"],
]
## The commit dialog (D-12): both clocks and the years left at home.
const COMMIT_ROWS := [
	["Ship time (you)", "journey.plan.ship_years", "sci ship-yr"],
	["Earth time (home)", "journey.plan.earth_years", "%.3f Earth-yr"],
	["Arrival", "journey.plan.arrive_year", "Earth +%.3f yr"],
	["100-year budget left", "journey.plan.years_left", "%.2f yr"],
]
## Transit readout while committed: phase, both clocks advancing, progress.
const TRANSIT_ROWS := [
	["Phase", "ship.phase", "%s"],
	["Ship clock", "clock.tau", "ship +%.4f yr"],
	["Earth clock", "clock.year", "Earth +%.4f yr"],
	["Crew age (placeholder)", "clock.age", "%.2f yr"],
	["Flown since commit", "ship.flown", "%.4f ly"],
	["Distance", "journey.plan.distance", "%.3f ly"],
	["Speed", "ship.beta", "%.6fc"],
	["1 - beta", "ship.one_minus_beta", "sci"],
	["Gamma", "ship.gamma", "%.4f"],
	["Arrives", "journey.plan.arrive_year", "Earth +%.3f yr"],
	["Age on arrival (placeholder)", "journey.plan.age_on_arrival", "%.2f yr"],
	["Radiated so far", "ledger.radiated_j", "sci J"],
	["Trip total (plan)", "journey.plan.energy.total_j", "sci J"],
]
## After arrival the sim rebases the line of motion at the target, so
## ship.flown is 0 again: the readout shows the plan distance (the sim snapped
## the ship onto the target) and the ship marker is drawn from ship.pos.
const ARRIVED_ROWS := [
	["Phase", "ship.phase", "%s"],
	["Ship clock", "clock.tau", "ship +%.4f yr"],
	["Earth clock", "clock.year", "Earth +%.4f yr"],
	["Crew age (placeholder)", "clock.age", "%.2f yr"],
	["Flown (arrived)", "journey.plan.distance", "%.3f ly"],
	["Arrived", "journey.plan.arrive_year", "Earth +%.3f yr"],
	["Radiated, whole trip", "ledger.radiated_j", "sci J"],
	["Trip total (plan)", "journey.plan.energy.total_j", "sci J"],
]

var sim: SimBridge
var auto_tick := true
var live_pacing := false # explicit opt-in; golden/replay capture inputs stay fixed
var guided_read_only := false # guided itinerary owns planning/commit/cancel
## R1-SHIP-UI §D: "helm" (the navigation station: plot, speed, commit, cancel, Return to Sol,
## In this system) or "chart" (M, anywhere: browse and read only; it never plans, so a chart
## selection sends nothing, and it carries over when the helm opens).
var mode := "helm"
var chart_banner := Label.new()
var enable_helm_button := Button.new()
var burn_profile_row := HBoxContainer.new()
var burn_profile_buttons := {}
var computing_banner := PanelContainer.new()
var computing_label := Label.new()
var _computing_anim := 0.0
var _closing_for_map := false
## §C4 accessibility: the commit dialog's button confirms by pressing twice, not holding.
var confirm_twice := false
var armed := false
var pacing := preload("res://ui/journey_pacing.gd").new()
var catalogue: Array = [] # parsed stars.json dictionaries (float64 x, y, z)
var index_by_id: Dictionary = {} # catalogue id -> index (ids are unique, M1.7)
var names: Dictionary = {} # catalogue index -> common name (names.json rows are keyed by id, D-17)
var name_mismatches := 0 # names.json rows whose id is not in the catalogue
var phi_min := 0.0
var phi_max := 0.0
var phi_default := 0.0
var cruise_phi := 0.0
var selected_index := -1

var camera := Camera3D.new()
var slider := HSlider.new()
var commit_button := Button.new()
var cancel_button := Button.new()
var centre_button := Button.new()
var fit_button := Button.new()
var zoom_in_button := Button.new()
var zoom_out_button := Button.new()
var home_button := Button.new()
var ism_depth_guides := CheckButton.new()
var ism_shading := CheckButton.new()
var ism_toggle := CheckButton.new()
var local_ism_button := Button.new()
var ism_legend := Label.new()
## In-system destinations (Mark, 2026-10-08): the bodies of the system the ship is in.
var system_box := VBoxContainer.new()
var special_destinations := VBoxContainer.new()
var system_ids: Array = []
var _system_buttons := {}
var selected_body := ""
## Presentation pause: zero simulation time, while planning intents still flow.
var paused := false
var progress_bar := ProgressBar.new()
var dialog := PanelContainer.new()
var _review_scroll := ScrollContainer.new()
var _review_parts := BoxContainer.new()
var _dialog_box := VBoxContainer.new()
var _commit_hint := ComposedBinding.new()
var dialog_title := ComposedBinding.new()
var dialog_grid := GridContainer.new()
var hold_button := Button.new()
var hold_bar := ProgressBar.new()
var back_button := Button.new()
var dialog_plan_id := -1
var hold_s := 0.0
var pivot := Vector3.ZERO
var yaw := 0.6
var pitch := -0.45
var dist := 18.0
## The footer's controls hint. Captures set this false before the map enters
## the tree so the committed capture PNGs do not change.
var show_hint := true
var hint := Label.new()
var credits := Credits.new() # M5.2a: attribution panel (C)
var ism_layer := IsmLayer.new() # R1-ISM-DUST I6: the medium layer (D), a display control
var earth_beams := EarthBeams.new() # R3-EARTH-LINK EL4: Earth's beams (F6), on by default
var earth_toggle := CheckButton.new()
var earth_legend := Label.new()
## R3-REASONS RT5b/RT5c: destination finder overlay (map marks, picture filters, reach rings, Earth-time sort)
## and reason card (Navigation selection & commit preview, True vs Processed spectrum, ship-need rings).
var finder_overlay := FinderOverlay.new()
var finder_toggle := CheckButton.new()
var reason_card_button := Button.new()
var reason_card_sheet := PanelContainer.new()
var reason_card := ReasonCard.new()
var _reason_scroll := ScrollContainer.new()
var _reason_title := ComposedBinding.new()
var _lead_summary := ComposedBinding.new()
var reason_profile_row := HBoxContainer.new()
var reason_profile_buttons := {}
var reason_plot_button := Button.new()
var reason_browse_button := Button.new()
var reason_computing_label := Label.new()
var discovery_spotlight := PanelContainer.new()
var discovery_spotlight_label := ComposedBinding.new()
var discovery_spotlight_button := Button.new()
var _spotlight_candidate_index := -1
var commit_reason_card := ReasonCard.new()
var _course_lead := {} # {host, world, located, local} from a deliberate selection, never an array offset.
## R3-REASONS RT6: Arrival Hindsight Card (commit light-cone belief vs t_arrive reality).
var hindsight_button := Button.new()
var hindsight_card_sheet := PanelContainer.new()
var hindsight_card := HindsightCard.new()
var _committed_lead := {}
var _arrival_hindsight: Dictionary = {}
## R3-REACH RE1d4: 100 pc (326 ly) columnar star registry, leaf-grouped LOD points,
## <= 2 ms cell picking, probable-binary badges, plan-by-id & beyond_surveyed_medium notice.
var reach_registry: ReachRegistry = null
var selected_reach_index := -1
var selected_star_id := ""
var last_pick_ms := 0.0
var reach_drawn_count := 0
var reach_leaves_active := 0
var _reach_points_root := Node3D.new()
var _reach_parent_meshes: Array[MultiMeshInstance3D] = []
var _reach_lod_key := ""
var _reach_material: ShaderMaterial = null
var _names_by_id: Dictionary = {}
var _cat_world_pos := PackedVector3Array()
var _probable_binary_badge := Label.new()
var _unsurveyed_medium_notice := Label.new()

var _points := MultiMeshInstance3D.new()
var _thin_disc_points := MultiMeshInstance3D.new()
var _thin_disc_material: ShaderMaterial = null
var thin_disc_star_count := 0
var _cat_base_custom := PackedColorArray()
var _cat_atten_bucket := -1
var selected_custom_target: Dictionary = {}
var drawn_sky_beacons: Array = []
var _overlay := Control.new()
var inspector_panel: PanelContainer = null
var inspector_window: MovableHudWindow = null
var finder_window: MovableHudWindow = null
var reason_window: MovableHudWindow = null
var hindsight_window: MovableHudWindow = null
var voyage_breadcrumb_row := HBoxContainer.new()
var breadcrumb_survey_button := Button.new()
var breadcrumb_plot_button := Button.new()
var breadcrumb_orbit_button := Button.new()
var scale_zoom_row := HBoxContainer.new()
var zoom_local_50_button := Button.new()
var zoom_gaia_326_button := Button.new()
var zoom_disc_1500_button := Button.new()
var scale_indicator_label := Label.new()
var hero_stats_row := GridContainer.new()
var hero_distance := ComposedBinding.new()
var hero_ship_time := ComposedBinding.new()
var hero_earth_time := ComposedBinding.new()
var hero_mass := ComposedBinding.new()
var map_toolbar := HFlowContainer.new()
var medium_info_button := Button.new()
var controls_help_button := Button.new()
var footer_chips_row := HBoxContainer.new()
var chart_controls_chip := Button.new()
var lism_gas_chip := Button.new()
var engineering_toggle := Button.new()
var engineering_drawer := VBoxContainer.new()
var engineering_expanded := false
var _title := ComposedBinding.new()
var _subtitle := ComposedBinding.new()
var _status := Label.new()
var _clock := ComposedBinding.new()
var _coverage := ComposedBinding.new()
var _grid := GridContainer.new()
var _speed := ComposedBinding.new()
var _catalogue_coverage: Dictionary = {}
var _last_view: Dictionary = {} # sim world plus catalogue/pacing source data; never shown text
var _pending: Dictionary = {}
var _queue: Array = [] # commit / cancel intents for the next tick
var _review_requested := {} # the exact plot requested from the open Reason Card
var _plot_rejected := false
var _refusal_note := "" # the sim's refusal of the last player intent (sticky)
var _holding := false
var _accum := 0.0
var _drag_from := Vector2.ZERO
var _dragging := false
var _built := false


func _ready() -> void:
	_build()


func _build() -> void:
	if _built:
		return
	_built = true
	observation_index.load_files()
	observation_star_info.load_files()
	ism_layer.load_model()
	ism_layer.visible = true
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.012, 0.02)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	camera.near = 0.05
	camera.far = 12000.0
	camera.fov = 60.0
	add_child(camera)
	camera.current = true
	add_child(_points)
	_thin_disc_points.name = "ThinDiscPoints"
	add_child(_thin_disc_points)
	_build_thin_disc_starfield()
	_reach_points_root.name = "ReachPointsRoot"
	add_child(_reach_points_root)
	var layer := CanvasLayer.new()
	_map_canvas = layer
	add_child(layer)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	layer.add_child(_overlay)
	_overlay.add_child(earth_beams) # its labels sit on the overlay, under the panel
	_overlay.add_child(survey_layer)
	survey_layer.setup(self, observation_index)
	survey_layer.object_selected.connect(func(reference): focus_object(reference, true))
	survey_layer.field_selected.connect(func(plate_id):
		_frame_survey(plate_id)
		open_observation({}, "archive", plate_id))
	var panel := PanelContainer.new()
	panel.name = "StarInspectorPanel"
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -PANEL_WIDTH
	panel.theme = StapledonTheme.theme() # R2-BRIDGE-STYLE ST4
	panel.theme_type_variation = "HUDCard"
	layer.add_child(panel)
	inspector_panel = panel
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	# Movable window header chrome + compact [i] Medium Info and [?] Map Controls hover pills.
	var chrome_row := HBoxContainer.new()
	chrome_row.name = "InspectorChromeRow"
	chrome_row.add_theme_constant_override("separation", 5)
	box.add_child(chrome_row)
	var grip := Label.new()
	grip.text = "⋮⋮"
	grip.theme_type_variation = "HUDHint"
	grip.add_theme_font_size_override("font_size", 11)
	grip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chrome_row.add_child(grip)
	var chrome_title := Label.new()
	chrome_title.text = "STAR INSPECTOR"
	chrome_title.theme_type_variation = "HUDCaption"
	chrome_title.add_theme_font_size_override("font_size", 11)
	chrome_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chrome_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chrome_row.add_child(chrome_title)
	var lism_tip := "Gas density instrument view (D) · false colour · approximate depths · light years\nLIC and warm clouds; Local Bubble hot gas elsewhere.\nSources: Redfield & Linsky 2008; Linsky et al. 2019; Slavin & Frisch 2008."
	_configure_icon_button(medium_info_button, "info", "LISM Gas Map", "D", lism_tip, Vector2(28.0, 26.0), 16.0)
	medium_info_button.name = "MediumInfoPill"
	medium_info_button.pressed.connect(func() -> void:
		if not survey_context: set_ism_visible(not ism_layer.visible))
	chrome_row.add_child(medium_info_button)
	var mod_key := "⌘" if OS.get_name() == "macOS" else "Ctrl "
	var controls_desc := "Select a destination → Launch Journey [Enter] → Hold Space to confirm.\nDrag chart: orbit · Shift-drag: pan · Pinch, scroll or +/−: zoom · D: LISM gas map · C: credits · %s+/−: UI size." % mod_key
	_configure_icon_button(controls_help_button, "help", "Chart Controls", "?", controls_desc, Vector2(28.0, 26.0), 16.0)
	controls_help_button.name = "MapControlsPill"
	controls_help_button.pressed.connect(func() -> void: set_engineering_expanded(not engineering_expanded))
	chrome_row.add_child(controls_help_button)
	inspector_window = MovableHudWindow.attach(panel, "Star Inspector", chrome_row)
	_build_voyage_breadcrumb(box)

	# 1. TOP HERO SUMMARY (Always visible, never scrolled; _title stays direct child of box for audit).
	_title.add_theme_font_size_override("font_size", 20)
	_title.text = "Select a star"
	_subtitle.theme_type_variation = "HUDHint"
	_subtitle.add_theme_font_size_override("font_size", 12)
	_status.theme_type_variation = "HUDHint"
	_status.add_theme_font_size_override("font_size", 11)
	chart_banner.text = "Star chart · read only. Plot and commit at the navigation station (Tab · Walk to)."
	chart_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chart_banner.custom_minimum_size.x = PANEL_WIDTH - 40
	chart_banner.theme_type_variation = "HUDCaption"
	chart_banner.visible = false
	box.add_child(chart_banner)
	enable_helm_button.name = "EnableHelmButton"
	enable_helm_button.text = "▶ Enable Course Plotting & Launch"
	enable_helm_button.tooltip_text = "Switch from read-only Star Chart directly into Helm course plotting"
	enable_helm_button.theme_type_variation = "HUDSelected"
	enable_helm_button.focus_mode = Control.FOCUS_NONE
	enable_helm_button.custom_minimum_size = Vector2(0.0, 42.0)
	enable_helm_button.visible = false
	enable_helm_button.pressed.connect(enable_helm_plotting)
	box.add_child(enable_helm_button)
	for l in [_title, _subtitle, _status]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = PANEL_WIDTH - 40
		box.add_child(l)

	# Compact 4-Metric Visual Summary Grid (Distance / Ship Time / Earth Time / Mass Cost — DisplayBindings!).
	hero_stats_row.name = "HeroStatsRow"
	hero_stats_row.columns = 2
	hero_stats_row.add_theme_constant_override("h_separation", 6)
	hero_stats_row.add_theme_constant_override("v_separation", 6)
	box.add_child(hero_stats_row)
	for spec: Array in [
		["HeroDistancePill", "Distance", hero_distance, "HUDValue", "Straight-line distance to the plotted destination (light years)"],
		["HeroShipTimePill", "Ship Time", hero_ship_time, "HUDAccent", "Proper time elapsed aboard ship across the plotted crossing"],
		["HeroEarthTimePill", "Earth Time", hero_earth_time, "HUDValue", "Coordinate years elapsed back on Earth before arrival"],
		["HeroMassPill", "Mass Cost", hero_mass, "HUDCardTitle", "Total reaction mass converted to radiation across boost, drag and braking"],
	]:
		var pill := PanelContainer.new()
		pill.name = spec[0]
		pill.theme_type_variation = "HUDPanel"
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pill.tooltip_text = str(spec[4])
		var pbox := VBoxContainer.new()
		pbox.add_theme_constant_override("separation", 1)
		pill.add_child(pbox)
		var pcap := Label.new()
		pcap.text = spec[1]
		pcap.theme_type_variation = "HUDCaption"
		pcap.add_theme_font_size_override("font_size", 10)
		pbox.add_child(pcap)
		var pval: DisplayBinding = spec[2]
		pval.theme_type_variation = spec[3]
		pval.add_theme_font_size_override("font_size", 14)
		pval.record_context = true
		pbox.add_child(pval)
		hero_stats_row.add_child(pill)

	# 2. IMMEDIATELY BELOW: Speed Choice & Big Unmistakable Primary Launch CTA!
	burn_profile_row.name = "BurnProfileRow"
	burn_profile_row.add_theme_constant_override("separation", 4)
	for spec: Dictionary in BURN_PROFILES:
		var bid := str(spec.id)
		var pb := Button.new()
		pb.name = "BurnProfile_" + bid
		pb.text = str(spec.panel_label)
		pb.tooltip_text = str(spec.tip)
		pb.theme_type_variation = "HUDSelected" if bid == "standard_cruise" else "HUDButton"
		pb.focus_mode = Control.FOCUS_NONE
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.add_theme_font_size_override("font_size", 11)
		pb.pressed.connect(apply_burn_profile.bind(bid))
		burn_profile_row.add_child(pb)
		burn_profile_buttons[bid] = pb
	box.add_child(burn_profile_row)
	_speed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speed.custom_minimum_size.x = PANEL_WIDTH - 40
	box.add_child(_speed)
	slider.step = 0.0
	slider.custom_minimum_size = Vector2(PANEL_WIDTH - 40, 24)
	slider.value_changed.connect(func(v: float) -> void: set_cruise_phi(v))
	# M2.6a eval: the default track was too faint; the theme's HSlider track and fill (R2-BRIDGE-STYLE ST4).
	box.add_child(slider)
	computing_banner.name = "MapComputingBanner"
	computing_banner.theme_type_variation = "HUDPanel"
	computing_banner.visible = false
	computing_label.name = "MapComputingLabel"
	computing_label.text = "Computing relativistic trajectory & arrival belief…"
	computing_label.theme_type_variation = "HUDAccent"
	computing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	computing_label.custom_minimum_size.x = PANEL_WIDTH - 56
	computing_label.add_theme_font_size_override("font_size", 12)
	computing_banner.add_child(computing_label)
	box.add_child(computing_banner)

	var buttons := HBoxContainer.new()
	buttons.name = "PrimaryJourneyActions"
	buttons.add_theme_constant_override("separation", 8)
	commit_button.name = "LaunchJourneyButton"
	commit_button.text = "▶ Launch Journey [Enter]"
	commit_button.theme_type_variation = "HUDSelected"
	commit_button.custom_minimum_size = Vector2(0.0, 46.0)
	commit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	commit_button.add_theme_font_size_override("font_size", 15)
	commit_button.disabled = true
	commit_button.pressed.connect(func() -> void: launch_or_review_journey())
	ConsoleIcons.bind_hover(commit_button, "Launch Journey", "Enter", "Open the commit confirmation dialog for the plotted crossing")
	cancel_button.name = "CancelJourneyButton"
	cancel_button.text = "Cancel"
	cancel_button.custom_minimum_size = Vector2(78.0, 46.0)
	cancel_button.pressed.connect(func() -> void: press_cancel())
	ConsoleIcons.bind_hover(cancel_button, "Clear Course", "", "Clear the uncommitted course plan")
	buttons.add_child(commit_button)
	buttons.add_child(cancel_button)
	box.add_child(buttons)

	# 3. SINGLE COMPACT ICON TOOLBAR ROW FOR MAP & CAMERA TOOLS.
	map_toolbar.name = "MapIconToolbar"
	map_toolbar.add_theme_constant_override("h_separation", 4)
	map_toolbar.add_theme_constant_override("v_separation", 4)
	box.add_child(map_toolbar)
	_configure_icon_button(centre_button, "centre", "Centre on Ship", "", "Re-centre the 3D star chart on the ship's present position", Vector2(36.0, 34.0), 18.0, true, "Centre on ship")
	centre_button.pressed.connect(centre_on_ship)
	_configure_icon_button(fit_button, "fit", "Fit Journey", "", "Frame both the ship and plotted destination in view", Vector2(36.0, 34.0), 18.0, true, "Fit journey")
	fit_button.pressed.connect(fit_journey)
	_configure_icon_button(home_button, "home", "Return to Sol", "", "Plan the trip home: stops beside Earth with the Solar System around the ship")
	home_button.pressed.connect(plan_home)
	_configure_icon_button(zoom_in_button, "zoom_in", "Zoom In", "+", "Zoom the 3D star chart closer", Vector2(36.0, 34.0), 20.0, false)
	zoom_in_button.pressed.connect(zoom_notch.bind(true))
	_configure_icon_button(zoom_out_button, "zoom_out", "Zoom Out", "−", "Zoom the 3D star chart farther out", Vector2(36.0, 34.0), 20.0, false)
	zoom_out_button.pressed.connect(zoom_notch.bind(false))
	telescope_button.name = "TelescopeButton"
	_configure_icon_button(telescope_button, "telescope", "Telescope", "T", "Magnify a live star or browse dated Euclid observations")
	telescope_button.pressed.connect(func(): telescope_requested.emit(observation_reference()))
	_configure_icon_button(inspect_button, "inspect", "Inspect Object", "", "Open detailed optical inspection for the selected object")
	inspect_button.pressed.connect(func(): inspect_requested.emit(observation_reference()))
	reason_card_button.name = "ReasonCardButton"
	_configure_icon_button(reason_card_button, "reason", "Reason Card", "", "Open the destination reason card (spectrum, belief, ship needs and costs)")
	reason_card_button.pressed.connect(toggle_reason_card)
	reason_card_button.visible = false
	hindsight_button.name = "HindsightCardButton"
	_configure_icon_button(hindsight_button, "archive", "Arrival Hindsight", "", "Compare what the light cone showed at commit against arrival reality")
	hindsight_button.pressed.connect(toggle_hindsight_card)
	hindsight_button.visible = false
	_configure_icon_button(survey_button, "sky_context", "Euclid Sky Context", "", "Toggle directional Euclid sky survey context")
	survey_button.toggled.connect(func(on: bool) -> void:
		survey_button.theme_type_variation = "HUDSelected" if on else "HUDButton"
		set_survey_context(on))
	for tb: Button in [centre_button, fit_button, home_button, zoom_in_button, zoom_out_button, telescope_button, inspect_button, reason_card_button, hindsight_button, survey_button]:
		map_toolbar.add_child(tb)
	plot_inspection_button.text = "Plot inspected star"
	plot_inspection_button.tooltip_text = "Explicitly replace the planned destination with the inspected local star"
	plot_inspection_button.pressed.connect(plot_inspected_star)
	plot_inspection_button.hide()
	box.add_child(plot_inspection_button)
	_build_scale_zoom_controls(box)

	# 4. COLLAPSED-BY-DEFAULT PHYSICS & ISM TELEMETRY DRAWER.
	box.add_child(HSeparator.new())
	engineering_toggle.name = "EngineeringTelemetryToggle"
	engineering_toggle.text = "Physics & ISM Telemetry ▸"
	engineering_toggle.tooltip_text = "Expand full boost/brake/drag energy budget, ISM cloud media crossed, peak density, drive hold speed, forward CMB, and layer toggles."
	engineering_toggle.theme_type_variation = "HUDFlat"
	engineering_toggle.focus_mode = Control.FOCUS_NONE
	engineering_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	engineering_toggle.add_theme_font_size_override("font_size", 12)
	engineering_toggle.pressed.connect(func() -> void: set_engineering_expanded(not engineering_expanded))
	box.add_child(engineering_toggle)

	engineering_drawer.name = "EngineeringTelemetryDrawer"
	engineering_drawer.visible = false
	engineering_drawer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	engineering_drawer.add_theme_constant_override("separation", 6)
	box.add_child(engineering_drawer)

	# All variable-height engineering content scrolls inside the collapsed drawer.
	var scroll := ScrollContainer.new()
	scroll.name = "MapDetails"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y = 80
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 6)
	engineering_drawer.add_child(scroll)
	scroll.add_child(details)
	_clock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_clock.custom_minimum_size.x = PANEL_WIDTH - 40
	details.add_child(_clock)
	_probable_binary_badge.name = "ProbableBinaryBadge"
	_probable_binary_badge.text = "Probable binary (Gaia RUWE excess · valid distance)"
	_probable_binary_badge.theme_type_variation = "HUDCaption"
	_probable_binary_badge.add_theme_font_size_override("font_size", 12)
	_probable_binary_badge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_probable_binary_badge.custom_minimum_size.x = PANEL_WIDTH - 40
	_probable_binary_badge.visible = false
	details.add_child(_probable_binary_badge)
	_unsurveyed_medium_notice.name = "BeyondSurveyedMediumNotice"
	_unsurveyed_medium_notice.text = "Medium beyond the surveyed volume: assumed hot gas"
	_unsurveyed_medium_notice.theme_type_variation = "HUDWarn"
	_unsurveyed_medium_notice.add_theme_font_size_override("font_size", 12)
	_unsurveyed_medium_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_unsurveyed_medium_notice.custom_minimum_size.x = PANEL_WIDTH - 40
	_unsurveyed_medium_notice.visible = false
	details.add_child(_unsurveyed_medium_notice)
	details.add_child(special_destinations)
	details.add_child(system_box)
	var medium_controls := HFlowContainer.new()
	medium_controls.custom_minimum_size.x = PANEL_WIDTH - 40
	ism_toggle.text = "Interstellar medium [D]"
	ism_toggle.tooltip_text = "Local warm-cloud model. Cloud distances are in light years. Display only."
	ism_toggle.button_pressed = ism_layer.visible
	ism_toggle.toggled.connect(set_ism_visible)
	local_ism_button.text = "Local ISM"
	local_ism_button.tooltip_text = "Show the LIC and nearby warm clouds around Sol at a light-year scale."
	local_ism_button.pressed.connect(frame_local_ism)
	ism_depth_guides.text = "Depth guides"
	ism_depth_guides.tooltip_text = "Construction lines connect approximate near/far cloud boundaries measured from Sol. They are model guides, not gas flowing from the Sun."
	ism_depth_guides.toggled.connect(func(on: bool) -> void: ism_layer.show_depth_guides = on; _overlay.queue_redraw())
	ism_shading.text = "Density shading"
	ism_shading.tooltip_text = "False-colour gas-density instrument view. These tenuous clouds are not naked-eye fog; the near/far depths are approximate."
	ism_shading.button_pressed = ism_layer.show_surfaces
	ism_shading.toggled.connect(func(on: bool) -> void: ism_layer.show_surfaces = on; _overlay.queue_redraw())
	medium_controls.add_child(ism_shading)
	medium_controls.add_child(ism_toggle); medium_controls.add_child(local_ism_button); medium_controls.add_child(ism_depth_guides)
	var bw: Dictionary = EarthBeams.copy().words
	earth_toggle.name = "EarthBeamsToggle"
	earth_toggle.text = str(bw.toggle)
	earth_toggle.tooltip_text = str(bw.tooltip)
	earth_toggle.button_pressed = earth_beams.visible
	earth_toggle.toggled.connect(set_earth_beams_visible)
	medium_controls.add_child(earth_toggle)
	finder_toggle.name = "FinderToggle"
	finder_toggle.text = "Destination finder"
	finder_toggle.tooltip_text = "Show destination finder marks, signal filters and time-prominent reach rings"
	finder_toggle.button_pressed = true
	finder_toggle.toggled.connect(set_finder_visible)
	medium_controls.add_child(finder_toggle)
	details.add_child(medium_controls)
	earth_legend.text = str(bw.legend)
	earth_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	earth_legend.custom_minimum_size.x = PANEL_WIDTH - 40
	earth_legend.add_theme_font_size_override("font_size", 12)
	earth_legend.theme_type_variation = "HUDHint"
	earth_legend.visible = earth_beams.visible
	details.add_child(earth_legend)
	ism_legend.text = "False-colour density · sky outlines from near Sol · approximate depths · light years"
	ism_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ism_legend.custom_minimum_size.x = PANEL_WIDTH - 40
	ism_legend.add_theme_font_size_override("font_size", 12)
	ism_legend.theme_type_variation = "HUDHint"
	ism_legend.visible = ism_layer.visible
	details.add_child(ism_legend)
	_coverage.add_theme_font_size_override("font_size", 12)
	_coverage.theme_type_variation = "HUDHint"
	details.add_child(_coverage)
	progress_bar.show_percentage = false
	progress_bar.step = 0.0
	progress_bar.theme_type_variation = "HUDProgress"
	progress_bar.custom_minimum_size = Vector2(PANEL_WIDTH - 40, 10)
	progress_bar.visible = false
	details.add_child(progress_bar)
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_child(_grid)
	hint.text = "Pinch or scroll to zoom · %s+/− UI size" % mod_key
	hint.theme_type_variation = "HUDHint"
	hint.add_theme_font_size_override("font_size", 12)
	hint.visible = show_hint
	details.add_child(hint)

	# 5. COMPACT 1-LINE FOOTER VISUAL BADGE CHIPS (full controls & LISM citations in hover tooltips).
	footer_chips_row.name = "ChartFooterChips"
	footer_chips_row.add_theme_constant_override("separation", 6)
	box.add_child(footer_chips_row)
	chart_controls_chip.name = "ChartControlsChip"
	chart_controls_chip.text = "Chart Controls [?]"
	chart_controls_chip.theme_type_variation = "HUDFlat"
	chart_controls_chip.focus_mode = Control.FOCUS_NONE
	chart_controls_chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_controls_chip.add_theme_font_size_override("font_size", 11)
	chart_controls_chip.pressed.connect(func() -> void: set_engineering_expanded(not engineering_expanded))
	ConsoleIcons.bind_hover(chart_controls_chip, "Chart Controls", "?", controls_desc)
	footer_chips_row.add_child(chart_controls_chip)
	lism_gas_chip.name = "LismGasMapChip"
	lism_gas_chip.text = "LISM Gas Map [D] [i]"
	lism_gas_chip.theme_type_variation = "HUDSelected" if ism_layer.visible else "HUDFlat"
	lism_gas_chip.focus_mode = Control.FOCUS_NONE
	lism_gas_chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lism_gas_chip.add_theme_font_size_override("font_size", 11)
	lism_gas_chip.pressed.connect(func() -> void:
		if not survey_context: set_ism_visible(not ism_layer.visible))
	ConsoleIcons.bind_hover(lism_gas_chip, "LISM Gas Map", "D", lism_tip)
	footer_chips_row.add_child(lism_gas_chip)
	_build_dialog(layer)
	_build_finder_ui(layer)
	var observer_layer := CanvasLayer.new()
	observer_layer.layer = 40
	add_child(observer_layer)
	observation_panel = TelescopePanel.new()
	observer_layer.add_child(observation_panel)
	observation_panel.attach_finder_overlay(finder_overlay)
	observation_panel.closed.connect(func(): _map_canvas.show())
	observation_panel.open_map.connect(func(reference: Dictionary):
		_closing_for_map = true
		var is_sky_lead: bool = str(reference.get("kind", "")) == "syn1" or bool(reference.get("plot_course", false)) or reference.has("dwell_mode")
		if is_sky_lead:
			observation_panel.close_panel()
			focus_sky_detection(reference, true)
		else:
			focus_object(reference, true)
			observation_panel.close_panel()
		_closing_for_map = false)
	observation_panel.open_field_map.connect(func(plate_id):
		_closing_for_map = true
		set_survey_context(true)
		_frame_survey(plate_id)
		observation_panel.close_panel()
		_closing_for_map = false)
	telescope_requested.connect(func(reference): open_observation(reference))
	inspect_requested.connect(func(reference):
		if open_observation(reference):
			var inspection_details: CheckButton = observation_panel.find_child("DetailsToggle",true,false)
			inspection_details.button_pressed = true)
	credits.visible = show_hint # captures keep their pinned PNGs; C still toggles the panel in play
	layer.add_child(credits)
	_update_camera()


## R2-BRIDGE-STYLE ST4: progress bars take the theme (ProgressBar: ochre fill; HUDProgress: coral).


## The commit dialog (D-12), centred over the map: both clocks and the years
## left, a hold-to-commit button with its progress, and Back.
func _build_dialog(layer: CanvasLayer) -> void:
	# The Finder and Reason Card can raise themselves above siblings. Give the
	# decision its own layer below the telescope, including a pointer shield.
	var review := CanvasLayer.new()
	review.layer = 30
	add_child(review)
	layer.visibility_changed.connect(func() -> void: review.visible = layer.visible)
	var shade := ColorRect.new()
	shade.color = Color(StapledonTheme.NIGHT, 0.72)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.mouse_force_pass_scroll_events = false
	shade.visible = false
	review.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centre := CenterContainer.new()
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	review.add_child(centre)
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialog.visible = false
	dialog.theme = StapledonTheme.theme()
	dialog.theme_type_variation = "HUDDialog"
	centre.add_child(dialog)
	dialog.visibility_changed.connect(func() -> void:
		shade.visible = dialog.visible
		if dialog.visible:
			_review_scroll.scroll_horizontal = 0
			_review_scroll.scroll_vertical = 0
			_fit_review())
	dialog.add_child(_review_scroll)
	_review_scroll.follow_focus = true
	_review_scroll.add_child(_review_parts)
	_review_parts.add_theme_constant_override("separation", 20)
	_review_parts.minimum_size_changed.connect(_fit_review)
	centre.resized.connect(_fit_review)
	_dialog_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_dialog_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_dialog_box.add_theme_constant_override("separation", 10)
	_review_parts.add_child(_dialog_box)
	dialog_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_title.add_theme_font_size_override("font_size", 21)
	_dialog_box.add_child(dialog_title)
	dialog_grid.columns = 2
	dialog_grid.add_theme_constant_override("h_separation", 18)
	for i in COMMIT_ROWS.size() * 2:
		var l := Label.new() if i % 2 == 0 else DisplayBinding.new()
		l.add_theme_font_size_override("font_size", 17)
		if i % 2 == 0:
			l.theme_type_variation = "HUDCaption"
		dialog_grid.add_child(l)
	_dialog_box.add_child(dialog_grid)
	_commit_hint.record_context = true
	_commit_hint.theme_type_variation = "HUDWarn"
	_commit_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialog_box.add_child(_commit_hint)
	_update_commit_hint()
	hold_bar.show_percentage = false
	hold_bar.step = 0.0

	hold_bar.max_value = HOLD_S
	hold_bar.custom_minimum_size = Vector2(0, 12)
	_dialog_box.add_child(hold_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	hold_button.text = "▶ Confirm & Depart [Hold Space]"
	hold_button.theme_type_variation = "HUDSelected"
	hold_button.custom_minimum_size = Vector2(0.0, 42.0)
	hold_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hold_button.button_down.connect(func() -> void:
		if confirm_twice: confirm_press()
		else: _holding = true)
	hold_button.button_up.connect(func() -> void:
		if not confirm_twice: release_commit())
	back_button.text = "Back"
	back_button.custom_minimum_size = Vector2(76.0, 42.0)
	back_button.pressed.connect(func() -> void: close_commit_dialog())
	row.add_child(hold_button)
	row.add_child(back_button)
	_dialog_box.add_child(row)
	# The interior removes and reattaches this map between visits. Let the
	# container own the card throughout, including when there is no evidence.
	commit_reason_card.visible = false
	_review_parts.add_child(commit_reason_card)


func _fit_review() -> void:
	if not dialog.visible or not dialog.is_inside_tree():return
	# Keep the clocks and actions first on a narrow chart. The evidence card
	# draws at a minimum of 1000 by 520, so scroll excess at its real size.
	var room := (dialog.get_viewport_rect().size - Vector2(56, 44)).max(Vector2.ZERO)
	_review_parts.vertical = room.x < 440 + 20 + ReasonCard.MIN_SIZE.x
	_dialog_box.custom_minimum_size.x = minf(440., maxf(0., room.x - 20.))
	_review_scroll.custom_minimum_size = room.min(_review_parts.get_combined_minimum_size())


func _configure_icon_button(btn: Button, icon_name: String, title: String, hotkey: String, desc: String, min_sz := Vector2(36.0, 34.0), glyph_px := 20.0, disable_focus := true, keep_text := "") -> void:
	btn.text = keep_text
	btn.theme_type_variation = "HUDButton"
	if disable_focus:
		btn.focus_mode = Control.FOCUS_NONE
	if keep_text.is_empty():
		btn.custom_minimum_size = min_sz
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var glyph := ConsoleIcons.Glyph.new(icon_name, Vector2(glyph_px, glyph_px), StapledonTheme.CREAM, StapledonTheme.OCHRE_LIGHT)
		center.add_child(glyph)
		btn.add_child(center)
	else:
		btn.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		btn.add_theme_font_size_override("font_size", 11)
		btn.custom_minimum_size = Vector2(maxf(min_sz.x, 28.0 + keep_text.length() * 6.8), min_sz.y)
		var glyph := ConsoleIcons.Glyph.new(icon_name, Vector2(glyph_px, glyph_px), StapledonTheme.CREAM, StapledonTheme.OCHRE_LIGHT)
		glyph.set_anchors_preset(Control.PRESET_CENTER_LEFT)
		glyph.offset_left = 7.0
		glyph.offset_top = -glyph_px * 0.5
		glyph.offset_right = 7.0 + glyph_px
		glyph.offset_bottom = glyph_px * 0.5
		btn.add_child(glyph)
	ConsoleIcons.bind_hover(btn, title, hotkey, desc)


func _build_voyage_breadcrumb(parent: VBoxContainer) -> void:
	voyage_breadcrumb_row.name = "VoyageBreadcrumbRow"
	voyage_breadcrumb_row.add_theme_constant_override("separation", 3)
	parent.add_child(voyage_breadcrumb_row)

	breadcrumb_survey_button.name = "BreadcrumbStepSurvey"
	breadcrumb_survey_button.text = "1. Survey Sky [T]"
	breadcrumb_survey_button.tooltip_text = "Step 1: Open the Bow Sky Survey to find biosignatures, beacons, and Gaia DR4 dark-mass leads"
	breadcrumb_survey_button.theme_type_variation = "HUDFlat"
	breadcrumb_survey_button.focus_mode = Control.FOCUS_NONE
	breadcrumb_survey_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	breadcrumb_survey_button.add_theme_font_size_override("font_size", 10)
	breadcrumb_survey_button.pressed.connect(func() -> void: open_observation({}, "sky_survey"))
	voyage_breadcrumb_row.add_child(breadcrumb_survey_button)

	var sep1 := Label.new()
	sep1.text = "→"
	sep1.theme_type_variation = "HUDHint"
	sep1.add_theme_font_size_override("font_size", 10)
	voyage_breadcrumb_row.add_child(sep1)

	breadcrumb_plot_button.name = "BreadcrumbStepPlot"
	breadcrumb_plot_button.text = "2. Plot & Launch [M]"
	breadcrumb_plot_button.tooltip_text = "Step 2: Select a star or beacon on the 3D Star Chart, choose cruise speed, and launch"
	breadcrumb_plot_button.theme_type_variation = "HUDSelected"
	breadcrumb_plot_button.focus_mode = Control.FOCUS_NONE
	breadcrumb_plot_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	breadcrumb_plot_button.add_theme_font_size_override("font_size", 10)
	breadcrumb_plot_button.pressed.connect(func() -> void:
		if mode != "helm" and not guided_read_only:
			_on_enable_course_plotting())
	voyage_breadcrumb_row.add_child(breadcrumb_plot_button)

	var sep2 := Label.new()
	sep2.text = "→"
	sep2.theme_type_variation = "HUDHint"
	sep2.add_theme_font_size_override("font_size", 10)
	voyage_breadcrumb_row.add_child(sep2)

	breadcrumb_orbit_button.name = "BreadcrumbStepOrbit"
	breadcrumb_orbit_button.text = "3. Orbit & Contact [O]"
	breadcrumb_orbit_button.tooltip_text = "Step 3: After arriving at your destination star, press [O] to open Orbital Contact"
	breadcrumb_orbit_button.theme_type_variation = "HUDFlat"
	breadcrumb_orbit_button.focus_mode = Control.FOCUS_NONE
	breadcrumb_orbit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	breadcrumb_orbit_button.add_theme_font_size_override("font_size", 10)
	ConsoleIcons.bind_hover(breadcrumb_orbit_button, "Orbit & Contact", "O", breadcrumb_orbit_button.tooltip_text)
	voyage_breadcrumb_row.add_child(breadcrumb_orbit_button)


func _build_scale_zoom_controls(parent: VBoxContainer) -> void:
	scale_zoom_row.name = "ScaleZoomRow"
	scale_zoom_row.add_theme_constant_override("separation", 4)
	parent.add_child(scale_zoom_row)

	var scale_tip := "Measured Gaia 3D stars inside 326 ly · Milky Way thin-disc field beyond 326 ly"
	var specs := [
		[zoom_local_50_button, "ZoomLocal50Button", "Local 50 ly", 50.0, "Frame nearby 50 ly solar neighbourhood (measured Gaia & CNS5 catalogue)"],
		[zoom_gaia_326_button, "ZoomGaia326Button", "Gaia 326 ly", 380.0, "Frame full 100 pc (326 ly) measured Gaia 3D star sphere"],
		[zoom_disc_1500_button, "ZoomDisc1500Button", "Galactic 1,500 ly", 1500.0, "Frame 1,500–3,000 ly Milky Way thin-disc field and deep-sky survey beacons"],
	]
	for spec: Array in specs:
		var btn: Button = spec[0]
		btn.name = str(spec[1])
		btn.text = str(spec[2])
		btn.tooltip_text = str(spec[4])
		btn.theme_type_variation = "HUDButton"
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 11)
		var target_d: float = float(spec[3])
		btn.pressed.connect(func() -> void: zoom_to_scale(target_d))
		ConsoleIcons.bind_hover(btn, str(spec[2]), "", str(spec[4]))
		scale_zoom_row.add_child(btn)

	scale_indicator_label.name = "ScaleIndicatorLabel"
	# Zero digits in Label.text to preserve DisplayBinding.audit(inspector_panel); full scale detail in tooltip_text.
	scale_indicator_label.text = "Measured Gaia core · Milky Way thin-disc field beyond"
	scale_indicator_label.tooltip_text = scale_tip
	scale_indicator_label.theme_type_variation = "HUDHint"
	scale_indicator_label.clip_text = true
	scale_indicator_label.mouse_filter = Control.MOUSE_FILTER_STOP
	scale_indicator_label.add_theme_font_size_override("font_size", 10)
	ConsoleIcons.bind_hover(scale_indicator_label, "Star Chart Scale", "", scale_tip)
	parent.add_child(scale_indicator_label)


func zoom_to_scale(target_dist_ly: float) -> void:
	if survey_context:
		return
	var ship: Variant = ship_world_pos()
	pivot = Vector3.ZERO if target_dist_ly >= 300.0 else (ship as Vector3 if ship is Vector3 else Vector3.ZERO)
	dist = clampf(target_dist_ly, DIST_MIN, DIST_MAX)
	_update_camera()
	_overlay.queue_redraw()


func _update_scale_zoom_pills() -> void:
	if not is_instance_valid(zoom_local_50_button):
		return
	var tier := "local" if dist <= 140.0 else ("gaia" if dist <= 700.0 else "disc")
	zoom_local_50_button.theme_type_variation = "HUDSelected" if tier == "local" else "HUDButton"
	zoom_gaia_326_button.theme_type_variation = "HUDSelected" if tier == "gaia" else "HUDButton"
	zoom_disc_1500_button.theme_type_variation = "HUDSelected" if tier == "disc" else "HUDButton"


func _build_thin_disc_starfield() -> void:
	var sample := FarFieldMapLod.generate_thin_disc_sample(4800, 104729)
	var n := sample.size() / FarFieldMapLod.THIN_DISC_STRIDE
	thin_disc_star_count = n
	if n <= 0:
		return
	if _thin_disc_material == null:
		_thin_disc_material = ShaderMaterial.new()
		_thin_disc_material.shader = STAR_SHADER
	var quad := QuadMesh.new()
	quad.material = _thin_disc_material
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = n
	for i in n:
		var base := i * FarFieldMapLod.THIN_DISC_STRIDE
		var x := sample[base]
		var y := sample[base + 1]
		var z := sample[base + 2]
		var teff := sample[base + 3]
		var px := sample[base + 4]
		var alpha := sample[base + 5]
		var wp := Starfield.galactic_to_world(Vector3(x, y, z))
		var rgb := Blackbody.rgb_unit_luminance(teff)
		rgb /= maxf(rgb.x, maxf(rgb.y, rgb.z))
		var tinted := FarFieldMapLod.star_tint_for("syn1:0,0,0:0000000000", Color(rgb.x, rgb.y, rgb.z, alpha))
		mm.set_instance_transform(i, Transform3D(Basis(), wp))
		mm.set_instance_custom_data(i, Color(tinted.r * tinted.a, tinted.g * tinted.a, tinted.b * tinted.a, px))
	_thin_disc_points.multimesh = mm
	_thin_disc_points.extra_cull_margin = 16384.0


func _update_gaia_core_attenuation() -> void:
	if _points.multimesh == null or _cat_base_custom.is_empty():
		return
	var atten := FarFieldMapLod.gaia_core_attenuation(dist)
	var size_scale := FarFieldMapLod.gaia_core_size_scale(dist)
	var thin_stride := 1 if dist <= 550.0 else (4 if dist <= 950.0 else 10)
	var bucket := 0 if dist <= 320.0 else (int(round(atten * 20.0)) + thin_stride * 100)
	if bucket == _cat_atten_bucket:
		return
	_cat_atten_bucket = bucket
	var mm := _points.multimesh
	var n := mini(mm.instance_count, _cat_base_custom.size())
	if bucket == 0:
		for i in n:
			mm.set_instance_custom_data(i, _cat_base_custom[i])
		return
	for i in n:
		var c := _cat_base_custom[i]
		if i == selected_index or names.has(i):
			mm.set_instance_custom_data(i, Color(c.r * maxf(atten, 0.45), c.g * maxf(atten, 0.45), c.b * maxf(atten, 0.45), maxf(1.3, c.a * maxf(size_scale, 0.72))))
		elif thin_stride > 1 and (i % thin_stride) != 0:
			mm.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
		else:
			mm.set_instance_custom_data(i, Color(c.r * atten, c.g * atten, c.b * atten, maxf(0.85, c.a * size_scale)))


func set_engineering_expanded(expanded: bool) -> void:
	engineering_expanded = expanded
	engineering_drawer.visible = expanded
	engineering_toggle.text = "Physics & ISM Telemetry ▾" if expanded else "Physics & ISM Telemetry ▸"


func launch_or_review_journey() -> bool:
	if sim == null or guided_read_only or survey_context:
		return false
	if reason_card_sheet.visible:
		return plot_and_review_reason_candidate()
	if mode != "helm":
		enable_helm_plotting()
	if journey_state() != "planned":
		if selected_index >= 0:
			_pending = plan_intent(selected_index)
			tick()
		elif selected_reach_index >= 0 and reach_registry != null:
			_pending = plan_by_id_intent(selected_star_id, selected_reach_index)
			tick()
		elif not selected_custom_target.is_empty():
			_pending = _custom_target_plan_intent()
			if not _pending.is_empty():
				tick()
	return open_commit_dialog()


func _build_finder_ui(layer: CanvasLayer) -> void:
	finder_overlay.position = Vector2(14, 14)
	finder_overlay.visible = false
	finder_overlay.filter_changed.connect(func() -> void: _overlay.queue_redraw())
	finder_overlay.candidate_picked.connect(_on_finder_candidate_picked)
	layer.add_child(finder_overlay)
	var finder_hdr: Control = null
	if finder_overlay.get_child_count() > 0 and finder_overlay.get_child(0).get_child_count() > 0:
		finder_hdr = finder_overlay.get_child(0).get_child(0) as Control
	finder_window = MovableHudWindow.attach(finder_overlay, "Destination Finder", finder_hdr)
	reason_card_sheet.name = "ReasonCardSheet"
	reason_card_sheet.theme = StapledonTheme.theme()
	reason_card_sheet.theme_type_variation = "HUDCard"
	reason_card_sheet.visible = false
	layer.add_child(reason_card_sheet)
	var card_box := VBoxContainer.new()
	card_box.add_theme_constant_override("separation", 6)
	reason_card_sheet.add_child(card_box)
	var bar := HBoxContainer.new()
	_reason_title.name = "DestinationEvidence"
	_reason_title.theme_type_variation = "HUDCaption"
	_reason_title.clip_text = true
	_reason_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sentence(_reason_title, ["DESTINATION EVIDENCE"])
	bar.add_child(_reason_title)
	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.theme_type_variation = "HUDFlat"
	close_btn.pressed.connect(func() -> void:
		reason_card_sheet.visible = false
		if reason_window != null: reason_window.sync_host_closed())
	bar.add_child(close_btn)
	card_box.add_child(bar)
	reason_window = MovableHudWindow.attach(reason_card_sheet, "Reason Card", bar, {"minimize_insert_index": 1, "on_dragged": _fit_reason_sheet})
	_reason_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_reason_scroll.follow_focus = true
	_reason_scroll.mouse_force_pass_scroll_events = false
	card_box.add_child(_reason_scroll)
	_reason_scroll.add_child(reason_card)
	_lead_summary.record_context = true
	_lead_summary.compose([["lead.name", "text"], "  ·  ", ["lead.host", "text"], "\n", ["lead.channel", "text"]])
	_lead_summary.theme_type_variation = "HUDLabel"
	_lead_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lead_summary.visible = false
	card_box.add_child(_lead_summary)
	var decision_box := VBoxContainer.new()
	decision_box.name = "ReasonCourseDecisionBar"
	decision_box.add_theme_constant_override("separation", 6)
	decision_box.add_child(HSeparator.new())
	var prof_lbl := Label.new()
	prof_lbl.text = "COURSE BURN PROFILE"
	prof_lbl.theme_type_variation = "HUDCaption"
	prof_lbl.add_theme_font_size_override("font_size", 11)
	decision_box.add_child(prof_lbl)
	reason_profile_row.name = "ReasonBurnProfileRow"
	reason_profile_row.add_theme_constant_override("separation", 6)
	for spec: Dictionary in BURN_PROFILES:
		var bid := str(spec.id)
		var rb := Button.new()
		rb.name = "ReasonBurn_" + bid
		rb.text = str(spec.card_label)
		rb.tooltip_text = str(spec.tip)
		rb.theme_type_variation = "HUDSelected" if bid == "standard_cruise" else "HUDButton"
		rb.focus_mode = Control.FOCUS_NONE
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rb.add_theme_font_size_override("font_size", 12)
		rb.pressed.connect(apply_burn_profile.bind(bid))
		reason_profile_row.add_child(rb)
		reason_profile_buttons[bid] = rb
	decision_box.add_child(reason_profile_row)
	var action_row := HBoxContainer.new()
	action_row.name = "ReasonActionFooter"
	action_row.add_theme_constant_override("separation", 8)
	reason_plot_button.name = "ReasonPlotReviewButton"
	reason_plot_button.text = "Review Course  [Enter]  →"
	reason_plot_button.tooltip_text = "Check both clocks and the mass cost before deciding whether to depart."
	reason_plot_button.theme_type_variation = "HUDSelected"
	reason_plot_button.focus_mode = Control.FOCUS_NONE
	reason_plot_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reason_plot_button.pressed.connect(plot_and_review_reason_candidate)
	action_row.add_child(reason_plot_button)
	reason_browse_button.name = "ReasonKeepBrowsingButton"
	reason_browse_button.text = "Back to Chart"
	reason_browse_button.theme_type_variation = "HUDButton"
	reason_browse_button.focus_mode = Control.FOCUS_NONE
	reason_browse_button.pressed.connect(func() -> void: reason_card_sheet.visible = false)
	action_row.add_child(reason_browse_button)
	decision_box.add_child(action_row)
	reason_computing_label.name = "ReasonComputingLabel"
	reason_computing_label.theme_type_variation = "HUDAccent"
	reason_computing_label.add_theme_font_size_override("font_size", 13)
	reason_computing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reason_computing_label.visible = false
	decision_box.add_child(reason_computing_label)
	decision_box.move_child(reason_computing_label, action_row.get_index())
	card_box.add_child(decision_box)
	reason_card_sheet.visibility_changed.connect(func() -> void:
		if not reason_card_sheet.visible:
			_review_requested = {}
			return
		_fit_reason_sheet())
	reason_card_sheet.minimum_size_changed.connect(_fit_reason_sheet)
	_overlay.resized.connect(_fit_reason_sheet)
	discovery_spotlight.name = "DiscoverySpotlightBanner"
	discovery_spotlight.theme = StapledonTheme.theme()
	discovery_spotlight.theme_type_variation = "HUDCard"
	discovery_spotlight.position = Vector2(336, 14)
	discovery_spotlight.custom_minimum_size = Vector2(460, 0)
	discovery_spotlight.visible = false
	var spot_row := HBoxContainer.new()
	spot_row.add_theme_constant_override("separation", 10)
	discovery_spotlight.add_child(spot_row)
	discovery_spotlight_label.name = "DiscoverySpotlightLabel"
	discovery_spotlight_label.theme_type_variation = "HUDAccent"
	discovery_spotlight_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	discovery_spotlight_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	discovery_spotlight_label.custom_minimum_size.x = 290
	discovery_spotlight_label.add_theme_font_size_override("font_size", 12)
	discovery_spotlight_label.record_context = true
	discovery_spotlight_label.compose([["client.map.empty", "text"]]) # no discovery yet: no words
	discovery_spotlight_label.update_from({"client": {"map": {"empty": ""}}})
	spot_row.add_child(discovery_spotlight_label)
	discovery_spotlight_button.name = "DiscoverySpotlightPlotButton"
	discovery_spotlight_button.text = "Focus & Plot Course →"
	discovery_spotlight_button.theme_type_variation = "HUDSelected"
	discovery_spotlight_button.focus_mode = Control.FOCUS_NONE
	discovery_spotlight_button.pressed.connect(focus_spotlight_discovery)
	spot_row.add_child(discovery_spotlight_button)
	layer.add_child(discovery_spotlight)
	hindsight_card_sheet.name = "HindsightCardSheet"
	hindsight_card_sheet.theme = StapledonTheme.theme()
	hindsight_card_sheet.theme_type_variation = "HUDCard"
	hindsight_card_sheet.position = Vector2(24, 60)
	hindsight_card_sheet.visible = false
	layer.add_child(hindsight_card_sheet)
	var h_box := VBoxContainer.new()
	h_box.add_theme_constant_override("separation", 6)
	hindsight_card_sheet.add_child(h_box)
	var h_bar := HBoxContainer.new()
	var h_title := Label.new()
	h_title.text = "ARRIVAL HINDSIGHT"
	h_title.theme_type_variation = "HUDCaption"
	h_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_bar.add_child(h_title)
	var h_close := Button.new()
	h_close.text = "Close"
	h_close.theme_type_variation = "HUDFlat"
	h_close.pressed.connect(close_hindsight_card)
	h_bar.add_child(h_close)
	h_box.add_child(h_bar)
	h_box.add_child(hindsight_card)
	hindsight_window = MovableHudWindow.attach(hindsight_card_sheet, "Arrival Hindsight", h_bar, {"minimize_insert_index": 1})


func open_hindsight_card(report_data: Dictionary) -> void:
	_arrival_hindsight = report_data.duplicate(true)
	hindsight_card.refresh(_arrival_hindsight)
	hindsight_card_sheet.visible = true
	hindsight_button.visible = true


func close_hindsight_card() -> void:
	hindsight_card_sheet.visible = false
	if hindsight_window != null:
		hindsight_window.sync_host_closed()


func toggle_hindsight_card() -> void:
	if _arrival_hindsight.is_empty():
		hindsight_card_sheet.visible = false
		return
	hindsight_card.refresh(_arrival_hindsight)
	hindsight_card_sheet.visible = not hindsight_card_sheet.visible


func set_finder_visible(on: bool) -> void:
	finder_toggle.set_pressed_no_signal(on)
	finder_overlay.show_marks = on
	finder_overlay.show_reach_rings = on and finder_overlay._rings_toggle.button_pressed
	var has_data := not FinderOverlay.section_of(_last_view).is_empty()
	var should_show := on and has_data and not survey_context
	if not should_show and finder_window != null:
		finder_window.sync_host_closed()
	finder_overlay.visible = should_show and (finder_window == null or not finder_window.is_minimized)
	_overlay.queue_redraw()


## Size against the embedded chart viewport. The header, burn choices and
## review action stay on screen. Only the full resolution evidence scrolls.
func _fit_reason_sheet() -> void:
	if not reason_card_sheet.visible or not reason_card_sheet.is_inside_tree():
		return
	var available := reason_card_sheet.get_viewport_rect().size
	var room := (available - Vector2(24, 20)).max(Vector2.ZERO)
	var chrome := reason_card_sheet.get_combined_minimum_size()
	var height := chrome.y + (reason_card.custom_minimum_size.y if _reason_scroll.visible else 0.0)
	reason_card_sheet.size = room.min(Vector2(ReasonCard.MIN_SIZE.x + 48.0, height))
	var slack := (available - reason_card_sheet.size).max(Vector2.ZERO)
	reason_card_sheet.position = reason_card_sheet.position.clamp(Vector2.ZERO, slack) if reason_window.has_custom_position else (slack * 0.5).floor()


func _show_course_reason() -> void:
	_reason_scroll.scroll_horizontal = 0
	_reason_scroll.scroll_vertical = 0
	if reason_window.is_minimized:
		reason_window.restore()
	reason_card_sheet.show()
	_refresh_course_reason(_active_candidate_index())
	reason_window.raise_window()
	_fit_reason_sheet()
	_update_burn_profile_buttons()
	_sync_computing_indicator()


func _refresh_course_reason(idx: int) -> void:
	_reason_scroll.visible = idx >= 0
	_lead_summary.visible = idx < 0
	if idx < 0:
		_sentence(_reason_title, ["DESTINATION EVIDENCE"])
		return
	reason_card.refresh(_last_view, idx)
	var finding := "Planet candidate · No evidence of life or a transmitter"
	match FinderOverlay.classify_signal(reason_card.candidate()):
		"bio": finding = "Possible biosignature"
		"techno": finding = "Possible technology"
		"dormant_bh": finding = "Dark mass candidate"
	var section := "finder" if _last_view.has("finder") else "evidence"
	_sentence(_reason_title, [["%s.candidates.%d.name" % [section, idx], "text"], "  ·  ", finding])


func toggle_reason_card() -> void:
	var idx := _active_candidate_index()
	if reason_card_sheet.visible or (idx < 0 and _course_lead.is_empty()):
		reason_card_sheet.visible = false
		return
	_show_course_reason()


func _candidate_index_for_host(host_id: String, world_id := "") -> int:
	if host_id == "":
		return -1
	var cands: Array = FinderOverlay.section_of(_last_view).get("candidates", [])
	var sole := -1
	for i in cands.size():
		var c: Variant = cands[i]
		if not c is Dictionary or str(c.get("host", c.get("id", ""))) != host_id:
			continue
		if not world_id.is_empty():
			if str(c.get("id", "")) == world_id: return i
		elif sole == -1:
			sole = i
		else:
			return -1 # A star alone cannot identify one of several planets.
	return sole


func _active_candidate_index() -> int:
	if not _course_lead.is_empty():
		return _candidate_index_for_host(_course_lead.host, _course_lead.world) if _course_lead.local else -1
	var target_host := selected_star_id
	if target_host.is_empty() and sim != null:
		var t: Variant = field_value(sim.world, "journey.plan.target")
		if t is Dictionary:
			target_host = str(t.get("id", ""))
	return _candidate_index_for_host(target_host)


func _candidate_world_pos(c: Dictionary) -> Variant:
	var hid := str(c.get("host", c.get("star_id", c.get("id", ""))))
	var idx := index_of(hid)
	if idx >= 0:
		return world_pos(idx)
	if reach_registry != null:
		var ridx := reach_registry.index_of_id(hid)
		if ridx >= 0:
			return reach_registry.world_position(ridx)
	var p := TelescopePanel.survey_position(c)
	if not p.is_empty():
		return Starfield.galactic_to_world(Vector3(p[0], p[1], p[2]))
	return null


func _on_finder_candidate_picked(_cand_idx: int, c: Dictionary) -> void:
	var ref := c.duplicate(false)
	ref["star_id"] = str(c.get("host", c.get("star_id", c.get("id", ""))))
	ref["world_id"] = str(c.get("world_id", "" if c.get("survey_synced", false) else c.get("id", "")))
	_focus_course_lead(ref)


func _forget_course_lead() -> void:
	if _course_lead.is_empty(): return
	_course_lead = {}
	reason_card_sheet.hide()
	reason_window.sync_host_closed()


func _focus_course_lead(ref: Dictionary) -> bool:
	var host := str(ref.get("star_id", ""))
	var body := str(ref.get("world_id", ""))
	var local := not body.is_empty() and _candidate_index_for_host(host, body) >= 0
	var located := false
	if not guided_read_only and journey_state() != "committed" and _queue.is_empty():
		_pending = {}
		_review_requested = {}
		located = select_sky_lead(ref)
	_course_lead = {"host": host, "world": body, "located": located, "local": local}
	if located:
		var point: Variant = _candidate_world_pos(ref)
		if point is Vector3:
			var ship: Variant = ship_world_pos()
			_frame_points(PackedVector3Array([ship if ship != null else Vector3.ZERO, point as Vector3]))
	_lead_summary.update_from({"lead":{
		"name": ref.get("label", ref.get("name", host)),
		"host": host,
		"channel": ref.get("channel", "Survey lead"),
	}})
	_show_course_reason()
	_overlay.queue_redraw()
	return located


func burn_profile_phi(kind: String) -> float:
	if phi_default <= 0.0 and phi_max <= 0.0:
		return 0.0
	for spec: Dictionary in BURN_PROFILES:
		if str(spec.id) == kind:
			return clampf(phi_default * float(spec.factor), phi_min, phi_max)
	return clampf(phi_default, phi_min, phi_max)


func apply_burn_profile(kind: String) -> bool:
	var target_phi := burn_profile_phi(kind)
	if target_phi <= 0.0 and phi_max <= 0.0:
		return false
	set_cruise_phi(target_phi)
	_update_burn_profile_buttons()
	_sync_computing_indicator()
	if reason_card_sheet.visible:
		var cand_idx := _active_candidate_index()
		if cand_idx >= 0:
			reason_card.refresh(_last_view, cand_idx)
	return true


func _update_burn_profile_buttons() -> void:
	var best_id := "standard_cruise"
	var best_diff := INF
	for spec: Dictionary in BURN_PROFILES:
		var bid := str(spec.id)
		var d := absf(cruise_phi - burn_profile_phi(bid))
		if d < best_diff:
			best_diff = d
			best_id = bid
	var locked := guided_read_only or survey_context or journey_state() == "committed"
	for bid: String in burn_profile_buttons:
		var pb: Button = burn_profile_buttons[bid]
		pb.theme_type_variation = "HUDSelected" if bid == best_id else "HUDButton"
		pb.disabled = locked
	for bid: String in reason_profile_buttons:
		var rb: Button = reason_profile_buttons[bid]
		rb.theme_type_variation = "HUDSelected" if bid == best_id else "HUDButton"
		rb.disabled = locked or (not _course_lead.is_empty() and not _course_lead.located)


func _on_enable_course_plotting() -> bool:
	return enable_helm_plotting()


func enable_helm_plotting(carry_selection := true) -> bool:
	if guided_read_only:
		return false
	set_mode("helm", carry_selection)
	if is_inside_tree():
		var win := get_window()
		if win != null and win != get_tree().root:
			win.title = "Navigation · Course Plotting · M / Esc close"
	enable_course_plotting_requested.emit()
	if sim != null and not _pending.is_empty():
		tick()
	return mode == "helm"


func _custom_target_plan_intent() -> Dictionary:
	if selected_custom_target.is_empty():
		return {}
	var sid := str(selected_custom_target.get("star_id", selected_custom_target.get("id", "")))
	if sid.is_empty():
		return {}
	var p := TelescopePanel.survey_position(selected_custom_target)
	if p.is_empty(): return {}
	return {
		"k": "plan",
		"target": {"index": 0, "id": sid, "pos": {"x": p[0], "y": p[1], "z": p[2]}},
		"cruise_phi": cruise_phi,
	}


func select_sky_lead(ref: Dictionary, auto_tick_now := false) -> bool:
	if survey_context or (observation_panel != null and observation_panel.visible):
		return false
	var sid := str(ref.get("star_id", ref.get("host", ref.get("id", ""))))
	if sid.is_empty():
		return false
	var lbl := str(ref.get("label", ref.get("name", "")))
	var idx := index_of(sid)
	if idx >= 0:
		if not select(idx):
			return false
		if auto_tick_now and sim != null and not _pending.is_empty():
			tick()
		return true
	if reach_registry != null:
		var ridx := reach_registry.index_of_id(sid)
		if ridx >= 0:
			if not select_reach_star(ridx):
				return false
			if auto_tick_now and sim != null and not _pending.is_empty():
				tick()
			return true
	var p := TelescopePanel.survey_position(ref)
	if p.is_empty():
		return false
	_forget_course_lead()
	if not lbl.is_empty():
		_names_by_id[sid] = lbl
	var dist_ly := float(ref.get("distance_ly", sqrt(p[0] * p[0] + p[1] * p[1] + p[2] * p[2])))
	selected_index = -1
	selected_reach_index = -1
	selected_star_id = sid
	home_highlight = false
	selected_body = ""
	var norm := ref.duplicate(true)
	norm["id"] = sid
	norm["star_id"] = sid
	if lbl.is_empty():
		norm["label"] = sid
	else:
		norm["label"] = lbl
	norm["pos"] = p
	norm["distance_ly"] = dist_ly
	selected_custom_target = norm
	observation_selection = norm.duplicate(true)
	if planning():
		_pending = _custom_target_plan_intent()
	_sync_computing_indicator()
	_refresh_observation_actions()
	target_selected.emit(sid)
	if auto_tick_now and sim != null and not _pending.is_empty():
		tick()
	_overlay.queue_redraw()
	return true


func plot_and_review_reason_candidate() -> bool:
	if not _course_blocker().is_empty():
		_sync_reason_status()
		return false
	if mode != "helm":
		if not enable_helm_plotting(): return false
	var cand_idx := _active_candidate_index()
	var cands: Array = FinderOverlay.section_of(_last_view).get("candidates", [])
	var hid := str(_course_lead.get("host", ""))
	if cand_idx >= 0 and cand_idx < cands.size() and cands[cand_idx] is Dictionary:
		var c: Dictionary = cands[cand_idx]
		hid = str(c.get("host", c.get("id", "")))
	if _pending.is_empty() and (journey_state() != "planned" or _plot_rejected or (not hid.is_empty() and field_value(sim.world, "journey.plan.target.id") != hid)):
		if selected_index >= 0:
			_pending = plan_intent(selected_index)
		elif selected_reach_index >= 0 and reach_registry != null:
			_pending = plan_by_id_intent(selected_star_id, selected_reach_index)
		elif not selected_custom_target.is_empty():
			_pending = _custom_target_plan_intent()
	if not _pending.is_empty():
		if not hid.is_empty() and _pending.target.id != hid:return false
		# A skipped boundary leaves the request attached to this plot. Changing
		# the selection or closing the sheet cancels the automatic review.
		_review_requested = _pending
		var ok := tick()
		_sync_reason_status()
		return ok and dialog.visible
	if not hid.is_empty() and field_value(sim.world, "journey.plan.target.id") != hid:return false
	if not open_commit_dialog():return false
	reason_card_sheet.visible = false
	_sync_computing_indicator()
	return true


func focus_spotlight_discovery() -> bool:
	var cands: Array = FinderOverlay.section_of(_last_view).get("candidates", [])
	if _spotlight_candidate_index < 0 or _spotlight_candidate_index >= cands.size():
		return false
	var c: Variant = cands[_spotlight_candidate_index]
	if not (c is Dictionary):
		return false
	if mode != "helm" and not guided_read_only:
		enable_helm_plotting(false)
	_on_finder_candidate_picked(_spotlight_candidate_index, c as Dictionary)
	if sim != null and not _pending.is_empty():
		tick()
	return true


func focus_sky_detection(reference: Dictionary, auto_plot := true) -> bool:
	var sid := str(reference.get("star_id", reference.get("host", reference.get("id", ""))))
	if sid.is_empty():
		return false
	set_survey_context(false)
	if auto_plot and not guided_read_only and journey_state() != "committed":
		if mode != "helm":
			enable_helm_plotting(false)
		var lead := reference.duplicate(true)
		lead["star_id"] = sid
		var located := _focus_course_lead(lead)
		observation_selection = lead
		if located and sim != null and not _pending.is_empty(): tick()
		return located
	observation_selection = reference.duplicate(true)
	var idx := index_of(sid)
	if idx >= 0:
		frame_star(idx)
		_refresh_observation_actions()
		_overlay.queue_redraw()
		return true
	if reach_registry != null:
		var ridx := reach_registry.index_of_id(sid)
		if ridx >= 0:
			frame_reach_star(ridx)
			_refresh_observation_actions()
			_overlay.queue_redraw()
			return true
	var p: Variant = reference.get("pos", [])
	var target_w: Variant = null
	if p is Array and (p as Array).size() >= 3:
		target_w = Starfield.galactic_to_world(Vector3(float(p[0]), float(p[1]), float(p[2])))
	elif p is Dictionary and (p as Dictionary).has("x"):
		target_w = _map_position(p as Dictionary)
	if target_w is Vector3:
		var ship: Variant = ship_world_pos()
		_frame_points(PackedVector3Array([ship if ship != null else Vector3.ZERO, target_w as Vector3]))
		_refresh_observation_actions()
		_overlay.queue_redraw()
		return true
	return false


func _course_blocker() -> String:
	if guided_read_only: return "Course changes are unavailable during a guided voyage."
	if sim == null: return "Open the helm in a voyage to plot this course."
	if journey_state() == "committed": return "Wait for braking to finish before plotting another course."
	if survey_context: return "Return to the star chart to plot this course."
	if not _queue.is_empty(): return "Waiting for the previous order."
	if not _course_lead.is_empty():
		if not _course_lead.located:
			return "No coordinates for this star in the current chart. Choose another destination."
		if selected_star_id != _course_lead.host or (not _pending.is_empty() and _pending.get("target", {}).get("id") != _course_lead.host):
			return "The selected course has changed. Choose the destination again."
	return ""


func _sync_reason_status() -> void:
	var message := _course_blocker()
	reason_plot_button.disabled = not message.is_empty()
	if not reason_card_sheet.visible: return
	if message.is_empty():
		if not _pending.is_empty():
			message = "Calculating course…"
			if is_same(_review_requested, _pending):
				message = "Calculating course… Review will open when the route is ready."
				reason_plot_button.disabled = true
		elif _plot_rejected:
			message = _refusal_note.trim_prefix("refused: ") if not _refusal_note.is_empty() else "The course could not be calculated. Try again."
		elif _course_lead.get("local", false) and _active_candidate_index() < 0:
			message = "The observation is no longer visible. You can still review the route to its star."
	reason_computing_label.text = message
	reason_computing_label.visible = not message.is_empty()


func _sync_computing_indicator() -> void:
	var busy := not _pending.is_empty() and planning()
	commit_button.disabled = not _ready_to_commit()
	if dialog.visible and (commit_button.disabled or dialog_plan_id != int(sim.world.journey.plan_id)):
		close_commit_dialog()
	computing_banner.visible = busy
	_sync_reason_status()
	if busy:
		var dots := int(floor(_computing_anim * 4.0)) % 3
		var msg := "Computing relativistic trajectory & arrival belief" + ("." if dots == 0 else (".." if dots == 1 else "…"))
		computing_label.text = msg


func _refresh_discovery_spotlight() -> void:
	if survey_context:
		discovery_spotlight.visible = false
		_spotlight_candidate_index = -1
		return
	var best := FinderOverlay.spotlight_candidate(_last_view, 5.0)
	if best.is_empty():
		discovery_spotlight.visible = false
		_spotlight_candidate_index = -1
		return
	_spotlight_candidate_index = int(best.index)
	var c: Dictionary = best.candidate
	var cls := str(best.signal_class)
	var snr := float(best.snr)
	var cname := str(c.get("name", c.get("host", c.get("id", "Unknown"))))
	var dist_ly := float(c.get("distance_ly", 0.0))
	var sure := str(c.get("belief", {}).get("sure", "")) if c.get("belief") is Dictionary else ""
	var host_cls := str(c.get("host_class", "")).to_lower()
	var caution := " · caution: red-dwarf abiotic O2 ambiguity" if (cls == "bio" and (sure == "hint" or host_cls.contains("red") or host_cls.contains("m"))) else ""
	var lead := "★ BIOSIGNATURE EVIDENCE DETECTED — Potential Living Atmosphere at " if cls == "bio" \
		else "◉ DARK MASS DETECTED — " if cls == "dormant_bh" else "◈ POSSIBLE TECHNOLOGY — "
	# D-181: the name, distance and SNR are view fields; the words (and the O2 in the caution) are copy.
	discovery_spotlight_label.compose([lead, ["client.map.spotlight.name", "text"], " (", ["client.map.spotlight.distance_ly", "%.1f"],
		" ly · SNR ", ["client.map.spotlight.snr", "%.1f"], ")" + caution])
	discovery_spotlight_label.update_from({"client": {"map": {"spotlight": {"name": cname, "distance_ly": dist_ly, "snr": snr}}}})
	discovery_spotlight.visible = true


## Catalogue as parsed dictionaries; positions stay float64 for the sim. The
## point cloud is drawn from float32 copies (drawing only).
func load_catalogue(path: String) -> void:
	_build()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_catalogue_coverage = {}
	for key in ["count", "radius_pc"]:
		if data.has(key): _catalogue_coverage[key] = data[key]
	_refresh_view()
	_update_coverage()
	_coverage.tooltip_text=preload("res://ui/catalogue_coverage.gd").details(data)
	catalogue = data["stars"]
	index_by_id.clear()
	for i in catalogue.size():
		index_by_id[String(catalogue[i]["id"])] = i
	var quad := QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = STAR_SHADER
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = catalogue.size()
	_cat_world_pos.resize(catalogue.size())
	_cat_base_custom.resize(catalogue.size())
	for i in catalogue.size():
		var s: Dictionary = catalogue[i]
		var wp := world_pos(i)
		_cat_world_pos[i] = wp
		var rgb := Blackbody.rgb_unit_luminance(point_teff(s))
		rgb /= maxf(rgb.x, maxf(rgb.y, rgb.z))
		var px := clampf(5.5 - 0.3 * float(s["vmag"]), 1.3, 6.0) # V 99 (no photometry): the smallest point
		var glow := clampf(0.95 - 0.04 * float(s["vmag"]), 0.3, 0.95)
		var cdata := Color(rgb.x * glow, rgb.y * glow, rgb.z * glow, px)
		_cat_base_custom[i] = cdata
		mm.set_instance_transform(i, Transform3D(Basis(), wp))
		mm.set_instance_custom_data(i, cdata)
	_points.multimesh = mm
	_points.extra_cull_margin = 16384.0
	_cat_atten_bucket = -1
	_update_gaia_core_attenuation()


## R3-REACH RE1d4: load the 100 pc (326 ly) columnar binary star registry and build
## leaf-grouped MultiMesh LOD points (float64 truth positions kept for planning).
func load_reach_registry(dir := "res://data/starmap") -> bool:
	_build()
	var reg := ReachRegistry.load_default(dir)
	if reg == null:
		reach_registry = null
		return false
	reach_registry = reg
	_reach_lod_key = ""
	if _reach_material == null:
		_reach_material = ShaderMaterial.new()
		_reach_material.shader = STAR_SHADER
	_rebuild_reach_lod(true)
	_overlay.queue_redraw()
	return true


## Horizontal view width in light-years at the current camera distance (drives MapLod).
func view_width_ly() -> float:
	var vp_rect := camera.get_viewport().get_visible_rect().size if camera.get_viewport() != null else Vector2.ZERO
	var sz := vp_rect if vp_rect.y > 1.0 else (_overlay.size if _overlay.size.y > 1.0 else Vector2(1280.0, 720.0))
	var aspect := sz.x / maxf(sz.y, 1.0)
	return 2.0 * dist * tan(deg_to_rad(camera.fov) * 0.5) * aspect


func lod_rules() -> Dictionary:
	return MapLod.rules_for_width(view_width_ly())


func _marked_host_set() -> Dictionary:
	var out := {}
	for c: Variant in FinderOverlay.section_of(_last_view).get("candidates", []):
		if c is Dictionary:
			var hid := str(c.get("host", ""))
			if not hid.is_empty():
				out[hid] = true
	return out


func _clear_reach_meshes() -> void:
	for mi in _reach_parent_meshes:
		if is_instance_valid(mi):
			_reach_points_root.remove_child(mi)
			mi.queue_free()
	_reach_parent_meshes.clear()


## Rebuild leaf-grouped 300k-star MultiMesh points from ReachRegistry using MapLod rules.
## Groups stars by 40 ly leaf cells within 160 ly parent buckets; marks are NEVER culled.
func _rebuild_reach_lod(force := false) -> void:
	if reach_registry == null or reach_registry.count == 0:
		return
	var rules := lod_rules()
	var band := str(rules.get("band", "regional"))
	var vcut := float(rules.get("vmag_limit", 12.0))
	var vbucket := snappedf(vcut, 0.5)
	var pivot_gal := Starfield.world_to_galactic(pivot)
	var pleaf := reach_registry.leaf_of_galactic(pivot_gal.x, pivot_gal.y, pivot_gal.z)
	var far_stride := FarFieldMapLod.gaia_far_stride(dist)
	var core_atten := FarFieldMapLod.gaia_core_attenuation(dist)
	var core_size := FarFieldMapLod.gaia_core_size_scale(dist)
	var atten_bucket := 0 if dist <= 320.0 else int(round(core_atten * 10.0))
	var key := ("%s:%.1f:%d,%d,%d" % [band, vbucket, pleaf.x, pleaf.y, pleaf.z] if band == "local" else "%s:%.1f" % [band, vbucket]) + ":%d:%d" % [far_stride, atten_bucket]
	if not force and key == _reach_lod_key:
		return
	_reach_lod_key = key
	_clear_reach_meshes()

	var reg := reach_registry
	var marked_hosts := _marked_host_set()
	var marked_rows := {}
	for hid: String in marked_hosts:
		var ridx := reg.index_of_id(hid)
		if ridx >= 0:
			marked_rows[ridx] = true
	if selected_reach_index >= 0 and selected_reach_index < reg.count:
		marked_rows[selected_reach_index] = true

	var phot := reg.phot_f32
	var w_pos := reg.pos_world_f32
	var lf_starts := reg.leaf_starts
	var lf_counts := reg.leaf_counts
	var lf_min_v := reg.leaf_min_vmag
	var lf_coords := reg.leaf_coords
	var p_lists := reg.parent_leaf_lists
	var p_min_v := reg.parent_min_vmag
	var show_bin_tint := bool(rules.get("show_probable_binary_badge", false))
	var local_mode := band == "local"
	var quad := QuadMesh.new()
	quad.material = _reach_material

	reach_drawn_count = 0
	reach_leaves_active = 0
	var max_total := 60000 if local_mode else (2400 if dist > 1600.0 else (4500 if dist > 900.0 else (12000 if dist > 450.0 else 45000)))
	var stride := 1
	if not local_mode and vcut > 13.0:
		stride = 2
	if not local_mode and far_stride > stride:
		stride = far_stride

	for pi in p_lists.size():
		if reach_drawn_count >= max_total:
			break
		if not local_mode and p_min_v[pi] > vcut and marked_rows.is_empty():
			continue
		var leaves_arr: PackedInt32Array = p_lists[pi]
		var picked := PackedInt32Array()
		for li in leaves_arr:
			if local_mode:
				var lc := lf_coords[li]
				if absi(lc.x - pleaf.x) > 2 or absi(lc.y - pleaf.y) > 2 or absi(lc.z - pleaf.z) > 2:
					continue
			elif lf_min_v[li] > vcut and marked_rows.is_empty():
				continue
			var st := lf_starts[li]
			var en := st + lf_counts[li]
			var leaf_had := false
			for i in range(st, en):
				var has_mark := marked_rows.has(i)
				if not has_mark:
					if stride > 1 and (i % stride) != 0:
						continue
					var vm := phot[3 * i]
					if vm >= 99.0 or (not local_mode and vm > vcut):
						continue
				picked.append(i)
				leaf_had = true
				if picked.size() + reach_drawn_count >= max_total:
					break
			if leaf_had:
				reach_leaves_active += 1
			if picked.size() + reach_drawn_count >= max_total:
				break
		if picked.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = quad
		mm.instance_count = picked.size()
		for k in picked.size():
			var idx := picked[k]
			var vm := phot[3 * idx]
			var tf := phot[3 * idx + 1]
			var fl := int(phot[3 * idx + 2])
			var rgb := Blackbody.rgb_unit_luminance(tf if tf > 0.0 else 4000.0)
			rgb /= maxf(rgb.x, maxf(rgb.y, rgb.z))
			var is_pbin := (fl & ReachRegistry.FLAG_DESTINATION) != 0 and (fl & ReachRegistry.FLAG_RUWE_FAIL) != 0
			if show_bin_tint and is_pbin:
				rgb = rgb.lerp(Vector3(0.96, 0.72, 0.30), 0.45)
			var px := clampf(4.8 - 0.24 * vm, 1.1, 4.6)
			var glow := clampf(0.88 - 0.045 * vm, 0.22, 0.88)
			if not marked_rows.has(idx) and dist > 320.0:
				glow *= core_atten
				px = maxf(0.85, px * core_size)
			mm.set_instance_transform(k, Transform3D(Basis(), w_pos[idx]))
			mm.set_instance_custom_data(k, Color(rgb.x * glow, rgb.y * glow, rgb.z * glow, px))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.extra_cull_margin = 16384.0
		_reach_points_root.add_child(mi)
		_reach_parent_meshes.append(mi)
		reach_drawn_count += picked.size()


## Search stars across both the 25 pc named catalogue and the 326 ly reach registry.
func search_stars(query: String, max_results := 16) -> Array:
	return MapLod.search(reach_registry, _names_by_id, query, max_results)


## Point colour (drawing only): the catalogue teff, or a neutral 4,000 K for a
## row without photometry (teff 0, flags bit 2).
static func point_teff(s: Dictionary) -> float:
	var t := float(s.get("teff", 0.0))
	return t if t > 0.0 else 4000.0


## The index of catalogue id `id`, or -1.
func index_of(id: String) -> int:
	return index_by_id.get(id, -1)


## Common names (D-17): rows keyed by catalogue id (M1.7); a row whose id is
## not in the catalogue, or names an id twice, is ignored and counted.
## Returns the number of names loaded.
func load_names(path: String) -> int:
	names.clear()
	_names_by_id.clear()
	name_mismatches = 0
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		return 0
	for r: Dictionary in data.get("names", []):
		var sid := String(r.get("id", ""))
		var nm := String(r.get("name", ""))
		if not sid.is_empty() and not nm.is_empty() and not _names_by_id.has(sid):
			_names_by_id[sid] = nm
		var i := index_of(sid)
		if i >= 0 and not names.has(i):
			names[i] = nm
		else:
			name_mismatches += 1
	_overlay.queue_redraw()
	return names.size()


## The common name if the table has one, else the catalogue id.
func display_name(i: int) -> String:
	if i < 0 or i >= catalogue.size():
		return ""
	return names.get(i, String(catalogue[i]["id"]))


## Slider range and default straight from the sim's `params` echo (first full
## state): the planner's own accepted bounds, so Godot does no rapidity maths
## (tests/test_galaxy_map.gd probes one ulp past each end).
func attach(bridge: SimBridge) -> void:
	_build()
	sim = bridge
	observation_panel.update_world(sim.world)
	_bind_observation_pack()
	var params: Dictionary = sim.world["params"]
	phi_min = params["cruise_phi_min"]
	phi_max = params["cruise_phi_max"]
	phi_default = params["cruise_phi_default"]
	slider.min_value = phi_min
	slider.max_value = phi_max
	set_cruise_phi(phi_default)
	refresh()

func _bind_observation_pack() -> void:
	var actual: Dictionary = observation_index.pin()
	var stored: Variant = sim.get_meta("observation_pack", {})
	if stored is Dictionary and stored.is_empty():
		stored = actual.duplicate(true)
		sim.set_meta("observation_pack", stored.duplicate(true))
	observation_metadata = stored.duplicate(true) if stored is Dictionary else {"invalid":true}
	observation_pack_available = not actual.is_empty() and actual == observation_metadata
	survey_button.disabled = not observation_pack_available
	if not observation_pack_available: survey_button.tooltip_text = "Survey archive differs from this session's pinned data"
	# Host metadata stays outside NDJSON and is retained beside a recorded session.
	if not sim.record_path.is_empty():
		var file := FileAccess.open(sim.record_path + ".observations.json", FileAccess.WRITE)
		if file != null: file.store_string(JSON.stringify({"format_version":1,"observation_pack":observation_metadata},"  ")+"\n")


func world_pos(i: int) -> Vector3:
	var s: Dictionary = catalogue[i]
	return Starfield.galactic_to_world(Vector3(s["x"], s["y"], s["z"]))


func plan_intent(i: int) -> Dictionary:
	var s: Dictionary = catalogue[i]
	var intent := {"k": "plan", "target": {"index": i, "id": s["id"], "pos": {"x": s["x"], "y": s["y"], "z": s["z"]}}, "cruise_phi": cruise_phi}
	# D-58: the catalogue row, from which the sim infers a radius for a star without a
	# measured one (free navigation, stop_rule 54); rows without photometry send none.
	if float(s.get("vmag", 99.0)) < 99.0 and float(s.get("teff", 0.0)) > 0.0:
		intent["star"] = {"name": display_name(i), "v": float(s["vmag"]), "teff": float(s["teff"])}
	return intent


func plan_by_id_intent(star_id: String, reach_idx := -1) -> Dictionary:
	var minor := int(sim.hello_reply.get("proto", {}).get("minor", 0)) if sim != null else 0
	if minor >= SimBridge.REACH_MINOR:
		return SimBridge.star_plan_by_id(star_id, cruise_phi)
	if reach_registry != null:
		var ridx := reach_idx if reach_idx >= 0 else reach_registry.index_of_id(star_id)
		if ridx >= 0:
			var p := reach_registry.truth_position_ly(ridx)
			var intent := {"k": "plan", "target": {"index": 0, "id": star_id, "pos": {"x": p[0], "y": p[1], "z": p[2]}}, "cruise_phi": cruise_phi}
			if reach_registry.vmag(ridx) < 99.0 and reach_registry.teff(ridx) > 0.0:
				intent["star"] = {"name": str(_names_by_id.get(star_id, star_id)), "v": reach_registry.vmag(ridx), "teff": reach_registry.teff(ridx)}
			return intent
	return SimBridge.star_plan_by_id(star_id, cruise_phi)


## Select a 100 pc (326 ly) reach star by row index in reach_registry and plan by id.
func select_reach_star(row_idx: int) -> bool:
	if survey_context or (observation_panel != null and observation_panel.visible):
		return false
	if reach_registry == null or row_idx < 0 or row_idx >= reach_registry.count:
		return false
	_forget_course_lead()
	selected_index = -1
	selected_reach_index = row_idx
	selected_star_id = reach_registry.id_of(row_idx)
	selected_custom_target = {}
	home_highlight = false
	selected_body = ""
	if planning():
		_pending = plan_by_id_intent(selected_star_id, row_idx)
	_sync_computing_indicator()
	observation_selection = {"kind": "catalogue", "id": selected_star_id}
	_refresh_observation_actions()
	target_selected.emit(selected_star_id)
	_overlay.queue_redraw()
	return true


## Select any star by catalogue id (25 pc stars.json first, then 100 pc reach_registry).
func select_by_id(star_id: String) -> bool:
	var idx := index_of(star_id)
	if idx >= 0:
		return select(idx)
	if reach_registry != null:
		var ridx := reach_registry.index_of_id(star_id)
		if ridx >= 0:
			return select_reach_star(ridx)
	return false


func frame_reach_star(row_idx: int) -> void:
	if reach_registry == null or row_idx < 0 or row_idx >= reach_registry.count:
		return
	var ship = ship_world_pos()
	_frame_points(PackedVector3Array([ship if ship != null else Vector3.ZERO, reach_registry.world_position(row_idx)]))


## The player picked star i: plan it on the next tick and tell listeners.
func select(i: int) -> bool:
	if not preselect(i):
		return false
	observation_selection = {"kind": "catalogue", "id": str(catalogue[i].id)}
	_refresh_observation_actions()
	target_selected.emit(catalogue[i]["id"])
	return true


## Select star i without emitting target_selected (a caller opening the map
## on a known star, M4).
func preselect(i: int) -> bool:
	if survey_context or (observation_panel != null and observation_panel.visible): return false
	if i < 0 or i >= catalogue.size():
		return false
	_forget_course_lead()
	selected_index = i
	selected_reach_index = -1
	selected_star_id = str(catalogue[i]["id"])
	selected_custom_target = {}
	home_highlight = false;selected_body = ""
	if planning():_pending = plan_intent(i)
	_sync_computing_indicator()
	_overlay.queue_redraw()
	return true


## Information-only focus: preserve the route, queued intents and navigation selection.
## In particular this must never call preselect(), which can queue a plan.
func focus_object(reference: Dictionary, frame := false) -> bool:
	if not ObjectReference.valid(reference): return false
	var index := -1
	match reference.kind:
		"catalogue":
			index = index_of(reference.id)
			if index < 0: return false
		"survey":
			if not observation_pack_available: return false
			if observation_index.resolve(reference.id).is_empty(): return false
		"body":
			var snapshot: Dictionary = observer_world if not observer_world.is_empty() else (sim.world if sim != null else {})
			var bodies: Array = snapshot.get("system", {}).get("bodies", [])
			if bodies.filter(func(body): return body.get("id") == reference.id).size() != 1: return false
	observation_selection = reference.duplicate(true)
	if frame and index >= 0:
		set_survey_context(false)
		frame_star(index)
	elif frame and reference.kind == "survey":
		set_survey_context(true)
		survey_layer.selected_id = observation_index.resolve(reference.id)
		_frame_survey(str(observation_index.object(reference.id).get("plate_id", "")))
	_refresh_observation_actions()
	_overlay.queue_redraw()
	return true

func inspection_index() -> int:
	return index_of(str(observation_selection.get("id", ""))) if observation_selection.get("kind") == "catalogue" else -1

func _refresh_observation_actions() -> void:
	var inspected := inspection_index()
	plot_inspection_button.visible = mode == "helm" and not survey_context and inspected >= 0 and (inspected != selected_index or home_highlight or not selected_body.is_empty())
	plot_inspection_button.disabled = sim == null or not planning() or journey_state() == "committed"

func plot_inspected_star() -> bool:
	if sim == null or not planning() or journey_state() == "committed": return false
	var inspected := inspection_index()
	return select(inspected) if inspected >= 0 else false


func observation_reference() -> Dictionary:
	if not observation_selection.is_empty(): return observation_selection.duplicate(true)
	if not selected_body.is_empty(): return {"kind": "body", "id": selected_body}
	if selected_index >= 0 and selected_index < catalogue.size(): return {"kind": "catalogue", "id": str(catalogue[selected_index].id)}
	return {}


func set_observer_context(snapshot: Dictionary, system_view = null) -> void:
	observer_world = snapshot
	observer_system_view = system_view
	if observation_panel != null: observation_panel.update_world(snapshot, system_view)


func open_observation(reference: Dictionary = {}, preferred := "", field_id := "") -> bool:
	if observation_panel == null: return false
	var field: String = field_id
	if field.is_empty() and reference.is_empty() and survey_context and survey_layer.selected_id.is_empty(): field = survey_layer.active_plate
	if not field.is_empty() and observation_index.plate(field).is_empty(): return false
	var chosen: Dictionary = reference if not reference.is_empty() else ({} if not field.is_empty() else observation_reference())
	if not chosen.is_empty() and not ObjectReference.valid(chosen): return false
	if not chosen.is_empty() and not focus_object(chosen):
		# An unavailable card must not leave another object's inspection marker behind.
		observation_selection.clear()
		_refresh_observation_actions()
		_overlay.queue_redraw()
	close_commit_dialog() # Cancel only the armed UI gesture, never the route or sim intent.
	observation_panel.configure(observation_index, observation_star_info, observer_world if not observer_world.is_empty() else (sim.world if sim != null else {}), observer_system_view, observation_metadata)
	var opened: bool = observation_panel.open_reference(chosen, preferred)
	if opened:
		if observation_panel.mode == "sky_survey" and _course_lead.get("local", false):
			observation_panel.select_sky_detection(_course_lead.host, _course_lead.world)
		if not field.is_empty(): observation_panel.select_plate(field)
		_map_canvas.hide()
		observation_opened.emit()
	return opened


func close_observation() -> bool:
	if observation_panel == null or not observation_panel.visible: return false
	observation_panel.close_panel()
	return true


## Survey coordinates are directions from Sol, never fabricated local positions.
## This changes display state only; navigation selection/queued intents are retained.
func set_survey_context(on: bool) -> void:
	if on and not observation_pack_available: return
	if on == survey_context: return
	if on:
		_local_camera = {"pivot": pivot, "yaw": yaw, "pitch": pitch, "dist": dist}
	survey_context = on
	survey_button.set_pressed_no_signal(on)
	survey_layer.layout_for(get_viewport().get_visible_rect().size, PANEL_WIDTH)
	survey_layer.activate(on)
	_points.visible = not on
	_thin_disc_points.visible = not on
	_reach_points_root.visible = not on
	earth_beams.visible = not on and earth_toggle.button_pressed
	for control in [centre_button, fit_button, home_button, ism_toggle, local_ism_button, earth_toggle, commit_button, cancel_button, zoom_local_50_button, zoom_gaia_326_button, zoom_disc_1500_button]:
		control.disabled = on
	if sim == null:
		for control in [home_button, commit_button, cancel_button]: control.disabled = true
	slider.editable = not on
	if on:
		dist = 20.; pivot = Vector3.ZERO
	elif not _local_camera.is_empty():
		pivot = _local_camera.pivot; yaw = _local_camera.yaw; pitch = _local_camera.pitch; dist = _local_camera.dist
	_update_camera()
	if on and not survey_layer.fields.is_empty(): _frame_survey(str(survey_layer.fields.keys().front()))
	_overlay.queue_redraw()
	if sim != null: refresh()


func _frame_survey(plate_id: String) -> void:
	if not survey_layer.fields.has(plate_id): return
	survey_layer.active_plate = plate_id
	survey_layer._refresh_choices()
	dist = 12.
	_frame_points(PackedVector3Array([SurveyLayer.direction_world(survey_layer.fields[plate_id].centre_galactic)]), false)


## Plan an arbitrary target (design check rows; not a catalogue selection).
func plan_target(target: Dictionary) -> void:
	if not planning():return
	_pending = {"k": "plan", "target": target, "cruise_phi": cruise_phi}
	_sync_computing_indicator()


## M4.4 the return trip: Sol is home, not a catalogue star. Plan it (the sim plans from where the ship
## is, and the commit ritual is the same hold as ever) and keep it highlighted on the map.
## The system the ship is in: every body of the sim's system section within
## SYSTEM_RANGE_AU of the ship that the body planner can stop at (visitable, or the Sun),
## stable inventory order, with each moon beside its host. Empty in interstellar space.
const SYSTEM_RANGE_AU := 2000.0
const AU_KM := 149597870.7
func system_bodies() -> Array:
	var out: Array = []
	if sim == null:return out
	for b in sim.world.get("system", {}).get("bodies", []):
		var r: Dictionary = b.get("rel_km", {})
		if r.is_empty():continue
		var d := sqrt(float(r.x) * float(r.x) + float(r.y) * float(r.y) + float(r.z) * float(r.z))
		if d <= SYSTEM_RANGE_AU * AU_KM and (b.get("visitable", false) or b.get("id", "") == "sun"):
			out.append({"id": b.id, "name": str(b.get("name", b.id)), "kind": str(b.get("kind", "")), "host": str(b.get("host", "")), "distance_km": d})
	var ordered: Array = []
	for body in out:
		if body.kind == "moon": continue
		ordered.append(body)
		for moon in out:
			if moon.kind == "moon" and moon.host == body.id: ordered.append(moon)
	for body in out:
		if body.kind == "moon" and not ordered.any(func(b): return b.id == body.id): ordered.append(body)
	return ordered

## Plan a stop at an in-system body with the guided tour's body planner
## (sim/navigation.ail; D-54 stop distance by default). In-system legs cruise at most
## 0.99c (navigation.bodyPhiMax, the value the params echo's cruise_phi_default holds).
func plan_body(id: String) -> void:
	if not planning():return
	_forget_course_lead()
	observation_selection = {"kind": "body", "id": id}
	selected_index = -1;selected_reach_index = -1;selected_star_id = "";selected_custom_target = {};home_highlight = false;selected_body = id
	_pending = SimBridge.body_plan(id, minf(cruise_phi, phi_default), {"mode": "stop"})
	_sync_computing_indicator()
	_overlay.queue_redraw()

func _refresh_system_list() -> void:
	var bodies := system_bodies()
	var ids: Array = bodies.map(func(b): return b.id)
	if ids == system_ids:
		_update_system_buttons(bodies)
		return
	system_ids = ids
	_system_buttons.clear()
	for child in system_box.get_children():system_box.remove_child(child);child.queue_free()
	if bodies.is_empty():return
	var title := Label.new();title.text = "In this system";title.theme_type_variation = "HUDCaption"
	system_box.add_child(title)
	var flow := HFlowContainer.new();flow.custom_minimum_size.x = PANEL_WIDTH - 40
	system_box.add_child(flow)
	for b in bodies:
		var button := Button.new()
		button.text = b.name
		button.tooltip_text = "%s · %s away" % [b.kind.capitalize(), BodyInfo.distance_text(b.distance_km)]
		button.pressed.connect(plan_body.bind(b.id))
		flow.add_child(button)
		_system_buttons[b.id] = button
	_update_system_buttons(bodies)

func _update_system_buttons(bodies: Array) -> void:
	for b in bodies:
		var button: Button = _system_buttons.get(b.id)
		if button == null: continue
		button.text = b.name
		button.tooltip_text = "%s · %s away" % [b.kind.capitalize(), BodyInfo.distance_text(b.distance_km)]

const BodyInfo := preload("res://ui/body_info.gd")
const HOME := {"index": 0, "id": "Sol", "pos": {"x": 0.0, "y": 0.0, "z": 0.0}}
var home_highlight := false


func plan_home() -> void:
	if not planning():return
	_forget_course_lead()
	selected_index = -1;selected_reach_index = -1;selected_star_id = "";selected_custom_target = {};selected_body = ""
	home_highlight = true
	plan_target(HOME)
	_overlay.queue_redraw()


## clamp=false sends phi as given (tests probe the sim's bounds with it).
func set_cruise_phi(phi: float, clamp: bool = true) -> void:
	cruise_phi = clampf(phi, phi_min, phi_max) if clamp else phi
	slider.set_value_no_signal(cruise_phi)
	if selected_index >= 0 and planning():
		_pending = plan_intent(selected_index)
	elif selected_reach_index >= 0 and reach_registry != null and planning():
		_pending = plan_by_id_intent(selected_star_id, selected_reach_index)
	elif not selected_custom_target.is_empty() and planning():
		_pending = _custom_target_plan_intent()
	_update_burn_profile_buttons()
	_sync_computing_indicator()


func journey_state() -> String:
	var s = field_value(sim.world, "journey.state") if sim != null else null
	return s if s != null else ""


func in_transit() -> bool:
	return journey_state() in ["committed", "arrived"]


func _ready_to_commit() -> bool:
	return planning() and _pending.is_empty() and not _plot_rejected \
		and journey_state() == "planned" and field_value(sim.world, "journey.plan") != null \
		and (_course_lead.is_empty() or (_course_blocker().is_empty() and field_value(sim.world, "journey.plan.target.id") == _course_lead.host))


func _review_still_current() -> bool:
	if not dialog.visible:return false
	if _ready_to_commit() and dialog_plan_id == int(sim.world.journey.plan_id):return true
	close_commit_dialog()
	return false


## Open the commit dialog on the sim's current plan. Nothing is sent.
func open_commit_dialog() -> bool:
	if not _ready_to_commit():return false
	dialog_plan_id = int(sim.world["journey"]["plan_id"])
	release_commit()
	disarm()
	dialog.visible = true
	refresh()
	return true


func close_commit_dialog() -> void:
	_review_requested = {}
	dialog.visible = false
	release_commit()
	disarm()


## Accumulate hold time (real or fake clock). At HOLD_S the commit for the
## plan shown is queued for the next tick and the dialog closes; true then.
func hold_commit(delta: float) -> bool:
	if not _review_still_current():return false
	hold_s += delta
	hold_bar.value = minf(hold_s, HOLD_S)
	if hold_s < HOLD_S:
		return false
	_commit_now()
	return true


## The confirmed commit for the plan the dialog shows: queued for the next tick.
func _commit_now() -> void:
	_committed_lead = _course_lead.duplicate() if _course_lead.get("local", false) else {}
	close_hindsight_card()
	_arrival_hindsight = {}
	_queue.append({"k": "commit", "plan_id": dialog_plan_id})
	close_commit_dialog()
	_sync_computing_indicator()


## A journey targets a host star. Carry the explicitly chosen planet alongside
## that order, independent of later chart browsing and evidence reordering.
func committed_world_id(host_id: String) -> String:
	if host_id.is_empty() or _committed_lead.get("host") != host_id:
		return ""
	return _committed_lead.world


## Press-twice confirm (§C4): the first press arms and relabels, the second commits. Any
## interval between them, no deadline; Back, Esc or closing the dialog disarms.
func confirm_press() -> bool:
	if not _review_still_current():return false
	if not armed:
		armed = true
		hold_button.text = "Confirm: commit to %s" % target_name()
		return false
	_commit_now()
	return true


func disarm() -> void:
	armed = false
	hold_button.text = "▶ Confirm & Depart [Press Twice]" if confirm_twice else "▶ Confirm & Depart [Hold Space]"


func set_confirm_twice(on: bool) -> void:
	confirm_twice = on
	release_commit()
	disarm()
	_update_commit_hint()


func _update_commit_hint() -> void:
	var instruction := ["Press Space or the button twice."] if confirm_twice else ["Hold Space or the button for ", ["client.map.hold_s", "%.1f"], " s."]
	_commit_hint.compose(["You cannot undo departure. Esc takes you back.\n"] + instruction)
	_commit_hint.update_from({"client": {"map": {"hold_s": HOLD_S}}})


## True where planning is allowed: the helm, outside a guided voyage.
func planning() -> bool:
	return mode == "helm" and not guided_read_only and not survey_context and (observation_panel == null or not observation_panel.visible) and _queue.is_empty()


func set_mode(m: String, carry_selection := true) -> void:
	if m == "helm": set_survey_context(false)
	mode = "chart" if m == "chart" else "helm"
	var helm := mode == "helm"
	for c: Control in [burn_profile_row, slider, commit_button, cancel_button, home_button, system_box, _speed]:
		c.visible = helm
	chart_banner.visible = not helm
	enable_helm_button.visible = (not helm) and not guided_read_only
	special_destinations.visible=helm
	if not helm:
		close_commit_dialog()
		_pending = {}
		_review_requested = {}
	elif carry_selection and planning():
		var cur_tid := str(field_value(sim.world, "journey.plan.target.id") if sim != null and field_value(sim.world, "journey.plan.target.id") != null else "")
		if selected_index >= 0 and cur_tid != str(catalogue[selected_index]["id"]):
			_pending = plan_intent(selected_index) # the chart's selection carries over (unless already the plan)
		elif selected_reach_index >= 0 and reach_registry != null and cur_tid != selected_star_id:
			_pending = plan_by_id_intent(selected_star_id, selected_reach_index)
		elif not selected_custom_target.is_empty() and cur_tid != selected_star_id:
			_pending = _custom_target_plan_intent()
	_sync_computing_indicator()
	_refresh_observation_actions()
	refresh()


## Releasing the button before HOLD_S starts the hold over.
func release_commit() -> void:
	_holding = false
	hold_s = 0.0
	hold_bar.value = 0.0


## Cancel is always available. Before a commit the sim clears the plan; after
## it the sim refuses (`committed`) and the panel shows that refusal.
func press_cancel() -> void:
	if not planning():return
	close_commit_dialog()
	_queue.append({"k": "cancel"})
	_sync_computing_indicator()


## One sim tick carrying any pending plan, commit or cancel: at the fixed host
## rate at rest (D-12), at TRANSIT_RATE while committed.
func tick() -> bool:
	if sim == null:
		return false
	var d := sim.drain_tick()
	if d == SimBridge.DRAIN_LATE:
		return true
	if d != SimBridge.DRAIN_OK:
		return false
	# A commit confirmed at the helm goes out even if the helm closed before this tick.
	# Observation disables new decisions, while already-authorised queued work still goes out.
	var intents := [] if guided_read_only else _queue.duplicate()
	var plotting := mode == "helm" and not guided_read_only and intents.is_empty() and not _pending.is_empty()
	var previous_id := int(sim.world.get("journey", {}).get("plan_id", 0)) if plotting else 0
	var review := plotting and is_same(_review_requested, _pending) and reason_card_sheet.visible
	if plotting:intents.append(_pending)
	_review_requested = {}
	_pending = {}
	_queue = []
	if _confirmed_plot(intents) and field_value(sim.world, "journey.plan.target_kind") == "body":
		if not _refresh_confirmed_plot(intents):
			refresh()
			return false
	var state := journey_state()
	var dtau := TRANSIT_DTAU if state == "committed" else HOST_DTAU
	if live_pacing:
		var committing := intents.any(func(i): return i.get("k", "") == "commit")
		# A playable idle observer advances real seconds, so a nearby body does
		# not cross days of ephemeris while the captain inspects its stop.
		dtau = pacing.step(sim.world, committing, 1.0 / (31557600.0 * TICK_HZ), TICK_HZ)
	if intents.any(func(i): return i.get("k", "") == "commit"): paused = false
	if paused:
		dtau = 0.0
		pacing.rate=0.0
	var sent := sim.send(intents, dtau, true) # a heartbeat may be pipelined (the live game; nothing below reads it unless intents went out)
	if plotting:
		_plot_rejected = not sent or not _remember_plot(intents[0], previous_id)
	if sent and _stale_commit(intents):
		# R1-SHIP-UI: a hold takes 1.5 s of host ticks, and the sim refuses a commit whose plan
		# was not made from the ship's present state (core.ail stale_plan). Recreate the same
		# plan now and commit that, in the same frame, as the guided tour does.
		sent = _refresh_confirmed_plot(intents)
		if sent and not intents.is_empty():
			sent = sim.send(intents, pacing.step(sim.world, true, HOST_DTAU, TICK_HZ) if live_pacing else dtau)
	if sent and not intents.is_empty():
		_refusal_note = "" if sim.last_refused.is_empty() else "refused: %s" % ", ".join(sim.last_refused.map(func(r): return refusal_text(str(r["reason"]))))
		if plotting and _plot_rejected and _refusal_note.is_empty():_refusal_note = refusal_text("stale_plan")
		_refusal_note += hold_note(sim.last_events)
	elif sent and journey_state() != state:
		_refusal_note = "" # a new journey state (arrival) supersedes the old refusal
	if live_pacing and journey_state() != "committed":pacing.rate=0.0 if paused else 1.0/31557600.0
	refresh()
	if review and not _plot_rejected and open_commit_dialog():
		reason_card_sheet.visible = false
	return sent


## core.storePlanIsm allocates a fresh id. A refusal or an unchanged world
## cannot become the plot used to refresh a later, unrelated commitment.
var _last_plan := {}
var _last_plan_id := -1
func _remember_plot(intent: Dictionary, previous_id: int) -> bool:
	if journey_state() != "planned" or int(sim.world.journey.plan_id) <= previous_id:return false
	if field_value(sim.world, "journey.plan.target.id") != intent.target.id:return false
	if sim.last_refused.any(func(r): return int(r.get("i", 0)) == 0):return false
	_last_plan = intent.duplicate(true)
	_last_plan_id = int(sim.world.journey.plan_id)
	return true


func _confirmed_plot(intents: Array) -> bool:
	return intents.size() == 1 and intents[0].get("k") == "commit" and not _last_plan.is_empty() \
		and journey_state() == "planned" and int(intents[0].plan_id) == _last_plan_id and int(sim.world.journey.plan_id) == _last_plan_id


func _stale_commit(intents: Array) -> bool:
	return _confirmed_plot(intents) and sim.last_refused.any(func(r): return int(r.get("i", 0)) == 0 and r.get("reason") == "stale_plan")


## Body intercepts and stale epochs need a fresh solution with zero elapsed
## time. If the route is now unsafe, keep the reason and withhold the commit.
## A failed exchange ends the tick without sending any further request.
func _refresh_confirmed_plot(intents: Array) -> bool:
	var sent := sim.send([_last_plan], 0.0)
	_plot_rejected = not sent or not _remember_plot(_last_plan, _last_plan_id)
	if _plot_rejected:
		intents.clear()
		_refusal_note = refusal_text("stale_plan") if sim.last_refused.is_empty() else "refused: %s" % ", ".join(sim.last_refused.map(func(r): return refusal_text(str(r["reason"]))))
	else:
		intents[0].plan_id = _last_plan_id
	return sent

static func refusal_text(reason: String) -> String:
	match reason:
		"committed": return "The autopilot owns this committed journey. Wait for arrival; P pauses simulation time, without stopping or cancelling the ship."
		"moving": return "The ship must finish braking before committing another journey."
		"out_of_range": return "Already inside this stop's distance, or the requested speed/distance is outside the allowed range. Choose another destination or speed."
		"collision": return "This straight route intersects a body. Choose a different destination or wait for the bodies to move."
		"ring_crossing": return "This straight route crosses planetary rings. Choose another destination or departure time."
		"too_close": return "The requested stop is below the body's surface and bubble clearance. Increase its distance."
		"not_visitable": return "This body has no supported stop with measured radius and brightness."
		"stale_plan": return "The ship or destination moved since planning. Select the destination again."
		"no_converge": return "The moving-body intercept did not converge. Try another destination or speed."
		"unknown_star": return "Unknown catalogue star id in the 100 pc reach registry."
		"not_a_destination": return "This star failed astrometry quality cuts and has no evidence record."
	return reason


func _process(delta: float) -> void:
	if _holding:
		hold_commit(minf(delta, MAX_HOLD_DT))
	if not _pending.is_empty():
		_computing_anim += maxf(delta, 0.0)
		_sync_computing_indicator()
	# Self-heal: a pipelined heartbeat (SimBridge.send/drain) or another caller can advance sim.world without a refresh.
	if sim != null and int(_last_view.get("tick", -1)) != int(sim.world.get("tick", -1)):
		refresh()
	if not auto_tick or sim == null:
		return
	_accum = minf(_accum + delta, 4.0 / TICK_HZ)
	while _accum >= 1.0 / TICK_HZ:
		_accum -= 1.0 / TICK_HZ
		tick()
	_overlay.queue_redraw()


## Losing window focus releases the hold (the button-up may never arrive).
## The commit card dies with the map object, not on leaving the tree: the captain's chair reparents the map.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		commit_reason_card.free()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		release_commit()


## Value of a dotted sim field ("journey.plan.energy.total_j") in a world.
static func field_value(world: Dictionary, field: String) -> Variant:
	var v: Variant = world
	for k in field.split("."):
		# R2-INTERLUDE I3: a whole-number segment indexes a sim array (cruise.digest.crew.moments.2.day).
		if typeof(v) == TYPE_ARRAY and k.is_valid_int() and int(k) >= 0 and int(k) < (v as Array).size():
			v = v[int(k)]
			continue
		if typeof(v) != TYPE_DICTIONARY or not v.has(k):
			return null
		v = v[k]
	return v


static func format_row(field: String, raw: Variant) -> String:
	for table in [ROWS, COMMIT_ROWS, TRANSIT_ROWS]:
		for r in table:
			if r[1] == field:
				return format_value(r[2], raw)
	return str(raw)


static func format_value(f: String, raw: Variant) -> String:
	if raw == null:
		return "-"
	if f == "media": # journey.plan.media: [{name, n_h_cm3, length_ly}]
		return "\n".join((raw as Array).map(func(m): return "%s %.1f ly" % ["hot gas" if str(m.name) == "hot" else str(m.name), float(m.length_ly)])) if raw is Array else "-"
	if f.begins_with("sci"):
		return (sci(raw) + f.substr(3)).strip_edges()
	return f % raw


## Four significant figures: plain between 10^-4 and 10^4, else scientific
## notation (GDScript's % has no %e or %g).
static func sci(x: float) -> String:
	if x == 0.0 or not is_finite(x):
		return str(x)
	var e := int(floor(log(absf(x)) / log(10.0)))
	var m := x / pow(10.0, e)
	if absf(m) < 1.0:
		m *= 10.0
		e -= 1
	if absf(m) >= 9.9995:
		m /= 10.0
		e += 1
	if e >= -4 and e < 4:
		return "%.*f" % [3 - e, x]
	return "%.3fe%d" % [m, e]


## Rows of a table against the mirrored world: {label, field, raw, text}.
func rows_of(table: Array) -> Array:
	var out := []
	for r in table:
		var raw = field_value(sim.world, r[1])
		out.append({"label": r[0], "field": r[1], "fmt": r[2], "raw": raw, "text": format_value(r[2], raw)})
	return out


## Panel rows: the plan while planning, the transit readout once committed,
## the arrival readout after. Empty with no plan.
func panel_rows() -> Array:
	if sim == null or field_value(sim.world, "journey.plan") == null:
		return []
	match journey_state():
		"committed":
			return rows_of(TRANSIT_ROWS)
		"arrived":
			return rows_of(ARRIVED_ROWS)
	return rows_of(ROWS)


func dialog_rows() -> Array:
	return rows_of(COMMIT_ROWS) if sim != null and field_value(sim.world, "journey.plan") != null else []


## The planned target's common name (its catalogue id if unnamed or if the
## plan's id is not that catalogue entry's).
func target_name() -> String:
	var t = field_value(sim.world, "journey.plan.target") if sim != null else null
	if t == null:
		return ""
	var i := int(t["index"])
	if i >= 0 and i < catalogue.size() and catalogue[i]["id"] == t["id"]:
		return display_name(i)
	if _names_by_id.has(str(t["id"])):
		return str(_names_by_id[str(t["id"])])
	for b in sim.world.get("system", {}).get("bodies", []): # an in-system body plan
		if b.get("id", "") == t["id"]:return str(b.get("name", t["id"]))
	return String(t["id"])


func title_text() -> String:
	if target_name() == "":
		return "Select a star"
	match journey_state():
		"committed":
			return "En route to %s" % target_name()
		"arrived":
			return "Arrived at %s" % target_name()
	return target_name()


## Under the name: the catalogue id and the catalogue's own distance (D-17),
## from stars.json (the panel's distance row is the sim's plan distance).
func subtitle_text() -> String:
	var t = field_value(sim.world, "journey.plan.target") if sim != null else null
	if t == null:
		return ""
	var i := int(t["index"])
	if i >= 0 and i < catalogue.size() and catalogue[i]["id"] == t["id"]:
		return preload("res://ui/star_info.gd").catalogue_subtitle(catalogue[i])
	var sid := String(t["id"])
	if FarFieldMapLod.is_synthesised_star_id(sid):
		return FarFieldMapLod.subtitle_with_provenance(sid)
	return sid


static func star_display_tint(star_id: String, base_color: Color) -> Color:
	return FarFieldMapLod.star_tint_for(star_id, base_color)


static func speed_label(plan: Dictionary) -> String:
	return "Cruise %.6fc  ·  gamma %.4f" % [plan["cruise_beta"], plan["cruise_gamma"]]


func speed_text() -> String:
	var plan = field_value(sim.world, "journey.plan") if sim != null else null
	return speed_label(plan) if plan != null else "Cruise speed: select a star to see the sim's value"


func status_text() -> String:
	if sim == null:
		return "no sim"
	if sim.world.get("status", "ok") != "ok":
		return "sim stopped: %s" % sim.last_error
	var s := "journey: %s" % field_value(sim.world, "journey.state")
	if _refusal_note != "":
		s += "  ·  " + _refusal_note
	if field_value(sim.world, "journey.plan.fell_back") == true:
		s += "  ·  fell back to flip-and-burn"
	if field_value(sim.world, "journey.plan.beyond_surveyed_medium") == true:
		s += "  ·  beyond surveyed medium (assumed hot gas)"
	if guided_read_only:s += "\nGuided tour owns the journey · browse and recenter only"
	return s


## Progress bar: the sim's distance flown against the plan distance (the
## widget draws the ratio; nothing is computed here). Full once arrived.
func progress_values() -> Array:
	var plan = field_value(sim.world, "journey.plan")
	if plan == null or not in_transit():
		return []
	return [plan["distance"] if journey_state() == "arrived" else sim.world["ship"]["flown"], plan["distance"]]


## Client presentation inputs come from their sources. Physics fields remain the sim's.
func _refresh_view() -> void:
	var inputs := {"empty": "", "rate": pacing.rate, "target_name": target_name()}
	var target: Variant = field_value(sim.world, "journey.plan.target") if sim != null else null
	if target != null:
		inputs["target_id"] = target.id
		var i := int(target.index)
		if i >= 0 and i < catalogue.size() and catalogue[i].id == target.id:
			inputs["target_id"] = catalogue[i].id
			if catalogue[i].has("dist_ly"): inputs["distance_ly"] = float(catalogue[i].dist_ly)
		elif reach_registry != null:
			var ridx := reach_registry.index_of_id(str(target.id))
			if ridx >= 0:
				inputs["target_id"] = str(target.id)
				inputs["distance_ly"] = reach_registry.distance_ly(ridx)
		if not inputs.has("distance_ly"):
			if not selected_custom_target.is_empty() and str(selected_custom_target.get("star_id", selected_custom_target.get("id", ""))) == str(target.id):
				inputs["distance_ly"] = float(selected_custom_target.get("distance_ly", 0.0))
			elif target is Dictionary and (target as Dictionary).has("pos") and (target as Dictionary)["pos"] is Dictionary and FarFieldMapLod.is_synthesised_star_id(str(target.id)):
				var tp: Dictionary = (target as Dictionary)["pos"]
				inputs["distance_ly"] = sqrt(float(tp.get("x", 0.0)) * float(tp.get("x", 0.0)) + float(tp.get("y", 0.0)) * float(tp.get("y", 0.0)) + float(tp.get("z", 0.0)) * float(tp.get("z", 0.0)))
	if _catalogue_coverage.has("count") and _catalogue_coverage.has("radius_pc"):
		inputs["count"] = int(_catalogue_coverage.count)
		inputs["radius_pc"] = float(_catalogue_coverage.radius_pc)
	_last_view = sim.world.duplicate(false) if sim != null else {}
	_last_view["client"] = {"map": inputs}


func _sentence(label: ComposedBinding, parts: Array) -> void:
	# Copy-only states still have a real empty source field and a clean contract.
	label.compose(parts + [["client.map.empty", "text"]])
	label.record_context = true
	label.update_from(_last_view)


func _update_coverage() -> void:
	if _catalogue_coverage.has("count") and _catalogue_coverage.has("radius_pc"):
		_sentence(_coverage, [["client.map.count", "%d"], " known destinations · within ", ["client.map.radius_pc", "%.0f"], " pc of Sol"])
	else:
		_sentence(_coverage, ["Destination catalogue coverage unavailable"])


func refresh() -> void:
	if sim == null:
		return
	_refresh_view()
	_update_coverage()
	var name_parts: Array = [["client.map.target_name", "text"]]
	if target_name().is_empty(): _sentence(_title, ["Select a star"])
	else: _sentence(_title, (["En route to "] if journey_state() == "committed" else (["Arrived at "] if journey_state() == "arrived" else [])) + name_parts)
	if not _last_view.client.map.has("target_id"):
		_sentence(_subtitle, [])
	elif _last_view.client.map.has("distance_ly"):
		var tid_d := str(_last_view.client.map.target_id)
		var prov_suffix := ["  ·  " + FarFieldMapLod.provenance_badge(tid_d)] if FarFieldMapLod.is_synthesised_star_id(tid_d) else []
		_sentence(_subtitle, [["client.map.target_id", "%s"], "  ·  ", ["client.map.distance_ly", "%.2f"], " ly"] + prov_suffix)
	else:
		var t: Dictionary = field_value(sim.world, "journey.plan.target")
		var i := int(t.index)
		var tid := str(t.id)
		var extra := ["  ·  " + FarFieldMapLod.provenance_badge(tid)] if FarFieldMapLod.is_synthesised_star_id(tid) else ([" · distance unavailable"] if i >= 0 and i < catalogue.size() and catalogue[i].id == t.id else [])
		_sentence(_subtitle, [["client.map.target_id", "%s"]] + extra)
	_refresh_system_list()
	_refresh_observation_actions()
	var is_pbin: bool = field_value(sim.world, "journey.plan.probable_binary") == true
	if not is_pbin and selected_reach_index >= 0 and reach_registry != null and selected_reach_index < reach_registry.count:
		is_pbin = reach_registry.is_probable_binary(selected_reach_index)
	_probable_binary_badge.visible = is_pbin and not survey_context
	_unsurveyed_medium_notice.visible = field_value(sim.world, "journey.plan.beyond_surveyed_medium") == true and not survey_context
	# A departure prediction is evidence from the past. Only a supplied
	# arrival report may claim what is there now (open_hindsight_card).
	hindsight_button.visible = not _arrival_hindsight.is_empty() and not survey_context
	home_button.disabled = guided_read_only or survey_context
	_status.text = status_text()
	commit_button.disabled = not _ready_to_commit()
	commit_button.theme_type_variation = "HUDButton" if commit_button.disabled else "HUDSelected"
	var has_plan: bool = field_value(_last_view, "journey.plan") is Dictionary
	for hero_spec: Array in [
		[hero_distance, "journey.plan.distance", "%.2f ly"],
		[hero_ship_time, "journey.plan.ship_years", "%.2f yr"],
		[hero_earth_time, "journey.plan.earth_years", "%.1f yr"],
		[hero_mass, "journey.plan.energy.total_kg", "%.1f kg"],
	]:
		var hb: ComposedBinding = hero_spec[0]
		hb.record_context = true
		if has_plan:
			hb.compose([[hero_spec[1], hero_spec[2]]])
		else:
			hb.compose(["-", ["client.map.empty", "text"]])
		hb.update_from(_last_view)
	var plan_tip_v: Variant = field_value(sim.world, "journey.plan")
	if plan_tip_v is Dictionary:
		var tot_j: Variant = field_value(sim.world, "journey.plan.energy.total_j")
		var peak_n: Variant = field_value(sim.world, "journey.plan.peak_n_h_cm3")
		var cmb_k: Variant = field_value(sim.world, "journey.plan.cmb_forward_k")
		engineering_toggle.tooltip_text = "Physics & ISM Telemetry — Total radiated: %s · Peak ISM: %s · Forward CMB: %s · Click to expand full boost/brake/drag, drive hold & layer controls." % [
			format_value("sci J", tot_j),
			format_value("sci H/cm3", peak_n),
			format_value("%.2f K", cmb_k),
		]
	else:
		engineering_toggle.tooltip_text = "Expand full boost/brake/drag energy budget, ISM cloud media crossed, peak density, drive hold speed, forward CMB, and layer toggles."
	for button:Node in special_destinations.get_children():
		if button is Button:button.disabled=survey_context or journey_state()=="committed"
	cancel_button.disabled = guided_read_only or survey_context
	slider.editable = not guided_read_only and not survey_context
	var pv := progress_values()
	progress_bar.visible = not pv.is_empty()
	if not pv.is_empty():
		progress_bar.max_value = pv[1]
		progress_bar.value = pv[0]
	var c = field_value(sim.world, "clock")
	if c != null:
		var parts: Array = ["Now: Earth +", ["clock.year", "%.4f"], " yr  ·  ship +", ["clock.tau", "%.4f"], " yr  ·  tick ", ["tick", "%d"]]
		if live_pacing: parts += ["\nVariable time compression · ", ["client.map.rate", "sci"], " ship-yr/real-s"]
		_sentence(_clock, parts)
	var rows := panel_rows()
	while _grid.get_child_count() < rows.size() * 2:
		var l := Label.new() if _grid.get_child_count() % 2 == 0 else DisplayBinding.new()
		l.add_theme_font_size_override("font_size", 15)
		_grid.add_child(l)
	for i in _grid.get_child_count():
		var l: Label = _grid.get_child(i)
		var r: Dictionary = rows[i / 2] if i / 2 < rows.size() else {}
		if i % 2 == 0:
			l.text = "" if r.is_empty() else r.label
			l.theme_type_variation = "HUDCaption" if i < 4 else "HUDHint"
		else:
			var binding := l as DisplayBinding
			binding.bind("client.map.empty" if r.is_empty() else r.field, "text" if r.is_empty() else r.fmt)
			binding.record_context = true
			binding.update_from(_last_view)
	if field_value(sim.world, "journey.plan") != null:
		_sentence(_speed, ["Cruise ", ["journey.plan.cruise_beta", "%.6f"], "c  ·  gamma ", ["journey.plan.cruise_gamma", "%.4f"]])
	else: _sentence(_speed, ["Cruise speed: select a star to see the sim's value"])
	if dialog.visible:
		var commit_cand := _active_candidate_index()
		var withdrawn: bool = _course_lead.get("local", false) and commit_cand < 0
		_sentence(dialog_title, ["Commit to "] + name_parts + ["?\nEarlier observation no longer visible." if withdrawn else "?"])
		var drows := dialog_rows()
		for i in dialog_grid.get_child_count():
			var l: Label = dialog_grid.get_child(i)
			if i % 2 == 0: l.text = drows[i / 2].label
			else:
				var binding := l as DisplayBinding
				binding.bind(drows[i / 2].field, drows[i / 2].fmt)
				binding.record_context = true
				binding.update_from(_last_view)
		commit_reason_card.visible = commit_cand >= 0
		if commit_cand >= 0:
			commit_reason_card.refresh(_last_view, commit_cand)
	var has_finder := not FinderOverlay.section_of(_last_view).is_empty()
	finder_overlay.refresh(_last_view)
	var show_finder := has_finder and finder_toggle.button_pressed and not survey_context
	if not show_finder and finder_window != null:
		finder_window.sync_host_closed()
	finder_overlay.visible = show_finder and (finder_window == null or not finder_window.is_minimized)
	var active_cand := _active_candidate_index()
	reason_card_button.visible = (active_cand >= 0 or not _course_lead.is_empty()) and not survey_context
	if reason_card_sheet.visible:
		if reason_card_button.visible: _refresh_course_reason(active_cand)
		else: reason_card_sheet.hide()
	enable_helm_button.visible = (mode == "chart") and not guided_read_only
	_update_burn_profile_buttons()
	_sync_computing_indicator()
	_refresh_discovery_spotlight()
	earth_beams.refresh(_last_view)
	_overlay.queue_redraw()


# ---------------------------------------------------------------- camera, picking, overlay

func _update_camera() -> void:
	var off := Vector3(sin(yaw) * cos(pitch), -sin(pitch), cos(yaw) * cos(pitch)) * dist
	camera.look_at_from_position(pivot + off, pivot, Vector3.UP)
	_update_gaia_core_attenuation()
	_update_scale_zoom_pills()
	if reach_registry != null:
		_rebuild_reach_lod(false)


## Explicit known-star handoff frames the current ship and selected row.
func frame_star(i: int) -> void:
	var ship = ship_world_pos()
	_frame_points(PackedVector3Array([ship if ship != null else Vector3.ZERO, world_pos(i)]))


## Display geometry only. Committed/arrived routes use the exact float64
## recorded departure from protocol 2.5, including when the map is reopened.
## Old streams lack departure: do not fabricate a completed route from Sol.
func route_points() -> PackedVector3Array:
	if sim == null:return PackedVector3Array()
	var ship = ship_world_pos()
	if ship == null:return PackedVector3Array()
	var plan = field_value(sim.world,"journey.plan")
	if in_transit():
		if plan == null or not plan.has("departure"):return PackedVector3Array()
		return PackedVector3Array([_map_position(plan.departure),_map_position(plan.target.pos)])
	var target = catalogue[selected_index] if selected_index >= 0 else null
	if target != null:return PackedVector3Array([ship,world_pos(selected_index)])
	if selected_reach_index >= 0 and reach_registry != null and selected_reach_index < reach_registry.count:
		return PackedVector3Array([ship, reach_registry.world_position(selected_reach_index)])
	if not selected_custom_target.is_empty():
		var cpos: Variant = _candidate_world_pos(selected_custom_target)
		if cpos is Vector3:
			return PackedVector3Array([ship, cpos as Vector3])
	if plan != null:return PackedVector3Array([ship,_map_position(plan.target.pos)])
	return PackedVector3Array()


static func _map_position(p: Dictionary) -> Vector3:
	return Starfield.galactic_to_world(Vector3(p.x,p.y,p.z))


func ship_marker_visible() -> bool:
	var ship = ship_world_pos()
	return ship != null and not camera.is_position_behind(ship)


func ship_location_text() -> String:
	var p = field_value(sim.world,"ship.pos") if sim != null else null
	if p == null:return "Ship"
	var name := _position_name(p)
	if not name.is_empty():return "Ship · "+name
	return "Ship · current position"


func _position_name(p: Dictionary) -> String:
	if p.x==0. and p.y==0. and p.z==0.:return "Sol"
	for i in catalogue.size():
		var star: Dictionary=catalogue[i]
		if star.x==p.x and star.y==p.y and star.z==p.z:return display_name(i)
	return ""


func departure_label() -> String:
	if not in_transit():return "Current position"
	var p = field_value(sim.world,"journey.plan.departure")
	var name := _position_name(p) if p != null else ""
	return "Departure"+(" · "+name if not name.is_empty() else "")


func centre_on_ship() -> void:
	var ship = ship_world_pos()
	if ship != null:_frame_points(PackedVector3Array([ship]),false)


func fit_journey() -> void:
	var points := route_points()
	var ship = ship_world_pos()
	if ship != null:points.append(ship)
	if not points.is_empty():_frame_points(points)

## Display controls share one state; neither mode nor framing sends a plan.
## R3-EARTH-LINK EL4: Earth's beams layer, a display control (no intent, like the medium layer).
func set_earth_beams_visible(on: bool) -> void:
	earth_beams.visible = on
	earth_toggle.set_pressed_no_signal(on)
	earth_legend.visible = on
	_overlay.queue_redraw()


func set_ism_visible(on: bool) -> void:
	ism_layer.visible = on
	ism_toggle.set_pressed_no_signal(on)
	ism_legend.visible = on
	lism_gas_chip.theme_type_variation = "HUDSelected" if on else "HUDFlat"
	ism_depth_guides.disabled=not on
	ism_shading.disabled=not on
	_overlay.queue_redraw()

func frame_local_ism() -> void:
	set_ism_visible(true)
	dist = 30.0
	_frame_points(PackedVector3Array([Vector3.ZERO]),false)


## Keep both endpoints inside the map area left of the information panel.
## Framing is requested explicitly; refresh/ticks never overwrite orbit/zoom.
func _frame_points(points: PackedVector3Array, resize_distance: bool = true) -> void:
	var midpoint := Vector3.ZERO
	for point in points:midpoint += point
	midpoint /= points.size()
	var radius := 0.0
	for point in points:radius=maxf(radius,point.distance_to(midpoint))
	var size := camera.get_viewport().get_visible_rect().size
	var aspect := size.x/maxf(size.y,1.)
	var tangent := tan(deg_to_rad(camera.fov)*.5)
	var usable := maxf(64.,size.x-PANEL_WIDTH-64.)/maxf(size.x,1.)
	if resize_distance:
		var angle := atan(tangent*minf(1.,aspect*usable))
		dist=clampf(maxf(10.,radius/maxf(sin(angle),.01)*1.2),DIST_MIN,DIST_MAX)
	_update_camera()
	pivot=midpoint+camera.global_basis.x*dist*tangent*aspect*minf(float(PANEL_WIDTH)/maxf(size.x,1.),.8)
	_update_camera()


func screen_position(i: int) -> Vector2:
	return camera.unproject_position(world_pos(i))


## The ship marker's world position: the sim's ship.pos (drawing only).
func ship_world_pos() -> Variant:
	var p = field_value(sim.world, "ship.pos") if sim != null else null
	return null if p == null else Starfield.galactic_to_world(Vector3(p["x"], p["y"], p["z"]))


## The catalogue index under the click, SOL_PICK for Sol (drawn at the origin; it is
## home, not a catalogue row), or -1.
const SOL_PICK := -2
func pick(click: Vector2) -> int:
	var pts := PackedVector2Array()
	pts.resize(catalogue.size() + 1)
	for i in catalogue.size():
		var p := world_pos(i)
		pts[i] = Vector2(INF, INF) if camera.is_position_behind(p) else camera.unproject_position(p)
	pts[catalogue.size()] = Vector2(INF, INF) if camera.is_position_behind(Vector3.ZERO) else camera.unproject_position(Vector3.ZERO)
	var hit := nearest_index(pts, click, PICK_RADIUS_PX)
	return SOL_PICK if hit == catalogue.size() else hit


## Fast inline picker over cached 25 pc world positions + Sol (same geometry as MapLod.pick_star).
func _pick_catalogue_fast(click: Vector2, vp: Vector2) -> int:
	var n := _cat_world_pos.size()
	var cam_pos := camera.global_position
	var cam_basis := camera.global_basis
	var half_w := 0.5 * vp.x
	var half_h := 0.5 * vp.y
	var focal := half_h / tan(deg_to_rad(camera.fov * 0.5))
	var cpx := cam_pos.x; var cpy := cam_pos.y; var cpz := cam_pos.z
	var crx := cam_basis.x.x; var cry := cam_basis.x.y; var crz := cam_basis.x.z
	var cux := cam_basis.y.x; var cuy := cam_basis.y.y; var cuz := cam_basis.y.z
	var cbx := cam_basis.z.x; var cby := cam_basis.z.y; var cbz := cam_basis.z.z
	var r2_max := PICK_RADIUS_PX * PICK_RADIUS_PX
	var near_clip := camera.near
	var best := -1
	var best_d2 := r2_max
	# First check if cursor ray even intersects the 25 pc (82 ly) core sphere!
	var cu := (click.x - half_w) / focal
	var cv := -(click.y - half_h) / focal
	var rdx := crx * cu + cux * cv - cbx
	var rdy := cry * cu + cuy * cv - cby
	var rdz := crz * cu + cuz * cv - cbz
	var inv_rn := 1.0 / sqrt(rdx * rdx + rdy * rdy + rdz * rdz)
	rdx *= inv_rn; rdy *= inv_rn; rdz *= inv_rn
	var ox := -cpx; var oy := -cpy; var oz := -cpz
	var ot := ox * rdx + oy * rdy + oz * rdz
	var tan_cone := (PICK_RADIUS_PX + 0.5) / focal
	var core_r := 84.0
	var lim := (ot if ot > 0.0 else 0.0) * tan_cone + core_r * (1.0 + tan_cone)
	if ot + core_r > 0.0 and (ox * ox + oy * oy + oz * oz - ot * ot) <= lim * lim:
		var pts := _cat_world_pos
		for i in n:
			var sw := pts[i]
			var rx := sw.x - cpx; var ry := sw.y - cpy; var rz := sw.z - cpz
			var sd := -(rx * cbx + ry * cby + rz * cbz)
			if sd <= near_clip:
				continue
			var inv_d := focal / sd
			var dx := half_w + (rx * crx + ry * cry + rz * crz) * inv_d - click.x
			var dy := half_h - (rx * cux + ry * cuy + rz * cuz) * inv_d - click.y
			var d2 := dx * dx + dy * dy
			if d2 <= best_d2:
				best = i
				best_d2 = d2
		# Check Sol at origin
		var sd0 := -(ox * cbx + oy * cby + oz * cbz)
		if sd0 > near_clip:
			var inv0 := focal / sd0
			var dx0 := half_w + (ox * crx + oy * cry + oz * crz) * inv0 - click.x
			var dy0 := half_h - (ox * cux + oy * cuy + oz * cuz) * inv0 - click.y
			if dx0 * dx0 + dy0 * dy0 <= best_d2:
				return SOL_PICK
	return best


## Cell-accelerated picking across stars.json + 300k-star ReachRegistry (<= 2 ms via MapLod).
func pick_reach(click: Vector2) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var vp_rect := camera.get_viewport().get_visible_rect().size if camera.get_viewport() != null else Vector2.ZERO
	var vp := vp_rect if vp_rect.y > 1.0 else (_overlay.size if _overlay.size.y > 1.0 else Vector2(1280.0, 720.0))
	var cat_hit := _pick_catalogue_fast(click, vp)
	if cat_hit == SOL_PICK:
		last_pick_ms = float(Time.get_ticks_usec() - t0) / 1000.0
		return {"source": "sol", "index": SOL_PICK, "id": "Sol", "probable_binary": false, "destination": true}
	if cat_hit >= 0:
		last_pick_ms = float(Time.get_ticks_usec() - t0) / 1000.0
		return {"source": "catalogue", "index": cat_hit, "id": str(catalogue[cat_hit]["id"]), "probable_binary": false, "destination": true}
	var lead_hit := _pick_sky_beacon(click)
	if not lead_hit.is_empty():
		last_pick_ms = float(Time.get_ticks_usec() - t0) / 1000.0
		return lead_hit
	if reach_registry != null and reach_registry.count > 0:
		var vcut := float(lod_rules().get("vmag_limit", 99.0))
		var ridx := MapLod.pick_star(reach_registry, camera.global_position, camera.global_basis, camera.fov, vp, click, PICK_RADIUS_PX, vcut, camera.near)
		last_pick_ms = float(Time.get_ticks_usec() - t0) / 1000.0
		if ridx >= 0:
			return {
				"source": "reach",
				"index": ridx,
				"id": reach_registry.id_of(ridx),
				"probable_binary": reach_registry.is_probable_binary(ridx),
				"destination": reach_registry.is_destination(ridx),
			}
	last_pick_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	return {"source": "none", "index": -1, "id": "", "probable_binary": false, "destination": false}


static func nearest_index(pts: PackedVector2Array, click: Vector2, radius: float) -> int:
	var best := -1
	var best_d := radius
	for i in pts.size():
		var d := pts[i].distance_to(click)
		if d <= best_d:
			best = i
			best_d = d
	return best


## Scale the camera distance by `factor` (< 1 zooms in), clamped to
## [DIST_MIN, DIST_MAX] like the wheel.
func zoom_by(factor: float) -> void:
	if factor > 0.0 and is_finite(factor):
		dist = clampf(dist * factor, DIST_MIN, DIST_MAX)
	_update_camera()


## One wheel notch: in (dist * 0.9) or out (dist / 0.9), as the wheel does.
func zoom_notch(zoom_in: bool) -> void:
	dist = maxf(DIST_MIN, dist * ZOOM_NOTCH) if zoom_in else minf(DIST_MAX, dist / ZOOM_NOTCH)
	_update_camera()


## +1 / -1 for a plain + / = / - (or keypad) press, else 0. With Cmd/Ctrl the
## keys belong to the UI zoom (UiScale) and the camera leaves them alone.
static func zoom_key(event: InputEvent) -> int:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.is_command_or_control_pressed() or k.ctrl_pressed or k.meta_pressed or k.alt_pressed:
		return 0
	match k.keycode:
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			return 1
		KEY_MINUS, KEY_KP_SUBTRACT:
			return -1
	return 0


## R1-ISM-DUST (D-61): a plan refused at the drive-hold limit is followed by a hold_limit event:
## the fastest cruise the drive holds on that route and the medium that sets it. Never capped.
static func hold_note(events: Array) -> String:
	for e: Variant in events:
		if e is Dictionary and e.get("k", "") == "hold_limit":
			return " (the drive holds at most %.9fc, 1 - beta %s, through the %s at %s H/cm3)" % [float(e.hold_beta), sci(float(e.hold_one_minus_beta)), IsmLayer.label_of(str(e.medium)), sci(float(e.n_h_cm3))]
	return ""


func _unhandled_input(event: InputEvent) -> void:
	if dialog.visible: return
	if observation_panel != null and observation_panel.visible: return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_D \
			and not (event as InputEventKey).is_command_or_control_pressed():
		if not survey_context: set_ism_visible(not ism_layer.visible) # a display control: no intent (D-56)
		_accept()
		return
	if event is InputEventMagnifyGesture: # pinch: factor > 1 (fingers apart) zooms in
		zoom_by(1.0 / (event as InputEventMagnifyGesture).factor)
		_accept()
		return
	if event is InputEventPanGesture: # two-finger scroll: zoom only, never orbit
		zoom_by(pow(1.0 / ZOOM_NOTCH, (event as InputEventPanGesture).delta.y))
		_accept()
		return
	var zk := zoom_key(event)
	if zk != 0:
		zoom_notch(zk > 0)
		_accept()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			dist = maxf(DIST_MIN, dist * ZOOM_NOTCH)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			dist = minf(DIST_MAX, dist / ZOOM_NOTCH)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_drag_from = mb.position
				_dragging = false
			elif not _dragging and not survey_context:
				var hit := pick_reach(mb.position)
				if hit.source == "sol":
					plan_home()
				elif hit.source == "catalogue":
					select(int(hit.index))
				elif hit.source == "reach":
					select_reach_star(int(hit.index))
				elif hit.source == "sky_lead":
					var lead_d: Dictionary = hit.get("lead", {})
					if not lead_d.is_empty():
						if mode != "helm" and not guided_read_only:
							_on_enable_course_plotting()
						select_sky_lead(lead_d, false)
		_update_camera()
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		var mm := event as InputEventMouseMotion
		if mm.position.distance_to(_drag_from) > 4.0:
			_dragging = true
		if mm.shift_pressed:
			var ly_per_pixel := 2.*dist*tan(deg_to_rad(camera.fov)*.5)/maxf(camera.get_viewport().get_visible_rect().size.y,1.)
			pivot += (-camera.global_basis.x*mm.relative.x+camera.global_basis.y*mm.relative.y)*ly_per_pixel
		else:
			yaw -= mm.relative.x * 0.006
			pitch = clampf(pitch + mm.relative.y * 0.006, -1.5, 1.5)
		_update_camera()


## Review/confirmation keys precede focused buttons, so Enter never accidentally
## activates a retained zoom or destination button. The original ritual still applies.
func _input(event:InputEvent)->void:
	if observation_panel != null and observation_panel.visible: return
	if survey_context: return
	if not event is InputEventKey or not is_visible_in_tree() or not get_window().visible:return
	var key:=event as InputEventKey
	if key.is_command_or_control_pressed() or key.alt_pressed:return
	if key.keycode in [KEY_ENTER,KEY_KP_ENTER] and key.pressed and not key.echo:
		if reason_card_sheet.visible and not dialog.visible:
			plot_and_review_reason_candidate()
			_accept()
			return
		if not planning() and mode == "chart" and not guided_read_only:
			launch_or_review_journey()
			_accept()
			return
		if not planning(): return
		if not dialog.visible:open_commit_dialog()
		_accept()
	elif not planning(): return
	elif key.keycode==KEY_SPACE and dialog.visible:
		if key.pressed and not key.echo:
			if confirm_twice:confirm_press()
			else:_holding=true
		elif not key.pressed:release_commit()
		_accept()
	elif key.keycode==KEY_ESCAPE and key.pressed and dialog.visible:
		close_commit_dialog();_accept()



func _accept() -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()


## The screen box of a string drawn at baseline `at` (draw_string's origin), for label overlap tests.
static func label_box(font: Font, at: Vector2, text: String, size: int) -> Rect2:
	var sz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	return Rect2(at - Vector2(0, font.get_ascent(size)), sz)


func _draw_overlay() -> void:
	if survey_context:
		survey_layer.layout_for(get_viewport().get_visible_rect().size, PANEL_WIDTH)
		return
	var font := ThemeDB.fallback_font
	var faint := Color(0.35, 0.45, 0.6, 0.35)
	if _overlay.size.x <= PANEL_WIDTH + 60 or _overlay.size.y <= 24:return
	var view := Rect2(Vector2(8, 8), _overlay.size - Vector2(PANEL_WIDTH + 60, 24))
	var far_field := dist > 450.0
	var haze_alpha := FarFieldMapLod.density_haze_alpha(dist)
	if haze_alpha > 0.001:
		for band_r: float in [650.0, 1000.0, 1800.0, 3000.0]:
			var hpts := PackedVector2Array()
			var hvis := true
			for k in 65:
				var a := TAU * k / 64.0
				var hw := Starfield.galactic_to_world(Vector3(cos(a) * band_r, sin(a) * band_r, 0.0))
				if camera.is_position_behind(hw):
					hvis = false
					break
				hpts.append(camera.unproject_position(hw))
			if hvis:
				var band_col := FarFieldMapLod.star_tint_for("syn1:0,0,0:0000000000", Color(StapledonTheme.TEAL_LIGHT, haze_alpha * 0.45))
				_overlay.draw_polyline(hpts, band_col, 3.0, true)
	var active_rings: Array = EPIC_RINGS_LY if far_field else (REACH_RINGS_LY if (reach_registry != null and view_width_ly() > 110.0) else RINGS_LY)
	for r: float in active_rings: # scale rings in the galactic plane around Sol
		var pts := PackedVector2Array()
		var visible := true
		for k in 97:
			var a := TAU * k / 96.0
			var w := Starfield.galactic_to_world(Vector3(cos(a) * r, sin(a) * r, 0.0))
			if camera.is_position_behind(w):
				visible = false
				break
			pts.append(camera.unproject_position(w))
		if visible:
			var is_far_outer := r >= 950.0
			var is_326 := r > 300.0 and r < 400.0
			var is_168 := r > 150.0 and r <= 200.0
			var ring_col := Color(StapledonTheme.TEAL_LIGHT, 0.55) if is_far_outer else (Color(StapledonTheme.OCHRE_LIGHT, 0.65) if is_326 else (Color(StapledonTheme.MINT, 0.55) if is_168 else faint))
			_overlay.draw_polyline(pts, ring_col, 1.8 if (is_326 or is_far_outer) else (1.4 if is_168 else 1.0), true)
			var at := Vector2(-1, -1)
			for p in pts: # label at the lowest on-screen point of the ring
				if view.has_point(p) and p.y > at.y:
					at = p
			if at.y >= 0.0:
				var ring_lbl := FarFieldMapLod.ring_label(r) if (far_field or is_far_outer) else ("326 ly (100 pc Gaia reach)" if is_326 else ("168 ly (radio dish)" if is_168 else ("81.5 ly (25 pc core)" if (r > 75.0 and r < 90.0) else ("%d ly (imaging)" % int(r) if (reach_registry != null and int(r) == 59) else "%d ly" % int(r)))))
				_overlay.draw_string(font, at + Vector2(4, -4), ring_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(ring_col.r, ring_col.g, ring_col.b, 0.92) if (is_326 or is_168 or is_far_outer) else Color(0.5, 0.6, 0.8, 0.8))
	if far_field and sim != null:
		var years_rem_v: Variant = field_value(sim.world, "journey.plan.years_left")
		if years_rem_v != null:
			var doom_r := FarFieldMapLod.doom_horizon_ly(float(years_rem_v))
			if doom_r > 20.0:
				var dpts := PackedVector2Array()
				var dvis := true
				for k in 97:
					var a := TAU * k / 96.0
					var dw := Starfield.galactic_to_world(Vector3(cos(a) * doom_r, sin(a) * doom_r, 0.0))
					if camera.is_position_behind(dw):
						dvis = false
						break
					dpts.append(camera.unproject_position(dw))
				if dvis:
					var dcol := Color(StapledonTheme.CORAL, 0.75)
					_overlay.draw_polyline(dpts, dcol, 1.5, true)
					var dat := Vector2(-1, -1)
					for p in dpts:
						if view.has_point(p) and p.y > dat.y:
							dat = p
					if dat.y >= 0.0:
						_overlay.draw_string(font, dat + Vector2(4, -4), "%.0f ly (causal horizon)" % doom_r, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(StapledonTheme.CORAL, 0.92))
	var taken: Array[Vector2] = [] # label spots already used (A/B pairs share a position)
	var boxes: Array[Rect2] = [] # drawn label boxes: a faint name never overlaps one (M1.7 eval: Luyten 726-8 A over Gliese 1)
	if not camera.is_position_behind(Vector3.ZERO):
		var sol := camera.unproject_position(Vector3.ZERO)
		_overlay.draw_circle(sol, 4.0, Color(1.0, 0.9, 0.5))
		if home_highlight:
			_overlay.draw_arc(sol, 11.0, 0.0, TAU, 40, Color(1.0, 0.9, 0.5), 2.0, true)
		_overlay.draw_string(font, sol + Vector2(8, -6), "Sol", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.9, 0.5))
		taken.append(sol)
		boxes.append(label_box(font, sol + Vector2(8, -6), "Sol", 15))
	var focus_index := selected_index
	if focus_index >= 0 and not camera.is_position_behind(world_pos(focus_index)):
		var sp := screen_position(focus_index)
		_overlay.draw_arc(sp, 11.0, 0.0, TAU, 40, Color(0.5, 0.85, 1.0), 2.0, true)
		_overlay.draw_string(font, sp + Vector2(14, 18), display_name(focus_index), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.6, 0.9, 1.0))
		taken.append(sp)
		boxes.append(label_box(font, sp + Vector2(14, 18), display_name(focus_index), 16))
	elif selected_reach_index >= 0 and reach_registry != null and selected_reach_index < reach_registry.count:
		var rw := reach_registry.world_position(selected_reach_index)
		if not camera.is_position_behind(rw):
			var sp := camera.unproject_position(rw)
			var is_pbin := reach_registry.is_probable_binary(selected_reach_index)
			var col := StapledonTheme.OCHRE_LIGHT if is_pbin else Color(0.5, 0.85, 1.0)
			_overlay.draw_arc(sp, 11.0, 0.0, TAU, 40, col, 2.0, true)
			if is_pbin:
				_overlay.draw_arc(sp, 15.0, 0.0, TAU, 40, Color(StapledonTheme.OCHRE_LIGHT, 0.65), 1.2, true)
			var rname := str(_names_by_id.get(selected_star_id, selected_star_id))
			var badge_txt := rname + ("  [probable binary]" if is_pbin else "")
			_overlay.draw_string(font, sp + Vector2(14, 18), badge_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
			taken.append(sp)
			boxes.append(label_box(font, sp + Vector2(14, 18), badge_txt, 14))
	var inspected := inspection_index()
	if inspected >= 0 and inspected != selected_index and not camera.is_position_behind(world_pos(inspected)):
		var at := screen_position(inspected)
		var amber := Color(.95,.82,.45)
		for part in range(0,12,2): _overlay.draw_arc(at,16.,TAU*part/12.,TAU*(part+1)/12.,8,amber,1.5,true)
		var label := "Inspecting: " + display_name(inspected)
		_overlay.draw_string(font,at+Vector2(18,-14),label,HORIZONTAL_ALIGNMENT_LEFT,-1,14,amber)
		taken.append(at)
		boxes.append(label_box(font,at+Vector2(18,-14),label,14))
	for i: int in names: # faint names for the other named stars, without overlaps
		var w := world_pos(i)
		if i == focus_index or camera.is_position_behind(w):
			continue
		var p := camera.unproject_position(w)
		var box := label_box(font, p + Vector2(6, -4), names[i], 12)
		if not view.has_point(p) or taken.any(func(q: Vector2) -> bool: return q.distance_to(p) < NAME_SPACING_PX) \
				or boxes.any(func(b: Rect2) -> bool: return b.intersects(box)):
			continue
		_overlay.draw_string(font, p + Vector2(6, -4), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.62, 0.68, 0.8, 0.75))
		taken.append(p)
		boxes.append(box)
	var route := route_points()
	var plan_media: Variant = field_value(sim.world, "journey.plan.media") if sim != null else null
	ism_layer.draw(_overlay, camera, func(v: Vector3) -> Vector3: return Starfield.galactic_to_world(v), IsmLayer.route_pieces(Starfield.world_to_galactic(route[0]), Starfield.world_to_galactic(route[1]), plan_media) if route.size() == 2 and plan_media is Array else [])
	earth_beams.draw_on(_overlay, camera, func(v: Vector3) -> Vector3: return Starfield.galactic_to_world(v))
	var finder_has_rows := not FinderOverlay.section_of(_last_view).is_empty() or not finder_overlay.synced_survey_detections().is_empty()
	if finder_has_rows and finder_toggle.button_pressed:
		var sel_host := str(catalogue[selected_index].get("id", "")) if selected_index >= 0 and selected_index < catalogue.size() else selected_star_id
		var swp: Variant = ship_world_pos()
		var ring_span := 326.1564 if (reach_registry != null and view_width_ly() > 110.0) else 81.5
		finder_overlay.draw_on(_overlay, camera, swp if swp != null else Vector3.ZERO, _candidate_world_pos, sel_host, ring_span)
	_draw_deep_sky_beacons(font, view, taken, boxes)
	if route.size()==2 and not camera.is_position_behind(route[0]) and not camera.is_position_behind(route[1]):
		_overlay.draw_dashed_line(camera.unproject_position(route[0]),camera.unproject_position(route[1]),Color(0.5,0.85,1.,.7),1.5,6.)
		_overlay.draw_string(font,camera.unproject_position(route[0])+Vector2(8,16),departure_label(),HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(.65,.8,1.))
		if in_transit():
			var end := camera.unproject_position(route[1])
			_overlay.draw_arc(end,9.,0.,TAU,32,Color(.4,1.,.65),1.5,true)
			_overlay.draw_string(font,end+Vector2(14,-12),"Destination: "+target_name(),HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(.4,1.,.65))
	var ship = ship_world_pos()
	if ship_marker_visible():
		var s := camera.unproject_position(ship)
		var diamond := PackedVector2Array([s + Vector2(0, -7), s + Vector2(6, 0), s + Vector2(0, 7), s + Vector2(-6, 0)])
		_overlay.draw_colored_polygon(diamond, Color(1.0, 0.55, 0.3))
		_overlay.draw_string(font, s + Vector2(8, -20), ship_location_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.6, 0.35))


func _active_deep_sky_leads() -> Array:
	var out: Array = []
	var seen := {}
	var sources: Array = []
	if not selected_custom_target.is_empty():
		sources.append(selected_custom_target)
	if not observation_selection.is_empty() and observation_selection.has("pos"):
		sources.append(observation_selection)
	for sd: Variant in finder_overlay.synced_survey_detections():
		if sd is Dictionary:
			sources.append(sd)
	if observation_panel != null and observation_panel.has_method("visible_sky_detections"):
		for od: Variant in observation_panel.call("visible_sky_detections"):
			if od is Dictionary:
				sources.append(od)
	for item_v: Variant in sources:
		if not (item_v is Dictionary):
			continue
		var item: Dictionary = item_v
		var sid := str(item.get("star_id", item.get("host", item.get("id", ""))))
		if sid.is_empty() or seen.has(sid):
			continue
		var wp: Variant = _candidate_world_pos(item)
		if wp == null or not (wp is Vector3):
			continue
		var dist_ly := float(item.get("distance_ly", (wp as Vector3).length()))
		var is_deep := dist_ly > FarFieldMapLod.REACH_BOUNDARY_LY or sid.begins_with("syn1:") or sid.begins_with("GAIA-DR4:") or sid.begins_with("DR4-")
		var is_selected := (not selected_custom_target.is_empty() and sid == str(selected_custom_target.get("star_id", selected_custom_target.get("id", ""))))
		if not is_deep and not is_selected:
			continue
		seen[sid] = true
		out.append(item)
	return out


func _pick_sky_beacon(click: Vector2) -> Dictionary:
	var best_lead: Dictionary = {}
	var best_d := PICK_RADIUS_PX * 1.45
	for b: Dictionary in drawn_sky_beacons:
		var sp: Vector2 = b.get("screen_pos", Vector2(INF, INF))
		var d := sp.distance_to(click)
		if d <= best_d:
			best_d = d
			best_lead = b.get("lead", {})
	if best_lead.is_empty():
		return {}
	var sid := str(best_lead.get("star_id", best_lead.get("id", "")))
	return {"source": "sky_lead", "index": -1, "id": sid, "lead": best_lead, "probable_binary": false, "destination": true}


func _draw_deep_sky_beacons(font: Font, view: Rect2, taken: Array[Vector2], boxes: Array[Rect2]) -> void:
	drawn_sky_beacons.clear()
	var leads := _active_deep_sky_leads()
	if leads.is_empty():
		return
	var finder_hosts := {}
	for fm: Variant in finder_overlay.drawn_marks:
		if fm is Dictionary:
			var fh := str((fm as Dictionary).get("host", ""))
			if not fh.is_empty():
				finder_hosts[fh] = true
	var sel_custom_id := str(selected_custom_target.get("star_id", selected_custom_target.get("id", "")))
	var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.0045)
	for lead: Dictionary in leads:
		var sid := str(lead.get("star_id", lead.get("host", lead.get("id", ""))))
		var is_sel := (not sel_custom_id.is_empty() and sid == sel_custom_id) or (selected_star_id != "" and sid == selected_star_id)
		# Keep local 25 pc view clean unless this deep-sky lead is actively selected or zoomed past 140 ly.
		if not is_sel and dist <= 140.0:
			continue
		if finder_hosts.has(sid) and not is_sel:
			continue
		var wp_v: Variant = _candidate_world_pos(lead)
		if wp_v == null or not (wp_v is Vector3):
			continue
		var wp := wp_v as Vector3
		if camera.is_position_behind(wp):
			continue
		var sp := camera.unproject_position(wp)
		if not view.grow(24.0).has_point(sp):
			continue
		var cls := FinderOverlay.classify_signal(lead)
		var col := StapledonTheme.MINT if cls == "bio" else (StapledonTheme.CORAL if cls == "dormant_bh" else StapledonTheme.OCHRE_LIGHT)
		var glyph := "★ BIO" if cls == "bio" else ("◉ DARK MASS" if cls == "dormant_bh" else "◈ TECH")
		# Vertical galactic-plane drop stem so 3D thin-disc height |z| reads clearly relative to z=0 rings.
		var gal := Starfield.world_to_galactic(wp)
		if absf(gal.z) > 12.0:
			var foot_w := Starfield.galactic_to_world(Vector3(gal.x, gal.y, 0.0))
			if not camera.is_position_behind(foot_w):
				var fp := camera.unproject_position(foot_w)
				_overlay.draw_line(sp, fp, Color(col, 0.36 if is_sel else 0.22), 1.2, true)
				_overlay.draw_circle(fp, 2.2, Color(col, 0.50))
		# Glowing beacon marker + pulsing ring + prominent target reticle when selected.
		var outer_r := (12.0 + 3.5 * pulse) if is_sel else (8.5 + 2.5 * pulse)
		_overlay.draw_arc(sp, outer_r, 0.0, TAU, 36, Color(col, 0.85 if is_sel else 0.58), 2.0 if is_sel else 1.4, true)
		_overlay.draw_circle(sp, 4.2 if is_sel else 3.2, col)
		if is_sel:
			_overlay.draw_arc(sp, outer_r + 5.5, 0.0, TAU, 40, Color(StapledonTheme.TEAL_LIGHT, 0.78), 1.5, true)
			_overlay.draw_line(sp + Vector2(-outer_r - 7.0, 0.0), sp + Vector2(-outer_r + 1.0, 0.0), Color(StapledonTheme.CREAM, 0.85), 1.4)
			_overlay.draw_line(sp + Vector2(outer_r - 1.0, 0.0), sp + Vector2(outer_r + 7.0, 0.0), Color(StapledonTheme.CREAM, 0.85), 1.4)
			_overlay.draw_line(sp + Vector2(0.0, -outer_r - 7.0), sp + Vector2(0.0, -outer_r + 1.0), Color(StapledonTheme.CREAM, 0.85), 1.4)
			_overlay.draw_line(sp + Vector2(0.0, outer_r - 1.0), sp + Vector2(0.0, outer_r + 7.0), Color(StapledonTheme.CREAM, 0.85), 1.4)
		var lbl_name := str(lead.get("label", lead.get("name", _names_by_id.get(sid, sid))))
		var dist_ly := float(lead.get("distance_ly", gal.length()))
		var callout := "%s · %s (%.0f ly)" % [glyph, lbl_name, dist_ly]
		var txt_pos := sp + Vector2(14.0, -8.0 if is_sel else 16.0)
		var txt_size := 13 if is_sel else 11
		var lbox := label_box(font, txt_pos, callout, txt_size)
		if is_sel or not boxes.any(func(b: Rect2) -> bool: return b.intersects(lbox)):
			_overlay.draw_string(font, txt_pos, callout, HORIZONTAL_ALIGNMENT_LEFT, -1, txt_size, col if is_sel else Color(col, 0.90))
			taken.append(sp)
			boxes.append(lbox)
		drawn_sky_beacons.append({
			"star_id": sid,
			"label": lbl_name,
			"signal_class": cls,
			"callout": callout,
			"distance_ly": dist_ly,
			"selected": is_sel,
			"screen_pos": sp,
			"lead": lead,
		})
