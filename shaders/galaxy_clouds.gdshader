shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, fog_disabled;
// Dezente Wolken-/Dunstschleier ueber der Planetenoberflaeche. Nahtlose 3D-Muster aus
// der Kugelrichtung, nachtseitig abgedunkelt. Farben und Dichte kommen je Planet.

uniform vec3 cloud_color : source_color = vec3(0.86, 0.94, 1.0);
uniform float opacity = 0.0;
uniform float swirl_scale = 1.0;
uniform float coverage = 0.12;
uniform vec3 light_dir = vec3(-0.45, 0.55, 0.70);

varying vec3 local_dir;
varying vec3 world_normal;

void vertex() {
	local_dir = normalize(VERTEX);
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float swirl(vec3 d, float t) {
	float a = sin(d.x * 6.8 * swirl_scale + sin(d.y * 5.2 + t * 0.07) * 1.35 + t * 0.025);
	float b = sin(d.z * 8.4 * swirl_scale - d.y * 3.7 + sin(d.x * 4.1 - t * 0.045) * 1.1);
	float c = sin((d.x + d.z) * 11.0 * swirl_scale + d.y * 7.0 - t * 0.05);
	return a * 0.45 + b * 0.35 + c * 0.20;
}

void fragment() {
	vec3 d = normalize(local_dir);
	// Muster statisch im Planetenraum (kein Zeitdrift): Wolken drehen mit der Kugel
	// starr mit und wandern bei keiner Planetendrehung ueber die Oberflaeche.
	float n = swirl(d, 0.0);
	float cloud = smoothstep(coverage, coverage + 0.60, n);
	float belt = 1.0 - smoothstep(0.55, 0.97, abs(d.y));
	cloud *= 0.52 + 0.48 * belt;
	float lit = smoothstep(-0.32, 0.56, dot(normalize(world_normal), normalize(light_dir)));
	float alpha = cloud * opacity * (0.26 + 0.74 * lit);
	ALBEDO = cloud_color * (0.48 + 0.44 * lit);
	ALPHA = clamp(alpha, 0.0, 0.38);
}
