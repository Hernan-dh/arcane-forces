shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform vec4 shard_color : source_color = vec4(0.54, 0.11, 0.91, 1.0);
uniform vec4 glint_color : source_color = vec4(0.81, 0.60, 1.0, 1.0);
varying vec3 local_position;
varying vec3 face;

void vertex() {
	local_position = VERTEX;
	face = NORMAL;
}

void fragment() {
	float facet = clamp(dot(face, normalize(vec3(0.7, 0.8, 0.55))) * 0.5 + 0.5, 0.0, 1.0);
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 3.0);
	float ribbon = 1.0 - smoothstep(0.015, 0.063, abs(fract(local_position.y * 1.3 - local_position.x * 0.65 + TIME * 0.29) - 0.7));
	vec3 mineral = mix(shard_color.rgb * 0.26, mix(shard_color.rgb, glint_color.rgb, 0.45), facet);
	ALBEDO = mineral * 0.58;
	EMISSION = mineral * (0.42 + 0.10 * sin(TIME * 2.1 + local_position.y * 2.0))
		+ glint_color.rgb * (rim * 0.29 + ribbon * 0.19);
	ROUGHNESS = 0.7;
}
