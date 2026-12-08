shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform vec4 cloth_color : source_color = vec4(0.62, 0.12, 0.22, 1.0);
uniform vec4 trim_color : source_color = vec4(0.94, 0.59, 0.24, 1.0);
uniform int garment : hint_enum("Cloak", "Mantle", "Hood", "Scarf") = 0;
uniform vec3 drape = vec3(0.0);
uniform float flutter = 0.0;

void vertex() {
	float hem = UV.y * UV.y;
	float wave = sin(TIME * 7.4 - UV.y * 5.0 + UV.x * 5.7);
	float ripple = sin(TIME * 10.8 - UV.y * 9.0 + UV.x * 13.3);
	vec3 billow = vec3(wave * 0.032, ripple * 0.022, (wave - 0.35 * ripple) * 0.047);
	VERTEX += (drape + billow * flutter) * hem;
	NORMAL = normalize(NORMAL + (drape + billow * flutter) * (UV.y * 0.48));
}

float stroke(float distance_from_center, float width) {
	return 1.0 - smoothstep(width, width + 0.004, abs(distance_from_center));
}

void fragment() {
	bool mantle = garment == 1;
	bool hood = garment == 2;
	bool scarf = garment == 3;
	float edge = min(UV.x, 1.0 - UV.x);
	float trim = (1.0 - smoothstep(0.015, 0.022, edge))
		+ smoothstep(mantle ? 0.85 : 0.92, mantle ? 0.9 : 0.937, UV.y);
	vec2 crest = (UV - vec2(0.5, 0.57)) * vec2(7.2, 4.5);
	if (hood) {
		crest = (UV - vec2(0.115, 0.245)) * vec2(18.5, 5.5);
		trim = 0.0;
	}
	float circle = stroke(length(crest) - 0.34, 0.045);
	float seed = 1.0 - smoothstep(0.095, 0.13, length(crest));
	float stem = stroke(crest.x, 0.036) * step(0.32, abs(crest.y)) * (1.0 - smoothstep(0.71, 0.78, abs(crest.y)));
	float finial = 1.0 - smoothstep(0.085, 0.106, abs(crest.x) + abs(abs(crest.y) - 0.75) * 0.72);
	float hem_thread = hood ? 0.0 : stroke(UV.y - 0.89, 0.005) * 0.55;
	float embroidery = mantle ? 0.0 : max(max(circle, seed), max(max(stem, finial), hem_thread));
	if (scarf) {
		trim = 0.0;
		embroidery = 0.0;
	}
	float fold = hood ? 0.94 + 0.06 * cos(UV.x * 25.13274) : 0.8 + 0.20 * sin(UV.x * 39.0 + UV.y * 2.9);
	float linen = 0.98 + 0.022 * sin(UV.x * 810.0) * sin(UV.y * 410.0);
	vec3 fabric = cloth_color.rgb * (mix(1.1, 0.83, UV.y) * fold * linen);
	ALBEDO = mix(fabric, trim_color.rgb, max(clamp(trim, 0.0, 1.0), embroidery * 0.86));
	ROUGHNESS = 0.94;
}
