// hardsurface.gdshaderinc – gemeinsames Detail-Material für feste Oberflächen.
// Baut auf Vertex-Farbe oder Uniform-Farbe auf und ergänzt prozedural:
//   * Plattenraster mit Fugen, Nieten und leicht unterschiedlichen Platten-Tönen
//   * Abnutzung (abplatzende Farbe / freiliegendes Material) an Kanten und Fugen
//   * Schmutz, Verfärbungen und Bodenverschmutzung
//   * Frostkristalle und Schnee auf nach oben zeigenden Flächen
//   * Gesteinsschichten und Risse (strata > 0)
//   * Mikro-Relief über ein abgeleitetes Höhenfeld (Normalen-Störung)
//   * optionale Eiskristall-Funken (sparkle) und Treffer-/Eisglühen
// Objekt-/Weltkoordinaten bleiben dabei fest auf der Oberfläche (keine UV nötig).

uniform vec3 base_color : source_color = vec3(1.0);
uniform bool use_vertex_color = true;
uniform bool vertex_color_srgb = true;
uniform bool world_space = false;
uniform float detail_scale = 1.0;
uniform float panel_scale = 2.0;
uniform float panel_strength = 0.6;
uniform float panel_seed = 0.0;
uniform float wear = 0.45;
uniform float grime = 0.5;
uniform float snow_amount = 0.5;
uniform float frost = 0.35;
uniform float strata = 0.0;
uniform float roughness_base = 0.62;
uniform float roughness_variation = 0.24;
uniform float metallic_base = 0.25;
uniform float metallic_wear = 0.9;
uniform float bump_height = 0.012;
uniform float ground_grime = 0.45;
uniform float grime_height = 0.85;
uniform float tint_variation = 0.22;
uniform vec3 wear_tint : source_color = vec3(0.34, 0.37, 0.42);
uniform float sparkle = 0.0;
uniform float micro_amount = 1.0;
uniform float self_light = 0.0;
uniform vec4 hit_color : source_color = vec4(0.5, 0.74, 1.0, 1.0);
uniform float hit_energy = 0.0;

varying vec3 v_obj_pos;
varying vec3 v_world_pos;
varying vec3 v_world_nrm;
varying vec3 v_local_nrm;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float hash13(vec3 p3) {
	p3 = fract(p3 * 0.1031);
	p3 += dot(p3, p3.zyx + 31.32);
	return fract((p3.x + p3.y) * p3.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	float n000 = hash13(i);
	float n100 = hash13(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash13(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash13(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash13(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash13(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash13(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash13(i + vec3(1.0, 1.0, 1.0));
	return mix(
		mix(mix(n000, n100, u.x), mix(n010, n110, u.x), u.y),
		mix(mix(n001, n101, u.x), mix(n011, n111, u.x), u.y),
		u.z);
}

float fbm3(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * noise3(p);
		p = p * 2.03 + vec3(13.1, 7.7, 5.3);
		a *= 0.5;
	}
	return v / 0.875;
}

float fbm2(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 2; i++) {
		v += a * noise3(p);
		p = p * 2.03 + vec3(13.1, 7.7, 5.3);
		a *= 0.5;
	}
	return v / 0.75;
}

// Liefert: x = Fuge (0..1), y = Niete (0..1), z = Platten-Ton (0..1), w = Plattenhöhe (0 am Rand, 1 innen).
vec4 panel_plane(vec2 uv, float seed) {
	vec2 g = uv * panel_scale + vec2(seed * 3.7, seed * 1.9);
	vec2 cell = floor(g);
	vec2 f = fract(g);
	float rnd = hash12(cell + seed * 13.1);
	vec2 d = min(f, 1.0 - f);
	float edge = min(d.x, d.y);
	float seam = 1.0 - smoothstep(0.0, 0.055, edge);
	float plate = smoothstep(0.0, 0.16, edge);
	vec2 rf = abs(f - 0.5) - vec2(0.385);
	float has_rivet = step(0.32, hash12(cell * 1.7 + seed * 5.0 + 2.0));
	float rivet = (1.0 - smoothstep(0.026, 0.072, length(rf))) * has_rivet;
	return vec4(seam, rivet, rnd, plate);
}

vec4 tri_panels(vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(6.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	vec4 a = panel_plane(p.yz, 1.0 + panel_seed);
	vec4 b = panel_plane(p.xz, 2.0 + panel_seed);
	vec4 c = panel_plane(p.xy, 3.0 + panel_seed);
	return a * w.x + b * w.y + c * w.z;
}

void vertex() {
	v_obj_pos = VERTEX;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_local_nrm = NORMAL;
	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 an_local = normalize(v_local_nrm);
	vec3 an_world = normalize(v_world_nrm);
	vec3 p = (world_space ? v_world_pos : v_obj_pos) * detail_scale;

	// --- Rauschfelder mit Abstands-Glättung -----------------------------------
	// pxs = Größe eines Bildpixels in p-Einheiten. Rauschanteile, die kleiner als
	// ein Pixel sind, werden ausgeblendet; sonst flirren sie im Bild (Aliasing).
	float pxs = max(length(dFdx(p)), length(dFdy(p)));
	float w_macro = clamp(1.0 - (pxs * 1.72 - 0.25) * 1.15, 0.0, 1.0);
	float w_stains = clamp(1.0 - (pxs * 4.10 - 0.25) * 1.15, 0.0, 1.0);
	float w_fine = clamp(1.0 - (pxs * 9.3 - 0.25) * 1.15, 0.0, 1.0);
	float w_micro = clamp(1.0 - (pxs * 27.0 - 0.25) * 1.15, 0.0, 1.0);
	float macro = mix(0.5, fbm3(p * 0.78 + vec3(2.3, 5.1, 1.7)), w_macro);
	float stains = mix(0.5, fbm2(p * 2.05 + vec3(8.1, 2.7, 6.3)), w_stains);
	float fine = mix(0.5, noise3(p * 9.3), w_fine);
	float micro = mix(0.5, noise3(p * 27.0), w_micro);

	// --- Plattenraster --------------------------------------------------------
	vec4 pan = vec4(0.0);
	if (panel_scale > 0.001) {
		pan = tri_panels(p, world_space ? an_world : an_local);
		// Sehr kleine Platten (weit weg) ohne Nieten und mit weicheren Fugen zeigen,
		// damit das Raster nicht flimmert.
		float cell_px = 1.0 / max(pxs * panel_scale, 0.0001);
		pan.y *= clamp((cell_px - 6.0) / 12.0, 0.0, 1.0);
		pan.x *= clamp((cell_px - 3.0) / 6.0, 0.0, 1.0);
	}

	// --- Gesteinsschichten / Risse -------------------------------------------
	float band = 0.0;
	float crack = 0.0;
	if (strata > 0.001) {
		float warp = fbm3(p * 0.55 + vec3(4.0, 1.0, 7.0));
		band = 0.5 + 0.5 * sin((p.y * 1.25 + p.x * 0.22 + warp * 1.8) * 6.2831 * 1.35);
		float crack_raw = fbm3(p * 2.6 + vec3(17.0, 3.0, 9.0));
		crack = (1.0 - smoothstep(0.0, 0.055, abs(crack_raw - 0.5))) * clamp(strata, 0.0, 1.0);
		band *= clamp(strata, 0.0, 1.0);
	}

	// --- Grundfarbe -----------------------------------------------------------
	vec3 paint;
	if (use_vertex_color) {
		vec3 vc = vertex_color_srgb ? pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) : COLOR.rgb;
		paint = vc * base_color;
	} else {
		paint = base_color;
	}

	// Farb-Maserung: großflächige Ton- und leichte Farbverschiebung.
	float tint_a = (macro - 0.5) * tint_variation;
	float tint_b = (stains - 0.5) * tint_variation;
	paint *= vec3(1.0 + tint_a, 1.0 + tint_a * 0.55 + tint_b * 0.25, 1.0 + tint_b);
	float grain = (micro - 0.5) * 0.10 * micro_amount;
	paint *= 1.0 + grain;

	// Platten: leicht unterschiedliche Töne, dunkle Fugen, blanke Nieten.
	if (panel_scale > 0.001) {
		paint *= mix(1.0 - 0.14 * panel_strength, 1.0 + 0.13 * panel_strength, pan.z);
		paint *= 1.0 - pan.x * 0.62 * panel_strength;
		paint = mix(paint, wear_tint * 1.15, pan.y * panel_strength * 0.55);
	}

	// Gesteinsschichten einfärben und Risse abdunkeln.
	paint *= mix(1.0 - 0.16 * strata, 1.0 + 0.12 * strata, band);
	paint *= 1.0 - crack * 0.62;

	// --- Schmutz und Verfärbungen --------------------------------------------
	float grime_mask = smoothstep(0.36, 0.78, stains) * clamp(grime, 0.0, 1.0);
	paint = mix(paint, paint * vec3(0.36, 0.38, 0.42) + vec3(0.014, 0.013, 0.012), grime_mask * 0.75);
	// Feine dunkle Sprenkel (Ruß, Schlammspritzer).
	float speck = smoothstep(0.70, 0.86, fine) * smoothstep(0.45, 0.75, stains) * clamp(grime, 0.0, 1.0) * micro_amount;
	paint *= 1.0 - speck * 0.28;

	// --- Abnutzung / abgeplatzte Farbe ---------------------------------------
	float chip = 0.0;
	if (wear > 0.001) {
		float wear_edge = mix(0.92, 0.60, clamp(wear, 0.0, 1.0));
		float chip_src = stains * 0.48 + macro * 0.22 + fine * 0.18 * micro_amount + micro * 0.07 * micro_amount
			+ pan.x * 0.20 * panel_strength + pan.y * 0.14;
		chip = smoothstep(wear_edge, wear_edge + 0.06, chip_src);
		vec3 bare = mix(wear_tint, paint * 1.35 + 0.02, 0.22);
		if (metallic_wear > 0.5) {
			float rust = smoothstep(0.52, 0.86, macro) * chip * 0.45;
			bare = mix(bare, vec3(0.30, 0.16, 0.075), rust);
		}
		paint = mix(paint, bare, chip);
	}

	// --- Frost und Reif -------------------------------------------------------
	float up_w = clamp(an_world.y, 0.0, 1.0);
	float fr_src = macro * 0.50 + stains * 0.24 + fine * 0.16 + up_w * 0.26;
	float fr_mask = smoothstep(0.50, 0.80, fr_src) * clamp(frost, 0.0, 1.0);
	vec3 frost_col = vec3(0.78, 0.87, 0.97);
	paint = mix(paint, frost_col * (0.92 + 0.12 * fine), fr_mask * 0.55);

	// --- Schnee auf nach oben zeigenden Flächen -------------------------------
	float snow_field = up_w + (stains - 0.5) * 0.52 + (macro - 0.5) * 0.22 + (pan.w - 0.5) * 0.10;
	float snow_mask = smoothstep(0.58, 0.88, snow_field) * clamp(snow_amount, 0.0, 1.0);
	vec3 snow_col = vec3(0.93, 0.96, 1.0) * (0.94 + 0.06 * fine);
	paint = mix(paint, snow_col, snow_mask);

	// --- Bodenverschmutzung (Schneematsch am Fuß) -----------------------------
	if (ground_grime > 0.001) {
		float gy = v_world_pos.y + (stains - 0.5) * grime_height * 0.75;
		float ground = clamp(ground_grime, 0.0, 1.0) * (1.0 - smoothstep(0.0, max(grime_height, 0.001), gy));
		vec3 mud = vec3(0.085, 0.11, 0.15) + paint * 0.28;
		paint = mix(paint, mud, ground * 0.78);
	}

	// --- Rauheit und Metallanteil ---------------------------------------------
	float rough = roughness_base + (stains - 0.5) * roughness_variation * 1.6 + (fine - 0.5) * roughness_variation * 0.7 * micro_amount;
	rough = mix(rough, 0.30, chip * metallic_wear);
	rough = mix(rough, 0.80, fr_mask * 0.55);
	rough = mix(rough, 0.94, snow_mask * 0.9);
	rough = mix(rough, 0.96, crack);
	rough = clamp(rough, 0.06, 1.0);
	float metal = metallic_base;
	metal = mix(metal, metallic_wear, chip);
	metal = mix(metal, 0.0, snow_mask);
	metal = mix(metal, 0.0, fr_mask * 0.65);
	metal = clamp(metal, 0.0, 1.0);

	// --- Mikro-Relief (Höhe in Metern, Normalen-Störung über Ableitungen) -----
	float h = (macro - 0.5) * bump_height * 1.6 + (fine - 0.5) * bump_height * 0.55 * micro_amount + (micro - 0.5) * bump_height * 0.22 * micro_amount;
	if (panel_scale > 0.001) {
		h += (pan.w - 1.0) * bump_height * 1.3 * panel_strength + pan.y * bump_height * 0.85 * panel_strength;
	}
	if (strata > 0.001) {
		h += (band - 0.5) * bump_height * 1.8 - crack * bump_height * 2.2;
	}
	h += snow_mask * bump_height * 0.5;
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	vec3 nrm = normalize(NORMAL);
	if (bump_height > 0.00001) {
		vec3 r1 = cross(dpdy, nrm);
		vec3 r2 = cross(nrm, dpdx);
		float det = dot(dpdx, r1);
		vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
		NORMAL = normalize(abs(det) * nrm - grad);
	} else {
		NORMAL = nrm;
	}

	// --- Ausgabe --------------------------------------------------------------
	ALBEDO = paint;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.5;

	vec3 em = paint * self_light;
	// Eiskristall-Funken auf Schnee und Frost.
	if (sparkle > 0.001) {
		vec3 cell = floor(p * 48.0);
		float rnd = hash13(cell);
		vec3 off = vec3(hash13(cell + 1.3), hash13(cell + 4.7), hash13(cell + 9.1)) - 0.5;
		float dotm = smoothstep(0.30, 0.0, length(fract(p * 48.0) - 0.5 - off * 0.45));
		float tw = 0.5 + 0.5 * sin(TIME * (2.0 + rnd * 4.5) + rnd * 60.0);
		float lit = clamp(0.35 + max(snow_mask, fr_mask), 0.0, 1.0);
		// Kleine Funken im Abstand ausblenden (sonst flirren sie als Rauschen).
		float w_sparkle = clamp(1.0 - smoothstep(0.80, 2.20, pxs * 48.0), 0.0, 1.0);
		em += vec3(0.82, 0.92, 1.0) * step(0.90, rnd) * dotm * tw * sparkle * lit * w_sparkle;
	}
	em += hit_color.rgb * hit_energy;
	EMISSION = em;
}
