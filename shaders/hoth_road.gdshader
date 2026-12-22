shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Fahrbahn der Echo-Base-Versorgungsstraße: festgefahrener, schneebedeckter
// Packeis-Asphalt in kühlen Blaugrautönen. Zwei blank gefahrene Radspuren legen
// Glatteis frei, dazwischen und an den Rändern bleibt Schnee liegen.
// UV: x = 0..1 über die Straßenbreite, y = Meter entlang der Strecke.

uniform vec3 base_dark : source_color = vec3(0.085, 0.120, 0.185);
uniform vec3 base_light : source_color = vec3(0.230, 0.300, 0.400);
uniform vec3 rut_color : source_color = vec3(0.045, 0.070, 0.120);
uniform vec3 ice_color : source_color = vec3(0.360, 0.580, 0.820);
uniform vec3 snow_color : source_color = vec3(0.885, 0.935, 0.995);
uniform float snow_amount : hint_range(0.0, 1.5) = 1.0;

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

void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float y = UV.y;
	float ax = abs(x);

	// Leicht verwirbelte Koordinaten für unregelmäßige Flecken.
	float warp = fbm(vec2(x * 1.6 + 4.0, y * 0.35 + 1.0)) - 0.5;
	float fx = x + warp * 0.16;
	float afx = abs(fx);

	// Grundfläche: festgefahrener Schnee/Eisbelag in kühlen Blaugrautönen.
	float base_n = fbm(vec2(fx * 2.2, y * 0.55));
	vec3 col = mix(base_dark, base_light, base_n);
	float grain = hash21(floor(vec2(UV.x * 170.0, y * 64.0)));
	col += (grain - 0.5) * 0.030;

	// Zwei blank gefahrene Radspuren: dunkles, glattes Eis.
	float rut_d = (afx - 0.40) / 0.165;
	float rut = exp(-rut_d * rut_d);
	float rut_var = fbm(vec2(fx * 3.0 + 2.0, y * 0.70 + 4.0));
	vec3 rut_tone = mix(rut_color * 0.80, rut_color * 1.45, rut_var);
	col = mix(col, rut_tone, rut * 0.82);

	// Bläuliche Glatteisflächen in den Spuren.
	float glare_n = fbm(vec2(fx * 2.2 + 8.0, y * 0.45 + 6.0));
	float glare = smoothstep(0.52, 0.74, glare_n) * rut;
	col = mix(col, ice_color, glare * 0.55);

	// Feine helle Eiskratzer längs der Spuren.
	float scratch = smoothstep(0.78, 0.92, vnoise(vec2(afx * 13.0, y * 1.25 + 3.0))) * rut;
	col = mix(col, vec3(0.62, 0.78, 0.92), scratch * 0.30);

	// Risse nur dort, wo das Eis offen liegt.
	float crack_n = fbm(vec2(fx * 2.1 + 3.7, y * 0.40 + 8.0));
	float crack = (1.0 - smoothstep(0.0, 0.025, abs(crack_n - 0.5))) * smoothstep(0.35, 0.75, rut + glare);
	col = mix(col, rut_color * 0.55, crack * 0.60);

	// Schnee: Windböen quer zur Straße, Schneerücken zwischen den Spuren,
	// Verwehungen und geschlossene Schneekanten zum Straßenrand.
	float streak = fbm(vec2(fx * 1.2 + 1.3, y * 0.22));
	float snow_n = fbm(vec2(x * 2.4 + 7.0, y * 0.60 + 3.0)) * 0.62 + streak * 0.58;
	float edge = smoothstep(0.56, 0.97, ax + (snow_n - 0.55) * 0.55);
	float ridge_d = fx / 0.17;
	float ridge = exp(-ridge_d * ridge_d) * smoothstep(0.28, 0.62, fbm(vec2(x * 1.5 + 3.0, y * 0.50 + 8.0)));
	float drift = smoothstep(0.58, 0.74, snow_n);
	float snow = clamp((edge + ridge * 0.90 + drift * 0.85) * (1.0 - rut * 0.82), 0.0, 1.0) * snow_amount;
	float snow_grain = (vnoise(vec2(UV.x * 110.0, y * 36.0)) - 0.5) * 0.06;
	col = mix(col, snow_color + snow_grain, clamp(snow, 0.0, 1.0));

	float rough = mix(0.74, 0.42, base_n);
	rough = mix(rough, 0.30, rut * 0.80);
	rough = mix(rough, 0.14, glare * 0.80);
	rough = mix(rough, 0.93, clamp(snow, 0.0, 1.0));

	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = 0.45;
}
