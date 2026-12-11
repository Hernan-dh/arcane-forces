shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float glow = 0.0;
uniform vec3 impact = vec3(0.0);
varying vec3 point;
void vertex() { point = VERTEX; }
void fragment() {
	vec2 p = UV * vec2(28.0, 14.0);
	vec2 a = mod(p, vec2(1.732, 1.0)) - vec2(0.866, 0.5);
	vec2 b = mod(p - vec2(0.866, 0.5), vec2(1.732, 1.0)) - vec2(0.866, 0.5);
	vec2 cell = dot(a,a) < dot(b,b) ? a : b;
	float edge = max(abs(cell.x) * 0.866 + abs(cell.y) * 0.5, abs(cell.y));
	float hex = smoothstep(0.44, 0.49, edge);
	float wave = exp(-abs(distance(point, impact) - (1.0-glow)*2.5) * 12.0) * glow;
	float base = pow(1.0 - UV.y, 9.0);
	ALBEDO = mix(vec3(1.0, 0.42, 0.045), vec3(1.0, 0.92, 0.58), max(hex, wave));
	ALPHA = 0.035 + hex * 0.36 + wave * 0.65 + base * 0.25;
}
