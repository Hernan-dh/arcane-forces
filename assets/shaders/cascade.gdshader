shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

void fragment() {
	vec2 uv = UV;
	float edge = smoothstep(0.0, 0.08, uv.x) * smoothstep(0.0, 0.08, 1.0 - uv.x);
	float flow = uv.y - TIME * 0.57;
	float stream = sin(uv.x * 67.0 + sin(flow * 25.0 + uv.x * 14.0) * 0.8);
	float narrow = pow(0.5 + 0.5 * sin(uv.x * 124.0 + sin(flow * 11.0) * 0.72), 12.0);
	float sheen = smoothstep(-0.43, 0.96, stream);
	float flecks = smoothstep(0.72, 0.95, sin(flow * 41.0 - uv.x * 41.0)) * sheen;
	float crest = 1.0 - smoothstep(0.0, 0.14, uv.y);
	vec3 pool = vec3(0.035, 0.51, 0.72);
	vec3 lit = vec3(0.50, 0.97, 1.0);
	ALBEDO = mix(pool, lit, clamp(sheen * 0.6 + narrow * 0.45 + flecks * 0.22 + crest * 0.6, 0.0, 1.0));
	ALPHA = edge * (0.75 + sheen * 0.23) * (1.0 - smoothstep(0.66, 1.0, uv.y));
}
