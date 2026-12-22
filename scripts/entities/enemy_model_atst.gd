class_name EnemyModelAtSt
extends RefCounted
## AT-ST-Modell (ca. 2,4 m, mit Antenne 2,7 m): aufrecht gehender Scout-Läufer mit
## zwei Vogelbeinen (Oberschenkel, Kniescheibe, Schienbein, Hydraulikzylinder, große Füße),
## geschwungener Cockpitwanne, Frontsichtfenster mit roten Augen, Kinn- und Seitenkanonen,
## Raketenwerfern, Heckgenerator mit Lüftungsglühen, Dachluke und Schneeflecken.
## Bewegliche Teile: Cockpit (dreht/scannend, wippt), LegL/ShinL, LegR/ShinR.


static func build() -> Dictionary:
	var parts: Array = []
	_build_cockpit(parts)
	_build_leg(parts, "LegL", "ShinL", Vector3(-0.385, 1.30, 0.02), -1.0)
	_build_leg(parts, "LegR", "ShinR", Vector3(0.385, 1.30, 0.02), 1.0)
	return {"parts": parts, "height": 2.42, "radius": 0.78, "bar_y": 2.98, "bar_scale": 1.15, "snow_pos": Vector3(0.0, 0.07, 0.34), "snow_radius": 0.20, "snow_amount": 10}


static func _build_leg(parts: Array, leg_name: String, shin_name: String, pivot: Vector3, sgn: float) -> void:
	var knee := Vector3(sgn * 0.088, -0.58, -0.155)
	var s := EnemyGeo.begin()
	# Hüftgelenk und Hüftpanzer
	EnemyGeo.rod(s, Vector3(-0.13, 0.0, 0.0), Vector3(0.13, 0.0, 0.0), 0.135, EnemyGeo.S_JOINT, 10)
	EnemyGeo.box(s, Vector3(0.0, 0.02, 0.02), Vector3(0.24, 0.26, 0.34), EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.box(s, Vector3(sgn * 0.125, 0.02, 0.02), Vector3(0.035, 0.20, 0.26), EnemyGeo.S_ARMOR)
	EnemyGeo.bolt(s, Vector3(sgn * 0.148, 0.07, -0.06), EnemyGeo.S_METAL, 0.032)
	EnemyGeo.bolt(s, Vector3(sgn * 0.148, -0.03, 0.10), EnemyGeo.S_METAL, 0.032)
	# Oberschenkel mit Außenplatte
	EnemyGeo.limb(s, Vector3(0.0, 0.0, 0.0), knee, 0.21, 0.25, EnemyGeo.S_ARMOR)
	EnemyGeo.limb(s, Vector3(sgn * 0.055, -0.09, 0.0), Vector3(knee.x + sgn * 0.055, knee.y + 0.08, knee.z), 0.115, 0.25, EnemyGeo.S_ARMOR_LIGHT)
	# Hydraulikzylinder vorne
	var hyd_a := Vector3(0.0, -0.04, -0.15)
	var hyd_b := Vector3(knee.x * 0.75, -0.43, knee.z - 0.11)
	EnemyGeo.rod(s, hyd_a, hyd_b, 0.034, EnemyGeo.S_HYDRAULIC, 8)
	EnemyGeo.rod(s, hyd_a, hyd_a + (hyd_b - hyd_a) * 0.52, 0.052, EnemyGeo.S_METAL, 8)
	EnemyGeo.box(s, hyd_a + Vector3(0.0, 0.01, 0.03), Vector3(0.10, 0.09, 0.08), EnemyGeo.S_HULL_DARK)
	parts.append(EnemyGeo.part(leg_name, "", pivot, s))

	var k := EnemyGeo.begin()
	# Kniegelenk und Kniescheibe
	EnemyGeo.rod(k, Vector3(-0.13, 0.0, 0.0), Vector3(0.13, 0.0, 0.0), 0.118, EnemyGeo.S_JOINT, 10)
	EnemyGeo.box(k, Vector3(0.0, 0.02, -0.075), Vector3(0.20, 0.22, 0.20), EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.box(k, Vector3(0.0, 0.035, -0.165), Vector3(0.15, 0.13, 0.03), EnemyGeo.S_ARMOR_LIGHT)
	EnemyGeo.bolt(k, Vector3(-0.06, 0.08, -0.182), EnemyGeo.S_METAL, 0.028)
	EnemyGeo.bolt(k, Vector3(0.06, 0.08, -0.182), EnemyGeo.S_METAL, 0.028)
	# Schienbein mit Schienbeinschutz
	var ankle := Vector3(0.0, -0.52, 0.10)
	EnemyGeo.limb(k, Vector3(0.0, -0.02, 0.0), ankle, 0.165, 0.20, EnemyGeo.S_ARMOR)
	EnemyGeo.limb(k, Vector3(0.0, -0.07, -0.075), Vector3(0.0, -0.46, 0.02), 0.13, 0.065, EnemyGeo.S_ARMOR_LIGHT)
	var hyd2_a := Vector3(sgn * 0.085, -0.07, 0.03)
	var hyd2_b := Vector3(sgn * 0.085, -0.42, 0.09)
	EnemyGeo.rod(k, hyd2_a, hyd2_b, 0.026, EnemyGeo.S_HYDRAULIC, 8)
	EnemyGeo.rod(k, hyd2_a, hyd2_a + (hyd2_b - hyd2_a) * 0.5, 0.040, EnemyGeo.S_METAL, 8)
	# Fußgelenk
	EnemyGeo.rod(k, Vector3(-0.11, -0.52, 0.10), Vector3(0.11, -0.52, 0.10), 0.10, EnemyGeo.S_JOINT, 10)
	# Fuß: Sohle, Panzerplatte, Zehenplatte, Krallen, Ferse
	EnemyGeo.box(k, Vector3(0.0, -0.635, 0.04), Vector3(0.36, 0.17, 0.73), EnemyGeo.S_HULL_DARK)
	EnemyGeo.box(k, Vector3(0.0, -0.548, 0.03), Vector3(0.30, 0.05, 0.48), EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.box(k, Vector3(0.0, -0.605, -0.25), Vector3(0.32, 0.075, 0.19), EnemyGeo.S_ARMOR_LIGHT)
	for tx: float in [-0.10, 0.10]:
		EnemyGeo.box(k, Vector3(tx, -0.652, -0.335), Vector3(0.115, 0.08, 0.09), EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.box(k, Vector3(0.0, -0.605, 0.34), Vector3(0.30, 0.07, 0.12), EnemyGeo.S_ARMOR)
	EnemyGeo.box(k, Vector3(sgn * 0.185, -0.62, 0.06), Vector3(0.02, 0.10, 0.30), EnemyGeo.S_METAL)
	EnemyGeo.bolt(k, Vector3(0.0, -0.60, -0.16), EnemyGeo.S_METAL, 0.034)
	# Schneeklumpen auf dem Fuß
	EnemyGeo.ball(k, Vector3(sgn * 0.07, -0.545, -0.19), 0.085, EnemyGeo.SNOW, Vector3(1.35, 0.42, 1.0), 8, 5)
	EnemyGeo.ball(k, Vector3(-sgn * 0.06, -0.55, 0.16), 0.065, EnemyGeo.SNOW_BRIGHT, Vector3(1.2, 0.4, 1.0), 8, 5)
	parts.append(EnemyGeo.part(shin_name, leg_name, knee, k))


static func _build_cockpit(parts: Array) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	# Hüftblock und Hüftpanzer
	EnemyGeo.box(s, Vector3(0.0, 0.08, 0.02), Vector3(0.68, 0.32, 0.64), EnemyGeo.S_HULL_DARK)
	EnemyGeo.box_rot(s, Vector3(0.0, 0.10, -0.30), Vector3(0.56, 0.22, 0.08), EnemyGeo.S_ARMOR_DARK, Vector3(-0.25, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:
		EnemyGeo.box(s, Vector3(0.355 * side, 0.10, 0.02), Vector3(0.08, 0.25, 0.44), EnemyGeo.S_ARMOR)
		EnemyGeo.bolt(s, Vector3(0.398 * side, 0.16, -0.12), EnemyGeo.S_METAL, 0.034)
		EnemyGeo.bolt(s, Vector3(0.398 * side, 0.06, 0.16), EnemyGeo.S_METAL, 0.034)
	EnemyGeo.box(s, Vector3(0.0, 0.25, 0.02), Vector3(0.52, 0.05, 0.52), EnemyGeo.S_HULL_DARK)
	# Hauptkörper
	EnemyGeo.box(s, Vector3(0.0, 0.565, 0.03), Vector3(0.90, 0.60, 1.02), EnemyGeo.S_ARMOR)
	EnemyGeo.box(s, Vector3(0.0, 0.275, 0.03), Vector3(0.78, 0.06, 0.88), EnemyGeo.S_ARMOR_DARK)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.box(s, Vector3(0.463 * side, 0.55, 0.03), Vector3(0.075, 0.42, 0.84), EnemyGeo.S_ARMOR_LIGHT)
		EnemyGeo.box(s, Vector3(0.502 * side, 0.44, 0.03), Vector3(0.02, 0.09, 0.52), EnemyGeo.S_HULL_DARK)
		EnemyGeo.box(s, Vector3(0.503 * side, 0.70, -0.10), Vector3(0.02, 0.035, 0.42), EnemyGeo.S_ARMOR_DARK)
		EnemyGeo.bolt(s, Vector3(0.506 * side, 0.75, -0.30), EnemyGeo.S_METAL, 0.03)
		EnemyGeo.bolt(s, Vector3(0.506 * side, 0.75, 0.36), EnemyGeo.S_METAL, 0.03)
	# Nase mit Sichtfenster und roten Augen
	EnemyGeo.box(s, Vector3(0.0, 0.585, -0.615), Vector3(0.74, 0.54, 0.28), EnemyGeo.S_ARMOR)
	EnemyGeo.box(s, Vector3(0.0, 0.355, -0.57), Vector3(0.60, 0.13, 0.34), EnemyGeo.S_HULL_DARK)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.box(s, Vector3(0.32 * side, 0.43, -0.59), Vector3(0.10, 0.17, 0.20), EnemyGeo.S_ARMOR_DARK)
		EnemyGeo.box(s, Vector3(0.167 * side, 0.585, -0.752), Vector3(0.20, 0.10, 0.03), EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.box(s, Vector3(0.0, 0.67, -0.757), Vector3(0.50, 0.115, 0.022), EnemyGeo.GLASS)
	EnemyGeo.box(g, Vector3(-0.155, 0.672, -0.768), Vector3(0.14, 0.075, 0.016), EnemyGeo.GLOW_RED)
	EnemyGeo.box(g, Vector3(0.155, 0.672, -0.768), Vector3(0.14, 0.075, 0.016), EnemyGeo.GLOW_RED)
	EnemyGeo.box(g, Vector3(-0.155, 0.672, -0.777), Vector3(0.08, 0.04, 0.008), EnemyGeo.GLOW_RED_HOT)
	EnemyGeo.box(g, Vector3(0.155, 0.672, -0.777), Vector3(0.08, 0.04, 0.008), EnemyGeo.GLOW_RED_HOT)
	EnemyGeo.box(s, Vector3(0.0, 0.745, -0.758), Vector3(0.66, 0.07, 0.04), EnemyGeo.S_ARMOR_LIGHT)
	EnemyGeo.box(s, Vector3(0.0, 0.565, -0.758), Vector3(0.50, 0.05, 0.04), EnemyGeo.S_ARMOR_DARK)
	for k in 3:
		EnemyGeo.box(s, Vector3(0.0, 0.52 - 0.028 * float(k), -0.753), Vector3(0.30, 0.016, 0.02), EnemyGeo.S_HULL_DARK)
	# Dach mit Luke, Bevel, Periskop und Schneeflecken
	EnemyGeo.box(s, Vector3(0.0, 0.895, 0.03), Vector3(0.86, 0.085, 0.98), EnemyGeo.S_ARMOR_LIGHT)
	EnemyGeo.box_rot(s, Vector3(0.0, 0.84, -0.46), Vector3(0.78, 0.075, 0.22), EnemyGeo.S_ARMOR_LIGHT, Vector3(-0.35, 0.0, 0.0))
	EnemyGeo.box(s, Vector3(0.0, 0.965, 0.10), Vector3(0.34, 0.08, 0.36), EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.box(s, Vector3(0.0, 1.018, 0.10), Vector3(0.26, 0.032, 0.28), EnemyGeo.S_ARMOR)
	EnemyGeo.box(s, Vector3(0.20, 0.975, 0.30), Vector3(0.09, 0.10, 0.09), EnemyGeo.S_HULL_DARK)
	EnemyGeo.rod(s, Vector3(-0.20, 0.94, 0.30), Vector3(-0.20, 1.06, 0.30), 0.035, EnemyGeo.S_HULL_DARK, 8)
	EnemyGeo.box(s, Vector3(-0.24, 0.946, -0.18), Vector3(0.26, 0.022, 0.26), EnemyGeo.SNOW)
	EnemyGeo.box(s, Vector3(0.24, 0.944, 0.26), Vector3(0.20, 0.020, 0.30), EnemyGeo.SNOW)
	EnemyGeo.box(s, Vector3(-0.06, 0.944, 0.38), Vector3(0.28, 0.018, 0.12), EnemyGeo.SNOW_BRIGHT)
	EnemyGeo.box(s, Vector3(0.30, 0.846, -0.45), Vector3(0.15, 0.02, 0.13), EnemyGeo.SNOW_BRIGHT)
	# Heckgenerator mit Lüftungsglühen
	EnemyGeo.box(s, Vector3(0.0, 0.53, 0.585), Vector3(0.58, 0.52, 0.22), EnemyGeo.S_HULL_DARK)
	EnemyGeo.box(s, Vector3(0.0, 0.53, 0.70), Vector3(0.52, 0.44, 0.03), EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.box(s, Vector3(0.0, 0.78, 0.57), Vector3(0.50, 0.06, 0.20), EnemyGeo.S_ARMOR_DARK)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.box(s, Vector3(0.295 * side, 0.55, 0.585), Vector3(0.02, 0.25, 0.10), EnemyGeo.S_ARMOR_DARK)
		EnemyGeo.box(g, Vector3(0.307 * side, 0.55, 0.585), Vector3(0.01, 0.18, 0.05), EnemyGeo.GLOW_AMBER)
		EnemyGeo.box(s, Vector3(0.14 * side, 0.56, 0.718), Vector3(0.085, 0.26, 0.012), EnemyGeo.S_JOINT)
		EnemyGeo.box(g, Vector3(0.14 * side, 0.56, 0.727), Vector3(0.045, 0.21, 0.012), EnemyGeo.GLOW_AMBER)
	EnemyGeo.box(g, Vector3(0.0, 0.50, 0.722), Vector3(0.045, 0.18, 0.010), EnemyGeo.GLOW_AMBER_HOT)
	# Antenne mit Warnlicht
	EnemyGeo.box(s, Vector3(-0.305, 0.94, 0.36), Vector3(0.06, 0.06, 0.06), EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.rod(s, Vector3(-0.305, 0.96, 0.36), Vector3(-0.305, 1.36, 0.39), 0.015, EnemyGeo.S_METAL, 6)
	EnemyGeo.box(g, Vector3(-0.305, 1.378, 0.392), Vector3(0.045, 0.045, 0.045), EnemyGeo.GLOW_RED)
	# Kinnkanonen (beide Seiten) mit Mündungsbremse und Bohrung
	for sy: float in [-0.165, 0.165]:
		EnemyGeo.box(s, Vector3(sy, 0.30, -0.745), Vector3(0.155, 0.155, 0.26), EnemyGeo.S_ARMOR_DARK)
		EnemyGeo.rod(s, Vector3(sy, 0.30, -0.80), Vector3(sy, 0.30, -1.30), 0.05, EnemyGeo.S_HULL_DARK, 10)
		EnemyGeo.rod(s, Vector3(sy, 0.30, -0.955), Vector3(sy, 0.30, -0.985), 0.064, EnemyGeo.S_METAL, 10)
		EnemyGeo.box(s, Vector3(sy, 0.30, -1.33), Vector3(0.13, 0.13, 0.14), EnemyGeo.S_ARMOR_LIGHT)
		EnemyGeo.box(s, Vector3(sy, 0.30, -1.406), Vector3(0.06, 0.06, 0.016), EnemyGeo.GLASS)
		EnemyGeo.box(s, Vector3(sy, 0.245, -0.92), Vector3(0.08, 0.05, 0.16), EnemyGeo.S_ARMOR_DARK)
	# Seitenkanonen und Raketenwerfer
	for side: float in [-1.0, 1.0]:
		EnemyGeo.box(s, Vector3(0.49 * side, 0.62, -0.37), Vector3(0.15, 0.15, 0.28), EnemyGeo.S_ARMOR_DARK)
		EnemyGeo.rod(s, Vector3(0.50 * side, 0.62, -0.48), Vector3(0.50 * side, 0.62, -0.86), 0.042, EnemyGeo.S_HULL_DARK, 8)
		EnemyGeo.rod(s, Vector3(0.50 * side, 0.62, -0.70), Vector3(0.50 * side, 0.62, -0.725), 0.056, EnemyGeo.S_METAL, 8)
		EnemyGeo.box(s, Vector3(0.50 * side, 0.62, -0.88), Vector3(0.11, 0.11, 0.10), EnemyGeo.S_ARMOR_LIGHT)
		EnemyGeo.box(s, Vector3(0.50 * side, 0.62, -0.936), Vector3(0.05, 0.05, 0.012), EnemyGeo.GLASS)
		EnemyGeo.box(s, Vector3(0.44 * side, 0.55, -0.26), Vector3(0.10, 0.10, 0.14), EnemyGeo.S_ARMOR_DARK)
		EnemyGeo.box(s, Vector3(0.49 * side, 0.335, -0.09), Vector3(0.14, 0.23, 0.35), EnemyGeo.S_ARMOR_DARK)
		EnemyGeo.box(s, Vector3(0.49 * side, 0.335, -0.272), Vector3(0.11, 0.19, 0.03), EnemyGeo.S_ROCKET_RED)
		for tx: float in [-0.027, 0.027]:
			for ty: float in [-0.048, 0.048]:
				EnemyGeo.box(s, Vector3(0.49 * side + tx, 0.335 + ty, -0.292), Vector3(0.035, 0.035, 0.02), EnemyGeo.GLASS)
		EnemyGeo.box(s, Vector3(0.44 * side, 0.36, -0.02), Vector3(0.08, 0.10, 0.16), EnemyGeo.S_ARMOR_DARK)
	# Stoßstange unten
	EnemyGeo.box(s, Vector3(0.0, 0.40, 0.53), Vector3(0.70, 0.12, 0.10), EnemyGeo.S_ARMOR_DARK)
	parts.append(EnemyGeo.part("Cockpit", "", Vector3(0.0, 1.30, 0.0), s, g))
