shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.7, 0.3, 1.0, 1.0);
uniform float phase = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float angle = atan(p.y, p.x);
	float swirl = pow(0.5 + 0.5 * sin(angle * 4.0 + r * 22.0 - phase * 7.0), 5.0);
	float rim = exp(-abs(r - 0.37) * 40.0);
	float disc = smoothstep(0.35, 0.42, r) * (1.0 - smoothstep(0.48, 0.97, r));
	float stars = pow(0.5 + 0.5 * sin(p.x * 173.0 + sin(p.y * 127.0) * 30.0), 45.0);
	ALBEDO = mix(vec3(0.014, 0.006, 0.035) + tint.rgb * stars * 0.5, tint.rgb * (0.35 + swirl), disc);
	ALBEDO += mix(tint.rgb, vec3(0.95, 0.77, 1.0), rim) * rim * 1.8;
	ALPHA = max(1.0 - smoothstep(0.34, 0.39, r), max(rim, disc * (0.2 + swirl * 0.8)));
}
