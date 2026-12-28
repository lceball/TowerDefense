class_name EnemyModelScout
extends RefCounted
## Schneespäher-Modell (Hoth-Fraktion, ca. 1,86 m) im facettierten Low-Poly-Stil:
## schlanker, leicht gepanzerter Spähtruppler mit wattiertem Parka, Fellkapuze,
## facettierter Schneebrille mit leuchtender Linse, Atemfilter, halbem Kapuzenumhang,
## Recon-Rucksack mit Schlafrolle und Antenne, kompaktem Spähblaster in der rechten
## Hand und langen, geformten Schneeschuhen an den Stiefeln.
## Alle Flächen sind Achtkant-Stümpfe, abgeschrägte Platten oder Spitzen statt
## Quader und Zylinder.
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
	# --- Becken, Parkasaum, Gürtel und Taschen --------------------------------------
	EnemyGeo.oct_limb(s, Vector3(0, 0.86, 0.0), Vector3(0, 1.02, 0.0), Vector2(0.25, 0.17), Vector2(0.28, 0.195), EnemyGeo.T_SUIT)
	EnemyGeo.oct_limb(s, Vector3(0, 1.075, 0.0), Vector3(0, 0.885, 0.0), Vector2(0.325, 0.225), Vector2(0.305, 0.21), PARKA, 0.34)
	EnemyGeo.band(s, Vector3(0, 1.015, 0.0), 0.318, 0.235, 0.054, EnemyGeo.T_DARK)
	EnemyGeo.faceted_plate(s, Vector3(0, 1.015, -0.124), Vector3(0.074, 0.054, 0.03), EnemyGeo.T_STEEL)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.oct_limb(s, Vector3(0.155 * side, 1.038, -0.055), Vector3(0.16 * side, 0.955, -0.06), Vector2(0.058, 0.098), Vector2(0.064, 0.104), CLOTH, 0.28)
		EnemyGeo.faceted_plate(s, Vector3(0.155 * side, 1.038, -0.056), Vector3(0.068, 0.026, 0.104), EnemyGeo.T_DARK)
		EnemyGeo.faceted_plate(s, Vector3(0.155 * side, 0.985, -0.115), Vector3(0.038, 0.03, 0.018), ACCENT)
	# Kletterrolle am rechten Gürtel
	EnemyGeo.rod(s, Vector3(0.175, 0.925, 0.04), Vector3(0.192, 0.925, 0.02), 0.062, CLOTH, 8)
	EnemyGeo.rod(s, Vector3(0.192, 0.925, 0.02), Vector3(0.198, 0.925, 0.014), 0.03, EnemyGeo.T_DARK, 6)
	# --- Wattierte Jacke, Brustpanzer und Klettergurt -------------------------------
	EnemyGeo.oct_limb(s, Vector3(0.0, 1.02, 0.0), Vector3(0.0, 1.20, 0.0), Vector2(0.285, 0.195), Vector2(0.315, 0.215), PARKA, 0.34)
	EnemyGeo.oct_limb(s, Vector3(0.0, 1.20, 0.0), Vector3(0.0, 1.40, 0.0), Vector2(0.315, 0.215), Vector2(0.37, 0.235), PARKA, 0.34)
	# Steppnähte als facettierte Bänder
	EnemyGeo.band(s, Vector3(0.0, 1.115, 0.0), 0.312, 0.222, 0.022, PARKA_LIGHT)
	EnemyGeo.band(s, Vector3(0.0, 1.275, 0.0), 0.354, 0.232, 0.022, PARKA_LIGHT)
	EnemyGeo.oct_limb(s, Vector3(0.0, 1.205, -0.10), Vector3(0.0, 1.385, -0.095), Vector2(0.295, 0.07), Vector2(0.355, 0.08), EnemyGeo.T_ARMOR_LIGHT, 0.32)
	EnemyGeo.oct_limb(s, Vector3(0.0, 1.24, -0.142), Vector3(0.0, 1.36, -0.14), Vector2(0.125, 0.034), Vector2(0.165, 0.038), EnemyGeo.T_ARMOR, 0.32)
	EnemyGeo.faceted_plate(s, Vector3(0.0, 1.30, -0.17), Vector3(0.04, 0.04, 0.016), ACCENT)
	# schräger Brustgurt mit Magazintaschen (facettiert)
	EnemyGeo.faceted_box(s, Vector3(0.0, 1.30, -0.16), Vector3(0.078, 0.30, 0.026), EnemyGeo.T_DARK, Vector3(0.0, 0.0, 0.62))
	for k in 2:
		EnemyGeo.faceted_box(s, Vector3(-0.075 + 0.05 * float(k), 1.275 - 0.06 * float(k), -0.176), Vector3(0.06, 0.09, 0.045), CLOTH, Vector3(0.0, 0.0, 0.62))
		EnemyGeo.faceted_box(s, Vector3(-0.075 + 0.05 * float(k), 1.318 - 0.06 * float(k), -0.178), Vector3(0.065, 0.024, 0.052), ACCENT, Vector3(0.0, 0.0, 0.62))
	# --- Halber Kapuzenumhang über Rücken und linker Schulter ----------------------
	EnemyGeo.oct_limb(s, Vector3(0.0, 1.415, 0.125), Vector3(0.0, 1.03, 0.20), Vector2(0.38, 0.05), Vector2(0.50, 0.042), PARKA_LIGHT, 0.32)
	EnemyGeo.spike(s, Vector3(-0.17, 1.04, 0.20), Vector3(-0.18, 0.93, 0.215), Vector2(0.16, 0.04), PARKA_LIGHT)
	EnemyGeo.spike(s, Vector3(0.0, 1.03, 0.205), Vector3(0.0, 0.90, 0.22), Vector2(0.18, 0.04), PARKA_LIGHT)
	EnemyGeo.spike(s, Vector3(0.17, 1.04, 0.20), Vector3(0.18, 0.94, 0.215), Vector2(0.16, 0.04), PARKA_LIGHT)
	EnemyGeo.faceted_box(s, Vector3(0.0, 1.05, 0.20), Vector3(0.46, 0.038, 0.046), CLOTH)
	EnemyGeo.oct_limb(s, Vector3(-0.10, 1.425, 0.045), Vector3(-0.30, 1.265, 0.03), Vector2(0.24, 0.055), Vector2(0.21, 0.046), PARKA_LIGHT, 0.32)
	EnemyGeo.oct_limb(s, Vector3(-0.24, 1.30, 0.025), Vector3(-0.31, 1.19, 0.02), Vector2(0.18, 0.046), Vector2(0.15, 0.04), PARKA, 0.32)
	# --- Leichter Schulterpanzer rechts + Fellkragen (facettiert) ------------------
	EnemyGeo.oct_limb(s, Vector3(0.185, 1.415, 0.0), Vector3(0.30, 1.375, 0.0), Vector2(0.12, 0.21), Vector2(0.10, 0.18), EnemyGeo.T_ARMOR_LIGHT, 0.36)
	EnemyGeo.oct_limb(s, Vector3(0.185, 1.375, 0.0), Vector3(0.305, 1.36, 0.0), Vector2(0.112, 0.18), Vector2(0.09, 0.155), EnemyGeo.T_ARMOR, 0.36)
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.385, 0.0), Vector3(0.0, 1.455, 0.005), 0.31, 0.27, 0.085, 0.25, 0.22, 0.075, FUR)
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.455, 0.005), Vector3(0.0, 1.49, 0.005), 0.25, 0.22, 0.075, 0.17, 0.16, 0.05, FUR)
	# --- Recon-Rucksack mit Schlafrolle, Antenne und Schnee -------------------------
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.16, 0.155), Vector3(0.0, 1.41, 0.165), 0.26, 0.14, 0.04, 0.285, 0.16, 0.045, CLOTH)
	EnemyGeo.faceted_plate(s, Vector3(0.0, 1.19, 0.238), Vector3(0.20, 0.064, 0.026), EnemyGeo.T_DARK)
	EnemyGeo.faceted_plate(s, Vector3(0.0, 1.19, 0.248), Vector3(0.074, 0.038, 0.016), EnemyGeo.T_STEEL)
	EnemyGeo.rod(s, Vector3(-0.19, 1.43, 0.175), Vector3(0.19, 1.43, 0.175), 0.052, CLOTH, 8)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(0.19 * side, 1.43, 0.175), Vector3(0.207 * side, 1.43, 0.175), 0.057, EnemyGeo.T_DARK, 8)
		EnemyGeo.faceted_plate(s, Vector3(0.135 * side, 1.43, 0.175), Vector3(0.03, 0.12, 0.12), ACCENT)
	EnemyGeo.rod(s, Vector3(0.115, 1.40, 0.19), Vector3(0.15, 1.64, 0.235), 0.009, EnemyGeo.T_DARK, 6)
	EnemyGeo.faceted_box(g, Vector3(0.152, 1.657, 0.238), Vector3(0.03, 0.03, 0.03), EnemyGeo.GLOW_CYAN)
	EnemyGeo.snow_blob(s, Vector3(-0.05, 1.455, 0.155), 0.05, Vector2(1.4, 1.0), EnemyGeo.SNOW)
	# --- Halsdichtung (facettiert) ---------------------------------------------------
	EnemyGeo.oct_limb(s, Vector3(0, 1.39, 0), Vector3(0, 1.47, 0), Vector2(0.15, 0.15), Vector2(0.14, 0.14), EnemyGeo.T_SUIT, 0.36)
	parts.append(EnemyGeo.part("Torso", "", Vector3.ZERO, s, g))


static func _build_head(parts: Array) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	# --- Kapuze (facettierter Stoffsack hinter und über dem Helm) -------------------
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.02, 0.03), Vector3(0.0, 0.17, 0.02), 0.28, 0.27, 0.085, 0.315, 0.29, 0.095, PARKA)
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.17, 0.02), Vector3(0.0, 0.335, 0.035), 0.315, 0.29, 0.095, 0.20, 0.20, 0.06, PARKA)
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.325, 0.035), Vector3(0.0, 0.388, 0.03), 0.20, 0.20, 0.06, 0.09, 0.09, 0.03, PARKA_LIGHT)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.oct_limb(s, Vector3(0.152 * side, 0.05, -0.005), Vector3(0.15 * side, 0.30, -0.005), Vector2(0.058, 0.08), Vector2(0.054, 0.084), FUR, 0.36)
	EnemyGeo.oct_limb(s, Vector3(-0.145, 0.338, 0.0), Vector3(0.145, 0.338, 0.0), Vector2(0.17, 0.05), Vector2(0.17, 0.05), FUR, 0.36)
	# --- Schlanker Helm darunter (Achtkantschalen) -----------------------------------
	EnemyGeo.oct_limb(s, Vector3(0.0, 0.075, -0.005), Vector3(0.0, 0.255, 0.0), Vector2(0.19, 0.205), Vector2(0.18, 0.19), EnemyGeo.T_ARMOR_LIGHT, 0.36)
	EnemyGeo.oct_limb(s, Vector3(0.0, 0.255, 0.0), Vector3(0.0, 0.33, 0.01), Vector2(0.18, 0.19), Vector2(0.112, 0.124), EnemyGeo.T_ARMOR_LIGHT, 0.36)
	EnemyGeo.oct_limb(s, Vector3(0.0, 0.325, 0.02), Vector3(0.0, 0.352, 0.03), Vector2(0.07, 0.15), Vector2(0.04, 0.08), EnemyGeo.T_ARMOR, 0.36)
	EnemyGeo.oct_limb(s, Vector3(0.0, 0.332, -0.085), Vector3(0.0, 0.332, 0.06), Vector2(0.202, 0.03), Vector2(0.202, 0.03), EnemyGeo.T_ARMOR, 0.32)
	# --- Große Schneebrille mit leuchtender Linse (facettiert) ----------------------
	EnemyGeo.faceted_plate(s, Vector3(0.0, 0.206, -0.094), Vector3(0.232, 0.088, 0.052), EnemyGeo.T_DARK)
	EnemyGeo.faceted_plate(s, Vector3(0.0, 0.206, -0.12), Vector3(0.20, 0.062, 0.028), LENS)
	EnemyGeo.faceted_plate(g, Vector3(-0.045, 0.214, -0.136), Vector3(0.074, 0.016, 0.012), Color(0.60, 0.88, 1.0))
	EnemyGeo.faceted_plate(g, Vector3(0.055, 0.198, -0.136), Vector3(0.038, 0.012, 0.012), Color(0.38, 0.72, 0.96))
	for side: float in [-1.0, 1.0]:
		EnemyGeo.faceted_box(s, Vector3(0.1 * side, 0.206, 0.01), Vector3(0.026, 0.046, 0.21), EnemyGeo.T_DARK)
		EnemyGeo.faceted_plate(s, Vector3(0.114 * side, 0.206, -0.07), Vector3(0.03, 0.064, 0.054), EnemyGeo.T_ARMOR)
	# --- Atem-/Kinntuch mit Filterdose --------------------------------------------
	EnemyGeo.oct_limb(s, Vector3(0.0, 0.03, -0.08), Vector3(0.0, 0.142, -0.088), Vector2(0.195, 0.085), Vector2(0.205, 0.075), CLOTH, 0.34)
	EnemyGeo.faceted_plate(s, Vector3(0.0, 0.11, -0.13), Vector3(0.11, 0.022, 0.018), PARKA)
	EnemyGeo.rod(s, Vector3(-0.10, 0.105, -0.115), Vector3(-0.145, 0.092, -0.142), 0.032, EnemyGeo.T_STEEL, 6)
	EnemyGeo.rod(s, Vector3(-0.145, 0.092, -0.142), Vector3(-0.158, 0.088, -0.148), 0.022, EnemyGeo.T_DARK, 6)
	# --- Antenne und Schnee auf der Kapuze ------------------------------------------
	EnemyGeo.rod(s, Vector3(0.13, 0.27, 0.02), Vector3(0.155, 0.47, 0.055), 0.008, EnemyGeo.T_DARK, 6)
	EnemyGeo.faceted_box(g, Vector3(0.158, 0.486, 0.058), Vector3(0.028, 0.028, 0.028), EnemyGeo.GLOW_CYAN)
	EnemyGeo.snow_blob(s, Vector3(-0.03, 0.345, 0.075), 0.055, Vector2(1.3, 1.0), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(s, Vector3(0.08, 0.33, 0.06), 0.038, Vector2(1.1, 1.0), EnemyGeo.SNOW_BRIGHT)
	parts.append(EnemyGeo.part("Head", "", Vector3(0.0, 1.44, 0.0), s, g))


static func _build_arm(parts: Array, node_name: String, pivot: Vector3, elbow: Vector3, hand: Vector3, side: float, with_blaster: bool) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	EnemyGeo.ball(s, Vector3.ZERO, 0.07, PARKA, Vector3(1.0, 0.94, 1.0), 8, 4)
	EnemyGeo.oct_limb(s, elbow * 0.08, elbow, Vector2(0.102, 0.108), Vector2(0.088, 0.094), PARKA, 0.34)
	EnemyGeo.ball(s, elbow, 0.054, EnemyGeo.T_DARK, Vector3.ONE, 8, 4)
	EnemyGeo.ball(s, elbow + Vector3(side * 0.02, 0.0, 0.02), 0.048, EnemyGeo.T_ARMOR_LIGHT, Vector3(0.9, 0.9, 1.0), 8, 4)
	var fore := hand - elbow
	var wrist := elbow + fore * 0.84
	EnemyGeo.oct_limb(s, elbow + fore * 0.07, wrist, Vector2(0.09, 0.094), Vector2(0.072, 0.076), EnemyGeo.T_ARMOR_LIGHT, 0.34)
	EnemyGeo.oct_limb(s, elbow + fore * 0.22 + Vector3(side * 0.026, 0.015, 0.0), elbow + fore * 0.66 + Vector3(side * 0.026, 0.015, 0.0), Vector2(0.04, 0.062), Vector2(0.036, 0.058), PARKA_LIGHT, 0.34)
	EnemyGeo.oct_limb(s, wrist, elbow + fore * 0.93, Vector2(0.07, 0.074), Vector2(0.066, 0.07), EnemyGeo.T_SUIT, 0.34)
	var fdir := fore.normalized()
	EnemyGeo.oct_limb(s, elbow + fore * 0.92, hand + fdir * 0.03, Vector2(0.08, 0.086), Vector2(0.072, 0.078), EnemyGeo.T_DARK, 0.34)
	EnemyGeo.faceted_plate(s, hand + Vector3(0.0, 0.026, -0.018), Vector3(0.068, 0.034, 0.064), ACCENT, Vector3(0.2, 0.0, 0.0))
	if with_blaster:
		# Kompakter Spähblaster: facettiertes Gehäuse, kurzer Lauf, Zielhilfe, Leuchtmündung
		var bx := hand.x
		var by := hand.y - 0.02
		EnemyGeo.faceted_box(s, Vector3(bx, by - 0.035, hand.z - 0.03), Vector3(0.048, 0.095, 0.052), EnemyGeo.T_GUNMETAL, Vector3(0.22, 0.0, 0.0))
		EnemyGeo.faceted_box(s, Vector3(bx, by, hand.z - 0.10), Vector3(0.054, 0.082, 0.265), EnemyGeo.T_GUNMETAL)
		EnemyGeo.faceted_box(s, Vector3(bx, by + 0.043, hand.z - 0.10), Vector3(0.038, 0.022, 0.225), EnemyGeo.T_STEEL)
		EnemyGeo.faceted_box(s, Vector3(bx, by + 0.062, hand.z - 0.10), Vector3(0.032, 0.032, 0.135), EnemyGeo.T_DARK)
		EnemyGeo.faceted_plate(g, Vector3(bx, by + 0.062, hand.z - 0.028), Vector3(0.02, 0.02, 0.012), EnemyGeo.GLOW_CYAN)
		EnemyGeo.faceted_plate(s, Vector3(bx, by - 0.01, hand.z - 0.245), Vector3(0.046, 0.056, 0.095), EnemyGeo.T_STEEL)
		EnemyGeo.rod(s, Vector3(bx, by, hand.z - 0.23), Vector3(bx, by, hand.z - 0.40), 0.018, EnemyGeo.T_STEEL, 6)
		EnemyGeo.rod(s, Vector3(bx, by, hand.z - 0.395), Vector3(bx, by, hand.z - 0.43), 0.029, EnemyGeo.T_GUNMETAL, 6)
		EnemyGeo.faceted_plate(s, Vector3(bx, by, hand.z - 0.434), Vector3(0.032, 0.032, 0.012), EnemyGeo.GLASS)
		EnemyGeo.rod(s, Vector3(bx, by - 0.048, hand.z - 0.20), Vector3(bx, by - 0.048, hand.z - 0.30), 0.016, EnemyGeo.T_DARK, 6)
	parts.append(EnemyGeo.part(node_name, "", pivot, s, g))


static func _build_leg(parts: Array, leg_name: String, knee_name: String, pivot: Vector3, side: float) -> void:
	var s := EnemyGeo.begin()
	EnemyGeo.ball(s, Vector3(0.0, -0.005, 0.0), 0.076, PARKA, Vector3(1.0, 0.92, 1.0), 8, 4)
	var knee := Vector3(0.0, -0.40, -0.02)
	EnemyGeo.oct_limb(s, Vector3(0, -0.02, 0.0), knee, Vector2(0.13, 0.155), Vector2(0.104, 0.13), PARKA, 0.34)
	EnemyGeo.oct_limb(s, Vector3(0.04 * side, -0.07, 0.0), Vector3(0.038 * side, -0.32, -0.012), Vector2(0.044, 0.118), Vector2(0.038, 0.104), EnemyGeo.T_ARMOR_LIGHT, 0.34)
	EnemyGeo.oct_limb(s, Vector3(0.0, -0.075, -0.082), Vector3(0.0, -0.31, -0.068), Vector2(0.098, 0.044), Vector2(0.088, 0.04), EnemyGeo.T_ARMOR_LIGHT, 0.34)
	EnemyGeo.band(s, Vector3(0.0, -0.20, 0.0), 0.14, 0.165, 0.036, EnemyGeo.T_DARK)
	EnemyGeo.faceted_plate(s, Vector3(0.0, -0.20, -0.088), Vector3(0.048, 0.04, 0.022), ACCENT)
	parts.append(EnemyGeo.part(leg_name, "", pivot, s))

	var k := EnemyGeo.begin()
	EnemyGeo.ball(k, Vector3(0.0, 0.0, 0.0), 0.052, EnemyGeo.T_DARK, Vector3.ONE, 8, 4)
	EnemyGeo.oct_limb(k, Vector3(0, 0.06, -0.058), Vector3(0, -0.05, -0.062), Vector2(0.114, 0.075), Vector2(0.104, 0.07), EnemyGeo.T_ARMOR_LIGHT, 0.34)
	EnemyGeo.oct_limb(k, Vector3(0, 0.03, -0.094), Vector3(0, -0.03, -0.094), Vector2(0.074, 0.03), Vector2(0.068, 0.03), ACCENT, 0.34)
	var ankle := Vector3(0.0, -0.36, 0.01)
	EnemyGeo.oct_limb(k, Vector3(0, -0.02, 0.0), ankle, Vector2(0.105, 0.125), Vector2(0.09, 0.105), PARKA, 0.34)
	EnemyGeo.oct_limb(k, Vector3(0, -0.065, -0.055), Vector3(0, -0.30, -0.02), Vector2(0.092, 0.044), Vector2(0.078, 0.04), EnemyGeo.T_ARMOR_LIGHT, 0.34)
	EnemyGeo.oct_limb(k, Vector3(0, -0.08, 0.058), Vector3(0, -0.28, 0.045), Vector2(0.084, 0.038), Vector2(0.07, 0.034), EnemyGeo.T_ARMOR, 0.34)
	parts.append(EnemyGeo.part(knee_name, leg_name, Vector3(0.0, -0.40, -0.02), k))

	# Stiefel + langer, geformter Schneeschuh als eigener Fußteil (Drehpunkt Knöchel).
	var f := EnemyGeo.begin()
	EnemyGeo.ball(f, Vector3(0, -0.36, 0.01), 0.058, EnemyGeo.T_DARK, Vector3.ONE, 8, 4)
	EnemyGeo.oct_limb(f, Vector3(0, -0.36, 0.005), Vector3(0, -0.428, -0.03), Vector2(0.12, 0.145), Vector2(0.128, 0.27), EnemyGeo.T_DARK, 0.34)
	EnemyGeo.oct_limb(f, Vector3(0, -0.385, -0.085), Vector3(0, -0.424, -0.16), Vector2(0.118, 0.064), Vector2(0.112, 0.054), EnemyGeo.T_ARMOR_LIGHT, 0.34)
	EnemyGeo.faceted_plate(f, Vector3(0, -0.445, -0.03), Vector3(0.136, 0.034, 0.29), EnemyGeo.T_SUIT)
	# Schneeschuh: facettierte Platte (Sohle unten bei y = -0.50), hochgezogene Spitze,
	# Schwanz, Bindungen und Spannriemen – keine flachen Kästen mehr.
	EnemyGeo.faceted_plate(f, Vector3(0.0, -0.488, -0.05), Vector3(0.104, 0.024, 0.86), EnemyGeo.T_ARMOR_LIGHT, Vector3.ZERO, 0.04)
	EnemyGeo.oct_limb(f, Vector3(0.0, -0.49, -0.45), Vector3(0.0, -0.43, -0.64), Vector2(0.10, 0.026), Vector2(0.062, 0.022), EnemyGeo.T_ARMOR_LIGHT, 0.36)
	EnemyGeo.oct_limb(f, Vector3(0.0, -0.49, 0.34), Vector3(0.0, -0.466, 0.46), Vector2(0.09, 0.026), Vector2(0.062, 0.022), EnemyGeo.T_ARMOR, 0.36)
	EnemyGeo.faceted_plate(f, Vector3(0.0, -0.468, -0.545), Vector3(0.104, 0.016, 0.072), ACCENT, Vector3(-0.36, 0.0, 0.0))
	EnemyGeo.band(f, Vector3(0.0, -0.474, -0.105), 0.112, 0.13, 0.034, EnemyGeo.T_DARK, 0.02)
	EnemyGeo.band(f, Vector3(0.0, -0.474, 0.055), 0.112, 0.12, 0.034, EnemyGeo.T_STEEL, 0.02)
	EnemyGeo.faceted_box(f, Vector3(0.0, -0.39, -0.05), Vector3(0.134, 0.03, 0.036), ACCENT)
	EnemyGeo.faceted_box(f, Vector3(0.0, -0.40, 0.05), Vector3(0.134, 0.03, 0.036), EnemyGeo.T_DARK)
	EnemyGeo.snow_blob(f, Vector3(0.03 * side, -0.472, -0.20), 0.034, Vector2(1.4, 1.0), EnemyGeo.SNOW_BRIGHT)
	var foot_pivot := Vector3(0.0, -0.36, 0.01)
	parts.append(EnemyGeo.part_shifted("Foot" + leg_name.substr(3), knee_name, foot_pivot, f, -foot_pivot))
