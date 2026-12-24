shader_type spatial;
render_mode unshaded, fog_disabled, cull_back;
// Eisplanet im Weltraum-Hintergrund im Low-Poly-Stil: jede Mesh-Facette hat einen
// eigenen, festen Eiston. Der Planet ist überwiegend helles, facettiertes Eis mit
// ruhiger Abstufung, einzelnen dunkleren Meereis-Facetten, harten Polkappen und
// wenigen hellen Wolkenfacetten. Tag/Nacht entsteht über die Facetten-Normalen
// (harte Stufen je Facette) mit weichem Atmosphärensaum. Wird auch für den Mond genutzt.
//
// Stabilität (Flacker-Fix): Alle Farbentscheidungen (Eiston, Meereis, Fels, Polkappe,
// Wolke) werden ausschließlich aus der objektfesten Facetten-Normalen und der
// objektfesten Position berechnet. Es gibt keine zeitabhängigen Hashes oder
// Schrittfunktionen auf kamerabeweglichen Werten mehr; jede Facette behält ihren Ton
// dauerhaft, auch bei bewegtem Planeten und bewegter Kamera.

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

	// Eiston je Facette: helles, kühles Eis mit deutlicher Blau-Abstufung, damit der
	// Planet auch unter Tonemapping und Glow eisig-blau statt grauweiß liest.
	vec3 ice_pale = mix(ice_light, ice_mid, 0.20);
	vec3 ice_blue = mix(ice_light, ice_mid, 0.58);
	vec3 surf = mix(ice_pale, ice_blue, facet * 0.90);
	// Einzelne tiefere Meereis-Facetten als klare dunkle Akzente (ca. jede zwölfte).
	float sea = step(0.915, facet_b) * clamp(ice_amount, 0.0, 1.0);
	vec3 sea_col = mix(ice_mid * 0.82, ice_deep * 1.6 + ice_mid * 0.36, facet);
	surf = mix(surf, sea_col, sea);
	// Felsfacetten (spärlich; beim Mond ohne Meereis häufiger).
	float rock = step(0.94, hash31(fid + 8.1)) * (1.0 - clamp(ice_amount, 0.0, 1.0) * 0.6);
	surf = mix(surf, rock_color * (0.90 + 0.20 * facet), rock);
	// Polkappen: harte Kante in objektfester Breite, je Facette leicht verschieden.
	float cap = step(0.74, abs(p.y) + (facet - 0.5) * 0.07);
	surf = mix(surf, vec3(0.94, 0.97, 1.0) * (0.94 + 0.06 * facet_b), cap * 0.92);
	// Wolken: wenige feste helle Facetten in Äquatornähe (kein Zeitwechsel).
	float cloud = step(0.94, hash31(fid + 11.3)) * (1.0 - smoothstep(0.30, 0.60, abs(p.y)));
	surf = mix(surf, vec3(0.97, 0.98, 1.0), cloud * 0.55 * clamp(cloud_amount, 0.0, 1.0));

	// Tag/Nacht über die Facetten-Normalen: jede Facette hat einen festen Lichtwert,
	// der Übergang zum Nachtdunkel läuft über weiche Facettenstufen.
	vec3 n = normalize(world_normal);
	vec3 l = normalize(light_dir);
	float ndl = dot(n, l);
	float day = smoothstep(-0.20, 0.28, ndl);
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - world_pos);
	float nv = clamp(dot(n, view_dir), 0.0, 1.0);
	vec3 night = vec3(0.028, 0.042, 0.092) + surf * 0.07;
	vec3 lit = surf * (0.86 + 0.14 * facet_b);
	vec3 col = mix(night, lit, day);
	// Atmosphärensaum: weich und stetig (kein Schwellenwert, der bei Kamerabewegung
	// einzelne Facetten umspringen lässt), kräftig an der Tagseite, dezent nachts.
	float rim = pow(1.0 - nv, 2.6);
	col += rim_color * rim * (0.10 + 0.50 * day);
	// Ganz langsames, stetiges Pulsieren des Saums (rein additiv, farbneutral).
	col += rim_color * rim * 0.05 * (0.5 + 0.5 * sin(TIME * spin_speed * 2.0));
	ALBEDO = col;
}
