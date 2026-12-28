shader_type sky;
// Himmel-Shader im Low-Poly-Stil (klare, abgestufte Farbbänder, chunkige Wolken):
// - space_mode = 0: atmosphärischer Hoth-Himmel (Dämmerungsblau, tief stehende Sonne,
//   Eiskristall-Wolkenfelder im unteren Himmel).
// - space_mode = 1: tiefer, ruhiger Weltraum mit weichem Milchstraßenband, feinen
//   Sternen, fernem Leitstern und Gefechtsblitzen (Hauptbildschirm).
// Die Sonnenrichtung kommt aus HothEnvironment.

uniform vec3 sun_dir = vec3(0.54, 0.155, -0.82);
uniform float space_mode = 0.0;
uniform vec3 zenith_color : source_color = vec3(0.014, 0.042, 0.125);
uniform vec3 mid_color : source_color = vec3(0.052, 0.155, 0.345);
uniform vec3 horizon_color : source_color = vec3(0.35, 0.560, 0.830);
uniform vec3 lower_horizon_color : source_color = vec3(0.70, 0.84, 0.95);
uniform vec3 ground_color : source_color = vec3(0.32, 0.44, 0.60);
uniform vec3 sun_glow_color : source_color = vec3(1.0, 0.76, 0.52);
uniform vec3 sun_core_color : source_color = vec3(1.0, 0.95, 0.84);
uniform float sun_size = 0.030;
uniform float sun_glow_strength = 0.85;
uniform float star_amount = 1.0;
uniform float cloud_amount = 0.42;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm2(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 2; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(13.1, 7.3);
		a *= 0.5;
	}
	return v / 0.75;
}

// Eine Sternenschicht in winkeltreuer Kugelprojektion (Rasterzellen mit zufälligem
// Stern darin). Gleiche Zellgröße in Breite und Höhe, damit Sterne runde Punkte
// bleiben und keine Striche werden.
float star_layer(vec3 dir, float scale, float threshold) {
	vec2 uv = vec2(atan(dir.x, -dir.z) / 3.14159265, dir.y);
	vec2 g = uv * scale;
	vec2 cell = floor(g);
	vec2 f = fract(g) - 0.5;
	float rnd = hash12(cell);
	if (rnd < threshold) {
		return 0.0;
	}
	vec2 off = vec2(hash12(cell + 3.1), hash12(cell + 7.7)) - 0.5;
	float d = length(f - off * 0.62);
	float core = smoothstep(0.15, 0.0, d);
	float tw = 0.72 + 0.28 * sin(TIME * (1.1 + rnd * 2.7) + rnd * 60.0);
	float b = (rnd - threshold) / (1.0 - threshold);
	return core * tw * (0.30 + b * 0.70);
}

vec3 hoth_sky(vec3 dir) {
	float h = dir.y;

	// Ruhiger Himmelsverlauf in fünf klaren Zonen: Dunst unter dem Horizont, heller
	// Horizont, mittleres Blau, hoher Himmel und dunkler Zenit. Die Übergänge sind
	// weiche Farbstufen – keine harten Kanten, die wie eine Decke wirken.
	vec3 col = ground_color;
	col = mix(col, lower_horizon_color, smoothstep(-0.020, 0.010, h));
	col = mix(col, horizon_color, smoothstep(0.020, 0.080, h));
	col = mix(col, mid_color, smoothstep(0.080, 0.190, h));
	col = mix(col, mix(mid_color, zenith_color, 0.55), smoothstep(0.190, 0.400, h));
	col = mix(col, zenith_color, smoothstep(0.400, 0.700, h));

	vec3 sd = normalize(sun_dir);
	float sdot = clamp(dot(dir, sd), 0.0, 1.0);
	float ang = acos(sdot);

	// Sterne: nur am dunklen oberen Himmel und abgeschwächt in Sonnennähe.
	float star_fade = smoothstep(0.30, 0.58, h) * (1.0 - step(0.55, sdot));
	float stars = 2.2 * star_layer(dir, 120.0, 0.9880) + 1.7 * star_layer(dir + vec3(0.031, 0.017, 0.0), 190.0, 0.9920);
	col += vec3(0.84, 0.91, 1.0) * stars * star_fade * star_amount;

	// Eiskristall-Wolken: feine, harte Kacheln dicht über dem Bergkamm, gehäuft zur
	// Sonne hin. Sie sind mit dem Himmelsblau verwandt und verblassen nach oben hin,
	// damit im dunklen oberen Himmel keine hellen Rechtecke stehen.
	if (h > 0.02 && h < 0.17) {
		vec2 cuv = dir.xz / (h + 0.30);
		float cl = hash12(floor(cuv * vec2(7.5, 12.5) + vec2(TIME * 0.004, 0.0)));
		float cl2 = hash12(floor(cuv * vec2(14.0, 21.0) + vec2(4.0, TIME * 0.003)) + 17.0);
		float wisps = step(0.74 - cloud_amount * 0.20, cl * 0.66 + cl2 * 0.34);
		float low = 1.0 - smoothstep(0.05, 0.14, h);
		float sun_side = mix(0.25, 1.0, smoothstep(0.50, 0.93, sdot));
		vec3 cloud_col = mix(mix(lower_horizon_color, horizon_color, step(0.05, h)) * 1.20, vec3(1.0, 0.86, 0.72), step(0.93, sdot) * (1.0 - smoothstep(0.03, 0.09, h)));
		col = mix(col, cloud_col, wisps * 0.42 * cloud_amount * low * sun_side);
	}

	// Hohe Eisschleier: weiche, lang gestreckte Wolkenbänder über dem Bergkamm, die
	// langsam mit dem Wind ziehen. Nur zwei Rausch-Ebenen, nur im sichtbaren Band.
	if (h > 0.05 && h < 0.58) {
		vec2 hcuv = dir.xz / (h + 0.22);
		float hdrift = TIME * 0.0035;
		float v1 = fbm2(hcuv * vec2(1.6, 3.4) + vec2(hdrift, 0.0));
		float v2 = fbm2(hcuv * vec2(3.8, 7.5) + vec2(-hdrift * 1.6, 2.7));
		float veil = smoothstep(0.50, 0.84, v1 * 0.62 + v2 * 0.38);
		float bandfade = smoothstep(0.05, 0.17, h) * (1.0 - smoothstep(0.30, 0.58, h));
		float sunwarm = smoothstep(0.30, 0.95, sdot);
		vec3 veil_col = mix(horizon_color * 1.10, vec3(1.0, 0.88, 0.74), sunwarm * 0.72);
		col = mix(col, veil_col, veil * bandfade * (0.28 + 0.32 * cloud_amount));
	}

	// Horizont-Dunststreifen zur Sonnenseite: wärmt den Übergang Bergkamm/Himmel.
	float haze = exp(-abs(h - 0.035) * 24.0) * smoothstep(0.28, 0.98, sdot);
	col += sun_glow_color * haze * 0.085 * sun_glow_strength;

	// Sonnenhof: weicher Glanz um die Sonne, dann die scharfe Sonnenscheibe.
	float halo = exp(-ang * 12.0) * 0.16 * sun_glow_strength + exp(-ang * 34.0) * 0.22 * sun_glow_strength;
	col += sun_glow_color * halo;
	col += sun_core_color * exp(-ang * 40.0) * 0.75;
	float disc = 1.0 - smoothstep(sun_size * 0.9, sun_size, ang);
	col += sun_core_color * disc * 6.5;
	return col;
}

vec3 space_sky(vec3 dir) {
	// Tiefer, ruhiger Weltraum: dunkler Blauverlauf, weiches Milchstraßenband mit fein
	// strukturiertem Farbnebel (keine harten Kacheln), vier Sternschichten mit Funkeln,
	// ein heller Leitstern mit Hof und Lichtkreuz sowie ferne Gefechtsblitze.
	float drift = TIME * 0.006;
	float band = exp(-pow((dir.y * 0.82 + dir.x * 0.38 + 0.06) * 2.4, 2.0));
	float breathe = 0.5 + 0.5 * sin(TIME * 0.07);

	vec3 col = mix(vec3(0.005, 0.010, 0.028), vec3(0.012, 0.024, 0.060), smoothstep(-0.40, 0.50, dir.y));

	// Milchstraße als ruhiges diagonales Band: weicher Grundschein, darauf lange,
	// entlang des Bandes gestreckte Flachstufen (Streifen statt runder Wolken) und
	// eine schmale helle Kernzone. Die Streifen laufen parallel zum Band und lesen
	// sich als klare, gewollte Flächen – keine verwaschenen Flecken.
	float xb = dir.y * 0.82 + dir.x * 0.38 + 0.06;
	float along = atan(dir.x, -dir.z) * 1.35 + drift;
	float band_soft = exp(-pow(xb * 2.5, 2.0));
	float band_core = exp(-pow(xb * 7.0, 2.0));
	float streak_a = fbm2(vec2(along * 1.05, xb * 5.2 + 2.0));
	float streak_b = fbm2(vec2(along * 2.35 - drift * 0.5, xb * 10.5 + 7.0));
	float field = streak_a * 0.62 + streak_b * 0.38;
	float sheet_a = smoothstep(0.55, 0.575, field) * band_soft;
	float sheet_b = smoothstep(0.655, 0.675, field) * band_core;
	col += vec3(0.014, 0.030, 0.070) * band_soft;
	col += vec3(0.020, 0.042, 0.094) * smoothstep(0.44, 0.47, field) * band_soft * (0.72 + 0.08 * breathe);
	col += vec3(0.034, 0.066, 0.134) * sheet_a * (0.82 + 0.10 * breathe);
	col += vec3(0.062, 0.048, 0.127) * sheet_b * 0.88;
	col += vec3(0.024, 0.066, 0.082) * smoothstep(0.60, 0.62, streak_b) * sheet_a * 0.55;

	// Sterne in vier Dichten; im dichten Nebel leicht gedämpft.
	float star_dim = sheet_a * 0.40;
	float s1 = star_layer(dir, 82.0, 0.9750);
	float s2 = star_layer(dir + vec3(0.027, 0.013, 0.0), 158.0, 0.9850);
	float s3 = star_layer(dir + vec3(0.011, 0.041, 0.033), 290.0, 0.9880);
	float s4 = star_layer(dir + vec3(0.063, 0.017, 0.051), 520.0, 0.9910);
	vec3 star_tint = mix(vec3(0.78, 0.88, 1.0), vec3(1.0, 0.88, 0.72), step(0.5, hash12(floor(dir.xz * 90.0))));
	col += vec3(0.86, 0.92, 1.0) * s1 * 3.0 * (1.0 - star_dim);
	col += star_tint * s2 * 2.6;
	col += vec3(0.90, 0.96, 1.0) * s3 * 2.2;
	col += vec3(0.82, 0.90, 1.0) * s4 * 1.8;

	// Heller Leitstern oben mittig: klar leuchtender Kern, enger blauer Hof, weicher
	// Schein und zartes Lichtkreuz (vorher ein flauer grauer Teller).
	vec3 hero = normalize(vec3(-0.08, 0.40, -0.91));
	float hd = clamp(dot(dir, hero), 0.0, 1.0);
	float hpulse = 0.90 + 0.10 * sin(TIME * 0.55);
	float hcore = pow(hd, 32000.0) * 7.0 + pow(hd, 5200.0) * 0.85;
	float hhalo = pow(hd, 620.0) * 0.16 + pow(hd, 150.0) * 0.035;
	col += (vec3(0.86, 0.93, 1.0) * hcore + vec3(0.46, 0.64, 1.0) * hhalo) * hpulse;
	vec3 hu = normalize(cross(hero, vec3(0.0, 1.0, 0.0)));
	vec3 hv = cross(hu, hero);
	float hx = dot(dir, hu);
	float hy = dot(dir, hv);
	float hz = dot(dir, hero);
	float streak = exp(-abs(hy) * 420.0) * exp(-abs(hx) * 14.0) * smoothstep(0.0, 0.30, hz);
	col += vec3(0.62, 0.78, 1.0) * streak * 0.42 * hpulse;
	float streak_v = exp(-abs(hx) * 520.0) * exp(-abs(hy) * 46.0) * smoothstep(0.0, 0.30, hz);
	col += vec3(0.62, 0.78, 1.0) * streak_v * 0.22 * hpulse;

	// Ferne Gefechtsblitze: kurze, kleine Leuchtfeuer mit weichem Hof im All.
	float d1 = clamp(dot(dir, normalize(vec3(-0.34, 0.22, -0.91))), 0.0, 1.0);
	float g1 = pow(d1, 4200.0) + 0.10 * pow(d1, 620.0);
	float p1 = pow(max(sin(TIME * 0.80 + 0.4), 0.0), 16.0) + 0.35 * pow(max(sin(TIME * 1.7 + 1.9), 0.0), 24.0);
	col += vec3(1.0, 0.78, 0.62) * g1 * p1 * 1.7;
	float d2 = clamp(dot(dir, normalize(vec3(-0.62, 0.36, -0.70))), 0.0, 1.0);
	float g2 = pow(d2, 5000.0) + 0.09 * pow(d2, 700.0);
	float p2 = pow(max(sin(TIME * 0.63 + 2.6), 0.0), 14.0) + 0.4 * pow(max(sin(TIME * 1.4 + 0.3), 0.0), 22.0);
	col += vec3(0.68, 0.90, 1.0) * g2 * p2 * 1.7;
	float d3 = clamp(dot(dir, normalize(vec3(0.18, -0.04, -0.98))), 0.0, 1.0);
	float g3 = pow(d3, 4600.0) + 0.08 * pow(d3, 650.0);
	float p3 = pow(max(sin(TIME * 1.1 + 4.1), 0.0), 18.0);
	col += vec3(0.82, 0.70, 1.0) * g3 * p3 * 1.6;

	// Fester Begleitstern (kühles Blauweiß) als heller Fixpunkt links oben.
	vec3 star_dir = normalize(vec3(-0.66, 0.44, -0.61));
	float sdot = clamp(dot(dir, star_dir), 0.0, 1.0);
	col += vec3(0.72, 0.84, 1.0) * (pow(sdot, 260.0) * 0.70 + pow(sdot, 1600.0) * 3.0);
	return col;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	if (space_mode > 0.5) {
		COLOR = space_sky(dir);
	} else {
		COLOR = hoth_sky(dir);
	}
}
