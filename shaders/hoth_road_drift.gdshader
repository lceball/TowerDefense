shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, shadows_disabled;
// Dünner, windverwehter Schneeschleier über der Fahrbahn (transparente Schicht
// über IceRoad). UV: x = 0..1 über die Breite, y = Meter entlang der Strecke.

uniform vec3 snow_color : source_color = vec3(0.900, 0.950, 1.000);
uniform float strength : hint_range(0.0, 1.0) = 0.30;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float sum = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 3; i++) {
		sum += amp * vnoise(p);
		p = p * 2.07 + vec2(11.7, 5.3);
		amp *= 0.5;
	}
	return sum;
}

void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float y = UV.y;
	float warp = fbm(vec2(x * 1.4 + 2.0, y * 0.30)) - 0.5;
	float streak = fbm(vec2((x + warp * 0.45) * 2.4, y * 0.30 + 5.0));
	float wisp = smoothstep(0.64, 0.90, streak);
	float edge_fade = 1.0 - smoothstep(0.72, 1.0, abs(x));
	ALBEDO = snow_color;
	ALPHA = clamp(wisp * edge_fade * strength, 0.0, 1.0);
	ROUGHNESS = 0.95;
}
