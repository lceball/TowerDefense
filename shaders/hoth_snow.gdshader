shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// Schnee-Material für das Hoth-Terrain: Weltkoordinaten-Maserung, Windwehen,
// Sastrugi-Rippen (Windkämme), blanke Windkrusten aus Blau-Eis mit Rissen,
// feine Normalstörung, blaue Mulden und Gletscherglitzer.
// Vertex-Farbe: r = Helligkeit/Ton (0..1), g = Muldenfaktor, b = ungenutzt.
//
// Leistung: Die Rauschfelder nutzen nur so viele Oktaven wie nötig (2 statt 3),
// das Mikro-Relief kommt aus zwei Bildschirm-Ableitungen (dFdx/dFdy) statt aus
// zwei zusätzlichen Auswertungen des Höhenfelds. Das spart rund zwei Drittel
// der Rauschberechnungen pro Pixel.

// Bewusst kein reines Weiß: Der Schnee bleibt auch in der Sonne unter der
// Blendgrenze, damit er nicht ausreißt und man Struktur und Einheiten erkennt.
uniform vec3 snow_light : source_color = vec3(0.78, 0.84, 0.93);
uniform vec3 snow_shade : source_color = vec3(0.52, 0.65, 0.84);
uniform vec3 snow_valley : source_color = vec3(0.38, 0.53, 0.80);
uniform vec3 ice_color : source_color = vec3(0.46, 0.64, 0.86);
uniform float micro_strength = 0.26;
uniform float sparkle_strength = 0.38;

varying vec3 world_pos;

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm2(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 2; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v / 0.75;
}

float fbm3(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v / 0.875;
}

// Windkämme: lange, schmale Rippen quer zur Windrichtung, entlang der Windrichtung
// weit gestreckt und leicht geschwungen.
float sastrugi(vec2 q, float drift) {
	vec2 wind = vec2(0.62, 0.78);
	float along = dot(q, wind);
	float across = dot(q, vec2(-wind.y, wind.x));
	float s = fbm3(vec2(along * 0.20 + drift * 1.1 + across * 0.10, across * 1.85 + drift * 0.9) + 9.0);
	float r = 1.0 - abs(s * 2.0 - 1.0);
	return pow(clamp(r, 0.0, 1.0), 2.4);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = world_pos.xz;
	float drift = fbm2(wp * 0.14 + vec2(3.7, 1.9));
	float streaks = fbm2(vec2(wp.x * 0.70 + wp.y * 0.22, wp.y * 0.30 - wp.x * 0.07) * 1.6 + 5.0);
	float fine = vnoise(wp * 7.0);
	float ridge = sastrugi(wp, drift);

	// Blanke Windkruste: glattes Blau-Eis in lang gestreckten, weichen Flecken
	// entlang der Windrichtung, mit feinem Rissnetz und Reifsaum.
	vec2 wind_d = vec2(0.62, 0.78);
	float along_w = dot(wp, wind_d);
	float across_w = dot(wp, vec2(-wind_d.y, wind_d.x));
	float crust_src = fbm2(vec2(along_w * 0.34, across_w * 1.05) + vec2(11.3, 4.1)) + (drift - 0.5) * 0.20 + (streaks - 0.5) * 0.10;
	float crust = smoothstep(0.64, 0.78, crust_src);
	float crust_edge = crust * (1.0 - smoothstep(0.78, 0.90, crust_src));
	float crack_src = fbm2(wp * 1.15 + vec2(21.0, 7.0));
	float crack = (1.0 - smoothstep(0.0, 0.030, abs(crack_src - 0.5))) * crust;
	float crystal = vnoise(wp * 3.4 + vec2(2.0, 13.0));

	float tone = clamp(COLOR.r * 0.62 + drift * 0.24 + streaks * 0.20 + ridge * 0.12, 0.0, 1.0);
	vec3 col = mix(snow_shade, snow_light, tone);
	col = mix(col, snow_valley, clamp((1.0 - COLOR.r) * 0.16 + COLOR.g * 0.14, 0.0, 0.34));
	col *= 0.955 + 0.075 * ridge;
	col += (crystal - 0.5) * 0.030;
	vec3 ice_base = mix(ice_color, snow_light, 0.24) * (0.86 + 0.24 * vnoise(wp * 0.9 + 3.0));
	col = mix(col, ice_base, crust * 0.52);
	col = mix(col, snow_light, crust_edge * 0.30);
	col = mix(col, vec3(0.78, 0.86, 0.95), crack * 0.50);
	col += (fine - 0.5) * 0.024;
	ALBEDO = col;
	ROUGHNESS = mix(mix(0.92, 0.62, streaks * 0.8), 0.32, crust);
	ROUGHNESS = mix(ROUGHNESS, 0.55, crack * 0.5);
	SPECULAR = mix(0.32, 0.55, crust);
	METALLIC = 0.0;

	// Mikro-Relief aus Windkämmen und Wehen: Höhe in Metern, Normalen-Störung
	// über die Bildschirm-Ableitungen (nur eine zusätzliche Rauschauswertung).
	float h = ridge * 0.105 + fbm2(wp * 0.72 + 7.0) * 0.07;
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	vec3 nrm = normalize(NORMAL);
	vec3 r1 = cross(dpdy, nrm);
	vec3 r2 = cross(nrm, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(abs(det) * nrm - grad * (0.80 * micro_strength));

	// Gletscherglitzer: winzige Funken auf Schnee und besonders auf der Windkruste.
	vec2 g = wp * 24.0;
	vec2 gi = floor(g);
	vec2 gf = fract(g) - 0.5;
	float rnd = hash21(gi + 11.0);
	vec2 off = vec2(hash21(gi + 1.7), hash21(gi + 4.3)) - 0.5;
	float glint = step(0.952, rnd) * smoothstep(0.26, 0.0, length(gf - off * 0.7));
	float tw = 0.5 + 0.5 * sin(TIME * (1.8 + rnd * 4.0) + rnd * 55.0);
	EMISSION = vec3(0.82, 0.92, 1.0) * glint * tw * sparkle_strength * (0.45 + 0.55 * crust);
}
