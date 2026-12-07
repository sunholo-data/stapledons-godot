class_name CrewPopulationPanel
extends VBoxContainer
## R2-CREW-POP (design_docs/planned/r2/crew-population.md; D-71, D-73, D-75):
## In-game ship cohort society view (~1,000 -> ~1,500 passengers across cohorts).
##   - Total population, cumulative births/deaths, and generational/department breakdown
##   - 4-band mood (content, uneasy, strained, breaking) and trust (high, fair, low, none)
##     stacked bars that visually distinguish a calm ship from a polarized bimodal split
##   - Unrest shown strictly as qualitative bands unless trusted Archive mode is active (D-73 OQ5)
##   - Featured crew voice attribution (`cohort_voice`) with portraits and speaker lines
##   - Captain's `birth_policy` selector (`encourage`, `hold`, `restrict`, confirmed two-press)
##     with ship resource-draw readout context (D-69, D-70 OQ4)
## Styled exclusively with StapledonTheme type variations and palette tokens (0 overrides).

signal birth_policy_selected(policy: String)
signal intents(list: Array)

const MOOD_BANDS := ["content", "uneasy", "strained", "breaking"]
const TRUST_BANDS := ["high", "fair", "low", "none"]
const BIRTH_POLICIES := ["encourage", "hold", "restrict"]

const POLICY_LABELS := {
	"encourage": "Encourage",
	"hold": "Hold",
	"restrict": "Restrict",
}

const POLICY_NOTES := {
	"encourage": "Supports larger families when garden and water stocks hold steady; conscientious cohorts watch reserves closely.",
	"hold": "Steady generational pace near replacement plus modest growth toward fifteen hundred over a century.",
	"restrict": "Limits new births to conserve habitat headroom; strains trust among younger cohorts over long spans.",
}

const UNREST_LABELS := {
	"calm": "Calm",
	"uneasy": "Uneasy",
	"polarized": "Polarized split",
	"strained": "Strained",
	"breaking": "Breaking",
}

const UNREST_VARIATIONS := {
	"calm": "HUDOk",
	"uneasy": "HUDCaption",
	"polarized": "HUDWarn",
	"strained": "HUDWarn",
	"breaking": "HUDWarn",
}

const DEPARTMENT_LABELS := {
	"engineering": "Engineering & Drive",
	"hydroponics": "Gardens & Water",
	"infirmary": "Infirmary & Care",
	"navigation": "Flight & Astrometry",
	"archive": "Archive & Science",
	"habitation": "Habitation & Commons",
	"maintenance": "Hull & Systems",
	"children": "Children & Youth",
}

var crew: Dictionary = {}
var population: Dictionary = {}
var archive_trusted := false
var armed_policy := ""
var compact := false ## When true, uses denser row spacing to fit inside 960x540 console panels


func _init() -> void:
	name = "CrewPopulationPanel"
	theme = StapledonTheme.theme()
	add_theme_constant_override("separation", 6)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


# ------------------------------------------------------------------ pure cohort maths (mirrors sunholo/crew_core/cohorts.ail)

static func sum_ints(xs: Array) -> int:
	var total := 0
	for x in xs:
		total += int(x)
	return total


## Mean band * 100: 0 (all content / high trust) .. 300 (all breaking / no trust).
static func mean_band(bands: Array) -> int:
	var h := sum_ints(bands)
	if h <= 0 or bands.size() < 4:
		return 0
	var b1 := int(bands[1])
	var b2 := int(bands[2])
	var b3 := int(bands[3])
	return clampi((b1 + 2 * b2 + 3 * b3) * 100 / h, 0, 300)


## Bimodal split index, 0..100: 100 when half are at each extreme, 0 when everyone shares one band.
static func division_of(bands: Array) -> int:
	var h := sum_ints(bands)
	if h <= 0 or bands.size() < 4:
		return 0
	var d := 0
	for i in 4:
		for j in range(i + 1, 4):
			d += int(bands[i]) * int(bands[j]) * (j - i)
	return clampi(d * 400 / (3 * h * h), 0, 100)


## Strained + breaking share (breaking weighted double), raised by low/no trust: 0..100.
static func pressure_of(mood: Array, trust: Array) -> int:
	var h := sum_ints(mood)
	if h <= 0 or mood.size() < 4 or trust.size() < 4:
		return 0
	var stress := (int(mood[2]) + 2 * int(mood[3])) * 100 / (2 * h)
	var low := (int(trust[2]) + int(trust[3])) * 100 / h
	return clampi(stress * (50 + low / 2) / 100, 0, 100)


## Qualitative unrest band (D-73 OQ5): no numeric indices exposed outside trusted Archive mode.
static func unrest_band(div: int, pres: int) -> String:
	if pres >= 55:
		return "breaking"
	if div >= 45:
		return "polarized"
	if pres >= 30:
		return "strained"
	if pres >= 12 or div >= 25:
		return "uneasy"
	return "calm"


static func unrest_label(band: String) -> String:
	return str(UNREST_LABELS.get(band, "Calm"))


static func cohort_generation(c: Dictionary) -> String:
	var cid := str(c.get("id", ""))
	if cid == "children":
		return "children"
	if cid.ends_with("-shipborn"):
		return "shipborn"
	if str(c.get("generation", "")) != "":
		return str(c.get("generation", ""))
	return "founders"


static func cohort_title(c: Dictionary) -> String:
	if str(c.get("label", "")) != "":
		return str(c["label"])
	var dep := str(c.get("department", c.get("id", "")))
	var base := str(DEPARTMENT_LABELS.get(dep, dep.capitalize()))
	var gen := cohort_generation(c)
	if gen == "shipborn":
		return "%s · Ship-born" % base
	if gen == "founders" and str(c.get("id", "")) != "children":
		return base
	return base


static func generation_totals(pop: Dictionary) -> Dictionary:
	var out := {"founders": 0, "shipborn": 0, "children": 0, "total": 0}
	for c in pop.get("cohorts", []):
		if not c is Dictionary:
			continue
		var h := int(c.get("headcount", sum_ints(c.get("mood", []))))
		var gen := cohort_generation(c)
		out[gen] = int(out.get(gen, 0)) + h
		out["total"] = int(out["total"]) + h
	if int(out["total"]) == 0:
		out["total"] = int(pop.get("total", 0))
	return out


static func ship_totals(pop: Dictionary) -> Dictionary:
	var mood := [0, 0, 0, 0]
	var trust := [0, 0, 0, 0]
	var peak_div := 0
	var peak_pres := 0
	var polarized_cohorts := 0
	for c in pop.get("cohorts", []):
		if not c is Dictionary:
			continue
		var m: Array = c.get("mood", [0, 0, 0, 0])
		var t: Array = c.get("trust", [0, 0, 0, 0])
		for i in mini(4, m.size()):
			mood[i] += int(m[i])
		for i in mini(4, t.size()):
			trust[i] += int(t[i])
		var d := int(c.get("division", division_of(m)))
		var p := int(c.get("pressure", pressure_of(m, t)))
		peak_div = maxi(peak_div, d)
		peak_pres = maxi(peak_pres, p)
		if d >= 45:
			polarized_cohorts += 1
	var ship_div := division_of(mood)
	var ship_pres := pressure_of(mood, trust)
	var band := unrest_band(maxi(ship_div, peak_div), maxi(ship_pres, peak_pres))
	return {
		"mood": mood,
		"trust": trust,
		"division": ship_div,
		"pressure": ship_pres,
		"peak_division": peak_div,
		"peak_pressure": peak_pres,
		"polarized_cohorts": polarized_cohorts,
		"unrest_band": band,
	}


static func birth_policy_intent(policy: String) -> Dictionary:
	var p := policy if policy in BIRTH_POLICIES else "hold"
	return SimBridge.crew_intent("crew_birth_policy", {"command": "birth_policy", "policy": p})


# ------------------------------------------------------------------ deterministic canonical society fixtures (D-73, D-75)

static func sample_population(preset := "calm_y0") -> Dictionary:
	match preset:
		"calm_y40":
			return {
				"preset": "calm_y40",
				"total": 1175,
				"year": 40,
				"birth_policy": "hold",
				"births": 438,
				"deaths": 263,
				"archive_trusted": false,
				"resource_draw": [
					{"id": "food", "label": "Hydroponic rations", "status": "Steady", "detail": "Gardens covering all decks with seasonal surplus"},
					{"id": "water", "label": "Closed-loop water", "status": "Steady", "detail": "Reclamation loops balanced across habitation rings"},
					{"id": "habitat", "label": "Living berths", "status": "Comfortable", "detail": "Room reserved for the next generation"},
					{"id": "power", "label": "Power headroom", "status": "Steady", "detail": "Life-support and thermal loops within margin"},
				],
				"voice_quotes": [
					{"cohort": "infirmary", "voice": "medic", "emotion": "loving", "text": "The clinic saw twelve new arrivals this season; the ship-born nurses know these decks better than we did at departure."},
					{"cohort": "habitation-shipborn", "voice": "counselor", "emotion": "curious", "text": "The ship-born ask what rain sounded like on Earth, yet they call the Cathedral ring home without hesitation."},
				],
				"cohorts": [
					{"id": "engineering", "department": "engineering", "headcount": 118, "mood": [98, 17, 3, 0], "trust": [94, 20, 4, 0], "voice": "engineer"},
					{"id": "engineering-shipborn", "department": "engineering", "headcount": 64, "mood": [54, 8, 2, 0], "trust": [51, 11, 2, 0], "voice": "engineer"},
					{"id": "hydroponics", "department": "hydroponics", "headcount": 146, "mood": [124, 19, 3, 0], "trust": [118, 24, 4, 0], "voice": "counselor"},
					{"id": "infirmary", "department": "infirmary", "headcount": 112, "mood": [96, 14, 2, 0], "trust": [92, 17, 3, 0], "voice": "medic"},
					{"id": "navigation", "department": "navigation", "headcount": 96, "mood": [82, 12, 2, 0], "trust": [78, 15, 3, 0], "voice": "pilot"},
					{"id": "archive", "department": "archive", "headcount": 108, "mood": [90, 15, 3, 0], "trust": [86, 18, 4, 0], "voice": "analyst"},
					{"id": "habitation", "department": "habitation", "headcount": 144, "mood": [120, 20, 4, 0], "trust": [114, 24, 6, 0], "voice": "counselor"},
					{"id": "habitation-shipborn", "department": "habitation", "headcount": 116, "mood": [96, 17, 3, 0], "trust": [90, 22, 4, 0], "voice": "counselor"},
					{"id": "maintenance", "department": "maintenance", "headcount": 111, "mood": [92, 16, 3, 0], "trust": [88, 19, 4, 0], "voice": "engineer"},
					{"id": "children", "department": "children", "headcount": 160, "mood": [140, 18, 2, 0], "trust": [136, 20, 4, 0], "voice": "medic"},
				],
			}
		"polarized_restrict_y40":
			return {
				"preset": "polarized_restrict_y40",
				"total": 890,
				"year": 40,
				"birth_policy": "restrict",
				"births": 162,
				"deaths": 272,
				"archive_trusted": false,
				"resource_draw": [
					{"id": "food", "label": "Hydroponic rations", "status": "Conserved", "detail": "Surplus stocks held back; gardens running below capacity"},
					{"id": "water", "label": "Closed-loop water", "status": "Steady", "detail": "Reclamation reserves high under lower headcount"},
					{"id": "habitat", "label": "Living berths", "status": "Under-filled", "detail": "Empty family quarters along outer ring C"},
					{"id": "power", "label": "Power headroom", "status": "Steady", "detail": "Life-support margin wide; social strain rising"},
				],
				"voice_quotes": [
					{"cohort": "habitation-shipborn", "voice": "counselor", "emotion": "angry", "text": "Half the commons accepts the birth restriction to guard the hull; the other half asks what future we are saving the ship for."},
					{"cohort": "infirmary", "voice": "medic", "emotion": "grieving", "text": "Young couples are leaving the clinic in silence. The ship looks calm on paper, but the decks are splitting in two."},
					{"cohort": "engineering", "voice": "engineer", "emotion": "fearful", "text": "The older shifts still back caution, yet the ship-born apprentices barely speak to the watch leads anymore."},
				],
				"cohorts": [
					{"id": "engineering", "department": "engineering", "headcount": 110, "mood": [44, 6, 8, 52], "trust": [36, 10, 18, 46], "voice": "engineer"},
					{"id": "engineering-shipborn", "department": "engineering", "headcount": 58, "mood": [16, 4, 10, 28], "trust": [10, 6, 14, 28], "voice": "engineer"},
					{"id": "hydroponics", "department": "hydroponics", "headcount": 124, "mood": [48, 8, 12, 56], "trust": [34, 14, 24, 52], "voice": "counselor"},
					{"id": "infirmary", "department": "infirmary", "headcount": 96, "mood": [28, 12, 20, 36], "trust": [22, 16, 24, 34], "voice": "medic"},
					{"id": "navigation", "department": "navigation", "headcount": 82, "mood": [34, 6, 8, 34], "trust": [28, 12, 16, 26], "voice": "pilot"},
					{"id": "archive", "department": "archive", "headcount": 94, "mood": [40, 14, 14, 26], "trust": [34, 18, 20, 22], "voice": "analyst"},
					{"id": "habitation", "department": "habitation", "headcount": 112, "mood": [42, 6, 10, 54], "trust": [30, 10, 22, 50], "voice": "counselor"},
					{"id": "habitation-shipborn", "department": "habitation", "headcount": 86, "mood": [18, 4, 12, 52], "trust": [10, 6, 18, 52], "voice": "counselor"},
					{"id": "maintenance", "department": "maintenance", "headcount": 76, "mood": [30, 8, 10, 28], "trust": [24, 14, 16, 22], "voice": "engineer"},
					{"id": "children", "department": "children", "headcount": 52, "mood": [18, 16, 12, 6], "trust": [16, 16, 12, 8], "voice": "medic"},
				],
			}
		_:
			return {
				"preset": "calm_y0",
				"total": 1000,
				"year": 0,
				"birth_policy": "hold",
				"births": 0,
				"deaths": 0,
				"archive_trusted": false,
				"resource_draw": [
					{"id": "food", "label": "Hydroponic rations", "status": "Nominal", "detail": "Departure gardens seeded for one thousand aboard"},
					{"id": "water", "label": "Closed-loop water", "status": "Nominal", "detail": "Full closed-loop storage at departure"},
					{"id": "habitat", "label": "Living berths", "status": "Nominal", "detail": "One third of family berths held for future generations"},
					{"id": "power", "label": "Power headroom", "status": "Nominal", "detail": "Reactor output well above habitat draw"},
				],
				"voice_quotes": [
					{"cohort": "infirmary", "voice": "medic", "emotion": "neutral", "text": "Departure checkups are complete. Families are nervous as Earth recedes, yet the decks are steady and kind."},
					{"cohort": "engineering", "voice": "engineer", "emotion": "happy", "text": "Drive watches settled into rotation without friction. Everyone knows what their hands are responsible for."},
				],
				"cohorts": [
					{"id": "engineering", "department": "engineering", "headcount": 140, "mood": [120, 17, 3, 0], "trust": [116, 20, 4, 0], "voice": "engineer"},
					{"id": "hydroponics", "department": "hydroponics", "headcount": 150, "mood": [129, 18, 3, 0], "trust": [124, 22, 4, 0], "voice": "counselor"},
					{"id": "infirmary", "department": "infirmary", "headcount": 110, "mood": [95, 13, 2, 0], "trust": [92, 16, 2, 0], "voice": "medic"},
					{"id": "navigation", "department": "navigation", "headcount": 100, "mood": [87, 11, 2, 0], "trust": [84, 14, 2, 0], "voice": "pilot"},
					{"id": "archive", "department": "archive", "headcount": 115, "mood": [98, 14, 3, 0], "trust": [94, 18, 3, 0], "voice": "analyst"},
					{"id": "habitation", "department": "habitation", "headcount": 155, "mood": [132, 19, 4, 0], "trust": [126, 24, 5, 0], "voice": "counselor"},
					{"id": "maintenance", "department": "maintenance", "headcount": 115, "mood": [98, 14, 3, 0], "trust": [94, 18, 3, 0], "voice": "engineer"},
					{"id": "children", "department": "children", "headcount": 115, "mood": [101, 12, 2, 0], "trust": [98, 15, 2, 0], "voice": "medic"},
				],
			}


# ------------------------------------------------------------------ public API

func show_population(crew_section: Dictionary, pop_override: Dictionary = {}) -> void:
	crew = crew_section
	if not pop_override.is_empty():
		population = pop_override.duplicate(true)
	elif crew.get("population") is Dictionary and not (crew["population"] as Dictionary).is_empty():
		population = (crew["population"] as Dictionary).duplicate(true)
	else:
		population = sample_population("calm_y0")
	if population.has("archive_trusted"):
		archive_trusted = bool(population["archive_trusted"])
	armed_policy = ""
	_build()


func set_archive_trusted(trusted: bool) -> void:
	archive_trusted = trusted
	population["archive_trusted"] = trusted
	_build()


## Captain's birth policy press: first press arms, second press confirms (NT1 no-twitch).
func press_policy(policy: String) -> Array:
	if not policy in BIRTH_POLICIES:
		return []
	var cur := str(population.get("birth_policy", "hold"))
	if policy == cur:
		armed_policy = ""
		_build()
		return []
	if armed_policy != policy:
		armed_policy = policy
		_build()
		return []
	armed_policy = ""
	population["birth_policy"] = policy
	birth_policy_selected.emit(policy)
	var list := [birth_policy_intent(policy)]
	intents.emit(list)
	_build()
	return list


# ------------------------------------------------------------------ building (strictly StapledonTheme)

func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if population.is_empty():
		add_child(_lbl("No ship society manifest available yet.", "HUDHint", 13))
		return
	var gens := generation_totals(population)
	var totals := ship_totals(population)
	add_child(_summary_card(gens, totals))
	var split := HBoxContainer.new()
	split.name = "SocietyColumns"
	split.add_theme_constant_override("separation", 8)
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := _cohorts_card(totals)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.65
	split.add_child(left)
	var right := VBoxContainer.new()
	right.name = "SocietyRightColumn"
	right.add_theme_constant_override("separation", 6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.0
	right.add_child(_policy_card())
	right.add_child(_voices_card())
	right.add_child(_resources_card())
	split.add_child(right)
	add_child(split)


func _card(node_name: String, variation := "HUDCard") -> PanelContainer:
	var p := PanelContainer.new()
	p.name = node_name
	p.theme_type_variation = variation
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return p


func _lbl(text: String, variation := "HUDLabel", px := 13, wrap := true) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = variation
	l.add_theme_font_size_override("font_size", px)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.size_flags_horizontal = 0
	return l


func _summary_card(gens: Dictionary, totals: Dictionary) -> Control:
	var p := _card("SummaryCard", "HUDPanel")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	p.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	var total_n := int(population.get("total", gens["total"]))
	var yr := int(population.get("year", 0))
	var title := _lbl("Ship Society · %d Aboard · Year %d" % [total_n, yr], "HUDCardTitle", 16 if not compact else 15, false)
	title.name = "SocietyHeadline"
	top.add_child(title)

	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)

	var band := str(totals["unrest_band"])
	var band_lbl := _lbl("Ship mood: %s" % unrest_label(band), str(UNREST_VARIATIONS.get(band, "HUDLabel")), 13, false)
	band_lbl.name = "ShipUnrestBand"
	top.add_child(band_lbl)

	var arch_badge := _lbl("Archive metrics: trusted" if archive_trusted else "Qualitative view (untrusted Archive)", "HUDAccent" if archive_trusted else "HUDHint", 12, false)
	arch_badge.name = "ArchiveModeBadge"
	top.add_child(arch_badge)
	box.add_child(top)

	var sub := HBoxContainer.new()
	sub.add_theme_constant_override("separation", 14)
	var gen_text := "Generations: Founders %d · Ship-born %d · Children %d" % [int(gens["founders"]), int(gens["shipborn"]), int(gens["children"])]
	var gen_lbl := _lbl(gen_text, "HUDLabel", 12, false)
	gen_lbl.name = "GenerationSummary"
	sub.add_child(gen_lbl)

	var vital_lbl := _lbl("Births %d · Deaths %d · Policy %s" % [int(population.get("births", 0)), int(population.get("deaths", 0)), POLICY_LABELS.get(str(population.get("birth_policy", "hold")), "Hold")], "HUDHint", 12, false)
	vital_lbl.name = "VitalSummary"
	sub.add_child(vital_lbl)
	box.add_child(sub)

	var ship_bars := HBoxContainer.new()
	ship_bars.name = "ShipAggregateBars"
	ship_bars.add_theme_constant_override("separation", 12)
	ship_bars.add_child(_lbl("Overall mood", "HUDCaption", 12, false))
	var m_bar := BandBar.new()
	m_bar.name = "ShipMoodBar"
	m_bar.kind = "mood"
	m_bar.bands = totals["mood"]
	m_bar.division_val = int(totals["division"])
	m_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ship_bars.add_child(m_bar)
	ship_bars.add_child(_lbl("Captain trust", "HUDCaption", 12, false))
	var t_bar := BandBar.new()
	t_bar.name = "ShipTrustBar"
	t_bar.kind = "trust"
	t_bar.bands = totals["trust"]
	t_bar.division_val = division_of(totals["trust"])
	t_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ship_bars.add_child(t_bar)
	box.add_child(ship_bars)

	if archive_trusted:
		var arch_line := _lbl("Trusted Archive telemetry · Ship division %d · Peak cohort division %d · Peak pressure %d · Split cohorts %d" % [
			int(totals["division"]), int(totals["peak_division"]), int(totals["peak_pressure"]), int(totals["polarized_cohorts"])
		], "HUDAccent", 12)
		arch_line.name = "TrustedArchiveSummary"
		box.add_child(arch_line)
	return p


func _cohorts_card(_totals: Dictionary) -> Control:
	var p := _card("CohortsCard", "HUDCard")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	p.add_child(box)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	hdr.add_child(_lbl("COHORTS BY DEPARTMENT & GENERATION", "HUDCaption", 12, false))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(gap)
	hdr.add_child(_lbl("Mood: Content · Uneasy · Strained · Breaking", "HUDHint", 11 if compact else 12, false))
	box.add_child(hdr)

	var list := VBoxContainer.new()
	list.name = "CohortRows"
	list.add_theme_constant_override("separation", 3 if compact else 4)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for c in population.get("cohorts", []):
		if c is Dictionary:
			list.add_child(_cohort_row(c))
	box.add_child(list)
	return p


func _cohort_row(c: Dictionary) -> Control:
	var cid := str(c.get("id", ""))
	var mood: Array = c.get("mood", [0, 0, 0, 0])
	var trust: Array = c.get("trust", [0, 0, 0, 0])
	var head := int(c.get("headcount", sum_ints(mood)))
	var div := int(c.get("division", division_of(mood)))
	var pres := int(c.get("pressure", pressure_of(mood, trust)))
	var band := unrest_band(div, pres)
	var voice := str(c.get("voice", ""))

	var row := HBoxContainer.new()
	row.name = "Cohort_" + cid
	row.add_theme_constant_override("separation", 8)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.set_meta("cohort_id", cid)
	row.set_meta("unrest_band", band)
	row.set_meta("division", div)
	row.set_meta("pressure", pres)

	if voice != "":
		var face := TextureRect.new()
		face.name = "VoiceFace_" + cid
		face.texture = CrewPage.face(voice, "angry" if band in ["polarized", "breaking"] else ("sad" if band == "strained" else "neutral"))
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		face.custom_minimum_size = Vector2(26, 26)
		face.tooltip_text = "Spoken for by %s" % _speaker_name(voice)
		row.add_child(face)

	var meta := VBoxContainer.new()
	meta.custom_minimum_size = Vector2(218 if not compact else 188, 0)
	meta.add_theme_constant_override("separation", 0)
	var name_l := _lbl("%s (%d)" % [cohort_title(c), head], "HUDLabel", 12, false)
	name_l.name = "CohortName_" + cid
	meta.add_child(name_l)
	var spk := _lbl("Voice: %s" % (_speaker_name(voice) if voice != "" else "Unassigned"), "HUDHint", 11 if compact else 12, false)
	spk.name = "CohortVoice_" + cid
	meta.add_child(spk)
	row.add_child(meta)

	var bars := VBoxContainer.new()
	bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars.add_theme_constant_override("separation", 2)
	bars.alignment = BoxContainer.ALIGNMENT_CENTER
	var mbar := BandBar.new()
	mbar.name = "MoodBar_" + cid
	mbar.kind = "mood"
	mbar.bands = mood
	mbar.division_val = div
	mbar.custom_minimum_size = Vector2(120, 10)
	mbar.tooltip_text = "Mood distribution: content %d, uneasy %d, strained %d, breaking %d" % [int(mood[0]), int(mood[1]), int(mood[2]), int(mood[3])]
	bars.add_child(mbar)

	var tbar := BandBar.new()
	tbar.name = "TrustBar_" + cid
	tbar.kind = "trust"
	tbar.bands = trust
	tbar.division_val = division_of(trust)
	tbar.custom_minimum_size = Vector2(120, 7)
	tbar.tooltip_text = "Captain trust: high %d, fair %d, low %d, none %d" % [int(trust[0]), int(trust[1]), int(trust[2]), int(trust[3])]
	bars.add_child(tbar)
	row.add_child(bars)

	var status_col := VBoxContainer.new()
	status_col.custom_minimum_size = Vector2(118 if archive_trusted else 98, 0)
	status_col.alignment = BoxContainer.ALIGNMENT_CENTER
	status_col.add_theme_constant_override("separation", 0)
	var band_l := _lbl(unrest_label(band), str(UNREST_VARIATIONS.get(band, "HUDLabel")), 12, false)
	band_l.name = "UnrestBand_" + cid
	status_col.add_child(band_l)
	if archive_trusted:
		var num_l := _lbl("Div %d · Pres %d" % [div, pres], "HUDAccent", 11 if compact else 12, false)
		num_l.name = "ArchiveMetric_" + cid
		status_col.add_child(num_l)
	row.add_child(status_col)
	return row


func _policy_card() -> Control:
	var p := _card("BirthPolicyCard", "HUDCard")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	p.add_child(box)
	box.add_child(_lbl("BIRTH POLICY (CAPTAIN'S DUTY)", "HUDCaption", 12))

	var cur := str(population.get("birth_policy", "hold"))
	var row := HBoxContainer.new()
	row.name = "BirthPolicyButtons"
	row.add_theme_constant_override("separation", 6)
	for pol in BIRTH_POLICIES:
		var b := Button.new()
		b.name = "BirthPolicy_" + pol
		b.focus_mode = Control.FOCUS_NONE
		b.theme_type_variation = "HUDSelected" if pol == cur else "HUDButton"
		b.text = ("Confirm: " + str(POLICY_LABELS[pol])) if armed_policy == pol else str(POLICY_LABELS[pol])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: press_policy(pol))
		b.set_meta("birth_policy", pol)
		row.add_child(b)
	box.add_child(row)

	var note_key := armed_policy if armed_policy != "" else cur
	var note := _lbl(str(POLICY_NOTES.get(note_key, "")), "HUDHint", 12)
	note.name = "BirthPolicyNote"
	box.add_child(note)
	if armed_policy != "":
		var arm := _lbl("Press %s once more to record this birth policy in the ship log." % str(POLICY_LABELS[armed_policy]), "HUDAccent", 12)
		arm.name = "BirthPolicyArmedHint"
		box.add_child(arm)
	return p


func _voices_card() -> Control:
	var p := _card("CohortVoicesCard", "HUDCard")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	p.add_child(box)
	box.add_child(_lbl("COHORT VOICES", "HUDCaption", 12))

	var quotes: Array = population.get("voice_quotes", [])
	if quotes.is_empty():
		box.add_child(_lbl("Featured crew speak for their cohorts when pressure builds.", "HUDHint", 12))
		return p
	for i in mini(quotes.size(), 2 if compact else 3):
		var q: Dictionary = quotes[i]
		var voice := str(q.get("voice", ""))
		var emo := str(q.get("emotion", "neutral"))
		var qrow := HBoxContainer.new()
		qrow.name = "VoiceQuote_%d" % i
		qrow.add_theme_constant_override("separation", 8)
		if voice != "":
			var face := TextureRect.new()
			face.texture = CrewPage.face(voice, emo)
			face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			face.custom_minimum_size = Vector2(36, 36)
			qrow.add_child(face)
		var qcol := VBoxContainer.new()
		qcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qcol.add_theme_constant_override("separation", 1)
		var cohort_id := str(q.get("cohort", ""))
		qcol.add_child(_lbl("%s · for %s" % [_speaker_name(voice), cohort_title({"id": cohort_id, "department": cohort_id.trim_suffix("-shipborn")})], "HUDAccent", 12))
		qcol.add_child(_lbl("“%s”" % str(q.get("text", "")), "HUDLabel", 12))
		qrow.add_child(qcol)
		box.add_child(qrow)
	return p


func _resources_card() -> Control:
	var p := _card("ResourceDrawCard", "HUDCard")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	p.add_child(box)
	box.add_child(_lbl("RESOURCE DRAW (READOUT)", "HUDCaption", 12))

	var draws: Array = population.get("resource_draw", [])
	for r in draws:
		if not r is Dictionary:
			continue
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		line.add_child(_lbl(str(r.get("label", r.get("id", ""))), "HUDLabel", 12, false))
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(gap)
		line.add_child(_lbl(str(r.get("status", "Nominal")), "HUDOk" if str(r.get("status", "")) in ["Nominal", "Steady", "Comfortable"] else "HUDCaption", 12, false))
		box.add_child(line)

	var used: Array = crew.get("used", [])
	if not used.is_empty():
		var parts := PackedStringArray()
		for u in used:
			if u is Dictionary:
				parts.append("%s: %s" % [CrewPage.resource_short(str(u.get("id", ""))), str(u.get("physical", ""))])
		box.add_child(_lbl("Crew stocks drawn: " + ", ".join(parts), "HUDHint", 11))
	return p


func _speaker_name(voice_id: String) -> String:
	if voice_id == "":
		return "Unassigned"
	if not crew.is_empty():
		return CrewPage.display_name(crew, voice_id)
	return CrewPage.role(voice_id)


# ------------------------------------------------------------------ 4-band visual distribution bar (StapledonTheme palette)

class BandBar extends Control:
	var kind := "mood" # "mood" or "trust"
	var bands: Array = [0, 0, 0, 0]
	var division_val := 0

	func _init() -> void:
		custom_minimum_size = Vector2(120, 12)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _palette() -> Array:
		if kind == "trust":
			return [StapledonTheme.MINT, StapledonTheme.TEAL_LIGHT, StapledonTheme.OCHRE, StapledonTheme.CORAL]
		return [StapledonTheme.TEAL, StapledonTheme.OCHRE_LIGHT, StapledonTheme.OCHRE, StapledonTheme.CORAL]

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, StapledonTheme.NIGHT, true)
		var total := 0
		for b in bands:
			total += maxi(0, int(b))
		var colors := _palette()
		if total > 0:
			var x := 0.0
			for i in mini(4, bands.size()):
				var count := maxi(0, int(bands[i]))
				if count <= 0:
					continue
				var w := size.x * float(count) / float(total)
				draw_rect(Rect2(x, 0.0, w, size.y), colors[i], true)
				if x > 0.5:
					draw_line(Vector2(x, 0.0), Vector2(x, size.y), StapledonTheme.INK, 1.0)
				x += w
		draw_rect(rect, StapledonTheme.INK, false, 1.5)
		if division_val >= 45:
			# Bimodal split marker: two crisp cream chevrons at the center line to distinguish split from uniform mean
			var cx := size.x * 0.5
			draw_line(Vector2(cx, 0.0), Vector2(cx, size.y), StapledonTheme.CREAM, 2.0)
