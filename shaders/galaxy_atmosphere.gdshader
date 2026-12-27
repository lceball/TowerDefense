shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled;
// Atmosphaerenschein um die projizierte Planetenscheibe: Fresnel-Rand mit
// tageslichtseitiger Verstaerkung und weichem Lichthof nach aussen.

uniform vec3 rim_color : source_color = vec3(0.32, 0.70, 1.0);
uniform vec3 light_dir = vec3(-0.45, 0.55, 0.70);
uniform float strength = 0.0;

varying vec3 world_normal;
varying vec3 world_pos;

void vertex() {
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float nv = clamp(dot(normalize(world_normal), normalize(CAMERA_POSITION_WORLD - world_pos)), 0.0, 1.0);
	float rim = pow(1.0 - nv, 3.4);
	float halo = pow(1.0 - nv, 1.7) * 0.22;
	float lit = smoothstep(-0.42, 0.62, dot(normalize(world_normal), normalize(light_dir)));
	float alpha = (rim * 1.20 + halo) * strength * (0.34 + 0.86 * lit);
	ALBEDO = rim_color * (0.48 + 1.05 * lit);
	ALPHA = clamp(alpha, 0.0, 1.0);
}
