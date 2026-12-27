class_name EnemyModelScout
extends RefCounted
## Schneespäher-Modell (Hoth-Fraktion, ca. 1,86 m) im Low-Poly-Stil: schlanker, leicht
## gepanzerter Spähtruppler mit Parka, Fellkapuze, großer Schneebrille mit leuchtender
## Linse, Atemfilter, halbem Kapuzenumhang, Recon-Rucksack mit Schlafrolle und Antenne,
## kompaktem Spähblaster in der rechten Hand und langen Schneeschuhen an den Stiefeln.
## Silhouette: schmal, hochbeinig, mit langen Ski statt schwerer Stiefel.
## Bewegliche Teile: Torso, Head, ArmL, ArmR, LegL/KneeL/FootL, LegR/KneeR/FootR.

const PARKA := Color(0.34, 0.47, 0.63)
const PARKA_LIGHT := Color(0.45, 0.59, 0.74)
const FUR := Color(0.93, 0.95, 0.99)
const CLOTH := Color(0.80, 0.86, 0.93)
const ACCENT := Color(0.86, 0.47, 0.20)
const LENS := Color(0.20, 0.48, 0.70)


static func build() -> Dictionary:
	var parts: Array = []
	_build_torso(parts)
	_build_head(parts)
	_build_arm(parts, "ArmL", Vector3(-0.245, 1.36, 0.0), Vector3(-0.07, -0.22, 0.02), Vector3(-0.05, -0.40, -0.10), -1.0, false)
	_build_arm(parts, "ArmR", Vector3(0.245, 1.36, 0.0), Vector3(0.075, -0.225, -0.10), Vector3(0.03, -0.375, -0.26), 1.0, true)
	_build_leg(parts, "LegL", "KneeL", Vector3(-0.115, 0.90, 0.0), -1.0)
	_build_leg(parts, "LegR", "KneeR", Vector3(0.115, 0.90, 0.0), 1.0)
	return {"parts": parts, "height": 1.86, "radius": 0.42, "bar_y": 2.06, "bar_scale": 0.78}


static func _build_torso(parts: Array) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	# --- Becken, Parkasaum, Gürtel und Taschen ----------------------------------------
	EnemyGeo.loft(s, Vector3(0, 0.86, 0.0), Vector3(0, 1.02, 0.0), Vector2(0.25, 0.17), Vector2(0.28, 0.195), EnemyGeo.T_SUIT)
	EnemyGeo.loft(s, Vector3(0, 1.075, 0.0), Vector3(0, 0.885, 0.0), Vector2(0.325, 0.225), Vector2(0.305, 0.21), PARKA)
	EnemyGeo.box(s, Vector3(0, 1.015, 0.0), Vector3(0.315, 0.052, 0.23), EnemyGeo.T_DARK)
	EnemyGeo.box(s, Vector3(0, 1.015, -0.122), Vector3(0.07, 0.05, 0.026), EnemyGeo.T_STEEL)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.loft(s, Vector3(0.155 * side, 1.035, -0.055), Vector3(0.16 * side, 0.955, -0.06), Vector2(0.055, 0.095), Vector2(0.06, 0.10), CLOTH)
		EnemyGeo.box(s, Vector3(0.155 * side, 1.035, -0.056), Vector3(0.064, 0.024, 0.10), EnemyGeo.T_DARK)
		EnemyGeo.box(s, Vector3(0.155 * side, 0.985, -0.112), Vector3(0.036, 0.028, 0.014), ACCENT)
	# Kletterrolle am rechten Gürtel
	EnemyGeo.rod(s, Vector3(0.175, 0.925, 0.04), Vector3(0.192, 0.925, 0.02), 0.062, CLOTH, 10)
	EnemyGeo.rod(s, Vector3(0.192, 0.925, 0.02), Vector3(0.196, 0.925, 0.015), 0.03, EnemyGeo.T_DARK, 8)
	# --- Jacke, Brustpanzer und Klettergurt -------------------------------------------
	EnemyGeo.loft(s, Vector3(0.0, 1.02, 0.0), Vector3(0.0, 1.20, 0.0), Vector2(0.285, 0.195), Vector2(0.315, 0.215), PARKA)
	EnemyGeo.loft(s, Vector3(0.0, 1.20, 0.0), Vector3(0.0, 1.40, 0.0), Vector2(0.315, 0.215), Vector2(0.37, 0.235), PARKA)
	EnemyGeo.loft(s, Vector3(0.0, 1.205, -0.10), Vector3(0.0, 1.385, -0.095), Vector2(0.295, 0.065), Vector2(0.355, 0.075), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.loft(s, Vector3(0.0, 1.24, -0.142), Vector3(0.0, 1.36, -0.14), Vector2(0.12, 0.03), Vector2(0.16, 0.035), EnemyGeo.T_ARMOR)
	EnemyGeo.box(s, Vector3(0.0, 1.30, -0.165), Vector3(0.035, 0.035, 0.012), ACCENT)
	# schräger Brustgurt mit Magazintaschen
	EnemyGeo.box_rot(s, Vector3(0.0, 1.30, -0.155), Vector3(0.075, 0.30, 0.022), EnemyGeo.T_DARK, Vector3(0.0, 0.0, 0.62))
	for k in 2:
		EnemyGeo.box_rot(s, Vector3(-0.075 + 0.05 * float(k), 1.275 - 0.06 * float(k), -0.17), Vector3(0.055, 0.085, 0.04), CLOTH, Vector3(0.0, 0.0, 0.62))
		EnemyGeo.box_rot(s, Vector3(-0.075 + 0.05 * float(k), 1.318 - 0.06 * float(k), -0.17), Vector3(0.06, 0.022, 0.046), ACCENT, Vector3(0.0, 0.0, 0.62))
	# --- Halber Kapuzenumhang über Rücken und linker Schulter ------------------------
	EnemyGeo.loft(s, Vector3(0.0, 1.415, 0.125), Vector3(0.0, 1.03, 0.20), Vector2(0.38, 0.045), Vector2(0.50, 0.035), PARKA_LIGHT)
	EnemyGeo.spike(s, Vector3(-0.17, 1.04, 0.20), Vector3(-0.18, 0.93, 0.215), Vector2(0.16, 0.035), PARKA_LIGHT)
	EnemyGeo.spike(s, Vector3(0.0, 1.03, 0.205), Vector3(0.0, 0.90, 0.22), Vector2(0.18, 0.035), PARKA_LIGHT)
	EnemyGeo.spike(s, Vector3(0.17, 1.04, 0.20), Vector3(0.18, 0.94, 0.215), Vector2(0.16, 0.035), PARKA_LIGHT)
	EnemyGeo.box(s, Vector3(0.0, 1.05, 0.196), Vector3(0.46, 0.035, 0.04), CLOTH)
	EnemyGeo.loft(s, Vector3(-0.10, 1.425, 0.045), Vector3(-0.30, 1.265, 0.03), Vector2(0.24, 0.05), Vector2(0.21, 0.04), PARKA_LIGHT)
	EnemyGeo.loft(s, Vector3(-0.24, 1.30, 0.025), Vector3(-0.31, 1.19, 0.02), Vector2(0.18, 0.04), Vector2(0.15, 0.035), PARKA)
	# --- Leichter Schulterpanzer rechts + Fellkragen ---------------------------------
	EnemyGeo.loft(s, Vector3(0.185, 1.415, 0.0), Vector3(0.30, 1.375, 0.0), Vector2(0.12, 0.21), Vector2(0.10, 0.18), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.385, 0.0), Vector3(0.0, 1.455, 0.005), 0.31, 0.27, 0.08, 0.25, 0.22, 0.07, FUR)
	# --- Recon-Rucksack mit Schlafrolle, Antenne und Schnee --------------------------
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.16, 0.155), Vector3(0.0, 1.41, 0.165), 0.26, 0.13, 0.035, 0.28, 0.15, 0.04, CLOTH)
	EnemyGeo.box(s, Vector3(0.0, 1.19, 0.238), Vector3(0.20, 0.06, 0.02), EnemyGeo.T_DARK)
	EnemyGeo.box(s, Vector3(0.0, 1.19, 0.246), Vector3(0.07, 0.035, 0.012), EnemyGeo.T_STEEL)
	EnemyGeo.rod(s, Vector3(-0.19, 1.43, 0.175), Vector3(0.19, 1.43, 0.175), 0.052, CLOTH, 10)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(0.19 * side, 1.43, 0.175), Vector3(0.205 * side, 1.43, 0.175), 0.056, EnemyGeo.T_DARK, 10)
		EnemyGeo.box(s, Vector3(0.135 * side, 1.43, 0.175), Vector3(0.026, 0.115, 0.115), ACCENT)
	EnemyGeo.rod(s, Vector3(0.115, 1.40, 0.19), Vector3(0.15, 1.64, 0.235), 0.009, EnemyGeo.T_DARK, 6)
	EnemyGeo.box(g, Vector3(0.152, 1.655, 0.238), Vector3(0.026, 0.026, 0.026), EnemyGeo.GLOW_CYAN)
	EnemyGeo.snow_blob(s, Vector3(-0.05, 1.455, 0.155), 0.05, Vector2(1.4, 1.0), EnemyGeo.SNOW)
	# --- Halsdichtung ---------------------------------------------------------------
	EnemyGeo.rod(s, Vector3(0, 1.39, 0), Vector3(0, 1.47, 0), 0.072, EnemyGeo.T_SUIT, 10)
	parts.append(EnemyGeo.part("Torso", "", Vector3.ZERO, s, g))


static func _build_head(parts: Array) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	# --- Kapuze (Stoffsack hinter und über dem Helm) ---------------------------------
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.02, 0.03), Vector3(0.0, 0.17, 0.02), 0.28, 0.26, 0.08, 0.31, 0.28, 0.09, PARKA)
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.17, 0.02), Vector3(0.0, 0.335, 0.035), 0.31, 0.28, 0.09, 0.20, 0.19, 0.06, PARKA)
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.325, 0.035), Vector3(0.0, 0.385, 0.03), 0.20, 0.19, 0.06, 0.09, 0.09, 0.03, PARKA_LIGHT)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.loft(s, Vector3(0.15 * side, 0.05, -0.005), Vector3(0.148 * side, 0.30, -0.005), Vector2(0.055, 0.075), Vector2(0.05, 0.08), FUR)
	EnemyGeo.loft(s, Vector3(-0.145, 0.338, 0.0), Vector3(0.145, 0.338, 0.0), Vector2(0.17, 0.046), Vector2(0.17, 0.046), FUR)
	# --- Schlanker Helm darunter -----------------------------------------------------
	EnemyGeo.loft(s, Vector3(0.0, 0.075, -0.005), Vector3(0.0, 0.255, 0.0), Vector2(0.185, 0.20), Vector2(0.175, 0.185), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.loft(s, Vector3(0.0, 0.255, 0.0), Vector3(0.0, 0.325, 0.01), Vector2(0.175, 0.185), Vector2(0.11, 0.12), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.box(s, Vector3(0.0, 0.337, 0.02), Vector3(0.06, 0.028, 0.16), EnemyGeo.T_ARMOR)
	EnemyGeo.box(s, Vector3(0.0, 0.332, -0.085), Vector3(0.20, 0.028, 0.04), EnemyGeo.T_ARMOR)
	# --- Große Schneebrille mit leuchtender Linse ------------------------------------
	EnemyGeo.box(s, Vector3(0.0, 0.206, -0.094), Vector3(0.222, 0.078, 0.046), EnemyGeo.T_DARK)
	EnemyGeo.box(s, Vector3(0.0, 0.206, -0.116), Vector3(0.192, 0.056, 0.02), LENS)
	EnemyGeo.box(g, Vector3(-0.045, 0.214, -0.128), Vector3(0.07, 0.014, 0.008), Color(0.60, 0.88, 1.0))
	EnemyGeo.box(g, Vector3(0.055, 0.198, -0.128), Vector3(0.036, 0.010, 0.008), Color(0.38, 0.72, 0.96))
	for side: float in [-1.0, 1.0]:
		EnemyGeo.box(s, Vector3(0.098 * side, 0.206, 0.01), Vector3(0.022, 0.042, 0.21), EnemyGeo.T_DARK)
		EnemyGeo.box(s, Vector3(0.112 * side, 0.206, -0.07), Vector3(0.026, 0.06, 0.05), EnemyGeo.T_ARMOR)
	# --- Atem-/Kinntuch mit Filterdose ---------------------------------------------
	EnemyGeo.loft(s, Vector3(0.0, 0.03, -0.08), Vector3(0.0, 0.142, -0.088), Vector2(0.19, 0.08), Vector2(0.20, 0.07), CLOTH)
	EnemyGeo.box(s, Vector3(0.0, 0.11, -0.126), Vector3(0.11, 0.014, 0.012), PARKA)
	EnemyGeo.rod(s, Vector3(-0.10, 0.105, -0.115), Vector3(-0.145, 0.092, -0.142), 0.032, EnemyGeo.T_STEEL, 8)
	EnemyGeo.rod(s, Vector3(-0.145, 0.092, -0.142), Vector3(-0.156, 0.088, -0.148), 0.022, EnemyGeo.T_DARK, 8)
	# --- Antenne und Schnee auf der Kapuze ------------------------------------------
	EnemyGeo.rod(s, Vector3(0.13, 0.27, 0.02), Vector3(0.155, 0.47, 0.055), 0.008, EnemyGeo.T_DARK, 6)
	EnemyGeo.box(g, Vector3(0.158, 0.484, 0.058), Vector3(0.024, 0.024, 0.024), EnemyGeo.GLOW_CYAN)
	EnemyGeo.snow_blob(s, Vector3(-0.03, 0.345, 0.075), 0.055, Vector2(1.3, 1.0), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(s, Vector3(0.08, 0.33, 0.06), 0.038, Vector2(1.1, 1.0), EnemyGeo.SNOW_BRIGHT)
	parts.append(EnemyGeo.part("Head", "", Vector3(0.0, 1.44, 0.0), s, g))


static func _build_arm(parts: Array, node_name: String, pivot: Vector3, elbow: Vector3, hand: Vector3, side: float, with_blaster: bool) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	EnemyGeo.ball(s, Vector3.ZERO, 0.068, PARKA, Vector3(1.0, 0.94, 1.0), 8, 5)
	EnemyGeo.loft(s, elbow * 0.08, elbow, Vector2(0.098, 0.105), Vector2(0.085, 0.09), PARKA)
	EnemyGeo.ball(s, elbow, 0.052, EnemyGeo.T_DARK, Vector3.ONE, 8, 5)
	EnemyGeo.ball(s, elbow + Vector3(side * 0.02, 0.0, 0.02), 0.046, EnemyGeo.T_ARMOR_LIGHT, Vector3(0.9, 0.9, 1.0), 8, 4)
	var fore := hand - elbow
	var wrist := elbow + fore * 0.84
	EnemyGeo.loft(s, elbow + fore * 0.07, wrist, Vector2(0.086, 0.09), Vector2(0.07, 0.074), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.loft(s, elbow + fore * 0.22 + Vector3(side * 0.026, 0.015, 0.0), elbow + fore * 0.66 + Vector3(side * 0.026, 0.015, 0.0), Vector2(0.036, 0.06), Vector2(0.032, 0.055), PARKA_LIGHT)
	EnemyGeo.loft(s, wrist, elbow + fore * 0.93, Vector2(0.068, 0.072), Vector2(0.064, 0.068), EnemyGeo.T_SUIT)
	var fdir := fore.normalized()
	EnemyGeo.loft(s, elbow + fore * 0.92, hand + fdir * 0.03, Vector2(0.076, 0.082), Vector2(0.07, 0.076), EnemyGeo.T_DARK)
	EnemyGeo.box_rot(s, hand + Vector3(0.0, 0.024, -0.018), Vector3(0.064, 0.03, 0.062), ACCENT, Vector3(0.2, 0.0, 0.0))
	if with_blaster:
		# Kompakter Spähblaster mit kurzem Lauf, Zielhilfe und leuchtender Mündung
		var bx := hand.x
		var by := hand.y - 0.02
		EnemyGeo.box(s, Vector3(bx, by - 0.035, hand.z - 0.03), Vector3(0.044, 0.09, 0.048), EnemyGeo.T_GUNMETAL)
		EnemyGeo.box(s, Vector3(bx, by, hand.z - 0.10), Vector3(0.05, 0.078, 0.26), EnemyGeo.T_GUNMETAL)
		EnemyGeo.box(s, Vector3(bx, by + 0.04, hand.z - 0.10), Vector3(0.034, 0.018, 0.22), EnemyGeo.T_STEEL)
		EnemyGeo.box(s, Vector3(bx, by + 0.058, hand.z - 0.10), Vector3(0.028, 0.028, 0.13), EnemyGeo.T_DARK)
		EnemyGeo.box(g, Vector3(bx, by + 0.058, hand.z - 0.03), Vector3(0.016, 0.016, 0.008), EnemyGeo.GLOW_CYAN)
		EnemyGeo.box(s, Vector3(bx, by - 0.01, hand.z - 0.25), Vector3(0.04, 0.05, 0.09), EnemyGeo.T_STEEL)
		EnemyGeo.rod(s, Vector3(bx, by, hand.z - 0.23), Vector3(bx, by, hand.z - 0.40), 0.017, EnemyGeo.T_STEEL, 8)
		EnemyGeo.rod(s, Vector3(bx, by, hand.z - 0.395), Vector3(bx, by, hand.z - 0.425), 0.027, EnemyGeo.T_GUNMETAL, 8)
		EnemyGeo.box(s, Vector3(bx, by, hand.z - 0.428), Vector3(0.028, 0.028, 0.008), EnemyGeo.GLASS)
		EnemyGeo.rod(s, Vector3(bx, by - 0.048, hand.z - 0.20), Vector3(bx, by - 0.048, hand.z - 0.30), 0.016, EnemyGeo.T_DARK, 6)
	parts.append(EnemyGeo.part(node_name, "", pivot, s, g))


static func _build_leg(parts: Array, leg_name: String, knee_name: String, pivot: Vector3, side: float) -> void:
	var s := EnemyGeo.begin()
	EnemyGeo.ball(s, Vector3(0.0, -0.005, 0.0), 0.074, PARKA, Vector3(1.0, 0.92, 1.0), 8, 5)
	var knee := Vector3(0.0, -0.40, -0.02)
	EnemyGeo.loft(s, Vector3(0, -0.02, 0.0), knee, Vector2(0.125, 0.15), Vector2(0.10, 0.125), PARKA)
	EnemyGeo.loft(s, Vector3(0.04 * side, -0.07, 0.0), Vector3(0.038 * side, -0.32, -0.012), Vector2(0.04, 0.115), Vector2(0.034, 0.10), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.loft(s, Vector3(0.0, -0.075, -0.082), Vector3(0.0, -0.31, -0.068), Vector2(0.095, 0.04), Vector2(0.085, 0.036), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.box(s, Vector3(0.0, -0.20, 0.0), Vector3(0.135, 0.032, 0.16), EnemyGeo.T_DARK)
	EnemyGeo.box(s, Vector3(0.0, -0.20, -0.085), Vector3(0.045, 0.036, 0.016), ACCENT)
	parts.append(EnemyGeo.part(leg_name, "", pivot, s))

	var k := EnemyGeo.begin()
	EnemyGeo.ball(k, Vector3(0.0, 0.0, 0.0), 0.05, EnemyGeo.T_DARK, Vector3.ONE, 8, 5)
	EnemyGeo.loft(k, Vector3(0, 0.06, -0.058), Vector3(0, -0.05, -0.062), Vector2(0.11, 0.07), Vector2(0.10, 0.065), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.loft(k, Vector3(0, 0.03, -0.094), Vector3(0, -0.03, -0.094), Vector2(0.07, 0.026), Vector2(0.065, 0.026), ACCENT)
	var ankle := Vector3(0.0, -0.36, 0.01)
	EnemyGeo.loft(k, Vector3(0, -0.02, 0.0), ankle, Vector2(0.10, 0.12), Vector2(0.086, 0.10), PARKA)
	EnemyGeo.loft(k, Vector3(0, -0.065, -0.055), Vector3(0, -0.30, -0.02), Vector2(0.088, 0.04), Vector2(0.075, 0.036), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.loft(k, Vector3(0, -0.08, 0.058), Vector3(0, -0.28, 0.045), Vector2(0.08, 0.034), Vector2(0.068, 0.03), EnemyGeo.T_ARMOR)
	parts.append(EnemyGeo.part(knee_name, leg_name, Vector3(0.0, -0.40, -0.02), k))

	# Stiefel + langer Schneeschuh als eigener Fußteil (Drehpunkt Knöchel).
	var f := EnemyGeo.begin()
	EnemyGeo.ball(f, Vector3(0, -0.36, 0.01), 0.056, EnemyGeo.T_DARK, Vector3.ONE, 8, 5)
	EnemyGeo.loft(f, Vector3(0, -0.36, 0.005), Vector3(0, -0.425, -0.03), Vector2(0.118, 0.135), Vector2(0.124, 0.26), EnemyGeo.T_DARK)
	EnemyGeo.loft(f, Vector3(0, -0.385, -0.085), Vector3(0, -0.42, -0.155), Vector2(0.115, 0.06), Vector2(0.11, 0.05), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.box(f, Vector3(0, -0.441, -0.03), Vector3(0.132, 0.03, 0.29), EnemyGeo.T_SUIT)
	# Schneeschuh: Platte (Sohle unten bei y = -0.50), hochgezogene Spitze, Schwanz, Bindungen
	EnemyGeo.box(f, Vector3(0.0, -0.486, -0.05), Vector3(0.094, 0.028, 0.86), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.box(f, Vector3(0.0, -0.4925, -0.05), Vector3(0.098, 0.008, 0.86), EnemyGeo.T_DARK)
	EnemyGeo.loft(f, Vector3(0.0, -0.484, -0.48), Vector3(0.0, -0.425, -0.63), Vector2(0.092, 0.026), Vector2(0.06, 0.02), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.loft(f, Vector3(0.0, -0.484, 0.38), Vector3(0.0, -0.462, 0.45), Vector2(0.082, 0.026), Vector2(0.06, 0.018), EnemyGeo.T_ARMOR)
	EnemyGeo.box_rot(f, Vector3(0.0, -0.462, -0.555), Vector3(0.094, 0.012, 0.062), ACCENT, Vector3(-0.36, 0.0, 0.0))
	EnemyGeo.box(f, Vector3(0.0, -0.463, -0.105), Vector3(0.10, 0.022, 0.11), EnemyGeo.T_DARK)
	EnemyGeo.box(f, Vector3(0.0, -0.463, 0.055), Vector3(0.10, 0.022, 0.10), EnemyGeo.T_STEEL)
	EnemyGeo.box(f, Vector3(0.0, -0.39, -0.05), Vector3(0.128, 0.026, 0.03), ACCENT)
	EnemyGeo.box(f, Vector3(0.0, -0.40, 0.05), Vector3(0.128, 0.026, 0.03), EnemyGeo.T_DARK)
	EnemyGeo.snow_blob(f, Vector3(0.03 * side, -0.468, -0.20), 0.032, Vector2(1.4, 1.0), EnemyGeo.SNOW_BRIGHT)
	var foot_pivot := Vector3(0.0, -0.36, 0.01)
	parts.append(EnemyGeo.part_shifted("Foot" + leg_name.substr(3), knee_name, foot_pivot, f, -foot_pivot))
