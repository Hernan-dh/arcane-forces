shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 rune_color : source_color = vec4(1.0, 0.54, 0.14, 1.0);
uniform bool seal = false;

float ring_line(float radius, float center, float width) {
	return 1.0 - smoothstep(width, width + 0.011, abs(radius - center));
}

void fragment() {
	vec2 point = UV * 2.0 - 1.0;
	float radius = length(point);
	float angle = atan(point.y, point.x);
	float spokes = abs(sin(angle * 4.0));
	float main_ring = max(ring_line(radius, 0.78, 0.012), ring_line(radius, 0.88, 0.018));
	float marks = (1.0 - smoothstep(0.052, 0.11, spokes)) * smoothstep(0.77, 0.8, radius) * (1.0 - smoothstep(0.87, 0.9, radius));
	float core = ring_line(radius, 0.33, 0.014);
	float repeat_angle = abs(fract(angle / 6.2831853 * 8.0 + 0.5) - 0.5);
	float badge = 1.0 - smoothstep(0.014, 0.027, abs(length(vec2(radius - 0.61, repeat_angle * 0.51)) - 0.047));
	float line = max(max(main_ring, marks), max(core, badge));
	if (seal) {
		float diamond = abs(point.x) + abs(point.y);
		line = max(ring_line(diamond, 0.7, 0.025), max(ring_line(radius, 0.43, 0.02), ring_line(radius, 0.15, 0.024)));
	}
	float ember = sin(TIME * 1.8 - angle * 2.0) * 0.1 + 0.9;
	ALBEDO = mix(rune_color.rgb * 1.18, vec3(1.0, 0.93, 0.65), line * 0.36) * ember;
	ALPHA = line;
}
