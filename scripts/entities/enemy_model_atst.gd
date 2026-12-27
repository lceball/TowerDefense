class_name EnemyModelAtSt
extends RefCounted
## AT-ST-Modell (ca. 2,4 m, mit Antenne 2,7 m) im Low-Poly-Stil: aufrecht gehender
## Scout-Läufer mit facettiertem, nach vorn verjüngtem Cockpit, schräger Frontscheibe
## mit roten Augen, Braue, Kinn- und Seitenkanonen, Raketenwerfern, Dachluke,
## Periskop, Dachblaster, Heckgenerator mit Lüftungsglühen und Schneehäufchen.
## Beine: facettierte Oberschenkel/Schienbeine, Knieachse, Hydraulikzylinder und
## große Füße mit Zehenkrallen.
## Bewegliche Teile: Cockpit (dreht/scannend, wippt), LegL/ShinL, LegR/ShinR.


static func build() -> Dictionary:
	var parts: Array = []
	_build_cockpit(parts)
	_build_leg(parts, "LegL", "ShinL", Vector3(-0.385, 1.30, 0.02), -1.0)
	_build_leg(parts, "LegR", "ShinR", Vector3(0.385, 1.30, 0.02), 1.0)
	# Arktik-Ausrüstung der Hoth-Fraktion (Eisschild, Wintertarnung, Heizofen, Gamaschen).
	EnemyModelHothKit.apply_at_st(parts)
	return {"parts": parts, "height": 2.42, "radius": 0.78, "bar_y": 2.98, "bar_scale": 1.15}


static func _build_leg(parts: Array, leg_name: String, shin_name: String, pivot: Vector3, sgn: float) -> void:
	var knee := Vector3(sgn * 0.088, -0.58, -0.155)
	var s := EnemyGeo.begin()
	# Hüftachse mit Endkappen und facettiertem Hüftgehäuse
	EnemyGeo.rod(s, Vector3(-0.135, 0.0, 0.0), Vector3(0.135, 0.0, 0.0), 0.135, EnemyGeo.S_JOINT, 10)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(0.128 * side, 0.0, 0.0), Vector3(0.152 * side, 0.0, 0.0), 0.082, EnemyGeo.S_METAL, 8)
	EnemyGeo.octa_loft(s, Vector3(0.0, -0.12, 0.02), Vector3(0.0, 0.15, 0.02), 0.24, 0.30, 0.05, 0.26, 0.36, 0.06, EnemyGeo.S_ARMOR_DARK)
	# Äußere Hüftpanzerplatte mit Nieten
	EnemyGeo.loft(s, Vector3(sgn * 0.12, 0.12, 0.02), Vector3(sgn * 0.135, -0.09, 0.02), Vector2(0.045, 0.24), Vector2(0.04, 0.22), EnemyGeo.S_ARMOR)
	EnemyGeo.bolt(s, Vector3(sgn * 0.148, 0.07, -0.06), EnemyGeo.S_METAL, 0.03)
	EnemyGeo.bolt(s, Vector3(sgn * 0.148, -0.03, 0.10), EnemyGeo.S_METAL, 0.03)
	# Oberschenkel (verjüngt) mit Außenplatte und dunklem Frontstreifen
	EnemyGeo.loft(s, Vector3(0.0, 0.0, 0.0), knee, Vector2(0.21, 0.25), Vector2(0.155, 0.185), EnemyGeo.S_ARMOR)
	EnemyGeo.loft(s, Vector3(sgn * 0.055, -0.07, 0.0), Vector3(knee.x + sgn * 0.045, knee.y + 0.08, knee.z), Vector2(0.06, 0.21), Vector2(0.05, 0.16), EnemyGeo.S_ARMOR_LIGHT)
	EnemyGeo.loft(s, Vector3(0.0, -0.10, -0.13), Vector3(knee.x, -0.45, knee.z - 0.05), Vector2(0.12, 0.04), Vector2(0.10, 0.035), EnemyGeo.S_ARMOR_DARK)
	# Vorderer Hydraulikzylinder mit Aufnahmen
	var hyd_a := Vector3(0.0, -0.04, -0.15)
	var hyd_b := Vector3(knee.x * 0.75, -0.43, knee.z - 0.11)
	EnemyGeo.rod(s, hyd_a, hyd_b, 0.032, EnemyGeo.S_HYDRAULIC, 6)
	EnemyGeo.rod(s, hyd_a, hyd_a + (hyd_b - hyd_a) * 0.52, 0.05, EnemyGeo.S_METAL, 8)
	EnemyGeo.box(s, hyd_a + Vector3(0.0, 0.01, 0.03), Vector3(0.10, 0.09, 0.08), EnemyGeo.S_HULL_DARK)
	EnemyGeo.box(s, hyd_b + Vector3(0.0, 0.0, 0.02), Vector3(0.075, 0.075, 0.07), EnemyGeo.S_HULL_DARK)
	# Hinterer Hydraulikzylinder
	var hyd2_a := Vector3(sgn * 0.03, -0.06, 0.10)
	var hyd2_b := Vector3(knee.x * 0.7, -0.45, knee.z + 0.075)
	EnemyGeo.rod(s, hyd2_a, hyd2_b, 0.026, EnemyGeo.S_HYDRAULIC, 6)
	EnemyGeo.rod(s, hyd2_a, hyd2_a + (hyd2_b - hyd2_a) * 0.5, 0.04, EnemyGeo.S_METAL, 8)
	parts.append(EnemyGeo.part(leg_name, "", pivot, s))

	var k := EnemyGeo.begin()
	# Knieachse, Außenkappe, Knieschild und Frontplatte
	EnemyGeo.rod(k, Vector3(-0.135, 0.0, 0.0), Vector3(0.135, 0.0, 0.0), 0.118, EnemyGeo.S_JOINT, 10)
	EnemyGeo.rod(k, Vector3(sgn * 0.125, 0.0, 0.0), Vector3(sgn * 0.158, 0.0, 0.0), 0.075, EnemyGeo.S_METAL, 8)
	EnemyGeo.octa_loft(k, Vector3(0.0, 0.125, -0.085), Vector3(0.0, -0.125, -0.085), 0.20, 0.24, 0.05, 0.18, 0.22, 0.045, EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.loft(k, Vector3(0.0, 0.10, -0.172), Vector3(0.0, -0.08, -0.176), Vector2(0.14, 0.045), Vector2(0.125, 0.04), EnemyGeo.S_ARMOR_LIGHT)
	EnemyGeo.bolt(k, Vector3(-0.05, 0.06, -0.19), EnemyGeo.S_METAL, 0.028)
	EnemyGeo.bolt(k, Vector3(0.05, 0.06, -0.19), EnemyGeo.S_METAL, 0.028)
	# Schienbein mit Schienbeinschutz und Wadenplatte
	var ankle := Vector3(0.0, -0.52, 0.10)
	EnemyGeo.loft(k, Vector3(0.0, -0.02, 0.0), ankle, Vector2(0.16, 0.19), Vector2(0.125, 0.15), EnemyGeo.S_ARMOR)
	EnemyGeo.loft(k, Vector3(0.0, -0.07, -0.078), Vector3(0.0, -0.47, 0.02), Vector2(0.135, 0.055), Vector2(0.11, 0.05), EnemyGeo.S_ARMOR_LIGHT)
	EnemyGeo.loft(k, Vector3(0.0, -0.10, 0.072), Vector3(0.0, -0.42, 0.105), Vector2(0.12, 0.05), Vector2(0.10, 0.045), EnemyGeo.S_ARMOR_DARK)
	# Schienbein-Hydraulik
	var hyd3_a := Vector3(sgn * 0.085, -0.07, 0.04)
	var hyd3_b := Vector3(sgn * 0.085, -0.42, 0.10)
	EnemyGeo.rod(k, hyd3_a, hyd3_b, 0.026, EnemyGeo.S_HYDRAULIC, 6)
	EnemyGeo.rod(k, hyd3_a, hyd3_a + (hyd3_b - hyd3_a) * 0.5, 0.04, EnemyGeo.S_METAL, 8)
	EnemyGeo.box(k, hyd3_a + Vector3(0.0, 0.02, 0.0), Vector3(0.075, 0.06, 0.07), EnemyGeo.S_HULL_DARK)
	# Fußgelenk mit Außenscheibe
	EnemyGeo.rod(k, Vector3(-0.11, -0.52, 0.10), Vector3(0.11, -0.52, 0.10), 0.10, EnemyGeo.S_JOINT, 10)
	EnemyGeo.rod(k, Vector3(sgn * 0.10, -0.52, 0.10), Vector3(sgn * 0.132, -0.52, 0.10), 0.062, EnemyGeo.S_METAL, 8)
	parts.append(EnemyGeo.part(shin_name, leg_name, knee, k))

	# Fuß als eigener Teil (Drehpunkt Fußgelenk): bleibt beim Gehen flach am Boden,
	# statt mit dem Schienbein in den Untergrund zu kippen.
	var f := EnemyGeo.begin()
	# Fuß: facettierter Körper, Sohle, Deckplatte, Zehenplatte und Krallen
	EnemyGeo.octa_loft(f, Vector3(0.0, -0.50, 0.04), Vector3(0.0, -0.685, 0.04), 0.28, 0.50, 0.05, 0.38, 0.74, 0.07, EnemyGeo.S_HULL_DARK)
	EnemyGeo.octa_loft(f, Vector3(0.0, -0.685, 0.04), Vector3(0.0, -0.72, 0.04), 0.385, 0.75, 0.07, 0.385, 0.75, 0.07, EnemyGeo.S_JOINT)
	EnemyGeo.octa_loft(f, Vector3(0.0, -0.55, 0.02), Vector3(0.0, -0.495, 0.02), 0.34, 0.54, 0.05, 0.25, 0.38, 0.04, EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.loft(f, Vector3(0.0, -0.575, -0.17), Vector3(0.0, -0.615, -0.40), Vector2(0.34, 0.085), Vector2(0.30, 0.07), EnemyGeo.S_ARMOR_LIGHT)
	for tx: float in [-0.105, 0.105]:
		EnemyGeo.loft(f, Vector3(tx, -0.60, -0.33), Vector3(tx * 1.1, -0.675, -0.47), Vector2(0.115, 0.075), Vector2(0.085, 0.045), EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.loft(f, Vector3(0.0, -0.60, -0.35), Vector3(0.0, -0.68, -0.49), Vector2(0.11, 0.07), Vector2(0.08, 0.045), EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.loft(f, Vector3(0.0, -0.59, 0.28), Vector3(0.0, -0.64, 0.42), Vector2(0.30, 0.085), Vector2(0.24, 0.06), EnemyGeo.S_ARMOR)
	EnemyGeo.spike(f, Vector3(0.0, -0.66, 0.38), Vector3(0.0, -0.70, 0.475), Vector2(0.12, 0.05), EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.loft(f, Vector3(sgn * 0.175, -0.56, 0.06), Vector3(sgn * 0.20, -0.66, 0.06), Vector2(0.03, 0.30), Vector2(0.035, 0.22), EnemyGeo.S_METAL)
	EnemyGeo.bolt(f, Vector3(0.0, -0.60, -0.16), EnemyGeo.S_METAL, 0.034)
	# Schneehäufchen auf dem Fuß
	EnemyGeo.snow_blob(f, Vector3(sgn * 0.05, -0.488, -0.08), 0.075, Vector2(1.35, 1.0), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(f, Vector3(-sgn * 0.05, -0.49, 0.17), 0.06, Vector2(1.2, 1.0), EnemyGeo.SNOW_BRIGHT)
	EnemyGeo.snow_blob(f, Vector3(sgn * 0.09, -0.565, -0.27), 0.055, Vector2(1.3, 1.0), EnemyGeo.SNOW)
	var foot_pivot := Vector3(0.0, -0.52, 0.10)
	parts.append(EnemyGeo.part_shifted("Foot" + leg_name.substr(3), shin_name, foot_pivot, f, -foot_pivot))


static func _build_cockpit(parts: Array) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	# --- Hüftblock mit Panzerplatten und Drehkragen ---------------------------------
	EnemyGeo.octa_loft(s, Vector3(0.0, -0.10, 0.02), Vector3(0.0, 0.26, 0.02), 0.62, 0.58, 0.06, 0.72, 0.66, 0.09, EnemyGeo.S_HULL_DARK)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.loft(s, Vector3(0.355 * side, 0.09, 0.22), Vector3(0.36 * side, 0.09, -0.20), Vector2(0.07, 0.26), Vector2(0.065, 0.22), EnemyGeo.S_ARMOR)
		EnemyGeo.bolt(s, Vector3(0.40 * side, 0.15, -0.12), EnemyGeo.S_METAL, 0.034)
		EnemyGeo.bolt(s, Vector3(0.40 * side, 0.04, 0.16), EnemyGeo.S_METAL, 0.034)
	EnemyGeo.loft(s, Vector3(0.0, 0.24, 0.02), Vector3(0.0, 0.31, 0.02), Vector2(0.52, 0.50), Vector2(0.58, 0.55), EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.rod(s, Vector3(0.0, 0.28, 0.02), Vector3(0.0, 0.37, 0.02), 0.21, EnemyGeo.S_JOINT, 10)
	# --- Facettierter Hauptkörper: Heck breit, Nase verjüngt -------------------------
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.60, 0.50), Vector3(0.0, 0.585, 0.06), 0.78, 0.60, 0.09, 0.92, 0.72, 0.10, EnemyGeo.S_ARMOR)
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.585, 0.06), Vector3(0.0, 0.55, -0.62), 0.92, 0.72, 0.10, 0.70, 0.56, 0.08, EnemyGeo.S_ARMOR)
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.20, 0.03), Vector3(0.0, 0.27, 0.03), 0.70, 0.80, 0.08, 0.82, 0.92, 0.10, EnemyGeo.S_ARMOR_DARK)
	# Seitliche Panzerplatten mit dunklen Einsätzen und Nieten
	for side: float in [-1.0, 1.0]:
		EnemyGeo.loft(s, Vector3(0.455 * side, 0.58, 0.40), Vector3(0.47 * side, 0.56, -0.30), Vector2(0.05, 0.46), Vector2(0.05, 0.40), EnemyGeo.S_ARMOR_LIGHT)
		EnemyGeo.loft(s, Vector3(0.482 * side, 0.52, 0.22), Vector3(0.486 * side, 0.52, -0.12), Vector2(0.02, 0.10), Vector2(0.02, 0.10), EnemyGeo.S_HULL_DARK)
		EnemyGeo.loft(s, Vector3(0.484 * side, 0.70, 0.30), Vector3(0.488 * side, 0.68, -0.20), Vector2(0.02, 0.035), Vector2(0.02, 0.035), EnemyGeo.S_ARMOR_DARK)
		EnemyGeo.bolt(s, Vector3(0.492 * side, 0.76, -0.26), EnemyGeo.S_METAL, 0.03)
		EnemyGeo.bolt(s, Vector3(0.492 * side, 0.76, 0.34), EnemyGeo.S_METAL, 0.03)
		# schräge Seitenfenster neben der Frontscheibe
		EnemyGeo.box(s, Vector3(0.242 * side, 0.66, -0.60), Vector3(0.10, 0.11, 0.05), EnemyGeo.GLASS)
		# Backenplatten (schräg)
		EnemyGeo.box_rot(s, Vector3(0.322 * side, 0.55, -0.575), Vector3(0.095, 0.30, 0.13), EnemyGeo.S_ARMOR_DARK, Vector3(0.0, 0.34 * side, 0.0))
	# --- Nase: Frontscheibe, rote Augen, Braue, Kinnlüftung, Unterkiefer --------------
	EnemyGeo.box_rot(s, Vector3(0.0, 0.672, -0.585), Vector3(0.56, 0.16, 0.05), EnemyGeo.S_ARMOR_DARK, Vector3(0.10, 0.0, 0.0))
	EnemyGeo.box_rot(s, Vector3(0.0, 0.672, -0.612), Vector3(0.50, 0.125, 0.03), EnemyGeo.GLASS, Vector3(0.10, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:
		EnemyGeo.box(g, Vector3(0.155 * side, 0.668, -0.632), Vector3(0.14, 0.066, 0.016), EnemyGeo.GLOW_RED)
		EnemyGeo.box(g, Vector3(0.155 * side, 0.668, -0.642), Vector3(0.08, 0.036, 0.008), EnemyGeo.GLOW_RED_HOT)
		EnemyGeo.box(s, Vector3(0.155 * side, 0.70, -0.64), Vector3(0.16, 0.028, 0.035), EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.box_rot(s, Vector3(0.0, 0.764, -0.565), Vector3(0.68, 0.07, 0.16), EnemyGeo.S_ARMOR_LIGHT, Vector3(0.30, 0.0, 0.0))
	EnemyGeo.box(s, Vector3(0.0, 0.585, -0.634), Vector3(0.50, 0.045, 0.035), EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.box(s, Vector3(0.0, 0.47, -0.624), Vector3(0.36, 0.085, 0.03), EnemyGeo.S_HULL_DARK)
	for k in 3:
		EnemyGeo.box(s, Vector3(0.0, 0.445 + 0.026 * float(k), -0.643), Vector3(0.26, 0.012, 0.02), EnemyGeo.S_ARMOR)
	EnemyGeo.loft(s, Vector3(0.0, 0.405, -0.40), Vector3(0.0, 0.39, -0.70), Vector2(0.58, 0.10), Vector2(0.46, 0.09), EnemyGeo.S_ARMOR_DARK)
	# --- Dach mit Luke, Periskop, Dachblaster und Schnee ----------------------------
	EnemyGeo.loft(s, Vector3(0.0, 0.88, 0.02), Vector3(0.0, 0.985, 0.02), Vector2(0.84, 0.90), Vector2(0.70, 0.76), EnemyGeo.S_ARMOR_LIGHT)
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.98, 0.14), Vector3(0.0, 1.045, 0.14), 0.34, 0.36, 0.06, 0.28, 0.30, 0.05, EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.box(s, Vector3(0.0, 1.056, 0.14), Vector3(0.25, 0.022, 0.27), EnemyGeo.S_ARMOR)
	EnemyGeo.box(s, Vector3(0.0, 1.01, 0.335), Vector3(0.16, 0.035, 0.03), EnemyGeo.S_HULL_DARK)
	EnemyGeo.box(s, Vector3(0.22, 1.03, 0.30), Vector3(0.10, 0.10, 0.10), EnemyGeo.S_HULL_DARK)
	EnemyGeo.box(s, Vector3(0.22, 1.03, 0.245), Vector3(0.055, 0.055, 0.015), EnemyGeo.GLASS)
	# Dachblaster auf Drehzapfen (erhöht die Silhouette)
	EnemyGeo.box(s, Vector3(-0.10, 0.995, -0.08), Vector3(0.15, 0.04, 0.15), EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.rod(s, Vector3(-0.10, 0.99, -0.08), Vector3(-0.10, 1.125, -0.08), 0.035, EnemyGeo.S_METAL, 8)
	EnemyGeo.box(s, Vector3(-0.10, 1.135, -0.10), Vector3(0.13, 0.06, 0.11), EnemyGeo.S_HULL_DARK)
	EnemyGeo.box(s, Vector3(-0.10, 1.175, -0.21), Vector3(0.075, 0.085, 0.30), EnemyGeo.S_METAL)
	EnemyGeo.rod(s, Vector3(-0.10, 1.178, -0.33), Vector3(-0.10, 1.178, -0.46), 0.042, EnemyGeo.S_ARMOR_DARK, 8)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(-0.10 + 0.022 * side, 1.178, -0.44), Vector3(-0.10 + 0.022 * side, 1.178, -0.64), 0.016, EnemyGeo.S_HULL_DARK, 6)
	EnemyGeo.box(s, Vector3(-0.10, 1.115, -0.13), Vector3(0.09, 0.09, 0.11), EnemyGeo.S_ARMOR_DARK)
	# Antenne mit Warnlicht
	EnemyGeo.box(s, Vector3(-0.30, 1.0, 0.33), Vector3(0.06, 0.07, 0.06), EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.rod(s, Vector3(-0.30, 1.01, 0.33), Vector3(-0.30, 1.405, 0.36), 0.015, EnemyGeo.S_METAL, 6)
	EnemyGeo.box(g, Vector3(-0.30, 1.425, 0.362), Vector3(0.045, 0.045, 0.045), EnemyGeo.GLOW_RED)
	# Schneehäufchen auf dem Dach und der Braue
	EnemyGeo.snow_blob(s, Vector3(-0.22, 0.998, -0.15), 0.11, Vector2(1.4, 1.0), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(s, Vector3(0.25, 0.994, 0.23), 0.10, Vector2(1.2, 1.3), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(s, Vector3(-0.04, 0.996, 0.40), 0.075, Vector2(1.5, 0.9), EnemyGeo.SNOW_BRIGHT)
	EnemyGeo.snow_blob(s, Vector3(0.30, 0.815, -0.50), 0.06, Vector2(1.4, 1.0), EnemyGeo.SNOW_BRIGHT)
	# --- Heckgenerator mit Lüftungsglühen, Auspuffrohren und Abschlepphaken -----------
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.55, 0.46), Vector3(0.0, 0.53, 0.74), 0.56, 0.50, 0.06, 0.50, 0.42, 0.05, EnemyGeo.S_HULL_DARK)
	EnemyGeo.box(s, Vector3(0.0, 0.53, 0.755), Vector3(0.44, 0.36, 0.03), EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.box(s, Vector3(0.0, 0.80, 0.57), Vector3(0.50, 0.06, 0.20), EnemyGeo.S_ARMOR_DARK)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.box(s, Vector3(0.262 * side, 0.55, 0.60), Vector3(0.02, 0.22, 0.10), EnemyGeo.S_ARMOR_DARK)
		EnemyGeo.box(g, Vector3(0.274 * side, 0.55, 0.60), Vector3(0.01, 0.16, 0.05), EnemyGeo.GLOW_AMBER)
		EnemyGeo.box(s, Vector3(0.12 * side, 0.56, 0.774), Vector3(0.075, 0.26, 0.012), EnemyGeo.S_JOINT)
		EnemyGeo.box(g, Vector3(0.12 * side, 0.56, 0.784), Vector3(0.04, 0.21, 0.012), EnemyGeo.GLOW_AMBER)
		EnemyGeo.rod(s, Vector3(0.17 * side, 0.72, 0.66), Vector3(0.17 * side, 0.88, 0.68), 0.032, EnemyGeo.S_METAL, 8)
		EnemyGeo.rod(s, Vector3(0.17 * side, 0.88, 0.68), Vector3(0.17 * side, 0.895, 0.681), 0.042, EnemyGeo.S_HULL_DARK, 8)
	EnemyGeo.box(g, Vector3(0.0, 0.50, 0.778), Vector3(0.04, 0.18, 0.010), EnemyGeo.GLOW_AMBER_HOT)
	EnemyGeo.box(s, Vector3(0.0, 0.40, 0.55), Vector3(0.70, 0.12, 0.10), EnemyGeo.S_ARMOR_DARK)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(0.27 * side, 0.40, 0.56), Vector3(0.27 * side, 0.40, 0.65), 0.03, EnemyGeo.S_METAL, 6)
	# --- Kinnkanonen (facettierte Gehäuse, Kühlrippen, Mündungsbremse) --------------
	for sy: float in [-0.165, 0.165]:
		EnemyGeo.box(s, Vector3(sy, 0.30, -0.745), Vector3(0.155, 0.155, 0.24), EnemyGeo.S_ARMOR_DARK)
		EnemyGeo.octa_loft(s, Vector3(sy, 0.30, -0.80), Vector3(sy, 0.30, -0.99), 0.135, 0.135, 0.03, 0.11, 0.11, 0.03, EnemyGeo.S_ARMOR_DARK)
		EnemyGeo.rod(s, Vector3(sy, 0.30, -0.86), Vector3(sy, 0.30, -1.30), 0.045, EnemyGeo.S_HULL_DARK, 8)
		EnemyGeo.rod(s, Vector3(sy, 0.30, -0.955), Vector3(sy, 0.30, -0.972), 0.062, EnemyGeo.S_METAL, 8)
		EnemyGeo.rod(s, Vector3(sy, 0.30, -0.985), Vector3(sy, 0.30, -1.002), 0.062, EnemyGeo.S_METAL, 8)
		EnemyGeo.box(s, Vector3(sy, 0.30, -1.33), Vector3(0.13, 0.13, 0.13), EnemyGeo.S_ARMOR_LIGHT)
		EnemyGeo.box(s, Vector3(sy, 0.30, -1.402), Vector3(0.06, 0.06, 0.012), EnemyGeo.GLASS)
		EnemyGeo.rod(s, Vector3(sy, 0.243, -0.88), Vector3(sy, 0.243, -1.08), 0.026, EnemyGeo.S_METAL, 6)
		EnemyGeo.box(s, Vector3(sy, 0.245, -0.90), Vector3(0.08, 0.05, 0.14), EnemyGeo.S_ARMOR_DARK)
	# --- Seitenkanonen und Raketenwerfer ------------------------------------------
	for side: float in [-1.0, 1.0]:
		EnemyGeo.octa_loft(s, Vector3(0.47 * side, 0.62, -0.22), Vector3(0.50 * side, 0.62, -0.46), 0.12, 0.16, 0.03, 0.12, 0.14, 0.03, EnemyGeo.S_ARMOR_DARK)
		EnemyGeo.rod(s, Vector3(0.50 * side, 0.62, -0.44), Vector3(0.50 * side, 0.62, -0.86), 0.038, EnemyGeo.S_HULL_DARK, 8)
		EnemyGeo.rod(s, Vector3(0.50 * side, 0.62, -0.70), Vector3(0.50 * side, 0.62, -0.72), 0.054, EnemyGeo.S_METAL, 8)
		EnemyGeo.box(s, Vector3(0.50 * side, 0.62, -0.885), Vector3(0.105, 0.105, 0.10), EnemyGeo.S_ARMOR_LIGHT)
		EnemyGeo.box(s, Vector3(0.50 * side, 0.62, -0.942), Vector3(0.048, 0.048, 0.012), EnemyGeo.GLASS)
		EnemyGeo.box(s, Vector3(0.44 * side, 0.55, -0.26), Vector3(0.10, 0.10, 0.14), EnemyGeo.S_ARMOR_DARK)
		# Raketenwerfer: facettiertes Gehäuse, rote Frontplatte, vier Rohre
		EnemyGeo.octa_loft(s, Vector3(0.49 * side, 0.335, 0.04), Vector3(0.49 * side, 0.335, -0.27), 0.14, 0.24, 0.03, 0.14, 0.24, 0.03, EnemyGeo.S_ARMOR_DARK)
		EnemyGeo.box(s, Vector3(0.49 * side, 0.335, -0.272), Vector3(0.115, 0.20, 0.03), EnemyGeo.S_ROCKET_RED)
		for tx: float in [-0.027, 0.027]:
			for ty: float in [-0.048, 0.048]:
				EnemyGeo.rod(s, Vector3(0.49 * side + tx, 0.335 + ty, -0.285), Vector3(0.49 * side + tx, 0.335 + ty, -0.305), 0.017, EnemyGeo.GLASS, 6)
		EnemyGeo.box(s, Vector3(0.44 * side, 0.36, -0.02), Vector3(0.08, 0.10, 0.16), EnemyGeo.S_ARMOR_DARK)
	parts.append(EnemyGeo.part("Cockpit", "", Vector3(0.0, 1.30, 0.0), s, g))
