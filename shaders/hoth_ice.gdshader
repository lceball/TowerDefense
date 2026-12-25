shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// Eis-Material für Gletschergipfel und Eissplitter im Low-Poly-Stil: klare,
// abgestufte Eisschichten, harte Reifspitze und ein kräftiger Facetten-Rand.
// Kein Rauschen, keine Frakturen, kein Bump – die Facetten kommen aus dem Mesh.
// Vertex-Farbe: rgb = Eiskristall-Farbe (tiefes Blau -> Weiß), a = Höhenanteil (0 Basis .. 1 Spitze).

uniform float rim_strength = 0.34;
uniform float glow_strength = 0.08;
uniform float roughness_base = 0.20;
// Oberflächenmuster: 1 = harter Facetten-Rand, 0 = weicherer, günstigerer Rand ohne Stufe.
uniform float detail = 1.0;

void fragment() {
	vec3 base = COLOR.rgb;
	float height_frac = COLOR.a;

	// Harte Höhenstufen: 4 Eisschichten mit abgestuftem Ton.
	float step_h = floor(height_frac * 4.0 + 0.5) / 4.0;
	vec3 col = base * mix(0.76, 1.16, step_h);

	// Reifspitze: harte helle Kappe an der Spitze.
	float cap = step(0.72, height_frac);
	col = mix(col, vec3(0.86, 0.95, 1.0), cap * 0.60);

	// Kräftiger, harter Frisnel-Rand (Low-Poly-Kanten leuchten).
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.2);
	float rim = fres * 0.75;
	if (detail > 0.5) {
		rim = step(0.42, fres) * 0.55 + fres * 0.45;
	}

	ALBEDO = col;
	ROUGHNESS = clamp(roughness_base + (1.0 - height_frac) * 0.25, 0.05, 1.0);
	SPECULAR = 0.70;
	METALLIC = 0.0;
	EMISSION = mix(vec3(0.05, 0.18, 0.40), vec3(0.40, 0.68, 0.95), step_h) * glow_strength
		+ vec3(0.58, 0.82, 1.0) * rim * rim_strength * (0.55 + 0.45 * height_frac);
	BACKLIGHT = vec3(0.22, 0.42, 0.62) * (0.35 + height_frac * 0.65);
}
