class_name EnemyModelShieldBearer
extends RefCounted
## Schildträger-Modell (Hoth-Fraktion, ca. 2,05 m) im Low-Poly-Stil: massiger, breiter
## Verteidiger in schwerer arktischer Plattenrüstung. Breite Schulterlamellen mit
## Fellmantel, verstärkter Brustkürass, Generator-Rucksack mit zwei leuchtenden
## Kondensatorspulen und Kühlrippen, geschlossener Helm mit schmalem Leuchtvisor,
## großer Oktagon-Turmschild mit Projektorprinzipal, Eckemittern und blauem Energiekern
## links vor dem Körper, Panzerrock (Tassets), schwere Stiefel.
## Bewegliche Teile: Torso, Head, ArmL, ArmR, Shield (eigenes Teil für Schildzustände),
## LegL/KneeL/FootL, LegR/KneeR/FootR.

const FUR := Color(0.93, 0.95, 0.99)
const WHITE_WASH := Color(0.90, 0.93, 0.97)
const PARKA_BLUE := Color(0.34, 0.52, 0.74)
const CORE_GLOW := Color(0.36, 0.82, 1.0)
const CORE_HOT := Color(0.78, 0.95, 1.0)


static func build() -> Dictionary:
	var parts: Array = []
	_build_torso(parts)
	_build_head(parts)
	_build_shield(parts)
	_build_arm(parts, "ArmL", Vector3(-0.345, 1.50, 0.0), Vector3(-0.125, -0.26, -0.10), Vector3(-0.105, -0.37, -0.33), -1.0)
	_build_arm(parts, "ArmR", Vector3(0.345, 1.50, 0.0), Vector3(0.11, -0.27, -0.06), Vector3(0.07, -0.43, -0.18), 1.0)
	_build_leg(parts, "LegL", "KneeL", Vector3(-0.185, 0.98, 0.0), -1.0)
	_build_leg(parts, "LegR", "KneeR", Vector3(0.185, 0.98, 0.0), 1.0)
	return {"parts": parts, "height": 2.05, "radius": 0.62, "bar_y": 2.36, "bar_scale": 1.0}


static func _build_torso(parts: Array) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	# --- Becken, Panzerrock (Tassets) und Schwerlastgürtel ---------------------------
	EnemyGeo.loft(s, Vector3(0, 0.95, 0.0), Vector3(0, 1.14, 0.0), Vector2(0.38, 0.25), Vector2(0.46, 0.30), EnemyGeo.T_SUIT)
	EnemyGeo.box(s, Vector3(0, 1.13, 0.0), Vector3(0.50, 0.075, 0.34), EnemyGeo.T_DARK)
	EnemyGeo.box(s, Vector3(0, 1.13, -0.175), Vector3(0.15, 0.085, 0.035), EnemyGeo.T_STEEL)
	EnemyGeo.box(s, Vector3(0, 1.13, -0.196), Vector3(0.085, 0.05, 0.014), CORE_GLOW)
	# Frontschurz aus zwei überlappenden Platten mit blauem Streifen
	EnemyGeo.loft(s, Vector3(0, 1.105, -0.15), Vector3(0, 0.74, -0.185), Vector2(0.27, 0.06), Vector2(0.24, 0.05), EnemyGeo.T_ARMOR)
	EnemyGeo.loft(s, Vector3(0.0, 1.09, -0.168), Vector3(0.0, 0.82, -0.19), Vector2(0.10, 0.04), Vector2(0.12, 0.036), WHITE_WASH)
	EnemyGeo.box(s, Vector3(0.0, 0.80, -0.216), Vector3(0.25, 0.035, 0.02), PARKA_BLUE)
	for side: float in [-1.0, 1.0]:
		# Seitliche Panzerrockschuppen
		EnemyGeo.loft(s, Vector3(0.245 * side, 1.10, 0.02), Vector3(0.30 * side, 0.76, 0.02), Vector2(0.065, 0.25), Vector2(0.06, 0.22), EnemyGeo.T_ARMOR_SHADE)
		EnemyGeo.loft(s, Vector3(0.252 * side, 1.02, -0.05), Vector3(0.30 * side, 0.80, -0.05), Vector2(0.045, 0.12), Vector2(0.04, 0.11), WHITE_WASH)
		EnemyGeo.box(s, Vector3(0.265 * side, 0.755, 0.02), Vector3(0.07, 0.035, 0.23), PARKA_BLUE)
	# Rückschurz
	EnemyGeo.loft(s, Vector3(0, 1.10, 0.155), Vector3(0, 0.78, 0.18), Vector2(0.34, 0.055), Vector2(0.30, 0.05), EnemyGeo.T_ARMOR_SHADE)
	# --- Rumpf mit verstärktem Kürass ------------------------------------------------
	EnemyGeo.loft(s, Vector3(0, 1.155, 0.0), Vector3(0, 1.30, 0.0), Vector2(0.44, 0.27), Vector2(0.48, 0.29), EnemyGeo.T_SUIT)
	EnemyGeo.loft(s, Vector3(0, 1.28, 0.0), Vector3(0, 1.575, 0.0), Vector2(0.48, 0.29), Vector2(0.60, 0.35), EnemyGeo.T_ARMOR)
	# Brustkürass: Mittelgrat, zwei gewölbte Platten, Bauchlamellen
	EnemyGeo.loft(s, Vector3(0, 1.29, -0.155), Vector3(0, 1.545, -0.14), Vector2(0.50, 0.09), Vector2(0.58, 0.10), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.loft(s, Vector3(0, 1.30, -0.185), Vector3(0, 1.54, -0.17), Vector2(0.075, 0.07), Vector2(0.09, 0.08), EnemyGeo.T_ARMOR)
	EnemyGeo.box(s, Vector3(0.0, 1.42, -0.213), Vector3(0.045, 0.16, 0.03), EnemyGeo.T_STEEL)
	for k in 2:
		EnemyGeo.box(s, Vector3(0, 1.215 + 0.045 * float(k), -0.15), Vector3(0.36, 0.03, 0.05), EnemyGeo.T_ARMOR_SHADE)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.loft(s, Vector3(0.185 * side, 1.42, -0.168), Vector3(0.185 * side, 1.47, -0.168), Vector2(0.10, 0.03), Vector2(0.10, 0.03), WHITE_WASH)
		EnemyGeo.bolt(s, Vector3(0.115 * side, 1.325, -0.20), EnemyGeo.T_STEEL, 0.026)
	# --- Fellkragen und Gorget --------------------------------------------------------
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.545, 0.01), Vector3(0.0, 1.635, 0.015), 0.48, 0.38, 0.10, 0.40, 0.32, 0.09, FUR)
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.52, 0.01), Vector3(0.0, 1.56, 0.01), 0.44, 0.35, 0.09, 0.46, 0.37, 0.095, EnemyGeo.T_ARMOR_LIGHT)
	# --- Schulterlamellen (breit, zweilagig) mit weißer Tarnung ----------------------
	for side: float in [-1.0, 1.0]:
		EnemyGeo.loft(s, Vector3(0.27 * side, 1.585, 0.0), Vector3(0.47 * side, 1.50, 0.0), Vector2(0.22, 0.36), Vector2(0.19, 0.32), EnemyGeo.T_ARMOR)
		EnemyGeo.loft(s, Vector3(0.33 * side, 1.50, 0.0), Vector3(0.49 * side, 1.395, 0.0), Vector2(0.19, 0.33), Vector2(0.17, 0.30), EnemyGeo.T_ARMOR_LIGHT)
		EnemyGeo.box(s, Vector3(0.385 * side, 1.548, 0.0), Vector3(0.12, 0.03, 0.25), WHITE_WASH)
		EnemyGeo.box(s, Vector3(0.495 * side, 1.40, 0.0), Vector3(0.022, 0.065, 0.29), PARKA_BLUE)
		EnemyGeo.bolt(s, Vector3(0.49 * side, 1.53, -0.10), EnemyGeo.T_STEEL, 0.028)
	# --- Generator-Rucksack mit Kondensatorspulen und Kühlrippen ---------------------
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.20, 0.20), Vector3(0.0, 1.63, 0.21), 0.46, 0.25, 0.06, 0.40, 0.22, 0.055, EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(s, Vector3(0.0, 1.42, 0.345), Vector3(0.30, 0.26, 0.03), EnemyGeo.T_DARK)
	for side: float in [-1.0, 1.0]:
		# Spule: Stahlsäule mit leuchtenden Ringen
		var sx := 0.105 * side
		EnemyGeo.rod(s, Vector3(sx, 1.26, 0.375), Vector3(sx, 1.54, 0.375), 0.05, EnemyGeo.T_STEEL, 8)
		for k in 3:
			EnemyGeo.rod(g, Vector3(sx, 1.29 + 0.085 * float(k), 0.375), Vector3(sx, 1.305 + 0.085 * float(k), 0.375), 0.062, CORE_GLOW, 10)
		EnemyGeo.rod(s, Vector3(sx, 1.54, 0.375), Vector3(sx, 1.575, 0.375), 0.064, EnemyGeo.T_DARK, 8)
		EnemyGeo.rod(s, Vector3(sx, 1.235, 0.375), Vector3(sx, 1.26, 0.375), 0.064, EnemyGeo.T_DARK, 8)
		# Kühlrippen seitlich
		for k in 3:
			EnemyGeo.box(s, Vector3(0.238 * side, 1.30 + 0.08 * float(k), 0.20), Vector3(0.035, 0.045, 0.24), EnemyGeo.T_DARK)
		# Energiekabel über die Schulter zum Schildarm
		EnemyGeo.rod(s, Vector3(0.215 * side, 1.62, 0.20), Vector3(0.30 * side, 1.60, 0.05), 0.026, EnemyGeo.T_DARK, 6)
		EnemyGeo.rod(s, Vector3(0.30 * side, 1.60, 0.05), Vector3(0.37 * side, 1.50, -0.06), 0.026, EnemyGeo.T_DARK, 6)
	EnemyGeo.box(s, Vector3(0.0, 1.20, 0.345), Vector3(0.34, 0.05, 0.05), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.snow_blob(s, Vector3(-0.06, 1.645, 0.20), 0.075, Vector2(1.5, 1.0), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(s, Vector3(0.10, 1.64, 0.165), 0.05, Vector2(1.2, 1.0), EnemyGeo.SNOW_BRIGHT)
	# --- Holster mit schwerer Seitenwaffe rechts --------------------------------------
	EnemyGeo.box_rot(s, Vector3(0.275, 0.96, -0.06), Vector3(0.07, 0.20, 0.10), EnemyGeo.T_DARK, Vector3(0.0, 0.0, -0.10))
	EnemyGeo.box_rot(s, Vector3(0.28, 1.075, -0.06), Vector3(0.055, 0.11, 0.065), EnemyGeo.T_GUNMETAL, Vector3(0.0, 0.0, -0.10))
	EnemyGeo.box(s, Vector3(0.275, 0.885, -0.06), Vector3(0.065, 0.03, 0.095), EnemyGeo.T_STEEL)
	parts.append(EnemyGeo.part("Torso", "", Vector3.ZERO, s, g))


static func _build_head(parts: Array) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	# --- Schwerer Helm: breite Kalotte, Nackenschild, Verstärkungsrippen --------------
	EnemyGeo.rod(s, Vector3(0, -0.015, 0), Vector3(0, 0.065, 0), 0.085, EnemyGeo.T_SUIT, 10)
	EnemyGeo.loft(s, Vector3(0, 0.10, 0.01), Vector3(0, 0.30, 0.01), Vector2(0.235, 0.245), Vector2(0.215, 0.23), EnemyGeo.T_ARMOR)
	EnemyGeo.loft(s, Vector3(0, 0.30, 0.01), Vector3(0, 0.385, 0.015), Vector2(0.215, 0.23), Vector2(0.14, 0.16), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.loft(s, Vector3(0, 0.385, 0.015), Vector3(0, 0.42, 0.015), Vector2(0.14, 0.16), Vector2(0.06, 0.07), EnemyGeo.T_ARMOR)
	EnemyGeo.box(s, Vector3(0, 0.40, 0.045), Vector3(0.075, 0.05, 0.22), WHITE_WASH)
	# Nackenschild mit Fellkante
	EnemyGeo.loft(s, Vector3(0, 0.25, 0.15), Vector3(0, 0.09, 0.185), Vector2(0.33, 0.10), Vector2(0.30, 0.09), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(s, Vector3(0, 0.088, 0.19), Vector3(0.32, 0.045, 0.035), FUR)
	# --- Schwerer Brauenkasten, Leuchtvisor, Wangenplatten ---------------------------
	EnemyGeo.box_rot(s, Vector3(0, 0.297, -0.136), Vector3(0.36, 0.065, 0.085), EnemyGeo.T_ARMOR_LIGHT, Vector3(0.16, 0.0, 0.0))
	EnemyGeo.box(s, Vector3(0, 0.245, -0.158), Vector3(0.30, 0.062, 0.04), EnemyGeo.GLASS)
	EnemyGeo.box(g, Vector3(0, 0.247, -0.181), Vector3(0.24, 0.026, 0.01), CORE_GLOW)
	EnemyGeo.box(g, Vector3(-0.055, 0.25, -0.187), Vector3(0.09, 0.011, 0.006), CORE_HOT)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.loft(s, Vector3(0.135 * side, 0.215, -0.05), Vector3(0.10 * side, 0.075, -0.135), Vector2(0.07, 0.18), Vector2(0.075, 0.11), EnemyGeo.T_ARMOR)
		EnemyGeo.loft(s, Vector3(0.148 * side, 0.19, -0.12), Vector3(0.122 * side, 0.11, -0.165), Vector2(0.06, 0.10), Vector2(0.05, 0.07), WHITE_WASH)
		# Massive Ohrblöcke mit Bolzen
		EnemyGeo.rod(s, Vector3(0.19 * side, 0.22, 0.0), Vector3(0.235 * side, 0.22, 0.0), 0.072, EnemyGeo.T_ARMOR_SHADE, 8)
		EnemyGeo.rod(s, Vector3(0.235 * side, 0.22, 0.0), Vector3(0.25 * side, 0.22, 0.0), 0.036, EnemyGeo.T_STEEL, 8)
		EnemyGeo.box(s, Vector3(0.186 * side, 0.335, 0.0), Vector3(0.03, 0.04, 0.12), PARKA_BLUE)
	# --- Verstärkter Mundschutz mit Atemventil ---------------------------------------
	EnemyGeo.loft(s, Vector3(0, 0.155, -0.152), Vector3(0, 0.085, -0.185), Vector2(0.19, 0.085), Vector2(0.15, 0.07), EnemyGeo.T_DARK)
	EnemyGeo.rod(s, Vector3(0.0, 0.118, -0.185), Vector3(0.0, 0.118, -0.222), 0.045, EnemyGeo.T_STEEL, 8)
	EnemyGeo.rod(s, Vector3(0.0, 0.118, -0.222), Vector3(0.0, 0.118, -0.234), 0.032, EnemyGeo.T_DARK, 8)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(0.085 * side, 0.14, -0.16), Vector3(0.085 * side, 0.12, -0.19), 0.034, EnemyGeo.T_ARMOR_SHADE, 8)
	EnemyGeo.loft(s, Vector3(0, 0.095, -0.10), Vector3(0, 0.055, -0.15), Vector2(0.24, 0.11), Vector2(0.18, 0.075), EnemyGeo.T_ARMOR_LIGHT)
	# --- Schnee auf dem Helm --------------------------------------------------------
	EnemyGeo.snow_blob(s, Vector3(0.04, 0.40, 0.05), 0.06, Vector2(1.3, 1.0), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(s, Vector3(-0.08, 0.375, 0.09), 0.045, Vector2(1.1, 1.0), EnemyGeo.SNOW_BRIGHT)
	parts.append(EnemyGeo.part("Head", "", Vector3(0.0, 1.60, 0.0), s, g))


static func _build_shield(parts: Array) -> void:
	# Turmschild links vor dem Körper (Torso-Koordinaten); eigenes Teil, damit der
	# Schildzustand (Überlast) ihn neigen und die Visual-Ebene den Schild-Dome zeigen kann.
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	var cx := -0.20
	# Oktagonale Panzerplatte (unten schmaler als oben), Vorder- und Rückseite
	EnemyGeo.octa_loft(s, Vector3(cx, 0.50, -0.46), Vector3(cx, 1.20, -0.45), 0.56, 0.075, 0.03, 0.74, 0.075, 0.035, EnemyGeo.T_ARMOR)
	EnemyGeo.octa_loft(s, Vector3(cx, 1.20, -0.45), Vector3(cx, 1.86, -0.44), 0.74, 0.075, 0.035, 0.80, 0.075, 0.035, EnemyGeo.T_ARMOR)
	EnemyGeo.octa_loft(s, Vector3(cx, 0.53, -0.415), Vector3(cx, 1.83, -0.395), 0.48, 0.04, 0.02, 0.70, 0.04, 0.025, EnemyGeo.T_ARMOR_SHADE)
	# Weiße Tarnplatte mit blauem Winkel und Kratzern
	EnemyGeo.box(s, Vector3(cx, 1.56, -0.49), Vector3(0.48, 0.42, 0.022), WHITE_WASH)
	EnemyGeo.box_rot(s, Vector3(cx - 0.02, 1.56, -0.505), Vector3(0.09, 0.44, 0.014), PARKA_BLUE, Vector3(0.0, 0.0, 0.42))
	EnemyGeo.box_rot(s, Vector3(cx + 0.15, 1.86, -0.47), Vector3(0.16, 0.075, 0.022), EnemyGeo.T_ARMOR_SHADE, Vector3(0.0, 0.0, 0.70))
	EnemyGeo.box_rot(s, Vector3(cx - 0.19, 0.54, -0.47), Vector3(0.16, 0.075, 0.022), EnemyGeo.T_ARMOR_SHADE, Vector3(0.0, 0.0, 0.70))
	# Rahmenholme und Eckemitter
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(cx + 0.405 * side, 0.56, -0.45), Vector3(cx + 0.405 * side, 1.82, -0.45), 0.034, EnemyGeo.T_STEEL, 8)
		for y: float in [0.56, 1.82]:
			EnemyGeo.rod(s, Vector3(cx + 0.36 * side, y, -0.45), Vector3(cx + 0.27 * side, y + (0.11 if y < 1.0 else -0.11), -0.45), 0.028, EnemyGeo.T_STEEL, 6)
			EnemyGeo.box(s, Vector3(cx + (0.34 if y < 1.0 else 0.30) * side, y - (0.085 if y < 1.0 else -0.085), -0.50), Vector3(0.065, 0.065, 0.09), EnemyGeo.T_DARK)
			EnemyGeo.box(g, Vector3(cx + (0.34 if y < 1.0 else 0.30) * side, y - (0.085 if y < 1.0 else -0.085), -0.548), Vector3(0.038, 0.038, 0.012), CORE_GLOW)
	# Energieprojektor: Kern in der Schildmitte (Stahldom, Leuchtring, heißer Kern)
	EnemyGeo.rod(s, Vector3(cx, 1.22, -0.47), Vector3(cx, 1.22, -0.55), 0.165, EnemyGeo.T_STEEL, 12)
	EnemyGeo.rod(s, Vector3(cx, 1.22, -0.55), Vector3(cx, 1.22, -0.575), 0.13, EnemyGeo.T_DARK, 12)
	EnemyGeo.rod(g, Vector3(cx, 1.22, -0.575), Vector3(cx, 1.22, -0.588), 0.108, CORE_GLOW, 12)
	EnemyGeo.rod(g, Vector3(cx, 1.22, -0.588), Vector3(cx, 1.22, -0.598), 0.056, CORE_HOT, 10)
	for k in 4:
		var ang := TAU * float(k) / 4.0 + 0.785
		var ex := cx + cos(ang) * 0.185
		var ey := 1.22 + sin(ang) * 0.185
		EnemyGeo.box(g, Vector3(ex, ey, -0.50), Vector3(0.036, 0.036, 0.012), CORE_GLOW)
	# Statusleiste oben am Schild (leuchtet blau)
	EnemyGeo.box(s, Vector3(cx, 1.74, -0.492), Vector3(0.34, 0.05, 0.02), EnemyGeo.T_DARK)
	EnemyGeo.box(g, Vector3(cx, 1.74, -0.503), Vector3(0.28, 0.026, 0.01), CORE_GLOW)
	# Haltegriffe und Strebe zum linken Unterarm
	EnemyGeo.rod(s, Vector3(cx - 0.10, 1.02, -0.39), Vector3(cx + 0.12, 1.02, -0.39), 0.026, EnemyGeo.T_STEEL, 6)
	EnemyGeo.rod(s, Vector3(cx - 0.10, 1.36, -0.39), Vector3(cx + 0.12, 1.36, -0.39), 0.026, EnemyGeo.T_STEEL, 6)
	EnemyGeo.rod(s, Vector3(-0.46, 1.14, -0.26), Vector3(-0.30, 1.16, -0.40), 0.036, EnemyGeo.T_STEEL, 8)
	EnemyGeo.box(s, Vector3(-0.44, 1.14, -0.27), Vector3(0.08, 0.10, 0.10), EnemyGeo.T_DARK)
	EnemyGeo.box(s, Vector3(-0.31, 1.16, -0.39), Vector3(0.09, 0.11, 0.07), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.snow_blob(s, Vector3(cx + 0.10, 1.885, -0.445), 0.06, Vector2(1.4, 1.0), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(s, Vector3(cx - 0.24, 1.87, -0.445), 0.045, Vector2(1.2, 1.0), EnemyGeo.SNOW_BRIGHT)
	parts.append(EnemyGeo.part("Shield", "Torso", Vector3.ZERO, s, g))


static func _build_arm(parts: Array, node_name: String, pivot: Vector3, elbow: Vector3, hand: Vector3, side: float) -> void:
	var s := EnemyGeo.begin()
	EnemyGeo.ball(s, Vector3.ZERO, 0.105, EnemyGeo.T_SUIT, Vector3(1.0, 0.95, 1.0), 8, 5)
	EnemyGeo.loft(s, elbow * 0.08, elbow, Vector2(0.165, 0.175), Vector2(0.14, 0.15), EnemyGeo.T_ARMOR)
	EnemyGeo.loft(s, elbow * 0.20 + Vector3(side * 0.055, 0.0, 0.0), elbow * 0.72 + Vector3(side * 0.055, 0.0, 0.0), Vector2(0.06, 0.125), Vector2(0.05, 0.115), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.box(s, elbow * 0.46 + Vector3(side * 0.088, 0.0, 0.0), Vector3(0.02, 0.05, 0.08), WHITE_WASH)
	EnemyGeo.ball(s, elbow, 0.085, EnemyGeo.T_DARK, Vector3.ONE, 8, 5)
	EnemyGeo.ball(s, elbow + Vector3(side * 0.03, 0.0, 0.03), 0.07, EnemyGeo.T_ARMOR_SHADE, Vector3(0.9, 0.9, 1.0), 8, 4)
	var fore := hand - elbow
	var wrist := elbow + fore * 0.82
	EnemyGeo.loft(s, elbow + fore * 0.06, wrist, Vector2(0.15, 0.16), Vector2(0.125, 0.13), EnemyGeo.T_ARMOR)
	# Schwerer Unterarmpanzer mit Kante
	EnemyGeo.loft(s, elbow + fore * 0.18 + Vector3(side * 0.045, 0.02, 0.0), elbow + fore * 0.76 + Vector3(side * 0.045, 0.02, 0.0), Vector2(0.055, 0.105), Vector2(0.048, 0.098), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.loft(s, wrist, elbow + fore * 0.94, Vector2(0.115, 0.12), Vector2(0.108, 0.112), EnemyGeo.T_SUIT)
	var fdir := fore.normalized()
	EnemyGeo.loft(s, elbow + fore * 0.92, hand + fdir * 0.045, Vector2(0.125, 0.135), Vector2(0.115, 0.125), EnemyGeo.T_DARK)
	EnemyGeo.box_rot(s, hand + Vector3(0.0, 0.04, -0.03), Vector3(0.105, 0.05, 0.105), EnemyGeo.T_ARMOR_SHADE, Vector3(0.2, 0.0, 0.0))
	EnemyGeo.box_rot(s, hand + Vector3(-side * 0.06, 0.018, -0.04), Vector3(0.045, 0.08, 0.05), EnemyGeo.T_DARK, Vector3(0.4, 0.0, 0.0))
	parts.append(EnemyGeo.part(node_name, "", pivot, s))


static func _build_leg(parts: Array, leg_name: String, knee_name: String, pivot: Vector3, side: float) -> void:
	var s := EnemyGeo.begin()
	EnemyGeo.ball(s, Vector3(0.0, -0.005, 0.0), 0.12, EnemyGeo.T_SUIT, Vector3(1.0, 0.92, 1.0), 8, 5)
	var knee := Vector3(0.0, -0.46, -0.02)
	EnemyGeo.loft(s, Vector3(0, -0.02, 0.0), knee, Vector2(0.215, 0.255), Vector2(0.175, 0.20), EnemyGeo.T_ARMOR)
	# Oberschenkel-Außenplatte (Cuisse) mit weißer Tarnfläche
	EnemyGeo.loft(s, Vector3(0.078 * side, -0.07, 0.0), Vector3(0.072 * side, -0.36, -0.012), Vector2(0.06, 0.20), Vector2(0.052, 0.165), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.box(s, Vector3(0.112 * side, -0.21, -0.006), Vector3(0.02, 0.11, 0.085), WHITE_WASH)
	EnemyGeo.loft(s, Vector3(0.0, -0.08, -0.135), Vector3(0.0, -0.34, -0.115), Vector2(0.155, 0.05), Vector2(0.14, 0.045), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(s, Vector3(0.0, -0.36, 0.0), Vector3(0.185, 0.045, 0.205), EnemyGeo.T_DARK)
	parts.append(EnemyGeo.part(leg_name, "", pivot, s))

	var k := EnemyGeo.begin()
	EnemyGeo.ball(k, Vector3(0.0, 0.0, 0.0), 0.08, EnemyGeo.T_DARK, Vector3.ONE, 8, 5)
	EnemyGeo.octa_loft(k, Vector3(0.0, 0.10, -0.075), Vector3(0.0, -0.085, -0.08), 0.17, 0.15, 0.04, 0.15, 0.13, 0.035, EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.loft(k, Vector3(0, 0.06, -0.135), Vector3(0, -0.05, -0.135), Vector2(0.125, 0.04), Vector2(0.11, 0.04), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.box(k, Vector3(0, 0.005, -0.158), Vector3(0.045, 0.04, 0.014), PARKA_BLUE)
	var ankle := Vector3(0.0, -0.40, 0.02)
	EnemyGeo.loft(k, Vector3(0, -0.02, 0.0), ankle, Vector2(0.185, 0.21), Vector2(0.15, 0.17), EnemyGeo.T_ARMOR)
	EnemyGeo.loft(k, Vector3(0, -0.075, -0.095), Vector3(0, -0.33, -0.045), Vector2(0.15, 0.055), Vector2(0.125, 0.05), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.loft(k, Vector3(0, -0.11, 0.085), Vector3(0, -0.32, 0.07), Vector2(0.14, 0.05), Vector2(0.12, 0.045), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(k, Vector3(0, -0.395, 0.0), Vector3(0.16, 0.06, 0.19), EnemyGeo.T_STEEL)
	parts.append(EnemyGeo.part(knee_name, leg_name, Vector3(0.0, -0.46, -0.02), k))

	var f := EnemyGeo.begin()
	EnemyGeo.loft(f, Vector3(0, -0.405, -0.005), Vector3(0, -0.49, -0.035), Vector2(0.165, 0.20), Vector2(0.19, 0.33), EnemyGeo.T_DARK)
	EnemyGeo.loft(f, Vector3(0, -0.445, -0.16), Vector3(0, -0.48, -0.24), Vector2(0.175, 0.08), Vector2(0.165, 0.06), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.box(f, Vector3(0, -0.505, -0.035), Vector3(0.205, 0.034, 0.35), EnemyGeo.T_SUIT)
	EnemyGeo.box(f, Vector3(0, -0.46, 0.085), Vector3(0.155, 0.07, 0.04), EnemyGeo.T_STEEL)
	EnemyGeo.box(f, Vector3(0, -0.39, -0.02), Vector3(0.185, 0.035, 0.205), EnemyGeo.T_ARMOR)
	EnemyGeo.snow_blob(f, Vector3(-0.05 * side, -0.465, -0.16), 0.055, Vector2(1.25, 1.0), EnemyGeo.SNOW)
	var foot_pivot := Vector3(0.0, -0.40, 0.02)
	parts.append(EnemyGeo.part_shifted("Foot" + leg_name.substr(3), knee_name, foot_pivot, f, -foot_pivot))
