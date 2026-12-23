// D-242 V1: a painted resident breathes and shifts their weight. The painting is never redrawn: the picture is
// sampled a pixel or two away from where it sits, so 42 people move with no new files and one draw each, as before.
// Only the ribs rise (Mark, 2026-12-22: stretching the whole body "looks a bit unnatural") and the feet, or the
// seat, stay put. All distances are pixels of the 192 x 288 cell (144 px a metre).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://interior/figure_light.gdshaderinc"

uniform sampler2D painting : source_color, filter_linear_mipmap;
uniform float head_top = 27.0;   // the figure's top row
uniform float still_from = 230.0; // the row from which nothing sways: the ankles, or the seat
uniform float breath = 0.0;      // 0 out, 1 in
uniform float sway = 0.0;        // -1 to 1, the weight over one foot or the other
uniform float nod = 0.0;         // -1 to 1, the head's own small tilt
const float RISE_PX = 1.7;
const float SWAY_PX = 2.2;
const float NOD_PX = 0.8;

void vertex() { // upright and turned to the camera, as BILLBOARD_FIXED_Y
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 right = normalize(cross(up, INV_VIEW_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right, 0.0), vec4(up, 0.0), vec4(normalize(cross(right, up)), 0.0), MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	float y = UV.y * 288.0;
	float shoulder = head_top + 42.0;
	float waist = head_top + 98.0;
	float ribs = y < shoulder ? mix(0.12, 1.0, smoothstep(shoulder - 14.0, shoulder, y)) : 1.0 - smoothstep(shoulder, waist, y);
	float over_feet = 1.0 - smoothstep(waist, still_from, y);
	float head = 1.0 - smoothstep(head_top, head_top + 34.0, y);
	vec2 moved = vec2(sway * SWAY_PX * over_feet + nod * NOD_PX * head, -breath * RISE_PX * ribs);
	vec2 at = UV - moved / vec2(192.0, 288.0);
	vec4 c = texture(painting, at);
	ALBEDO = lit_figure(painting, at, c);
	ALPHA = c.a;
}
