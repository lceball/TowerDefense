shader_type canvas_item;
render_mode unshaded;
// Praemium-Kommandozentrale: tiefes Nachtblau, entfernte Nebelschleier, mehrschichtiges
// Sternenfeld, weicher Lichtkegel hinter der Projektion, perspektivischer Konsolenboden
// mit konzentrischen Holo-Ringen, feine Scanlinien, Vignette. 2D hinter dem 3D-Viewport.

uniform float energy = 1.0;
uniform float warm_shift = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float star_layer(vec2 p, float scale, float threshold, float size_mix) {
	vec2 cell = floor(p * scale);
	vec2 local = fract(p * scale) - 0.5;
	float seed = hash21(cell);
	vec2 offset = (vec2(hash21(cell + 17.1), hash21(cell + 31.7)) - 0.5) * 0.66;
	float radius = mix(0.018, size_mix, hash21(cell + 5.3));
	float d = length(local - offset);
	float star = smoothstep(radius, 0.0, d) * step(threshold, seed);
	float twinkle = 0.76 + 0.24 * sin(TIME * (0.35 + seed * 1.8) + seed * 40.0);
	return star * twinkle;
}

float grid_line(float coord, float thickness) {
	float f = abs(fract(coord) - 0.5);
	float w = max(fwidth(coord), 0.0001);
	return 1.0 - smoothstep(0.0, thickness * w, f);
}

void fragment() {
	vec2 uv = UV;
	vec2 p = (uv - 0.5) * vec2(1.777, 1.0);
	// Tiefenverlauf: fast schwarzes Blau oben, etwas hellere Console unten.
	vec3 col = mix(vec3(0.006, 0.014, 0.030), vec3(0.012, 0.030, 0.058), smoothstep(0.05, 0.98, uv.y));
	// Dezenter warmer Horizontschimmer rechts unten (Gegenlicht zur kuehlen Projektion).
	float warm = exp(-dot(p - vec2(0.62, 0.36), p - vec2(0.62, 0.36)) * 5.2);
	col += vec3(0.15, 0.075, 0.028) * warm * (0.34 + 0.25 * warm_shift);

	// Zwei weite Nebelbaender (gewellt, sehr weich).
	float neb1 = exp(-pow((p.y + 0.05 + 0.16 * sin(p.x * 2.2 + 0.6)) * 2.7, 2.0) - pow((p.x + 0.35) * 1.1, 2.0));
	col += vec3(0.020, 0.075, 0.150) * neb1 * 0.62;
	float neb2 = exp(-pow((p.y - 0.16 - 0.10 * sin(p.x * 3.1 - 1.0)) * 3.4, 2.0) - pow((p.x - 0.42) * 1.3, 2.0));
	col += vec3(0.070, 0.028, 0.105) * neb2 * 0.46;

	// Weicher vertikaler Lichtkegel hinter der Planetenprojektion (Zentrum leicht links).
	vec2 c = vec2(uv.x - 0.452, uv.y - 0.42);
	float core = exp(-dot(c * vec2(2.6, 2.1), c * vec2(2.6, 2.1)));
	col += vec3(0.035, 0.130, 0.215) * core * 0.80;
	float cone = exp(-pow((uv.x - 0.452) * 5.2, 2.0) / max(uv.y, 0.22)) * smoothstep(0.10, 0.92, uv.y);
	col += vec3(0.018, 0.085, 0.150) * cone * 0.36;

	// Sternenfeld in drei Tiefen.
	vec2 sp = vec2(uv.x * 1.777, uv.y);
	col += vec3(0.62, 0.80, 1.0) * star_layer(sp, 27.0, 0.935, 0.060) * 0.90;
	col += vec3(0.78, 0.88, 1.0) * star_layer(sp + 3.7, 56.0, 0.962, 0.048) * 0.64;
	col += vec3(0.50, 0.74, 1.0) * star_layer(sp + 9.1, 102.0, 0.976, 0.036) * 0.42;
	// Einige warme Sterne als Akzent.
	vec2 warm_cell = floor(sp * 19.0);
	float warm_seed = hash21(warm_cell + 41.3);
	float warm_star = smoothstep(0.055, 0.0, length(fract(sp * 19.0) - 0.5 - vec2(hash21(warm_cell + 7.7), hash21(warm_cell + 13.1)) * 0.62));
	col += vec3(1.0, 0.78, 0.52) * warm_star * step(0.986, warm_seed) * 0.85;

	// Perspektivischer Konsolenboden mit konzentrischen Ringen (unterer Bereich).
	float floor_mask = smoothstep(0.57, 0.98, uv.y);
	if (floor_mask > 0.001) {
		// Horizont bei uv.y ~ 0.58; Tiefe perspektivisch.
		float horizon = 0.58;
		float dy = max(uv.y - horizon, 0.035);
		vec2 fuv = vec2((uv.x - 0.5) / dy, 1.0 / dy);
		// Boden-Linienraster (sehr dezent).
		float gx = grid_line(fuv.x * 1.25, 1.0);
		float gz = grid_line(fuv.y * 0.78, 1.0);
		float lines = max(gx * 0.55, gz * 0.55);
		col += vec3(0.055, 0.190, 0.300) * lines * floor_mask * 0.30;
		// Konzentrische Projektionsringe um den Projektor (Bildschirm unten mittig).
		vec2 dc = vec2((uv.x - 0.452) * 1.777, (uv.y - 0.815) * 1.05);
		float rad = length(dc);
		float ring_a = 1.0 - smoothstep(0.0, 0.006, abs(rad - 0.36));
		float ring_b = 1.0 - smoothstep(0.0, 0.004, abs(rad - 0.46));
		float ring_c = 1.0 - smoothstep(0.0, 0.003, abs(rad - 0.58));
		float ring_glow = exp(-pow((rad - 0.40) * 5.5, 2.0));
		float rings = ring_a * 0.75 + ring_b * 0.45 + ring_c * 0.22;
		col += vec3(0.10, 0.36, 0.52) * rings * floor_mask * 0.55;
		col += vec3(0.04, 0.16, 0.26) * ring_glow * floor_mask * 0.40;
	}

	// Feine horizontale Scanstruktur + weiche Vignette + Dithering.
	col *= 0.972 + 0.028 * sin(uv.y * 1420.0);
	float sweep = smoothstep(0.985, 1.0, sin(uv.y * 8.0 - TIME * 0.35));
	col += vec3(0.06, 0.16, 0.22) * sweep * 0.045;
	float vig = smoothstep(0.48, 1.18, length(p * vec2(0.84, 1.02)));
	col *= 1.0 - 0.66 * vig;
	float n = (hash21(uv * 917.3 + fract(TIME) * 0.0) - 0.5) * 0.012;
	col += vec3(n);
	COLOR = vec4(max(col, vec3(0.0)) * energy, 1.0);
}
