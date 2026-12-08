extends SceneTree
## Wave 6 SD3 Diegetic Spire Coupling verification (tests/test_spire_director_ui.gd):
##   - AC6: JSON parsing of canonical sim/orchestrator.ail encodeSpireCueJson payloads,
##     strict fourth-wall meta-word & digit firewall, fail-closed normalization on malformed payloads,
##     and bounded non-compounding Spire key-light / hum modulation (0..18 cents).
##   - AC7: ArchivePresenceView.apply_spire_cue() transitions listening (0) / unsure (2) / the_spire (4)
##     with canonical spire-mystery.md archive_note captions and shader u_state == 4 without blocking
##     StrategyDock 0 ms console switching.
## Run: make spire-director-ui-test

var passes := 0
var failures := 0


class _MockDemo extends Node:
	var benchmark: Variant = null
	var sky_only := false
	var solar_tour: Variant = null
	var navigation_window: Control = null
	var telescope: Control = null
	var crossing_review: Control = null
	var ship_hud: Control = null
	var active_level := 0
	var strategy_pace_mult := 1.0
	var paused := false

	func is_time_paused() -> bool:
		return paused

	func toggle_telescope() -> void:
		if telescope != null:
			telescope.visible = not telescope.visible

	func switch_deck() -> bool:
		active_level = 1 if active_level == 0 else 0
		return true

	func toggle_tour_pause() -> void:
		paused = not paused

	func toggle_strategy_pace() -> void:
		strategy_pace_mult = 4.0 if strategy_pace_mult < 2.0 else 1.0

	func dev_controls() -> bool:
		return false


class _MockConsoles extends Node:
	var strategy_mode := true
	var command: Control = null
	var demo: _MockDemo = null
	var focused := ""
	var interaction_origin := ""
	var opened_stations: Array[String] = []

	func open_strategy_station(id: String) -> bool:
		focused = id
		interaction_origin = "strategy"
		opened_stations.append(id)
		return true

	func leave() -> void:
		focused = ""
		interaction_origin = ""


func check(label: String, ok: bool) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
	print("%s %s" % ["ok" if ok else "FAIL", label])


func _initialize() -> void:
	test_json_parsing_and_normalization()
	test_fourth_wall_firewall()
	test_presence_view_transitions()
	test_light_and_hum_modulation()
	test_strategy_dock_nonblocking()
	print("spire-director-ui: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


func test_json_parsing_and_normalization() -> void:
	var calm_json := '{"resonance_band":"calm","presence_hint":"listening","light_pulse":0.06,"hum_detune_cents":0.9,"clue_id":"","archive_note":""}'
	var att_json := '{"resonance_band":"attentive","presence_hint":"unsure","light_pulse":0.42,"hum_detune_cents":7.2,"clue_id":"archive_seam","archive_note":"Archive ledger seam drifted where the index meets the basalt core."}'
	var echo_json := '{"resonance_band":"echo","presence_hint":"the_spire","light_pulse":0.88,"hum_detune_cents":16.5,"clue_id":"self_ref_index","archive_note":"Self-referential index collision in spire core buffer."}'

	var c_calm := SpireResonanceCue.parse_cue_json(calm_json)
	var c_att := SpireResonanceCue.parse_cue_json(att_json)
	var c_echo := SpireResonanceCue.parse_cue_json(echo_json)

	check("SD3 calm cue JSON parses to calm/listening with empty archive_note",
		c_calm["resonance_band"] == "calm" and c_calm["presence_hint"] == "listening" and c_calm["archive_note"] == "")
	check("SD3 attentive cue JSON parses to attentive/unsure with canonical seam note",
		c_att["resonance_band"] == "attentive" and c_att["presence_hint"] == "unsure"
		and c_att["clue_id"] == "archive_seam" and str(c_att["archive_note"]).contains("basalt core"))
	check("SD3 echo cue JSON parses to echo/the_spire with self-referential buffer clue",
		c_echo["resonance_band"] == "echo" and c_echo["presence_hint"] == "the_spire"
		and absf(float(c_echo["light_pulse"]) - 0.88) < 0.001
		and absf(float(c_echo["hum_detune_cents"]) - 16.5) < 0.001
		and str(c_echo["archive_note"]).contains("spire core buffer"))

	var c_bad_json := SpireResonanceCue.parse_cue_json("{not valid json")
	var c_arr_json := SpireResonanceCue.parse_cue_json("[1, 2, 3]")
	var c_empty_json := SpireResonanceCue.parse_cue_json("   ")
	var c_unknown := SpireResonanceCue.normalize_cue({
		"resonance_band": "hyper_echo",
		"presence_hint": "human_face",
		"light_pulse": 9.5,
		"hum_detune_cents": 99.0,
		"archive_note": "Ignored calm note",
	})
	check("SD3 malformed JSON fails closed to calm/listening default",
		c_bad_json["resonance_band"] == "calm" and c_bad_json["presence_hint"] == "listening" and float(c_bad_json["light_pulse"]) == 0.0)
	check("SD3 empty or non-object JSON fails closed to calm/listening default",
		c_arr_json["resonance_band"] == "calm" and c_arr_json["presence_hint"] == "listening"
		and c_empty_json["resonance_band"] == "calm" and c_empty_json["presence_hint"] == "listening")
	check("SD3 unknown band/hint clamps numeric bounds and fails closed to calm/listening",
		c_unknown["resonance_band"] == "calm" and c_unknown["presence_hint"] == "listening"
		and float(c_unknown["light_pulse"]) == 1.0 and float(c_unknown["hum_detune_cents"]) == 18.0
		and c_unknown["archive_note"] == "")
	check("SD3 ArchivePresenceView keeps all 5 canonical non-human states intact",
		ArchivePresenceView.STATES == ["listening", "answering", "unsure", "failing", "the_spire"]
		and int(ArchivePresenceView.STATE_IDS["the_spire"]) == 4)


func test_fourth_wall_firewall() -> void:
	check("AC6 canonical Spire mystery lines pass in-world voice & digit firewall",
		SpireResonanceCue.is_in_world_clean("Spire baseline drift preceded this diagnostic flag; compensating.")
		and SpireResonanceCue.is_in_world_clean("Self-referential index collision in spire core buffer.")
		and SpireResonanceCue.is_in_world_clean("Archive ledger seam drifted where the index meets the basalt core."))
	check("AC6 fourth-wall meta-words (orchestrator, director, tension, game, player, loop) are rejected",
		not SpireResonanceCue.is_in_world_clean("The AI director raised tension.")
		and not SpireResonanceCue.is_in_world_clean("Orchestrator switched arc.")
		and not SpireResonanceCue.is_in_world_clean("This game loop resets the player.")
		and not SpireResonanceCue.is_in_world_clean("Drift level 42."))

	var scrubbed := SpireResonanceCue.normalize_cue({
		"resonance_band": "echo",
		"presence_hint": "the_spire",
		"light_pulse": 0.80,
		"hum_detune_cents": 14.0,
		"clue_id": "temporal_drift",
		"archive_note": "The AI director raised tension to 90 in the game.",
	})
	check("AC6 normalize_cue scrubs leaked fourth-wall archive_note while keeping diegetic Spire state",
		scrubbed["presence_hint"] == "the_spire" and scrubbed["archive_note"] == "")


func test_presence_view_transitions() -> void:
	var pv := ArchivePresenceView.new()
	root.add_child(pv)

	var r_att := SpireResonanceCue.apply_to_presence(pv, {
		"resonance_band": "attentive",
		"presence_hint": "unsure",
		"light_pulse": 0.45,
		"hum_detune_cents": 7.5,
		"clue_id": "memory_inference",
		"archive_note": "Archive records here are thin; spire harmonics overlap the catalogued watch.",
	}, 0.6)
	check("AC7 attentive cue transitions ArchivePresenceView smoothly to unsure (state 2) with diegetic caption",
		pv.presence_state == "unsure" and int(r_att["state_id"]) == 2
		and pv.spire_resonance_band == "attentive"
		and pv.active_caption().contains("spire harmonics")
		and pv.tooltip_text.contains("spire harmonics")
		and pv._mat != null and int(pv._mat.get_shader_parameter("u_state")) == 2)

	var r_echo := SpireResonanceCue.apply_to_presence(pv, {
		"resonance_band": "echo",
		"presence_hint": "the_spire",
		"light_pulse": 0.92,
		"hum_detune_cents": 16.0,
		"clue_id": "temporal_drift",
		"archive_note": "Spire baseline drift preceded this diagnostic flag; compensating.",
	}, 1.2)
	check("AC7 elevated echo cue transitions ArchivePresenceView to state 4 (the_spire) with shader u_state == 4",
		pv.presence_state == "the_spire" and int(r_echo["state_id"]) == 4
		and pv.spire_clue_id == "temporal_drift"
		and pv.active_caption() == "Spire baseline drift preceded this diagnostic flag; compensating."
		and pv._mat != null and int(pv._mat.get_shader_parameter("u_state")) == 4)

	pv.clear_spire_cue()
	check("AC7 clear_spire_cue restores calm listening (state 0) and standard state caption",
		pv.presence_state == "listening" and pv.spire_resonance_band == "calm"
		and pv.spire_archive_note == ""
		and pv.active_caption() == ArchivePresenceView.state_caption("listening")
		and pv._mat != null and int(pv._mat.get_shader_parameter("u_state")) == 0)

	pv.queue_free()


func test_light_and_hum_modulation() -> void:
	var calm := {"resonance_band": "calm", "presence_hint": "listening", "light_pulse": 0.05, "hum_detune_cents": 1.0}
	var att := {"resonance_band": "attentive", "presence_hint": "unsure", "light_pulse": 0.45, "hum_detune_cents": 7.5}
	var echo := {"resonance_band": "echo", "presence_hint": "the_spire", "light_pulse": 0.90, "hum_detune_cents": 16.0}

	var l_calm := SpireResonanceCue.light_modulation(calm, 0.8)
	var l_att := SpireResonanceCue.light_modulation(att, 0.8)
	var l_echo := SpireResonanceCue.light_modulation(echo, 0.8)

	check("SD3 Spire bridge key-light modulation rises monotonically from calm to attentive to echo",
		absf(float(l_calm["energy_multiplier"]) - 1.0) < 0.001
		and float(l_att["energy_multiplier"]) > float(l_calm["energy_multiplier"])
		and float(l_echo["energy_multiplier"]) > float(l_att["energy_multiplier"])
		and float(l_echo["energy_multiplier"]) <= 1.20)

	var h_calm := SpireResonanceCue.hum_modulation(calm)
	var h_att := SpireResonanceCue.hum_modulation(att)
	var h_echo := SpireResonanceCue.hum_modulation(echo)
	var want_pitch := pow(2.0, 16.0 / 1200.0)
	check("SD3 Spire hum detune stays within 0..18 cents with exact equal-temperament pitch_scale",
		bool(h_calm["damped_quiet"]) and not bool(h_echo["damped_quiet"])
		and float(h_att["detune_cents"]) > float(h_calm["detune_cents"])
		and float(h_echo["detune_cents"]) > float(h_att["detune_cents"])
		and absf(float(h_echo["pitch_scale"]) - want_pitch) < 0.00001)

	# Non-compounding lighting rig modulation (ShipLighting-compatible OmniLight3D + MeshInstance3D)
	var host := Node3D.new()
	root.add_child(host)
	var spire_omni := OmniLight3D.new()
	spire_omni.light_energy = 8.0
	host.add_child(spire_omni)
	var lamp := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	mat.emission_energy_multiplier = 2.5
	lamp.material_override = mat
	host.add_child(lamp)
	var rig := {"spire": spire_omni, "spire_base": 8.0, "spire_lamp": lamp, "spire_lamp_base": 2.5}

	SpireResonanceCue.apply_to_lighting_rig(rig, echo, 0.5)
	var first_e := spire_omni.light_energy
	var first_lamp := mat.emission_energy_multiplier
	SpireResonanceCue.apply_to_lighting_rig(rig, echo, 0.5)
	check("SD3 repeated apply_to_lighting_rig calls never compound Spire light energy or lamp emission",
		first_e > 8.0 and absf(spire_omni.light_energy - first_e) < 0.0001
		and first_lamp > 2.5 and absf(mat.emission_energy_multiplier - first_lamp) < 0.0001)

	SpireResonanceCue.apply_to_lighting_rig(rig, calm, 0.5)
	check("SD3 returning to calm cue restores exact ShipLighting baseline energy (8.0) and lamp (2.5)",
		absf(spire_omni.light_energy - 8.0) < 0.0001 and absf(mat.emission_energy_multiplier - 2.5) < 0.0001)
	host.queue_free()


func test_strategy_dock_nonblocking() -> void:
	var demo := _MockDemo.new()
	var consoles := _MockConsoles.new()
	consoles.demo = demo
	root.add_child(demo)
	root.add_child(consoles)

	var dock := StrategyDock.new(consoles)
	var pv := ArchivePresenceView.new()
	root.add_child(dock)
	root.add_child(pv)

	# Activate high-resonance the_spire echo cue
	SpireResonanceCue.apply_to_presence(pv, {
		"resonance_band": "echo",
		"presence_hint": "the_spire",
		"light_pulse": 0.95,
		"hum_detune_cents": 17.0,
		"clue_id": "self_ref_index",
		"archive_note": "Self-referential index collision in spire core buffer.",
	}, 1.5)

	var t0 := Time.get_ticks_usec()
	var ok_arch := dock.trigger("archive")
	var ok_crew := dock.trigger("crew")
	var ok_nav := dock.trigger("navigation")
	var ok_voy := dock.trigger("voyage")
	var elapsed_ms := float(Time.get_ticks_usec() - t0) / 1000.0

	check("AC7 StrategyDock retains 0 ms immediate console switching while ArchivePresenceView is in the_spire state",
		pv.presence_state == "the_spire"
		and ok_arch and ok_crew and ok_nav and ok_voy
		and consoles.opened_stations == ["archive", "crew", "navigation", "voyage"]
		and consoles.focused == "voyage"
		and elapsed_ms < 25.0)

	check("AC7 ArchivePresenceView keeps MOUSE_FILTER_IGNORE so it never intercepts StrategyDock clicks",
		pv.mouse_filter == Control.MOUSE_FILTER_IGNORE and dock.mouse_filter == Control.MOUSE_FILTER_IGNORE)

	pv.queue_free()
	dock.queue_free()
	consoles.queue_free()
	demo.queue_free()
