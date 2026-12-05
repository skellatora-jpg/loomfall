// Loomfall cel shader: 3-band ramp, cool shadow tint, rim light, anime metal sheen, and hand-painted
// surface patterns chosen per vertex by material id (UV.x):
//   0 plain  1 metal  2 brick  3 wood planks  4 roof tiles  5 panels  6 foliage  7 grass  8 cloth  9 rock
// Albedo comes from vertex COLOR.rgb; COLOR.a < 1 marks emissive parts (1 - a = glow strength).
shader_type spatial;
render_mode cull_back, diffuse_toon, specular_disabled;

uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 shadow_tint : source_color = vec4(0.36, 0.34, 0.62, 1.0);
uniform float rim_strength = 0.32;
uniform float emission_boost = 2.6;
uniform float flash = 0.0;
uniform float wind = 0.0;          // >0: sway foliage / grass by object height

varying float v_emis;
varying float v_mat;
varying vec3 v_lpos;
varying vec3 v_lnorm;
varying vec3 v_wpos;

float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	float a = hash21(i), b = hash21(i + vec2(1, 0)), c = hash21(i + vec2(0, 1)), d = hash21(i + vec2(1, 1));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void vertex() {
	v_emis = 1.0 - COLOR.a;
	v_mat = UV.x;
	v_lpos = VERTEX;
	v_lnorm = NORMAL;
	if (wind > 0.0 && (UV.x > 5.5 && UV.x < 7.5)) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float h = max(VERTEX.y, 0.0);
		float sway = sin(TIME * 1.7 + wp.x * 0.35 + wp.z * 0.21) * 0.5 + sin(TIME * 3.1 + wp.z * 0.6) * 0.2;
		VERTEX.x += sway * wind * h * (UV.x > 6.5 ? 0.18 : 0.015);
		VERTEX.z += sway * wind * h * (UV.x > 6.5 ? 0.10 : 0.01);
	}
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// planar coordinates on the face most aligned with the object-space normal
vec2 face_uv(vec3 p, vec3 n, out float horiz) {
	vec3 a = abs(n);
	horiz = 0.0;
	if (a.y > a.x && a.y > a.z) { horiz = 1.0; return p.xz; }
	if (a.x > a.z) return vec2(p.z, p.y);
	return vec2(p.x, p.y);
}

float line_aa(float d, float w) {
	float fw = max(fwidth(d), 0.0001);
	return 1.0 - smoothstep(w - fw, w + fw, d);
}

void fragment() {
	vec3 base = COLOR.rgb * tint.rgb;
	float m = floor(v_mat + 0.5);
	float horiz;
	vec2 fuv = face_uv(v_lpos, v_lnorm, horiz);
	float ink = 0.0;          // dark line mask
	float shade = 1.0;        // multiplicative variation
	if (m == 2.0) {           // brick / cut stone
		vec2 b = fuv / vec2(0.9, 0.42);
		if (horiz > 0.5) b = fuv / vec2(0.9, 0.9);
		float row = floor(b.y);
		b.x += mod(row, 2.0) * 0.5;
		vec2 cell = floor(b);
		vec2 f = fract(b);
		float e = min(min(f.x, 1.0 - f.x) * 0.9, min(f.y, 1.0 - f.y) * 0.42 / 0.42);
		ink = line_aa(e, 0.035);
		shade = 0.84 + 0.26 * hash21(cell) + 0.06 * smoothstep(0.5, 0.0, f.y);
		shade *= 0.92 + 0.08 * vnoise(fuv * 6.0);
	} else if (m == 3.0) {    // wood planks
		float pw = 0.32;
		float px = fuv.x / pw;
		float cell = floor(px);
		float f = fract(px);
		ink = line_aa(min(f, 1.0 - f), 0.05);
		float grain = vnoise(vec2(cell * 7.0 + fuv.y * 0.6, px * 9.0));
		shade = 0.82 + 0.2 * hash21(vec2(cell, 3.0)) + 0.12 * (grain - 0.5);
	} else if (m == 4.0) {    // roof tiles (scalloped rows)
		vec2 t = fuv / vec2(0.5, 0.36);
		float row = floor(t.y);
		t.x += mod(row, 2.0) * 0.5;
		vec2 f = fract(t);
		float sc = length(vec2((f.x - 0.5) * 1.1, f.y * 0.9));
		ink = line_aa(abs(sc - 0.55), 0.04) * step(0.08, f.y) + line_aa(min(f.x, 1.0 - f.x), 0.03) * step(f.y, 0.55);
		shade = 0.78 + 0.32 * smoothstep(0.0, 0.9, f.y);
	} else if (m == 5.0) {    // framed panels (domes, solar glass)
		vec2 t = fuv / 0.85;
		vec2 f = fract(t);
		float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
		ink = line_aa(e, 0.06);
		shade = 0.82 + 0.25 * smoothstep(0.0, 1.0, f.y) + 0.1 * hash21(floor(t));
	} else if (m == 6.0) {    // foliage clumps: darker speckled undersides
		float n = vnoise(v_wpos.xz * 2.2 + v_wpos.y * 1.7);
		float n2 = vnoise(v_wpos.xy * 4.0 + v_wpos.z);
		shade = 0.78 + 0.34 * n;
		ink = step(0.84, n2) * 0.45;
		shade *= mix(0.72, 1.08, smoothstep(-0.6, 0.7, v_lnorm.y));
	} else if (m == 7.0) {    // grass blades: dark roots to sunlit tips
		shade = mix(0.55, 1.18, clamp(v_lpos.y / 0.7, 0.0, 1.0));
	} else if (m == 8.0) {    // cloth: soft folds
		shade = 0.9 + 0.12 * sin(v_lpos.x * 22.0 + v_lpos.y * 4.0);
	} else if (m == 9.0) {    // rock: cracks and strata
		float n = vnoise(fuv * 2.5);
		float c = abs(vnoise(fuv * 3.3 + 4.0) - 0.5);
		ink = line_aa(c, 0.03) * 0.8;
		shade = 0.8 + 0.3 * n;
	}
	vec3 col = base * shade;
	col = mix(col, col * 0.22 + vec3(0.03, 0.025, 0.05), ink);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 3.0);
	vec3 emis = base * v_emis * emission_boost + col * rim * rim_strength + vec3(flash);
	if (m == 1.0) {
		// anime metal: bright sheen band facing the camera from above + a darker horizon line
		vec3 vn = NORMAL;
		float band = smoothstep(0.55, 0.62, vn.y) * smoothstep(0.98, 0.8, vn.y);
		emis += col * band * 0.22;
		// matcap-style hard specular glint (view space)
		float gl = smoothstep(0.88, 0.92, dot(vn, normalize(vec3(-0.35, 0.62, 0.7))));
		emis += mix(col, vec3(1.0), 0.5) * gl * 0.45;
		ALBEDO = col * mix(0.55, 1.0, smoothstep(-0.5, 0.6, vn.y));
	} else if (m == 5.0) {
		float gl = smoothstep(0.9, 0.94, dot(NORMAL, normalize(vec3(-0.3, 0.7, 0.65))));
		emis += vec3(0.9, 0.95, 1.0) * gl * 0.35;
	}
	EMISSION = emis;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float d = clamp(ndl, 0.0, 1.0) * ATTENUATION;
	float band = smoothstep(0.06, 0.11, d) * 0.55 + smoothstep(0.42, 0.47, d) * 0.45;
	vec3 shade = mix(shadow_tint.rgb * 0.38, vec3(1.0), band);
	DIFFUSE_LIGHT += shade * LIGHT_COLOR / 3.14159;
}
