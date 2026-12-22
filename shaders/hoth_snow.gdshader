shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// Schnee-Material für das Hoth-Terrain: Weltkoordinaten-Maserung, Windkämme,
// feine Normalstörung, blaue Mulden und Gletscherglitzer.
// Vertex-Farbe: r = Helligkeit/Ton (0..1), g = Muldenfaktor, b = ungenutzt.

uniform vec3 snow_light : source_color = vec3(0.97, 0.985, 1.0);
uniform vec3 snow_shade : source_color = vec3(0.66, 0.79, 0.94);
uniform vec3 snow_valley : source_color = vec3(0.47, 0.63, 0.87);
uniform float micro_strength = 0.34;
uniform float sparkle_strength = 0.6;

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
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = world_pos.xz;
	float drift = fbm2(wp * 0.14 + vec2(3.7, 1.9));
	float streaks = fbm2(vec2(wp.x * 0.70 + wp.y * 0.22, wp.y * 0.30 - wp.x * 0.07) * 1.6 + 5.0);
	float fine = vnoise(wp * 7.0);
	float tone = clamp(COLOR.r * 0.62 + drift * 0.26 + streaks * 0.24, 0.0, 1.0);
	vec3 col = mix(snow_shade, snow_light, tone);
	col = mix(col, snow_valley, clamp((1.0 - COLOR.r) * 0.16 + COLOR.g * 0.14, 0.0, 0.34));
	// Feine Windkämme: gerichtete Rippel wellen über die Schneedecke.
	float wind = wp.x * 0.62 + wp.y * 0.78;
	float ripple = sin(wind * 3.1 + drift * 7.0) * 0.5 + 0.5;
	col += (ripple - 0.5) * 0.040 + (fine - 0.5) * 0.028;
	ALBEDO = col;
	ROUGHNESS = mix(0.92, 0.56, streaks * 0.8);
	SPECULAR = 0.32;
	METALLIC = 0.0;

	// Feine Windkämme als Normalstörung.
	float eps = 0.22;
	float h0 = fbm2(wp * 0.72);
	float hx = fbm2((wp + vec2(eps, 0.0)) * 0.72) - h0;
	float hz = fbm2((wp + vec2(0.0, eps)) * 0.72) - h0;
	vec3 bump_w = vec3(-hx * 4.0 * micro_strength, 0.0, -hz * 4.0 * micro_strength);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump_w, 0.0)).xyz);

	// Gletscherglitzer: winzige Funken, die aufblitzen.
	vec2 g = wp * 24.0;
	vec2 gi = floor(g);
	vec2 gf = fract(g) - 0.5;
	float rnd = hash21(gi + 11.0);
	vec2 off = vec2(hash21(gi + 1.7), hash21(gi + 4.3)) - 0.5;
	float glint = step(0.952, rnd) * smoothstep(0.26, 0.0, length(gf - off * 0.7));
	float tw = 0.5 + 0.5 * sin(TIME * (1.8 + rnd * 4.0) + rnd * 55.0);
	EMISSION = vec3(0.82, 0.92, 1.0) * glint * tw * sparkle_strength;
}
