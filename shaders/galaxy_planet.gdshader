shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;
// Facettierte Planetenoberflaeche des Hologramm-Planetensystems.
// Die Farbe kommt je Facette aus den Vertexfarben, die Form aus flachen Normalen.
// Beleuchtung, Atmosphaeren-Rand und Glanz rechnet der Shader selbst: so teilen
// Eis-, Wuesten- und Ozeanwelt denselben klaren Low-Poly-Look mit weicher
// Schattenseite und leuchtendem Rand.

uniform vec3 light_dir = vec3(-0.45, 0.55, 0.70);
uniform vec3 rim_color : source_color = vec3(0.42, 0.76, 1.0);
uniform float rim_strength = 0.55;
uniform float spec_strength = 0.35;
uniform float glow = 0.0;
uniform float brightness = 1.0;

varying vec3 world_normal;
varying vec3 world_pos;

void vertex() {
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 v = normalize(CAMERA_POSITION_WORLD - world_pos);
	vec3 l = normalize(light_dir);
	float ndl = dot(n, l);
	float day = smoothstep(-0.12, 0.58, ndl);
	float hemi = 0.5 + 0.5 * n.y;
	vec3 albedo = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	// Kuehles Umgebungslicht (Himmel oben heller als Boden) plus warme Sonne.
	vec3 ambient = mix(vec3(0.024, 0.040, 0.100), vec3(0.090, 0.145, 0.265), hemi);
	vec3 key = vec3(1.24, 1.17, 1.04);
	vec3 col = albedo * (ambient + key * day * 1.02);
	// Schattenseite bleibt kuehl und lesbar (Hologramm-Grundlicht).
	col += albedo * vec3(0.050, 0.090, 0.225) * (1.0 - day);
	// Atmosphaeren-Rand (Fresnel), tageslichtseitig kraeftiger.
	float ndv = clamp(dot(n, v), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.6);
	float lit_side = 0.32 + 0.68 * smoothstep(-0.35, 0.55, ndl);
	col += rim_color * fres * rim_strength * lit_side;
	// Glanzlicht auf Eis, Wasser und Sand.
	vec3 hv = normalize(l + v);
	float spec = pow(max(dot(n, hv), 0.0), 42.0) * spec_strength * day;
	col += vec3(0.82, 0.93, 1.0) * spec;
	// Dezentes Eigenleuchten des Hologramms.
	col += (albedo * 0.75 + rim_color * 0.25) * glow;
	ALBEDO = col * brightness;
}
