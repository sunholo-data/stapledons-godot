class_name ArchivePresenceView
extends Control
## R2-ARCHIVE-NPC A3 (design_docs/planned/r2/archive-npc.md §A3):
## Non-human Spire Presence visual for the Archive terminal call panel and the Crew Console card.
## Never a human face: renders light and surface patterns fused into the spire's dark material
## across all 5 canonical states:
##   listening  - calm teal/mint concentric lattice awaiting a question
##   answering  - luminous ochre/cream aurora ribbons streaming along the spire spine
##   unsure     - drifting violet/ochre hesitant arcs (inference, not settled memory)
##   failing    - fractured coral/dim lattice with seam dropouts (low integrity / misremembering)
##   the_spire  - counter-rotating aurora & geometric spire-pattern interference
## Strictly StapledonTheme compliant (0 StyleBoxFlat.new, 0 add_theme_color_override) and 100%
## in-world wording (D-67 / D-68).

const SHADER_PATH := "res://interior/archive_presence.gdshader"

const STATES := ["listening", "answering", "unsure", "failing", "the_spire"]

const STATE_IDS := {
	"listening": 0,
	"answering": 1,
	"unsure": 2,
	"failing": 3,
	"the_spire": 4,
}

const STATE_LABELS := {
	"listening": "Listening",
	"answering": "Answering",
	"unsure": "Unsure",
	"failing": "Failing",
	"the_spire": "The Spire",
}

const STATE_CAPTIONS := {
	"listening": "Calm lattice along the spire surface, holding the terminal open.",
	"answering": "Clear golden threads gathering along the core as the Archive recalls.",
	"unsure": "Drifting half-rings; the Archive is inferring beyond its intact records.",
	"failing": "Broken lattice seams; memory integrity is low and entries are slipping.",
	"the_spire": "Counter-rotating aurora in the basalt; the Archive grows confused where it meets the spire.",
}

const STATE_VARIATIONS := {
	"listening": "HUDAccent",
	"answering": "HUDOk",
	"unsure": "HUDCaption",
	"failing": "HUDWarn",
	"the_spire": "HUDCardTitle",
}

const SPIRE_KEYWORDS := ["spire", "basalt", "pillar", "core fused", "surface pattern", "aurora", "higgs", "engine core"]

var presence_state := "listening"
var integrity_pct := 88.0
var confidence_pct := 82.0
var phase := 0.0
var show_overlay_glyphs := true
var spire_resonance_band := "calm"
var spire_clue_id := ""
var spire_archive_note := ""
var spire_light_pulse := 0.0
var spire_hum_detune_cents := 0.0

var _rect: ColorRect = null
var _mat: ShaderMaterial = null
var _glyphs: _LatticeOverlay = null


func _init() -> void:
	name = "ArchivePresenceView"
	theme = StapledonTheme.theme()
	custom_minimum_size = Vector2(96, 96)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ensure_layers()
	_sync_visuals()


func _ensure_layers() -> void:
	if _rect != null:
		return
	_rect = ColorRect.new()
	_rect.name = "PresenceSurface"
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.color = StapledonTheme.NIGHT
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(SHADER_PATH):
		var sh: Shader = load(SHADER_PATH) as Shader
		if sh != null:
			_mat = ShaderMaterial.new()
			_mat.shader = sh
			_rect.material = _mat
	add_child(_rect)

	_glyphs = _LatticeOverlay.new()
	_glyphs.name = "PresenceLattice"
	_glyphs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glyphs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_glyphs)


## Set the Archive presence visual state deterministically (phase controls animation frame).
func set_presence_state(state_name: String, integrity := -1.0, confidence := -1.0, phase_val := -1.0) -> void:
	presence_state = state_name if state_name in STATES else "listening"
	if integrity >= 0.0:
		integrity_pct = clampf(integrity, 0.0, 100.0)
	if confidence >= 0.0:
		confidence_pct = clampf(confidence, 0.0, 100.0)
	if phase_val >= 0.0:
		phase = phase_val
	_sync_visuals()


func set_phase(phase_val: float) -> void:
	phase = phase_val
	_sync_visuals()


## Wave 6 SD3: apply a diegetic Spire resonance cue smoothly without blocking console access.
## Transitions listening / unsure / the_spire and exposes the in-world archive_note caption.
func apply_spire_cue(raw_cue: Dictionary, phase_val := -1.0) -> String:
	var cue := SpireResonanceCue.normalize_cue(raw_cue)
	spire_resonance_band = str(cue["resonance_band"])
	spire_clue_id = str(cue["clue_id"])
	spire_archive_note = str(cue["archive_note"])
	spire_light_pulse = float(cue["light_pulse"])
	spire_hum_detune_cents = float(cue["hum_detune_cents"])
	var hint := str(cue["presence_hint"])
	var next_conf := confidence_pct
	if hint == "unsure":
		next_conf = minf(confidence_pct, 46.0)
	elif hint == "listening":
		next_conf = maxf(confidence_pct, 78.0)
	set_presence_state(hint, integrity_pct, next_conf, phase_val)
	return presence_state


func clear_spire_cue() -> void:
	spire_resonance_band = "calm"
	spire_clue_id = ""
	spire_archive_note = ""
	spire_light_pulse = 0.0
	spire_hum_detune_cents = 0.0
	set_presence_state("listening", integrity_pct, maxf(confidence_pct, 78.0))


func active_caption() -> String:
	if not spire_archive_note.is_empty():
		return spire_archive_note
	return state_caption(presence_state)


func _palette_for(state_name: String) -> Array:
	match state_name:
		"listening":
			return [StapledonTheme.TEAL, StapledonTheme.TEAL_LIGHT]
		"answering":
			return [StapledonTheme.OCHRE, StapledonTheme.OCHRE_LIGHT]
		"unsure":
			return [StapledonTheme.VIOLET, StapledonTheme.OCHRE_LIGHT]
		"failing":
			return [StapledonTheme.CORAL, StapledonTheme.DIM]
		"the_spire":
			return [StapledonTheme.VIOLET, StapledonTheme.TEAL_LIGHT]
		_:
			return [StapledonTheme.TEAL, StapledonTheme.TEAL_LIGHT]


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _mat != null:
		var aspect := size.x / maxf(1.0, size.y) if size.y > 1.0 else 1.0
		_mat.set_shader_parameter("u_aspect", aspect)


func _sync_visuals() -> void:
	_ensure_layers()
	var pal := _palette_for(presence_state)
	var primary: Color = pal[0]
	var secondary: Color = pal[1]
	tooltip_text = "%s — %s" % [state_label(presence_state), active_caption()]
	if _mat != null:
		_mat.set_shader_parameter("u_state", int(STATE_IDS.get(presence_state, 0)))
		_mat.set_shader_parameter("u_phase", phase)
		_mat.set_shader_parameter("u_integrity", integrity_pct / 100.0)
		_mat.set_shader_parameter("u_confidence", confidence_pct / 100.0)
		var aspect := size.x / maxf(1.0, size.y) if size.y > 1.0 else (custom_minimum_size.x / maxf(1.0, custom_minimum_size.y))
		_mat.set_shader_parameter("u_aspect", aspect)
		_mat.set_shader_parameter("u_bg_color", StapledonTheme.NIGHT)
		_mat.set_shader_parameter("u_ink_color", StapledonTheme.INK)
		_mat.set_shader_parameter("u_primary_color", primary)
		_mat.set_shader_parameter("u_secondary_color", secondary)
		_mat.set_shader_parameter("u_cream_color", StapledonTheme.CREAM)
	if _glyphs != null:
		_glyphs.visible = show_overlay_glyphs
		_glyphs.state_name = presence_state
		_glyphs.phase = phase
		_glyphs.integrity_norm = integrity_pct / 100.0
		_glyphs.primary_col = primary
		_glyphs.secondary_col = secondary
		_glyphs.queue_redraw()


static func state_label(state_name: String) -> String:
	return str(STATE_LABELS.get(state_name, "Listening"))


static func state_caption(state_name: String) -> String:
	return str(STATE_CAPTIONS.get(state_name, STATE_CAPTIONS["listening"]))


static func state_variation(state_name: String) -> String:
	return str(STATE_VARIATIONS.get(state_name, "HUDAccent"))


static func is_spire_question(text: String) -> bool:
	var low := text.to_lower()
	for kw in SPIRE_KEYWORDS:
		if low.contains(kw):
			return true
	return false


## Canonical 5-state derivation mirroring sim/crew_work_effects.ail presenceStateOf().
static func derive_state(integrity: int, confidence: int, ask_state := "idle", question_or_topic := "") -> String:
	if is_spire_question(question_or_topic):
		return "the_spire"
	if integrity <= 35 or ask_state == "damaged":
		return "failing"
	if ask_state == "waiting" or ask_state == "idle":
		return "listening"
	if confidence < 50 or ask_state == "offline":
		return "unsure"
	return "answering"


class _LatticeOverlay extends Control:
	var state_name := "listening"
	var phase := 0.0
	var integrity_norm := 0.85
	var primary_col := StapledonTheme.TEAL
	var secondary_col := StapledonTheme.TEAL_LIGHT

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 2.0 or h <= 2.0:
			return
		var center := Vector2(w * 0.5, h * 0.5)
		var rad := minf(w, h) * 0.42
		var stroke := maxf(1.2, minf(w, h) * 0.014)

		match state_name:
			"listening":
				var pulse := 0.04 * sin(phase * 2.0)
				draw_arc(center, rad * (0.48 + pulse), 0.0, TAU, 36, Color(secondary_col, 0.72), stroke, true)
				draw_arc(center, rad * (0.78 - pulse * 0.6), 0.0, TAU, 48, Color(primary_col, 0.50), stroke * 0.85, true)
				draw_line(Vector2(center.x, h * 0.12), Vector2(center.x, h * 0.88), Color(secondary_col, 0.42), stroke, true)
				draw_circle(center, rad * 0.11, Color(StapledonTheme.CREAM, 0.78))
			"answering":
				for k in 3:
					var f := 0.34 + float(k) * 0.24
					var a0 := phase * 0.6 + float(k) * 0.5
					draw_arc(center, rad * f, a0, a0 + TAU * 0.82, 40, Color(secondary_col if k == 0 else primary_col, 0.82 - float(k) * 0.16), stroke * 1.1, true)
				var diamond := PackedVector2Array([
					center + Vector2(0.0, -rad * 0.58),
					center + Vector2(rad * 0.36, 0.0),
					center + Vector2(0.0, rad * 0.58),
					center + Vector2(-rad * 0.36, 0.0),
					center + Vector2(0.0, -rad * 0.58),
				])
				draw_polyline(diamond, Color(StapledonTheme.CREAM, 0.72), stroke, true)
				draw_circle(center, rad * 0.13, Color(StapledonTheme.CREAM, 0.92))
			"unsure":
				var drift := Vector2(sin(phase * 1.4) * rad * 0.09, -cos(phase * 1.1) * rad * 0.06)
				for seg in 4:
					var start_a := phase * 0.5 + float(seg) * (TAU / 4.0) + 0.18
					draw_arc(center + drift, rad * 0.56, start_a, start_a + 0.95, 18, Color(secondary_col, 0.74), stroke, true)
				for seg in 3:
					var start_b := -phase * 0.4 + float(seg) * (TAU / 3.0)
					draw_arc(center - drift * 0.6, rad * 0.82, start_b, start_b + 0.78, 16, Color(primary_col, 0.58), stroke * 0.9, true)
				draw_arc(center + drift * 0.4, rad * 0.22, 0.0, TAU, 24, Color(StapledonTheme.CREAM, 0.52), stroke * 0.85, true)
			"failing":
				# Broken arcs and jagged seam scars for low integrity / misremembering
				draw_arc(center, rad * 0.58, 0.2, 1.7, 16, Color(primary_col, 0.82), stroke * 1.1, true)
				draw_arc(center + Vector2(rad * 0.08, -rad * 0.05), rad * 0.58, 2.35, 3.85, 16, Color(primary_col, 0.72), stroke, true)
				draw_arc(center + Vector2(-rad * 0.07, rad * 0.06), rad * 0.58, 4.5, 5.7, 14, Color(secondary_col, 0.55), stroke * 0.9, true)
				var y_breaks := [0.28, 0.50, 0.71]
				for idx in y_breaks.size():
					var yy := h * float(y_breaks[idx])
					var dx := (rad * 0.14) * (1.0 if idx % 2 == 0 else -1.0)
					draw_line(Vector2(w * 0.14, yy), Vector2(center.x + dx, yy), Color(primary_col, 0.68), stroke, true)
					draw_line(Vector2(center.x + dx + rad * 0.18, yy + stroke * 1.6), Vector2(w * 0.86, yy + stroke * 1.6), Color(secondary_col, 0.48), stroke * 0.85, true)
			"the_spire":
				# Counter-rotating spiral filaments and nested spire hexagrams
				for arm in 5:
					var pts := PackedVector2Array()
					var base_a := float(arm) * (TAU / 5.0) + phase * 0.7
					for step in 18:
						var frac := float(step) / 17.0
						var rr := rad * (0.14 + 0.78 * frac)
						var aa := base_a + frac * 1.85
						pts.append(center + Vector2(cos(aa), sin(aa)) * rr)
					draw_polyline(pts, Color(secondary_col if arm % 2 == 0 else primary_col, 0.72), stroke, true)
				var hex := PackedVector2Array()
				for k in 7:
					var a := float(k) * (TAU / 6.0) - phase * 0.45
					hex.append(center + Vector2(cos(a), sin(a)) * rad * 0.44)
				draw_polyline(hex, Color(StapledonTheme.CREAM, 0.76), stroke, true)
				draw_circle(center, rad * 0.12, Color(StapledonTheme.TEAL_LIGHT, 0.92))
