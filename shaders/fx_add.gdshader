// Additive glow for VFX meshes (slashes, rings, beams, trails). Uses vertex color & UV.y fade.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 color : source_color = vec4(0.5, 0.95, 1.0, 1.0);
uniform float intensity = 1.5;
uniform float alpha = 1.0;
uniform bool fade_uv = false;
void fragment() {
	float f = fade_uv ? smoothstep(0.0, 1.0, UV.y) * smoothstep(1.0, 0.7, UV.y) : 1.0;
	ALBEDO = color.rgb * COLOR.rgb * intensity * alpha * f;
}
