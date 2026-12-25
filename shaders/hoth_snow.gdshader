shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// Schnee-Material für das Hoth-Terrain im Low-Poly-Stil: weiche, langgezogene
// Schneewehen und Windkämme statt eckiger Kacheln. Die Flächen sind in weiche
// Malstufen gebracht (kein hartes Plattenraster, kein Rauschen, kein Relief) –
// die Form kommt aus dem Höhenfeld, die Farbe aus Höhe, Facetten und Windfeld.
// Vertex-Farbe: r = Helligkeit/Ton (0..1), g = Muldenfaktor, b = ungenutzt.

uniform vec3 snow_light : source_color = vec3(0.72, 0.80, 0.92);
uniform vec3 snow_shade : source_color = vec3(0.48, 0.62, 0.84);
uniform vec3 snow_valley : source_color = vec3(0.34, 0.50, 0.79);
uniform vec3 ice_color : source_color = vec3(0.46, 0.64, 0.86);
uniform float micro_strength = 0.26;
uniform float sparkle_strength = 0.38;
// Oberflächenmuster (Einstellung „Oberflächenmuster“): 1 = volle Wehen und Eiskrusten,
// 0 = schneller Pfad mit einer Rauschabfrage weniger (Farben und Formen bleiben gleich).
uniform float detail = 1.0;

varying vec3 world_pos;

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Weiches Wert-Rauschen (bilinear mit Glättung): erzeugt weiche Wehen ohne Kanten.
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = world_pos.xz;
	// Windrichtung: Wehen laufen quer zum Wind, Felder sind in Windrichtung gestreckt.
	const vec2 WIND = vec2(0.62, 0.78);
	float along = dot(wp, WIND);
	float across = dot(wp, vec2(-WIND.y, WIND.x));

	// Weiche, große Schneewehen: zwei überlagerte Rauschfelder, in Windrichtung gestreckt.
	float dune_a = vnoise(vec2(along * 0.050, across * 0.17));
	float dune = dune_a;
	if (detail > 0.5) {
		float dune_b = vnoise(vec2(along * 0.120 + 17.0, across * 0.36 + 9.0));
		dune = clamp(dune_a * 0.70 + dune_b * 0.30, 0.0, 1.0);
	}

	// Grundton: Facetten-Helligkeit aus dem Mesh plus weiche Wehen, leicht abgestuft.
	float mesh_tone = COLOR.r * 0.62 + (1.0 - COLOR.g) * 0.08;
	float tone = clamp(mesh_tone + (dune - 0.5) * 0.52, 0.0, 1.0);
	float stepped = floor(tone * 4.999) / 4.0;
	tone = mix(tone, stepped, 0.55);
	vec3 col = mix(snow_shade, snow_light, tone);
	col = mix(col, snow_valley, clamp((1.0 - COLOR.r) * 0.22 + COLOR.g * 0.22, 0.0, 0.45));

	// Windkämme: weiche helle Grate auf den Kämmen der Wehen (kein Raster, keine Kanten).
	float crest = smoothstep(0.58, 0.80, dune) * smoothstep(0.0, 0.30, COLOR.r);
	col += vec3(0.040, 0.050, 0.062) * crest;

	// Blanke Blau-Eis-Krusten: zusammenhängende, organische Flecken aus einem weiten Feld.
	float crust_field = vnoise(vec2(along * 0.075 + 31.0, across * 0.20 + 5.0))
		+ (detail > 0.5 ? vnoise(vec2(along * 0.170 + 3.0, across * 0.46 + 23.0)) * 0.35 : 0.175);
	float crust = smoothstep(0.86, 1.02, crust_field) * smoothstep(0.0, 0.35, 1.0 - COLOR.g);
	vec3 ice_base = mix(ice_color, snow_light, 0.24);
	col = mix(col, ice_base, crust * 0.58);

	ALBEDO = col;
	ROUGHNESS = mix(0.93, 0.38, crust);
	SPECULAR = mix(0.30, 0.55, crust);
	METALLIC = 0.0;
}
