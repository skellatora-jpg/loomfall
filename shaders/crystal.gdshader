// Glowing ley-crystal: fresnel glow + pulsing internal bands.
shader_type spatial;
render_mode cull_back, specular_disabled;

uniform vec4 base_color : source_color = vec4(0.25, 0.85, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(0.85, 1.0, 1.0, 1.0);
uniform float glow = 1.6;
uniform float pulse_speed = 1.4;

varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float bands = 0.5 + 0.5 * sin(wpos.y * 6.0 - TIME * pulse_speed * 3.0 + wpos.x);
	float pulse = 0.75 + 0.25 * sin(TIME * pulse_speed + wpos.x * 0.3 + wpos.z * 0.2);
	vec3 c = mix(base_color.rgb, core_color.rgb, fres * 0.8 + bands * 0.15);
	ALBEDO = c * 0.6;
	ROUGHNESS = 0.2;
	EMISSION = c * glow * pulse * (0.55 + fres * 0.9 + bands * 0.2);
}
