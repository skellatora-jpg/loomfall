// Selection / range ring decal (textured quad on ground).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear;
uniform vec4 color : source_color = vec4(0.4, 1.0, 0.5, 1.0);
void fragment() {
	vec4 t = texture(tex, UV);
	ALBEDO = color.rgb;
	ALPHA = t.a * color.a;
}
