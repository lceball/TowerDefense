shader_type sky;
// Atmosphärischer Hoth-Himmel: Dämmerungsblau, tief stehende Sonne, Sterne,
// hohe Eiskristall-Schleier. Die Sonnenrichtung kommt aus HothEnvironment.

uniform vec3 sun_dir = vec3(0.54, 0.155, -0.82);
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
	float tw = 0.62 + 0.38 * sin(TIME * (1.1 + rnd * 2.7) + rnd * 60.0);
	float b = (rnd - threshold) / (1.0 - threshold);
	return core * tw * (0.30 + b * 0.70);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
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

	COLOR = col;
}
