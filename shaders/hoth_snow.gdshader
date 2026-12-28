shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// Schnee-Material für das Hoth-Terrain im Low-Poly-Stil: klare, abgestufte
// Farbkacheln wie gemalt, harte Windbänder und blanke Blau-Eis-Krusten als ganze
// Flächen. Die Form kommt aus dem Höhenfeld; dazu kommen drei dezente,
// prozedurale Details, die die großen Flächen nicht mehr leer wirken lassen:
//   * feine Körnung (micro_strength) als Ton- und Rauheitsvariation
//   * Eiskristall-Funken (sparkle_strength) auf Schnee (nicht auf Kruste/Fels)
//   * Fels auf steilen Hängen (Vertex-Blau = Hangneigung) und Kanten-AO in Mulden
// Vertex-Farbe: r = Helligkeit/Ton (0..1), g = Muldenfaktor (0..0,4), b = Hangneigung (0..1).

uniform vec3 snow_light : source_color = vec3(0.84, 0.90, 0.97);
uniform vec3 snow_shade : source_color = vec3(0.62, 0.74, 0.91);
uniform vec3 snow_valley : source_color = vec3(0.46, 0.61, 0.86);
uniform vec3 ice_color : source_color = vec3(0.54, 0.73, 0.93);
uniform vec3 rock_color : source_color = vec3(0.26, 0.32, 0.43);
uniform float micro_strength = 0.10;
uniform float sparkle_strength = 0.20;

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
	// Größe eines Bildpixels in Metern: blendet feine Muster mit der Entfernung aus.
	float pxw = max(length(dFdx(wp)), length(dFdy(wp)));

	// Grobe Farbkacheln mit festen Tönen (abgestufte Malflächen).
	// Große, klar ablesbare Farbkacheln: die Kacheln tragen zusammen mit den
	// Dreiecksfacetten des Höhenfelds den Low-Poly-Look (keine feine Körnung).
	vec2 cell = floor(wp * 0.55);
	float rnd = hash21(cell);
	float rnd_big = hash21(floor(wp * 0.19) + 7.0);
	float tone = clamp(COLOR.r * 0.50 + rnd_big * 0.30 + rnd * 0.26, 0.0, 1.0);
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

	// Fels auf steilen Hängen (Hangneigung aus dem Mesh): bricht die weißen Flächen.
	float slope = clamp(COLOR.b, 0.0, 1.0);
	float rock = smoothstep(0.16, 0.46, slope) * (1.0 - crust * 0.55);
	vec3 rock_tone = mix(rock_color * 0.72, rock_color * 1.28, floor(hash21(floor(wp * 0.55) + 19.0) * 3.0) / 2.0);
	col = mix(col, rock_tone, rock * 0.72);

	// Feine Körnung: zwei Kachelgrößen, mit der Entfernung ausgeblendet.
	float g1 = hash21(floor(wp * 6.0) + 31.0);
	float g2 = hash21(floor(wp * 17.0) + 47.0);
	float g1f = clamp(1.0 - (pxw * 6.0 - 1.2) * 0.35, 0.0, 1.0);
	float g2f = clamp(1.0 - (pxw * 17.0 - 1.2) * 0.35, 0.0, 1.0);
	float grain = (g1 - 0.5) * 0.38 * g1f + (g2 - 0.5) * 0.62 * g2f;
	col *= 1.0 + grain * micro_strength * 0.36;

	float rough = mix(0.93, 0.36, crust);
	rough = clamp(rough + grain * micro_strength * 0.35 - rock * 0.05, 0.05, 1.0);

	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = mix(0.30, 0.55, crust);
	METALLIC = 0.0;
	// Mulden (Vertex-Grün) dunkeln die Umgebung etwas ab, Fels bleibt matt.
	AO = clamp(1.0 - COLOR.g * 1.15 - rock * 0.08, 0.55, 1.0);

	// Eiskristall-Funken: spärliche Zellen, die kurz aufblitzen und wieder verlöschen.
	float sp_fade = clamp(1.0 - (pxw * 17.0 - 0.8) * 0.6, 0.0, 1.0);
	vec2 sp_cell = floor(wp * 17.0) + 7.3;
	float sr = hash21(sp_cell);
	float tw = pow(0.5 + 0.5 * sin(TIME * (2.2 + sr * 4.5) + sr * 61.0), 3.0);
	float glint = step(0.955, sr) * tw * sp_fade * (1.0 - crust) * (1.0 - rock);
	EMISSION = vec3(0.80, 0.92, 1.0) * glint * sparkle_strength * 1.9;
}
