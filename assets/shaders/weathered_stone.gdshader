shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform vec4 stone_color : source_color = vec4(0.52, 0.43, 0.42, 1.0);

varying vec3 world_point;
varying vec3 world_normal;

float hash21(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

float grain(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), blend.x),
		mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0)), blend.x), blend.y);
}

float patina(vec2 point) {
	float weather = grain(point * 3.2);
	float chips = smoothstep(0.56, 0.82, grain(point * 15.0));
	float abrasion = grain(point * 32.0);
	return weather * 0.22 - chips * 0.09 + abrasion * 0.05;
}

float fracture(vec2 point) {
	vec2 tile = floor(point + 0.5);
	vec2 local = point - tile;
	float choice = hash21(tile + vec2(1.9, 7.0));
	local.y *= sign(choice - 0.5);
	float zigzag = abs(local.y - (local.x * 0.53 + grain(point * 8.0) * 0.11 - 0.12));
	float groove = 1.0 - smoothstep(0.006, 0.023, zigzag);
	return groove * smoothstep(0.12, 0.32, local.x) * step(0.67, choice);
}

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 weights = pow(abs(normalize(world_normal)), vec3(5.0));
	weights /= dot(weights, vec3(1.0));
	float texture_value = dot(weights, vec3(patina(world_point.zy), patina(world_point.xz), patina(world_point.xy)));
	float tint = grain(world_point.xz * 0.32 + world_point.y * 0.49);
	vec3 mineral = mix(vec3(0.82, 0.91, 1.12), vec3(1.13, 1.04, 0.88), tint);
	ALBEDO = stone_color.rgb * mineral * (0.85 + texture_value);
	ALBEDO *= 1.0 - fracture(world_point.xz) * weights.y * 0.29;
	ROUGHNESS = 0.92;
}
