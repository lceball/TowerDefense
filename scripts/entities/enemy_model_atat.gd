class_name EnemyModelAtAt
extends RefCounted
## AT-AT-Modell (ca. 5,5 m lang, 3,3 m hoch) im Low-Poly-Stil: schwerer vierbeiniger
## Läufer mit facettiertem Panzerrumpf (drei Segmente, verjüngte Front), Seitenschürzen
## mit dunklen Einsätzen, Schneehäufchen auf dem Dach, Heckmotor mit zwei glühenden
## Düsen, Balghals, facettiertem Kopf mit Sichtschlitz, roten Augen, Backenkanonen,
## schweren Kinnkanonen und Dachantenne. Beine mit Panzerhüllen, Knieachse,
## Hydraulikzylindern und schweren Füßen mit Zehenkrallen.
## Bewegliche Teile: Body, Head, vier Beinpaare (LegFL/FR/BL/BR mit ShinFL/FR/BL/BR).
##
## Halskonstruktion (geschlossen in jeder Kopfbewegung): Der Kopf dreht um einen
## Drehpunkt, der IM rumpfseitigen Kragen liegt (Weltz -1,66). Der facettierte Balghals
## reicht rückwärts bis in den Rumpfkragen (hinter den Drehpunkt) und vorwärts durch
## einen Kopfkragen tief in den Kopfkörper. Der Kragenmund am Rumpf ist mit einer
## dunklen Blende hinterlegt, sodass selbst bei maximaler Neigung kein Hintergrund
## zwischen Hals und Kragen sichtbar wird. Die Neigungs-/Drehwinkel sind auf
## NECK_PITCH_LIMIT/NECK_YAW_LIMIT begrenzt (Animation hält sie ein).

## Drehpunkt des Kopfes in Weltkoordinaten (y = 2,10 + 0,50; z = 0,10 - 1,76).
const NECK_PIVOT_WORLD := Vector3(0.0, 2.60, -1.66)
## Vordere Öffnung des Rumpfkragens (Weltz) und Blende dahinter (halbe Breite/Höhe).
const SOCKET_MOUTH_Z := -1.84
const SOCKET_MEMBRANE_HALF := Vector2(0.45, 0.35)
const SOCKET_MEMBRANE_Z := -1.80
const SOCKET_RING_HALF := Vector2(0.46, 0.35)
## Kopf-lokale Z-Grenzen: Hals reicht bis hinter den Drehpunkt (NECK_REAR_Z) und tief
## in den Kopfkörper (NECK_FRONT_Z, Kopfwand bei HEAD_REAR_Z).
const NECK_REAR_Z := 0.14
const NECK_FRONT_Z := -0.98
const HEAD_REAR_Z := -0.74
## Halbe Breite/Höhe des Halsquerschnitts an der Kragenebene (Kopf-lokal).
const NECK_MOUTH_SECTION := Vector2(0.31, 0.26)
const NECK_MOUTH_Z := -0.16
## Erlaubte Kopfdrehung (Animationen bleiben innerhalb dieser Grenzen).
const NECK_PITCH_LIMIT := 0.15
const NECK_YAW_LIMIT := 0.14
## Seitliches Kopfrollen um die Blickachse wird nur minimal zugelassen, damit die
## Halsecken in der Kragenblende bleiben.
const NECK_ROLL_LIMIT := 0.03


static func build() -> Dictionary:
	var parts: Array = []
	_build_body(parts)
	_build_head(parts)
	_build_leg(parts, "LegFL", "ShinFL", Vector3(-0.675, 2.12, -1.12), -1.0)
	_build_leg(parts, "LegFR", "ShinFR", Vector3(0.675, 2.12, -1.12), 1.0)
	_build_leg(parts, "LegBL", "ShinBL", Vector3(-0.675, 2.12, 0.70), -1.0)
	_build_leg(parts, "LegBR", "ShinBR", Vector3(0.675, 2.12, 0.70), 1.0)
	# Arktik-Ausrüstung der Hoth-Fraktion (Kühlfinnen, Kühlkreis, Tarnplatten, Eisbrecher-Kufe, Gamaschen).
	EnemyModelHothKit.apply_at_at(parts)
	return {"parts": parts, "height": 3.32, "radius": 1.25, "bar_y": 3.75, "bar_scale": 1.70}


static func _build_leg(parts: Array, leg_name: String, shin_name: String, pivot: Vector3, sgn: float) -> void:
	var knee := Vector3(sgn * 0.185, -0.94, 0.16)
	var s := EnemyGeo.begin()
	# Hüftachse mit Endkappen und facettiertem Hüftgehäuse
	EnemyGeo.rod(s, Vector3(-0.18, 0.0, 0.0), Vector3(0.18, 0.0, 0.0), 0.20, EnemyGeo.A_JOINT, 10)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(0.17 * side, 0.0, 0.0), Vector3(0.205 * side, 0.0, 0.0), 0.12, EnemyGeo.A_ARMOR_DARK, 8)
	EnemyGeo.octa_loft(s, Vector3(0.0, -0.16, 0.02), Vector3(0.0, 0.20, 0.02), 0.30, 0.40, 0.06, 0.34, 0.46, 0.07, EnemyGeo.A_ARMOR_DARK)
	# Äußere Hüftkappe mit Nieten
	EnemyGeo.loft(s, Vector3(sgn * 0.17, 0.16, 0.02), Vector3(sgn * 0.192, -0.12, 0.02), Vector2(0.05, 0.30), Vector2(0.045, 0.26), EnemyGeo.A_ARMOR)
	EnemyGeo.bolt(s, Vector3(sgn * 0.204, 0.08, -0.08), EnemyGeo.S_METAL, 0.042)
	EnemyGeo.bolt(s, Vector3(sgn * 0.204, -0.05, 0.12), EnemyGeo.S_METAL, 0.042)
	# Oberschenkel (verjüngt) mit Außen-, Front- und Rückplatte
	EnemyGeo.loft(s, Vector3(0.0, 0.0, 0.0), knee, Vector2(0.30, 0.38), Vector2(0.24, 0.31), EnemyGeo.A_ARMOR)
	EnemyGeo.loft(s, Vector3(sgn * 0.06, -0.10, 0.0), Vector3(knee.x + sgn * 0.05, knee.y + 0.10, knee.z), Vector2(0.08, 0.30), Vector2(0.065, 0.25), EnemyGeo.A_ARMOR_LIGHT)
	EnemyGeo.loft(s, Vector3(0.0, -0.12, -0.17), Vector3(knee.x, -0.74, knee.z - 0.02), Vector2(0.20, 0.06), Vector2(0.16, 0.05), EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.loft(s, Vector3(sgn * 0.04, -0.14, 0.15), Vector3(knee.x * 0.8, -0.76, knee.z + 0.12), Vector2(0.14, 0.05), Vector2(0.11, 0.045), EnemyGeo.A_ARMOR_DARK)
	# Vorderer Hydraulikzylinder mit Aufnahmen
	var hyd_a := Vector3(sgn * 0.02, -0.08, -0.21)
	var hyd_b := Vector3(knee.x * 0.8, -0.72, knee.z - 0.05)
	EnemyGeo.rod(s, hyd_a, hyd_b, 0.042, EnemyGeo.A_HYDRAULIC, 8)
	EnemyGeo.rod(s, hyd_a, hyd_a + (hyd_b - hyd_a) * 0.5, 0.062, EnemyGeo.S_METAL, 8)
	EnemyGeo.box(s, hyd_a + Vector3(0.0, 0.01, 0.03), Vector3(0.12, 0.11, 0.10), EnemyGeo.A_HULL_DARK)
	EnemyGeo.box(s, hyd_b + Vector3(0.0, 0.0, 0.02), Vector3(0.10, 0.10, 0.09), EnemyGeo.A_HULL_DARK)
	# Hinterer Hydraulikzylinder
	var hyd2_a := Vector3(sgn * 0.05, -0.10, 0.16)
	var hyd2_b := Vector3(knee.x * 0.75, -0.76, 0.10)
	EnemyGeo.rod(s, hyd2_a, hyd2_b, 0.032, EnemyGeo.A_HYDRAULIC, 8)
	EnemyGeo.rod(s, hyd2_a, hyd2_a + (hyd2_b - hyd2_a) * 0.5, 0.048, EnemyGeo.S_METAL, 8)
	parts.append(EnemyGeo.part(leg_name, "", pivot, s))

	var k := EnemyGeo.begin()
	# Knieachse mit Außenkappe, Knieschild und Frontplatte
	EnemyGeo.rod(k, Vector3(-0.18, 0.0, 0.0), Vector3(0.18, 0.0, 0.0), 0.18, EnemyGeo.A_JOINT, 10)
	EnemyGeo.rod(k, Vector3(sgn * 0.17, 0.0, 0.0), Vector3(sgn * 0.212, 0.0, 0.0), 0.095, EnemyGeo.A_HYDRAULIC, 8)
	EnemyGeo.octa_loft(k, Vector3(0.0, 0.16, -0.20), Vector3(0.0, -0.18, -0.21), 0.32, 0.28, 0.05, 0.28, 0.24, 0.05, EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.loft(k, Vector3(0.0, 0.10, -0.355), Vector3(0.0, -0.10, -0.345), Vector2(0.24, 0.04), Vector2(0.20, 0.04), EnemyGeo.A_ARMOR_LIGHT)
	EnemyGeo.bolt(k, Vector3(-0.08, 0.04, -0.372), EnemyGeo.S_METAL, 0.04)
	EnemyGeo.bolt(k, Vector3(0.08, 0.04, -0.372), EnemyGeo.S_METAL, 0.04)
	# Schienbein mit Schutzplatte, Wadenplatte, Seitenpanzer und Hydraulik
	var ankle := Vector3(0.0, -0.95, -0.16)
	EnemyGeo.loft(k, Vector3(0.0, -0.02, 0.0), ankle, Vector2(0.25, 0.31), Vector2(0.20, 0.25), EnemyGeo.A_ARMOR)
	EnemyGeo.loft(k, Vector3(0.0, -0.12, -0.16), Vector3(0.0, -0.82, -0.19), Vector2(0.19, 0.07), Vector2(0.165, 0.06), EnemyGeo.A_ARMOR_LIGHT)
	EnemyGeo.loft(k, Vector3(0.0, -0.15, 0.13), Vector3(0.0, -0.78, 0.02), Vector2(0.17, 0.06), Vector2(0.14, 0.05), EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.loft(k, Vector3(sgn * 0.155, -0.12, -0.06), Vector3(sgn * 0.13, -0.72, -0.06), Vector2(0.05, 0.20), Vector2(0.045, 0.17), EnemyGeo.A_ARMOR_DARK)
	var hyd3_a := Vector3(sgn * 0.10, -0.10, 0.02)
	var hyd3_b := Vector3(sgn * 0.10, -0.74, -0.06)
	EnemyGeo.rod(k, hyd3_a, hyd3_b, 0.034, EnemyGeo.A_HYDRAULIC, 8)
	EnemyGeo.rod(k, hyd3_a, hyd3_a + (hyd3_b - hyd3_a) * 0.5, 0.05, EnemyGeo.S_METAL, 8)
	var hyd4_a := Vector3(sgn * 0.075, -0.14, -0.15)
	var hyd4_b := Vector3(sgn * 0.075, -0.72, -0.20)
	EnemyGeo.rod(k, hyd4_a, hyd4_b, 0.028, EnemyGeo.A_HYDRAULIC, 6)
	EnemyGeo.rod(k, hyd4_a, hyd4_a + (hyd4_b - hyd4_a) * 0.5, 0.042, EnemyGeo.S_METAL, 8)
	EnemyGeo.box(k, hyd4_a + Vector3(0.0, 0.02, 0.0), Vector3(0.08, 0.07, 0.08), EnemyGeo.A_HULL_DARK)
	# Fußgelenk mit Außenscheibe und Seitenpanzer
	EnemyGeo.rod(k, Vector3(-0.16, -0.95, -0.16), Vector3(0.16, -0.95, -0.16), 0.155, EnemyGeo.A_JOINT, 10)
	EnemyGeo.rod(k, Vector3(sgn * 0.15, -0.95, -0.16), Vector3(sgn * 0.188, -0.95, -0.16), 0.085, EnemyGeo.A_HYDRAULIC, 8)
	EnemyGeo.box(k, Vector3(sgn * 0.21, -0.80, -0.12), Vector3(0.08, 0.30, 0.20), EnemyGeo.A_ARMOR_DARK)
	parts.append(EnemyGeo.part(shin_name, leg_name, knee, k))

	# Schwerer Fuß als eigener Teil (Drehpunkt Fußgelenk): bleibt beim Gehen flach auf
	# dem Boden und kippt nicht mit dem Schienbein in den Untergrund.
	var f := EnemyGeo.begin()
	# Gelenkkragen, facettierter Körper, Deckplatte, Sohle
	EnemyGeo.loft(f, Vector3(0.0, -1.00, -0.15), Vector3(0.0, -0.90, -0.15), Vector2(0.34, 0.36), Vector2(0.26, 0.28), EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.octa_loft(f, Vector3(0.0, -0.985, -0.20), Vector3(0.0, -1.12, -0.20), 0.50, 0.72, 0.08, 0.62, 0.86, 0.10, EnemyGeo.A_HULL_DARK)
	EnemyGeo.octa_loft(f, Vector3(0.0, -1.00, -0.20), Vector3(0.0, -0.955, -0.20), 0.48, 0.68, 0.07, 0.38, 0.54, 0.06, EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.octa_loft(f, Vector3(0.0, -1.12, -0.20), Vector3(0.0, -1.18, -0.20), 0.62, 0.86, 0.10, 0.64, 0.88, 0.10, EnemyGeo.A_JOINT)
	# Zehenplatte, drei Zehenkrallen, Fersenplatte, Seitenfender und Nieten
	EnemyGeo.loft(f, Vector3(0.0, -1.085, -0.56), Vector3(0.0, -1.035, -0.46), Vector2(0.56, 0.10), Vector2(0.50, 0.10), EnemyGeo.A_ARMOR_LIGHT)
	for tx: float in [-0.18, 0.0, 0.18]:
		EnemyGeo.loft(f, Vector3(tx, -1.10, -0.58), Vector3(tx * 1.06, -1.132, -0.71), Vector2(0.16, 0.125), Vector2(0.115, 0.085), EnemyGeo.A_HULL_DARK)
	EnemyGeo.loft(f, Vector3(0.0, -1.075, 0.08), Vector3(0.0, -1.12, 0.20), Vector2(0.52, 0.13), Vector2(0.44, 0.09), EnemyGeo.A_ARMOR_DARK)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.loft(f, Vector3(sgn * 0.305, -1.02, -0.10), Vector3(sgn * 0.325, -1.11, -0.10), Vector2(0.025, 0.34), Vector2(0.03, 0.40), EnemyGeo.A_ARMOR)
	EnemyGeo.bolt(f, Vector3(-0.18, -1.01, -0.40), EnemyGeo.S_METAL, 0.04)
	EnemyGeo.bolt(f, Vector3(0.18, -1.01, -0.40), EnemyGeo.S_METAL, 0.04)
	# Schneehäufchen auf dem Fuß
	EnemyGeo.snow_blob(f, Vector3(sgn * 0.10, -0.942, -0.40), 0.085, Vector2(1.3, 1.1), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(f, Vector3(-sgn * 0.12, -0.948, -0.02), 0.07, Vector2(1.2, 1.0), EnemyGeo.SNOW_BRIGHT)
	EnemyGeo.snow_blob(f, Vector3(sgn * 0.02, -0.950, 0.12), 0.06, Vector2(1.4, 0.9), EnemyGeo.SNOW)
	var foot_pivot := Vector3(0.0, -0.95, -0.16)
	parts.append(EnemyGeo.part_shifted("Foot" + leg_name.substr(3), shin_name, foot_pivot, f, -foot_pivot))


static func _build_body(parts: Array) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	# --- Bauchwanne und Unterboden ---------------------------------------------------
	EnemyGeo.octa_loft(s, Vector3(0.0, -0.11, 1.45), Vector3(0.0, -0.11, -1.35), 1.12, 0.20, 0.07, 1.08, 0.20, 0.07, EnemyGeo.A_BELLY)
	EnemyGeo.loft(s, Vector3(0.0, -0.212, 1.0), Vector3(0.0, -0.212, -0.9), Vector2(0.62, 0.05), Vector2(0.54, 0.05), EnemyGeo.A_HULL_DARK)
	EnemyGeo.box(s, Vector3(0.0, -0.228, 0.20), Vector3(0.34, 0.05, 0.50), EnemyGeo.A_ARMOR_DARK)
	# --- Hauptpanzer: drei facettierte Segmente (Heck schmaler, Mitte breit, Front verjüngt)
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.46, 1.70), Vector3(0.0, 0.47, 0.55), 1.24, 0.74, 0.14, 1.52, 0.98, 0.17, EnemyGeo.A_ARMOR)
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.47, 0.55), Vector3(0.0, 0.47, -0.95), 1.52, 0.98, 0.17, 1.52, 0.98, 0.17, EnemyGeo.A_ARMOR)
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.47, -0.95), Vector3(0.0, 0.45, -1.62), 1.52, 0.98, 0.17, 1.30, 0.76, 0.13, EnemyGeo.A_ARMOR)
	# --- Dachstufen, Luke und Lukendeckel -------------------------------------------
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.93, 1.50), Vector3(0.0, 0.93, -1.40), 1.16, 0.14, 0.05, 1.16, 0.14, 0.05, EnemyGeo.A_ARMOR_LIGHT)
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.98, 1.35), Vector3(0.0, 0.98, -1.25), 0.90, 0.12, 0.04, 0.90, 0.12, 0.04, EnemyGeo.A_ARMOR)
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.03, 0.42), Vector3(0.0, 1.14, 0.42), 0.44, 0.62, 0.06, 0.38, 0.54, 0.05, EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.box(s, Vector3(0.0, 1.156, 0.42), Vector3(0.34, 0.03, 0.50), EnemyGeo.A_ARMOR)
	EnemyGeo.box(s, Vector3(0.0, 1.075, 0.735), Vector3(0.20, 0.035, 0.03), EnemyGeo.A_HULL_DARK)
	# Schneehäufchen auf dem Dach (unregelmäßige, facettierte Kuppen)
	EnemyGeo.snow_blob(s, Vector3(-0.36, 1.048, 0.62), 0.16, Vector2(1.5, 1.3), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(s, Vector3(0.38, 1.048, -0.36), 0.15, Vector2(1.4, 1.5), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(s, Vector3(0.10, 1.048, 1.16), 0.12, Vector2(1.8, 0.9), EnemyGeo.SNOW_BRIGHT)
	EnemyGeo.snow_blob(s, Vector3(-0.40, 1.048, -0.78), 0.12, Vector2(1.2, 1.2), EnemyGeo.SNOW_BRIGHT)
	EnemyGeo.snow_blob(s, Vector3(0.34, 1.048, 0.88), 0.10, Vector2(1.1, 1.3), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(s, Vector3(-0.06, 1.046, -0.28), 0.11, Vector2(1.8, 0.8), EnemyGeo.SNOW)
	# --- Seitenschürzen mit dunklen Einsätzen, Zierleisten, Nieten und Schnee -------
	for side: float in [-1.0, 1.0]:
		EnemyGeo.octa_loft(s, Vector3(0.83 * side, 0.48, 1.42), Vector3(0.84 * side, 0.46, -1.32), 0.09, 0.80, 0.03, 0.09, 0.76, 0.03, EnemyGeo.A_ARMOR_LIGHT)
		EnemyGeo.box(s, Vector3(0.886 * side, 0.44, -0.28), Vector3(0.02, 0.34, 0.84), EnemyGeo.A_HULL_DARK)
		EnemyGeo.box(s, Vector3(0.886 * side, 0.44, 0.72), Vector3(0.02, 0.34, 0.84), EnemyGeo.A_HULL_DARK)
		EnemyGeo.box(s, Vector3(0.888 * side, 0.79, 0.05), Vector3(0.02, 0.06, 2.46), EnemyGeo.A_ARMOR_DARK)
		EnemyGeo.box(s, Vector3(0.888 * side, 0.62, 0.22), Vector3(0.02, 0.09, 0.26), EnemyGeo.A_HULL_DARK)
		for i in 6:
			EnemyGeo.box(s, Vector3(0.892 * side, 0.80, -1.0 + 0.42 * float(i)), Vector3(0.026, 0.04, 0.07), EnemyGeo.A_HULL_DARK)
		# aufgesetzte Panzerplatten auf der Schürze
		EnemyGeo.loft(s, Vector3(0.892 * side, 0.62, -0.78), Vector3(0.892 * side, 0.61, -1.22), Vector2(0.025, 0.22), Vector2(0.025, 0.20), EnemyGeo.A_ARMOR)
		EnemyGeo.loft(s, Vector3(0.892 * side, 0.62, 0.68), Vector3(0.892 * side, 0.61, 0.20), Vector2(0.025, 0.20), Vector2(0.025, 0.22), EnemyGeo.A_ARMOR_DARK)
		# oberer Kotflügel mit Schneeresten
		EnemyGeo.loft(s, Vector3(0.78 * side, 0.90, 1.40), Vector3(0.78 * side, 0.88, -1.30), Vector2(0.22, 0.06), Vector2(0.20, 0.06), EnemyGeo.A_ARMOR_DARK)
		EnemyGeo.snow_blob(s, Vector3(0.80 * side, 0.905, -0.45), 0.07, Vector2(1.1, 2.4), EnemyGeo.SNOW)
		EnemyGeo.snow_blob(s, Vector3(0.80 * side, 0.90, 0.55), 0.06, Vector2(1.0, 2.0), EnemyGeo.SNOW_BRIGHT)
	# --- Frontpanzer mit Sichtschlitzen und unterer Frontschürze ---------------------
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.46, -1.56), Vector3(0.0, 0.46, -1.69), 1.26, 0.76, 0.13, 1.18, 0.68, 0.12, EnemyGeo.A_ARMOR_LIGHT)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.box(s, Vector3(0.28 * side, 0.68, -1.70), Vector3(0.34, 0.075, 0.02), EnemyGeo.GLASS)
		EnemyGeo.box(s, Vector3(0.28 * side, 0.74, -1.705), Vector3(0.36, 0.03, 0.025), EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.box(s, Vector3(0.0, 0.20, -1.61), Vector3(1.00, 0.22, 0.08), EnemyGeo.A_ARMOR_DARK)
	# --- Heckmotor mit zwei glühenden Düsen, Kühlrippen und Leitungen ----------------
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.46, 1.60), Vector3(0.0, 0.46, 2.00), 1.00, 0.66, 0.10, 0.88, 0.56, 0.08, EnemyGeo.A_HULL_DARK)
	EnemyGeo.box(s, Vector3(0.0, 0.46, 2.02), Vector3(0.80, 0.50, 0.04), EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.box(s, Vector3(0.0, 0.77, 1.78), Vector3(0.70, 0.05, 0.36), EnemyGeo.A_ARMOR_DARK)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(0.24 * side, 0.42, 1.99), Vector3(0.24 * side, 0.42, 2.13), 0.125, EnemyGeo.S_JOINT, 10)
		EnemyGeo.rod(s, Vector3(0.24 * side, 0.42, 2.06), Vector3(0.24 * side, 0.42, 2.076), 0.148, EnemyGeo.A_ARMOR_DARK, 10)
		EnemyGeo.rod(g, Vector3(0.24 * side, 0.42, 2.118), Vector3(0.24 * side, 0.42, 2.142), 0.09, EnemyGeo.GLOW_AMBER, 10)
		EnemyGeo.rod(g, Vector3(0.24 * side, 0.42, 2.14), Vector3(0.24 * side, 0.42, 2.156), 0.045, EnemyGeo.GLOW_AMBER_HOT, 8)
		EnemyGeo.rod(s, Vector3(0.37 * side, 0.66, 1.66), Vector3(0.37 * side, 0.62, 1.96), 0.034, EnemyGeo.A_HYDRAULIC, 6)
		EnemyGeo.box(s, Vector3(0.37 * side, 0.66, 1.68), Vector3(0.07, 0.09, 0.08), EnemyGeo.A_HULL_DARK)
	for k in 3:
		EnemyGeo.box(s, Vector3(0.0, 0.24 + 0.05 * float(k), 2.045), Vector3(0.34, 0.022, 0.012), EnemyGeo.A_BELLY)
	# --- Halsaufnahme vorne: großer facettierter Kragen mit Lippe, dunkler Blende,
	#     seitlichen Hydraulikzylindern und Nieten --------------------------------------
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.47, -1.34), Vector3(0.0, 0.45, -1.86), 1.04, 0.70, 0.08, 1.00, 0.78, 0.08, EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.loft(s, Vector3(0.0, 0.45, -1.86), Vector3(0.0, 0.45, -1.94), Vector2(1.00, 0.78), Vector2(0.92, 0.70), EnemyGeo.A_ARMOR_LIGHT)
	EnemyGeo.loft(s, Vector3(0.0, 0.45, -1.94), Vector3(0.0, 0.45, -1.97), Vector2(0.92, 0.70), Vector2(0.84, 0.62), EnemyGeo.A_ARMOR)
	# Dunkle Blende im Kragenmund (kein Durchblick, kein Hintergrund zwischen Hals und Kragen).
	EnemyGeo.box(s, Vector3(0.0, 0.45, -1.90), Vector3(0.90, 0.70, 0.05), EnemyGeo.A_HOLLOW)
	EnemyGeo.box(s, Vector3(0.0, 0.45, -1.935), Vector3(0.62, 0.44, 0.02), EnemyGeo.A_HULL_DARK)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.loft(s, Vector3(0.40 * side, 0.74, -1.58), Vector3(0.40 * side, 0.68, -1.86), Vector2(0.06, 0.05), Vector2(0.055, 0.045), EnemyGeo.A_ARMOR)
		EnemyGeo.rod(s, Vector3(0.42 * side, 0.72, -1.56), Vector3(0.42 * side, 0.55, -1.80), 0.034, EnemyGeo.A_HYDRAULIC, 6)
		EnemyGeo.rod(s, Vector3(0.42 * side, 0.69, -1.61), Vector3(0.42 * side, 0.60, -1.73), 0.05, EnemyGeo.S_METAL, 8)
		EnemyGeo.bolt(s, Vector3(0.43 * side, 0.22, -1.86), EnemyGeo.S_METAL, 0.04)
		EnemyGeo.bolt(s, Vector3(0.30 * side, 0.80, -1.84), EnemyGeo.S_METAL, 0.04)
		EnemyGeo.box(s, Vector3(0.36 * side, 0.45, -1.93), Vector3(0.06, 0.30, 0.03), EnemyGeo.A_ARMOR_DARK)
	# Halsgelenk-Zapfen oben am Kragen
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.80, -1.52), Vector3(0.0, 0.86, -1.72), 0.44, 0.20, 0.05, 0.36, 0.16, 0.04, EnemyGeo.A_ARMOR)
	EnemyGeo.box(s, Vector3(0.0, 0.80, -1.80), Vector3(0.30, 0.05, 0.16), EnemyGeo.A_HULL_DARK)
	parts.append(EnemyGeo.part("Body", "", Vector3(0.0, 2.10, 0.10), s, g))


static func _build_head(parts: Array) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	# --- Balghals: sieben facettierte Segmente, die rückwärts in den Rumpfkragen
	#     (hinter dem Drehpunkt) und vorwärts durch den Kopfkragen in den Kopf reichen.
	const NECK_SEGS := 7
	var neck_len := NECK_REAR_Z - NECK_FRONT_Z
	for k in NECK_SEGS:
		var t0 := float(k) / float(NECK_SEGS)
		var t1 := float(k + 1) / float(NECK_SEGS)
		var col := EnemyGeo.A_ARMOR_LIGHT if k % 2 == 0 else EnemyGeo.A_HULL_DARK
		var z0: float = NECK_REAR_Z - neck_len * t0
		var z1: float = NECK_REAR_Z - neck_len * t1
		var y0: float = -0.17 * t0
		var y1: float = -0.17 * t1
		var w0: float = lerpf(0.62, 0.52, t0)
		var w1: float = lerpf(0.62, 0.52, t1)
		var h0: float = lerpf(0.52, 0.40, t0)
		var h1: float = lerpf(0.52, 0.40, t1)
		EnemyGeo.octa_loft(s, Vector3(0.0, y0, z0), Vector3(0.0, y1, z1), w0, h0, 0.07, w1, h1, 0.07, col)
	# Kabelstränge und Schutzplatte entlang des Halses
	EnemyGeo.loft(s, Vector3(0.0, 0.235, 0.12), Vector3(0.0, 0.10, -0.56), Vector2(0.46, 0.05), Vector2(0.40, 0.05), EnemyGeo.A_ARMOR_DARK)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(0.30 * side, 0.10, 0.12), Vector3(0.255 * side, -0.05, -0.92), 0.032, EnemyGeo.S_METAL, 8)
		EnemyGeo.rod(s, Vector3(0.27 * side, -0.11, 0.12), Vector3(0.235 * side, -0.24, -0.92), 0.025, EnemyGeo.S_METAL, 8)
		EnemyGeo.box(s, Vector3(0.305 * side, 0.09, 0.06), Vector3(0.075, 0.10, 0.09), EnemyGeo.A_ARMOR_DARK)
		EnemyGeo.box(s, Vector3(0.275 * side, -0.12, -0.06), Vector3(0.07, 0.085, 0.08), EnemyGeo.A_ARMOR_DARK)
	# Kopfkragen am Hinterkopf: dunkler Kragen mit heller Lippe, um den der Hals eintritt
	EnemyGeo.octa_loft(s, Vector3(0.0, -0.04, -0.44), Vector3(0.0, -0.10, -0.80), 0.88, 0.72, 0.08, 0.80, 0.64, 0.08, EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.loft(s, Vector3(0.0, -0.03, -0.38), Vector3(0.0, -0.03, -0.47), Vector2(0.96, 0.80), Vector2(0.90, 0.74), EnemyGeo.A_ARMOR_LIGHT)
	EnemyGeo.loft(s, Vector3(0.0, -0.09, -0.50), Vector3(0.0, -0.09, -0.58), Vector2(0.90, 0.74), Vector2(0.82, 0.66), EnemyGeo.A_ARMOR)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.bolt(s, Vector3(0.42 * side, -0.03, -0.42), EnemyGeo.S_METAL, 0.04)
		EnemyGeo.loft(s, Vector3(0.45 * side, -0.02, -0.40), Vector3(0.48 * side, -0.04, -0.62), Vector2(0.05, 0.26), Vector2(0.045, 0.22), EnemyGeo.A_ARMOR_DARK)
	# --- Facettierter Kopfkörper, Dach, Rückplatte mit Lüftungsschlitzen ------------
	EnemyGeo.octa_loft(s, Vector3(0.0, -0.26, -0.74), Vector3(0.0, -0.29, -1.56), 0.92, 0.60, 0.10, 1.02, 0.72, 0.11, EnemyGeo.A_ARMOR)
	EnemyGeo.loft(s, Vector3(0.0, 0.03, -1.14), Vector3(0.0, 0.155, -1.13), Vector2(0.94, 0.72), Vector2(0.82, 0.60), EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.box(s, Vector3(0.0, 0.165, -1.13), Vector3(0.74, 0.03, 0.52), EnemyGeo.A_ARMOR_LIGHT)
	EnemyGeo.snow_blob(s, Vector3(0.16, 0.185, -1.10), 0.075, Vector2(1.4, 1.2), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(s, Vector3(-0.22, 0.185, -1.24), 0.055, Vector2(1.2, 1.0), EnemyGeo.SNOW_BRIGHT)
	EnemyGeo.snow_blob(s, Vector3(0.0, 0.185, -0.94), 0.05, Vector2(1.5, 0.9), EnemyGeo.SNOW)
	EnemyGeo.octa_loft(s, Vector3(0.0, -0.22, -0.70), Vector3(0.0, -0.22, -0.79), 0.88, 0.56, 0.08, 0.84, 0.50, 0.07, EnemyGeo.A_ARMOR_DARK)
	# Lüftungsschlitze seitlich unterhalb des Kopfkragens
	for k in 2:
		for side: float in [-1.0, 1.0]:
			EnemyGeo.box(s, Vector3(0.28 * side, -0.40 - 0.06 * float(k), -0.80), Vector3(0.17, 0.03, 0.02), EnemyGeo.A_HULL_DARK)
	EnemyGeo.box(s, Vector3(0.0, 0.12, -0.87), Vector3(0.26, 0.12, 0.14), EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.rod(s, Vector3(0.30, 0.21, -0.95), Vector3(0.30, 0.48, -0.92), 0.013, EnemyGeo.S_METAL, 6)
	EnemyGeo.box(g, Vector3(0.30, 0.497, -0.918), Vector3(0.04, 0.04, 0.04), EnemyGeo.GLOW_RED)
	# --- Frontpanzer, Braue, Sichtschlitz mit roten Augen ---------------------------
	EnemyGeo.octa_loft(s, Vector3(0.0, -0.29, -1.50), Vector3(0.0, -0.31, -1.64), 1.02, 0.74, 0.10, 0.94, 0.56, 0.08, EnemyGeo.A_ARMOR_LIGHT)
	EnemyGeo.box_rot(s, Vector3(0.0, 0.005, -1.625), Vector3(0.90, 0.09, 0.08), EnemyGeo.A_ARMOR_DARK, Vector3(-0.25, 0.0, 0.0))
	EnemyGeo.box(s, Vector3(0.0, -0.125, -1.655), Vector3(0.78, 0.115, 0.03), EnemyGeo.GLASS)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.box(g, Vector3(0.17 * side, -0.128, -1.675), Vector3(0.14, 0.06, 0.014), EnemyGeo.GLOW_RED)
		EnemyGeo.box(g, Vector3(0.17 * side, -0.128, -1.685), Vector3(0.075, 0.03, 0.008), EnemyGeo.GLOW_RED_HOT)
		EnemyGeo.box_rot(s, Vector3(0.44 * side, -0.34, -1.58), Vector3(0.08, 0.26, 0.16), EnemyGeo.A_ARMOR_DARK, Vector3(0.0, 0.30 * side, 0.0))
	# --- Unterkiefer, Kinnplatten, Backen mit Fenster und Backenkanonen -------------
	EnemyGeo.octa_loft(s, Vector3(0.0, -0.56, -1.14), Vector3(0.0, -0.60, -1.70), 0.86, 0.16, 0.04, 0.70, 0.15, 0.04, EnemyGeo.A_ARMOR_DARK)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.loft(s, Vector3(0.26 * side, -0.645, -1.18), Vector3(0.25 * side, -0.672, -1.68), Vector2(0.30, 0.055), Vector2(0.24, 0.05), EnemyGeo.A_ARMOR)
		# Backenhülle, Fenster, Drehzapfen
		EnemyGeo.octa_loft(s, Vector3(0.565 * side, -0.30, -0.92), Vector3(0.60 * side, -0.31, -1.52), 0.10, 0.36, 0.03, 0.09, 0.30, 0.03, EnemyGeo.A_ARMOR_DARK)
		EnemyGeo.box(s, Vector3(0.648 * side, -0.25, -1.28), Vector3(0.02, 0.10, 0.32), EnemyGeo.GLASS)
		EnemyGeo.rod(s, Vector3(0.565 * side, -0.15, -0.92), Vector3(0.565 * side, -0.45, -0.92), 0.04, EnemyGeo.A_JOINT, 8)
		# Backenkanone mit Kühlhülse und Mündung
		EnemyGeo.box(s, Vector3(0.60 * side, -0.43, -1.34), Vector3(0.08, 0.11, 0.42), EnemyGeo.A_HULL_DARK)
		EnemyGeo.rod(s, Vector3(0.60 * side, -0.43, -1.50), Vector3(0.60 * side, -0.43, -1.86), 0.032, EnemyGeo.S_METAL, 6)
		EnemyGeo.rod(s, Vector3(0.60 * side, -0.43, -1.60), Vector3(0.60 * side, -0.43, -1.64), 0.046, EnemyGeo.A_ARMOR_DARK, 8)
		EnemyGeo.box(s, Vector3(0.60 * side, -0.43, -1.88), Vector3(0.075, 0.075, 0.085), EnemyGeo.A_ARMOR_LIGHT)
		EnemyGeo.box(s, Vector3(0.60 * side, -0.43, -1.926), Vector3(0.036, 0.036, 0.01), EnemyGeo.GLASS)
		# Schwere Kinnkanone: facettiertes Gehäuse, Kühlhülse, Mündungsbremse, Rückstoßzylinder
		EnemyGeo.octa_loft(s, Vector3(0.27 * side, -0.62, -1.28), Vector3(0.27 * side, -0.64, -1.58), 0.19, 0.24, 0.04, 0.17, 0.20, 0.04, EnemyGeo.A_ARMOR_DARK)
		EnemyGeo.rod(s, Vector3(0.27 * side, -0.66, -1.56), Vector3(0.27 * side, -0.66, -2.05), 0.058, EnemyGeo.A_HULL_DARK, 8)
		EnemyGeo.rod(s, Vector3(0.27 * side, -0.66, -1.64), Vector3(0.27 * side, -0.66, -1.80), 0.074, EnemyGeo.A_ARMOR_DARK, 8)
		EnemyGeo.rod(s, Vector3(0.27 * side, -0.66, -1.665), Vector3(0.27 * side, -0.66, -1.68), 0.088, EnemyGeo.S_METAL, 8)
		EnemyGeo.rod(s, Vector3(0.27 * side, -0.66, -1.765), Vector3(0.27 * side, -0.66, -1.78), 0.088, EnemyGeo.S_METAL, 8)
		EnemyGeo.box(s, Vector3(0.27 * side, -0.66, -2.06), Vector3(0.14, 0.14, 0.16), EnemyGeo.A_ARMOR_LIGHT)
		EnemyGeo.box(s, Vector3(0.27 * side, -0.66, -2.146), Vector3(0.07, 0.07, 0.016), EnemyGeo.GLASS)
		EnemyGeo.rod(s, Vector3(0.318 * side, -0.575, -1.58), Vector3(0.318 * side, -0.575, -1.90), 0.022, EnemyGeo.S_METAL, 6)
		EnemyGeo.box(s, Vector3(0.27 * side, -0.60, -1.62), Vector3(0.10, 0.08, 0.16), EnemyGeo.A_ARMOR_DARK)
	parts.append(EnemyGeo.part("Head", "", Vector3(0.0, 2.60, -1.66), s, g))
