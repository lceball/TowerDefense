shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Eisstraße von Star Fight: gebahnte Versorgungsschneise aus dunklem Blau-Packeis mit
// klaren Plattenfugen, zwei mattierten Fahrspuren, dünner Schneekruste am Rand und
// einzelnen Schneeflecken, schmaler heller Randlinie, gestrichelter Mittellinie und
// zwei feinen, eingelassenen Lichtbändern, die langsam entlang der Strecke pulsieren.
// Low-Poly-Malstil: harte, abgestufte Flächen, kein Rauschen, kein Relief.
// Stark mattierte Oberflächen (Rauheit ≥ 0,55, niedriger Spekularanteil) verhindern weiße
// Sonnenspiegelungen: Die Fahrbahn bleibt auch in der Gegenlicht-Zone blau; der Schnee
// bleibt kühl-blau statt cremefarben. UV: x = 0..1 über die Breite, y = Meter.

uniform vec3 ice_deep : source_color = vec3(0.022, 0.070, 0.160);
uniform vec3 ice_mid : source_color = vec3(0.052, 0.155, 0.320);
uniform vec3 ice_light : source_color = vec3(0.270, 0.480, 0.720);
uniform vec3 snow_pale : source_color = vec3(0.640, 0.760, 0.900);
uniform vec3 line_pale : source_color = vec3(0.800, 0.900, 0.975);
uniform vec3 glow_cyan : source_color = vec3(0.30, 0.76, 1.000);
uniform float road_width = 1.90;
uniform float snow_amount : hint_range(0.0, 1.5) = 1.0;
uniform float glow_strength : hint_range(0.0, 2.0) = 0.42;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float ax = abs(x);
	float y = UV.y;
	// Abstand von der Mittellinie in Metern.
	float xm = ax * road_width * 0.5;

	// Chunky Eisschollen: sechs Bahnen quer, Platten längs versetzt.
	float lane = floor((x * 0.5 + 0.5) * 6.0);
	float rowf = y * 0.5 + hash21(vec2(lane, 2.3)) * 3.0;
	float row = floor(rowf);
	float plate = hash21(vec2(lane, row) + 1.7);
	vec3 ice = mix(ice_deep, ice_mid, 0.35 + 0.65 * step(0.38, plate));
	ice = mix(ice, ice_light, step(0.86, plate) * 0.30);

	// Klare, dunkle Plattenfugen an den Schollengrenzen.
	float f = fract(rowf);
	float seam = 1.0 - smoothstep(0.0, 0.045, min(f, 1.0 - f));
	ice = mix(ice, ice_deep * 0.55, seam * 0.45);

	// Zwei mattierte Fahrspuren (Blau-Eis, kein Weiß) mit dunkler Randfuge.
	float track = exp(-pow((xm - 0.44) / 0.135, 2.0));
	ice = mix(ice, mix(ice_mid, ice_light, 0.34), track * 0.60);
	float groove = exp(-pow((abs(xm - 0.44) - 0.14) / 0.020, 2.0));
	ice = mix(ice, ice_deep * 0.65, groove * 0.50);

	// Festgefahrener Schnee: dünne Kruste am Rand und einzelne Flecken, kein Mittelstreifen.
	float edge_snow = smoothstep(0.87, 0.975, ax + (plate - 0.5) * 0.06);
	float patch = step(0.91, hash21(vec2(lane + 3.0, row + 7.0)));
	float snow = clamp(max(edge_snow * 0.78, patch * 0.55) * (1.0 - track * 0.92), 0.0, 1.0);
	snow = clamp(snow * snow_amount, 0.0, 1.0);
	vec3 col = mix(ice, snow_pale, snow * 0.66);

	// Schmale helle Randlinie und gestrichelte Mittellinie.
	float edge_line = step(0.785, xm) * (1.0 - step(0.835, xm));
	col = mix(col, line_pale, edge_line * 0.60 * (1.0 - snow * 0.5));
	float dash = step(0.5, fract(y * 0.36 + 0.25));
	float lane_mark = dash * (1.0 - smoothstep(0.030, 0.050, xm));
	col = mix(col, line_pale, lane_mark * 0.55);

	// Eingelassene Lichtbänder knapp innerhalb der Randlinie: ruhiges, laufendes Pulsieren.
	float strip = step(0.725, xm) * (1.0 - step(0.760, xm));
	float pulse = 0.62 + 0.38 * sin(y * 1.35 - TIME * 2.1);
	col = mix(col, glow_cyan, strip * 0.30);

	// Stark mattierte Rauheit: Spur 0,58, Platten 0,66–0,78, Schnee 0,95 – die Sonne erzeugt
	// nur ein breites, blasses Schimmern statt einer weißen Glanzfläche.
	float rough = mix(mix(0.78, 0.66, step(0.86, plate)), 0.58, track * 0.85);
	rough = mix(rough, 0.95, snow);
	// Die Lichtbänder bleiben auch unter Schneeflecken sichtbar.
	float emission_mask = strip * (1.0 - 0.45 * snow);

	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = 0.16;
	AO = 1.0 - seam * 0.25;
	EMISSION = glow_cyan * emission_mask * glow_strength * pulse;
}
