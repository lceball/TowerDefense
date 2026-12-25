shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// Runder Flak-/Explosionsblitz für Himmel und Weltraum: heller Kern, weicher
// additiver Rand. Die Kugel wächst beim Abspielen und wird über die
// Instanz-Transparenz ausgeblendet.

uniform vec4 color : source_color = vec4(1.0, 0.75, 0.50, 1.0);
uniform float intensity = 2.4;

void fragment() {
	float rim = pow(clamp(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 1.6);
	float core = mix(0.35, 1.0, rim);
	ALBEDO = color.rgb * (0.70 + intensity * core);
	ALPHA = clamp((0.35 + 0.65 * core) * color.a, 0.0, 1.0);
}
