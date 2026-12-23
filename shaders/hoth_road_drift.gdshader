shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, shadows_disabled;
// Windverwehter Schneeschleier über der Fahrbahn: feine, quer wehende Schleier und
// feiner Schneestaub. Liegt transparent über IceRoad.
// UV: x = 0..1 über die Breite, y = Meter entlang der Strecke.

uniform vec3 snow_color : source_color = vec3(0.920, 0.962, 1.000);
uniform float strength : hint_range(0.0, 1.0) = 0.34;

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
	float ax = abs(x);
	float warp = fbm(vec2(x * 1.2 + 3.0, y * 0.16)) - 0.5;
	float streak = fbm(vec2((x + warp * 0.55) * 2.8, y * 0.14 + 2.4));
	float wisp = smoothstep(0.58, 0.86, streak);
	float grains = smoothstep(0.72, 0.95, vnoise(vec2(x * 46.0, y * 22.0)));
	float edge = 1.0 - smoothstep(0.58, 0.98, ax);
	float rut = exp(-pow((ax - 0.43) / 0.16, 2.0));
	float mask = (wisp * 0.78 + grains * 0.20) * edge * (1.0 - 0.60 * rut);
	ALBEDO = snow_color;
	ALPHA = clamp(mask * strength, 0.0, 1.0);
	ROUGHNESS = 0.94;
}
