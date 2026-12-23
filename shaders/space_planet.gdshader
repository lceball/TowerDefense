shader_type spatial;
render_mode unshaded, fog_disabled, cull_back;
// Eisplanet im Weltraum-Hintergrund: dunkle gefrorene Meere, helle Eisschollen mit
// Bruchlinien und Küstensaum, ziehende Wolkenbänder mit Schattenwurf, Polkappen,
// Polarlichter, klare Tag-/Nachtgrenze, Sonnenglanz auf dem Eis und blauer
// Atmosphärenschein am Rand. Wird auch für den kleinen Mond genutzt.

uniform vec3 light_dir = vec3(-0.55, 0.45, 0.70);
uniform vec3 ice_light : source_color = vec3(0.86, 0.93, 1.0);
uniform vec3 ice_mid : source_color = vec3(0.30, 0.54, 0.84);
uniform vec3 ice_deep : source_color = vec3(0.03, 0.10, 0.28);
uniform vec3 rock_color : source_color = vec3(0.34, 0.40, 0.54);
uniform vec3 rim_color : source_color = vec3(0.40, 0.70, 1.0);
uniform float ice_amount = 1.0;
uniform float cloud_amount = 0.62;
uniform float spin_speed = 0.012;

varying vec3 obj_pos;
varying vec3 world_normal;
varying vec3 world_pos;

float hash31(vec3 p) {
	p = fract(p * vec3(127.1, 311.7, 74.7));
	p += dot(p, p.yzx + 31.3);
	return fract((p.x + p.y) * p.z);
}

float vnoise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i);
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

float fbm3(vec3 p) {
	float sum = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		sum += amp * vnoise3(p);
		p = p * 2.03 + vec3(7.3, 3.1, 5.9);
		amp *= 0.5;
	}
	return sum;
}

void vertex() {
	obj_pos = normalize(VERTEX);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 p = normalize(obj_pos);
	// Langsame Eigendrehung des Planeten im Shader.
	float spin = TIME * spin_speed;
	vec3 q = vec3(p.x * cos(spin) - p.z * sin(spin), p.y, p.x * sin(spin) + p.z * cos(spin));
	float lat = q.y;
	vec3 l = normalize(light_dir);
	vec3 l_obj = normalize(vec3(dot(l, vec3(cos(spin), 0.0, -sin(spin))), l.y, dot(l, vec3(sin(spin), 0.0, cos(spin)))));

	// --- Untergrund: gefrorene Meere mit Strömungsstreifen --------------------
	float flow = fbm3(vec3(q.x * 2.2, lat * 6.0, q.z * 2.2) + vec3(2.0, 0.0, 5.0));
	float swirl = fbm3(q * 2.9 + vec3(1.7, 0.3, 4.1));
	vec3 sea = mix(ice_deep, ice_mid * 0.62, smoothstep(0.28, 0.74, flow * 0.62 + swirl * 0.5));
	sea += vec3(0.05, 0.10, 0.18) * smoothstep(0.58, 0.82, flow) * 0.5;

	// --- Eisschollen: helle Platten mit Küstensaum, Rissen und Graten ---------
	float shelf_src = fbm3(q * 1.75 + vec3(0.4, 1.1, 2.3));
	float detail = fbm3(q * 5.8 + vec3(3.3, 7.1, 1.9));
	float shelf_threshold = mix(0.66, 0.47, clamp(ice_amount, 0.0, 1.0));
	float shelf = smoothstep(shelf_threshold, shelf_threshold + 0.055, shelf_src + (detail - 0.5) * 0.20);
	float coast = smoothstep(shelf_threshold - 0.035, shelf_threshold, shelf_src + (detail - 0.5) * 0.20) * (1.0 - shelf);
	float ridge = 1.0 - abs(fbm3(q * 8.5 + vec3(0.0, swirl * 0.8, 4.0)) * 2.0 - 1.0);
	float crevasses = smoothstep(0.90, 0.985, ridge);
	float pressure = smoothstep(0.44, 0.58, detail);
	vec3 ice = mix(ice_light, rock_color, pressure * 0.38);
	ice = mix(ice, ice_light * 1.06, crevasses * 0.65);
	ice = mix(ice, ice_light, smoothstep(0.62, 0.80, detail + swirl * 0.2) * 0.45);
	vec3 surf = mix(sea, ice, shelf);
	surf = mix(surf, ice_mid * 0.72, shelf * pressure * 0.25);
	surf = mix(surf, vec3(0.42, 0.66, 0.94), coast * 0.55);

	// --- Polkappen mit ausgefranster Kante ------------------------------------
	float cap = smoothstep(0.70, 0.82, abs(lat) + (shelf_src - 0.5) * 0.14 + (detail - 0.5) * 0.08);
	surf = mix(surf, vec3(0.90, 0.95, 1.0), cap * 0.92);

	// --- Wolkenschleier: ziehen schneller als der Boden -----------------------
	float cs = TIME * 0.022 * sign(1.0 + spin_speed * 0.0);
	vec3 cq = vec3(q.x * cos(cs) - q.z * sin(cs), q.y, q.x * sin(cs) + q.z * cos(cs));
	float c_big = fbm3(cq * vec3(2.4, 4.4, 2.4) + vec3(3.1, TIME * 0.015, 7.7));
	float c_fine = fbm3(cq * vec3(6.4, 9.0, 6.4) + vec3(1.3, TIME * 0.022, 4.4));
	float c_density = c_big * 0.76 + c_fine * 0.36;
	float c_cover = smoothstep(0.60, 0.84, c_density + 0.05 * sin(cq.x * 4.0 + TIME * 0.12));
	// Wolkenschatten leicht in Lichtrichtung versetzt auf dem Boden.
	float c_shadow_src = fbm3((cq + l_obj * 0.11) * vec3(2.4, 4.4, 2.4) + vec3(3.1, TIME * 0.015, 7.7));
	float c_shadow = smoothstep(0.58, 0.80, c_shadow_src);
	surf *= 1.0 - c_shadow * 0.32 * clamp(cloud_amount, 0.0, 1.0);
	surf = mix(surf, vec3(0.92, 0.96, 1.0), c_cover * 0.62 * clamp(cloud_amount, 0.0, 1.0));
	// Zarte hohe Schleier über den Wolken.
	float wisp = smoothstep(0.60, 0.82, c_fine) * (1.0 - c_cover);
	surf += vec3(0.10, 0.14, 0.20) * wisp * 0.55;

	// --- Polarlichter nahe der Nachtseite der Polkappen -----------------------
	float a_wave = 0.5 + 0.5 * sin(q.x * 9.0 + lat * 6.0 + TIME * 0.7);
	float a_wave2 = 0.5 + 0.5 * sin(q.z * 13.0 - TIME * 0.9);
	float aurora = pow(abs(lat), 8.0) * (a_wave * 0.6 + a_wave2 * 0.4) * smoothstep(0.30, 0.80, c_big);
	vec3 aurora_col = mix(vec3(0.16, 0.72, 0.56), vec3(0.35, 0.55, 0.95), 0.35);

	// --- Beleuchtung: Tag/Nacht, Glanz, Atmosphäre ----------------------------
	vec3 n = normalize(world_normal);
	float ndl = dot(n, l);
	float day = smoothstep(-0.10, 0.42, ndl);
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - world_pos);
	float nv = clamp(dot(n, view_dir), 0.0, 1.0);
	vec3 col = surf * (0.045 + 0.955 * day);
	// Sonnenglanz auf Meeren und glattem Eis.
	vec3 hv = normalize(l + view_dir);
	float glint = pow(max(dot(n, hv), 0.0), 46.0) * (0.35 + 0.65 * (1.0 - shelf)) * day;
	col += vec3(0.72, 0.86, 1.0) * glint * 0.55;
	// Polarlichter leuchten vor allem auf der Schattenseite.
	col += aurora_col * aurora * (0.20 + 0.62 * (1.0 - day)) * 0.85;
	// Atmosphärenschein: breiter weicher Rand + schmale helle Linie am Horizont.
	float rim_wide = pow(1.0 - nv, 2.6);
	float rim_thin = pow(1.0 - nv, 7.0);
	col += rim_color * rim_wide * (0.10 + 0.55 * day) * 0.70;
	col += mix(rim_color, vec3(0.74, 0.88, 1.0), 0.5) * rim_thin * (0.14 + 0.86 * day) * 1.05;
	// Streulicht am Terminator (weiche blaue Kante zwischen Tag und Nacht).
	col += vec3(0.16, 0.28, 0.52) * pow(clamp(1.0 - abs(ndl), 0.0, 1.0), 4.0) * 0.30;
	ALBEDO = col;
}
