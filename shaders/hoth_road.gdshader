shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Packeis-Versorgungsstraße im Low-Poly-Stil: blanke Eisschollen als harte,
// abgestufte Farbflächen, zwei dunkle Fahrspuren, festgefahrener Schnee in der
// Mitte und an den Rändern, harte Risse, Kratzer und glitzernde Eiskristalle
// in den Fahrspuren. Kein Rauschen, kein Relief.
// UV: x = 0..1 über die Straßenbreite, y = Meter entlang der Strecke.

uniform vec3 ice_deep : source_color = vec3(0.030, 0.120, 0.250);
uniform vec3 ice_mid : source_color = vec3(0.090, 0.270, 0.470);
uniform vec3 ice_glare : source_color = vec3(0.420, 0.700, 0.910);
uniform vec3 snow_packed : source_color = vec3(0.760, 0.860, 0.955);
uniform vec3 snow_bright : source_color = vec3(0.960, 0.982, 1.000);
uniform float road_width = 1.96;
uniform float snow_amount : hint_range(0.0, 1.5) = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float rut_band(float ax) {
	float d = (ax - 0.43) / 0.155;
	return exp(-d * d);
}

void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float y = UV.y;
	float ax = abs(x);

	// Chunky Eisschollen: 5 Bahnen quer, Platten längs versetzt.
	float lane = floor((x * 0.5 + 0.5) * 5.0);
	float row = floor(y * 0.55 + hash21(vec2(lane, 3.7)) * 2.0);
	float plate = hash21(vec2(lane, row));
	vec3 ice = mix(ice_deep, ice_mid, 0.20 + 0.80 * step(0.35, plate));
	ice = mix(ice, ice_glare, step(0.74, plate) * 0.55);

	// Fahrspuren: dunkle, klare Bänder.
	float rut = smoothstep(0.42, 0.58, rut_band(ax));
	ice = mix(ice, ice_deep * 0.82, rut * 0.62);

	// Eiskratzer: kurze helle Striche in Spurähe.
	float scratch = step(0.84, hash21(vec2(floor(x * 14.0 + 0.5), row * 3.0 + lane))) * rut;
	ice = mix(ice, vec3(0.74, 0.90, 1.0), scratch * 0.55);

	// Risse: harte dunkle Linien auf einzelnen Schollen.
	float crack = step(0.90, hash21(vec2(lane, row) + 9.0));
	ice = mix(ice, ice_deep * 0.40, crack * 0.70);

	// Festgefahrener Schnee: harte Bänder in der Mitte und an den Rändern.
	float center = step(ax, 0.16) * (0.45 + 0.55 * step(0.40, hash21(vec2(lane, row + 3.0))));
	float edge = step(0.87, ax + (plate - 0.5) * 0.08);
	float patch = step(0.82, hash21(vec2(lane + 2.0, row + 5.0)));
	float snow = clamp(max(max(center, edge), patch * 0.9), 0.0, 1.0) * (1.0 - rut * 0.94);
	snow = clamp(snow * snow_amount, 0.0, 1.0);
	vec3 snow_col = mix(snow_packed, snow_bright, step(0.45, plate));
	vec3 col = mix(ice, snow_col, snow);

	float rough = mix(mix(0.38, 0.22, step(0.74, plate)), 0.08, rut * 0.85);
	rough = mix(rough, 0.92, snow);

	// Glitzernde Eiskristalle in den Fahrspuren: spärliche Funken, die aufblitzen.
	vec2 gcell = floor(vec2(UV.x * 52.0, y * 8.0)) + 3.1;
	float gr = hash21(gcell);
	float gfade = clamp(1.0 - (max(fwidth(UV.x * 52.0), fwidth(y * 8.0)) - 0.8) * 0.5, 0.0, 1.0);
	float gtw = pow(0.5 + 0.5 * sin(TIME * (2.6 + gr * 4.2) + gr * 47.0), 3.0);
	float glint = step(0.935, gr) * gtw * gfade * (1.0 - snow) * rut;

	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = 0.55;
	AO = mix(1.0, 0.75, crack);
	EMISSION = vec3(0.55, 0.82, 1.0) * glint * 0.9;
}
