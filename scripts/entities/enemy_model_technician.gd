class_name EnemyModelTechnician
extends RefCounted
## Feldtechniker-Modell (Hoth-Fraktion, ca. 1,92 m) im facettierten Low-Poly-Stil:
## Unterstützer mit langem, wattiertem Thermo-Parka (blaue Jacke mit orangefarbenem
## Saum), Werkzeuggürtel, schwerem Reparatur-Rucksack (zwei facettierte
## Plasmabehälter, Bedienpaneel mit Leuchtanzeigen, eingeklappter Schwenkarm mit
## Werkzeugkopf, Warnleuchte, Antenne), Schutzhelm mit Stirnlampe, Schweißvisier und
## Vergrößerungslinse, Schweißbrenner am rechten Arm (glühende Düse), facettierter
## Schraubenschlüssel in der linken Hand. Alle Volumen sind Achtkant-Stümpfe,
## Platten achteckig abgeschrägt statt Kästen und Zylinder.
## Bewegliche Teile: Torso, Head, ArmL, ArmR, LegL/KneeL/FootL, LegR/KneeR/FootR.

const PARKA := Color(0.30, 0.43, 0.60)
const PARKA_LIGHT := Color(0.40, 0.54, 0.70)
const FUR := Color(0.93, 0.95, 0.99)
const CLOTH := Color(0.80, 0.86, 0.93)
const ACCENT := Color(0.86, 0.47, 0.20)
const HEAT_GLOW := Color(1.0, 0.60, 0.24)
const HEAT_HOT := Color(1.0, 0.86, 0.56)
const LENS := Color(0.30, 0.62, 0.82)


static func build() -> Dictionary:
	var parts: Array = []
	_build_torso(parts)
	_build_head(parts)
	_build_arm(parts, "ArmL", Vector3(-0.27, 1.41, 0.0), Vector3(-0.085, -0.235, -0.05), Vector3(-0.05, -0.41, -0.13), -1.0, false)
	_build_arm(parts, "ArmR", Vector3(0.27, 1.41, 0.0), Vector3(0.09, -0.245, -0.11), Vector3(0.05, -0.40, -0.27), 1.0, true)
	_build_leg(parts, "LegL", "KneeL", Vector3(-0.135, 0.94, 0.0), -1.0)
	_build_leg(parts, "LegR", "KneeR", Vector3(0.135, 0.94, 0.0), 1.0)
	return {"parts": parts, "height": 1.92, "radius": 0.46, "bar_y": 2.12, "bar_scale": 0.86}


static func _build_torso(parts: Array) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	# --- Becken, Parkaschoß (vorn offen, hinten länger) und Werkzeuggürtel -----------
	EnemyGeo.oct_limb(s, Vector3(0, 0.89, 0.0), Vector3(0, 1.05, 0.0), Vector2(0.31, 0.21), Vector2(0.35, 0.245), EnemyGeo.T_SUIT)
	EnemyGeo.oct_limb(s, Vector3(0.155, 1.075, 0.0), Vector3(0.20, 0.62, 0.02), Vector2(0.07, 0.245), Vector2(0.064, 0.275), PARKA, 0.32)
	EnemyGeo.oct_limb(s, Vector3(-0.155, 1.075, 0.0), Vector3(-0.20, 0.62, 0.02), Vector2(0.07, 0.245), Vector2(0.064, 0.275), PARKA, 0.32)
	EnemyGeo.oct_limb(s, Vector3(0.0, 1.08, 0.13), Vector3(0.0, 0.56, 0.165), Vector2(0.32, 0.06), Vector2(0.37, 0.055), PARKA, 0.32)
	# Orangefarbener Saum als facettierte Bänder
	EnemyGeo.band(s, Vector3(0.20, 0.625, 0.02), 0.072, 0.28, 0.04, ACCENT)
	EnemyGeo.band(s, Vector3(-0.20, 0.625, 0.02), 0.072, 0.28, 0.04, ACCENT)
	EnemyGeo.faceted_box(s, Vector3(0.0, 0.565, 0.168), Vector3(0.37, 0.04, 0.048), ACCENT)
	EnemyGeo.band(s, Vector3(0.0, 1.005, 0.0), 0.378, 0.275, 0.066, EnemyGeo.T_DARK)
	EnemyGeo.faceted_plate(s, Vector3(0.0, 1.005, -0.145), Vector3(0.09, 0.06, 0.032), EnemyGeo.T_STEEL)
	# Werkzeugtaschen, Schraubendreher, Hammergriff (facettiert)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.oct_limb(s, Vector3(0.205 * side, 1.035, -0.05), Vector3(0.215 * side, 0.90, -0.055), Vector2(0.074, 0.115), Vector2(0.08, 0.128), CLOTH, 0.28)
		EnemyGeo.faceted_plate(s, Vector3(0.205 * side, 1.038, -0.052), Vector3(0.084, 0.03, 0.125), EnemyGeo.T_DARK)
		EnemyGeo.faceted_plate(s, Vector3(0.245 * side, 0.965, -0.055), Vector3(0.016, 0.062, 0.054), ACCENT)
		EnemyGeo.rod(s, Vector3(0.07 * side, 1.06, -0.14), Vector3(0.07 * side, 1.115, -0.145), 0.014, EnemyGeo.T_STEEL, 6)
	EnemyGeo.rod(s, Vector3(-0.10, 1.06, 0.155), Vector3(-0.115, 1.14, 0.16), 0.02, EnemyGeo.T_GUNMETAL, 6)
	# --- Wattierte Jacke mit Arbeits-/Panzerlatz (Achtkant-Stümpfe) ------------------
	EnemyGeo.oct_limb(s, Vector3(0.0, 1.05, 0.0), Vector3(0.0, 1.24, 0.0), Vector2(0.33, 0.225), Vector2(0.36, 0.24), PARKA, 0.34)
	EnemyGeo.oct_limb(s, Vector3(0.0, 1.24, 0.0), Vector3(0.0, 1.46, 0.0), Vector2(0.36, 0.24), Vector2(0.41, 0.255), PARKA, 0.34)
	# Steppnähte der Jacke als umlaufende facettierte Bänder
	for k in 2:
		EnemyGeo.band(s, Vector3(0.0, 1.10 + 0.065 * float(k), 0.0), 0.334 + 0.006 * float(k), 0.232, 0.022, PARKA_LIGHT)
		EnemyGeo.band(s, Vector3(0.0, 1.10 + 0.065 * float(k), 0.0), 0.34 + 0.006 * float(k), 0.238, 0.022, PARKA_LIGHT)
	# Arbeitslatz (facettierte Panzerplatte) mit Tasche und Warnstreifen
	EnemyGeo.oct_limb(s, Vector3(-0.07, 1.225, -0.115), Vector3(-0.075, 1.44, -0.108), Vector2(0.19, 0.06), Vector2(0.22, 0.066), EnemyGeo.T_ARMOR_SHADE, 0.32)
	EnemyGeo.oct_limb(s, Vector3(0.085, 1.225, -0.115), Vector3(0.09, 1.44, -0.108), Vector2(0.17, 0.06), Vector2(0.19, 0.066), EnemyGeo.T_ARMOR_SHADE, 0.32)
	EnemyGeo.faceted_plate(s, Vector3(0.0, 1.335, -0.154), Vector3(0.032, 0.22, 0.024), EnemyGeo.T_DARK)
	EnemyGeo.faceted_plate(s, Vector3(0.075, 1.30, -0.152), Vector3(0.116, 0.104, 0.034), CLOTH)
	EnemyGeo.faceted_plate(s, Vector3(0.075, 1.335, -0.172), Vector3(0.12, 0.03, 0.016), ACCENT)
	EnemyGeo.faceted_plate(s, Vector3(0.07, 1.405, -0.15), Vector3(0.104, 0.026, 0.018), ACCENT, Vector3(0.0, 0.0, 0.45))
	# Schweißgerät-Regler am Gürtel vorn rechts
	EnemyGeo.faceted_box(s, Vector3(0.12, 1.055, -0.135), Vector3(0.094, 0.08, 0.048), EnemyGeo.T_DARK)
	EnemyGeo.faceted_plate(g, Vector3(0.10, 1.065, -0.164), Vector3(0.026, 0.024, 0.012), HEAT_GLOW)
	EnemyGeo.faceted_plate(g, Vector3(0.14, 1.05, -0.164), Vector3(0.026, 0.024, 0.012), EnemyGeo.GLOW_CYAN)
	# --- Reparatur-Rucksack: Plasmabehälter, Paneel, Schwenkarm, Warnleuchte ---------
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.13, 0.185), Vector3(0.0, 1.62, 0.20), 0.37, 0.22, 0.06, 0.36, 0.215, 0.06, EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.faceted_plate(s, Vector3(0.0, 1.40, 0.313), Vector3(0.24, 0.22, 0.034), EnemyGeo.T_DARK)
	# Bedienpaneel mit Anzeigen
	for k in 3:
		EnemyGeo.faceted_plate(g, Vector3(-0.07 + 0.06 * float(k), 1.455, 0.334), Vector3(0.034, 0.024, 0.012), HEAT_GLOW if k != 1 else EnemyGeo.GLOW_CYAN)
	for k in 3:
		EnemyGeo.faceted_box(s, Vector3(0.0, 1.35 + 0.04 * float(k), 0.332), Vector3(0.18, 0.02, 0.016), EnemyGeo.T_STEEL)
	# Zwei facettierte Plasmabehälter mit orangefarbenen Bändern und Stahldeckeln
	for side: float in [-1.0, 1.0]:
		var tx := 0.115 * side
		EnemyGeo.oct_limb(s, Vector3(tx, 1.24, 0.345), Vector3(tx, 1.52, 0.345), Vector2(0.10, 0.10), Vector2(0.105, 0.105), EnemyGeo.T_STEEL, 0.4)
		EnemyGeo.band(s, Vector3(tx, 1.315, 0.345), 0.108, 0.108, 0.032, ACCENT, 0.045)
		EnemyGeo.band(s, Vector3(tx, 1.435, 0.345), 0.108, 0.108, 0.032, ACCENT, 0.045)
		EnemyGeo.oct_limb(s, Vector3(tx, 1.52, 0.345), Vector3(tx, 1.558, 0.345), Vector2(0.074, 0.074), Vector2(0.06, 0.06), EnemyGeo.T_DARK, 0.4)
		EnemyGeo.faceted_plate(g, Vector3(tx, 1.566, 0.345), Vector3(0.034, 0.016, 0.034), HEAT_GLOW)
		# Schlauch vom Behälter zum Brenner (über die rechte Schulter)
		EnemyGeo.rod(s, Vector3(0.115, 1.55, 0.345), Vector3(0.19, 1.62, 0.20), 0.022, EnemyGeo.T_DARK, 6)
		EnemyGeo.rod(s, Vector3(0.19, 1.62, 0.20), Vector3(0.275, 1.56, 0.04), 0.022, EnemyGeo.T_DARK, 6)
		EnemyGeo.rod(s, Vector3(0.275, 1.56, 0.04), Vector3(0.30, 1.46, -0.10), 0.022, EnemyGeo.T_DARK, 6)
	# Eingeklappter Schwenkarm mit Werkzeugkopf über der rechten Schulter
	EnemyGeo.faceted_box(s, Vector3(0.15, 1.635, 0.20), Vector3(0.08, 0.065, 0.08), EnemyGeo.T_DARK)
	EnemyGeo.rod(s, Vector3(0.15, 1.65, 0.20), Vector3(0.25, 1.87, 0.16), 0.028, EnemyGeo.T_STEEL, 6)
	EnemyGeo.ball(s, Vector3(0.25, 1.87, 0.16), 0.046, EnemyGeo.T_DARK, Vector3.ONE, 8, 4)
	EnemyGeo.rod(s, Vector3(0.25, 1.87, 0.16), Vector3(0.235, 1.925, -0.06), 0.024, EnemyGeo.T_STEEL, 6)
	EnemyGeo.faceted_box(s, Vector3(0.233, 1.935, -0.095), Vector3(0.064, 0.06, 0.09), EnemyGeo.T_GUNMETAL)
	EnemyGeo.faceted_plate(g, Vector3(0.233, 1.912, -0.144), Vector3(0.032, 0.022, 0.014), HEAT_GLOW)
	# Warnleuchte und Antenne links
	EnemyGeo.rod(s, Vector3(-0.12, 1.62, 0.30), Vector3(-0.12, 1.69, 0.30), 0.028, EnemyGeo.T_DARK, 6)
	EnemyGeo.rod(g, Vector3(-0.12, 1.69, 0.30), Vector3(-0.12, 1.727, 0.30), 0.035, EnemyGeo.GLOW_AMBER, 6)
	EnemyGeo.rod(s, Vector3(-0.155, 1.60, 0.22), Vector3(-0.175, 1.90, 0.27), 0.009, EnemyGeo.T_DARK, 6)
	EnemyGeo.faceted_box(g, Vector3(-0.176, 1.914, 0.272), Vector3(0.028, 0.028, 0.028), EnemyGeo.GLOW_CYAN)
	EnemyGeo.snow_blob(s, Vector3(0.0, 1.625, 0.185), 0.075, Vector2(1.5, 1.0), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(s, Vector3(0.08, 1.62, 0.15), 0.05, Vector2(1.2, 1.0), EnemyGeo.SNOW_BRIGHT)
	# --- Schulterkappen mit Warnstreifen und Kapuzenkragen (facettiert) --------------
	for side: float in [-1.0, 1.0]:
		EnemyGeo.oct_limb(s, Vector3(0.215 * side, 1.475, 0.0), Vector3(0.338 * side, 1.425, 0.0), Vector2(0.135, 0.25), Vector2(0.11, 0.22), PARKA_LIGHT, 0.36)
		EnemyGeo.faceted_plate(s, Vector3(0.303 * side, 1.492, 0.0), Vector3(0.08, 0.028, 0.20), ACCENT, Vector3(0.0, 0.0, 0.3 * side))
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.415, 0.02), Vector3(0.0, 1.505, 0.03), 0.40, 0.31, 0.085, 0.34, 0.27, 0.075, CLOTH)
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.495, 0.035), Vector3(0.0, 1.545, 0.04), 0.34, 0.27, 0.075, 0.28, 0.225, 0.065, FUR)
	EnemyGeo.oct_limb(s, Vector3(0, 1.42, 0), Vector3(0, 1.51, 0), Vector2(0.18, 0.18), Vector2(0.16, 0.16), EnemyGeo.T_SUIT, 0.36)
	parts.append(EnemyGeo.part("Torso", "", Vector3.ZERO, s, g))


static func _build_head(parts: Array) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	# --- Kapuze / Kragen am Helm (facettiert) ---------------------------------------
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.015, 0.035), Vector3(0.0, 0.15, 0.045), 0.29, 0.27, 0.085, 0.30, 0.275, 0.085, PARKA)
	EnemyGeo.oct_limb(s, Vector3(-0.15, 0.105, 0.01), Vector3(0.15, 0.105, 0.01), Vector2(0.225, 0.055), Vector2(0.225, 0.055), FUR, 0.36)
	# --- Helm mit Schutzrippe und Nackenschutz (Achtkantschalen) ---------------------
	EnemyGeo.oct_limb(s, Vector3(0, 0.12, 0.0), Vector3(0, 0.30, 0.005), Vector2(0.205, 0.215), Vector2(0.19, 0.20), EnemyGeo.T_ARMOR_LIGHT, 0.36)
	EnemyGeo.oct_limb(s, Vector3(0, 0.30, 0.005), Vector3(0, 0.365, 0.012), Vector2(0.19, 0.20), Vector2(0.118, 0.128), EnemyGeo.T_ARMOR_LIGHT, 0.36)
	EnemyGeo.oct_limb(s, Vector3(0, 0.365, 0.012), Vector3(0, 0.397, 0.014), Vector2(0.118, 0.128), Vector2(0.052, 0.062), EnemyGeo.T_ARMOR, 0.36)
	EnemyGeo.oct_limb(s, Vector3(0, 0.376, -0.085), Vector3(0, 0.37, 0.115), Vector2(0.06, 0.056), Vector2(0.06, 0.05), ACCENT, 0.34)
	EnemyGeo.oct_limb(s, Vector3(0, 0.25, 0.12), Vector3(0, 0.11, 0.158), Vector2(0.295, 0.10), Vector2(0.265, 0.088), EnemyGeo.T_ARMOR_SHADE, 0.34)
	# --- Schweißvisier (facettiertes Schild mit Leuchtspalt) -------------------------
	EnemyGeo.faceted_plate(s, Vector3(0, 0.292, -0.13), Vector3(0.318, 0.066, 0.078), EnemyGeo.T_ARMOR, Vector3(0.16, 0.0, 0.0))
	EnemyGeo.faceted_box(s, Vector3(0, 0.243, -0.142), Vector3(0.26, 0.078, 0.04), EnemyGeo.GLASS)
	EnemyGeo.faceted_plate(g, Vector3(-0.015, 0.243, -0.166), Vector3(0.175, 0.024, 0.012), HEAT_GLOW)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.oct_limb(s, Vector3(0.118 * side, 0.20, -0.045), Vector3(0.085 * side, 0.085, -0.115), Vector2(0.064, 0.16), Vector2(0.066, 0.098), EnemyGeo.T_ARMOR, 0.34)
		# Ohrenschutz mit Warnband (achteckig)
		EnemyGeo.rod(s, Vector3(0.152 * side, 0.215, 0.0), Vector3(0.198 * side, 0.215, 0.0), 0.064, EnemyGeo.T_ARMOR_SHADE, 8)
		EnemyGeo.rod(s, Vector3(0.198 * side, 0.215, 0.0), Vector3(0.212 * side, 0.215, 0.0), 0.034, EnemyGeo.T_STEEL, 6)
	# Bügel der Ohrenschützer über den Helm
	EnemyGeo.oct_limb(s, Vector3(-0.165, 0.285, 0.0), Vector3(-0.12, 0.378, 0.0), Vector2(0.046, 0.07), Vector2(0.046, 0.07), ACCENT, 0.34)
	EnemyGeo.oct_limb(s, Vector3(0.165, 0.285, 0.0), Vector3(0.12, 0.378, 0.0), Vector2(0.046, 0.07), Vector2(0.046, 0.07), ACCENT, 0.34)
	# --- Stirnlampe (facettiertes Gehäuse + Leuchtlinse) und Vergrößerungslinse ------
	EnemyGeo.faceted_box(s, Vector3(0.0, 0.337, -0.085), Vector3(0.10, 0.074, 0.08), EnemyGeo.T_DARK)
	EnemyGeo.faceted_plate(g, Vector3(0.0, 0.337, -0.132), Vector3(0.074, 0.054, 0.02), HEAT_HOT)
	EnemyGeo.rod(s, Vector3(0.0, 0.335, -0.128), Vector3(0.0, 0.335, -0.144), 0.036, EnemyGeo.T_STEEL, 8)
	EnemyGeo.rod(s, Vector3(0.0, 0.335, -0.144), Vector3(0.0, 0.335, -0.151), 0.028, HEAT_HOT, 8)
	# Vergrößerungslinse vor dem rechten Auge (Stahlfassung + Glas)
	EnemyGeo.rod(s, Vector3(0.085, 0.24, -0.16), Vector3(0.085, 0.24, -0.196), 0.054, EnemyGeo.T_STEEL, 8)
	EnemyGeo.rod(s, Vector3(0.085, 0.24, -0.196), Vector3(0.085, 0.24, -0.206), 0.042, LENS, 8)
	EnemyGeo.faceted_plate(g, Vector3(0.07, 0.252, -0.212), Vector3(0.026, 0.014, 0.01), Color(0.6, 0.86, 1.0))
	# --- Atemmaske mit Doppelfilter und Kinnplatte (facettiert) ----------------------
	EnemyGeo.oct_limb(s, Vector3(0, 0.16, -0.142), Vector3(0, 0.108, -0.188), Vector2(0.175, 0.08), Vector2(0.13, 0.065), EnemyGeo.T_DARK, 0.32)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(0.072 * side, 0.125, -0.155), Vector3(0.072 * side, 0.10, -0.182), 0.037, EnemyGeo.T_ARMOR_SHADE, 6)
		EnemyGeo.rod(s, Vector3(0.072 * side, 0.10, -0.182), Vector3(0.072 * side, 0.091, -0.195), 0.027, EnemyGeo.T_DARK, 6)
	EnemyGeo.oct_limb(s, Vector3(0, 0.085, -0.085), Vector3(0, 0.05, -0.132), Vector2(0.195, 0.095), Vector2(0.145, 0.065), EnemyGeo.T_ARMOR, 0.32)
	EnemyGeo.snow_blob(s, Vector3(0.03, 0.362, 0.06), 0.055, Vector2(1.3, 1.0), EnemyGeo.SNOW)
	parts.append(EnemyGeo.part("Head", "", Vector3(0.0, 1.49, 0.0), s, g))


static func _build_arm(parts: Array, node_name: String, pivot: Vector3, elbow: Vector3, hand: Vector3, side: float, with_torch: bool) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	EnemyGeo.ball(s, Vector3.ZERO, 0.084, PARKA, Vector3(1.0, 0.94, 1.0), 8, 4)
	EnemyGeo.oct_limb(s, elbow * 0.08, elbow, Vector2(0.13, 0.14), Vector2(0.11, 0.118), PARKA, 0.34)
	EnemyGeo.oct_limb(s, elbow * 0.30 + Vector3(side * 0.04, 0.0, 0.0), elbow * 0.80 + Vector3(side * 0.04, 0.0, 0.0), Vector2(0.05, 0.085), Vector2(0.04, 0.08), PARKA_LIGHT, 0.34)
	EnemyGeo.ball(s, elbow, 0.068, EnemyGeo.T_DARK, Vector3.ONE, 8, 4)
	EnemyGeo.ball(s, elbow + Vector3(side * 0.02, 0.0, 0.02), 0.058, ACCENT, Vector3(0.9, 0.9, 1.0), 8, 4)
	var fore := hand - elbow
	var wrist := elbow + fore * 0.82
	EnemyGeo.oct_limb(s, elbow + fore * 0.07, wrist, Vector2(0.12, 0.125), Vector2(0.095, 0.10), PARKA_LIGHT, 0.34)
	# Grober Lederhandschuh mit Stulpe
	EnemyGeo.oct_limb(s, elbow + fore * 0.18, elbow + fore * 0.50, Vector2(0.125, 0.13), Vector2(0.115, 0.12), EnemyGeo.T_DARK, 0.34)
	EnemyGeo.oct_limb(s, elbow + fore * 0.70, wrist, Vector2(0.11, 0.116), Vector2(0.095, 0.10), EnemyGeo.T_ARMOR_SHADE if with_torch else CLOTH, 0.34)
	EnemyGeo.oct_limb(s, wrist, elbow + fore * 0.93, Vector2(0.092, 0.098), Vector2(0.086, 0.092), EnemyGeo.T_SUIT, 0.34)
	var fdir := fore.normalized()
	EnemyGeo.oct_limb(s, elbow + fore * 0.92, hand + fdir * 0.035, Vector2(0.10, 0.108), Vector2(0.092, 0.098), EnemyGeo.T_DARK, 0.34)
	EnemyGeo.faceted_plate(s, hand + Vector3(0.0, 0.03, -0.02), Vector3(0.085, 0.04, 0.078), EnemyGeo.T_ARMOR_SHADE, Vector3(0.2, 0.0, 0.0))
	if with_torch:
		# Schweißbrenner: facettierter Griff, Brennerhals, Düse mit Glut
		var hx := hand.x
		var hy := hand.y
		var hz := hand.z
		EnemyGeo.faceted_box(s, Vector3(hx, hy - 0.035, hz - 0.02), Vector3(0.058, 0.125, 0.064), EnemyGeo.T_GUNMETAL, Vector3(0.2, 0.0, 0.0))
		EnemyGeo.faceted_box(s, Vector3(hx, hy + 0.01, hz - 0.12), Vector3(0.066, 0.078, 0.245), EnemyGeo.T_STEEL)
		EnemyGeo.faceted_plate(s, Vector3(hx, hy + 0.054, hz - 0.13), Vector3(0.044, 0.026, 0.18), ACCENT)
		EnemyGeo.faceted_plate(s, Vector3(hx, hy - 0.047, hz - 0.13), Vector3(0.052, 0.034, 0.14), EnemyGeo.T_GUNMETAL)
		EnemyGeo.rod(s, Vector3(hx, hy + 0.005, hz - 0.23), Vector3(hx, hy + 0.005, hz - 0.42), 0.026, EnemyGeo.T_GUNMETAL, 6)
		EnemyGeo.rod(s, Vector3(hx, hy + 0.005, hz - 0.30), Vector3(hx, hy + 0.005, hz - 0.328), 0.037, EnemyGeo.T_STEEL, 6)
		EnemyGeo.rod(s, Vector3(hx, hy + 0.005, hz - 0.42), Vector3(hx, hy + 0.005, hz - 0.50), 0.03, EnemyGeo.T_ARMOR_SHADE, 6, 0.022)
		EnemyGeo.rod(g, Vector3(hx, hy + 0.005, hz - 0.50), Vector3(hx, hy + 0.005, hz - 0.535), 0.018, HEAT_GLOW, 6, 0.008)
		EnemyGeo.rod(g, Vector3(hx, hy + 0.005, hz - 0.535), Vector3(hx, hy + 0.005, hz - 0.552), 0.008, HEAT_HOT, 6, 0.002)
		# Gasleitung vom Griff zum Arm zurück
		EnemyGeo.rod(s, Vector3(hx, hy - 0.06, hz - 0.03), Vector3(elbow.x, elbow.y - 0.075, elbow.z - 0.02), 0.018, EnemyGeo.T_DARK, 6)
		EnemyGeo.rod(s, Vector3(elbow.x, elbow.y - 0.075, elbow.z - 0.02), Vector3(0.10, -0.05, 0.075), 0.018, EnemyGeo.T_DARK, 6)
	else:
		# Facettierter Schraubenschlüssel in der linken Hand (Griff im Handschuh, Maul vorn)
		var lx := hand.x
		var ly := hand.y
		var lz := hand.z
		EnemyGeo.faceted_box(s, Vector3(lx, ly - 0.01, lz - 0.06), Vector3(0.034, 0.054, 0.345), EnemyGeo.T_STEEL)
		EnemyGeo.faceted_plate(s, Vector3(lx, ly - 0.01, lz - 0.255), Vector3(0.108, 0.04, 0.08), EnemyGeo.T_STEEL)
		EnemyGeo.faceted_plate(s, Vector3(lx, ly + 0.034, lz - 0.285), Vector3(0.05, 0.042, 0.085), EnemyGeo.T_STEEL)
		EnemyGeo.faceted_plate(s, Vector3(lx, ly - 0.054, lz - 0.285), Vector3(0.05, 0.042, 0.085), EnemyGeo.T_STEEL)
	parts.append(EnemyGeo.part(node_name, "", pivot, s, g))


static func _build_leg(parts: Array, leg_name: String, knee_name: String, pivot: Vector3, side: float) -> void:
	var s := EnemyGeo.begin()
	EnemyGeo.ball(s, Vector3(0.0, -0.005, 0.0), 0.09, PARKA, Vector3(1.0, 0.92, 1.0), 8, 4)
	var knee := Vector3(0.0, -0.43, -0.025)
	EnemyGeo.oct_limb(s, Vector3(0, -0.02, 0.0), knee, Vector2(0.165, 0.195), Vector2(0.14, 0.165), PARKA, 0.34)
	# Wattierte Steppnähte + Werkzeugtasche am Oberschenkel
	EnemyGeo.band(s, Vector3(0.0, -0.16, 0.0), 0.17, 0.20, 0.028, PARKA_LIGHT)
	EnemyGeo.band(s, Vector3(0.0, -0.30, -0.005), 0.156, 0.185, 0.028, PARKA_LIGHT)
	EnemyGeo.oct_limb(s, Vector3(0.082 * side, -0.13, -0.02), Vector3(0.09 * side, -0.32, -0.02), Vector2(0.054, 0.13), Vector2(0.06, 0.142), CLOTH, 0.28)
	EnemyGeo.faceted_plate(s, Vector3(0.088 * side, -0.138, -0.02), Vector3(0.064, 0.028, 0.148), EnemyGeo.T_DARK)
	EnemyGeo.faceted_plate(s, Vector3(0.09 * side, -0.24, -0.02), Vector3(0.042, 0.054, 0.024), ACCENT)
	parts.append(EnemyGeo.part(leg_name, "", pivot, s))

	var k := EnemyGeo.begin()
	EnemyGeo.ball(k, Vector3(0.0, 0.0, 0.0), 0.064, EnemyGeo.T_DARK, Vector3.ONE, 8, 4)
	# Gepolsterter Knieschutz mit Warnstreifen
	EnemyGeo.oct_limb(k, Vector3(0, 0.075, -0.072), Vector3(0, -0.065, -0.08), Vector2(0.155, 0.095), Vector2(0.14, 0.09), EnemyGeo.T_ARMOR_SHADE, 0.34)
	EnemyGeo.faceted_plate(k, Vector3(0, 0.005, -0.128), Vector3(0.095, 0.038, 0.024), ACCENT)
	var ankle := Vector3(0.0, -0.38, 0.02)
	EnemyGeo.oct_limb(k, Vector3(0, -0.02, 0.0), ankle, Vector2(0.15, 0.175), Vector2(0.125, 0.145), PARKA, 0.34)
	EnemyGeo.octa_loft(k, Vector3(0, -0.10, 0.02), Vector3(0, -0.34, 0.02), 0.16, 0.185, 0.04, 0.14, 0.16, 0.035, CLOTH)
	EnemyGeo.oct_limb(k, Vector3(0, -0.085, -0.072), Vector3(0, -0.32, -0.02), Vector2(0.105, 0.05), Vector2(0.092, 0.045), EnemyGeo.T_ARMOR_SHADE, 0.34)
	EnemyGeo.faceted_plate(k, Vector3(0, -0.36, 0.02), Vector3(0.146, 0.054, 0.165), EnemyGeo.T_STEEL)
	for y: float in [-0.15, -0.26]:
		EnemyGeo.band(k, Vector3(0.0, y, 0.02), 0.164, 0.19, 0.026, EnemyGeo.T_DARK)
	EnemyGeo.faceted_plate(k, Vector3(0.088 * side, -0.205, 0.02), Vector3(0.022, 0.058, 0.054), ACCENT)
	parts.append(EnemyGeo.part(knee_name, leg_name, Vector3(0.0, -0.43, -0.025), k))

	var f := EnemyGeo.begin()
	EnemyGeo.oct_limb(f, Vector3(0, -0.385, -0.015), Vector3(0, -0.468, -0.045), Vector2(0.146, 0.175), Vector2(0.17, 0.30), EnemyGeo.T_DARK, 0.34)
	EnemyGeo.oct_limb(f, Vector3(0, -0.44, -0.13), Vector3(0, -0.478, -0.202), Vector2(0.155, 0.09), Vector2(0.15, 0.068), EnemyGeo.T_ARMOR_SHADE, 0.34)
	EnemyGeo.faceted_plate(f, Vector3(0, -0.497, -0.045), Vector3(0.18, 0.034, 0.335), EnemyGeo.T_SUIT, Vector3.ZERO, 0.05)
	EnemyGeo.faceted_plate(f, Vector3(0, -0.45, 0.075), Vector3(0.135, 0.078, 0.046), EnemyGeo.T_STEEL)
	EnemyGeo.faceted_plate(f, Vector3(0, -0.472, -0.045), Vector3(0.185, 0.026, 0.34), EnemyGeo.T_STEEL, Vector3.ZERO, 0.05)
	EnemyGeo.snow_blob(f, Vector3(-0.045 * side, -0.475, -0.16), 0.045, Vector2(1.2, 1.0), EnemyGeo.SNOW)
	var foot_pivot := Vector3(0.0, -0.38, 0.0)
	parts.append(EnemyGeo.part_shifted("Foot" + leg_name.substr(3), knee_name, foot_pivot, f, -foot_pivot))
