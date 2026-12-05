// Leybound cel shader: 3-band ramp, cool shadow tint, rim light.
// Albedo comes from vertex COLOR.rgb; COLOR.a < 1 marks emissive parts (1 - a = glow strength).
shader_type spatial;
render_mode cull_back, diffuse_toon, specular_disabled;

uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 shadow_tint : source_color = vec4(0.42, 0.40, 0.62, 1.0);
uniform float rim_strength = 0.28;
uniform float emission_boost = 2.6;
uniform float flash = 0.0;

varying float v_emis;

void vertex() {
	v_emis = 1.0 - COLOR.a;
}

void fragment() {
	vec3 base = COLOR.rgb * tint.rgb;
	ALBEDO = base;
	ROUGHNESS = 1.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = base * v_emis * emission_boost + base * rim * rim_strength + vec3(flash);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float d = clamp(ndl, 0.0, 1.0) * ATTENUATION;
	float band = smoothstep(0.08, 0.13, d) * 0.55 + smoothstep(0.45, 0.5, d) * 0.45;
	vec3 shade = mix(shadow_tint.rgb * 0.35, vec3(1.0), band);
	DIFFUSE_LIGHT += shade * LIGHT_COLOR / 3.14159;
}
