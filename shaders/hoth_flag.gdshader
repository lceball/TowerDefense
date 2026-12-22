shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;
// Wehende Fahne von Echo Base. UV.x: 0 am Mast .. 1 am freien Ende, UV.y: 0 oben .. 1 unten.

uniform vec3 base_color : source_color = vec3(0.76, 0.19, 0.18);
uniform vec3 fold_tint : source_color = vec3(0.92, 0.36, 0.31);
uniform vec3 emblem_color : source_color = vec3(0.96, 0.82, 0.58);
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
	float fold = 0.5 + 0.5 * sin(wave_phase * 0.9 + 0.8);
	float fold2 = 0.5 + 0.5 * sin(fuv.x * 5.2 - TIME * wave_speed * 0.7 + fuv.y * 3.0);
	vec3 col = mix(base_color, fold_tint, clamp(fold * 0.55 + fold2 * 0.25, 0.0, 1.0));
	// Helles Stern-/Feld-Emblem nahe dem Mast.
	vec2 e = vec2((fuv.x - 0.16) * 2.3, fuv.y - 0.5);
	float diamond = abs(e.x) + abs(e.y);
	col = mix(col, emblem_color, 1.0 - smoothstep(0.16, 0.22, diamond));
	// Schmaler heller Saum am freien Ende.
	col = mix(col, emblem_color * 0.9, smoothstep(0.93, 1.0, fuv.x) * 0.35);
	ALBEDO = col;
	ROUGHNESS = 0.84;
	SPECULAR = 0.28;
	BACKLIGHT = vec3(0.32, 0.10, 0.09);
}
