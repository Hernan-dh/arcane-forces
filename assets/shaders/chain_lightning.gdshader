shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 bolt_color : source_color = vec4(0.58, 0.37, 1.0, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	float edge = abs(UV.x * 2.0 - 1.0);
	float core = 1.0 - smoothstep(0.06, 0.32, edge);
	float halo = (1.0 - edge) * (1.0 - edge);
	ALBEDO = mix(bolt_color.rgb, vec3(0.94, 0.93, 1.0), core);
	ALPHA = max(halo * 0.72, core) * strength;
}
