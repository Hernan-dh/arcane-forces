shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform bool barrier = false;

void fragment() {
	vec2 point = UV * 2.0 - 1.0;
	float radius = length(point);
	float angle = atan(point.y, point.x);
	float envelope = 1.0 - smoothstep(0.85, 1.0, radius);
	float curl = 0.5 + 0.5 * sin(angle * 6.0 - radius * 15.0 + TIME * 1.45);
	float ribbons = pow(curl, 8.0) * (1.0 - smoothstep(0.4, 0.96, radius));
	float rim = 1.0 - smoothstep(0.015, 0.065, abs(radius - 0.87));
	float diamond = 1.0 - smoothstep(0.012, 0.04, abs(abs(point.x) + abs(point.y) - 0.37));
	float energy = clamp(ribbons * 0.9 + rim * 0.66 + diamond * 0.84, 0.0, 1.0);
	if (barrier) {
		float bars = abs(sin(point.x * 18.0 + sin(point.y * 8.0 - TIME * 1.8) * 0.54));
		float frame = smoothstep(0.86, 0.99, max(abs(point.x), abs(point.y)));
		energy = clamp(pow(bars, 21.0) * 0.65 + max(diamond, frame) * 0.95, 0.0, 1.0);
		envelope = 0.68 + frame * 0.32;
	}
	ALBEDO = mix(vec3(0.22, 0.035, 0.52), vec3(0.90, 0.70, 1.0), energy);
	ALPHA = envelope * (0.28 + 0.65 * energy);
}
