// Loomfall painted unit: hand-painted albedo atlas baked in Blender (tools/units), team colour from
// a mask (R = team zones, G = glow), soft two-tone light so the painted shading stays readable,
// a thin rim, and the shared ink-outline next_pass.
shader_type spatial;
render_mode cull_back, specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D mask_tex : filter_linear_mipmap, repeat_disable;
uniform vec4 team_color : source_color = vec4(1.0);
uniform vec4 shadow_tint : source_color = vec4(0.42, 0.40, 0.68, 1.0);
uniform float rim_strength = 0.1;
uniform float glow_boost = 1.35;

void fragment() {
	vec3 a = texture(albedo_tex, UV).rgb;
	vec2 mk = texture(mask_tex, UV).rg;
	vec3 col = mix(a, a * team_color.rgb * 1.15, mk.r);
	ALBEDO = col * (1.0 - mk.g * 0.75);          // glow parts are lit from inside, not by the sun
	ROUGHNESS = 1.0;
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 3.0);
	EMISSION = col * rim * rim_strength + col * mk.g * glow_boost;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) * 0.5 + 0.5;          // wrapped: painted shading does the form
	float d = ndl * ATTENUATION;
	float band = smoothstep(0.32, 0.6, d);
	vec3 shade = mix(shadow_tint.rgb * 0.6, vec3(1.0), band);
	DIFFUSE_LIGHT += shade * LIGHT_COLOR / 3.14159;
}
