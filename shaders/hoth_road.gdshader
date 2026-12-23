shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Packeis-Versorgungsstraße: blankes Blau-Eis mit zwei klar geschnittenen Fahrspuren,
// festgefahrenem Schnee in der Mitte und an den Rändern, Eiskratzern, Rissen und
// Glitzer. Eine Höhenfunktion erzeugt echte Lichtnormalen (Relief mit glänzenden
// Spuren und stumpfen Schneepolstern).
// UV: x = 0..1 über die Straßenbreite, y = Meter entlang der Strecke.

uniform vec3 ice_deep : source_color = vec3(0.030, 0.120, 0.250);
uniform vec3 ice_mid : source_color = vec3(0.090, 0.270, 0.470);
uniform vec3 ice_glare : source_color = vec3(0.420, 0.700, 0.910);
uniform vec3 snow_packed : source_color = vec3(0.760, 0.860, 0.955);
uniform vec3 snow_bright : source_color = vec3(0.960, 0.982, 1.000);
uniform float road_width = 1.96;
uniform float snow_amount : hint_range(0.0, 1.5) = 1.0;

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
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

float fbm(vec2 p) {
	float sum = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		sum += amp * vnoise(p);
		p = p * 2.03 + vec2(17.3, 9.1);
		amp *= 0.5;
	}
	return sum;
}

float rut_band(float ax) {
	float d = (ax - 0.43) / 0.155;
	return exp(-d * d);
}

// Relief in Metern (nur Richtung zählt): Radspuren eingeschnitten, Schnee leicht erhaben.
float relief(vec2 uv) {
	float x = (uv.x - 0.5) * 2.0;
	float y = uv.y;
	float ax = abs(x);
	float n = vnoise(vec2(x * 2.7 + 1.3, y * 0.65 + 0.4)) * 0.6 + vnoise(vec2(x * 6.1 + 5.0, y * 1.7 + 1.2)) * 0.4;
	float snow_h = smoothstep(0.52, 0.78, fbm(vec2(x * 1.8 + 4.0, y * 0.38 + 2.0)));
	float drift = smoothstep(0.70, 0.96, ax);
	return n * 0.45 + snow_h * 0.62 - rut_band(ax) * 0.90 - drift * 0.32;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float y = UV.y;
	float ax = abs(x);

	// Leicht verwirbelte Querkoordinate für unregelmäßige Ränder.
	float warp = fbm(vec2(x * 1.4 + 2.0, y * 0.20 + 1.0)) - 0.5;
	float fx = x + warp * 0.20;
	float afx = abs(fx);
	float rut = rut_band(afx);

	// --- Blankes Blau-Eis --------------------------------------------------------
	float plate = fbm(vec2(fx * 2.3 + 9.0, y * 0.50 + 4.0));
	float streak = fbm(vec2(fx * 5.0 + 1.0, y * 0.14 + 6.0));
	vec3 ice = mix(ice_deep, ice_mid, clamp(plate * 0.72 + streak * 0.48, 0.0, 1.0));
	// Glatteisflächen spiegeln heller.
	float glare = smoothstep(0.58, 0.78, fbm(vec2(fx * 1.7 + 13.0, y * 0.24 + 3.0)));
	ice = mix(ice, ice_glare, glare * 0.52);
	// Fahrspuren: tiefer, dunkler, glänzend.
	ice = mix(ice, ice_deep * 0.82, rut * 0.58);
	// Feine Eiskratzer längs der Spur.
	float scratch = smoothstep(0.76, 0.92, vnoise(vec2(afx * 26.0, y * 0.9 + 4.0))) * (0.35 + 0.65 * rut);
	ice = mix(ice, vec3(0.74, 0.89, 1.0), scratch * 0.44);
	// Risse in zwei Größen.
	float c1 = abs(fbm(vec2(fx * 2.2 + 3.7, y * 0.42 + 8.0)) - 0.5);
	float crack = (1.0 - smoothstep(0.0, 0.022, c1)) * smoothstep(0.28, 0.68, rut + glare * 0.6 + 0.15);
	float c2 = abs(fbm(vec2(fx * 5.2 + 1.1, y * 0.30 + 2.0)) - 0.5);
	crack = max(crack, (1.0 - smoothstep(0.0, 0.018, c2)) * smoothstep(0.45, 0.72, plate) * 0.6);
	ice = mix(ice, ice_deep * 0.42, clamp(crack, 0.0, 1.0) * 0.82);

	// --- Festgefahrener Schnee ---------------------------------------------------
	float wind = fbm(vec2(fx * 0.9 + 4.0, y * 0.10 + 7.0));
	float patch = fbm(vec2(fx * 2.1 + 6.0, y * 0.34 + 2.5));
	float center = exp(-pow(fx / 0.16, 2.0)) * (0.55 + 0.45 * fbm(vec2(fx * 2.0 + 1.0, y * 0.50 + 8.0)));
	float edge = smoothstep(0.62, 0.88, afx + (patch - 0.5) * 0.30);
	float drift = smoothstep(0.56, 0.72, patch * 0.65 + wind * 0.50);
	float snow = clamp(edge + center * 0.85 + drift * 0.80, 0.0, 1.0) * (1.0 - rut * 0.92) * snow_amount;
	float grain = vnoise(vec2(UV.x * 160.0, y * 70.0));
	float snow_shade = fbm(vec2(UV.x * 32.0 + 2.0, y * 14.0));
	vec3 snow_col = mix(snow_packed, snow_bright, clamp(0.35 + grain * 0.45 + snow_shade * 0.35, 0.0, 1.0));
	vec3 col = mix(ice, snow_col, clamp(snow, 0.0, 1.0));

	// Glitzer im offenen Eis.
	vec2 cell = floor(vec2(UV.x * 220.0, y * 150.0));
	float sp = hash21(cell);
	float glint = step(0.986, sp) * (1.0 - clamp(snow, 0.0, 1.0));
	col += vec3(0.85, 0.95, 1.0) * glint * 0.75;

	// --- Relief-Normale aus der Höhenfunktion ------------------------------------
	float e = 0.006;
	float h0 = relief(UV);
	float hx = relief(UV + vec2(e, 0.0));
	float hy = relief(UV + vec2(0.0, e));
	vec2 grad = vec2(hx - h0, hy - h0) / e;
	vec3 wn = normalize(vec3(-grad.x / max(road_width, 0.01), 1.0, -grad.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);

	float rough = mix(0.34, 0.20, plate);
	rough = mix(rough, 0.30, clamp(glare, 0.0, 1.0));
	rough = mix(rough, 0.09, rut * 0.85);
	rough = mix(rough, 0.90, clamp(snow, 0.0, 1.0));

	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = 0.55;
	AO = mix(1.0, 0.72, clamp(crack, 0.0, 1.0));
}
