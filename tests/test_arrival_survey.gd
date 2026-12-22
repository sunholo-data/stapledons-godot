extends SceneTree
## A live planet model is neither a biosignature nor a conversation.

class Host extends Node:
	var exoplanet_arrival_view := ExoplanetArrivalView.new()
	var sky_world: Dictionary = {}

var passed := 0
var failed := 0

func check(label: String, ok: bool) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL ", label)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var a := "CNS5:3627"
	var name := "Alpha Centauri A"
	var giant := {"id":"acen-a-b", "name":name+" b", "host_id":a, "radius_earth":11.77, "prov":"candidate", "hab":"not_habitable"}
	var small := {"id":"acen-a-c", "name":name+" c", "host_id":a, "radius_earth":1.2, "prov":"synthesised", "hab":"habitable"}
	var other := {"id":"acen-b-d", "host_id":"CNS5:other", "name":"Neighbour", "radius_earth":0.97, "hab":"habitable"}
	var world := {"worlds":{"system":[other,giant,small]}, "evidence":{"candidates":[
		{"id":"other", "name":name+" analogue", "host":"other", "kind":"technosignature"},
		{"id":"acen-a-c", "host":a, "signals":["o2_ch4"]},
		{"id":"acen-a-b", "host":a, "signals":["planet"]}
	]}}
	var spec := ExoplanetArrivalView.derive_arrival_spec(world,a,name,424246)
	check("arrival excludes the neighbouring host and a substring match", spec.planet_id == giant.id and spec.regime == "gas_giant")
	check("the reason for candidate is distinct from biological evidence", spec.get("prov") == "candidate" and spec.get("evidence_kind") == "planet")
	var sibling := ExoplanetArrivalView.derive_arrival_spec(world,a,name,424246,small.id)
	check("a distant reading is not a detection made on arrival", ExoplanetArrivalView.Survey.finding(sibling).begins_with("Earlier light"))
	check("the selected sibling keeps its own observations", sibling.planet_id == small.id and sibling.evidence_kind == "bio" and sibling.regime != "biosphere")
	world["civic"] = {"contact":{"orbital_survey":[{"host_id":a,"body_id":small.id,"signals":["leakage"]}],"carrier_host_id":a,"carrier_body_id":small.id}}
	var source := ExoplanetArrivalView.derive_arrival_spec(world,a,name,424246)
	check("the local receiver points to the specific body",source.planet_id == small.id and source.evidence_kind == "carrier" and source.regime != "technosignature")
	var same_host := ExoplanetArrivalView.derive_arrival_spec(world,a,name,424246,giant.id)
	check("the signal stays off the giant at the same star",same_host.planet_id == giant.id and same_host.evidence_kind == "planet")
	world.erase("civic")
	var another := world.duplicate(true)
	another.worlds.system = [small]
	another.evidence.candidates = []
	var neutral := ExoplanetArrivalView.derive_arrival_spec(another,a,name)
	check("habitable zone alone has no proof of life", neutral.regime != "biosphere" and neutral.get("evidence_kind") == "none")
	var random_life := false
	for i in 64:
		var empty := ExoplanetArrivalView.derive_arrival_spec({},a,name,i)
		if empty.get("regime","") in ["technosignature","biosphere","remnant"]: random_life = true
	check("an unresolved system cannot generate a city, biosphere or ruins", not random_life)
	var host := Host.new()
	root.add_child(host)
	host.sky_world = world
	var exo := host.exoplanet_arrival_view
	host.add_child(exo)
	var inspector := BodyCloseUpInspector.new()
	root.add_child(inspector)
	exo.configure_regime("gas_giant",1568231086,name+" b",giant.id,Vector3(0.246,0.103,-0.964),Vector3(0.698,-0.012,-0.716),Vector3.UP,5772.0,a)
	exo.advance(17.25)
	check("open live inspection", inspector.open_body(exo.target_descriptor(),host))
	await process_frame
	check("actual sun, axis and starting spin", inspector._sun_dir_world.is_equal_approx(exo.sun_dir_world) and is_equal_approx(inspector._spin_angle, exo.rotation_angle) and inspector._exo_mat.get_shader_parameter("body_basis").is_equal_approx(exo._body_basis()))
	check("default view is along the bridge line of sight", (-inspector.closeup_camera.global_basis.z).dot(exo.direction_world) > 0.999)
	check("rings present and given the same tilt", inspector.current_spec.has_ring and inspector._exo_mat.get_shader_parameter("has_ring"))
	check("the default extra image is the surface map, with no pending request",inspector.vista_texture_rect.texture == exo.albedo_tex and inspector.vista_source == "model" and inspector.paint_request.state == PlatePaintRequest.STATE_IDLE)
	inspector.day_side_button.pressed.emit()
	check("day side moves the camera with no change in sunlight", inspector.closeup_camera.global_basis.z.dot(exo.sun_dir_world)>0.98 and inspector._sun_dir_world.is_equal_approx(exo.sun_dir_world))
	inspector.reset_view()
	check("reset returns to bridge phase",(-inspector.closeup_camera.global_basis.z).dot(exo.direction_world)>0.999)
	exo.advance(8.5)
	inspector.advance(8.5)
	check("still the same face when time advances", is_equal_approx(inspector._spin_angle, exo.rotation_angle))
	inspector.close()
	inspector.open_body({"kind":"exoplanet","target_id":a,"id":small.id,"name":small.name,"regime":"rocky_barren","seed":44},host)
	check("examining a second body does not borrow the first one's rings or skin", inspector.current_spec.regime == "rocky_barren" and not inspector.current_spec.has_ring)
	inspector.queue_free()
	host.queue_free()
	await process_frame
	print("arrival-survey: %d passed, %d failures" % [passed, failed])
	quit(1 if failed else 0)
