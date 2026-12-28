shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled;
// Schmaler Atmosphaerenschein am Planetenrand: additiver Fresnel-Saum auf einer
// knapp ueber der Oberflaeche liegenden Schale. Kein grosser transparenter Ballon:
// der Saum liegt dicht am Planeten und leuchtet auf der Tagseite kraeftiger.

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
	vec3 n = normalize(world_normal);
	vec3 v = normalize(CAMERA_POSITION_WORLD - world_pos);
	float nv = clamp(dot(n, v), 0.0, 1.0);
	float rim = pow(1.0 - nv, 3.0);
	float halo = pow(1.0 - nv, 1.6) * 0.10;
	float lit = smoothstep(-0.42, 0.62, dot(n, normalize(light_dir)));
	float visibility = 0.30 + 0.86 * lit;
	ALBEDO = rim_color * (0.55 + 0.95 * lit);
	ALPHA = clamp((rim * 1.15 + halo) * strength * visibility, 0.0, 1.0);
}
