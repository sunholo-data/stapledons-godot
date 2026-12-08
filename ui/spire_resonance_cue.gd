class_name SpireResonanceCue
extends RefCounted
## Wave 6 SD3 Diegetic Spire Coupling (design_docs/planned/r3/strategy-playtest-and-spire-director.md §D3–§D5):
## Applies canonical pure-AILANG Spire cues (sim/orchestrator.ail encodeSpireCueJson) deterministically
## to ArchivePresenceView and bridge Spire lighting/hum modulation without blocking StrategyDock 0 ms access.
## Strictly StapledonTheme compliant (zero StyleBoxFlat.new, zero add_theme_color_override) and 100%
## in-world wording (D-67 / D-68): zero fourth-wall terms ever reach visible UI captions or tooltips.

const BANDS := ["calm", "attentive", "echo"]
const PRESENCE_HINTS := ["listening", "unsure", "the_spire"]
const MAX_HUM_DETUNE_CENTS := 18.0

## Calm default cue used when offline, damped, or when an invalid/malformed payload arrives.
const CALM_CUE := {
	"resonance_band": "calm",
	"presence_hint": "listening",
	"light_pulse": 0.0,
	"hum_detune_cents": 0.0,
	"clue_id": "",
	"archive_note": "",
}

## Forbidden fourth-wall words and digits that must never surface in player-visible Spire/Archive notes.
const FORBIDDEN_RE_PATTERN := "(?i)(\\b(orchestrator|director|tension|ai|game|games|gameplay|player|simulation|simulator|multiverse|loop|loops|reset|iteration|placeholder|shader)\\b|\\barc_|\\bai_|[0-9])"


static func is_in_world_clean(text: String) -> bool:
	if text.is_empty():
		return true
	var re := RegEx.create_from_string(FORBIDDEN_RE_PATTERN)
	return re.search(text) == null


static func normalize_cue(raw: Dictionary) -> Dictionary:
	if raw.is_empty():
		return CALM_CUE.duplicate()
	var band := str(raw.get("resonance_band", "calm"))
	if not (band in BANDS):
		band = "calm"
	var hint := str(raw.get("presence_hint", "listening"))
	if not (hint in PRESENCE_HINTS):
		hint = "listening"
	var pulse := clampf(float(raw.get("light_pulse", 0.0)), 0.0, 1.0)
	var detune := clampf(float(raw.get("hum_detune_cents", 0.0)), 0.0, MAX_HUM_DETUNE_CENTS)
	var clue_id := str(raw.get("clue_id", "")).strip_edges()
	var note := str(raw.get("archive_note", "")).strip_edges()
	if not is_in_world_clean(note):
		note = ""
	if band == "calm":
		hint = "listening"
		clue_id = ""
		note = ""
	return {
		"resonance_band": band,
		"presence_hint": hint,
		"light_pulse": pulse,
		"hum_detune_cents": detune,
		"clue_id": clue_id,
		"archive_note": note,
	}


static func parse_cue_json(json_text: String) -> Dictionary:
	if json_text.strip_edges().is_empty():
		return CALM_CUE.duplicate()
	var parsed: Variant = JSON.parse_string(json_text)
	if not (parsed is Dictionary):
		return CALM_CUE.duplicate()
	return normalize_cue(parsed as Dictionary)


## Non-blocking bridge Spire key-light modulation derived from the diegetic cue.
## Returns bounded multipliers around ShipLighting.SPIRE_BASE / SPIRE_COLOUR so repeated updates
## never compound drift and bridge readability stays intact.
static func light_modulation(raw_cue: Dictionary, phase := 0.0) -> Dictionary:
	var cue := normalize_cue(raw_cue)
	var band: String = cue["resonance_band"]
	var pulse: float = float(cue["light_pulse"])
	var wave := 0.5 + 0.5 * sin(phase * 1.8)
	var band_scale := 0.0 if band == "calm" else (0.55 if band == "attentive" else 1.0)
	var energy_mult := 1.0 + band_scale * pulse * (0.06 + 0.12 * wave)
	var lamp_mult := 1.0 + band_scale * pulse * (0.10 + 0.20 * wave)
	var tint_blend := clampf(band_scale * pulse * 0.35, 0.0, 0.35)
	var warm_base := Color(1.0, 0.80, 0.58)
	var spire_tint := StapledonTheme.VIOLET if band == "echo" else StapledonTheme.TEAL_LIGHT
	var shifted := warm_base.lerp(spire_tint, tint_blend)
	return {
		"resonance_band": band,
		"light_pulse": pulse,
		"pulse_wave": wave,
		"energy_multiplier": energy_mult,
		"lamp_emission_multiplier": lamp_mult,
		"tint_blend": tint_blend,
		"shifted_color": shifted,
	}


## Non-blocking Spire tonal hum modulation (D-113 / D-101): bounded detune in 0..18 cents.
static func hum_modulation(raw_cue: Dictionary) -> Dictionary:
	var cue := normalize_cue(raw_cue)
	var detune: float = float(cue["hum_detune_cents"])
	var band: String = cue["resonance_band"]
	var pitch_scale := pow(2.0, detune / 1200.0)
	var harmonic_drift := clampf(detune / MAX_HUM_DETUNE_CENTS, 0.0, 1.0)
	return {
		"resonance_band": band,
		"detune_cents": detune,
		"pitch_scale": pitch_scale,
		"harmonic_drift": harmonic_drift,
		"damped_quiet": band == "calm" and detune <= 2.5,
	}


## Deterministically applies a Spire cue to ArchivePresenceView and returns the coupled readouts.
static func apply_to_presence(view: ArchivePresenceView, raw_cue: Dictionary, phase := -1.0) -> Dictionary:
	var cue := normalize_cue(raw_cue)
	var state_name := "listening"
	var caption := ""
	if view != null:
		state_name = view.apply_spire_cue(cue, phase)
		caption = view.active_caption()
	var state_id := int(ArchivePresenceView.STATE_IDS.get(state_name, 0))
	return {
		"cue": cue,
		"presence_state": state_name,
		"state_id": state_id,
		"caption": caption,
		"light": light_modulation(cue, maxf(0.0, phase)),
		"hum": hum_modulation(cue),
	}


## Applies non-compounding Spire lamp modulation to a ShipLighting rig Dictionary when present.
static func apply_to_lighting_rig(rig: Dictionary, raw_cue: Dictionary, phase := 0.0) -> Dictionary:
	var mod := light_modulation(raw_cue, phase)
	if rig.is_empty():
		return mod
	var spire_light: Variant = rig.get("spire", null)
	if spire_light is OmniLight3D:
		var omni := spire_light as OmniLight3D
		var base_e := float(rig.get("spire_base", 8.0))
		omni.light_energy = base_e * float(mod["energy_multiplier"])
		omni.light_color = mod["shifted_color"] as Color
	var spire_lamp: Variant = rig.get("spire_lamp", null)
	if spire_lamp is MeshInstance3D:
		var mesh_inst := spire_lamp as MeshInstance3D
		if mesh_inst.material_override is StandardMaterial3D:
			var mat := mesh_inst.material_override as StandardMaterial3D
			var lamp_base := float(rig.get("spire_lamp_base", 2.5))
			mat.emission_energy_multiplier = lamp_base * float(mod["lamp_emission_multiplier"])
			mat.emission = mod["shifted_color"] as Color
	return mod
