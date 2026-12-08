shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform bool reveal_player = false;
uniform vec3 player_center;
varying vec3 player_view;
varying vec4 leaf_color;

void vertex() {
	player_view = (VIEW_MATRIX * vec4(player_center, 1.0)).xyz;
	leaf_color = COLOR;
}

void fragment() {
	vec2 outline = (VERTEX.xy - player_view.xy) / vec2(0.73, 1.23);
	float reveal = 1.0 - smoothstep(0.68, 1.0, length(outline));
	float pattern = fract(dot(floor(FRAGCOORD.xy), vec2(0.75487766, 0.56984029)));
	if (reveal_player && VERTEX.z > player_view.z && pattern < reveal * 0.91) {
		discard;
	}
	ALBEDO = leaf_color.rgb;
	ROUGHNESS = 0.94;
}
