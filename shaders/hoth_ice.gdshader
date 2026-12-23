shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// Eis-Material für Gletschergipfel und Eissplitter: Eisschichten, innere
// Frakturen, Bläschen, Frostspitzen, Funken und Fresnel-Rand.
// Vertex-Farbe: rgb = Eiskristall-Farbe (tiefes Blau -> Weiß), a = Höhenanteil (0 Basis .. 1 Spitze).
//
// Leistung: schlanke Rauschfelder (weniger Oktaven) und Mikro-Relief über
// Bildschirm-Ableitungen statt zweier zusätzlicher Rausch-Auswertungen.

uniform float rim_strength = 0.34;
uniform float glow_strength = 0.08;
uniform float roughness_base = 0.20;

varying vec3 world_pos;

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float hash13(vec3 p3) {
	p3 = fract(p3 * 0.1031);
	p3 += dot(p3, p3.zyx + 31.32);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm2(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 2; i++) {
		v += a * vnoise2(p);
		p = p * 2.03 + vec2(13.1, 7.3);
		a *= 0.5;
	}
	return v / 0.75;
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	float n000 = hash13(i);
	float n100 = hash13(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash13(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash13(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash13(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash13(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash13(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash13(i + vec3(1.0, 1.0, 1.0));
	return mix(
		mix(mix(n000, n100, u.x), mix(n010, n110, u.x), u.y),
		mix(mix(n001, n101, u.x), mix(n011, n111, u.x), u.y),
		u.z);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 base = COLOR.rgb;
	float height_frac = COLOR.a;
	vec3 p = world_pos;

	// Wachstumsschichten und Trübung im Eis.
	float warp = fbm2(p.xz * 0.85 + vec2(p.y * 0.55, 3.1));
	float layers = 0.5 + 0.5 * sin((p.y * 2.9 + warp * 2.4) * 3.0);
	// Innere Frakturen: helle Risslinien entlang von Rausch-Nulllinien.
	float fn1 = noise3(p * 2.1 + vec3(4.0, 1.0, 7.0)) * 0.6 + noise3(p * 4.35 + vec3(9.2, 2.3, 10.1)) * 0.4;
	float fractures = 1.0 - smoothstep(0.0, 0.042, abs(fn1 - 0.5));
	float fn2 = noise3(p * 4.3 + vec3(11.0, 3.0, 2.0));
	float micro_cracks = 1.0 - smoothstep(0.0, 0.03, abs(fn2 - 0.5));
	// Eingeschlossene Luftbläschen.
	float bubbles = smoothstep(0.80, 0.94, noise3(p * 10.0 + vec3(2.0))) * (1.0 - height_frac * 0.5);
	// Reif an der Spitze.
	float frost = smoothstep(0.42, 0.85, height_frac + vnoise2(p.xz * 3.0) * 0.24);

	vec3 col = base * (0.80 + 0.28 * layers);
	col = mix(col, base * 1.22 + vec3(0.05, 0.07, 0.08), fractures * 0.65);
	col = mix(col, vec3(0.86, 0.94, 1.0), clamp(fractures * 0.30 + micro_cracks * fractures * 0.25 + bubbles * 0.35 + frost * 0.22, 0.0, 0.8));
	ALBEDO = col;
	ROUGHNESS = clamp(roughness_base + (1.0 - height_frac) * 0.22 + (1.0 - fractures) * 0.06 - layers * 0.05, 0.05, 1.0);
	SPECULAR = 0.70;
	METALLIC = 0.0;

	// Mikro-Relief: Risse, Schichtkanten und feine Maserung als Ableitungs-Bump.
	float h = layers * 0.02 - fractures * 0.05 - micro_cracks * 0.015 + vnoise2(p.xz * 6.0 + vec2(0.0, p.y * 4.0)) * 0.012 + bubbles * 0.01;
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	vec3 nrm = normalize(NORMAL);
	vec3 r1 = cross(dpdy, nrm);
	vec3 r2 = cross(nrm, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(abs(det) * nrm - grad * 1.15);

	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 3.0);
	// Kaltes Innenleuchten: unten tiefblau, zur Spitze hin heller; Kanten und Risse schimmern.
	EMISSION = mix(vec3(0.05, 0.18, 0.40), vec3(0.40, 0.68, 0.95), height_frac) * glow_strength
		+ vec3(0.58, 0.82, 1.0) * (fres * rim_strength + fractures * 0.16 + bubbles * 0.12 + micro_cracks * fractures * 0.1);
	// Eis-Funken: winzige Glitzerpunkte, die aufblitzen.
	vec3 cell = floor(p * 26.0);
	float rnd = hash13(cell);
	vec3 off = vec3(hash13(cell + 1.3), hash13(cell + 4.7), hash13(cell + 9.1)) - 0.5;
	float glint = step(0.93, rnd) * smoothstep(0.30, 0.0, length(fract(p * 26.0) - 0.5 - off * 0.4));
	float tw = 0.5 + 0.5 * sin(TIME * (2.0 + rnd * 4.0) + rnd * 55.0);
	EMISSION += vec3(0.84, 0.94, 1.0) * glint * tw * 0.35;
	// Transluzenz: Licht scheint leicht durch dünne Eisspitzen.
	BACKLIGHT = vec3(0.22, 0.42, 0.62) * (0.35 + height_frac * 0.65);
}
