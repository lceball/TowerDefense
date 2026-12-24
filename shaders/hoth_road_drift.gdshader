shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, shadows_disabled;
// Windverwehter Schneeschleier über der Fahrbahn im Low-Poly-Stil: einzelne
// harte Schneeflecken (Kacheln), die über dem Eis liegen. Liegt transparent über IceRoad.
// UV: x = 0..1 über die Breite, y = Meter entlang der Strecke.

uniform vec3 snow_color : source_color = vec3(0.920, 0.962, 1.000);
uniform float strength : hint_range(0.0, 1.0) = 0.34;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float rut_band(float ax) {
	float d = (ax - 0.43) / 0.155;
	return exp(-d * d);
}

void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float ax = abs(x);
	float lane = floor((x * 0.5 + 0.5) * 6.0);
	float row = floor(UV.y * 0.5 + hash21(vec2(lane, 2.3)) * 2.0);
	float wisp = step(0.60, hash21(vec2(lane, row) + 4.0));
	float edge = 1.0 - step(0.88, ax);
	float rut = smoothstep(0.42, 0.58, rut_band(ax));
	float mask = wisp * edge * (1.0 - 0.75 * rut);
	ALBEDO = snow_color;
	ALPHA = clamp(mask * strength, 0.0, 1.0);
	ROUGHNESS = 0.94;
}
