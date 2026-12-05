// Ink outline for the cloth cape: same deformation as cape.gdshader, then an inverted hull.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;
#include "res://shaders/cape_common.gdshaderinc"

uniform vec4 outline_color : source_color = vec4(0.05, 0.04, 0.08, 1.0);
uniform float thickness = 0.022;

void vertex() {
	vec3 v = VERTEX;
	vec3 n = CUSTOM0.xyz;
	cape_deform(v, n, UV.y, TIME);
	vec4 view_pos = MODELVIEW_MATRIX * vec4(v, 1.0);
	float w = thickness * clamp(-view_pos.z * 0.032, 0.55, 2.6);
	VERTEX = v + n * w;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
