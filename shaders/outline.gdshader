// Inverted-hull ink outline (next_pass). Extrudes along smoothed normals (CUSTOM0.xyz, written by
// MeshBuilder) so hard-edged parts keep a closed line. Roughly constant screen width.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;

uniform vec4 outline_color : source_color = vec4(0.05, 0.04, 0.08, 1.0);
uniform float thickness = 0.026;

void vertex() {
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float dist = -view_pos.z;
	float w = thickness * clamp(dist * 0.032, 0.55, 2.6);
	vec3 n = CUSTOM0.xyz;
	if (dot(n, n) < 0.01) n = NORMAL;
	// grass & foliage (material 6/7) get thinner lines
	if (UV.x > 5.5 && UV.x < 7.5) w *= 0.6;
	VERTEX += normalize(n) * w;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
