// hardsurface.gdshaderinc – gemeinsames Low-Poly-Material für feste Oberflächen.
// Die Form kommt aus dem facettierten Mesh; der Shader malt klare, abgestufte
// Farbflächen und gibt ihnen Tiefe mit prozeduralen Mitteln (keine Texturen):
//   * grobe, feste Farbkacheln je Oberfläche (Facetten-Malstil)
//   * feine Körnung (micro_amount) als Ton- und Rauheitsvariation
//   * Plattenfugen und Körnung als Normalen-Relief (bump_height)
//   * Plattenraster mit harten Tonwechseln und dunklen Fugen (panel_scale > 0)
//   * Gesteinsschichten / Planken als harte, leicht gewellte Bänder (strata > 0)
//   * abgeplatzte Farbe (wear) legt Metall frei (metallic_wear), Schmutzflächen (grime), Frost (frost)
//   * Kanten-Verdeckung (AO) in Fugen und am verschmutzten Fuß
//   * Schneekappen mit harter, chunkiger Kante auf nach oben zeigenden Flächen
//   * Schneematsch am Fuß (ground_grime), Funken auf Schnee (sparkle)
//   * Trefferblitz / Eigenglühen (hit_color, hit_energy, self_light)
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
// Low-Poly-Malstil für Figuren (neutral 0 = bisheriges Verhalten):
// facet_tint  = gestufte Tonverschiebung je Dreiecksfläche (fester Farbton pro Facette)
// facet_edge  = helle Kante entlang der Facettengrenzen (faded mit der Entfernung aus)
// facet_chip  = harte Lackabplatzer auf einzelnen Facetten (Anteil 0..1)
// facet_chip_color = Farbe der abgeplatzten Stellen
uniform float facet_tint = 0.0;
uniform float facet_edge = 0.0;
uniform float facet_chip = 0.0;
uniform vec3 facet_chip_color : source_color = vec3(0.28, 0.31, 0.37);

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

// Weiches Wert-Rauschen (2D) für die feine Körnung.
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	v_obj_pos = VERTEX;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_local_nrm = NORMAL;
	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// Harte Plattenzelle in einer Projektionsebene.
// Liefert: x = Fuge (0..1), y = Platten-Ton (0..1), z = Zellindex.
vec3 panel_cell(vec2 uv, float seed, float cell_px) {
	vec2 g = uv * panel_scale + vec2(seed * 3.7, seed * 1.9);
	vec2 cell = floor(g);
	vec2 f = fract(g);
	float rnd = hash12(cell + seed * 13.1);
	// Sehr kleine Platten (weit weg) blenden die Fugen aus, damit nichts flimmert.
	float fade = clamp((cell_px - 3.0) / 6.0, 0.0, 1.0);
	vec2 d = min(f, 1.0 - f);
	float seam = (1.0 - smoothstep(0.0, 0.07, min(d.x, d.y))) * fade;
	return vec3(seam, rnd, cell.x + cell.y);
}

void fragment() {
	vec3 an_local = normalize(v_local_nrm);
	vec3 an_world = normalize(v_world_nrm);
	vec3 p = (world_space ? v_world_pos : v_obj_pos) * detail_scale;
	// pxs = Größe eines Bildpixels in p-Einheiten; blendet zu kleine Muster aus.
	float pxs = max(length(dFdx(p)), length(dFdy(p)));

	// --- Grundfarbe ------------------------------------------------------------
	vec3 paint;
	if (use_vertex_color) {
		vec3 vc = vertex_color_srgb ? pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) : COLOR.rgb;
		paint = vc * base_color;
	} else {
		paint = base_color;
	}

	// --- Low-Poly-Facetten: fester Ton, Lackabplatzer und harte Kanten je Dreiecksfläche ---
	// dFdx/dFdy der Objektposition sind innerhalb einer flachen Fläche konstant; Normale
	// und Ebenenabstand ergeben zusammen eine Kennung je Facette. Der Objektraum haelt
	// die Kennung fest am Modell: laufende Truppen, drehende Tuerme und Jäger behalten
	// ihren Facettenton, statt beim Bewegen zwischen den Toenen zu flimmern.
	vec3 op = v_obj_pos * detail_scale;
	vec3 fn_raw = cross(dFdx(op), dFdy(op));
	float fn_len = length(fn_raw);
	vec3 fn = fn_len > 1e-12 ? fn_raw / fn_len : vec3(0.0, 1.0, 0.0);
	float fplane = dot(op, fn);
	// Quantisieren: minimale Gleitkomma-Unterschiede je Pixel wuerden sonst vom Hash
	// zu Pixelrauschen verstaerkt. So bleibt die Kennung je Facette exakt konstant.
	vec3 fnq = round(fn * 64.0) / 64.0;
	float fpq = round(fplane * 256.0) / 256.0;
	float fh1 = hash13(fnq * 23.17 + vec3(fpq * 7.31, fpq * 3.17 + 0.5, fpq * 11.9 + 1.5));
	if (facet_tint > 0.001) {
		// Vier abgestufte Töne (dunkel, etwas dunkel, etwas hell, hell) je Facette.
		// Leicht nach unten versetzt, damit helle Rüstungen auf Schnee nicht ausbrennen
		// und die dunkleren Facetten die Form tragen.
		float lvl = floor(min(fh1, 0.999) * 4.0) / 3.0 - 0.60;
		paint *= 1.0 + lvl * facet_tint * 2.0;
	}

	// --- Grobe Farbkacheln: jede 3D-Zelle bekommt einen festen, abgestuften Ton --
	float block = max(panel_scale > 0.001 ? panel_scale : 1.25, 0.02);
	vec3 q = floor(p * block + vec3(panel_seed * 0.37, panel_seed * 0.61, panel_seed * 0.23));
	float patch = hash13(q + floor(an_local * 2.0 + 0.5));
	float patch_fade = clamp(1.0 - (pxs * block - 0.35) * 0.9, 0.0, 1.0);
	patch = mix(0.5, patch, patch_fade);
	float qtone = floor(min(patch, 0.999) * 4.0) / 3.0 - 0.5;
	paint *= 1.0 + qtone * tint_variation * 1.6;

	// --- Plattenraster: harte Tonwechsel und dunkle Fugen pro Platte -----------
	// Triplanar-Gewichte einmal berechnen: Plattenraster, Körnung und Relief nutzen sie.
	vec3 an = world_space ? an_world : an_local;
	vec3 w = pow(abs(an), vec3(8.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	float seam = 0.0;
	if (panel_scale > 0.001) {
		float cell_px = 1.0 / max(pxs * panel_scale, 0.0001);
		vec3 a = panel_cell(p.yz, 1.0 + panel_seed, cell_px);
		vec3 b = panel_cell(p.xz, 2.0 + panel_seed, cell_px);
		vec3 c = panel_cell(p.xy, 3.0 + panel_seed, cell_px);
		vec3 pan = a * w.x + b * w.y + c * w.z;
		float pr = floor(min(pan.y, 0.999) * 3.0) / 2.0 - 0.5;
		paint *= 1.0 + pr * 0.30 * panel_strength;
		seam = pan.x;
		paint *= 1.0 - seam * 0.55 * panel_strength;
	}

	// --- Gesteinsschichten / Planken: harte, leicht gewellte Bänder --------------
	float band = 0.0;
	if (strata > 0.001) {
		float wob = (hash12(floor(p.xz * 1.3 + panel_seed)) - 0.5) * 0.8;
		float bh = p.y * 3.0 + p.x * 0.30 + wob;
		float band_id = floor(bh);
		band = step(0.5, hash12(vec2(band_id, 7.3 + panel_seed)));
		float cr = clamp(strata, 0.0, 1.0);
		paint *= mix(1.0 - 0.20 * cr, 1.0 + 0.14 * cr, band);
		float fj = 1.0 - smoothstep(0.0, 0.10, abs(fract(bh) - 0.5));
		paint *= 1.0 - fj * 0.22 * cr;
	}

	// --- Abnutzung: abgeplatzte Farbe in harten Flecken --------------------------
	float chip = 0.0;
	if (wear > 0.001) {
		float wr = clamp(wear, 0.0, 1.0);
		float chip_rnd = hash13(q + vec3(17.0, 3.0, 9.0));
		float chip_amt = wr * (0.16 + seam * 0.30 + (panel_scale > 0.001 ? 0.08 : 0.0));
		chip = step(1.0 - chip_amt, chip_rnd);
		vec3 bare = mix(wear_tint, paint * 1.25 + 0.02, 0.25);
		paint = mix(paint, bare, chip * 0.75);
	}

	// --- Feine Körnung: zwei Noise-Oktaven in Projektionsachsen ------------------
	float micro = 0.0;
	if (micro_amount > 0.001) {
		float mfade = clamp(1.0 - (pxs * 41.0 - 0.35) * 0.8, 0.0, 1.0);
		float m1 = vnoise(p.yz * 19.0) * w.x + vnoise(p.xz * 19.0) * w.y + vnoise(p.xy * 19.0) * w.z;
		float m2 = vnoise(p.yz * 41.0) * w.x + vnoise(p.xz * 41.0) * w.y + vnoise(p.xy * 41.0) * w.z;
		micro = ((m1 * 0.62 + m2 * 0.38) - 0.5) * clamp(micro_amount, 0.0, 1.5) * mfade;
		paint *= 1.0 + micro * 0.20;
	}

	// --- Schmutz: dunkle Flächen, unten stärker ---------------------------------
	if (grime > 0.001) {
		float gm = clamp(grime, 0.0, 1.0);
		float blot = step(1.0 - gm * 0.28, hash13(q * 0.71 + 11.0));
		float low = 1.0 - smoothstep(0.0, max(grime_height, 0.001), v_world_pos.y + 0.2);
		paint = mix(paint, paint * vec3(0.58, 0.62, 0.70) + vec3(0.02, 0.025, 0.035), blot * gm * (0.25 + 0.35 * low));
	}

	// --- Frost: helle Eiskacheln auf oberen Flächen ------------------------------
	float up_w = clamp(an_world.y, 0.0, 1.0);
	if (frost > 0.001) {
		float fr = clamp(frost, 0.0, 1.0);
		float fr_cell = step(1.0 - fr * 0.32, hash13(q + 23.0)) * step(0.15, up_w);
		paint = mix(paint, vec3(0.80, 0.89, 0.98), fr_cell * 0.55);
	}

	// --- Schneekappen: harte, chunkige Kante auf nach oben zeigenden Flächen -----
	float snow_mask = 0.0;
	if (snow_amount > 0.001) {
		float sa = clamp(snow_amount, 0.0, 1.0);
		float cap = hash13(q + 31.0);
		float th = 0.86 - sa * 0.34;
		snow_mask = step(th, up_w + (cap - 0.5) * 0.18) * sa;
	}
	float snow_tone = 0.94 + 0.06 * step(0.5, hash13(q + 41.0));
	paint = mix(paint, vec3(0.93, 0.965, 1.0) * snow_tone, snow_mask);

	// --- Lackabplatzer: harte Facetten-Inseln auf unverschneiter Fläche -----------
	// Sitzen in einzelnen groben Zellen: dort platzen mehrere benachbarte Facetten ab
	// (Lackschaden-Insel), der Rest bleibt sauber (kein Sprenkelmuster). Schnee deckt sie zu.
	if (facet_chip > 0.001) {
		float cc = clamp(facet_chip, 0.0, 1.0);
		vec3 cq = floor(v_obj_pos * 1.4 + vec3(panel_seed * 0.53 + 5.0, panel_seed * 0.29 + 1.0, panel_seed * 0.71 + 9.0));
		float zone = step(1.0 - cc * 0.16, hash13(cq + 7.0));
		float fh2 = hash13(fnq * 31.7 + vec3(fpq * 9.13 + 4.0, fpq * 5.30 + 7.0, fpq * 2.90 + 2.0));
		float chip_f = zone * step(0.22, fh2) * (1.0 - snow_mask);
		vec3 bare = facet_chip_color.rgb * (0.86 + 0.28 * fh1);
		paint = mix(paint, mix(bare, paint, 0.16), chip_f * 0.86);
	}

	// --- Schneematsch am Fuß -----------------------------------------------------
	float gg = 0.0;
	if (ground_grime > 0.001) {
		float gy = v_world_pos.y + (hash13(q + 51.0) - 0.5) * 0.25;
		float g = clamp(ground_grime, 0.0, 1.0) * (1.0 - smoothstep(0.0, max(grime_height, 0.001), gy));
		gg = g;
		paint = mix(paint, paint * 0.45 + vec3(0.07, 0.10, 0.15), g * 0.70);
	}

	// --- Helle Facettenkante: 1-Pixel-Linie an Facettengrenzen, mit Abstand ausgeblendet ---
	if (facet_edge > 0.001) {
		float fe = clamp((length(dFdx(an_world)) + length(dFdy(an_world))) * 1.6, 0.0, 1.0);
		fe *= clamp(1.0 - pxs * 26.0, 0.0, 1.0);
		paint = mix(paint, paint * 1.14 + vec3(0.015, 0.018, 0.022), fe * clamp(facet_edge, 0.0, 1.0));
	}

	// --- Ausgabe ----------------------------------------------------------------
	float rq = hash13(q + 61.0);
	float rough = clamp(roughness_base + (rq - 0.5) * roughness_variation, 0.05, 1.0);
	rough = clamp(rough + micro * 0.30, 0.05, 1.0);
	rough = mix(rough, 0.9, snow_mask * 0.9);
	rough = mix(rough, 0.95, seam * 0.5 * panel_strength);
	float metal = clamp(metallic_base, 0.0, 1.0);
	// Abgeplatzte Farbe legt blankes Metall frei.
	metal = mix(metal, 1.0, clamp(chip * metallic_wear, 0.0, 1.0));
	metal = mix(metal, 0.0, snow_mask);
	ALBEDO = paint;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.5;
	// Kanten-Verdeckung: Fugen und Schneematsch am Fuß dunkeln die Umgebung ab.
	AO = clamp(1.0 - seam * 0.45 * panel_strength - gg * 0.30, 0.35, 1.0);
	// Fugen und Körnung als Normalen-Relief (Bildschirm-Ableitungen, keine UV nötig).
	if (bump_height > 0.0005) {
		float bfade = clamp(1.0 - pxs * 16.0, 0.0, 1.0);
		float hgt = (-seam * 0.75 * panel_strength + micro * 0.55) * bump_height * bfade;
		vec3 dpdx = dFdx(VERTEX);
		vec3 dpdy = dFdy(VERTEX);
		vec3 r1 = cross(dpdy, NORMAL);
		vec3 r2 = cross(NORMAL, dpdx);
		float det = dot(dpdx, r1);
		vec3 grad = sign(det) * (dFdx(hgt) * r1 + dFdy(hgt) * r2);
		NORMAL = normalize(abs(det) * NORMAL - grad);
	}

	vec3 em = paint * self_light;
	// Eiskristall-Funken auf Schneekappen.
	if (sparkle > 0.001 && snow_mask > 0.05) {
		vec3 sc = floor(p * 28.0);
		float sr = hash13(sc + panel_seed);
		float tw = 0.5 + 0.5 * sin(TIME * (2.0 + sr * 4.0) + sr * 60.0);
		float w_sp = clamp(1.0 - (pxs * 28.0 - 0.5) * 0.8, 0.0, 1.0);
		em += vec3(0.85, 0.94, 1.0) * step(0.93, sr) * tw * sparkle * snow_mask * w_sp;
	}
	em += hit_color.rgb * hit_energy;
	EMISSION = em;
}
