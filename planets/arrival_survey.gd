extends RefCounted
## Join observed rows by identity. This is a presentation projection of the public
## snapshot. Only the local receiver in the simulation authorises a conversation.

static func _matching(rows: Variant, host: String, local := false) -> Array[Dictionary]:
	var selected: Array[Dictionary] = []
	if rows is Array:
		for row: Variant in rows:
			if not row is Dictionary:
				continue
			# Before 2.23 physical rows were local but did not carry a host.
			var owner := str(row.get("host_id", row.get("host", row.get("star_id", host if local else ""))))
			if owner == host:
				selected.append(row)
	return selected


static func _body(rows: Array[Dictionary], id: String) -> Dictionary:
	for row in rows:
		if str(row.get("body_id", row.get("id", ""))) == id:
			return row
	return {}


static func _signals(row: Dictionary) -> Array:
	var result: Array = row.signals.duplicate() if row.get("signals") is Array else []
	if row.get("spectrum") is Dictionary:
		for line: Variant in row.spectrum.get("lines", []):
			if line is Dictionary and line.get("fired", false) and line.get("id") in ["o2", "ch4", "edge"]:
				if line.id not in result:
					result.append(line.id)
	return result


static func describe(world: Dictionary, host: String, preferred_id: String) -> Dictionary:
	var worlds: Dictionary = world.worlds if world.get("worlds") is Dictionary else {}
	var local: Array[Dictionary] = _matching(worlds.get("system"), host, true)
	var planned: Variant = world.get("journey", {}).get("plan") if world.get("journey") is Dictionary else null
	var same_target := planned is Dictionary and planned.get("target") is Dictionary and str(planned.target.get("id","")) == host
	if local.is_empty() and (same_target or not worlds.has("system")):
		local = _matching(worlds.get("target"), host, true)
	var evidence: Dictionary = world.evidence if world.get("evidence") is Dictionary else {}
	var candidates := _matching(evidence.get("candidates"), host)
	var contact: Dictionary = {}
	if world.get("civic") is Dictionary and world.civic.get("contact") is Dictionary:
		contact = world.civic.contact
	var readings := _matching(contact.get("orbital_survey"), host)
	var carrier_id := str(contact.get("carrier_body_id", "")) if str(contact.get("carrier_host_id", "")) == host else ""
	# Never assign evidence from one planet to a more photogenic neighbour.
	var planet := _body(local, preferred_id)
	if planet.is_empty() and not carrier_id.is_empty():
		planet = _body(local, carrier_id)
	if planet.is_empty() and not readings.is_empty():
		planet = _body(local, str(readings.front().get("body_id", "")))
	if planet.is_empty() and not local.is_empty():
		planet = local.front()
	var id := str(planet.get("id", preferred_id))
	if id.is_empty() and not candidates.is_empty() and not worlds.has("system"):
		id = str(candidates.front().get("id", ""))
	var historical := _body(candidates, id)
	var here := _body(readings, id)
	var signals := _signals(here if not here.is_empty() else historical)
	var kind := "none"
	if not carrier_id.is_empty() and carrier_id == id:
		kind = "carrier"
	elif signals.has("leakage") or signals.has("beacon"):
		kind = "radio"
	elif signals.has("o2") or signals.has("o2_ch4") or signals.has("ch4") or signals.has("red_edge") or signals.has("edge"):
		kind = "bio"
	elif signals.has("planet") or str(planet.get("prov", "")) in ["measured", "candidate"]:
		kind = "planet"
	var result := {
		"planet_id": id, "planet_name": str(planet.get("name", historical.get("name",""))),
		"prov": str(planet.get("prov", "unknown")), "evidence_kind": kind,
		"signals": signals, "local_reading": not here.is_empty(), "planet": planet,
		"unresolved": worlds.has("system") and planet.is_empty()
	}
	# Standalone art previews can still ask explicitly for a particular model.
	if not worlds.has("system") and historical.get("kind") in ["technosignature","remnant","biosphere"]:
		result["preview"] = historical.kind
	return result


static func provenance(prov: String) -> String:
	match prov:
		"candidate": return "Planet candidate · orbit unconfirmed"
		"measured": return "Catalogued planet"
		"synthesised": return "Modelled planet"
	return "Planet model"


static func finding(survey: Dictionary) -> String:
	match survey.get("evidence_kind", ""):
		"carrier": return "Radio carrier detected"
		"radio": return "Earlier radio detection · no local carrier"
		"bio":
			var lines := PackedStringArray()
			for sig: Variant in survey.get("signals", []):
				var line: String = {"o2_ch4":"O₂ + CH₄","o2":"O₂","ch4":"CH₄","edge":"red edge","red_edge":"red edge"}.get(sig, "")
				if not line.is_empty() and line not in lines:
					lines.append(line)
			var source := "" if survey.get("local_reading",false) else "Earlier light · "
			return "%s%s · possible biosignature" % [source,", ".join(lines)]
	return "No evidence of life or a transmitter"
