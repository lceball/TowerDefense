shader_type spatial;
// Holografischer Kampagnenweg auf der Planetenoberflaeche.
// Tiefentest aktiv: die Kugel verdeckt rueckseitige Segmente. Kein Tiefenschreiben.
// Normales Alpha-Blending statt additiv: auf der hellen Eiswelt bleiben die
// Routenfarben (abgeschlossen / aktiv / gesperrt) klar unterscheidbar, statt im
// blau-weissen Untergrund auszubleichen. Holografischen Charakter liefern die
// helle Kernlinie, weiche Kanten und die laufenden Energieimpulse.
render_mode unshaded, cull_disabled, depth_draw_never;

uniform vec4 route_color : source_color = vec4(0.20, 0.55, 1.0, 1.0);
uniform float energy = 0.5;
uniform float flow_speed = 0.55;
uniform float pulse_scale = 3.6;
uniform float pulse_strength = 0.65;
uniform float time_offset = 0.0;

void fragment() {
	float across = UV.y * 2.0 - 1.0;
	float edge = pow(clamp(1.0 - abs(across), 0.0, 1.0), 1.35);
	// Weicher Schein am Bandrand plus helle Mittellinie.
	float core = smoothstep(0.55, 0.95, edge);
	float base_line = edge * 0.62 + core * 0.30;
	// Gerichtete Energieimpulse, die entlang des Weges laufen.
	float travel = fract(UV.x * pulse_scale - TIME * flow_speed + time_offset);
	float pulse = smoothstep(0.0, 0.06, travel) * (1.0 - smoothstep(0.06, 0.30, travel));
	float dash = smoothstep(0.86, 0.93, travel) * (1.0 - smoothstep(0.96, 1.0, travel));
	float line = base_line + (pulse * 0.90 + dash * 0.35) * edge * pulse_strength;
	float boost = COLOR.a;
	vec3 rgb = route_color.rgb * (0.72 + 0.55 * core) + vec3(1.0) * (pulse * 0.30 + dash * 0.12) * edge;
	ALBEDO = rgb * (0.65 + 0.35 * boost);
	ALPHA = clamp(line * energy * boost, 0.0, 1.0);
}
