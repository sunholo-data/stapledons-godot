extends SceneTree
## Streaming audit: reconstruct bindings from their contracts, never from shown text.
var failures := 0
var count := 0
var checks := 0
var lore_checks := 0
var phases := {}
var news_checks := 0
var settled_news := 0
var mode := ""
var world := {}
var state_file: FileAccess
var fallback := false
var mismatches := 0
var unbound := 0
var missing := 0
var accepted := {}
var kinds := {}
var ai_failures := 0
var known_entries: Array = []
var known_hits := {}
var known_kinds := {}
var new_findings := 0
var stale_entries := 0
var digits := RegEx.create_from_string("[0-9]+(?:\\.[0-9]+)?")
var key_label := RegEx.create_from_string("\\[[0-9]\\]")
# The stage 4 directive names the telescope's two listens. The numbers are fixed wording
# (sim/prologue_tutorial.ail), not values, so exactly this phrase is copy, at stage 4 only.
const STAGE4_LISTENS := "1-hr or 30-day listen"
# D-181: the only digits allowed in the copy of a dispatch, spotlight or prologue binding, each in
# its own node. The numbers are fixed wording, not values.
const COPY_WORDS := {"TickerTitle": "[F6]", "EventChoicesHeading": "CHOOSE 1 OF ", "DiscoverySpotlightLabel": "abiotic O2 ambiguity"}
const COPY_NODES := ["TickerTitle", "TickerUnreadBadge", "EventChoicesHeading", "DiscoverySpotlightLabel", "EmergenceEyebrow", "EmergenceNarrative", "EmergenceSituation"]
const COPY_FAMILIES := ["client.dispatch.", "client.map.spotlight.", "client.prologue."]
const PROLOGUE_SOURCE := "res://sim/prologue_tutorial.ail"
var prologue_copy := {} # stage id -> {"body", "situation"}: the literals of that stage's block in PROLOGUE_SOURCE
var generated_segment := RegEx.create_from_string("^@([^/@]+)@[0-9]+$")
const PROLOGUE_STAGES := [
	"stage1_ergosphere_emergence",
	"stage2_earth_hail_comms",
	"stage3_meet_crew_and_town",
	"stage4_bow_sky_survey",
	"stage5_first_course_commit",
	"stage6_campaign_compass",
]
# Context-only client paths with no frame source. target_name is a star name from names.json,
# never a numeral; make ui (map_text_identity.json) pins its text.
# The five crew paths below (work_effects.archive, archive.presence_word, integrity_label,
# confidence_label, trust_summary) come from client state the frame does not carry, so the
# audit only refuses digits in them.
const CONTEXT_ONLY := [
	"client.map.target_name",
	"client.crew.work_effects.archive",
	"client.crew.archive.presence_word",
	"client.crew.archive.integrity_label",
	"client.crew.archive.confidence_label",
	"client.crew.archive.trust_summary",
]
# Context-only client paths whose producer value is looked up from the frame or the catalogue.
const CONTEXT_SOURCED := [
	"client.map.target_id", "client.map.distance_ly", "client.map.count", "client.map.radius_pc", "client.map.rate", "client.map.hold_s",
	"client.archive.unlocked_count",
	"client.crew.working", "client.crew.status",
	"client.crew.work_effects.course", "client.crew.work_effects.drive", "client.crew.work_effects.comms",
	"client.crew.work_effects.heading", "client.crew.stay.heading", "client.crew.stay.note", "client.crew.archive.title", "client.crew.archive.badge",
	"client.map.empty", "client.archive.empty", "client.crew.empty", "client.comms.empty", "client.finder.empty",
	"client.finder.shown", "client.finder.total", "client.finder.major",
	"client.prologue.step", "client.prologue.steps", "client.prologue.orbit", "client.prologue.orbits", "client.prologue.empty",
	"client.prologue.body", "client.prologue.situation",
	"client.dispatch.total", "client.dispatch.pending", "client.dispatch.unread", "client.dispatch.choices", "client.dispatch.empty",
	"client.map.spotlight.name", "client.map.spotlight.distance_ly", "client.map.spotlight.snr",
]
# R2-CREW-CONSOLE-V2 V7: the Crew console's own call state (who is on the call, what is on its
# way, the inline Ask or Order, refusal words, the captain's words, accepted AI words) is client
# state with no frame source: context-only, under these prefixes.
const CONTEXT_ONLY_PREFIX := ["client.crew.call", "client.crew.sending.", "client.crew.how.", "client.crew.notice.", "client.crew.said.", "client.crew.ai_text."]
var crew_seen := {}
var comms_seen := {} # R3-EARTH-LINK EL3: listen:in, listen:<reason>, log, and the panes' bindings
var stars_header: Dictionary = {}
var stars: Array = []
var review_seen := {}
var review_listed := {}
var audit_route := "scene"
const MONITOR_KINDS := ["clocks", "signal", "course", "crew"]
var monitor_totals := {"clocks": 0, "signal": 0, "course": 0, "crew": 0}


func normalized(text_value: String) -> String:
	return digits.sub(text_value, "N", true)


func normalized_node(node: String) -> String:
	# Creation-order suffixes are unstable; named segments and class names are exact.
	var segments := node.split("/")
	for i in segments.size():
		segments[i] = generated_segment.sub(segments[i], "@$1")
	return "/".join(segments)


func ruling_valid(entry: Dictionary) -> bool:
	if not entry.has("accepted_by"): return true
	if not entry.accepted_by is String: return false
	var cards := "/root/ShipGeometryDemo/@CanvasLayer/@Control/Cards/"
	match entry.accepted_by:
		"D-77":
			return entry.kind == "transit-ISM" and entry.node == cards + "Card_transit" and entry.text == "missing ship.ism.glow_w_mN" and entry.get("folding_card") == cards + "Card_medium_notice" and entry.get("accompanying_card") == cards + "Card_notice"
		"D-78":
			return entry.kind == "unbound" and entry.node == "/root/ShipGeometryDemo/@Window/GalaxyMap/@CanvasLayer/StarInspectorPanel/@VBoxContainer/EngineeringTelemetryDrawer/MapDetails/@VBoxContainer/@GridContainer/@Label" and entry.text in ["Cruise N - beta", "N - beta", "  its N - beta", "Grains swept (>= N um)"]
	return false


func ac4_verdict() -> String:
	var accepted_count := 0
	for finding_entry: Dictionary in known_entries:
		if finding_entry.has("accepted_by"): accepted_count += 1
	if known_entries.is_empty(): return "ac4: MET"
	if accepted_count == known_entries.size():
		return "ac4: MET (%d accepted by D-77/D-78)" % accepted_count
	return "ac4: OPEN (%d unaccepted known, %d accepted by D-77/D-78)" % [known_entries.size() - accepted_count, accepted_count]


func load_known(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		check(false, "known-file missing " + path); return
	var document: Variant = JSON.parse_string(f.get_as_text())
	if not document is Dictionary or not document.get("findings") is Array:
		check(false, "known-file invalid findings"); return
	var keys := {}
	for entry: Variant in document.findings:
		if not entry is Dictionary:
			check(false, "known-file invalid entry"); continue
		var valid := true
		for field in ["kind", "node", "text", "why", "row"]:
			if not entry.get(field) is String or str(entry.get(field, "")).is_empty(): valid = false
		if not entry.get("observed_samples") is float and not entry.get("observed_samples") is int: valid = false
		elif float(entry.observed_samples) <= 0 or float(entry.observed_samples) != floor(float(entry.observed_samples)): valid = false
		if entry.get("kind") not in ["unbound", "transit-ISM"] or entry.get("row") != "M4.5bR3-follow-up": valid = false
		if entry.get("kind") == "transit-ISM":
			for field in ["folding_card", "accompanying_card"]:
				if not entry.get(field) is String or str(entry.get(field, "")).is_empty(): valid = false
		if not valid:
			check(false, "known-file invalid entry fields"); continue
		entry.node = normalized_node(entry.node)
		entry.text = normalized(entry.text)
		if entry.kind == "transit-ISM":
			entry.folding_card = normalized_node(entry.folding_card)
			entry.accompanying_card = normalized_node(entry.accompanying_card)
		if not ruling_valid(entry):
			check(false, "known-ruling invalid acceptance"); continue
		var key := JSON.stringify([entry.kind, entry.node, entry.text])
		check(not keys.has(key), "known-file duplicate entry " + key)
		keys[key] = true
		known_entries.append(entry)


func load_stars(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	var document: Variant = JSON.parse_string(f.get_as_text()) if f != null else null
	if not document is Dictionary or not document.get("stars") is Array:
		check(false, "stars-file invalid " + path); return
	stars = document.stars
	stars_header = {"count": document.get("count"), "radius_pc": document.get("radius_pc")}


func context_leaves(node: Dictionary, prefix: String, out: Array) -> void:
	for k: String in node:
		var p: String = k if prefix.is_empty() else prefix + "." + k
		if node[k] is Dictionary: context_leaves(node[k], p, out)
		else: out.append(p)


func parts_read(b: Dictionary, field: String) -> bool:
	for part: Variant in b.get("parts", []):
		if part is Array and part[0] == field: return true
	return false


## The catalogue entry a frame's target resolves to, as galaxy_map.gd _refresh_view resolves it.
func catalogue_star(view: Dictionary) -> Variant:
	var target: Variant = GalaxyMap.field_value(view, "journey.plan.target")
	if not target is Dictionary: return null
	var i := int(target.get("index", -1))
	if i < 0 or i >= stars.size() or stars[i].get("id") != target.get("id") or not stars[i].has("dist_ly"): return null
	return stars[i]


func working_crew(view: Dictionary) -> int:
	var members: Variant = GalaxyMap.field_value(view, "crew.members")
	if not members is Array: return 0
	var n := 0
	for m: Variant in members:
		if m is Dictionary and m.get("work") is Dictionary and str(m.get("work").get("status", "")) == "working": n += 1
	return n


func finder_candidates(view: Dictionary) -> Array:
	var sec: Variant = view.get("finder")
	if not sec is Dictionary: sec = view.get("evidence")
	if not sec is Dictionary: return []
	var raw: Variant = sec.get("candidates", [])
	if not raw is Array: return []
	var out: Array = []
	for c: Variant in raw:
		if c is Dictionary: out.append(c)
	return out


## Every row the finder lists: the frame's own candidates, then the synced survey detections whose host
## (or id) neither a candidate nor an earlier detection already has. A row with no host or id always counts.
func finder_rows(view: Dictionary, row: Dictionary) -> Array:
	var out := finder_candidates(view)
	var hosts := out.map(finder_host)
	var synced: Variant = row.get("finder_synced", [])
	if not synced is Array: return out
	for d: Variant in synced:
		if not d is Dictionary: continue
		var host := finder_host(d)
		if host != "" and host in hosts: continue
		hosts.append(host)
		out.append(d)
	return out


func finder_host(c: Dictionary) -> String:
	return str(c["host"]) if c.has("host") else str(c.get("id", ""))


## The class the discovery banner ranks a candidate by: a dark mass outranks an artificial signal,
## which outranks a living-air one, when one candidate shows several; "" is a plain census row.
func discovery_class(c: Dictionary) -> String:
	var kind := str(c.get("kind", "")).to_lower()
	var channel := str(c.get("channel", "")).to_lower()
	var tags: Array = []
	for key: String in ["signals", "methods"]:
		if c.get(key) is Array: tags += (c[key] as Array).map(func(t: Variant) -> String: return key + ":" + str(t))
	var says := func(kinds: Array, marks: Array, words: Array) -> bool:
		return kind in kinds or marks.any(func(m: String) -> bool: return m in tags) or words.any(func(w: String) -> bool: return channel.contains(w))
	if float(c.get("dark_mass_msun", 0.0)) >= 3.0 or says.call(["dormant_bh", "black_hole", "bh"], ["signals:dormant_bh", "signals:dark_mass", "methods:astrometry_bh"], ["dark mass", "dormant bh"]):
		return "dark_mass"
	if says.call(["tech", "techno", "technosignature"], ["signals:leakage", "signals:beacon", "methods:radio"], ["beacon", "carrier", "10 um", "mid-ir"]):
		return "artificial"
	if says.call(["bio", "biosignature"], ["signals:o2", "signals:o2_ch4", "signals:red_edge"], ["o2", "ch4", "red edge"]):
		return "living"
	var spectrum: Variant = c.get("spectrum")
	if spectrum is Dictionary and spectrum.get("lines") is Array:
		for line: Variant in spectrum.lines:
			if line is Dictionary and line.get("fired") == true and str(line.get("id", "")) in ["o2", "ch4", "edge"]: return "living"
	return ""


func discovery_snr(c: Dictionary) -> float:
	for key: String in ["snr", "snr_66mo"]:
		if c.has(key): return float(c[key])
	var belief: Variant = c.get("belief")
	return float(belief.get("snr", 0.0)) if belief is Dictionary else 0.0


## The discovery the banner must show, from the frame's own finder section: SNR 5 or more; living air
## before artificial before dark mass; then the strongest; then the first listed. {} when there is none.
func spotlight(view: Dictionary) -> Dictionary:
	var order := ["living", "artificial", "dark_mass"]
	var best := {}
	for c: Dictionary in finder_candidates(view):
		var place := order.find(discovery_class(c))
		var snr := discovery_snr(c)
		if place < 0 or snr < 5.0: continue
		if best.is_empty() or place < best.place or (place == best.place and snr > best.snr):
			best = {"place": place, "snr": snr, "candidate": c}
	if best.is_empty(): return {}
	var chosen: Dictionary = best.candidate
	var named := "Unknown"
	for key: String in ["id", "host", "name"]: # the last one present wins
		if chosen.has(key): named = str(chosen[key])
	var belief: Variant = chosen.get("belief")
	var host_class := str(chosen.get("host_class", "")).to_lower()
	var living: bool = best.place == 0
	var red_host := host_class.contains("m") or host_class.contains("red")
	return {"name": named, "distance_ly": float(chosen.get("distance_ly", 0.0)), "snr": best.snr, "living": living, "dark": best.place == 2,
		"caution": living and (red_host or (belief is Dictionary and str(belief.get("sure", "")) == "hint"))}


## The dispatch log recounted from the frame's raw rows; {} when the frame reports no log.
func dispatches(row: Dictionary) -> Dictionary:
	var raw: Variant = row.get("dispatches")
	if not raw is Dictionary or not raw.get("log") is Array: return {}
	var out := {"total": 0, "pending": 0, "unread": 0, "expanded": raw.get("expanded") == true, "active": null}
	for e: Dictionary in raw.log:
		out.total += 1
		if int(e.choices) > 0 and not e.resolved: out.pending += 1
		if not e.read: out.unread += 1
		if out.active == null and str(raw.get("active", "")) != "" and e.id == raw.active: out.active = e
	return out


## Whether a live escape view covers the Emergence card's authored words: the cruise home, and the
## quiet legs and Earth approach of the Solar System flyby, have words of their own.
func live_words_cover(prologue: Dictionary) -> bool:
	if prologue_stage_number(prologue) != 1: return false
	var ph := str(prologue.get("phase", "")).strip_edges().to_lower()
	var leg := str(prologue.get("leg", "")).strip_edges().to_lower()
	if ph in ["relativistic_return", "starbow_cruise", "cruise"]: return true
	return ph in ["solar_flyby", "flyby"] and ["earth", "quiet_outer", "quiet_inner"].any(func(k: String) -> bool: return leg.contains(k))


## The authored Emergence words of stages 1 to 5: each stage's own block in the sim source.
func load_prologue_copy(path: String) -> void:
	var source := FileAccess.get_file_as_string(path)
	var at := source.find("func projectPrologueView(")
	for i in 5:
		var id: String = PROLOGUE_STAGES[i]
		var found := RegEx.create_from_string("(\\w+) => \"%s\"" % id).search(source)
		var ctor := found.get_string(1) if found != null else "?"
		var start := source.find("    %s => {" % ctor, at) if at >= 0 else -1
		var end := source.find("\n    }", start) if start >= 0 else -1
		var block := source.substr(start, end - start) if end > start else ""
		var words := {}
		for pair: Array in [["body", "body"], ["situation", "situationNote"]]:
			var hits := RegEx.create_from_string("(?m)^\\s*%s: \"((?:[^\"\\\\]|\\\\.)*)\",?$" % pair[1]).search_all(block)
			if hits.size() == 1 and hits[0].get_string(1) != "": words[pair[0]] = hits[0].get_string(1).c_unescape()
		check(words.size() == 2 and block.contains("stageId: stageName(%s)" % ctor) and block.count("stageId:") == 1, "authored-copy %s has no single body and situation for %s" % [path, id])
		prologue_copy[id] = words


func finder_is_major(c: Dictionary) -> bool:
	var kind := str(c.get("kind", "")).to_lower()
	if kind in ["dormant_bh", "black_hole", "bh", "tech", "techno", "technosignature", "bio", "biosignature"]:
		return true
	if float(c.get("dark_mass_msun", 0.0)) >= 3.0:
		return true
	var sigs: Variant = c.get("signals", [])
	if sigs is Array:
		for s: Variant in sigs:
			if s is String and s in ["dormant_bh", "dark_mass", "leakage", "beacon", "o2", "o2_ch4", "red_edge"]:
				return true
	var meths: Variant = c.get("methods", [])
	if meths is Array:
		for m: Variant in meths:
			if m is String and m in ["astrometry_bh", "radio"]:
				return true
	var ch := str(c.get("channel", "")).to_lower()
	for tok: String in ["dark mass", "dormant bh", "beacon", "carrier", "10 um", "mid-ir", "o2", "ch4", "red edge"]:
		if ch.contains(tok):
			return true
	var spec: Variant = c.get("spectrum")
	if spec is Dictionary and spec.get("lines") is Array:
		for ln: Variant in spec.get("lines"):
			if ln is Dictionary and bool(ln.get("fired", false)) and str(ln.get("id", "")) in ["o2", "ch4", "edge"]:
				return true
	return false


func finder_major_count(cands: Array) -> int:
	var n := 0
	for c: Dictionary in cands:
		if finder_is_major(c): n += 1
	return n


func prologue_stage_number(prologue: Dictionary) -> int:
	var idx := PROLOGUE_STAGES.find(str(prologue.get("stage", "")))
	return idx + 1 if idx >= 0 else 0


func crew_work_effect_text(view: Dictionary, kind: String) -> Variant:
	var crew: Variant = GalaxyMap.field_value(view, "crew")
	if not crew is Dictionary: return null
	var nav_n := 0
	var drv_n := 0
	var com_n := 0
	for m: Variant in crew.get("members", []):
		if m is Dictionary and m.get("done") is Dictionary:
			var r := str((m["done"] as Dictionary).get("recipe", ""))
			if r in ["navigation_prep", "work_pilot", "course_check"]: nav_n += 1
			elif r in ["drive_seal", "work_engineer", "heat_watch"]: drv_n += 1
			elif r in ["comms_calibration", "work_medic", "record_messages"]: com_n += 1
	var decay := maxi(0, int(crew.get("turn", 0)) / 15)
	match kind:
		"course":
			var s := clampi(50 + nav_n * 30 - decay, 0, 100)
			return "Course: " + ("plotted" if s >= 80 else ("steady" if s >= 50 else ("drifting" if s >= 25 else "unplotted")))
		"drive":
			var s := clampi(50 + drv_n * 30 - decay, 0, 100)
			return "Drive: " + ("sealed" if s >= 80 else ("nominal" if s >= 50 else ("warm" if s >= 30 else "strained")))
		"comms":
			var s := clampi(50 + com_n * 30 - decay, 0, 100)
			return "Link: " + ("calibrated" if s >= 80 else ("clear" if s >= 50 else ("narrow" if s >= 25 else "uncalibrated")))
	return null


func crew_has_open_hold(view: Dictionary, row: Dictionary) -> bool:
	var holds: Variant = GalaxyMap.field_value(view, "crew.holds")
	# An open dispute with the Archive holds the crew too (the console's own state, in the crew row).
	var dispute: Variant = GalaxyMap.field_value(row, "crew.dispute")
	return (holds is Array and not (holds as Array).is_empty()) or (dispute is Dictionary and not (dispute as Dictionary).is_empty())


## The producer's value for a context-sourced path: lookups and deterministic derivations that
## mirror galaxy_map.gd, ship_consoles.gd, spire_prologue_overlay.gd, and crew_console.gd
## (including crew work effect words computed from crew.members[].done and crew.turn). Null
## means the path must be absent or mismatch.
func expected_source(p: String, view: Dictionary, prologue: Dictionary = {}, row: Dictionary = {}) -> Variant:
	if p.begins_with("client.dispatch.") and p != "client.dispatch.empty":
		var log := dispatches(row)
		if log.is_empty(): return null
		if p == "client.dispatch.choices": return log.active.choices if log.active != null else null
		return log.get(p.trim_prefix("client.dispatch."))
	if p.begins_with("client.map.spotlight."): return spotlight(view).get(p.trim_prefix("client.map.spotlight."))
	if p in ["client.prologue.body", "client.prologue.situation"]:
		# Stage 6 has several variants and its card is never shown, so it has no expected words: refused.
		return prologue_copy.get(str(prologue.get("stage", "")), {}).get(p.trim_prefix("client.prologue."))
	var target: Variant = GalaxyMap.field_value(view, "journey.plan.target")
	var unlocked: Variant = GalaxyMap.field_value(view, "consequence.archive.unlocked")
	var crew: Variant = GalaxyMap.field_value(view, "crew")
	var star: Variant = catalogue_star(view)
	match p:
		"client.map.target_id": return target.get("id") if target is Dictionary else null
		"client.map.distance_ly": return float(star.get("dist_ly")) if star != null else null
		"client.map.count": return stars_header.get("count")
		"client.map.radius_pc": return stars_header.get("radius_pc")
		"client.map.rate": return GalaxyMap.field_value(view, "client.warp")
		"client.map.hold_s": return GalaxyMap.HOLD_S
		"client.archive.unlocked_count": return unlocked.size() if unlocked is Array else "no"
		"client.crew.working": return working_crew(view)
		"client.crew.status":
			if not crew is Dictionary or crew.is_empty(): return "no crew aboard yet"
			return "needs you" if not crew.get("holds", []).is_empty() else ""
		"client.crew.work_effects.course": return crew_work_effect_text(view, "course")
		"client.crew.work_effects.drive": return crew_work_effect_text(view, "drive")
		"client.crew.work_effects.comms": return crew_work_effect_text(view, "comms")
		"client.crew.work_effects.heading": return "Ship systems:"
		"client.crew.stay.heading": return "Stay a while:"
		"client.crew.stay.note":
			# No playthrough uses the Stay bar, so a stay summary fails here on purpose.
			return "Crew hold open; resolve it before staying at this stop." if crew_has_open_hold(view, row) else "Ship and home clocks advance together at rest; any crew hold halts the wait."
		"client.crew.archive.title": return "The Archive · Ship Mind"
		"client.crew.archive.badge": return "SPECIAL · SPIRE CORE"
		"client.finder.total": return finder_rows(view, row).size()
		"client.finder.shown":
			# No playthrough touches a filter, so a filtered count should fail here.
			return finder_rows(view, row).size()
		"client.finder.major": return finder_major_count(finder_rows(view, row))
		"client.prologue.step":
			var st := prologue_stage_number(prologue)
			return st if st > 0 else null
		"client.prologue.steps": return 5
		"client.prologue.orbit": return int(prologue.get("orbit")) if prologue.has("orbit") and (prologue.get("orbit") is int or prologue.get("orbit") is float) else null
		"client.prologue.orbits": return int(prologue.get("orbits")) if prologue.has("orbits") and (prologue.get("orbits") is int or prologue.get("orbits") is float) else null
		"client.map.empty", "client.archive.empty", "client.crew.empty", "client.comms.empty", "client.finder.empty", "client.prologue.empty", "client.dispatch.empty": return ""
	return null


## Cross-check a binding's recorded context with the frame view it was drawn from. Exact equality.
func check_context(node: String, b: Dictionary, view: Dictionary, prologue: Dictionary = {}, row: Dictionary = {}) -> void:
	var paths: Array = []
	context_leaves(b.context, "", paths)
	for p: String in paths:
		var recorded: Variant = GalaxyMap.field_value(b.context, p)
		var frame: Variant = GalaxyMap.field_value(view, p)
		if frame != null: check(recorded == frame, "context-drift %s %s" % [node, p])
		elif not p.begins_with("client."): check(false, "context-drift %s %s" % [node, p])
		elif p in CONTEXT_SOURCED: check(recorded == expected_source(p, view, prologue, row), "context-source %s %s" % [node, p])
		elif p in CONTEXT_ONLY:
			if p != "client.map.target_name":
				check(digits.search(str(recorded)) == null, "context-digit %s %s" % [node, p])
		else: check(CONTEXT_ONLY_PREFIX.any(func(x: String) -> bool: return p.begins_with(x)), "context-unknown %s %s" % [node, p])
	if parts_read(b, "client.map.target_id"):
		# A catalogue target carries its distance, and only it does; Sol carries none.
		var expected := catalogue_star(view) != null
		var carried := GalaxyMap.field_value(b.context, "client.map.distance_ly") != null
		check(carried == expected and parts_read(b, "client.map.distance_ly") == expected, "context-presence %s client.map.distance_ly" % node)
	if parts_read(b, "client.finder.total"):
		# The finder summary reads client.finder.major if and only if the frame carries a major signal.
		var expected := finder_major_count(finder_rows(view, row)) > 0
		var carried := GalaxyMap.field_value(b.context, "client.finder.major") != null
		check(carried == expected and parts_read(b, "client.finder.major") == expected, "context-presence %s client.finder.major" % node)
	if parts_read(b, "client.finder.empty"): # "No survey candidates yet"
		check(finder_rows(view, row).is_empty(), "context-presence %s client.finder.empty" % node)
	var node_name := node.get_slice("/", node.get_slice_count("/") - 1)
	var is_directive := node_name == "CompassDirectiveLabel"
	var has_prologue_part := false
	for part: Variant in b.get("parts", []):
		if part is Array and str(part[0]).begins_with("client.prologue."):
			has_prologue_part = true
			break
	if node_name in ["EmergenceNarrative", "EmergenceSituation"]:
		# The card's words: the stage's own field unless a live escape view covers them, nothing else.
		var words_field := "client.prologue.body" if node_name == "EmergenceNarrative" else "client.prologue.situation"
		var want_words := prologue_stage_number(prologue) in [1, 2, 3, 4, 5] and not live_words_cover(prologue)
		check(parts_read(b, words_field) == want_words and (GalaxyMap.field_value(b.context, words_field) != null) == want_words, "context-presence %s %s" % [node, words_field])
	elif is_directive or has_prologue_part:
		var st := prologue_stage_number(prologue)
		var want_step := st >= 1 and st <= 5
		for fp: String in ["client.prologue.step", "client.prologue.steps"]:
			var carried := GalaxyMap.field_value(b.context, fp) != null
			check(carried == want_step and parts_read(b, fp) == want_step, "context-presence %s %s" % [node, fp])
		var ph := str(prologue.get("phase", "")).strip_edges().to_lower()
		var want_orbit := node_name != "EmergenceEyebrow" and st == 1 and ph in ["kerr_orbit", "kerr_escape", "orbit"] and not bool(prologue.get("holding", false)) and int(prologue.get("orbit", 0)) > 0 and int(prologue.get("orbits", 0)) > 0
		for fp: String in ["client.prologue.orbit", "client.prologue.orbits"]:
			var carried := GalaxyMap.field_value(b.context, fp) != null
			check(carried == want_orbit and parts_read(b, fp) == want_orbit, "context-presence %s %s" % [node, fp])
	if node_name == "TickerUnreadBadge":
		# Decisions first, then unread notes, else words only.
		var log := dispatches(row)
		var pending: bool = int(log.get("pending", 0)) > 0
		check(parts_read(b, "client.dispatch.pending") == pending, "context-presence %s client.dispatch.pending" % node)
		check(parts_read(b, "client.dispatch.unread") == (not pending and int(log.get("unread", 0)) > 0), "context-presence %s client.dispatch.unread" % node)
	if node_name == "EventChoicesHeading":
		var active: Variant = dispatches(row).get("active")
		check(parts_read(b, "client.dispatch.choices") == (active != null and not active.resolved), "context-presence %s client.dispatch.choices" % node)


## The whole sentence a dispatch, spotlight or Emergence label must be, each number as {field format},
## from the frame's evidence. Null: no such label reads these fields. The directive and the finder keep
## their own checks; a live escape view's words have no source but the overlay, so only their digits are refused.
func expected_words(node_name: String, view: Dictionary, prologue: Dictionary, row: Dictionary) -> Variant:
	var log := dispatches(row)
	match node_name:
		"TickerTitle": # an order waiting: the key that opens it; otherwise the count
			return "Dispatches [F6]{client.dispatch.empty text}" if int(log.get("pending", 0)) > 0 else "◈ Dispatches ({client.dispatch.total %d})"
		"TickerUnreadBadge":
			if log.is_empty(): return null
			if log.pending > 0:
				if not log.expanded: return "⚡ {client.dispatch.pending %d} to decide"
				return "⚡ {client.dispatch.pending %d} " + ("decision pending" if log.pending == 1 else "decisions pending")
			if log.unread > 0: return "{client.dispatch.unread %d} " + ("unread" if log.expanded else "new")
			return ("Quiet watch" if log.total == 0 else "All reviewed") + "{client.dispatch.empty text}"
		"EventChoicesHeading":
			if log.get("active") == null: return null
			return "✓ DECISION RECORDED{client.dispatch.empty text}" if log.active.resolved else "⚡ DECISION REQUIRED · CHOOSE 1 OF {client.dispatch.choices %d} OPTIONS"
		"DiscoverySpotlightLabel":
			var found := spotlight(view)
			if found.is_empty(): return null
			return ("★ BIOSIGNATURE EVIDENCE DETECTED — Potential Living Atmosphere at " if found.living \
				else "◉ DARK MASS DETECTED — " if found.dark else "◈ POSSIBLE TECHNOLOGY — ") \
				+ "{client.map.spotlight.name text} ({client.map.spotlight.distance_ly %.1f} ly · SNR {client.map.spotlight.snr %.1f})" \
				+ (" · caution: red-dwarf abiotic O2 ambiguity" if found.caution else "")
		"EmergenceEyebrow": return "SPIRE GUIDANCE · STEP {client.prologue.step %d} OF {client.prologue.steps %d}"
		"EmergenceNarrative": return "{client.prologue.body text}"
		"EmergenceSituation": return "{client.prologue.situation text}"
	return null


## A dispatch, spotlight or prologue binding's copy: no digit outside COPY_WORDS, and the right words.
func check_copy(node: String, b: Dictionary, view: Dictionary, prologue: Dictionary, row: Dictionary, failed_before: int) -> void:
	var node_name := node.get_slice("/", node.get_slice_count("/") - 1)
	var said := ""
	for part: Variant in b.get("parts", [[b.get("field", ""), b.get("fmt", "")]]):
		if part is Array: said += "{%s %s}" % [part[0], part[1]]; continue
		said += str(part)
		var words := str(part).replace(COPY_WORDS[node_name], "") if COPY_WORDS.has(node_name) else str(part)
		check(digits.search(words) == null, "copy-digit %s %s" % [node, JSON.stringify(part)])
	if node_name == "DiscoverySpotlightLabel":
		var found := spotlight(view)
		check(said.contains("BIOSIGNATURE") == bool(found.get("living", false)) \
			and said.contains("DARK MASS") == bool(found.get("dark", false)) \
			and said.contains("POSSIBLE TECHNOLOGY") == (not said.contains("BIOSIGNATURE") and not said.contains("DARK MASS")), "spotlight-class %s" % node)
		check(said.contains("caution") == bool(found.get("caution", false)), "spotlight-caution %s" % node)
	if failures > failed_before: return # already refused for a named reason
	if node_name in ["EmergenceNarrative", "EmergenceSituation"] and live_words_cover(prologue):
		check(said.ends_with("{client.prologue.empty text}"), "copy-words %s %s" % [node, JSON.stringify(said)])
		return
	var want: Variant = expected_words(node_name, view, prologue, row)
	check(want != null and said == want, "copy-words %s %s" % [node, JSON.stringify(said)])


func recorded_card(row: Dictionary, pattern: String, expanded: bool) -> bool:
	for card: Dictionary in row.get("cards", []):
		if normalized_node(str(card.get("node", ""))) == pattern and card.get("visible") == true and card.get("expanded") == expanded and card.get("leaving") == false:
			return true
	return false


func finding(kind: String, node: String, text_value: String, row: Dictionary) -> void:
	checks += 1
	var node_key := normalized_node(node)
	for i in known_entries.size():
		var entry: Dictionary = known_entries[i]
		if kind != entry.kind or node_key != entry.node or normalized(text_value) != entry.text: continue
		if kind == "transit-ISM" and (not recorded_card(row, entry.node, false) or not recorded_card(row, entry.folding_card, true) or not recorded_card(row, entry.accompanying_card, true)): continue
		known_hits[i] = int(known_hits.get(i, 0)) + 1
		known_kinds[kind] = int(known_kinds.get(kind, 0)) + 1
		return
	new_findings += 1
	check(false, "NEW %s node=%s text=%s" % [kind, node, JSON.stringify(text_value)])


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		var kind := why.get_slice(" ", 0)
		if kind in ["AI", "news", "template", "fallback"]: ai_failures += 1
		kinds[kind] = int(kinds.get(kind, 0)) + 1
		if kinds[kind] <= 4: print("FAIL " + why)


func advance_state(tick: int) -> void:
	while int(world.get("tick", -1)) < tick and not state_file.eof_reached():
		var line := state_file.get_line()
		if line.is_empty(): continue
		var row: Variant = JSON.parse_string(line)
		check(row is Dictionary, "invalid state evidence")
		if row is Dictionary and row.get("type") == "state":
			world.merge(row.changes, true)
			world["tick"] = row.tick
			for e: Dictionary in row.get("events", []):
				if e.get("k") == "ai_fallback" and e.get("reason") == "ai_numeral": fallback = true
				if e.get("k") == "ai_accepted" and e.get("kind") == "text": accepted[str(e.req)] = e.text
	check(int(world.get("tick", -1)) == tick, "missing frame state")


func audit(row: Dictionary) -> void:
	count += 1
	var view: Dictionary = row.get("view", {})
	var prologue: Dictionary = row.get("prologue", {}) if row.get("prologue") is Dictionary else {}
	var transit: bool = GalaxyMap.field_value(view, "journey.state") == "committed"
	var phase := str(GalaxyMap.field_value(view, "ship.phase"))
	phases[phase] = true
	if state_file != null:
		advance_state(int(view.get("tick", -1)))
		for section in ["ship", "clock", "journey", "consequence"]:
			check(view.get(section) == world.get(section), "frame state differs: " + section)
	var root_node := Node.new()
	var fields := {}
	for b: Dictionary in row.get("bindings", []):
		var failed_before := failures
		var binding: DisplayBinding
		var local_view := view.duplicate(false)
		if b.has("context"):
			check(b.context is Dictionary, "invalid binding context")
			local_view = b.context if b.context is Dictionary else {}
			if b.context is Dictionary: check_context(str(b.get("node", b.get("field", ""))), b, view, prologue, row)
		if b.has("entry"): local_view["entry"] = b.entry
		if b.has("parts"):
			binding = ComposedBinding.new().compose(b.parts)
			for part in b.parts:
				if part is Array: check(GalaxyMap.field_value(local_view, part[0]) != null, "missing field " + part[0])
		elif b.has("map"):
			binding = NewsPanel.CopyBinding.new(); binding.map = b.map
		elif b.has("template"):
			binding = NewsPanel.TemplateText.new()
			binding.templates = NewsCopy.load_json(NewsCopy.TEMPLATES)
			binding.no_age_text = NewsCopy.load_json(NewsCopy.COPY).labels.body_no_age
			binding.no_age = NewsCopy.is_no_age(view.consequence.news.slots)
		else: binding = DisplayBinding.new()
		binding.bind(b.get("field", ""), b.get("fmt", "%s"))
		var present := not binding.field.is_empty() and GalaxyMap.field_value(local_view, binding.field) != null
		if not present: missing += 1
		check(present, "missing field " + binding.field)
		binding.update_from(local_view)
		if binding.text != b.get("text"): mismatches += 1
		check(binding.text == b.get("text"), "stale " + b.get("node", binding.field))
		binding.text = b.get("text", "")
		binding.set_meta("node", b.get("node", binding.field))
		root_node.add_child(binding)
		fields[binding.field] = true
		var node_path := str(b.get("node", ""))
		if "HeroStatsRow" in node_path.split("/"):
			var has_plan := GalaxyMap.field_value(view, "journey.plan") is Dictionary
			var reads_plan := false
			for part: Variant in b.get("parts", [[b.get("field", "")]]):
				if part is Array and str(part[0]).begins_with("journey.plan."):
					reads_plan = true
					break
			check(reads_plan == has_plan, "hero-plan %s" % node_path)
		var node_name := node_path.get_slice("/", node_path.get_slice_count("/") - 1) if not node_path.is_empty() else ""
		if b.has("parts") and (node_name == "CompassDirectiveLabel" or parts_read(b, "client.finder.total")):
			var copy_node := str(b.get("node", b.get("field", "")))
			for part: Variant in b.parts:
				if part is String:
					var words: String = part
					if node_name == "CompassDirectiveLabel" and prologue_stage_number(prologue) == 4: words = words.replace(STAGE4_LISTENS, "")
					check(digits.search(key_label.sub(words, "", true)) == null, "copy-digit %s %s" % [copy_node, JSON.stringify(part)])
		# D-181: a dispatch, spotlight or prologue binding, wherever it sits (the directive is checked above).
		var reads: Array = b.get("parts", [[b.get("field", "")]]).filter(func(p: Variant) -> bool: return p is Array).map(func(p: Array) -> String: return str(p[0]))
		if node_name != "CompassDirectiveLabel" and reads.any(func(p: String) -> bool: return COPY_FAMILIES.any(func(x: String) -> bool: return p.begins_with(x))):
			check_copy(node_path if not node_path.is_empty() else str(b.get("field", "")), b, view, prologue, row, failed_before)
		# R3-EARTH-LINK EL3 (AC9), EL3b: every number on the comms station is an earth.* field.
		if node_path.contains("/CommsStation/"):
			for part: Variant in b.get("parts", [[b.get("field", "")]]):
				if part is Array: check(str(part[0]).begins_with("earth."), "comms-field %s %s" % [node_path, part[0]])
	for l: Dictionary in row.get("labels", []):
		var label := Label.new(); label.text = l.get("text", ""); label.set_meta("node", l.get("node", "")); root_node.add_child(label)
		# R2-CREW-CONSOLE-V2 V7: every Label on the Crew console is a binding, digits or not.
		check(not str(l.get("node", "")).contains("/CrewConsole/"), "crew-unbound %s %s" % [l.get("node", ""), JSON.stringify(l.get("text", ""))])
		# D-181: these labels are bindings in every state, digits or not.
		check(str(l.get("node", "")).get_file() not in COPY_NODES, "label-unbound %s %s" % [l.get("node", ""), JSON.stringify(l.get("text", ""))])
	for bad in DisplayBinding.audit(root_node):
		if bad is DisplayBinding:
			check(false, "binding contract " + str(bad.get_meta("node")))
		else:
			unbound += 1
			finding("unbound", str(bad.get_meta("node")), bad.text, row)
	root_node.free()
	if audit_route != "control": # 7aj M2: every sampled frame shows every monitor face's bindings
		var row_faces := {}
		for b: Dictionary in row.get("bindings", []):
			var node := str(b.get("node", ""))
			if str(b.get("field", "")).is_empty(): continue
			for kind: String in MONITOR_KINDS:
				if node.contains("/monitor_face_%s/" % kind):
					row_faces[kind] = true
					monitor_totals[kind] += 1
		# A face's labels show by the product's own rule: course only with a plan (CourseFace.refresh),
		# crew only with crew aboard (CrewFaces.refresh); clocks and signal always. A face shown without its source is not checked here: the orphan
		# mutant cannot realize it cleanly (7aj M3), so bridge-monitors-test's gated checks cover over-display.
		var crew_aboard: Variant = GalaxyMap.field_value(view, "earth.crew")
		var want := {"clocks": true, "signal": true, "course": GalaxyMap.field_value(view, "journey.plan") is Dictionary, "crew": crew_aboard is Array and not crew_aboard.is_empty()}
		for kind: String in MONITOR_KINDS:
			if want[kind]: check(row_faces.has(kind), "monitor-coverage frame=%d %s" % [int(row.get("frame", -1)), kind])
	if transit:
		for f in ["clock.tau", "clock.year"]: check(fields.has(f), "transit missing " + f)
		if not fields.has("ship.ism.glow_w_m2"):
			var transit_node := ""
			for card: Dictionary in row.get("cards", []):
				if str(card.get("node", "")).ends_with("/Card_transit"): transit_node = card.node
			finding("transit-ISM", transit_node, "missing ship.ism.glow_w_m2", row)
	# R2-INTERLUDE I3: which crossing-review pages this run showed (the interlude route checks all).
	var rv: Dictionary = row.get("review", {}) if row.get("review") is Dictionary else {}
	if not rv.is_empty():
		review_seen[str(rv.get("page", ""))] = true
		for p: Variant in rv.get("pages", []):
			if str(p) != "hold": review_listed[str(p)] = true
	var cr: Dictionary = row.get("crew", {}) if row.get("crew") is Dictionary else {}
	if not cr.is_empty():
		crew_seen["board" if str(cr.get("call", "")) == "" else "call:" + str(cr.get("state", ""))] = true
		crew_seen["bindings"] = int(crew_seen.get("bindings", 0)) + row.get("bindings", []).filter(func(b: Dictionary) -> bool: return str(b.get("node", "")).contains("/CrewConsole/")).size()
	var cm: Dictionary = row.get("comms", {}) if row.get("comms") is Dictionary else {}
	if not cm.is_empty():
		var key := "log" if str(cm.get("pane", "")) == "log" else ("listen:in" if cm.get("in_beam") == true else "listen:" + str(cm.get("reason", "")))
		comms_seen[key] = true
		if key == "log" and int(cm.get("lines", 0)) >= 2: comms_seen["log:rows"] = true
		comms_seen["bindings"] = int(comms_seen.get("bindings", 0)) + row.get("bindings", []).filter(func(b: Dictionary) -> bool: return str(b.get("node", "")).contains("/CommsStation/")).size()
		if bool(cm.get("feed", false)): comms_seen["feed"] = true
		if int(cm.get("faces", 0)) > 0: comms_seen["faces"] = true
	var lore: Dictionary = row.get("lore", {})
	if not lore.is_empty():
		var binding := LoreBinding.new(); binding.entry_id = lore.get("id", "")
		check(binding.check(lore.get("body", "")), "codex hash " + binding.entry_id)
		check(lore.get("rendered") == "[font_size=22][b]%s[/b][/font_size]\n\n%s" % [LoreLoader._inline(lore.title), LoreLoader.to_bbcode(lore.body)], "codex rendered body")
		lore_checks += 1
	var news: Dictionary = row.get("news", {})
	if not news.is_empty():
		news_checks += 1
		mode = row.get("ai_mode", "")
		var source: Variant = GalaxyMap.field_value(view, "consequence.news.body_source")
		var want: String = {"none": "template", "stub": "ai", "digits": "fallback"}.get(mode, "")
		# The template remains visible while the optional service is answering.
		check(source == want or (mode in ["stub", "digits"] and source == "template"), "AI body_source " + mode)
		if source == want: settled_news += 1
		check(not news.body.is_empty(), "AI body missing")
		if source == "ai":
			check(news.tag == "generated" and news.notice == "", "AI generated tag")
			check(news.body == accepted.get(str(view.consequence.news.ai_request_id)), "AI accepted body")
		elif source == "template": check(news.notice == "" and news.tag == "", "template notice")
		elif source == "fallback":
			check(not news.notice.is_empty() and news.reason.contains(NewsCopy.load_json(NewsCopy.COPY).reasons.ai_numeral), "fallback phrase")
			check(fallback and "ai_numeral" in " ".join(news.diagnostics), "fallback session event and notice code")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	# 7aj AC14 (test-only, inert unless set): MONITOR_AUDIT_STALL=1 parks the audit, so the gate's deadline is what stops it.
	if OS.get_environment("MONITOR_AUDIT_STALL") == "1":
		while true: OS.delay_msec(100)
	if args.is_empty(): print("FAIL missing samples"); quit(1); return
	load_known(args[2] if args.size() > 2 else "res://tests/fixtures/display_audit/known_findings.json")
	load_stars("res://data/starmap/stars.json")
	load_prologue_copy(PROLOGUE_SOURCE)
	var f := FileAccess.open(args[0], FileAccess.READ)
	if f == null: print("FAIL missing samples"); quit(1); return
	state_file = FileAccess.open(args[0].get_base_dir().path_join("states.ndjson"), FileAccess.READ)
	audit_route = args[1] if args.size() > 1 else "scene"
	while not f.eof_reached():
		var line := f.get_line()
		if line.is_empty(): continue
		var row: Variant = JSON.parse_string(line)
		if row is Dictionary: audit(row)
		else: check(false, "invalid sample")
	var route := args[1] if args.size() > 1 else "scene"
	if route == "interlude":
		# R2-INTERLUDE I3 (AC8): the guided crossing's playthrough (tests/playthrough_interlude.json).
		# Every sampled frame is audited as above against the same known file (a new finding fails);
		# this route has no map, news or codex screens, so their known entries are not expected here.
		check(state_file != null, "missing state stream")
		check(count >= 50, "fewer than 50 samples")
		check(phases.has("cruising"), "missing phase cruising")
		for p: String in review_listed: check(review_seen.has(p), "review page never sampled: " + p)
		check(review_listed.size() >= 3 and review_seen.has("hold"), "review pages and the Hold page sampled %s" % [review_seen.keys()])
		print("display-audit interlude: review pages sampled %d of %d %s" % [review_seen.size(), review_listed.size() + 1, review_seen.keys()])
		known_hits.clear()
		for i in known_entries.size(): known_hits[i] = 0
	elif route == "crew":
		# R2-CREW-CONSOLE-V2 V7 (AC14): the Crew console's playthrough (tests/playthrough_crew.json):
		# the board, a call in each state the crew reached, every frame audited as above.
		check(state_file != null, "missing state stream")
		check(crew_seen.has("board"), "crew board never sampled")
		var calls: Array = crew_seen.keys().filter(func(k: String) -> bool: return k.begins_with("call:"))
		check(calls.size() >= 3, "crew calls sampled in fewer than three states %s" % [calls])
		check(int(crew_seen.get("bindings", 0)) > 0, "no Crew console bindings sampled")
		print("display-audit crew: %s, %d console bindings" % [crew_seen.keys().filter(func(k): return k != "bindings"), int(crew_seen.get("bindings", 0))])
		known_hits.clear()
		for i in known_entries.size(): known_hits[i] = 0
	elif route == "comms":
		# R3-EARTH-LINK EL3 (AC9): the comms playthrough (tests/playthrough_comms.json): the Listen
		# pane in beam and out of it (the sim's reason), the Exchange log with two plans sent home.
		check(state_file != null, "missing state stream")
		for k in ["listen:in", "listen:not_heard", "log", "log:rows", "feed", "faces"]: check(comms_seen.has(k), "comms never sampled: " + k)
		check(int(comms_seen.get("bindings", 0)) > 0, "no comms bindings sampled")
		print("display-audit comms: %s, %d pane bindings" % [comms_seen.keys().filter(func(k): return k != "bindings"), int(comms_seen.get("bindings", 0))])
		known_hits.clear()
		for i in known_entries.size(): known_hits[i] = 0
	elif route != "control":
		check(state_file != null, "missing state stream")
		check(count >= 500, "fewer than 500 samples")
		for p in ["at_rest", "boosting", "cruising", "braking"]: check(phases.has(p), "missing phase " + p)
		check(lore_checks > 0 and news_checks > 0, "missing lore/news samples")
		check(settled_news > 0, "AI mode never rendered")
		var events := FileAccess.open(args[0].get_base_dir().path_join("events.ndjson"), FileAccess.READ)
		var reads := 0
		if events != null:
			while not events.eof_reached():
				var line := events.get_line()
				if line.is_empty(): continue
				var e: Variant = JSON.parse_string(line)
				if e is Dictionary and e.get("type") == "read" and e.get("what") == "news":
					reads += 1
					check(e.get("body_source") == {"none": "template", "stub": "ai", "digits": "fallback"}.get(mode), "news read before mode resolved")
		check(reads > 0, "missing news read evidence")
	if not mode.is_empty():
		print("ai-mode: %s news_samples=%d settled=%d fallback=%s result=%s" % [mode, news_checks, settled_news, str(fallback), "PASS" if ai_failures == 0 and settled_news > 0 else "FAIL"])
	for i in known_entries.size():
		if not known_hits.has(i):
			stale_entries += 1
			check(false, "stale-known " + JSON.stringify(known_entries[i]))
	if audit_route != "control":
		print("display-audit monitors: clocks=%d course=%d crew=%d signal=%d" % [monitor_totals.clocks, monitor_totals.course, monitor_totals.crew, monitor_totals.signal])
	for kind: String in known_kinds: print("display-audit known: %s %d" % [kind, known_kinds[kind]])
	print(ac4_verdict())
	var known_count := int(known_kinds.get("unbound", 0)) + int(known_kinds.get("transit-ISM", 0))
	print("display-audit: samples=%d checks=%d mismatches=%d missing=%d new=%d known=%d stale=%d failures=%d" % [count, checks, mismatches, missing, new_findings, known_count, stale_entries, failures])
	quit(1 if failures else 0)
