// Hand-painted cel terrain: painted grass with blade strokes and flowers, pebbled dirt, bevelled
// cobblestone roads with ink mortar and borders, cracked cliffs, petals, snow, lava, fog of war.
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
uniform vec4 shadow_tint : source_color = vec4(0.34, 0.36, 0.62, 1.0);
uniform vec4 ink_col : source_color = vec4(0.10, 0.09, 0.12, 1.0);
uniform float snow = 0.0;
uniform float lava = 0.0;
uniform float flowers = 1.0;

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

// x = edge distance, y = cell id, zw = offset from the cell centre
vec4 voronoi(vec2 p) {
	vec2 n = floor(p); vec2 f = fract(p);
	float d1 = 8.0; float d2 = 8.0; float id = 0.0; vec2 off = vec2(0.0);
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j));
		vec2 o = hash22(n + g) * 0.75 + 0.125;
		vec2 r = g + o - f;
		float d = length(r);
		if (d < d1) { d2 = d1; d1 = d; id = hash21(n + g); off = -r; } else if (d < d2) { d2 = d; }
	}
	return vec4(d2 - d1, id, off);
}

float aa_line(float d, float w) {
	float fw = max(fwidth(d), 0.0001);
	return 1.0 - smoothstep(w - fw, w + fw, d);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = NORMAL;
}

void fragment() {
	vec2 uv = wpos.xz / map_size;
	vec4 s = texture(splat, uv);
	vec2 p = wpos.xz;
	float n1 = fbm(p * 0.07);
	float n2 = fbm(p * 0.45 + 7.0);
	float n3 = vnoise(p * 3.1 + 2.0);
	vec3 ink = ink_col.rgb;

	// ---------------- grass: big painted patches, darker hollows, blade strokes, flowers
	vec3 g_dark = grass_a.rgb * vec3(0.62, 0.72, 0.78);
	vec3 grass = mix(grass_a.rgb, grass_b.rgb, smoothstep(0.38, 0.66, n1));
	grass = mix(g_dark, grass, smoothstep(0.22, 0.55, n2 + n1 * 0.3));
	// sunlit tips: small yellowish flecks
	grass = mix(grass, grass_b.rgb * vec3(1.12, 1.1, 0.78), smoothstep(0.72, 0.9, n3) * 0.45);
	// blade strokes: short slanted dark dashes on a jittered grid
	vec2 bp = p * vec2(5.0, 5.0);
	vec2 bc = floor(bp);
	vec2 bf = fract(bp) - 0.5;
	float bh = hash21(bc);
	vec2 bo = (hash22(bc + 3.1) - 0.5) * 0.5;
	vec2 q = bf - bo;
	float ang = (bh - 0.5) * 0.9;
	vec2 rq = vec2(cos(ang) * q.x - sin(ang) * q.y, sin(ang) * q.x + cos(ang) * q.y);
	float blade = (1.0 - smoothstep(0.035, 0.07, abs(rq.x))) * (1.0 - smoothstep(0.12, 0.26, abs(rq.y + 0.04)));
	grass = mix(grass, g_dark * 0.7, blade * step(0.35, bh) * 0.55);
	// flowers
	vec2 fp = p * 1.6;
	vec2 fc = floor(fp);
	float fh = hash21(fc + 11.0);
	vec2 fo = hash22(fc + 5.0) * 0.6 + 0.2;
	float fd = length(fract(fp) - fo);
	float bloom_zone = smoothstep(0.45, 0.75, fbm(p * 0.05 + 3.0)) * flowers;
	float flower = step(fh, 0.16 * bloom_zone + 0.02 * flowers) * (1.0 - smoothstep(0.06, 0.085, fd));
	float fk = hash21(fc + 2.0);
	vec3 fcol = fk < 0.3 ? vec3(1.0, 0.98, 0.92) : (fk < 0.55 ? vec3(1.0, 0.86, 0.3) : (fk < 0.8 ? accent_col.rgb : vec3(0.55, 0.7, 1.0)));
	fcol = mix(fcol, vec3(1.0, 0.8, 0.25), 1.0 - smoothstep(0.0, 0.03, fd));   // centre
	float flower_ring = step(fh, 0.16 * bloom_zone + 0.02 * flowers) * aa_line(abs(fd - 0.085), 0.012);
	vec3 col = grass;
	col = mix(col, fcol, flower);
	col = mix(col, ink, flower_ring * 0.8);

	// ---------------- dirt with pebbles and an inked rim
	float dirt_v = s.g + (n2 - 0.5) * 0.45;
	float dirt_m = smoothstep(0.44, 0.5, dirt_v);
	vec3 dirt = dirt_col.rgb * (0.82 + 0.3 * n3) * (0.9 + 0.15 * n1);
	vec4 pv = voronoi(p * 4.0 + 1.7);
	float peb = step(0.78, pv.y) * smoothstep(0.08, 0.16, pv.x);
	dirt = mix(dirt, dirt * 1.35 + vec3(0.04), peb * 0.6);
	dirt = mix(dirt, ink, step(0.78, pv.y) * aa_line(pv.x, 0.04) * 0.5);
	col = mix(col, dirt, dirt_m);
	col = mix(col, g_dark * 0.55, aa_line(abs(dirt_v - 0.47), 0.02) * 0.55 * (1.0 - step(0.5, s.r)));

	// ---------------- cobblestones
	float road_v = s.r + (n2 - 0.5) * 0.3;
	float road_m = smoothstep(0.47, 0.5, road_v);
	vec4 vor = voronoi(p * 1.35);
	float edge = vor.x;
	vec3 sc = road_col.rgb;
	float hue = vor.y;
	sc *= mix(vec3(1.06, 1.0, 0.92), vec3(0.9, 0.95, 1.08), hue);       // warm / cool stones
	sc *= 0.82 + 0.3 * fract(hue * 7.13);
	// bevel: lit toward the sun-side of each stone, shaded on the far side, rounded rim
	vec2 ldir = normalize(vec2(-0.55, -0.75));
	float lit = dot(normalize(vor.zw + 0.0001), ldir) * smoothstep(0.32, 0.05, edge);
	sc *= 1.0 + 0.22 * lit;
	sc *= 0.86 + 0.18 * smoothstep(0.0, 0.3, edge);
	sc *= 0.92 + 0.12 * vnoise(p * 9.0);
	float mortar = aa_line(edge, 0.06);
	vec3 gapcol = mix(ink * 1.4, grass * 0.5, step(0.55, vnoise(p * 2.0)) * smoothstep(0.75, 0.5, s.r));
	vec3 stone = mix(sc, gapcol, mortar);
	col = mix(col, stone, road_m);
	// ink border + kerb shadow
	col = mix(col, ink, aa_line(abs(road_v - 0.485), 0.018) * 0.85);
	col *= 1.0 - 0.18 * smoothstep(0.5, 0.42, road_v) * smoothstep(0.36, 0.44, road_v);

	// ---------------- rock on slopes / cliffs
	float slope = 1.0 - clamp(wnorm.y, 0.0, 1.0);
	float rock_v = smoothstep(0.3, 0.42, slope + (n3 - 0.5) * 0.08) + s.b;
	float rock_m = clamp(rock_v, 0.0, 1.0);
	vec2 rp = vec2(wpos.x + wpos.z, wpos.y * 2.2);
	vec4 rv = voronoi(rp * 0.55);
	float strata = 0.82 + 0.22 * sin(wpos.y * 4.0 + n1 * 5.0);
	vec3 rock = rock_col.rgb * strata * (0.8 + 0.35 * rv.y) * (0.9 + 0.2 * n2);
	rock = mix(rock, ink, aa_line(rv.x, 0.04) * 0.75);
	// grass lip on top of cliffs
	col = mix(col, rock, rock_m);
	col = mix(col, ink, aa_line(abs(rock_v - 0.5), 0.03) * 0.6 * (1.0 - road_m));

	// ---------------- fallen petals / sparkles
	vec2 pp = p * 3.0;
	vec2 pc = floor(pp);
	float ph = hash21(pc + 9.0);
	vec2 po = hash22(pc) * 0.7 + 0.15;
	vec2 pd = fract(pp) - po;
	float pa = ph * 6.28;
	pd = vec2(cos(pa) * pd.x - sin(pa) * pd.y, sin(pa) * pd.x + cos(pa) * pd.y);
	float petal = 1.0 - smoothstep(0.8, 1.0, length(pd / vec2(0.09, 0.05)));
	float petal_m = petal * step(ph, 0.05 + s.a * 0.35) * (1.0 - rock_m);
	col = mix(col, accent_col.rgb * mix(0.95, 1.1, ph), petal_m * 0.9);

	// ---------------- snow cover on flats
	float snow_m = snow * smoothstep(0.65, 0.95, wnorm.y) * (1.0 - road_m * 0.7) * smoothstep(0.35, 0.6, n1 + 0.2);
	col = mix(col, vec3(0.93, 0.96, 1.0) * (0.9 + 0.1 * n3), snow_m);
	vec3 emis = vec3(0.0);
	// ---------------- lava cracks
	if (lava > 0.0) {
		vec4 lv = voronoi(p * 0.35 + 11.0);
		float crack = aa_line(lv.x, 0.035) * (1.0 - road_m) * smoothstep(0.52, 0.72, n1);
		emis += accent_col.rgb * crack * 1.6 * lava * (0.8 + 0.2 * sin(TIME * 2.0 + wpos.x));
		col = mix(col, accent_col.rgb, crack * 0.7 * lava);
	}
	// ---------------- fog of war
	float vis = 1.0; float exp_ = 1.0;
	if (use_fog) {
		vec4 f = texture(fog_tex, uv);
		vis = f.r; exp_ = f.g;
	}
	float fogmul = mix(0.0, mix(0.5, 1.0, vis), smoothstep(0.0, 0.5, exp_));
	float lum = dot(col, vec3(0.3, 0.55, 0.15));
	vec3 shroud = vec3(lum) * vec3(0.16, 0.17, 0.26);
	ALBEDO = mix(shroud, col * fogmul, smoothstep(0.0, 0.5, exp_));
	EMISSION = emis * fogmul;
	ROUGHNESS = 1.0;
}

void light() {
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float band = smoothstep(0.06, 0.14, d) * 0.6 + smoothstep(0.42, 0.52, d) * 0.4;
	vec3 shade = mix(shadow_tint.rgb * 0.42, vec3(1.0), band);
	DIFFUSE_LIGHT += shade * LIGHT_COLOR / 3.14159;
}
