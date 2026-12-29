extends "res://tests/test_inner_outer_ui.gd"
## Shares the frame and cache test helpers. These checks cover optional
## illustrations and can run without loading the complete ship.

func _run() -> void:
	await test_w16_catalogue_plate_ids()
	await test_w16_both_formats()
	await test_w16_terminal_reasons()
	await test_w16_backstop_and_late_cache()
	await test_w16_relay_refusal_scope()
	print("arrival-illustration: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


# ---------------------------------------------------------------- W16-1 M4: shared plate lifecycle fixtures

class _AcceptBridge extends AiBridge:
	func request(_r: Dictionary) -> bool:
		return true


class _RejectBridge extends AiBridge:
	func request(_r: Dictionary) -> bool:
		return false


class _NoOpenRelay extends AiRelay:
	func open(_k: String, _p: String, _e: String, _f: Dictionary = {}) -> bool:
		return false


func _cls_id(slug: String) -> String:
	var stem := slug.substr(0, 18)
	while stem.ends_with("_"):
		stem = stem.left(-1)
	return "cls_%s_%s" % [stem, slug.sha256_text().substr(0, 8)]


func _sha_hex(b: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(b)
	return h.finish().hex_encode()


## Write a library blob plus its index line; returns the sha.
func _seed_blob(lib: String, entity_id: String, variant: String, ext: String, img: Image) -> String:
	var bytes := img.save_jpg_to_buffer(0.95) if ext == "jpg" else img.save_png_to_buffer()
	var sha := _sha_hex(bytes)
	DirAccess.make_dir_recursive_absolute(lib.path_join("blobs/" + sha.substr(0, 2)))
	var bf := FileAccess.open(lib.path_join("blobs/%s/%s.%s" % [sha.substr(0, 2), sha, ext]), FileAccess.WRITE)
	bf.store_buffer(bytes)
	bf.close()
	var ip := lib.path_join("index.ndjson")
	var idx := FileAccess.open(ip, FileAccess.READ_WRITE if FileAccess.file_exists(ip) else FileAccess.WRITE)
	idx.seek_end()
	idx.store_string(JSON.stringify({
		"key": {"kind": "plate", "entity_id": entity_id, "emotion": "-", "variant": variant, "age_stage": 0},
		"sha256": sha, "ext": ext, "mime": "image/jpeg" if ext == "jpg" else "image/png", "bytes": bytes.size(),
	}) + "\n")
	idx.close()
	return sha


func _plate_world(dir: String, bridge: AiBridge, relay_script: Variant = null) -> Dictionary:
	_remove_dir_recursive(dir)
	var lib := dir.path_join("ai_lib")
	DirAccess.make_dir_recursive_absolute(lib)
	var cache := AiCache.new()
	cache.library_dir = lib
	cache.load_layers()
	var relay: AiRelay = relay_script.new(bridge, cache) if relay_script != null else AiRelay.new(bridge, cache)
	relay.enabled = true
	relay.mode = "stub"
	var plate := OrbitalVisualPlate.new()
	plate.set_cache_dir(dir)
	root.add_child(plate)
	plate.set_ai_relay(relay)
	return {"dir": dir, "lib": lib, "cache": cache, "relay": relay, "plate": plate, "bridge": bridge}


func _ev_req(req: String, id: String, variant: String) -> Dictionary:
	return {"k": "ai_request", "req": req, "kind": "plate", "purpose": "plate",
		"key": {"kind": "plate", "entity_id": id, "emotion": "-", "age_stage": 0, "variant": variant}}


func _opens(intents: Array) -> Array:
	return intents.filter(func(i): return i is Dictionary and i.get("k") == "ai_open")


func _paint_state(plate: Object) -> String:
	var pr: Variant = plate.get("paint_request")
	return str(pr.get("state")) if pr != null else "missing"


func _paint_reason(plate: Object) -> String:
	var pr: Variant = plate.get("paint_request")
	return str(pr.get("reason")) if pr != null else "missing"


func _free_world(w: Dictionary) -> void:
	(w["plate"] as Node).queue_free()
	_remove_dir_recursive(str(w["dir"]))


# ---------------------------------------------------------------- M4.3

func test_w16_catalogue_plate_ids() -> void:
	var ppr: Variant = load("res://ui/plate_paint_request.gd") if ResourceLoader.exists("res://ui/plate_paint_request.gd") else null
	check("M4.3 PlatePaintRequest helper is registered", ppr != null)
	var re := RegEx.create_from_string("^(orb|cls)_[a-z0-9_]{1,18}_[0-9a-f]{8}$")
	var stars: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/starmap/stars.json")).get("stars", [])
	var names_by_id := {}
	for row in JSON.parse_string(FileAccess.get_file_as_string("res://data/starmap/names.json")).get("names", []):
		names_by_id[str(row.get("id", ""))] = str(row.get("name", ""))
	var owner_of := {}      # plate entity id -> the identity that produced it
	var counts := {}        # source -> rows enumerated
	var bad := []
	var collisions := []
	var regimes := ["technological", "biosphere", "pretech", "remnant"]
	var sources := {"stars.json": [], "sky detections": ["syn1:-41,38,-5:7c18a5b640", "syn1:54,-22,9:d4e219f803"],
		"long-slug pair": ["Kepler-452 Prime Exoplanet Alpha Candidate", "Kepler-452 Prime Exoplanet Beta Candidate"]}
	for st in stars:
		var sid := str(st.get("id", ""))
		sources["stars.json"].append(names_by_id.get(sid, sid))
	for src in sources:
		counts[src] = 0
		for nm in sources[src]:
			counts[src] += 1
			var slug := OrbitalVisualPlate.slugify(str(nm))
			var ids := {}
			for rg in regimes:
				ids[_orb_id(slug, rg)] = "%s|%s|orb" % [slug, rg]
			ids[_cls_id(slug)] = "%s|cls" % slug
			if ppr != null:
				for rg in regimes:
					if ppr.orbital_id(slug, rg) != _orb_id(slug, rg):
						bad.append("helper orbital drift %s %s" % [slug, rg])
				if ppr.closeup_id(slug) != _cls_id(slug):
					bad.append("helper close-up drift %s" % slug)
			for id in ids:
				if re.search(id) == null or id.length() > 31:
					bad.append(id)
				if owner_of.has(id) and owner_of[id] != ids[id]:
					collisions.append("%s: %s vs %s" % [id, owner_of[id], ids[id]])
				owner_of[id] = ids[id]
	# Two long slugs sharing their first 18 characters must still be told apart by the full-slug hash.
	var a := OrbitalVisualPlate.slugify(sources["long-slug pair"][0])
	var b := OrbitalVisualPlate.slugify(sources["long-slug pair"][1])
	var pair_ok: bool = a.substr(0, 18) == b.substr(0, 18) and a != b
	var pair_distinct: bool = ppr != null and ppr.orbital_id(a, "technological") != ppr.orbital_id(b, "technological") \
		and ppr.closeup_id(a) != ppr.closeup_id(b)
	var reach: ReachRegistry = ReachRegistry.load_default()
	if reach == null:
		print("M4.3 reach registry unavailable: %s (generated IDs not enumerated)" % ReachRegistry.last_error)
		counts["reach_100pc"] = 0
	else:
		counts["reach_100pc"] = reach.count
		for i in reach.count:
			var rslug := OrbitalVisualPlate.slugify(reach.id_of(i))
			for id in [_orb_id(rslug, "technological"), _cls_id(rslug)]:
				if re.search(id) == null:
					bad.append(id)
	print("M4.3 rows enumerated per source: %s" % JSON.stringify(counts))
	check("M4.3 catalogue plate IDs match the anchored grammar and the helper (%d bad)" % bad.size(), bad.is_empty() and ppr != null)
	check("M4.3 distinct sources never collide on a plate ID (%d collisions)" % collisions.size(), collisions.is_empty())
	check("M4.3 two long slugs with the same first 18 chars get distinct IDs (full slug hashed)", pair_ok and pair_distinct)
	check("M4.3 counted 5685 stars.json rows and both sky detections", int(counts["stars.json"]) == 5685 and int(counts["sky detections"]) == 2)
	await process_frame


# ---------------------------------------------------------------- M4.4

func test_w16_both_formats() -> void:
	var w := _plate_world("user://test_w16_formats", _AcceptBridge.new())
	var plate: OrbitalVisualPlate = w["plate"]
	var relay: AiRelay = w["relay"]
	var jpg := Image.create(64, 36, false, Image.FORMAT_RGB8)
	jpg.fill(Color(0.8, 0.2, 0.1))
	var png := Image.create(48, 27, false, Image.FORMAT_RGB8)
	png.fill(Color(0.1, 0.3, 0.9))
	var id := _orb_id("proxima_centauri", "technological")
	_seed_blob(str(w["lib"]), id, "0", "jpg", jpg)
	_seed_blob(str(w["lib"]), id, "1", "png", png)
	plate.set_scene("Proxima Centauri", "hip:70890", "technological", "arrival")
	var t1 := plate.get_current_texture()
	var px1 := t1.get_image().get_pixel(10, 10) if t1 != null else Color.BLACK
	var codex1 := OrbitalVisualPlate.cache_key("proxima_centauri", "technological", "arrival")
	check("M4.4 orbital loads a JPEG plate blob (size, colour, terminal state, Codex PNG copy)",
		plate.get_current_source() == "ai_codex" and t1 != null and t1.get_size() == Vector2(64, 36)
		and px1.r > 0.6 and px1.b < 0.35
		and FileAccess.file_exists(str(w["dir"]).path_join(codex1 + ".png"))
		and _opens(relay.take_intents()).is_empty() and _paint_state(plate) != "waiting")
	plate.set_scene("Proxima Centauri", "hip:70890", "technological", "biosphere_scan")
	var t2 := plate.get_current_texture()
	var px2 := t2.get_image().get_pixel(10, 10) if t2 != null else Color.BLACK
	check("M4.4 orbital loads a PNG plate blob (size, colour, Codex PNG copy)",
		plate.get_current_source() == "ai_codex" and t2 != null and t2.get_size() == Vector2(48, 27)
		and px2.b > 0.7 and px2.r < 0.3
		and FileAccess.file_exists(str(w["dir"]).path_join(OrbitalVisualPlate.cache_key("proxima_centauri", "technological", "biosphere_scan") + ".png")))
	_free_world(w)
	await process_frame


# ---------------------------------------------------------------- M4.5

func test_w16_terminal_reasons() -> void:
	var rows := [
		{"n": "ai_fallback expired", "via": "event", "reason": "expired"},
		{"n": "ai_fallback timeout", "via": "event", "reason": "timeout"},
		{"n": "ai_fallback service_down", "via": "event", "reason": "service_down"},
		{"n": "ai_fallback offline", "via": "event", "reason": "offline"},
		{"n": "ai_fallback no_key", "via": "event", "reason": "no_key"},
		{"n": "ai_fallback provider_error", "via": "event", "reason": "provider_error"},
		{"n": "bridge drop (relay cancel)", "via": "drop", "reason": "provider_error"},
		{"n": "relay local cancel offline", "via": "offline", "reason": "offline"},
		{"n": "relay local cancel no_key", "via": "no_key", "reason": "no_key"},
		{"n": "indexed sim refusal", "via": "refused", "reason": "ai_bad_key"},
		{"n": "open false", "via": "noopen", "reason": "not_sent"},
	]
	var id := _orb_id("proxima_centauri", "technological")
	var other := _orb_id("tau_ceti_e", "biosphere")
	var n := 0
	for row in rows:
		n += 1
		var via: String = row["via"]
		var bridge: AiBridge = _RejectBridge.new() if via == "drop" else _AcceptBridge.new()
		var w := _plate_world("user://test_w16_reason_%d" % n, bridge, _NoOpenRelay if via == "noopen" else null)
		var plate: OrbitalVisualPlate = w["plate"]
		var relay: AiRelay = w["relay"]
		plate.set_scene("Proxima Centauri", "hip:70890", "technological", "arrival")
		var intents := relay.take_intents()
		var label := "M4.5 %s" % row["n"]
		if via == "noopen":
			check(label + ": open==false ends the wait at once", _paint_state(plate) == "ended" and _paint_reason(plate) == row["reason"])
		else:
			check(label + ": one plate open queued and the view is waiting", _opens(intents).size() == 1 and _paint_state(plate) == "waiting")
			match via:
				"event":
					relay.on_events([_ev_req("7", id, "0")])
					relay.on_events([{"k": "ai_fallback", "req": "6", "reason": "provider_error"}])
					plate.poll_ai_cache()
					check(label + ": an unrelated outcome leaves waiting active", _paint_state(plate) == "waiting")
					relay.on_events([{"k": "ai_fallback", "req": "7", "reason": row["reason"]}])
				"drop", "offline", "no_key":
					relay.on_events([_ev_req("6", other, "0")])
					plate.poll_ai_cache()
					check(label + ": an unrelated cancelled request leaves waiting active", _paint_state(plate) == "waiting")
					if via == "offline":
						relay.mode = "off"
					elif via == "no_key":
						relay.keys = []
					relay.on_events([_ev_req("7", id, "0")])
				"refused":
					var ints := intents + [{"k": "ai_open", "kind": "text", "purpose": "archive", "entity_id": "archive"}]
					if relay.has_method("on_refused"):
						relay.call("on_refused", [{"i": 6, "reason": "ai_kind"}], ints, 5)
						plate.poll_ai_cache()
						check(label + ": a refusal of another intent leaves waiting active", _paint_state(plate) == "waiting")
						relay.call("on_refused", [{"i": 5, "reason": "ai_bad_key"}], ints, 5)
					else:
						check(label + ": relay exposes on_refused", false)
			plate.poll_ai_cache()
			check(label + ": the matching reason ends the wait (%s)" % row["reason"], _paint_state(plate) == "ended" and _paint_reason(plate) == row["reason"])
		check(label + ": Retry AI paint carries the reason, procedural stays, no extra opens",
			plate.paint_button.text.contains("Retry AI paint") and plate.paint_button.tooltip_text.contains(str(row["reason"]))
			and not plate.paint_button.disabled
			and plate.get_current_source().begins_with("procedural") and plate.get_current_texture() != null
			and _opens(relay.take_intents()).is_empty())
		_free_world(w)
		await process_frame


# ---------------------------------------------------------------- M4 relay refusal scope

## A refused plate `ai_open` reaches AiRelay.plate_notes through SimBridge._finish (the production
## wiring, not a direct call), and a refused `ai_open` of another kind for the same entity and
## variant adds no plate note. Added for the round-1 judge's survivors (kind guard, _finish hook).
func test_w16_relay_refusal_scope() -> void:
	var id := _orb_id("proxima_centauri", "technological")
	var relay := AiRelay.new(null, null)
	var portrait := {"k": "ai_open", "kind": "portrait", "purpose": "portrait", "entity_id": id, "context": {"variant": "0"}}
	relay.on_refused([{"i": 3, "reason": "ai_kind"}], [portrait], 3)
	check("W16 relay: a refused non-plate ai_open for the same entity and variant adds no plate note", relay.plate_notes.is_empty())
	var plate := {"k": "ai_open", "kind": "plate", "purpose": "plate", "entity_id": id, "context": {"stage": "first_exchange", "variant": "0"}}
	var sim := SimBridge.new()
	sim.ai_relay = relay
	sim.relay_from = 2
	sim.relay_intents = [portrait, plate]
	sim.state = {"type": "state", "status": "ok", "tick": 1, "changes": {}, "refused": [{"i": 3, "reason": "ai_bad_key"}], "events": []}
	var ok := sim._finish(1)
	var note: Dictionary = relay.plate_notes[0] if relay.plate_notes.size() == 1 else {}
	check("W16 relay: SimBridge._finish hands a refused plate ai_open to the relay, scoped to that intent",
		ok and relay.plate_notes.size() == 1 and str(note.get("type", "")) == "refused" and str(note.get("entity_id", "")) == id
		and str(note.get("variant", "")) == "0" and str(note.get("reason", "")) == "ai_bad_key")
	await process_frame


# ---------------------------------------------------------------- M4.6 and M4.7

func test_w16_backstop_and_late_cache() -> void:
	var id := _orb_id("proxima_centauri", "technological")
	var clock := [1000]
	var w := _plate_world("user://test_w16_late", _AcceptBridge.new())
	var plate: OrbitalVisualPlate = w["plate"]
	var relay: AiRelay = w["relay"]
	var pr: Variant = plate.get("paint_request")
	if pr != null:
		pr.set("now_fn", func() -> int: return clock[0])
	plate.set_scene("Proxima Centauri", "hip:70890", "technological", "arrival")
	check("M4.6 the open queued one plate request", _opens(relay.take_intents()).size() == 1)
	var dl := AiBridge.TIMEOUT_MS["plate"]
	check("M4.7 orbital deadline is open + AiBridge.TIMEOUT_MS[plate]",
		pr != null and int(pr.get("deadline_ms")) - int(pr.get("open_ms")) == dl and dl == 120000)
	clock[0] = 1000 + dl - 1
	plate.poll_ai_cache()
	check("M4.6 deadline-1 (no req id assigned yet) still waits", _paint_state(plate) == "waiting")
	clock[0] = 1000 + dl
	plate.poll_ai_cache()
	check("M4.6 at the deadline the local backstop ends the wait: timeout", _paint_state(plate) == "ended" and _paint_reason(plate) == "timeout")
	var jpg := Image.create(64, 36, false, Image.FORMAT_RGB8)
	jpg.fill(Color(0.8, 0.2, 0.1))
	var sha := _seed_blob(str(w["lib"]), id, "0", "jpg", jpg)
	relay.on_events([_ev_req("7", id, "0"), {"k": "ai_accepted", "req": "7", "kind": "plate", "sha256": sha}])
	check("M4.6 a late success does not promote on poll", not plate.poll_ai_cache() and plate.get_current_source().begins_with("procedural"))
	plate.set_scene("Proxima Centauri", "hip:70890", "technological", "arrival")
	check("M4.6 same-view refresh keeps the procedural texture and opens nothing",
		plate.get_current_source().begins_with("procedural") and _opens(relay.take_intents()).is_empty())
	plate.set_scene("Proxima Centauri", "hip:70890", "technological", "biosphere_scan")
	relay.take_intents()
	plate.set_scene("Proxima Centauri", "hip:70890", "technological", "arrival")
	check("M4.6 reopening the same key still waits for Retry", plate.get_current_source().begins_with("procedural") and plate.paint_button.text.contains("Retry AI paint"))
	relay.mode = "off"
	plate.paint_button.pressed.emit()
	check("M4.6 Retry repaints from the cache (even with live off) and opens nothing",
		plate.get_current_source() == "ai_codex" and _opens(relay.take_intents()).is_empty())
	_free_world(w)
	await process_frame

	# A cache miss: Retry opens exactly one new request.
	clock[0] = 5000
	var w2 := _plate_world("user://test_w16_late_miss", _AcceptBridge.new())
	var p2: OrbitalVisualPlate = w2["plate"]
	var r2: AiRelay = w2["relay"]
	var pr2: Variant = p2.get("paint_request")
	if pr2 != null:
		pr2.set("now_fn", func() -> int: return clock[0])
	p2.set_scene("Proxima Centauri", "hip:70890", "technological", "arrival")
	r2.take_intents()
	clock[0] = 5000 + dl
	p2.poll_ai_cache()
	p2.paint_button.pressed.emit()
	var again := _opens(r2.take_intents())
	check("M4.6 Retry on a cache miss opens exactly one plate request with the canonical key",
		again.size() == 1 and str(again[0].get("kind")) == "plate" and str(again[0].get("entity_id")) == id and _paint_state(p2) == "waiting")
	_free_world(w2)

	# M4.7 with a req id assigned, both edges of the shared deadline.
	clock[0] = 9000
	var w3 := _plate_world("user://test_w16_edges", _AcceptBridge.new())
	var p3: OrbitalVisualPlate = w3["plate"]
	var r3: AiRelay = w3["relay"]
	var pr3: Variant = p3.get("paint_request")
	if pr3 != null:
		pr3.set("now_fn", func() -> int: return clock[0])
	p3.set_scene("Proxima Centauri", "hip:70890", "technological", "arrival")
	r3.on_events([_ev_req("9", id, "0")])
	clock[0] = 9000 + dl - 1
	p3.poll_ai_cache()
	var waiting_before := _paint_state(p3) == "waiting"
	clock[0] = 9000 + dl
	p3.poll_ai_cache()
	check("M4.7 with a req id: waits at deadline-1, times out at the deadline", waiting_before and _paint_reason(p3) == "timeout")
	_free_world(w3)
	await process_frame
