shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;
// Wehende Fahne von Echo Base im Low-Poly-Stil: klare, abgestufte Faltenbänder,
// großes Stern-Emblem in der Mitte, helle Hoist- und Saumbänder.
// UV.x: 0 am Mast .. 1 am freien Ende, UV.y: 0 oben .. 1 unten.

uniform vec3 base_color : source_color = vec3(0.50, 0.07, 0.07);
uniform vec3 fold_tint : source_color = vec3(0.74, 0.17, 0.13);
uniform vec3 emblem_color : source_color = vec3(0.88, 0.76, 0.50);
uniform float wave_amp = 0.17;
uniform float wave_speed = 3.4;

varying vec2 fuv;
varying float wave_phase;

void vertex() {
	float hoist = clamp(UV.x, 0.0, 1.0);
	float k = hoist * hoist;
	wave_phase = UV.x * 9.0 - TIME * wave_speed + UV.y * 1.4;
	float w1 = sin(wave_phase) * wave_amp * k;
	float w2 = sin(UV.x * 4.6 - TIME * wave_speed * 0.62 + UV.y * 2.4) * wave_amp * 0.55 * k;
	VERTEX.z += w1 + w2;
	VERTEX.y += sin(UV.x * 6.5 - TIME * wave_speed * 0.8) * 0.06 * k;
	float dw = cos(wave_phase) * 9.0 * wave_amp * k + cos(UV.x * 4.6 - TIME * wave_speed * 0.62 + UV.y * 2.4) * 4.6 * wave_amp * 0.55 * k;
	NORMAL = normalize(vec3(-dw, 0.0, 1.0));
	fuv = UV;
}

void fragment() {
	// Falten als harte Licht- und Schattenbänder, über die Fahne laufend.
	float fold = step(0.0, sin(wave_phase * 0.9 + 0.8));
	float fold2 = step(0.0, sin(fuv.x * 5.6 - TIME * wave_speed * 0.7 + fuv.y * 2.6));
	float shade = fold * 0.58 + fold2 * 0.36;
	vec3 col = mix(base_color, fold_tint, clamp(shade, 0.0, 1.0));
	col = mix(col, base_color * 0.66, (1.0 - fold) * 0.45);

	// Helle Hoist- und Saumbänder (harte Kanten).
	col = mix(col, emblem_color, step(fuv.x, 0.055));
	col = mix(col, emblem_color * 0.92, step(0.945, fuv.y));

	// Großes Emblem: flache goldene Scheibe mit rotem Rautenstern und hellem Kern.
	vec2 e = vec2((fuv.x - 0.56) * 1.8, fuv.y - 0.48);
	float r = length(e);
	float diamond = abs(e.x) + abs(e.y);
	col = mix(col, emblem_color, 1.0 - step(0.30, r));
	col = mix(col, base_color * 0.92, (1.0 - step(0.185, diamond)) * step(r, 0.30));
	col = mix(col, emblem_color, 1.0 - step(0.060, r));

	ALBEDO = col;
	ROUGHNESS = 0.84;
	SPECULAR = 0.28;
	BACKLIGHT = vec3(0.32, 0.10, 0.09);
}
