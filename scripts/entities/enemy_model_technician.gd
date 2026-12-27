class_name EnemyModelTechnician
extends RefCounted
## Feldtechniker-Modell (Hoth-Fraktion, ca. 1,92 m) im Low-Poly-Stil: Unterstützer
## mit langem Thermo-Parka (blaue wattierte Jacke mit orangefarbenem Saum), Werkzeug-
## gürtel, schwerem Reparatur-Rucksack (zwei Plasmabehälter, Bedienpaneel mit
## Leuchtanzeigen, eingeklappter Schwenkarm mit Werkzeugkopf, Warnleuchte, Antenne),
## Schutzhelm mit Stirnlampe, Schweißvisier und Vergrößerungslinse, Schweißbrenner am
## rechten Arm (glühende Düse), Schraubenschlüssel in der linken Hand.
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
	EnemyGeo.loft(s, Vector3(0, 0.89, 0.0), Vector3(0, 1.05, 0.0), Vector2(0.31, 0.21), Vector2(0.35, 0.245), EnemyGeo.T_SUIT)
	EnemyGeo.loft(s, Vector3(0.155, 1.075, 0.0), Vector3(0.20, 0.62, 0.02), Vector2(0.06, 0.24), Vector2(0.055, 0.27), PARKA)
	EnemyGeo.loft(s, Vector3(-0.155, 1.075, 0.0), Vector3(-0.20, 0.62, 0.02), Vector2(0.06, 0.24), Vector2(0.055, 0.27), PARKA)
	EnemyGeo.loft(s, Vector3(0.0, 1.08, 0.13), Vector3(0.0, 0.56, 0.165), Vector2(0.32, 0.05), Vector2(0.36, 0.045), PARKA)
	EnemyGeo.box(s, Vector3(0.20, 0.625, 0.02), Vector3(0.062, 0.035, 0.275), ACCENT)
	EnemyGeo.box(s, Vector3(-0.20, 0.625, 0.02), Vector3(0.062, 0.035, 0.275), ACCENT)
	EnemyGeo.box(s, Vector3(0.0, 0.565, 0.166), Vector3(0.365, 0.035, 0.04), ACCENT)
	EnemyGeo.box(s, Vector3(0.0, 1.005, 0.0), Vector3(0.375, 0.062, 0.27), EnemyGeo.T_DARK)
	EnemyGeo.box(s, Vector3(0.0, 1.005, -0.142), Vector3(0.085, 0.055, 0.026), EnemyGeo.T_STEEL)
	# Werkzeugtaschen, Schraubendreher, Hammergriff
	for side: float in [-1.0, 1.0]:
		EnemyGeo.loft(s, Vector3(0.205 * side, 1.03, -0.05), Vector3(0.215 * side, 0.90, -0.055), Vector2(0.07, 0.115), Vector2(0.075, 0.125), CLOTH)
		EnemyGeo.box(s, Vector3(0.205 * side, 1.03, -0.052), Vector3(0.078, 0.028, 0.12), EnemyGeo.T_DARK)
		EnemyGeo.box(s, Vector3(0.243 * side, 0.965, -0.055), Vector3(0.012, 0.06, 0.05), ACCENT)
		EnemyGeo.rod(s, Vector3(0.07 * side, 1.06, -0.14), Vector3(0.07 * side, 1.115, -0.145), 0.014, EnemyGeo.T_STEEL, 6)
	EnemyGeo.rod(s, Vector3(-0.10, 1.06, 0.155), Vector3(-0.115, 1.14, 0.16), 0.02, EnemyGeo.T_GUNMETAL, 6)
	# --- Wattierte Jacke mit Arbeits-/Panzerlatz --------------------------------------
	EnemyGeo.loft(s, Vector3(0.0, 1.05, 0.0), Vector3(0.0, 1.24, 0.0), Vector2(0.33, 0.225), Vector2(0.36, 0.24), PARKA)
	EnemyGeo.loft(s, Vector3(0.0, 1.24, 0.0), Vector3(0.0, 1.46, 0.0), Vector2(0.36, 0.24), Vector2(0.41, 0.255), PARKA)
	# Steppnähte der Jacke
	for k in 2:
		EnemyGeo.box(s, Vector3(0.0, 1.10 + 0.065 * float(k), -0.118), Vector3(0.30, 0.018, 0.02), PARKA_LIGHT)
		EnemyGeo.box(s, Vector3(0.0, 1.10 + 0.065 * float(k), 0.118), Vector3(0.31, 0.018, 0.02), PARKA_LIGHT)
	# Arbeitslatz (Panzerplatte) mit Tasche und Warnstreifen
	EnemyGeo.loft(s, Vector3(-0.07, 1.225, -0.115), Vector3(-0.075, 1.44, -0.108), Vector2(0.19, 0.055), Vector2(0.22, 0.062), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.loft(s, Vector3(0.085, 1.225, -0.115), Vector3(0.09, 1.44, -0.108), Vector2(0.17, 0.055), Vector2(0.19, 0.062), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(s, Vector3(0.0, 1.335, -0.152), Vector3(0.03, 0.22, 0.02), EnemyGeo.T_DARK)
	EnemyGeo.box(s, Vector3(0.075, 1.30, -0.148), Vector3(0.112, 0.10, 0.03), CLOTH)
	EnemyGeo.box(s, Vector3(0.075, 1.335, -0.166), Vector3(0.115, 0.026, 0.012), ACCENT)
	EnemyGeo.box_rot(s, Vector3(0.07, 1.405, -0.146), Vector3(0.10, 0.022, 0.014), ACCENT, Vector3(0.0, 0.0, 0.45))
	# Schweißgerät-Regler am Gürtel vorn rechts
	EnemyGeo.box(s, Vector3(0.12, 1.055, -0.135), Vector3(0.09, 0.075, 0.045), EnemyGeo.T_DARK)
	EnemyGeo.box(g, Vector3(0.10, 1.065, -0.16), Vector3(0.022, 0.02, 0.008), HEAT_GLOW)
	EnemyGeo.box(g, Vector3(0.14, 1.05, -0.16), Vector3(0.022, 0.02, 0.008), EnemyGeo.GLOW_CYAN)
	# --- Reparatur-Rucksack: Plasmabehälter, Paneel, Schwenkarm, Warnleuchte ---------
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.13, 0.185), Vector3(0.0, 1.62, 0.20), 0.37, 0.21, 0.05, 0.36, 0.205, 0.05, EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(s, Vector3(0.0, 1.40, 0.313), Vector3(0.24, 0.22, 0.03), EnemyGeo.T_DARK)
	# Bedienpaneel mit Anzeigen
	for k in 3:
		EnemyGeo.box(g, Vector3(-0.07 + 0.06 * float(k), 1.455, 0.33), Vector3(0.032, 0.022, 0.012), HEAT_GLOW if k != 1 else EnemyGeo.GLOW_CYAN)
	for k in 3:
		EnemyGeo.box(s, Vector3(0.0, 1.35 + 0.04 * float(k), 0.33), Vector3(0.18, 0.018, 0.012), EnemyGeo.T_STEEL)
	# Zwei Plasmabehälter mit orangefarbenen Bändern und Stahldeckeln
	for side: float in [-1.0, 1.0]:
		var tx := 0.115 * side
		EnemyGeo.rod(s, Vector3(tx, 1.24, 0.345), Vector3(tx, 1.52, 0.345), 0.052, EnemyGeo.T_STEEL, 10)
		EnemyGeo.rod(s, Vector3(tx, 1.30, 0.345), Vector3(tx, 1.33, 0.345), 0.057, ACCENT, 10)
		EnemyGeo.rod(s, Vector3(tx, 1.42, 0.345), Vector3(tx, 1.45, 0.345), 0.057, ACCENT, 10)
		EnemyGeo.rod(s, Vector3(tx, 1.52, 0.345), Vector3(tx, 1.555, 0.345), 0.036, EnemyGeo.T_DARK, 8)
		EnemyGeo.box(g, Vector3(tx, 1.562, 0.345), Vector3(0.03, 0.012, 0.03), HEAT_GLOW)
		# Schlauch vom Behälter zum Brenner (über die rechte Schulter)
	EnemyGeo.rod(s, Vector3(0.115, 1.55, 0.345), Vector3(0.19, 1.62, 0.20), 0.022, EnemyGeo.T_DARK, 6)
	EnemyGeo.rod(s, Vector3(0.19, 1.62, 0.20), Vector3(0.275, 1.56, 0.04), 0.022, EnemyGeo.T_DARK, 6)
	EnemyGeo.rod(s, Vector3(0.275, 1.56, 0.04), Vector3(0.30, 1.46, -0.10), 0.022, EnemyGeo.T_DARK, 6)
	# Eingeklappter Schwenkarm mit Werkzeugkopf über der rechten Schulter
	EnemyGeo.box(s, Vector3(0.15, 1.635, 0.20), Vector3(0.075, 0.06, 0.075), EnemyGeo.T_DARK)
	EnemyGeo.rod(s, Vector3(0.15, 1.65, 0.20), Vector3(0.25, 1.87, 0.16), 0.028, EnemyGeo.T_STEEL, 8)
	EnemyGeo.ball(s, Vector3(0.25, 1.87, 0.16), 0.045, EnemyGeo.T_DARK, Vector3.ONE, 8, 5)
	EnemyGeo.rod(s, Vector3(0.25, 1.87, 0.16), Vector3(0.235, 1.925, -0.06), 0.024, EnemyGeo.T_STEEL, 8)
	EnemyGeo.box(s, Vector3(0.233, 1.935, -0.095), Vector3(0.06, 0.055, 0.085), EnemyGeo.T_GUNMETAL)
	EnemyGeo.box(g, Vector3(0.233, 1.912, -0.14), Vector3(0.028, 0.02, 0.012), HEAT_GLOW)
	# Warnleuchte und Antenne links
	EnemyGeo.rod(s, Vector3(-0.12, 1.62, 0.30), Vector3(-0.12, 1.69, 0.30), 0.028, EnemyGeo.T_DARK, 8)
	EnemyGeo.rod(g, Vector3(-0.12, 1.69, 0.30), Vector3(-0.12, 1.725, 0.30), 0.034, EnemyGeo.GLOW_AMBER, 8)
	EnemyGeo.rod(s, Vector3(-0.155, 1.60, 0.22), Vector3(-0.175, 1.90, 0.27), 0.009, EnemyGeo.T_DARK, 6)
	EnemyGeo.box(g, Vector3(-0.176, 1.912, 0.272), Vector3(0.024, 0.024, 0.024), EnemyGeo.GLOW_CYAN)
	EnemyGeo.snow_blob(s, Vector3(0.0, 1.625, 0.185), 0.075, Vector2(1.5, 1.0), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(s, Vector3(0.08, 1.62, 0.15), 0.05, Vector2(1.2, 1.0), EnemyGeo.SNOW_BRIGHT)
	# --- Schulterkappen mit Warnstreifen und Kapuzenkragen ----------------------------
	for side: float in [-1.0, 1.0]:
		EnemyGeo.loft(s, Vector3(0.215 * side, 1.475, 0.0), Vector3(0.335 * side, 1.425, 0.0), Vector2(0.135, 0.25), Vector2(0.11, 0.22), PARKA_LIGHT)
		EnemyGeo.box(s, Vector3(0.30 * side, 1.488, 0.0), Vector3(0.075, 0.024, 0.20), ACCENT)
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.415, 0.02), Vector3(0.0, 1.505, 0.03), 0.40, 0.31, 0.085, 0.34, 0.27, 0.075, CLOTH)
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.495, 0.035), Vector3(0.0, 1.545, 0.04), 0.34, 0.27, 0.075, 0.28, 0.225, 0.065, FUR)
	EnemyGeo.rod(s, Vector3(0, 1.42, 0), Vector3(0, 1.51, 0), 0.088, EnemyGeo.T_SUIT, 10)
	parts.append(EnemyGeo.part("Torso", "", Vector3.ZERO, s, g))


static func _build_head(parts: Array) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	# --- Kapuze / Kragen am Helm ------------------------------------------------------
	EnemyGeo.octa_loft(s, Vector3(0.0, 0.015, 0.035), Vector3(0.0, 0.15, 0.045), 0.29, 0.26, 0.08, 0.30, 0.265, 0.08, PARKA)
	EnemyGeo.loft(s, Vector3(-0.15, 0.105, 0.01), Vector3(0.15, 0.105, 0.01), Vector2(0.225, 0.05), Vector2(0.225, 0.05), FUR)
	# --- Helm mit Schutzrippe und Nackenschutz ---------------------------------------
	EnemyGeo.loft(s, Vector3(0, 0.12, 0.0), Vector3(0, 0.30, 0.005), Vector2(0.20, 0.21), Vector2(0.185, 0.195), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.loft(s, Vector3(0, 0.30, 0.005), Vector3(0, 0.365, 0.012), Vector2(0.185, 0.195), Vector2(0.115, 0.125), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.loft(s, Vector3(0, 0.365, 0.012), Vector3(0, 0.395, 0.014), Vector2(0.115, 0.125), Vector2(0.05, 0.06), EnemyGeo.T_ARMOR)
	EnemyGeo.box(s, Vector3(0, 0.375, 0.03), Vector3(0.055, 0.05, 0.21), ACCENT)
	EnemyGeo.loft(s, Vector3(0, 0.25, 0.12), Vector3(0, 0.11, 0.155), Vector2(0.29, 0.09), Vector2(0.26, 0.08), EnemyGeo.T_ARMOR_SHADE)
	# --- Schweißvisier (dunkles Schild mit Leuchtspalt) ------------------------------
	EnemyGeo.box_rot(s, Vector3(0, 0.29, -0.128), Vector3(0.31, 0.06, 0.07), EnemyGeo.T_ARMOR, Vector3(0.16, 0.0, 0.0))
	EnemyGeo.box(s, Vector3(0, 0.243, -0.142), Vector3(0.255, 0.075, 0.035), EnemyGeo.GLASS)
	EnemyGeo.box(g, Vector3(-0.015, 0.243, -0.162), Vector3(0.17, 0.02, 0.008), HEAT_GLOW)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.loft(s, Vector3(0.118 * side, 0.2, -0.045), Vector3(0.085 * side, 0.085, -0.115), Vector2(0.06, 0.155), Vector2(0.062, 0.095), EnemyGeo.T_ARMOR)
		# Ohrenschutz mit Warnband
		EnemyGeo.rod(s, Vector3(0.155 * side, 0.215, 0.0), Vector3(0.195 * side, 0.215, 0.0), 0.062, EnemyGeo.T_ARMOR_SHADE, 10)
		EnemyGeo.rod(s, Vector3(0.195 * side, 0.215, 0.0), Vector3(0.208 * side, 0.215, 0.0), 0.032, EnemyGeo.T_STEEL, 8)
	# Bügel der Ohrenschützer über den Helm
	EnemyGeo.loft(s, Vector3(-0.165, 0.285, 0.0), Vector3(-0.12, 0.375, 0.0), Vector2(0.04, 0.07), Vector2(0.04, 0.07), ACCENT)
	EnemyGeo.loft(s, Vector3(0.165, 0.285, 0.0), Vector3(0.12, 0.375, 0.0), Vector2(0.04, 0.07), Vector2(0.04, 0.07), ACCENT)
	# --- Stirnlampe (Gehäuse + Leuchtlinse) und Vergrößerungslinse -------------------
	EnemyGeo.box(s, Vector3(0.0, 0.335, -0.085), Vector3(0.095, 0.07, 0.075), EnemyGeo.T_DARK)
	EnemyGeo.box(g, Vector3(0.0, 0.335, -0.128), Vector3(0.07, 0.05, 0.016), HEAT_HOT)
	EnemyGeo.rod(s, Vector3(0.0, 0.335, -0.128), Vector3(0.0, 0.335, -0.142), 0.034, EnemyGeo.T_STEEL, 10)
	EnemyGeo.rod(s, Vector3(0.0, 0.335, -0.142), Vector3(0.0, 0.335, -0.148), 0.026, HEAT_HOT, 10)
	# Vergrößerungslinse vor dem rechten Auge (Stahlfassung + Glas)
	EnemyGeo.rod(s, Vector3(0.085, 0.24, -0.16), Vector3(0.085, 0.24, -0.195), 0.052, EnemyGeo.T_STEEL, 10)
	EnemyGeo.rod(s, Vector3(0.085, 0.24, -0.195), Vector3(0.085, 0.24, -0.203), 0.04, LENS, 10)
	EnemyGeo.box(g, Vector3(0.07, 0.252, -0.207), Vector3(0.022, 0.01, 0.006), Color(0.6, 0.86, 1.0))
	# --- Atemmaske mit Doppelfilter und Kinnplatte -----------------------------------
	EnemyGeo.loft(s, Vector3(0, 0.16, -0.142), Vector3(0, 0.108, -0.186), Vector2(0.17, 0.075), Vector2(0.125, 0.06), EnemyGeo.T_DARK)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(0.072 * side, 0.125, -0.155), Vector3(0.072 * side, 0.10, -0.182), 0.036, EnemyGeo.T_ARMOR_SHADE, 8)
		EnemyGeo.rod(s, Vector3(0.072 * side, 0.10, -0.182), Vector3(0.072 * side, 0.092, -0.192), 0.026, EnemyGeo.T_DARK, 8)
	EnemyGeo.loft(s, Vector3(0, 0.085, -0.085), Vector3(0, 0.05, -0.13), Vector2(0.19, 0.09), Vector2(0.14, 0.06), EnemyGeo.T_ARMOR)
	EnemyGeo.snow_blob(s, Vector3(0.03, 0.36, 0.06), 0.055, Vector2(1.3, 1.0), EnemyGeo.SNOW)
	parts.append(EnemyGeo.part("Head", "", Vector3(0.0, 1.49, 0.0), s, g))


static func _build_arm(parts: Array, node_name: String, pivot: Vector3, elbow: Vector3, hand: Vector3, side: float, with_torch: bool) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	EnemyGeo.ball(s, Vector3.ZERO, 0.082, PARKA, Vector3(1.0, 0.94, 1.0), 8, 5)
	EnemyGeo.loft(s, elbow * 0.08, elbow, Vector2(0.125, 0.135), Vector2(0.108, 0.115), PARKA)
	EnemyGeo.box(s, elbow * 0.55 + Vector3(side * 0.05, 0.0, 0.0), Vector3(0.03, 0.085, 0.095), PARKA_LIGHT)
	EnemyGeo.ball(s, elbow, 0.066, EnemyGeo.T_DARK, Vector3.ONE, 8, 5)
	EnemyGeo.ball(s, elbow + Vector3(side * 0.02, 0.0, 0.02), 0.056, ACCENT, Vector3(0.9, 0.9, 1.0), 8, 4)
	var fore := hand - elbow
	var wrist := elbow + fore * 0.82
	EnemyGeo.loft(s, elbow + fore * 0.07, wrist, Vector2(0.115, 0.12), Vector2(0.092, 0.098), PARKA_LIGHT)
	# Grober Lederhandschuh mit Stulpe
	EnemyGeo.loft(s, elbow + fore * 0.18, elbow + fore * 0.50, Vector2(0.12, 0.125), Vector2(0.112, 0.118), EnemyGeo.T_DARK)
	EnemyGeo.loft(s, elbow + fore * 0.70, wrist, Vector2(0.105, 0.112), Vector2(0.092, 0.098), EnemyGeo.T_ARMOR_SHADE if with_torch else CLOTH)
	EnemyGeo.loft(s, wrist, elbow + fore * 0.93, Vector2(0.09, 0.096), Vector2(0.084, 0.09), EnemyGeo.T_SUIT)
	var fdir := fore.normalized()
	EnemyGeo.loft(s, elbow + fore * 0.92, hand + fdir * 0.035, Vector2(0.098, 0.105), Vector2(0.09, 0.096), EnemyGeo.T_DARK)
	EnemyGeo.box_rot(s, hand + Vector3(0.0, 0.03, -0.02), Vector3(0.08, 0.038, 0.075), EnemyGeo.T_ARMOR_SHADE, Vector3(0.2, 0.0, 0.0))
	if with_torch:
		# Schweißbrenner: Griff im Handschuh, langer Brennerhals, Düse mit Glut
		var hx := hand.x
		var hy := hand.y
		var hz := hand.z
		EnemyGeo.box(s, Vector3(hx, hy - 0.035, hz - 0.02), Vector3(0.055, 0.12, 0.06), EnemyGeo.T_GUNMETAL)
		EnemyGeo.box(s, Vector3(hx, hy + 0.01, hz - 0.12), Vector3(0.062, 0.075, 0.24), EnemyGeo.T_STEEL)
		EnemyGeo.box(s, Vector3(hx, hy + 0.052, hz - 0.13), Vector3(0.04, 0.022, 0.18), ACCENT)
		EnemyGeo.box(s, Vector3(hx, hy - 0.045, hz - 0.13), Vector3(0.048, 0.03, 0.14), EnemyGeo.T_GUNMETAL)
		EnemyGeo.rod(s, Vector3(hx, hy + 0.005, hz - 0.23), Vector3(hx, hy + 0.005, hz - 0.42), 0.026, EnemyGeo.T_GUNMETAL, 8)
		EnemyGeo.rod(s, Vector3(hx, hy + 0.005, hz - 0.30), Vector3(hx, hy + 0.005, hz - 0.325), 0.036, EnemyGeo.T_STEEL, 8)
		EnemyGeo.rod(s, Vector3(hx, hy + 0.005, hz - 0.42), Vector3(hx, hy + 0.005, hz - 0.50), 0.03, EnemyGeo.T_ARMOR_SHADE, 8, 0.022)
		EnemyGeo.rod(g, Vector3(hx, hy + 0.005, hz - 0.50), Vector3(hx, hy + 0.005, hz - 0.535), 0.018, HEAT_GLOW, 8, 0.008)
		EnemyGeo.rod(g, Vector3(hx, hy + 0.005, hz - 0.535), Vector3(hx, hy + 0.005, hz - 0.55), 0.008, HEAT_HOT, 6, 0.002)
		# Gasleitung vom Griff zum Arm zurück
		EnemyGeo.rod(s, Vector3(hx, hy - 0.06, hz - 0.03), Vector3(elbow.x, elbow.y - 0.075, elbow.z - 0.02), 0.018, EnemyGeo.T_DARK, 6)
		EnemyGeo.rod(s, Vector3(elbow.x, elbow.y - 0.075, elbow.z - 0.02), Vector3(0.10, -0.05, 0.075), 0.018, EnemyGeo.T_DARK, 6)
	else:
		# Schraubenschlüssel in der linken Hand (Griff im Handschuh, Maul nach vorn)
		var lx := hand.x
		var ly := hand.y
		var lz := hand.z
		EnemyGeo.box(s, Vector3(lx, ly - 0.01, lz - 0.06), Vector3(0.032, 0.05, 0.34), EnemyGeo.T_STEEL)
		EnemyGeo.box(s, Vector3(lx, ly - 0.01, lz - 0.25), Vector3(0.10, 0.035, 0.075), EnemyGeo.T_STEEL)
		EnemyGeo.box(s, Vector3(lx, ly + 0.031, lz - 0.275), Vector3(0.045, 0.035, 0.075), EnemyGeo.T_STEEL)
		EnemyGeo.box(s, Vector3(lx, ly - 0.051, lz - 0.275), Vector3(0.045, 0.035, 0.075), EnemyGeo.T_STEEL)
	parts.append(EnemyGeo.part(node_name, "", pivot, s, g))


static func _build_leg(parts: Array, leg_name: String, knee_name: String, pivot: Vector3, side: float) -> void:
	var s := EnemyGeo.begin()
	EnemyGeo.ball(s, Vector3(0.0, -0.005, 0.0), 0.088, PARKA, Vector3(1.0, 0.92, 1.0), 8, 5)
	var knee := Vector3(0.0, -0.43, -0.025)
	EnemyGeo.loft(s, Vector3(0, -0.02, 0.0), knee, Vector2(0.16, 0.19), Vector2(0.135, 0.16), PARKA)
	# Wattierte Steppnähte + Werkzeugtasche am Oberschenkel
	EnemyGeo.box(s, Vector3(0.0, -0.16, 0.0), Vector3(0.166, 0.026, 0.196), PARKA_LIGHT)
	EnemyGeo.box(s, Vector3(0.0, -0.30, -0.01), Vector3(0.152, 0.026, 0.18), PARKA_LIGHT)
	EnemyGeo.loft(s, Vector3(0.078 * side, -0.13, -0.02), Vector3(0.085 * side, -0.32, -0.02), Vector2(0.05, 0.13), Vector2(0.055, 0.14), CLOTH)
	EnemyGeo.box(s, Vector3(0.085 * side, -0.135, -0.02), Vector3(0.058, 0.025, 0.145), EnemyGeo.T_DARK)
	EnemyGeo.box(s, Vector3(0.085 * side, -0.24, -0.02), Vector3(0.038, 0.05, 0.02), ACCENT)
	parts.append(EnemyGeo.part(leg_name, "", pivot, s))

	var k := EnemyGeo.begin()
	EnemyGeo.ball(k, Vector3(0.0, 0.0, 0.0), 0.062, EnemyGeo.T_DARK, Vector3.ONE, 8, 5)
	# Gepolsterter Knieschutz mit Warnstreifen
	EnemyGeo.loft(k, Vector3(0, 0.075, -0.072), Vector3(0, -0.065, -0.078), Vector2(0.15, 0.09), Vector2(0.135, 0.085), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(k, Vector3(0, 0.005, -0.122), Vector3(0.09, 0.035, 0.02), ACCENT)
	var ankle := Vector3(0.0, -0.38, 0.02)
	EnemyGeo.loft(k, Vector3(0, -0.02, 0.0), ankle, Vector2(0.145, 0.17), Vector2(0.12, 0.14), PARKA)
	EnemyGeo.octa_loft(k, Vector3(0, -0.10, 0.02), Vector3(0, -0.34, 0.02), 0.155, 0.18, 0.035, 0.135, 0.155, 0.03, CLOTH)
	EnemyGeo.loft(k, Vector3(0, -0.085, -0.072), Vector3(0, -0.32, -0.02), Vector2(0.10, 0.045), Vector2(0.088, 0.04), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(k, Vector3(0, -0.36, 0.02), Vector3(0.14, 0.05, 0.16), EnemyGeo.T_STEEL)
	for y: float in [-0.15, -0.26]:
		EnemyGeo.box(k, Vector3(0.0, y, 0.02), Vector3(0.158, 0.022, 0.185), EnemyGeo.T_DARK)
	EnemyGeo.box(k, Vector3(0.082 * side, -0.205, 0.02), Vector3(0.018, 0.055, 0.05), ACCENT)
	parts.append(EnemyGeo.part(knee_name, leg_name, Vector3(0.0, -0.43, -0.025), k))

	var f := EnemyGeo.begin()
	EnemyGeo.loft(f, Vector3(0, -0.385, -0.015), Vector3(0, -0.51, -0.045), Vector2(0.142, 0.17), Vector2(0.165, 0.30), EnemyGeo.T_DARK)
	EnemyGeo.loft(f, Vector3(0, -0.44, -0.13), Vector3(0, -0.485, -0.20), Vector2(0.15, 0.085), Vector2(0.145, 0.065), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(f, Vector3(0, -0.50, -0.045), Vector3(0.175, 0.032, 0.33), EnemyGeo.T_SUIT)
	EnemyGeo.box(f, Vector3(0, -0.45, 0.07), Vector3(0.13, 0.075, 0.04), EnemyGeo.T_STEEL)
	EnemyGeo.box(f, Vector3(0, -0.472, -0.045), Vector3(0.18, 0.022, 0.335), EnemyGeo.T_STEEL)
	EnemyGeo.snow_blob(f, Vector3(-0.045 * side, -0.475, -0.16), 0.045, Vector2(1.2, 1.0), EnemyGeo.SNOW)
	var foot_pivot := Vector3(0.0, -0.38, 0.0)
	parts.append(EnemyGeo.part_shifted("Foot" + leg_name.substr(3), knee_name, foot_pivot, f, -foot_pivot))
