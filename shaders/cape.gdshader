// Cel-shaded cloth cape. Two-sided (the lining is a separate inner sheet).
shader_type spatial;
render_mode cull_back, diffuse_toon, specular_disabled;
#include "res://shaders/cape_common.gdshaderinc"

uniform vec4 shadow_tint : source_color = vec4(0.36, 0.34, 0.62, 1.0);
uniform float flash = 0.0;
varying float v_h;
varying vec3 v_lpos;

void vertex() {
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	cape_deform(v, n, UV.y, TIME);
	VERTEX = v;
	NORMAL = n;
	v_h = UV.y;
	v_lpos = VERTEX;
}

void fragment() {
	vec3 base = COLOR.rgb;
	// soft fold shading: darker in the pleat valleys, lighter toward the hem
	float fold = 0.88 + 0.14 * sin(v_lpos.x * 18.0 + v_h * 1.5);
	vec3 col = base * fold;
	ALBEDO = col;
	ROUGHNESS = 1.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = col * rim * 0.25 + vec3(flash);
}

void light() {
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float band = smoothstep(0.06, 0.11, d) * 0.55 + smoothstep(0.42, 0.47, d) * 0.45;
	DIFFUSE_LIGHT += mix(shadow_tint.rgb * 0.38, vec3(1.0), band) * LIGHT_COLOR / 3.14159;
}
