shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// Eis-Material für Gletschergipfel und Eissplitter im Low-Poly-Stil: klare,
// abgestufte Eisschichten, harte Reifspitze, ein kräftiger Facetten-Rand und
// feine innere Bruchlinien (prozedurale Zellkanten in Objektkoordinaten).
// Die Facetten kommen aus dem Mesh.
// Vertex-Farbe: rgb = Eiskristall-Farbe (tiefes Blau -> Weiß), a = Höhenanteil (0 Basis .. 1 Spitze).

uniform float rim_strength = 0.34;
uniform float glow_strength = 0.08;
uniform float roughness_base = 0.20;

varying vec3 v_pos;

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	v_pos = VERTEX;
}

void fragment() {
	vec3 base = COLOR.rgb;
	float height_frac = COLOR.a;

	// Harte Höhenstufen: 4 Eisschichten mit abgestuftem Ton.
	float step_h = floor(height_frac * 4.0 + 0.5) / 4.0;
	vec3 col = base * mix(0.76, 1.16, step_h);

	// Reifspitze: harte helle Kappe an der Spitze.
	float cap = step(0.72, height_frac);
	col = mix(col, vec3(0.86, 0.95, 1.0), cap * 0.60);

	// Inneres Eisgefüge: feine Bruchlinien als Zellkanten in Objektkoordinaten,
	// nach oben hin schwächer und mit der Entfernung ausgeblendet.
	vec3 gp = v_pos * 0.62;
	vec3 gw = fwidth(gp);
	vec3 gd = abs(fract(gp) - 0.5);
	vec3 gl = 1.0 - smoothstep(vec3(0.0), gw * 1.6 + 0.030, 0.5 - gd);
	float crack = max(max(gl.x * gl.y, gl.y * gl.z), gl.x * gl.z);
	float cfade = clamp(1.0 - (max(max(gw.x, gw.y), gw.z) - 0.10) * 2.4, 0.0, 1.0);
	crack *= cfade * (1.0 - cap * 0.55);
	col = mix(col, col * vec3(0.58, 0.72, 0.90), crack * 0.40);

	// Kräftiger, harter Frisnel-Rand (Low-Poly-Kanten leuchten).
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.2);
	float rim = step(0.42, fres) * 0.55 + fres * 0.45;

	ALBEDO = col;
	ROUGHNESS = clamp(roughness_base + (1.0 - height_frac) * 0.25 - crack * 0.08, 0.05, 1.0);
	SPECULAR = 0.70;
	METALLIC = 0.0;
	EMISSION = mix(vec3(0.05, 0.18, 0.40), vec3(0.40, 0.68, 0.95), step_h) * glow_strength
		+ vec3(0.58, 0.82, 1.0) * rim * rim_strength * (0.55 + 0.45 * height_frac)
		+ vec3(0.50, 0.78, 1.0) * crack * 0.10 * (0.4 + 0.6 * height_frac);
	BACKLIGHT = vec3(0.22, 0.42, 0.62) * (0.35 + height_frac * 0.65);
}
