shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

// Leuchtspur für Meteore und Laserblitze im Weltraum: helle Spitze an der
// lokalen -Z-Seite (Modell zeigt mit -Z in Flugrichtung), weicher Schweif nach +Z.

uniform vec4 color : source_color = vec4(0.80, 0.92, 1.0, 1.0);
uniform float core_boost = 2.4;
uniform float tail_fade = 1.6;

varying float v_along;

void vertex() {
	// VERTEX.z liegt in Modellkoordinaten: -1 = Spitze, +1 = Schweifende.
	v_along = clamp(VERTEX.z, -1.0, 1.0);
}

void fragment() {
	float fade = pow(smoothstep(1.0, -1.0, v_along), tail_fade);
	float fres = pow(clamp(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 1.4);
	float core = mix(fres, 1.0, 0.35);
	ALBEDO = color.rgb * (0.75 + core_boost * fade);
	ALPHA = clamp(fade * (0.30 + 0.70 * core), 0.0, 1.0) * color.a;
}
