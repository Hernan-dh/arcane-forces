shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

void vertex() {
	VERTEX.z += sin(UV.y * 6.0 - TIME * 1.5 + MODEL_MATRIX[3].x) * 0.07 * UV.y;
}

void fragment() {
	vec2 p = UV - vec2(0.5, 0.48);
	float taper = 0.5 * (1.0 - smoothstep(0.74, 1.04, UV.y));
	if (abs(p.x) > taper + 0.015) {
		discard;
	}
	float seam = smoothstep(taper - 0.066, taper - 0.035, abs(p.x));
	float hoop = 1.0 - smoothstep(0.014, 0.030, abs(length(p * vec2(1.0, 2.1)) - 0.15));
	float stem = (1.0 - smoothstep(0.012, 0.026, abs(p.x))) * (1.0 - smoothstep(0.16, 0.225, abs(p.y)));
	float center = 1.0 - smoothstep(0.033, 0.054, length(p * vec2(1.0, 2.1)));
	float weave = sin(UV.x * 440.0) * sin(UV.y * 810.0) * 0.026;
	float shade = sin(UV.x * 21.0 + UV.y * 1.5) * 0.06 + weave;
	float motif = max(seam, max(hoop, max(stem * smoothstep(0.079, 0.085, abs(p.y)), center)));
	ALBEDO = mix(vec3(0.37, 0.058, 0.085) + shade, vec3(0.89, 0.51, 0.13), motif);
	EMISSION = vec3(0.38, 0.15, 0.012) * motif * 0.26;
	ROUGHNESS = 1.0;
}
