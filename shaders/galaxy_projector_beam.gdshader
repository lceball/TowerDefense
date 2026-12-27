shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
// Holografischer Projektionsstrahl: additiver Kegel mit Randbetonung, feinen
// Laengsstreifen, wandernden Energiebaendern und weichem Auslauf zum Planeten.

uniform vec3 color : source_color = vec3(0.34, 0.82, 1.0);
uniform float energy = 0.0;
uniform float boost = 1.0;
uniform float beam_height = 4.55;

varying float height_t;
varying vec3 world_normal;
varying vec3 world_pos;

void vertex() {
	height_t = clamp(VERTEX.y / beam_height + 0.5, 0.0, 1.0);
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float nv = abs(dot(normalize(world_normal), normalize(CAMERA_POSITION_WORLD - world_pos)));
	float edge = pow(1.0 - clamp(nv, 0.0, 1.0), 1.2);
	float base = smoothstep(0.0, 0.10, height_t);
	float top_fade = 1.0 - smoothstep(0.60, 1.0, height_t);
	float angle = atan(world_normal.x, world_normal.z);
	float streak = 0.70 + 0.30 * sin(height_t * 120.0 - TIME * 4.2 + sin(angle * 3.0) * 2.0);
	float fine = 0.5 + 0.5 * sin(angle * 24.0 + height_t * 8.0 - TIME * 1.6);
	float band = smoothstep(0.72, 0.985, sin(height_t * 26.0 - TIME * 2.2) * 0.5 + 0.5);
	float alpha = energy * boost * base * top_fade * (0.035 + edge * 0.185 + streak * 0.065 + band * 0.08 + fine * 0.028);
	ALBEDO = color * (0.84 + edge * 0.95 + band * 0.28);
	ALPHA = clamp(alpha, 0.0, 0.52);
}
