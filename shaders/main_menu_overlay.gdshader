shader_type canvas_item;
// Hauptmenü-Atmosphäre über der Weltraum-Kulisse: dunkle Vignette, feine horizontale
// Scanlinien (nur im Bildrandbereich sichtbar) und ein kühler Lichthof unten links.
// Läuft einmal pro Frame auf einem bildschirmfüllenden ColorRect, keine Texturen.

uniform float vignette_strength = 0.52;
uniform float scanline_strength = 0.032;
uniform float bottom_haze = 0.22;
uniform vec3 deep_color : source_color = vec3(0.008, 0.020, 0.042);

void fragment() {
	vec2 uv = UV;
	vec2 c = uv - vec2(0.5);
	// Elliptische Vignette: Ecken und Ränder sinken weich ins Dunkle.
	float radius = length(c * vec2(1.02, 1.18));
	float vignette = smoothstep(0.36, 0.86, radius) * vignette_strength;
	// Feine Scanlinien, die zu den Rändern und unten hin ausblenden.
	float scan_wave = step(0.5, fract(uv.y * 360.0));
	float scan_fade = smoothstep(0.0, 0.10, uv.y) * (1.0 - smoothstep(0.90, 1.0, uv.y));
	float scan = scan_wave * scanline_strength * scan_fade;
	// Weicher dunkler Saum am unteren Rand für die Fußzeile.
	float haze = smoothstep(0.80, 1.02, uv.y) * bottom_haze;
	float alpha = clamp(vignette + scan + haze, 0.0, 0.88);
	COLOR = vec4(deep_color, alpha);
}
