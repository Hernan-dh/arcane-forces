shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

varying vec3 world_point;

float hash21(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 point) {
	vec2 cell = floor(point);
	vec2 weight = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), weight.x),
		mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0)), weight.x), weight.y);
}

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 point = world_point.xz * 0.095 + vec2(-TIME * 0.013, TIME * 0.007);
	float billows = noise2(point) * 0.47 + noise2(point * 2.08 + 12.0) * 0.30 + noise2(point * 4.41) * 0.17 + noise2(point * 9.1) * 0.06;
	float cloud = smoothstep(0.42, 0.73, billows);
	float highlights = smoothstep(0.61, 0.78, billows);
	float hollow = noise2(world_point.xz * 0.046 + 36.8);
	vec3 ocean = mix(vec3(0.025, 0.09, 0.16), vec3(0.06, 0.24, 0.34), hollow);
	ALBEDO = mix(ocean, vec3(0.34, 0.60, 0.69), cloud * 0.88);
	ALBEDO = mix(ALBEDO, vec3(0.64, 0.78, 0.82), highlights * 0.51);
}
