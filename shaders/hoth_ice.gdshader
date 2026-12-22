shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// Eis-Material für Gletschergipfel und Eissplitter.
// Vertex-Farbe: rgb = Eiskristall-Farbe (tiefes Blau -> Weiß), a = Höhenanteil (0 Basis .. 1 Spitze).

uniform float rim_strength = 0.50;
uniform float glow_strength = 0.15;
uniform float roughness_base = 0.24;

void fragment() {
	vec3 base = COLOR.rgb;
	float height_frac = COLOR.a;
	ALBEDO = base;
	ROUGHNESS = roughness_base + (1.0 - height_frac) * 0.22;
	SPECULAR = 0.68;
	METALLIC = 0.0;
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 3.0);
	// Kaltes Innenleuchten: unten tiefblau, zur Spitze hin heller; Kanten schimmern.
	EMISSION = mix(vec3(0.05, 0.18, 0.40), vec3(0.40, 0.68, 0.95), height_frac) * glow_strength
		+ vec3(0.58, 0.82, 1.0) * fres * rim_strength;
	// Transluzenz: Licht scheint leicht durch dünne Eisspitzen.
	BACKLIGHT = vec3(0.22, 0.42, 0.62) * (0.35 + height_frac * 0.65);
}
