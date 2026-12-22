class_name EnemyModelAtAt
extends RefCounted
## AT-AT-Modell (ca. 5,5 m lang, 3,3 m hoch): schwerer vierbeiniger Läufer mit
## gepanzertem Rumpf, Seitenschürzen mit dunklen Einsätzen, Schneeflecken auf dem Dach,
## Heckmotor mit zwei glühenden Düsen, Balghals, Kopf mit Sichtschlitz, roten Augen,
## Backenkanonen, schweren Kinnkanonen und Dachantenne.
## Bewegliche Teile: Body, Head, vier Beinpaare (LegFL/FR/BL/BR mit ShinFL/FR/BL/BR).


static func build() -> Dictionary:
	var parts: Array = []
	_build_body(parts)
	_build_head(parts)
	_build_leg(parts, "LegFL", "ShinFL", Vector3(-0.675, 2.12, -1.12), -1.0)
	_build_leg(parts, "LegFR", "ShinFR", Vector3(0.675, 2.12, -1.12), 1.0)
	_build_leg(parts, "LegBL", "ShinBL", Vector3(-0.675, 2.12, 0.70), -1.0)
	_build_leg(parts, "LegBR", "ShinBR", Vector3(0.675, 2.12, 0.70), 1.0)
	return {"parts": parts, "height": 3.32, "radius": 1.25, "bar_y": 3.75, "bar_scale": 1.70, "snow_pos": Vector3(0.0, 0.12, 0.95), "snow_radius": 0.40, "snow_amount": 14}


static func _build_leg(parts: Array, leg_name: String, shin_name: String, pivot: Vector3, sgn: float) -> void:
	var knee := Vector3(sgn * 0.185, -0.94, 0.16)
	var s := EnemyGeo.begin()
	# Hüftgelenk, Hüftgehäuse und Außenkappe
	EnemyGeo.rod(s, Vector3(-0.17, 0.0, 0.0), Vector3(0.17, 0.0, 0.0), 0.20, EnemyGeo.A_JOINT, 12)
	EnemyGeo.box(s, Vector3(0.0, 0.02, 0.02), Vector3(0.34, 0.36, 0.46), EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.box(s, Vector3(sgn * 0.18, 0.02, 0.02), Vector3(0.05, 0.28, 0.36), EnemyGeo.A_ARMOR)
	EnemyGeo.bolt(s, Vector3(sgn * 0.21, 0.08, -0.08), EnemyGeo.S_METAL, 0.045)
	EnemyGeo.bolt(s, Vector3(sgn * 0.21, -0.05, 0.12), EnemyGeo.S_METAL, 0.045)
	# Oberschenkel mit Außenplatte
	EnemyGeo.limb(s, Vector3(0.0, 0.0, 0.0), knee, 0.27, 0.34, EnemyGeo.A_ARMOR)
	EnemyGeo.limb(s, Vector3(sgn * 0.06, -0.11, 0.0), Vector3(knee.x + sgn * 0.06, knee.y + 0.10, knee.z), 0.13, 0.36, EnemyGeo.A_ARMOR_LIGHT)
	# Hydraulikzylinder vorne
	var hyd_a := Vector3(sgn * 0.02, -0.08, -0.21)
	var hyd_b := Vector3(knee.x * 0.8, -0.72, knee.z - 0.05)
	EnemyGeo.rod(s, hyd_a, hyd_b, 0.042, EnemyGeo.A_HYDRAULIC, 8)
	EnemyGeo.rod(s, hyd_a, hyd_a + (hyd_b - hyd_a) * 0.5, 0.062, EnemyGeo.S_METAL, 8)
	EnemyGeo.box(s, hyd_a + Vector3(0.0, 0.01, 0.03), Vector3(0.12, 0.11, 0.10), EnemyGeo.A_HULL_DARK)
	parts.append(EnemyGeo.part(leg_name, "", pivot, s))

	var k := EnemyGeo.begin()
	# Kniegelenk und Kniescheibe
	EnemyGeo.rod(k, Vector3(-0.18, 0.0, 0.0), Vector3(0.18, 0.0, 0.0), 0.18, EnemyGeo.A_JOINT, 12)
	EnemyGeo.box(k, Vector3(0.0, 0.02, -0.20), Vector3(0.32, 0.30, 0.26), EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.box(k, Vector3(0.0, 0.02, -0.335), Vector3(0.24, 0.20, 0.03), EnemyGeo.A_ARMOR_LIGHT)
	EnemyGeo.bolt(k, Vector3(-0.08, 0.04, -0.352), EnemyGeo.S_METAL, 0.04)
	EnemyGeo.bolt(k, Vector3(0.08, 0.04, -0.352), EnemyGeo.S_METAL, 0.04)
	# Schienbein mit Schutzplatte und Hydraulik
	var ankle := Vector3(0.0, -0.95, -0.16)
	EnemyGeo.limb(k, Vector3(0.0, -0.02, 0.0), ankle, 0.25, 0.31, EnemyGeo.A_ARMOR)
	EnemyGeo.limb(k, Vector3(0.0, -0.13, -0.13), Vector3(0.0, -0.84, -0.21), 0.18, 0.075, EnemyGeo.A_ARMOR_LIGHT)
	var hyd2_a := Vector3(sgn * 0.10, -0.10, 0.02)
	var hyd2_b := Vector3(sgn * 0.10, -0.74, -0.06)
	EnemyGeo.rod(k, hyd2_a, hyd2_b, 0.034, EnemyGeo.A_HYDRAULIC, 8)
	EnemyGeo.rod(k, hyd2_a, hyd2_a + (hyd2_b - hyd2_a) * 0.5, 0.050, EnemyGeo.S_METAL, 8)
	EnemyGeo.rod(k, Vector3(-0.16, -0.95, -0.16), Vector3(0.16, -0.95, -0.16), 0.155, EnemyGeo.A_JOINT, 12)
	EnemyGeo.box(k, Vector3(sgn * 0.21, -0.80, -0.12), Vector3(0.08, 0.30, 0.20), EnemyGeo.A_ARMOR_DARK)
	# Schwerer Fuß: Sohle, Panzerplatte, Zehenplatte, Krallen, Ferse
	EnemyGeo.box(k, Vector3(0.0, -1.075, -0.205), Vector3(0.58, 0.21, 0.73), EnemyGeo.A_HULL_DARK)
	EnemyGeo.box(k, Vector3(0.0, -0.995, -0.20), Vector3(0.48, 0.06, 0.56), EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.box(k, Vector3(0.0, -1.085, -0.50), Vector3(0.55, 0.16, 0.22), EnemyGeo.A_ARMOR_LIGHT)
	for tx: float in [-0.17, 0.17]:
		EnemyGeo.box(k, Vector3(tx, -1.135, -0.635), Vector3(0.16, 0.12, 0.12), EnemyGeo.A_HULL_DARK)
	EnemyGeo.box(k, Vector3(0.0, -1.085, 0.13), Vector3(0.52, 0.15, 0.10), EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.bolt(k, Vector3(-0.18, -1.02, -0.40), EnemyGeo.S_METAL, 0.04)
	EnemyGeo.bolt(k, Vector3(0.18, -1.02, -0.40), EnemyGeo.S_METAL, 0.04)
	# Schneeklumpen am Fuß
	EnemyGeo.ball(k, Vector3(sgn * 0.12, -0.985, -0.40), 0.10, EnemyGeo.SNOW, Vector3(1.3, 0.42, 1.1), 8, 5)
	EnemyGeo.ball(k, Vector3(-sgn * 0.14, -0.99, 0.0), 0.075, EnemyGeo.SNOW_BRIGHT, Vector3(1.2, 0.4, 1.0), 8, 5)
	parts.append(EnemyGeo.part(shin_name, leg_name, knee, k))


static func _build_body(parts: Array) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	# Bauch, Hauptpanzer, Dach
	EnemyGeo.box(s, Vector3(0.0, -0.115, 0.05), Vector3(1.26, 0.22, 2.86), EnemyGeo.A_BELLY)
	EnemyGeo.box(s, Vector3(0.0, 0.475, 0.10), Vector3(1.50, 0.95, 3.20), EnemyGeo.A_ARMOR)
	EnemyGeo.box(s, Vector3(0.0, 1.015, 0.10), Vector3(1.42, 0.13, 3.06), EnemyGeo.A_ARMOR_LIGHT)
	EnemyGeo.box(s, Vector3(0.0, 1.095, 0.10), Vector3(1.20, 0.05, 2.70), EnemyGeo.A_ARMOR)
	# Dachluke und Dachlukendeckel
	EnemyGeo.box(s, Vector3(0.0, 1.155, 0.42), Vector3(0.42, 0.08, 0.60), EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.box(s, Vector3(0.0, 1.20, 0.42), Vector3(0.34, 0.03, 0.50), EnemyGeo.A_ARMOR)
	# Schneeflecken auf dem Dach
	EnemyGeo.box(s, Vector3(-0.38, 1.135, 0.60), Vector3(0.44, 0.022, 0.56), EnemyGeo.SNOW)
	EnemyGeo.box(s, Vector3(0.40, 1.135, -0.35), Vector3(0.36, 0.02, 0.60), EnemyGeo.SNOW)
	EnemyGeo.box(s, Vector3(0.12, 1.135, 1.18), Vector3(0.52, 0.02, 0.24), EnemyGeo.SNOW_BRIGHT)
	EnemyGeo.box(s, Vector3(-0.42, 1.135, -0.75), Vector3(0.30, 0.02, 0.36), EnemyGeo.SNOW_BRIGHT)
	EnemyGeo.box(s, Vector3(0.36, 1.135, 0.86), Vector3(0.26, 0.018, 0.30), EnemyGeo.SNOW)
	EnemyGeo.box(s, Vector3(-0.05, 1.132, -0.30), Vector3(0.46, 0.018, 0.22), EnemyGeo.SNOW)
	# Seitenschürzen mit dunklen Einsätzen, Zierleisten und Nieten
	for side: float in [-1.0, 1.0]:
		EnemyGeo.box(s, Vector3(0.835 * side, 0.50, 0.05), Vector3(0.09, 0.78, 2.56), EnemyGeo.A_ARMOR_LIGHT)
		EnemyGeo.box(s, Vector3(0.885 * side, 0.44, -0.28), Vector3(0.02, 0.34, 0.84), EnemyGeo.A_HULL_DARK)
		EnemyGeo.box(s, Vector3(0.885 * side, 0.44, 0.72), Vector3(0.02, 0.34, 0.84), EnemyGeo.A_HULL_DARK)
		EnemyGeo.box(s, Vector3(0.888 * side, 0.79, 0.05), Vector3(0.02, 0.06, 2.46), EnemyGeo.A_ARMOR_DARK)
		EnemyGeo.box(s, Vector3(0.888 * side, 0.62, 0.22), Vector3(0.02, 0.09, 0.26), EnemyGeo.A_HULL_DARK)
		for i in 6:
			EnemyGeo.box(s, Vector3(0.888 * side, 0.80, -1.0 + 0.42 * float(i)), Vector3(0.026, 0.04, 0.07), EnemyGeo.A_HULL_DARK)
		EnemyGeo.box(s, Vector3(0.757 * side, 0.86, 0.10), Vector3(0.03, 0.07, 3.0), EnemyGeo.A_ARMOR_DARK)
		EnemyGeo.box(s, Vector3(0.762 * side, 0.68, -0.9), Vector3(0.025, 0.10, 0.28), EnemyGeo.A_ARMOR_DARK)
		EnemyGeo.box(s, Vector3(0.762 * side, 0.68, 0.5), Vector3(0.025, 0.10, 0.22), EnemyGeo.A_ARMOR_LIGHT)
		EnemyGeo.box(s, Vector3(0.84 * side, 0.898, -0.55), Vector3(0.085, 0.02, 0.36), EnemyGeo.SNOW)
		EnemyGeo.box(s, Vector3(0.84 * side, 0.898, 0.42), Vector3(0.085, 0.02, 0.28), EnemyGeo.SNOW_BRIGHT)
	# Frontschürze und Heckplatte
	EnemyGeo.box(s, Vector3(0.0, 0.34, -1.405), Vector3(1.36, 0.42, 0.10), EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.box(s, Vector3(0.0, 0.40, 1.705), Vector3(1.44, 0.55, 0.08), EnemyGeo.A_ARMOR_DARK)
	# Heckmotor mit zwei Düsen
	EnemyGeo.box(s, Vector3(0.0, 0.46, 1.84), Vector3(0.92, 0.62, 0.30), EnemyGeo.A_HULL_DARK)
	EnemyGeo.box(s, Vector3(0.0, 0.46, 2.0), Vector3(0.80, 0.50, 0.05), EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.box(s, Vector3(0.0, 0.79, 1.86), Vector3(0.70, 0.05, 0.22), EnemyGeo.A_ARMOR_DARK)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(0.24 * side, 0.46, 1.99), Vector3(0.24 * side, 0.46, 2.13), 0.125, EnemyGeo.S_JOINT, 12)
		EnemyGeo.rod(g, Vector3(0.24 * side, 0.46, 2.115), Vector3(0.24 * side, 0.46, 2.142), 0.09, EnemyGeo.GLOW_AMBER, 12)
		EnemyGeo.rod(g, Vector3(0.24 * side, 0.46, 2.14), Vector3(0.24 * side, 0.46, 2.156), 0.045, EnemyGeo.GLOW_AMBER_HOT, 10)
	for k in 3:
		EnemyGeo.box(s, Vector3(0.0, 0.24 + 0.05 * float(k), 2.028), Vector3(0.34, 0.022, 0.012), EnemyGeo.A_BELLY)
	# Halsaufnahme vorne
	EnemyGeo.box(s, Vector3(0.0, 0.46, -1.56), Vector3(0.86, 0.58, 0.34), EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.box(s, Vector3(0.0, 0.46, -1.80), Vector3(0.74, 0.46, 0.08), EnemyGeo.A_HULL_DARK)
	parts.append(EnemyGeo.part("Body", "", Vector3(0.0, 2.10, 0.10), s, g))


static func _build_head(parts: Array) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	# Balghals in drei Segmenten mit Kabeln
	for k in 3:
		var col := EnemyGeo.A_ARMOR_LIGHT if k % 2 == 0 else EnemyGeo.A_HULL_DARK
		EnemyGeo.box(s, Vector3(0.0, 0.02, -0.09 - 0.12 * float(k)), Vector3(0.62 - 0.03 * float(k), 0.44 - 0.02 * float(k), 0.10), col)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(0.30 * side, 0.12, 0.0), Vector3(0.30 * side, 0.06, -0.36), 0.03, EnemyGeo.S_METAL, 8)
	# Kopfkörper, Dach und Schnee
	EnemyGeo.box(s, Vector3(0.0, -0.275, -1.145), Vector3(1.05, 0.75, 0.79), EnemyGeo.A_ARMOR)
	EnemyGeo.box(s, Vector3(0.0, 0.155, -1.145), Vector3(0.92, 0.11, 0.66), EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.box(s, Vector3(0.0, 0.215, -1.13), Vector3(0.80, 0.03, 0.50), EnemyGeo.A_ARMOR_LIGHT)
	EnemyGeo.box(s, Vector3(0.16, 0.236, -1.10), Vector3(0.34, 0.02, 0.36), EnemyGeo.SNOW)
	EnemyGeo.box(s, Vector3(-0.22, 0.234, -1.24), Vector3(0.22, 0.018, 0.20), EnemyGeo.SNOW_BRIGHT)
	# Heckplatte mit Lüftungsschlitzen, Sensorbox und Antenne
	EnemyGeo.box(s, Vector3(0.0, -0.20, -0.755), Vector3(0.90, 0.60, 0.05), EnemyGeo.A_ARMOR_DARK)
	for k in 3:
		EnemyGeo.box(s, Vector3(0.0, -0.10 - 0.08 * float(k), -0.725), Vector3(0.54, 0.035, 0.02), EnemyGeo.A_HULL_DARK)
	EnemyGeo.box(s, Vector3(0.0, 0.12, -0.88), Vector3(0.26, 0.12, 0.14), EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.rod(s, Vector3(0.30, 0.21, -0.95), Vector3(0.30, 0.48, -0.92), 0.013, EnemyGeo.S_METAL, 6)
	EnemyGeo.box(g, Vector3(0.30, 0.497, -0.918), Vector3(0.04, 0.04, 0.04), EnemyGeo.GLOW_RED)
	# Frontpanzer, Braue, Sichtschlitz mit roten Augen
	EnemyGeo.box(s, Vector3(0.0, -0.28, -1.585), Vector3(0.94, 0.52, 0.08), EnemyGeo.A_ARMOR_LIGHT)
	EnemyGeo.box(s, Vector3(0.0, -0.01, -1.60), Vector3(0.88, 0.09, 0.07), EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.box(s, Vector3(0.0, -0.13, -1.632), Vector3(0.76, 0.115, 0.03), EnemyGeo.GLASS)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.box(g, Vector3(0.17 * side, -0.128, -1.652), Vector3(0.14, 0.06, 0.014), EnemyGeo.GLOW_RED)
		EnemyGeo.box(g, Vector3(0.17 * side, -0.128, -1.662), Vector3(0.075, 0.03, 0.008), EnemyGeo.GLOW_RED_HOT)
	# Unterkiefer und Kinnplatten
	EnemyGeo.box(s, Vector3(0.0, -0.585, -1.42), Vector3(0.84, 0.16, 0.60), EnemyGeo.A_ARMOR_DARK)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.box(s, Vector3(0.24 * side, -0.665, -1.44), Vector3(0.26, 0.05, 0.48), EnemyGeo.A_ARMOR)
		# Backen, Backenfenster, Backenkanone
		EnemyGeo.box(s, Vector3(0.565 * side, -0.30, -1.22), Vector3(0.09, 0.30, 0.60), EnemyGeo.A_ARMOR_DARK)
		EnemyGeo.box(s, Vector3(0.612 * side, -0.25, -1.28), Vector3(0.02, 0.10, 0.32), EnemyGeo.GLASS)
		EnemyGeo.box(s, Vector3(0.60 * side, -0.43, -1.34), Vector3(0.08, 0.11, 0.42), EnemyGeo.A_HULL_DARK)
		EnemyGeo.rod(s, Vector3(0.60 * side, -0.43, -1.50), Vector3(0.60 * side, -0.43, -1.86), 0.032, EnemyGeo.S_METAL, 8)
		EnemyGeo.box(s, Vector3(0.60 * side, -0.43, -1.88), Vector3(0.075, 0.075, 0.085), EnemyGeo.A_ARMOR_LIGHT)
		# Schwere Kinnkanone mit Mündungsbremse und Bohrung
		EnemyGeo.box(s, Vector3(0.27 * side, -0.63, -1.43), Vector3(0.17, 0.20, 0.30), EnemyGeo.A_ARMOR_DARK)
		EnemyGeo.rod(s, Vector3(0.27 * side, -0.66, -1.45), Vector3(0.27 * side, -0.66, -2.05), 0.058, EnemyGeo.A_HULL_DARK, 10)
		EnemyGeo.rod(s, Vector3(0.27 * side, -0.66, -1.72), Vector3(0.27 * side, -0.66, -1.75), 0.074, EnemyGeo.S_METAL, 10)
		EnemyGeo.box(s, Vector3(0.27 * side, -0.66, -2.06), Vector3(0.14, 0.14, 0.16), EnemyGeo.A_ARMOR_LIGHT)
		EnemyGeo.box(s, Vector3(0.27 * side, -0.66, -2.146), Vector3(0.07, 0.07, 0.016), EnemyGeo.GLASS)
		EnemyGeo.box(s, Vector3(0.27 * side, -0.60, -1.62), Vector3(0.10, 0.08, 0.16), EnemyGeo.A_ARMOR_DARK)
	parts.append(EnemyGeo.part("Head", "", Vector3(0.0, 2.60, -1.66), s, g))
