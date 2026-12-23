shader_type sky;
// Himmel-Shader mit zwei Modi:
// - space_mode = 0: atmosphärischer Hoth-Himmel (Dämmerungsblau, tief stehende Sonne,
//   hohe Eiskristall-Schleier).
// - space_mode = 1: tiefer Weltraum mit dichtem Sternenfeld, kaltem Nebelband und
//   fernem Sonnenstern (Hauptbildschirm).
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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.07 + vec2(13.7, 7.3);
		a *= 0.5;
	}
	return v;
}

// Eine Sternenschicht in Kugelprojektion (Rasterzellen mit zufälligem Stern darin).
float star_layer(vec3 dir, float scale, float threshold) {
	vec2 uv = vec2(atan(dir.x, -dir.z) / 6.2831853 + 0.5, dir.y * 1.4);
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

	// Zenit -> Horizont -> Dunst unter dem Horizont.
	vec3 col = mix(horizon_color, mid_color, smoothstep(0.0, 0.16, h));
	col = mix(col, zenith_color, smoothstep(0.06, 0.62, h));
	col = mix(col, lower_horizon_color, smoothstep(0.05, 0.0, h) * 0.60);
	col = mix(col, ground_color, smoothstep(0.0, -0.20, h));

	vec3 sd = normalize(sun_dir);
	float sdot = clamp(dot(dir, sd), 0.0, 1.0);
	float ang = acos(sdot);

	// Sterne: nur am dunkleren Himmel und abgeschwächt in Sonnennähe.
	float star_fade = smoothstep(0.02, 0.22, h) * (1.0 - smoothstep(0.15, 0.72, sdot));
	float stars = 2.2 * star_layer(dir, 120.0, 0.9860) + 1.7 * star_layer(dir + vec3(0.031, 0.017, 0.0), 190.0, 0.9905);
	col += vec3(0.84, 0.91, 1.0) * stars * star_fade * star_amount;

	// Hohe, dünne Eiskristall-Schleier.
	if (h > 0.015) {
		vec2 cuv = dir.xz / (h + 0.24);
		float cl = fbm(cuv * vec2(1.25, 2.4) + vec2(TIME * 0.004, 0.0));
		float cl2 = fbm(cuv * vec2(3.0, 1.6) + vec2(4.0, TIME * 0.003));
		float wisps = smoothstep(0.50, 0.82, cl * 0.65 + cl2 * 0.45);
		wisps *= smoothstep(0.015, 0.20, h) * (1.0 - smoothstep(0.55, 0.95, h));
		vec3 cloud_col = mix(vec3(0.62, 0.75, 0.92), vec3(1.0, 0.82, 0.66), pow(sdot, 5.0) * 0.85);
		col = mix(col, cloud_col, wisps * cloud_amount * 0.34);
	}

	// Sonnenkorona, Hof und Scheibe (HDR, damit das Glühen greift).
	float corona = pow(sdot, 6.0) * 0.12 + pow(sdot, 40.0) * 0.28;
	float halo = exp(-ang * 14.0) * 0.18;
	col += sun_glow_color * (corona + halo) * sun_glow_strength;
	col += sun_core_color * exp(-ang * 46.0) * 1.0;
	float disc = 1.0 - smoothstep(sun_size * 0.82, sun_size, ang);
	col += sun_core_color * disc * 6.5;
	return col;
}

vec3 space_sky(vec3 dir) {
	// Lebendiger Weltraum: farbige, langsam treibende Nebelschwaden (Blau, Violett,
	// Türkis), vier Sternschichten mit Funkeln, ein heller Leitstern mit Hof und
	// Lichtstreifen sowie ferne Gefechtsblitze.
	float drift = TIME * 0.008;
	float neb1 = fbm(vec2(dir.x * 1.6 + dir.z * 0.9, dir.y * 2.0 + dir.z * 0.6) + vec2(2.3 + drift, 1.1 + drift * 0.6));
	float neb2 = fbm(vec2(dir.x * 3.3 - dir.z * 1.4 + drift * 0.9, dir.y * 3.1 + 4.7 - drift * 0.5));
	float neb3 = fbm(vec2(dir.x * 6.8 + 1.9 + drift * 1.3, dir.y * 6.2 + dir.z * 2.0 - drift * 0.9));
	float band = exp(-pow((dir.y * 0.82 + dir.x * 0.38 + 0.06) * 2.4, 2.0));
	float breathe = 0.5 + 0.5 * sin(TIME * 0.07);
	vec3 col = mix(vec3(0.005, 0.010, 0.030), vec3(0.020, 0.036, 0.090), smoothstep(0.20, 0.85, neb1 * 0.7 + neb2 * 0.5));
	float cloud = smoothstep(0.36, 0.84, neb1 * 0.62 + neb2 * 0.55);
	col += vec3(0.10, 0.26, 0.52) * cloud * (0.30 + 0.70 * band) * (0.62 + 0.22 * breathe);
	col += vec3(0.34, 0.16, 0.46) * smoothstep(0.50, 0.90, neb2 + neb1 * 0.38) * band * (0.44 + 0.16 * breathe);
	col += vec3(0.08, 0.32, 0.36) * smoothstep(0.55, 0.92, neb1 * 0.5 + neb2 * 0.45 + neb3 * 0.20) * band * (0.36 + 0.14 * breathe);
	// Feine helle Staubfäden im Nebel.
	col += vec3(0.30, 0.44, 0.68) * smoothstep(0.72, 0.95, neb3) * smoothstep(0.28, 0.70, band) * 0.24;

	// Sterne in vier Dichten; im Nebel etwas gedämpft.
	float dust = smoothstep(0.30, 0.85, neb1) * 0.55;
	float s1 = star_layer(dir, 82.0, 0.9700);
	float s2 = star_layer(dir + vec3(0.027, 0.013, 0.0), 158.0, 0.9820);
	float s3 = star_layer(dir + vec3(0.011, 0.041, 0.033), 290.0, 0.9860);
	float s4 = star_layer(dir + vec3(0.063, 0.017, 0.051), 520.0, 0.9900);
	vec3 star_tint = mix(vec3(0.78, 0.88, 1.0), vec3(1.0, 0.88, 0.72), hash12(floor(dir.xz * 90.0)));
	col += vec3(0.86, 0.92, 1.0) * s1 * 3.0 * (1.0 - dust * 0.45);
	col += star_tint * s2 * 2.6;
	col += vec3(0.90, 0.96, 1.0) * s3 * 2.2;
	col += vec3(0.82, 0.90, 1.0) * s4 * 1.8;

	// Heller Leitstern oben mittig: weicher Hof, kleiner Kern, zartes Lichtkreuz.
	vec3 hero = normalize(vec3(-0.08, 0.40, -0.91));
	float hd = clamp(dot(dir, hero), 0.0, 1.0);
	float halo = pow(hd, 900.0) * 0.26 + pow(hd, 12000.0) * 5.2;
	col += vec3(0.66, 0.80, 1.0) * halo * (0.88 + 0.12 * sin(TIME * 0.55));
	vec3 hu = normalize(cross(hero, vec3(0.0, 1.0, 0.0)));
	vec3 hv = cross(hu, hero);
	float hx = dot(dir, hu);
	float hy = dot(dir, hv);
	float hz = dot(dir, hero);
	float streak = exp(-abs(hy) * 190.0) * exp(-abs(hx) * 9.0) * smoothstep(0.0, 0.25, hz);
	col += vec3(0.62, 0.78, 1.0) * streak * 0.34;
	float streak_v = exp(-abs(hx) * 250.0) * exp(-abs(hy) * 32.0) * smoothstep(0.0, 0.25, hz);
	col += vec3(0.62, 0.78, 1.0) * streak_v * 0.20;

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
