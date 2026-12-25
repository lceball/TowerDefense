shader_type spatial;
render_mode unshaded, fog_disabled, cull_back;
// Eisplanet im Weltraum-Hintergrund im Low-Poly-Stil: jede Mesh-Facette hat einen
// eigenen, festen Eiston. Die Farbzonen (helles Eis, tiefes Meereis, Fels, Polkappen,
// Wolkenbänder) entstehen aus glatten Feldern der Facetten-Normalen und liegen deshalb
// in großen, zusammenhängenden Gebieten – keine verstreuten Einzelfacetten. Tag/Nacht
// entsteht über die Facetten-Normalen (harte Stufen je Facette) mit weichem Saum.
// Wird auch für den Mond genutzt.
//
// Stabilität (Flacker-Fix): Alle Farbentscheidungen werden ausschließlich aus der
// objektfesten Facetten-Normalen und der objektfesten Position berechnet. Es gibt keine
// zeitabhängigen Hashes oder Schrittfunktionen auf kamerabeweglichen Werten mehr; jede
// Facette behält ihren Ton dauerhaft.

uniform vec3 light_dir = vec3(-0.55, 0.45, 0.70);
uniform vec3 ice_light : source_color = vec3(0.86, 0.93, 1.0);
uniform vec3 ice_mid : source_color = vec3(0.44, 0.66, 0.90);
uniform vec3 ice_deep : source_color = vec3(0.06, 0.16, 0.36);
uniform vec3 rock_color : source_color = vec3(0.34, 0.40, 0.54);
uniform vec3 rim_color : source_color = vec3(0.40, 0.70, 1.0);
uniform float ice_amount = 1.0;
uniform float cloud_amount = 0.62;
// Bleibt für die Szenenparameter erhalten; die Drehung ist rein kontinuierlich
// (siehe day-Saum unten) und wechselt nie die Farbzuordnung einer Facette.
uniform float spin_speed = 0.012;

varying vec3 obj_pos;
varying vec3 obj_nrm;
varying vec3 world_normal;
varying vec3 world_pos;

float hash31(vec3 p) {
	p = fract(p * vec3(127.1, 311.7, 74.7));
	p += dot(p, p.yzx + 31.3);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	obj_pos = normalize(VERTEX);
	obj_nrm = NORMAL;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 p = normalize(obj_pos);
	vec3 fn = normalize(obj_nrm);

	// Facetten-Kennung: die fein gerundete Facetten-Normale unterscheidet jede
	// Mesh-Fläche (Nachbarflächen liegen mehr als 1/400 auseinander). Sie hängt nur
	// vom Mesh ab, nicht von der Zeit – jede Facette bekommt so zwei feste Werte.
	vec3 fid = floor(fn * 400.0 + 0.5);
	float facet = hash31(fid + 1.7);
	float facet_b = hash31(fid + 5.3);

	// Glatte Zonenfelder aus der Facetten-Normalen: benachbarte Facetten haben ähnliche
	// Normalen und bekommen deshalb zusammenhängende Farbgebiete (Eis, Meereis, Fels).
	float zone_a = sin(fn.x * 2.7 + fn.z * 1.9 + 0.6) * 0.55 + sin(fn.y * 3.4 - fn.x * 1.3 + 1.1) * 0.45;
	float zone_b = sin(fn.y * 4.6 + fn.z * 2.5 + 2.0) * 0.50 + sin(fn.x * 3.3 - fn.y * 1.7 + 0.4) * 0.50;
	float ice_k = clamp(ice_amount, 0.0, 1.0);

	// Eiston je Facette: helles, kühles Eis mit ruhiger Blau-Abstufung.
	vec3 ice_pale = mix(ice_light, ice_mid, 0.16);
	vec3 ice_blue = mix(ice_light, ice_mid, 0.52);
	vec3 surf = mix(ice_pale, ice_blue, clamp(0.38 + zone_a * 0.34 + (facet - 0.5) * 0.16, 0.0, 1.0));

	// Meereis: wenige große, zusammenhängende dunkle Becken statt einzelner Facetten.
	float sea = smoothstep(0.26, 0.42, zone_b) * ice_k;
	vec3 sea_col = mix(ice_mid * 0.86, ice_deep * 1.30 + ice_mid * 0.30, facet);
	surf = mix(surf, sea_col, sea * 0.90);

	// Fels: graue Gebiete in Gruppen (beim Mond häufiger, auf dem Eisplaneten selten).
	float rock_field = zone_a * 0.5 + zone_b * 0.5;
	float rock = smoothstep(0.44, 0.62, rock_field) * (1.0 - ice_k * 0.62);
	surf = mix(surf, rock_color * (0.92 + 0.16 * facet), rock * 0.85);

	// Polkappen: harte Kante in objektfester Breite, je Facette leicht verschieden.
	float cap = step(0.74, abs(p.y) + (facet - 0.5) * 0.07);
	surf = mix(surf, vec3(0.94, 0.97, 1.0) * (0.95 + 0.05 * facet_b), cap * 0.92);

	// Wolken: breite, helle Bänder in Äquatornähe (zusammenhängend, kein Sprenkelmuster).
	float cloud_band = 1.0 - smoothstep(0.24, 0.56, abs(p.y));
	float cloud_field = zone_b * 0.55 - zone_a * 0.45 + 0.5;
	float cloud = smoothstep(0.56, 0.72, cloud_field) * cloud_band * clamp(cloud_amount, 0.0, 1.0);
	surf = mix(surf, vec3(0.97, 0.98, 1.0), cloud * 0.52);

	// Tag/Nacht über die Facetten-Normalen: jede Facette hat einen festen Lichtwert,
	// der Übergang zum Nachtdunkel läuft über weiche Facettenstufen.
	vec3 n = normalize(world_normal);
	vec3 l = normalize(light_dir);
	float ndl = dot(n, l);
	float day = smoothstep(-0.20, 0.28, ndl);
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - world_pos);
	float nv = clamp(dot(n, view_dir), 0.0, 1.0);
	vec3 night = vec3(0.028, 0.042, 0.092) + surf * 0.07;
	vec3 lit = surf * (0.90 + 0.10 * facet_b);
	vec3 col = mix(night, lit, day);
	// Atmosphärensaum: weich und stetig (kein Schwellenwert, der bei Kamerabewegung
	// einzelne Facetten umspringen lässt), kräftig an der Tagseite, dezent nachts.
	float rim = pow(1.0 - nv, 2.6);
	col += rim_color * rim * (0.10 + 0.50 * day);
	// Ganz langsames, stetiges Pulsieren des Saums (rein additiv, farbneutral).
	col += rim_color * rim * 0.05 * (0.5 + 0.5 * sin(TIME * spin_speed * 2.0));
	ALBEDO = col;
}
