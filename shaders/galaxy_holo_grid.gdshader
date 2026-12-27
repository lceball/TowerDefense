shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled;
// Holografisches Koordinatenraster ueber der Planetenoberflaeche: Breiten-/Laengengrade,
// feine Zwischenlinien, wanderndes Scanband und kantenbetonter Rand. Additiv und dezent,
// damit die Oberflaeche sichtbar bleibt. Farbe je Planet (Eis, Bernstein, Tuerkis).

uniform vec3 color : source_color = vec3(0.37, 0.84, 1.0);
uniform float strength = 0.0;
uniform float density = 1.0;
uniform vec3 light_dir = vec3(-0.45, 0.55, 0.70);

varying vec3 local_dir;
varying vec3 world_normal;
varying vec3 world_pos;

void vertex() {
	local_dir = normalize(VERTEX);
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 d = normalize(local_dir);
	float lon = atan(d.x, d.z) / 6.2831853 + 0.5;
	float lat = asin(clamp(d.y, -1.0, 1.0)) / 3.14159265 + 0.5;
	float lon_line = abs(fract(lon * 24.0 * density + 0.5) - 0.5) / max(fwidth(lon * 24.0 * density), 0.0001);
	float lat_line = abs(fract(lat * 12.0 * density + 0.5) - 0.5) / max(fwidth(lat * 12.0 * density), 0.0001);
	float major = 1.0 - smoothstep(0.0, 1.25, min(lon_line, lat_line));
	// Feines Zwischenraster (nur an der beleuchteten Seite sichtbar).
	float lon_minor = abs(fract(lon * 72.0 * density + 0.5) - 0.5) / max(fwidth(lon * 72.0 * density), 0.0001);
	float lat_minor = abs(fract(lat * 36.0 * density + 0.5) - 0.5) / max(fwidth(lat * 36.0 * density), 0.0001);
	float minor = 1.0 - smoothstep(0.0, 1.0, min(lon_minor, lat_minor));
	float scan = smoothstep(0.88, 0.995, sin(lat * 48.0 - TIME * 0.95 + sin(lon * 12.566) * 0.6));
	float sweep = 1.0 - smoothstep(0.0, 0.038, abs(fract(lat - TIME * 0.055) - 0.5));
	float nv = clamp(dot(normalize(world_normal), normalize(CAMERA_POSITION_WORLD - world_pos)), 0.0, 1.0);
	float limb = pow(1.0 - nv, 2.6) * 0.72;
	float lit = smoothstep(-0.30, 0.62, dot(normalize(world_normal), normalize(light_dir)));
	float visibility = 0.45 + 0.55 * lit;
	float alpha = (major * 0.30 + minor * 0.075 + scan * 0.10 + sweep * 0.16 + limb * 0.62) * strength * visibility;
	ALBEDO = color * (0.70 + 0.55 * limb + 0.22 * lit);
	ALPHA = clamp(alpha, 0.0, 0.58);
}
