shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float angle = atan(p.y, p.x);
	float r = length(p) + 0.023 * sin(angle * 5.0 + 1.0) + 0.018 * sin(angle * 7.0);
	float bank = 1.0 - smoothstep(0.91, 1.0, r);
	if (bank < 0.003) {
		discard;
	}
	float drift = sin(UV.x * 21.0 + sin(UV.y * 18.0 - TIME * 1.8) + TIME * 1.25);
	float wash = sin(UV.y * 27.0 - UV.x * 7.0 + TIME * 1.92);
	float caustic = smoothstep(0.57, 1.72, drift + wash);
	float foam = 1.0 - smoothstep(0.025, 0.07, abs(r - 0.87 - 0.018 * drift));
	vec3 water = mix(vec3(0.045, 0.31, 0.39), vec3(0.11, 0.62, 0.69), r);
	ALBEDO = mix(water, vec3(0.56, 0.96, 0.92), caustic * 0.32 + foam * 0.36);
	ALPHA = bank * (0.74 + foam * 0.14);
}
