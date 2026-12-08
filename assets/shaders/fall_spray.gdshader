shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform bool pool = false;

float hash21(vec2 point) {
	return fract(sin(dot(point, vec2(87.1, 113.7))) * 43758.5453);
}

float noise2(vec2 point) {
	vec2 cell = floor(point);
	vec2 weight = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), weight.x),
		mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0)), weight.x), weight.y);
}

void fragment() {
	vec2 center = UV * 2.0 - 1.0;
	float radius = length(center);
	float drifting = noise2(UV * 5.0 + vec2(TIME * 0.19, -TIME * 0.16));
	float envelope = 1.0 - smoothstep(0.24, 1.0, radius + (drifting - 0.5) * 0.25);
	float foam = smoothstep(0.40, 0.67, drifting);
	ALBEDO = mix(vec3(0.16, 0.55, 0.66), vec3(0.62, 0.91, 0.95), foam);
	ALPHA = envelope * (pool ? 0.44 : 0.58);
}
