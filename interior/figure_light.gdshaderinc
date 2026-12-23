// D-242 VF3: the room and the star fall on a painted figure (interior/figure_light.gd works out the numbers).
// Display-referred, like the figures themselves: a gentle tint with a floor, and a lit edge on the star's side.
uniform vec3 light_tint = vec3(1.0);
uniform vec3 rim_colour = vec3(0.0); // linear, already scaled by its strength
uniform vec2 rim_dir = vec2(0.0, -1.0); // toward the light on the picture (u right, v down), unit
const float RIM_PX = 2.0;

vec3 lit_figure(sampler2D tex, vec2 uv, vec4 c) {
	float outside = texture(tex, uv + rim_dir * RIM_PX / vec2(192.0, 288.0)).a;
	return c.rgb * light_tint + rim_colour * (1.0 - outside) * step(0.4, c.a);
}
