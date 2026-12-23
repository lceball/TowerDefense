shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;

// Schlichter Umriss für das Platzierungs-Vorschaumodell: eine schwache, transparente
// Füllung und ein klarer, weicher Rand (Fresnel) in der Statusfarbe. Kein additives
// Blenden und keine Überhelligkeit, damit der Umriss ruhig bleibt und nicht blüht.

uniform vec4 outline_color : source_color = vec4(0.45, 1.0, 0.66, 1.0);
uniform float fill_alpha = 0.15;
uniform float rim_alpha = 0.86;
uniform float rim_power = 1.9;
uniform float rim_darken = 0.78;

void fragment() {
	vec3 normal = normalize(NORMAL);
	vec3 view_dir = normalize(VIEW);
	float facing = clamp(dot(normal, view_dir), 0.0, 1.0);
	float rim = pow(1.0 - facing, rim_power);
	ALBEDO = mix(outline_color.rgb, outline_color.rgb * rim_darken, rim);
	ALPHA = clamp(fill_alpha + rim * rim_alpha, 0.0, 0.94) * outline_color.a;
}
