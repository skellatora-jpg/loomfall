// Inverted-hull ink outline (next_pass). Roughly constant screen width.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;

uniform vec4 outline_color : source_color = vec4(0.06, 0.05, 0.09, 1.0);
uniform float thickness = 0.022;

void vertex() {
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float dist = -view_pos.z;
	float w = thickness * clamp(dist * 0.035, 0.5, 3.2);
	VERTEX += normalize(NORMAL) * w;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
