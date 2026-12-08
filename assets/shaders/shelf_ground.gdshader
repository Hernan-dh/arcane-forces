shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform vec4 ground_tint : source_color;
uniform vec4 patches_tint : source_color;
varying vec3 world_position;

float hash21(vec2 point) {
	return fract(sin(dot(point, vec2(41.23, 97.17))) * 27349.153);
}

float field(vec2 point) {
	vec2 cell = floor(point);
	vec2 weight = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(mix(hash21(cell), hash21(cell + vec2(1, 0)), weight.x),
		mix(hash21(cell + vec2(0, 1)), hash21(cell + vec2(1, 1)), weight.x), weight.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 point = world_position.xz;
	float patch = field(point * 0.47) * 0.68 + field(point * 1.5) * 0.32;
	float grain = field(point * 16.0);
	ALBEDO = mix(ground_tint.rgb, patches_tint.rgb, smoothstep(0.24, 0.76, patch)) * (0.88 + grain * 0.23);
	ROUGHNESS = 0.96;
}
