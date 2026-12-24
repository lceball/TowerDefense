shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// Schnee-Material für das Hoth-Terrain im Low-Poly-Stil: klare, abgestufte
// Farbkacheln wie gemalt, harte Windbänder und blanke Blau-Eis-Krusten als ganze
// Flächen. Kein Rauschen, kein Relief – die Form kommt aus dem Höhenfeld.
// Vertex-Farbe: r = Helligkeit/Ton (0..1), g = Muldenfaktor, b = ungenutzt.

uniform vec3 snow_light : source_color = vec3(0.72, 0.80, 0.92);
uniform vec3 snow_shade : source_color = vec3(0.48, 0.62, 0.84);
uniform vec3 snow_valley : source_color = vec3(0.34, 0.50, 0.79);
uniform vec3 ice_color : source_color = vec3(0.46, 0.64, 0.86);
uniform float micro_strength = 0.26;
uniform float sparkle_strength = 0.38;

varying vec3 world_pos;

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = world_pos.xz;

	// Grobe Farbkacheln mit festen Tönen (abgestufte Malflächen).
	vec2 cell = floor(wp * 0.85);
	float rnd = hash21(cell);
	float rnd_big = hash21(floor(wp * 0.26) + 7.0);
	float tone = clamp(COLOR.r * 0.55 + rnd_big * 0.26 + rnd * 0.22, 0.0, 1.0);
	tone = floor(tone * 4.999) / 4.0;
	vec3 col = mix(snow_shade, snow_light, tone);
	col = mix(col, snow_valley, clamp((1.0 - COLOR.r) * 0.22 + COLOR.g * 0.22, 0.0, 0.45));

	// Windbänder: harte helle/dunkle Streifen quer zur Windrichtung.
	vec2 wind = vec2(0.62, 0.78);
	float across = dot(wp, vec2(-wind.y, wind.x));
	float band = floor(across * 0.22 + hash21(floor(wp * 0.22)) * 1.4);
	float band_tone = step(0.55, hash21(vec2(band, 3.1)));
	col *= 0.95 + 0.08 * band_tone;

	// Blanke Windkrusten aus Blau-Eis: ganze Kacheln, hart begrenzt.
	vec2 crust_cell = floor(vec2(dot(wp, wind) * 0.16, across * 0.34) + 11.0);
	float crust = step(0.74, hash21(crust_cell) * 0.6 + hash21(floor(wp * 0.11) + 3.0) * 0.5);
	vec3 ice_base = mix(ice_color, snow_light, 0.20);
	col = mix(col, ice_base, crust * 0.62);

	ALBEDO = col;
	ROUGHNESS = mix(0.93, 0.36, crust);
	SPECULAR = mix(0.30, 0.55, crust);
	METALLIC = 0.0;
}
