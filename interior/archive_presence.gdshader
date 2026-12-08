// R2-ARCHIVE-NPC A3: Non-human Spire Presence canvas shader for the Archive terminal and Crew Console.
// Renders light and surface patterns fused into the dark spire material across all 5 canonical states:
//   0 = listening  (calm teal/mint concentric lattice awaiting a question)
//   1 = answering  (luminous ochre/cream harmonic ribbons streaming along the spire axis)
//   2 = unsure     (drifting violet/ochre hesitant arcs — inference, not settled memory)
//   3 = failing    (fractured coral/dim lattice with dropout gaps as integrity falls)
//   4 = the_spire  (counter-rotating aurora & geometric spire-pattern interference)
shader_type canvas_item;

uniform int u_state = 0;
uniform float u_phase = 0.0;
uniform float u_integrity = 0.85;
uniform float u_confidence = 0.80;
uniform float u_aspect = 1.0;
uniform vec4 u_bg_color : source_color = vec4(0.043, 0.051, 0.086, 1.0);
uniform vec4 u_ink_color : source_color = vec4(0.129, 0.102, 0.200, 1.0);
uniform vec4 u_primary_color : source_color = vec4(0.247, 0.498, 0.525, 1.0);
uniform vec4 u_secondary_color : source_color = vec4(0.561, 0.827, 0.839, 1.0);
uniform vec4 u_cream_color : source_color = vec4(0.937, 0.890, 0.784, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float ring_glow(float dist, float radius, float width) {
	float d = abs(dist - radius);
	return exp(-(d * d) / max(0.0002, width * width));
}

void fragment() {
	vec2 uv = UV;
	vec2 p_raw = uv * 2.0 - 1.0;
	vec2 p = p_raw;
	if (u_aspect > 1.0) {
		p.x *= u_aspect;
	} else {
		p.y /= max(0.25, u_aspect);
	}
	float r = length(p);
	float ang = atan(p.y, p.x);
	float t = u_phase;

	// Spire basalt ground with subtle vertical stone grain and vignette
	float spine = exp(-abs(p.x) * 4.8);
	float grain = sin(uv.y * 54.0 + sin(uv.x * 18.0) * 1.6) * 0.5 + 0.5;
	vec3 col = mix(u_bg_color.rgb, u_ink_color.rgb, 0.25 + 0.35 * spine + 0.08 * grain);

	// Subtle architectural spire facets behind the light
	float facet = smoothstep(0.92, 0.99, abs(sin(p.x * 9.0 + p.y * 2.5))) * 0.12;
	col += u_ink_color.rgb * facet;

	if (u_state == 0) {
		// listening: calm concentric resonance rings + steady central filament
		float breathe = 0.5 + 0.5 * sin(t * 2.0);
		float r1 = ring_glow(r, 0.30 + 0.04 * breathe, 0.045);
		float r2 = ring_glow(r, 0.54 - 0.03 * breathe, 0.035);
		float r3 = ring_glow(r, 0.76 + 0.02 * sin(t * 1.3), 0.025);
		float filament = exp(-abs(p.x) * 18.0) * (0.45 + 0.35 * cos(p.y * 6.0 - t * 2.2));
		float lattice = smoothstep(0.86, 0.99, cos(ang * 6.0 + t * 0.4)) * exp(-abs(r - 0.54) * 5.0);
		col += u_primary_color.rgb * (r1 * 0.75 + r2 * 0.55 + r3 * 0.35 + filament * 0.65);
		col += u_secondary_color.rgb * (r1 * 0.45 + lattice * 0.55 + exp(-r * 5.5) * (0.45 + 0.25 * breathe));
	} else if (u_state == 1) {
		// answering: bright ochre/cream crystalline aurora streaming outward
		float wave_a = sin(p.y * 8.0 - t * 3.4 + p.x * 3.0);
		float wave_b = cos(p.y * 12.0 - t * 2.6 - p.x * 4.5);
		float aurora = exp(-abs(p.x - 0.16 * wave_a) * 6.5) * 0.9 + exp(-abs(p.x + 0.22 * wave_b) * 8.0) * 0.65;
		float nodes = ring_glow(r, 0.26, 0.05) + ring_glow(r, 0.50, 0.035) * (0.65 + 0.35 * sin(ang * 8.0 - t * 2.0));
		float core = exp(-r * 4.2) * (0.75 + 0.25 * sin(t * 3.0));
		col += u_primary_color.rgb * (aurora * 0.85 + nodes * 0.75);
		col += u_secondary_color.rgb * (aurora * 0.55 + core * 0.85);
		col += u_cream_color.rgb * (core * 0.60 + exp(-abs(p.x) * 26.0) * 0.35);
	} else if (u_state == 2) {
		// unsure: drifting fragmented rings with phase hesitation (inference)
		float drift = sin(t * 1.4) * 0.08;
		vec2 p_off = p + vec2(drift, -drift * 0.6);
		float r_off = length(p_off);
		float ang_off = atan(p_off.y, p_off.x);
		float broken_arc_a = ring_glow(r_off, 0.42, 0.04) * smoothstep(0.15, 0.85, sin(ang_off * 3.0 + t * 1.1));
		float broken_arc_b = ring_glow(r, 0.64, 0.035) * smoothstep(0.20, 0.90, cos(ang * 4.0 - t * 0.9));
		float haze = exp(-r_off * 2.8) * (0.45 + 0.20 * sin(p.y * 9.0 + t * 1.7));
		float shimmer = smoothstep(0.75, 0.98, sin(p.x * 16.0 + sin(p.y * 8.0 + t))) * exp(-r * 1.8) * 0.35;
		col += u_primary_color.rgb * (haze * 0.9 + broken_arc_a * 0.75 + shimmer);
		col += u_secondary_color.rgb * (broken_arc_a * 0.55 + broken_arc_b * 0.70 + exp(-r_off * 6.0) * 0.45);
	} else if (u_state == 3) {
		// failing: fractured coral/dim lattice with dropout gaps & seam faults
		float band_y = floor(uv.y * 22.0);
		float seam = hash21(vec2(band_y, floor(t * 2.0 + 1.0)));
		float dropout = step(0.28 + 0.25 * clamp(u_integrity, 0.0, 1.0), seam);
		float shift_x = (seam - 0.5) * 0.24 * dropout;
		vec2 pf = vec2(p.x + shift_x, p.y);
		float rf = length(pf);
		float cracked_core = exp(-abs(pf.x) * 14.0) * (1.0 - 0.78 * dropout);
		float broken_ring = ring_glow(rf, 0.48, 0.04) * (1.0 - 0.85 * dropout);
		float fault_line = exp(-abs(fract(uv.y * 11.0 + 0.15 * sin(t)) - 0.5) * 28.0) * dropout;
		col += u_primary_color.rgb * (cracked_core * 0.80 + broken_ring * 0.75 + fault_line * 0.65);
		col += u_secondary_color.rgb * (broken_ring * 0.35 + exp(-rf * 5.0) * (0.35 - 0.20 * dropout));
		col *= 1.0 - 0.35 * dropout;
	} else {
		// the_spire: counter-rotating aurora spiral + geometric spire-surface confusion
		float swirl_a = sin(ang * 5.0 + r * 13.0 - t * 2.6);
		float swirl_b = cos(ang * 7.0 - r * 16.0 + t * 1.9);
		float spiral = smoothstep(0.32, 0.96, 0.5 + 0.5 * swirl_a * swirl_b) * exp(-abs(r - 0.50) * 2.6);
		float aurora = exp(-abs(p.x - 0.24 * sin(p.y * 5.2 + t * 2.1)) * 6.0) * 0.68;
		float lattice_x = abs(sin((p.x * 5.5 + p.y * 3.2) + t * 0.8));
		float lattice_y = abs(sin((p.x * 3.2 - p.y * 5.5) - t * 0.6));
		float glyph = smoothstep(0.91, 0.99, max(lattice_x, lattice_y)) * exp(-r * 1.5) * 0.45;
		float eye = ring_glow(r, 0.24 + 0.03 * sin(t * 3.2), 0.03) + exp(-r * 5.5) * 0.55;
		col += u_primary_color.rgb * (aurora * 0.85 + spiral * 0.85 + glyph * 0.70);
		col += u_secondary_color.rgb * (spiral * 0.62 + eye * 0.72 + glyph * 0.52);
		col += u_cream_color.rgb * (eye * 0.36 + spiral * 0.14);
	}

	// Soft edge vignette framing the presence inside the spire bezel
	float vig = smoothstep(1.35, 0.48, length(p_raw));
	col = mix(u_bg_color.rgb * 0.85, col, vig);

	// Crisp subtle inner border rule
	float edge = max(abs(p_raw.x), abs(p_raw.y));
	float border = smoothstep(0.95, 0.99, edge);
	col = mix(col, mix(u_primary_color.rgb, u_cream_color.rgb, 0.25), border * 0.45);

	COLOR = vec4(col, 1.0);
}
