class_name EnemyModelTrooper
extends RefCounted
## Sturmtruppler-Modell (ca. 1,87 m): weißer Plattenpanzer über dunklem Anzug,
## Helm mit Visor, Atemmaske und Ohrenkapseln, Rückpack mit Atemventilen und Antenne,
## Blastergewehr im Anschlag. Variante 1 trägt das orange Kommando-Schulterstück.
## Bewegliche Teile: Torso, Head, ArmL, ArmR, LegL/KneeL, LegR/KneeR.


static func build(variant: int) -> Dictionary:
	var parts: Array = []
	_build_torso(parts, variant)
	_build_head(parts, variant)
	_build_arm(parts, "ArmL", Vector3(-0.275, 1.425, 0.0), -1.0)
	_build_arm(parts, "ArmR", Vector3(0.275, 1.425, 0.0), 1.0)
	_build_leg(parts, "LegL", "KneeL", Vector3(-0.135, 0.95, 0.0))
	_build_leg(parts, "LegR", "KneeR", Vector3(0.135, 0.95, 0.0))
	return {"parts": parts, "height": 1.87, "radius": 0.42, "bar_y": 2.08, "bar_scale": 0.82}


static func _build_torso(parts: Array, variant: int) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	# Becken, Gürtel, Taschen und Schrittplatte
	EnemyGeo.box(s, Vector3(0, 1.02, 0.0), Vector3(0.34, 0.16, 0.24), EnemyGeo.T_SUIT)
	EnemyGeo.box(s, Vector3(0, 1.075, 0.0), Vector3(0.37, 0.055, 0.27), EnemyGeo.T_DARK)
	EnemyGeo.box(s, Vector3(0, 1.075, -0.14), Vector3(0.075, 0.05, 0.025), EnemyGeo.T_STEEL)
	EnemyGeo.box(s, Vector3(0, 0.975, -0.10), Vector3(0.15, 0.13, 0.07), EnemyGeo.T_ARMOR_SHADE)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.box(s, Vector3(0.175 * side, 1.055, -0.05), Vector3(0.06, 0.085, 0.10), EnemyGeo.T_ARMOR)
		EnemyGeo.box(s, Vector3(0.175 * side, 1.105, -0.05), Vector3(0.064, 0.02, 0.085), EnemyGeo.T_DARK)
		EnemyGeo.box(s, Vector3(0.09 * side, 1.05, 0.135), Vector3(0.10, 0.08, 0.05), EnemyGeo.T_ARMOR_SHADE)
		EnemyGeo.box(s, Vector3(0.187 * side, 1.075, 0.02), Vector3(0.02, 0.05, 0.05), EnemyGeo.T_STEEL)
	# Bauch und Brustkorb
	EnemyGeo.box(s, Vector3(0, 1.165, 0.0), Vector3(0.33, 0.17, 0.22), EnemyGeo.T_SUIT)
	EnemyGeo.box(s, Vector3(0, 1.165, -0.115), Vector3(0.285, 0.105, 0.05), EnemyGeo.T_ARMOR)
	EnemyGeo.box(s, Vector3(0, 1.115, -0.125), Vector3(0.30, 0.03, 0.035), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(s, Vector3(0, 1.215, -0.125), Vector3(0.30, 0.03, 0.035), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(s, Vector3(0, 1.34, 0.0), Vector3(0.40, 0.25, 0.24), EnemyGeo.T_SUIT)
	EnemyGeo.box(s, Vector3(0, 1.36, -0.135), Vector3(0.44, 0.215, 0.07), EnemyGeo.T_ARMOR)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.box(s, Vector3(0.107 * side, 1.405, -0.172), Vector3(0.185, 0.10, 0.035), EnemyGeo.T_ARMOR_LIGHT)
		EnemyGeo.box(s, Vector3(0.215 * side, 1.455, 0.0), Vector3(0.10, 0.075, 0.25), EnemyGeo.T_ARMOR_SHADE)
		EnemyGeo.box(s, Vector3(0.228 * side, 1.47, 0.0), Vector3(0.02, 0.03, 0.19), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.box(s, Vector3(0, 1.30, -0.176), Vector3(0.30, 0.035, 0.03), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(s, Vector3(0, 1.36, 0.125), Vector3(0.42, 0.22, 0.06), EnemyGeo.T_ARMOR)
	EnemyGeo.box(s, Vector3(0, 1.485, 0.0), Vector3(0.36, 0.06, 0.22), EnemyGeo.T_ARMOR)
	# Steuergerät auf der Brust mit Leuchtdioden
	EnemyGeo.box(s, Vector3(0.105, 1.335, -0.18), Vector3(0.12, 0.075, 0.035), EnemyGeo.T_DARK)
	EnemyGeo.box(g, Vector3(0.072, 1.352, -0.20), Vector3(0.026, 0.016, 0.008), EnemyGeo.GLOW_CYAN)
	EnemyGeo.box(g, Vector3(0.106, 1.352, -0.20), Vector3(0.022, 0.016, 0.008), EnemyGeo.GLOW_AMBER)
	EnemyGeo.box(g, Vector3(0.132, 1.325, -0.20), Vector3(0.02, 0.014, 0.008), EnemyGeo.GLOW_RED)
	# Halsdichtung
	EnemyGeo.rod(s, Vector3(0, 1.47, 0), Vector3(0, 1.535, 0), 0.088, EnemyGeo.T_SUIT, 10)
	# Rückpack mit Atemventilen, Schläuchen und Antenne
	EnemyGeo.box(s, Vector3(0, 1.33, 0.19), Vector3(0.30, 0.34, 0.13), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(s, Vector3(0, 1.505, 0.19), Vector3(0.26, 0.035, 0.11), EnemyGeo.T_ARMOR)
	EnemyGeo.box(s, Vector3(0, 1.20, 0.19), Vector3(0.24, 0.04, 0.10), EnemyGeo.T_DARK)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(0.085 * side, 1.50, 0.225), Vector3(0.085 * side, 1.575, 0.225), 0.032, EnemyGeo.T_STEEL, 8)
		EnemyGeo.box(s, Vector3(0.085 * side, 1.584, 0.225), Vector3(0.055, 0.02, 0.055), EnemyGeo.T_DARK)
		EnemyGeo.box(s, Vector3(0.155 * side, 1.44, 0.01), Vector3(0.045, 0.035, 0.27), EnemyGeo.T_DARK)
	EnemyGeo.rod(s, Vector3(0.125, 1.52, 0.235), Vector3(0.125, 1.88, 0.255), 0.008, EnemyGeo.T_DARK, 5)
	EnemyGeo.box(g, Vector3(0.125, 1.897, 0.256), Vector3(0.03, 0.03, 0.03), EnemyGeo.GLOW_RED)
	# Schulterstück links: weißer Glockenpanzer oder oranges Kommando-Schulterstück
	if variant == 1:
		EnemyGeo.box(s, Vector3(-0.285, 1.505, 0.0), Vector3(0.155, 0.06, 0.25), EnemyGeo.T_PAULDRON)
		EnemyGeo.box(s, Vector3(-0.30, 1.47, 0.0), Vector3(0.125, 0.05, 0.235), EnemyGeo.T_PAULDRON.darkened(0.2))
		EnemyGeo.box(s, Vector3(-0.36, 1.498, 0.0), Vector3(0.022, 0.05, 0.20), EnemyGeo.T_ARMOR_LIGHT)
	else:
		EnemyGeo.box(s, Vector3(-0.285, 1.49, 0.0), Vector3(0.14, 0.085, 0.235), EnemyGeo.T_ARMOR)
		EnemyGeo.box(s, Vector3(-0.285, 1.535, 0.0), Vector3(0.10, 0.02, 0.20), EnemyGeo.T_ARMOR_LIGHT)
	# Blastergewehr im Anschlag (rechte Hand am Griff, linke am Vorderschaft)
	EnemyGeo.box(s, Vector3(0.115, 1.12, -0.30), Vector3(0.055, 0.075, 0.40), EnemyGeo.T_GUNMETAL)
	EnemyGeo.box(s, Vector3(0.115, 1.165, -0.30), Vector3(0.04, 0.02, 0.30), EnemyGeo.T_STEEL)
	EnemyGeo.box(s, Vector3(0.115, 1.10, 0.015), Vector3(0.05, 0.085, 0.20), EnemyGeo.T_GUNMETAL)
	EnemyGeo.box(s, Vector3(0.115, 1.065, -0.31), Vector3(0.045, 0.125, 0.07), EnemyGeo.T_STEEL)
	EnemyGeo.box(s, Vector3(0.115, 1.072, -0.475), Vector3(0.045, 0.06, 0.10), EnemyGeo.T_GUNMETAL)
	EnemyGeo.box(s, Vector3(0.115, 1.178, -0.235), Vector3(0.046, 0.046, 0.17), EnemyGeo.T_STEEL)
	EnemyGeo.box(g, Vector3(0.115, 1.178, -0.324), Vector3(0.03, 0.03, 0.012), EnemyGeo.GLOW_CYAN)
	EnemyGeo.rod(s, Vector3(0.115, 1.125, -0.49), Vector3(0.115, 1.125, -0.72), 0.022, EnemyGeo.T_STEEL, 8)
	EnemyGeo.rod(s, Vector3(0.115, 1.125, -0.70), Vector3(0.115, 1.125, -0.76), 0.032, EnemyGeo.T_GUNMETAL, 8)
	for k in 3:
		var fz := -0.55 - 0.045 * float(k)
		EnemyGeo.rod(s, Vector3(0.115, 1.125, fz), Vector3(0.115, 1.125, fz - 0.02), 0.036, EnemyGeo.T_GUNMETAL, 8)
	parts.append(EnemyGeo.part("Torso", "", Vector3.ZERO, s, g))


static func _build_head(parts: Array, variant: int) -> void:
	var s := EnemyGeo.begin()
	# Hals
	EnemyGeo.rod(s, Vector3(0, 0.0, 0), Vector3(0, 0.06, 0), 0.07, EnemyGeo.T_SUIT, 8)
	# Helmdom und Nackenschale
	EnemyGeo.ball(s, Vector3(0, 0.185, -0.005), 0.165, EnemyGeo.T_ARMOR, Vector3(1.0, 1.03, 1.08), 16, 10)
	EnemyGeo.box(s, Vector3(0, 0.14, 0.10), Vector3(0.20, 0.11, 0.08), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(s, Vector3(0, 0.352, 0.0), Vector3(0.055, 0.03, 0.23), EnemyGeo.T_ARMOR_LIGHT)
	# Wangen, Braue, Visor
	for side: float in [-1.0, 1.0]:
		EnemyGeo.box_rot(s, Vector3(0.105 * side, 0.13, -0.085), Vector3(0.075, 0.15, 0.13), EnemyGeo.T_ARMOR_SHADE, Vector3(0.0, 0.42 * side, 0.0))
		EnemyGeo.box_rot(s, Vector3(0.115 * side, 0.195, -0.125), Vector3(0.09, 0.10, 0.05), EnemyGeo.T_ARMOR, Vector3(0.0, 0.30 * side, 0.0))
		EnemyGeo.rod(s, Vector3(0.152 * side, 0.20, -0.005), Vector3(0.186 * side, 0.20, -0.005), 0.052, EnemyGeo.T_ARMOR_SHADE, 10)
		EnemyGeo.rod(s, Vector3(0.184 * side, 0.20, -0.005), Vector3(0.202 * side, 0.20, -0.005), 0.022, EnemyGeo.T_STEEL, 8)
		EnemyGeo.rod(s, Vector3(0.058 * side, 0.158, -0.168), Vector3(0.10 * side, 0.10, -0.132), 0.017, EnemyGeo.T_DARK, 6)
		if variant == 1:
			EnemyGeo.box(s, Vector3(0.128 * side, 0.305, 0.0), Vector3(0.035, 0.02, 0.10), EnemyGeo.T_PAULDRON)
	EnemyGeo.box(s, Vector3(0, 0.236, -0.136), Vector3(0.285, 0.038, 0.07), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.box(s, Vector3(0, 0.206, -0.152), Vector3(0.25, 0.058, 0.05), EnemyGeo.GLASS)
	EnemyGeo.box(s, Vector3(0, 0.172, -0.158), Vector3(0.27, 0.022, 0.045), EnemyGeo.T_ARMOR_SHADE)
	# Atemmaske mit Gittern und Kinnbügel
	EnemyGeo.box(s, Vector3(0, 0.122, -0.172), Vector3(0.135, 0.06, 0.035), EnemyGeo.T_DARK)
	for k in 3:
		EnemyGeo.box(s, Vector3(-0.036 + 0.036 * float(k), 0.122, -0.192), Vector3(0.022, 0.05, 0.018), EnemyGeo.T_STEEL)
	EnemyGeo.box(s, Vector3(0, 0.082, -0.145), Vector3(0.19, 0.028, 0.08), EnemyGeo.T_DARK)
	EnemyGeo.box(s, Vector3(0, 0.205, -0.186), Vector3(0.30, 0.022, 0.03), EnemyGeo.T_ARMOR_SHADE)
	parts.append(EnemyGeo.part("Head", "", Vector3(0.0, 1.50, 0.0), s))


static func _build_arm(parts: Array, node_name: String, pivot: Vector3, side: float) -> void:
	var s := EnemyGeo.begin()
	# Schulterkugel und Oberarm
	EnemyGeo.ball(s, Vector3(0.0, 0.0, 0.0), 0.078, EnemyGeo.T_SUIT, Vector3(1.0, 0.92, 1.0), 8, 5)
	EnemyGeo.limb(s, Vector3(0.0, 0.0, 0.0), Vector3(0.02 * side, -0.215, -0.02), 0.115, 0.12, EnemyGeo.T_ARMOR)
	EnemyGeo.box(s, Vector3(0.02 * side, -0.085, 0.03), Vector3(0.10, 0.05, 0.05), EnemyGeo.T_SUIT)
	EnemyGeo.ball(s, Vector3(0.02 * side, -0.215, -0.02), 0.06, EnemyGeo.T_DARK, Vector3.ONE, 8, 5)
	# Unterarm und Hand
	var elbow := Vector3(0.02 * side, -0.215, -0.02)
	var hand := Vector3(-0.145 * side, -0.345, -0.16)
	EnemyGeo.limb(s, elbow, hand, 0.105, 0.11, EnemyGeo.T_ARMOR)
	EnemyGeo.limb(s, elbow + Vector3(0.0, -0.03, 0.0), elbow + (hand - elbow) * 0.45, 0.055, 0.125, EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.box_rot(s, hand, Vector3(0.085, 0.10, 0.11), EnemyGeo.T_DARK, Vector3(0.35, 0.0, 0.0))
	EnemyGeo.box(s, Vector3(0.01 * side, 0.045, 0.0), Vector3(0.13, 0.035, 0.20), EnemyGeo.T_ARMOR_SHADE)
	parts.append(EnemyGeo.part(node_name, "", pivot, s))


static func _build_leg(parts: Array, leg_name: String, knee_name: String, pivot: Vector3) -> void:
	var s := EnemyGeo.begin()
	# Oberschenkel mit Hüftkugel und dunklem Gelenkstreifen
	EnemyGeo.ball(s, Vector3(0.0, -0.005, 0.0), 0.082, EnemyGeo.T_SUIT, Vector3(1.0, 0.9, 1.0), 8, 5)
	EnemyGeo.limb(s, Vector3(0.0, 0.0, 0.0), Vector3(0.0, -0.40, -0.025), 0.155, 0.185, EnemyGeo.T_ARMOR)
	EnemyGeo.limb(s, Vector3(0.045, -0.05, 0.02), Vector3(0.045, -0.36, -0.01), 0.04, 0.15, EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(s, Vector3(0.0, -0.16, -0.115), Vector3(0.115, 0.20, 0.03), EnemyGeo.T_ARMOR_LIGHT)
	parts.append(EnemyGeo.part(leg_name, "", pivot, s))

	var k := EnemyGeo.begin()
	# Kniegelenk und Kniescheibe
	EnemyGeo.ball(k, Vector3(0.0, 0.0, 0.0), 0.062, EnemyGeo.T_DARK, Vector3.ONE, 8, 5)
	EnemyGeo.box(k, Vector3(0.0, 0.005, -0.035), Vector3(0.135, 0.11, 0.135), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(k, Vector3(0.0, 0.005, -0.105), Vector3(0.10, 0.075, 0.025), EnemyGeo.T_ARMOR_LIGHT)
	# Schienbein mit Frontplatte
	EnemyGeo.limb(k, Vector3(0.0, -0.02, 0.0), Vector3(0.0, -0.36, 0.025), 0.13, 0.15, EnemyGeo.T_ARMOR)
	EnemyGeo.limb(k, Vector3(0.0, -0.075, -0.055), Vector3(0.0, -0.31, -0.022), 0.105, 0.05, EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.box(k, Vector3(0.0, -0.36, -0.058), Vector3(0.10, 0.045, 0.04), EnemyGeo.T_STEEL)
	# Stiefel mit Sohle, Zehenkappe und Fersenplatte
	EnemyGeo.box(k, Vector3(0.0, -0.47, -0.04), Vector3(0.148, 0.115, 0.28), EnemyGeo.T_DARK)
	EnemyGeo.box(k, Vector3(0.0, -0.478, -0.157), Vector3(0.138, 0.085, 0.085), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(k, Vector3(0.0, -0.515, -0.04), Vector3(0.155, 0.03, 0.30), EnemyGeo.T_SUIT)
	EnemyGeo.box(k, Vector3(0.0, -0.43, 0.085), Vector3(0.115, 0.06, 0.035), EnemyGeo.T_STEEL)
	EnemyGeo.bolt(k, Vector3(0.06, -0.44, -0.10), EnemyGeo.T_ARMOR_LIGHT, 0.022)
	parts.append(EnemyGeo.part(knee_name, leg_name, Vector3(0.0, -0.42, -0.025), k))
