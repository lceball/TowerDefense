class_name EnemyModelShieldBearer
extends RefCounted
## Schildträger-Modell (Hoth-Fraktion, ca. 2,05 m) im facettierten Low-Poly-Stil:
## massiger, breiter Verteidiger in schwerer arktischer Plattenrüstung. Breite
## Schulterlamellen mit Fellmantel, verstärkter Brustkürass, Generator-Rucksack mit
## zwei leuchtenden Kondensatorspulen und Kühlrippen, geschlossener Achtkant-Helm mit
## schmalem Leuchtvisor, großer achteckiger Turmschild mit facettiertem
## Projektorprinzipal, Eckemitttern und blauem Energiekern links vor dem Körper,
## Panzerrock (Tassets), schwere Stiefel. Alle Volumen sind facettierte Stümpfe,
## Platten achteckig abgeschrägt statt Kästen und Zylinder.
## Bewegliche Teile: Torso, Head, ArmL, ArmR, Shield (eigenes Teil für Schildzustände),
## LegL/KneeL/FootL, LegR/KneeR/FootR.

const FUR := Color(0.93, 0.95, 0.99)
const WHITE_WASH := Color(0.90, 0.93, 0.97)
const SHIELD_PLATE := Color(0.62, 0.72, 0.86)
const SHIELD_TRIM := Color(0.90, 0.94, 0.99)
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
	EnemyGeo.oct_limb(s, Vector3(0, 0.95, 0.0), Vector3(0, 1.14, 0.0), Vector2(0.38, 0.25), Vector2(0.46, 0.30), EnemyGeo.T_SUIT)
	EnemyGeo.band(s, Vector3(0, 1.13, 0.0), 0.50, 0.35, 0.08, EnemyGeo.T_DARK)
	EnemyGeo.faceted_plate(s, Vector3(0, 1.13, -0.18), Vector3(0.155, 0.09, 0.04), EnemyGeo.T_STEEL)
	EnemyGeo.faceted_plate(s, Vector3(0, 1.13, -0.202), Vector3(0.09, 0.054, 0.018), CORE_GLOW)
	# Frontschurz aus zwei überlappenden, facettierten Platten mit blauem Streifen
	EnemyGeo.oct_limb(s, Vector3(0, 1.105, -0.15), Vector3(0, 0.74, -0.185), Vector2(0.29, 0.065), Vector2(0.25, 0.056), EnemyGeo.T_ARMOR, 0.32)
	EnemyGeo.oct_limb(s, Vector3(0.0, 1.09, -0.17), Vector3(0.0, 0.82, -0.194), Vector2(0.105, 0.046), Vector2(0.125, 0.042), WHITE_WASH, 0.32)
	EnemyGeo.faceted_box(s, Vector3(0.0, 0.80, -0.222), Vector3(0.255, 0.04, 0.026), PARKA_BLUE)
	for side: float in [-1.0, 1.0]:
		# Seitliche Panzerrockschuppen
		EnemyGeo.oct_limb(s, Vector3(0.245 * side, 1.10, 0.02), Vector3(0.30 * side, 0.76, 0.02), Vector2(0.07, 0.25), Vector2(0.064, 0.22), EnemyGeo.T_ARMOR_SHADE, 0.32)
		EnemyGeo.oct_limb(s, Vector3(0.254 * side, 1.02, -0.05), Vector3(0.30 * side, 0.80, -0.05), Vector2(0.05, 0.12), Vector2(0.044, 0.11), WHITE_WASH, 0.32)
		EnemyGeo.faceted_box(s, Vector3(0.268 * side, 0.755, 0.02), Vector3(0.074, 0.04, 0.23), PARKA_BLUE)
	# Rückschurz
	EnemyGeo.oct_limb(s, Vector3(0, 1.10, 0.155), Vector3(0, 0.78, 0.18), Vector2(0.34, 0.06), Vector2(0.30, 0.056), EnemyGeo.T_ARMOR_SHADE, 0.32)
	# --- Rumpf mit verstärktem, facettiertem Kürass -----------------------------------
	EnemyGeo.oct_limb(s, Vector3(0, 1.155, 0.0), Vector3(0, 1.30, 0.0), Vector2(0.44, 0.27), Vector2(0.48, 0.29), EnemyGeo.T_SUIT)
	EnemyGeo.oct_limb(s, Vector3(0, 1.28, 0.0), Vector3(0, 1.575, 0.0), Vector2(0.48, 0.29), Vector2(0.60, 0.35), EnemyGeo.T_ARMOR, 0.34)
	# Brustkürass: Mittelgrat, zwei gewölbte Platten, Bauchlamellen
	EnemyGeo.oct_limb(s, Vector3(0, 1.29, -0.155), Vector3(0, 1.545, -0.14), Vector2(0.50, 0.10), Vector2(0.58, 0.11), EnemyGeo.T_ARMOR_LIGHT, 0.32)
	EnemyGeo.oct_limb(s, Vector3(0, 1.30, -0.185), Vector3(0, 1.54, -0.17), Vector2(0.08, 0.08), Vector2(0.094, 0.086), EnemyGeo.T_ARMOR, 0.36)
	EnemyGeo.faceted_plate(s, Vector3(0.0, 1.42, -0.222), Vector3(0.05, 0.16, 0.036), EnemyGeo.T_STEEL)
	for k in 2:
		EnemyGeo.faceted_box(s, Vector3(0, 1.215 + 0.045 * float(k), -0.158), Vector3(0.36, 0.034, 0.058), EnemyGeo.T_ARMOR_SHADE)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.oct_limb(s, Vector3(0.185 * side, 1.42, -0.168), Vector3(0.185 * side, 1.47, -0.168), Vector2(0.10, 0.04), Vector2(0.10, 0.04), WHITE_WASH, 0.34)
		EnemyGeo.bolt(s, Vector3(0.115 * side, 1.325, -0.208), EnemyGeo.T_STEEL, 0.026)
	# --- Fellkragen und Gorget (facettiert) -------------------------------------------
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.545, 0.01), Vector3(0.0, 1.635, 0.015), 0.48, 0.38, 0.11, 0.40, 0.32, 0.095, FUR)
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.505, 0.01), Vector3(0.0, 1.555, 0.01), 0.44, 0.35, 0.10, 0.47, 0.38, 0.105, EnemyGeo.T_ARMOR_LIGHT)
	# --- Schulterlamellen (breit, zweilagig, facettiert) mit weißer Tarnung ------------
	for side: float in [-1.0, 1.0]:
		EnemyGeo.oct_limb(s, Vector3(0.26 * side, 1.59, 0.0), Vector3(0.48 * side, 1.50, 0.0), Vector2(0.22, 0.36), Vector2(0.19, 0.32), EnemyGeo.T_ARMOR, 0.36)
		EnemyGeo.oct_limb(s, Vector3(0.33 * side, 1.50, 0.0), Vector3(0.50 * side, 1.392, 0.0), Vector2(0.19, 0.33), Vector2(0.17, 0.30), EnemyGeo.T_ARMOR_LIGHT, 0.36)
		EnemyGeo.faceted_plate(s, Vector3(0.388 * side, 1.552, 0.0), Vector3(0.125, 0.034, 0.25), WHITE_WASH, Vector3(0.0, 0.0, 0.32 * side))
		EnemyGeo.faceted_plate(s, Vector3(0.505 * side, 1.398, 0.0), Vector3(0.026, 0.07, 0.29), PARKA_BLUE, Vector3(0.0, 0.0, 0.34 * side))
		EnemyGeo.bolt(s, Vector3(0.492 * side, 1.53, -0.10), EnemyGeo.T_STEEL, 0.028)
	# --- Generator-Rucksack mit Kondensatorspulen und Kühlrippen ----------------------
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.20, 0.20), Vector3(0.0, 1.63, 0.21), 0.46, 0.26, 0.065, 0.40, 0.23, 0.06, EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.faceted_plate(s, Vector3(0.0, 1.42, 0.345), Vector3(0.30, 0.26, 0.034), EnemyGeo.T_DARK)
	for side: float in [-1.0, 1.0]:
		# Spule: achteckige Stahlsäule mit leuchtenden Ringen (sechskantig facettiert)
		var sx := 0.105 * side
		EnemyGeo.rod(s, Vector3(sx, 1.26, 0.375), Vector3(sx, 1.54, 0.375), 0.052, EnemyGeo.T_STEEL, 8)
		for k in 3:
			EnemyGeo.rod(g, Vector3(sx, 1.29 + 0.085 * float(k), 0.375), Vector3(sx, 1.305 + 0.085 * float(k), 0.375), 0.064, CORE_GLOW, 8)
		EnemyGeo.rod(s, Vector3(sx, 1.54, 0.375), Vector3(sx, 1.578, 0.375), 0.066, EnemyGeo.T_DARK, 8)
		EnemyGeo.rod(s, Vector3(sx, 1.232, 0.375), Vector3(sx, 1.26, 0.375), 0.066, EnemyGeo.T_DARK, 8)
		# Kühlrippen seitlich (facettierte Lamellen)
		for k in 3:
			EnemyGeo.faceted_box(s, Vector3(0.242 * side, 1.30 + 0.08 * float(k), 0.20), Vector3(0.042, 0.05, 0.24), EnemyGeo.T_DARK)
		# Energiekabel über die Schulter zum Schildarm
		EnemyGeo.rod(s, Vector3(0.215 * side, 1.62, 0.20), Vector3(0.30 * side, 1.60, 0.05), 0.026, EnemyGeo.T_DARK, 6)
		EnemyGeo.rod(s, Vector3(0.30 * side, 1.60, 0.05), Vector3(0.37 * side, 1.50, -0.06), 0.026, EnemyGeo.T_DARK, 6)
	EnemyGeo.faceted_box(s, Vector3(0.0, 1.20, 0.345), Vector3(0.34, 0.054, 0.054), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.snow_blob(s, Vector3(-0.06, 1.645, 0.20), 0.075, Vector2(1.5, 1.0), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(s, Vector3(0.10, 1.64, 0.165), 0.05, Vector2(1.2, 1.0), EnemyGeo.SNOW_BRIGHT)
	# --- Holster mit schwerer Seitenwaffe rechts (facettiert) ------------------------
	EnemyGeo.faceted_box(s, Vector3(0.275, 0.96, -0.06), Vector3(0.074, 0.20, 0.105), EnemyGeo.T_DARK, Vector3(0.0, 0.0, -0.10))
	EnemyGeo.faceted_box(s, Vector3(0.28, 1.075, -0.06), Vector3(0.06, 0.115, 0.07), EnemyGeo.T_GUNMETAL, Vector3(0.0, 0.0, -0.10))
	EnemyGeo.faceted_plate(s, Vector3(0.275, 0.885, -0.06), Vector3(0.07, 0.034, 0.10), EnemyGeo.T_STEEL)
	parts.append(EnemyGeo.part("Torso", "", Vector3.ZERO, s, g))


static func _build_head(parts: Array) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	# --- Schwerer Achtkant-Helm: breite Kalotte, Nackenschild, Verstärkungsrippen ----
	EnemyGeo.oct_limb(s, Vector3(0, -0.015, 0), Vector3(0, 0.07, 0), Vector2(0.17, 0.17), Vector2(0.16, 0.16), EnemyGeo.T_SUIT, 0.36)
	EnemyGeo.octa_loft(s, Vector3(0, 0.09, 0.01), Vector3(0, 0.30, 0.01), 0.245, 0.26, 0.07, 0.222, 0.238, 0.065, EnemyGeo.T_ARMOR)
	EnemyGeo.octa_loft(s, Vector3(0, 0.30, 0.01), Vector3(0, 0.385, 0.015), 0.222, 0.238, 0.065, 0.145, 0.165, 0.045, EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.octa_loft(s, Vector3(0, 0.385, 0.015), Vector3(0, 0.422, 0.015), 0.145, 0.165, 0.045, 0.062, 0.072, 0.022, EnemyGeo.T_ARMOR)
	EnemyGeo.oct_limb(s, Vector3(0, 0.405, -0.09), Vector3(0, 0.4, 0.11), Vector2(0.08, 0.06), Vector2(0.08, 0.05), WHITE_WASH, 0.32)
	# Nackenschild mit Fellkante (facettiert)
	EnemyGeo.oct_limb(s, Vector3(0, 0.25, 0.15), Vector3(0, 0.09, 0.19), Vector2(0.34, 0.11), Vector2(0.31, 0.10), EnemyGeo.T_ARMOR_SHADE, 0.34)
	EnemyGeo.oct_limb(s, Vector3(-0.16, 0.088, 0.19), Vector3(0.16, 0.088, 0.19), Vector2(0.05, 0.04), Vector2(0.05, 0.04), FUR, 0.36)
	# --- Schwerer Brauenkasten, Leuchtvisor, Wangenplatten ---------------------------
	EnemyGeo.faceted_plate(s, Vector3(0, 0.30, -0.138), Vector3(0.365, 0.07, 0.09), EnemyGeo.T_ARMOR_LIGHT, Vector3(0.16, 0.0, 0.0))
	EnemyGeo.faceted_box(s, Vector3(0, 0.245, -0.158), Vector3(0.305, 0.066, 0.045), EnemyGeo.GLASS)
	EnemyGeo.faceted_plate(g, Vector3(0, 0.247, -0.184), Vector3(0.245, 0.03, 0.014), CORE_GLOW)
	EnemyGeo.faceted_plate(g, Vector3(-0.055, 0.25, -0.193), Vector3(0.095, 0.014, 0.01), CORE_HOT)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.oct_limb(s, Vector3(0.138 * side, 0.215, -0.05), Vector3(0.10 * side, 0.075, -0.135), Vector2(0.072, 0.185), Vector2(0.078, 0.112), EnemyGeo.T_ARMOR, 0.34)
		EnemyGeo.oct_limb(s, Vector3(0.15 * side, 0.19, -0.12), Vector3(0.122 * side, 0.11, -0.165), Vector2(0.062, 0.10), Vector2(0.052, 0.072), WHITE_WASH, 0.34)
		# Massive Ohrblöcke mit Bolzen (achteckig)
		EnemyGeo.rod(s, Vector3(0.185 * side, 0.22, 0.0), Vector3(0.235 * side, 0.22, 0.0), 0.074, EnemyGeo.T_ARMOR_SHADE, 8)
		EnemyGeo.rod(s, Vector3(0.235 * side, 0.22, 0.0), Vector3(0.252 * side, 0.22, 0.0), 0.038, EnemyGeo.T_STEEL, 6)
		EnemyGeo.faceted_box(s, Vector3(0.188 * side, 0.338, 0.0), Vector3(0.034, 0.044, 0.12), PARKA_BLUE)
	# --- Verstärkter Mundschutz mit Atemventil (facettiert) --------------------------
	EnemyGeo.oct_limb(s, Vector3(0, 0.155, -0.152), Vector3(0, 0.085, -0.188), Vector2(0.195, 0.09), Vector2(0.155, 0.075), EnemyGeo.T_DARK, 0.32)
	EnemyGeo.rod(s, Vector3(0.0, 0.118, -0.185), Vector3(0.0, 0.118, -0.224), 0.046, EnemyGeo.T_STEEL, 8)
	EnemyGeo.rod(s, Vector3(0.0, 0.118, -0.224), Vector3(0.0, 0.118, -0.237), 0.034, EnemyGeo.T_DARK, 6)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(0.085 * side, 0.14, -0.16), Vector3(0.085 * side, 0.12, -0.19), 0.035, EnemyGeo.T_ARMOR_SHADE, 6)
	EnemyGeo.oct_limb(s, Vector3(0, 0.095, -0.10), Vector3(0, 0.055, -0.152), Vector2(0.245, 0.115), Vector2(0.185, 0.08), EnemyGeo.T_ARMOR_LIGHT, 0.32)
	# --- Schnee auf dem Helm --------------------------------------------------------
	EnemyGeo.snow_blob(s, Vector3(0.04, 0.40, 0.05), 0.06, Vector2(1.3, 1.0), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(s, Vector3(-0.08, 0.375, 0.09), 0.045, Vector2(1.1, 1.0), EnemyGeo.SNOW_BRIGHT)
	parts.append(EnemyGeo.part("Head", "", Vector3(0.0, 1.60, 0.0), s, g))


static func _build_shield(parts: Array) -> void:
	# Schmaler, seitlich vor dem Körper gehaltener Achteck-Turmschild (Torso-Koordinaten);
	# eigenes Teil, damit der Schildzustand (Überlast) ihn neigen und die Visual-Ebene den
	# Schild-Dome zeigen kann. Panzerplatte, Rahmen und Emitter sind durchgehend facettiert.
	# Die Schräge (Gieren/Neigen) kommt aus der Ruhepose in EnemyVisual._pose_shield_bearer.
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	var cx := -0.33
	# Oktagonale Panzerplatte (unten schmaler als oben), Vorder- und Rückseite
	EnemyGeo.octa_loft(s, Vector3(cx, 0.58, -0.45), Vector3(cx, 1.16, -0.44), 0.40, 0.075, 0.085, 0.56, 0.075, 0.13, EnemyGeo.T_ARMOR)
	EnemyGeo.octa_loft(s, Vector3(cx, 1.16, -0.44), Vector3(cx, 1.80, -0.43), 0.56, 0.075, 0.13, 0.52, 0.075, 0.15, EnemyGeo.T_ARMOR)
	EnemyGeo.octa_loft(s, Vector3(cx, 0.61, -0.405), Vector3(cx, 1.77, -0.395), 0.34, 0.04, 0.07, 0.47, 0.04, 0.125, EnemyGeo.T_ARMOR_SHADE)
	# Kalte Stahlplatte mit blauem Winkel, hellem Akzentstreifen und facettierten Eckspangen
	EnemyGeo.faceted_plate(s, Vector3(cx, 1.42, -0.472), Vector3(0.40, 0.60, 0.028), SHIELD_PLATE, Vector3.ZERO, 0.10)
	EnemyGeo.faceted_plate(s, Vector3(cx - 0.035, 1.42, -0.49), Vector3(0.085, 0.64, 0.018), PARKA_BLUE, Vector3(0.0, 0.0, 0.42))
	EnemyGeo.faceted_plate(s, Vector3(cx + 0.085, 1.42, -0.488), Vector3(0.034, 0.56, 0.014), SHIELD_TRIM, Vector3(0.0, 0.0, 0.42))
	EnemyGeo.faceted_box(s, Vector3(cx + 0.13, 1.78, -0.454), Vector3(0.14, 0.075, 0.028), EnemyGeo.T_ARMOR_SHADE, Vector3(0.0, 0.0, 0.70))
	EnemyGeo.faceted_box(s, Vector3(cx - 0.13, 0.60, -0.454), Vector3(0.14, 0.075, 0.028), EnemyGeo.T_ARMOR_SHADE, Vector3(0.0, 0.0, 0.70))
	# Rahmenholme und Eckemitter (achteckige Stahldorne, facettierte Gehäuse)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(cx + 0.315 * side, 0.63, -0.44), Vector3(cx + 0.315 * side, 1.76, -0.44), 0.032, EnemyGeo.T_STEEL, 8)
		for corner in [[0.63, 0.25, 0.655], [1.76, 0.23, 1.79]]:
			var cy: float = float(corner[0])
			var ex: float = cx + float(corner[1]) * side
			var ey: float = float(corner[2])
			EnemyGeo.rod(s, Vector3(cx + 0.30 * side, cy, -0.44), Vector3(ex, ey, -0.44), 0.026, EnemyGeo.T_STEEL, 6)
			EnemyGeo.faceted_box(s, Vector3(ex, ey, -0.482), Vector3(0.065, 0.065, 0.09), EnemyGeo.T_DARK)
			EnemyGeo.faceted_plate(g, Vector3(ex, ey, -0.532), Vector3(0.036, 0.036, 0.016), CORE_GLOW)
	# Energieprojektor: facettierter Kern in der Schildmitte (Achtkant-Dom, Leuchtring, heißer Kern)
	EnemyGeo.octa_loft(s, Vector3(cx, 1.24, -0.455), Vector3(cx, 1.24, -0.53), 0.24, 0.24, 0.09, 0.18, 0.18, 0.065, EnemyGeo.T_STEEL)
	EnemyGeo.octa_loft(s, Vector3(cx, 1.24, -0.53), Vector3(cx, 1.24, -0.552), 0.16, 0.16, 0.055, 0.13, 0.13, 0.045, EnemyGeo.T_DARK)
	EnemyGeo.octa_loft(g, Vector3(cx, 1.24, -0.552), Vector3(cx, 1.24, -0.566), 0.11, 0.11, 0.04, 0.08, 0.08, 0.028, CORE_GLOW)
	EnemyGeo.octa_loft(g, Vector3(cx, 1.24, -0.566), Vector3(cx, 1.24, -0.576), 0.06, 0.06, 0.02, 0.04, 0.04, 0.014, CORE_HOT)
	for k in 4:
		var ang := TAU * float(k) / 4.0 + 0.785
		var px := cx + cos(ang) * 0.15
		var py := 1.24 + sin(ang) * 0.15
		EnemyGeo.faceted_plate(g, Vector3(px, py, -0.486), Vector3(0.036, 0.036, 0.016), CORE_GLOW)
	# Statusleiste oben am Schild (leuchtet blau)
	EnemyGeo.faceted_box(s, Vector3(cx, 1.70, -0.476), Vector3(0.27, 0.052, 0.026), EnemyGeo.T_DARK)
	EnemyGeo.faceted_plate(g, Vector3(cx, 1.70, -0.492), Vector3(0.21, 0.028, 0.014), CORE_GLOW)
	# Haltegriffe und Strebe zum linken Unterarm
	EnemyGeo.rod(s, Vector3(cx - 0.07, 1.03, -0.37), Vector3(cx + 0.10, 1.03, -0.37), 0.024, EnemyGeo.T_STEEL, 6)
	EnemyGeo.rod(s, Vector3(cx - 0.07, 1.38, -0.37), Vector3(cx + 0.10, 1.38, -0.37), 0.024, EnemyGeo.T_STEEL, 6)
	EnemyGeo.rod(s, Vector3(-0.455, 1.14, -0.29), Vector3(-0.38, 1.16, -0.385), 0.034, EnemyGeo.T_STEEL, 6)
	EnemyGeo.faceted_box(s, Vector3(-0.45, 1.14, -0.285), Vector3(0.08, 0.10, 0.10), EnemyGeo.T_DARK)
	EnemyGeo.faceted_box(s, Vector3(-0.385, 1.16, -0.39), Vector3(0.09, 0.11, 0.07), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.snow_blob(s, Vector3(cx + 0.07, 1.815, -0.43), 0.05, Vector2(1.4, 1.0), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(s, Vector3(cx - 0.17, 1.805, -0.43), 0.038, Vector2(1.2, 1.0), EnemyGeo.SNOW_BRIGHT)
	parts.append(EnemyGeo.part("Shield", "Torso", Vector3.ZERO, s, g))


static func _build_arm(parts: Array, node_name: String, pivot: Vector3, elbow: Vector3, hand: Vector3, side: float) -> void:
	var s := EnemyGeo.begin()
	EnemyGeo.ball(s, Vector3.ZERO, 0.105, EnemyGeo.T_SUIT, Vector3(1.0, 0.95, 1.0), 8, 4)
	EnemyGeo.oct_limb(s, elbow * 0.08, elbow, Vector2(0.17, 0.18), Vector2(0.144, 0.155), EnemyGeo.T_ARMOR, 0.34)
	EnemyGeo.oct_limb(s, elbow * 0.20 + Vector3(side * 0.055, 0.0, 0.0), elbow * 0.72 + Vector3(side * 0.055, 0.0, 0.0), Vector2(0.064, 0.13), Vector2(0.054, 0.118), EnemyGeo.T_ARMOR_LIGHT, 0.34)
	EnemyGeo.faceted_plate(s, elbow * 0.46 + Vector3(side * 0.092, 0.0, 0.0), Vector3(0.024, 0.054, 0.084), WHITE_WASH)
	EnemyGeo.ball(s, elbow, 0.086, EnemyGeo.T_DARK, Vector3.ONE, 8, 4)
	EnemyGeo.ball(s, elbow + Vector3(side * 0.03, 0.0, 0.03), 0.072, EnemyGeo.T_ARMOR_SHADE, Vector3(0.9, 0.9, 1.0), 8, 4)
	var fore := hand - elbow
	var wrist := elbow + fore * 0.82
	EnemyGeo.oct_limb(s, elbow + fore * 0.06, wrist, Vector2(0.155, 0.165), Vector2(0.128, 0.134), EnemyGeo.T_ARMOR, 0.34)
	# Schwerer Unterarmpanzer mit Kante
	EnemyGeo.oct_limb(s, elbow + fore * 0.18 + Vector3(side * 0.045, 0.02, 0.0), elbow + fore * 0.76 + Vector3(side * 0.045, 0.02, 0.0), Vector2(0.06, 0.11), Vector2(0.052, 0.10), EnemyGeo.T_ARMOR_LIGHT, 0.34)
	EnemyGeo.oct_limb(s, wrist, elbow + fore * 0.94, Vector2(0.118, 0.124), Vector2(0.11, 0.116), EnemyGeo.T_SUIT, 0.34)
	var fdir := fore.normalized()
	EnemyGeo.oct_limb(s, elbow + fore * 0.92, hand + fdir * 0.045, Vector2(0.13, 0.14), Vector2(0.118, 0.128), EnemyGeo.T_DARK, 0.34)
	EnemyGeo.faceted_plate(s, hand + Vector3(0.0, 0.042, -0.03), Vector3(0.108, 0.054, 0.108), EnemyGeo.T_ARMOR_SHADE, Vector3(0.2, 0.0, 0.0))
	EnemyGeo.oct_limb(s, hand + Vector3(-side * 0.06, 0.02, -0.04), hand + Vector3(-side * 0.085, -0.02, -0.075), Vector2(0.048, 0.085), Vector2(0.04, 0.06), EnemyGeo.T_DARK, 0.34)
	parts.append(EnemyGeo.part(node_name, "", pivot, s))


static func _build_leg(parts: Array, leg_name: String, knee_name: String, pivot: Vector3, side: float) -> void:
	var s := EnemyGeo.begin()
	EnemyGeo.ball(s, Vector3(0.0, -0.005, 0.0), 0.122, EnemyGeo.T_SUIT, Vector3(1.0, 0.92, 1.0), 8, 4)
	var knee := Vector3(0.0, -0.46, -0.02)
	EnemyGeo.oct_limb(s, Vector3(0, -0.02, 0.0), knee, Vector2(0.22, 0.26), Vector2(0.18, 0.205), EnemyGeo.T_ARMOR, 0.34)
	# Oberschenkel-Außenplatte (Cuisse) mit weißer Tarnfläche
	EnemyGeo.oct_limb(s, Vector3(0.078 * side, -0.07, 0.0), Vector3(0.072 * side, -0.36, -0.012), Vector2(0.066, 0.205), Vector2(0.058, 0.17), EnemyGeo.T_ARMOR_LIGHT, 0.34)
	EnemyGeo.faceted_plate(s, Vector3(0.116 * side, -0.21, -0.006), Vector3(0.026, 0.114, 0.088), WHITE_WASH)
	EnemyGeo.oct_limb(s, Vector3(0.0, -0.08, -0.135), Vector3(0.0, -0.34, -0.115), Vector2(0.16, 0.055), Vector2(0.145, 0.05), EnemyGeo.T_ARMOR_SHADE, 0.34)
	EnemyGeo.band(s, Vector3(0.0, -0.36, 0.0), 0.192, 0.212, 0.05, EnemyGeo.T_DARK)
	parts.append(EnemyGeo.part(leg_name, "", pivot, s))

	var k := EnemyGeo.begin()
	EnemyGeo.ball(k, Vector3(0.0, 0.0, 0.0), 0.082, EnemyGeo.T_DARK, Vector3.ONE, 8, 4)
	EnemyGeo.octa_loft(k, Vector3(0.0, 0.10, -0.075), Vector3(0.0, -0.085, -0.08), 0.18, 0.16, 0.045, 0.16, 0.14, 0.04, EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.oct_limb(k, Vector3(0, 0.06, -0.138), Vector3(0, -0.05, -0.138), Vector2(0.13, 0.046), Vector2(0.115, 0.046), EnemyGeo.T_ARMOR_LIGHT, 0.34)
	EnemyGeo.faceted_plate(k, Vector3(0, 0.005, -0.163), Vector3(0.05, 0.044, 0.018), PARKA_BLUE)
	var ankle := Vector3(0.0, -0.40, 0.02)
	EnemyGeo.oct_limb(k, Vector3(0, -0.02, 0.0), ankle, Vector2(0.19, 0.215), Vector2(0.155, 0.175), EnemyGeo.T_ARMOR, 0.34)
	EnemyGeo.oct_limb(k, Vector3(0, -0.075, -0.095), Vector3(0, -0.33, -0.045), Vector2(0.155, 0.06), Vector2(0.128, 0.054), EnemyGeo.T_ARMOR_LIGHT, 0.34)
	EnemyGeo.oct_limb(k, Vector3(0, -0.11, 0.085), Vector3(0, -0.32, 0.07), Vector2(0.145, 0.054), Vector2(0.125, 0.05), EnemyGeo.T_ARMOR_SHADE, 0.34)
	EnemyGeo.faceted_plate(k, Vector3(0, -0.395, 0.0), Vector3(0.166, 0.062, 0.195), EnemyGeo.T_STEEL)
	parts.append(EnemyGeo.part(knee_name, leg_name, Vector3(0.0, -0.46, -0.02), k))

	var f := EnemyGeo.begin()
	EnemyGeo.oct_limb(f, Vector3(0, -0.405, -0.005), Vector3(0, -0.476, -0.035), Vector2(0.17, 0.205), Vector2(0.195, 0.30), EnemyGeo.T_DARK, 0.34)
	EnemyGeo.oct_limb(f, Vector3(0, -0.445, -0.16), Vector3(0, -0.482, -0.245), Vector2(0.18, 0.085), Vector2(0.17, 0.065), EnemyGeo.T_ARMOR_LIGHT, 0.34)
	EnemyGeo.faceted_plate(f, Vector3(0, -0.505, -0.035), Vector3(0.21, 0.034, 0.35), EnemyGeo.T_SUIT)
	EnemyGeo.faceted_plate(f, Vector3(0, -0.46, 0.09), Vector3(0.16, 0.074, 0.044), EnemyGeo.T_STEEL)
	EnemyGeo.faceted_plate(f, Vector3(0, -0.39, -0.02), Vector3(0.19, 0.038, 0.21), EnemyGeo.T_ARMOR)
	EnemyGeo.snow_blob(f, Vector3(-0.05 * side, -0.465, -0.16), 0.055, Vector2(1.25, 1.0), EnemyGeo.SNOW)
	var foot_pivot := Vector3(0.0, -0.40, 0.02)
	parts.append(EnemyGeo.part_shifted("Foot" + leg_name.substr(3), knee_name, foot_pivot, f, -foot_pivot))
