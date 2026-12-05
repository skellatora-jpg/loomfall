// Painted cel-shaded terrain: grass/dirt/road(cobblestone)/rock splat + petals + fog of war.
shader_type spatial;
render_mode cull_back, diffuse_toon, specular_disabled;

uniform sampler2D splat : filter_linear;      // r=road g=dirt b=rock a=blossom
uniform sampler2D fog_tex : filter_linear;    // r=visible g=explored
uniform float map_size = 192.0;
uniform bool use_fog = true;
uniform vec4 grass_a : source_color;
uniform vec4 grass_b : source_color;
uniform vec4 dirt_col : source_color;
uniform vec4 road_col : source_color;
uniform vec4 rock_col : source_color;
uniform vec4 accent_col : source_color;
uniform vec4 shadow_tint : source_color = vec4(0.42, 0.40, 0.62, 1.0);
uniform float snow = 0.0;
uniform float lava = 0.0;

varying vec3 wpos;
varying vec3 wnorm;

float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec2 hash22(vec2 p) { float n = hash21(p); return vec2(n, hash21(p + n)); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	float a = hash21(i), b = hash21(i + vec2(1, 0)), c = hash21(i + vec2(0, 1)), d = hash21(i + vec2(1, 1));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}
float fbm(vec2 p) { float s = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { s += vnoise(p) * a; p *= 2.03; a *= 0.5; } return s; }

// returns (edge distance, cell id hash)
vec2 voronoi(vec2 p) {
	vec2 n = floor(p); vec2 f = fract(p);
	float d1 = 8.0; float d2 = 8.0; float id = 0.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j));
		vec2 o = hash22(n + g) * 0.8 + 0.1;
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; id = hash21(n + g); } else if (d < d2) { d2 = d; }
	}
	return vec2(d2 - d1, id);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = NORMAL;
}

void fragment() {
	vec2 uv = wpos.xz / map_size;
	vec4 s = texture(splat, uv);
	float n1 = fbm(wpos.xz * 0.08);
	float n2 = fbm(wpos.xz * 0.6 + 7.0);
	// painted grass with brush-like strokes
	float strokes = vnoise(vec2(wpos.x * 1.6 + wpos.z * 0.4, wpos.z * 0.35)) ;
	vec3 grass = mix(grass_a.rgb, grass_b.rgb, smoothstep(0.3, 0.7, n1));
	grass *= 0.88 + 0.22 * smoothstep(0.2, 0.9, strokes * 0.6 + n2 * 0.5);
	vec3 col = grass;
	// dirt
	float dirt_m = smoothstep(0.35, 0.65, s.g + (n2 - 0.5) * 0.5);
	vec3 dirt = dirt_col.rgb * (0.85 + 0.3 * n2);
	col = mix(col, dirt, dirt_m);
	// cobblestone road
	float road_m = smoothstep(0.42, 0.58, s.r + (n2 - 0.5) * 0.35);
	vec2 vor = voronoi(wpos.xz * 1.55);
	float mortar = smoothstep(0.02, 0.12, vor.x);
	vec3 stone = road_col.rgb * (0.78 + 0.38 * vor.y) * (0.9 + 0.15 * n2);
	stone = mix(stone * 0.42, stone, mortar);
	// moss between stones near road edges
	stone = mix(stone, grass * 0.8, (1.0 - mortar) * smoothstep(0.75, 0.45, s.r) * 0.8);
	col = mix(col, stone, road_m);
	// rock on slopes / cliffs
	float slope = 1.0 - clamp(wnorm.y, 0.0, 1.0);
	float rock_m = clamp(smoothstep(0.32, 0.45, slope) + s.b, 0.0, 1.0);
	float strata = 0.8 + 0.25 * sin(wpos.y * 5.0 + n1 * 6.0);
	col = mix(col, rock_col.rgb * strata * (0.85 + 0.3 * n2), rock_m);
	// blossom petals / sparkles speckle
	float speck = step(0.93, hash21(floor(wpos.xz * 5.0))) * (0.5 + s.a);
	float accent_m = clamp(speck * (1.0 - road_m * 0.6) * (1.0 - rock_m) * (0.35 + s.a), 0.0, 1.0);
	col = mix(col, accent_col.rgb, accent_m * 0.85);
	// snow cover on flats
	col = mix(col, vec3(0.95, 0.97, 1.0) * (0.92 + 0.08 * n2), snow * smoothstep(0.65, 0.95, wnorm.y) * (1.0 - road_m * 0.7) * smoothstep(0.35, 0.6, n1 + 0.2));
	vec3 emis = vec3(0.0);
	// lava cracks
	if (lava > 0.0) {
		vec2 lv = voronoi(wpos.xz * 0.35 + 11.0);
		float crack = (1.0 - smoothstep(0.0, 0.05, lv.x)) * (1.0 - road_m) * smoothstep(0.4, 0.7, n1);
		emis += accent_col.rgb * crack * 2.2 * lava * (0.8 + 0.2 * sin(TIME * 2.0 + wpos.x));
		col = mix(col, accent_col.rgb, crack * 0.7 * lava);
	}
	// fog of war
	float vis = 1.0; float exp_ = 1.0;
	if (use_fog) {
		vec4 f = texture(fog_tex, uv);
		vis = f.r; exp_ = f.g;
	}
	float fogmul = mix(0.0, mix(0.42, 1.0, vis), smoothstep(0.0, 0.5, exp_));
	ALBEDO = col * fogmul;
	EMISSION = emis * fogmul;
	ROUGHNESS = 1.0;
}

void light() {
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float band = smoothstep(0.08, 0.16, d) * 0.6 + smoothstep(0.45, 0.55, d) * 0.4;
	vec3 shade = mix(shadow_tint.rgb * 0.4, vec3(1.0), band);
	DIFFUSE_LIGHT += shade * LIGHT_COLOR / 3.14159;
}
