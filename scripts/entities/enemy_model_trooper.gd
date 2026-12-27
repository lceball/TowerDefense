class_name EnemyModelTrooper
extends RefCounted
## Sturmtruppler-Modell (ca. 1,87 m) im Low-Poly-Stil: facettierter Helm mit Braue,
## Visor, Wangenplatten, Atemmaske und Ohrenkapseln, geschichteter Plattenpanzer über
## dunklem Anzug, Gürtel mit Taschen und Thermaldetonatoren, Rückpack mit Atemventilen,
## Schläuchen und Antenne, E-11-Blaster im Anschlag. Variante 1 trägt das orange
## Kommando-Schulterstück und Helm-Markierungen.
## Bewegliche Teile: Torso, Head, ArmL, ArmR, LegL/KneeL, LegR/KneeR.


static func build(variant: int) -> Dictionary:
	var parts: Array = []
	_build_torso(parts, variant)
	_build_head(parts, variant)
	_build_arm(parts, "ArmL", Vector3(-0.275, 1.425, 0.0), Vector3(0.145, -0.235, -0.14), Vector3(0.305, -0.33, -0.30), -1.0)
	_build_arm(parts, "ArmR", Vector3(0.275, 1.425, 0.0), Vector3(0.065, -0.225, -0.10), Vector3(-0.18, -0.355, -0.075), 1.0)
	_build_leg(parts, "LegL", "KneeL", Vector3(-0.135, 0.95, 0.0), -1.0)
	_build_leg(parts, "LegR", "KneeR", Vector3(0.135, 0.95, 0.0), 1.0)
	# Arktik-Ausrüstung der Hoth-Fraktion (Kapuze, Kältekragen, Heizofen, Schneebrille, Schneeschuhe).
	EnemyModelHothKit.apply_trooper(parts, variant)
	return {"parts": parts, "height": 1.87, "radius": 0.42, "bar_y": 2.08, "bar_scale": 0.82}


static func _build_torso(parts: Array, variant: int) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	# --- Becken, Gürtel und Taschen ---------------------------------------------
	EnemyGeo.loft(s, Vector3(0, 0.94, 0.0), Vector3(0, 1.10, 0.0), Vector2(0.31, 0.21), Vector2(0.35, 0.245), EnemyGeo.T_SUIT)
	# Schrittplatte (nach unten verjüngtes Panzerstück)
	EnemyGeo.loft(s, Vector3(0, 1.075, -0.105), Vector3(0, 0.945, -0.09), Vector2(0.17, 0.065), Vector2(0.075, 0.05), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.loft(s, Vector3(0, 1.045, -0.132), Vector3(0, 0.978, -0.122), Vector2(0.12, 0.03), Vector2(0.06, 0.028), EnemyGeo.T_ARMOR_LIGHT)
	# Gürtel mit Schnalle
	EnemyGeo.box(s, Vector3(0, 1.085, 0.0), Vector3(0.385, 0.06, 0.28), EnemyGeo.T_DARK)
	EnemyGeo.box(s, Vector3(0, 1.085, -0.145), Vector3(0.085, 0.055, 0.028), EnemyGeo.T_STEEL)
	EnemyGeo.box(s, Vector3(0, 1.085, -0.162), Vector3(0.05, 0.032, 0.012), EnemyGeo.T_ARMOR_LIGHT)
	for side: float in [-1.0, 1.0]:
		# Seitliche Munitionstaschen (leicht konisch) mit Deckel und Niete
		EnemyGeo.loft(s, Vector3(0.19 * side, 1.115, -0.045), Vector3(0.196 * side, 1.015, -0.05), Vector2(0.055, 0.105), Vector2(0.062, 0.115), EnemyGeo.T_ARMOR)
		EnemyGeo.box(s, Vector3(0.19 * side, 1.114, -0.045), Vector3(0.066, 0.026, 0.112), EnemyGeo.T_DARK)
		EnemyGeo.box(s, Vector3(0.224 * side, 1.07, -0.045), Vector3(0.012, 0.05, 0.045), EnemyGeo.T_STEEL)
		EnemyGeo.bolt(s, Vector3(0.19 * side, 1.062, -0.101), EnemyGeo.T_STEEL, 0.018)
		# Rückentaschen
		EnemyGeo.loft(s, Vector3(0.095 * side, 1.115, 0.14), Vector3(0.098 * side, 1.02, 0.145), Vector2(0.095, 0.045), Vector2(0.10, 0.05), EnemyGeo.T_ARMOR_SHADE)
		EnemyGeo.box(s, Vector3(0.095 * side, 1.114, 0.142), Vector3(0.102, 0.024, 0.055), EnemyGeo.T_DARK)
		# Thermaldetonatoren hinten am Gürtel
		EnemyGeo.rod(s, Vector3(0.028 * side, 1.05, 0.16), Vector3(0.028 * side, 1.135, 0.16), 0.024, EnemyGeo.T_STEEL, 8)
		EnemyGeo.rod(s, Vector3(0.028 * side, 1.10, 0.16), Vector3(0.028 * side, 1.108, 0.16), 0.027, EnemyGeo.T_DARK, 8)
		EnemyGeo.box(s, Vector3(0.028 * side, 1.142, 0.16), Vector3(0.036, 0.014, 0.036), EnemyGeo.T_DARK)
	# --- Bauch mit Panzerlame -----------------------------------------------------------------
	EnemyGeo.box(s, Vector3(0, 1.16, 0.0), Vector3(0.33, 0.17, 0.215), EnemyGeo.T_SUIT)
	EnemyGeo.loft(s, Vector3(0, 1.225, -0.105), Vector3(0, 1.10, -0.115), Vector2(0.30, 0.05), Vector2(0.275, 0.05), EnemyGeo.T_ARMOR)
	EnemyGeo.box(s, Vector3(0, 1.236, -0.128), Vector3(0.30, 0.026, 0.03), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(s, Vector3(0, 1.098, -0.138), Vector3(0.285, 0.026, 0.03), EnemyGeo.T_ARMOR_SHADE)
	for k in 2:
		EnemyGeo.box(s, Vector3(0, 1.14 + 0.04 * float(k), -0.134), Vector3(0.235, 0.02, 0.032), EnemyGeo.T_DARK)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.loft(s, Vector3(0.15 * side, 1.225, -0.02), Vector3(0.158 * side, 1.10, -0.02), Vector2(0.045, 0.175), Vector2(0.04, 0.16), EnemyGeo.T_ARMOR_SHADE)
	# --- Brustkorb mit geschichtetem Brustpanzer ---------------------------------
	EnemyGeo.loft(s, Vector3(0, 1.24, 0.0), Vector3(0, 1.50, 0.0), Vector2(0.35, 0.215), Vector2(0.41, 0.235), EnemyGeo.T_SUIT)
	EnemyGeo.loft(s, Vector3(0, 1.255, -0.10), Vector3(0, 1.49, -0.095), Vector2(0.36, 0.075), Vector2(0.445, 0.085), EnemyGeo.T_ARMOR)
	for side: float in [-1.0, 1.0]:
		# Brustplatten links/rechts, leicht überlappend
		EnemyGeo.loft(s, Vector3(0.105 * side, 1.315, -0.155), Vector3(0.115 * side, 1.455, -0.152), Vector2(0.18, 0.05), Vector2(0.20, 0.05), EnemyGeo.T_ARMOR_LIGHT)
		# dunkler Achselspalt
		EnemyGeo.loft(s, Vector3(0.205 * side, 1.40, 0.0), Vector3(0.215 * side, 1.40, 0.0), Vector2(0.055, 0.21), Vector2(0.05, 0.20), EnemyGeo.T_SUIT)
	# Halsausschnitt und Kragen
	EnemyGeo.box(s, Vector3(0, 1.49, 0.0), Vector3(0.37, 0.055, 0.22), EnemyGeo.T_ARMOR)
	EnemyGeo.loft(s, Vector3(0, 1.515, 0.085), Vector3(0, 1.46, 0.112), Vector2(0.30, 0.03), Vector2(0.24, 0.03), EnemyGeo.T_ARMOR_SHADE)
	# Steuergerät auf der Brust mit Leuchtdioden
	EnemyGeo.box_rot(s, Vector3(0.105, 1.335, -0.18), Vector3(0.115, 0.078, 0.035), EnemyGeo.T_DARK, Vector3(0.04, 0.0, 0.0))
	EnemyGeo.box(s, Vector3(0.105, 1.375, -0.172), Vector3(0.10, 0.012, 0.03), EnemyGeo.T_STEEL)
	EnemyGeo.box(g, Vector3(0.068, 1.35, -0.20), Vector3(0.026, 0.016, 0.008), EnemyGeo.GLOW_CYAN)
	EnemyGeo.box(g, Vector3(0.105, 1.35, -0.20), Vector3(0.022, 0.016, 0.008), EnemyGeo.GLOW_AMBER)
	EnemyGeo.box(g, Vector3(0.134, 1.322, -0.20), Vector3(0.02, 0.014, 0.008), EnemyGeo.GLOW_RED)
	# Halsdichtung
	EnemyGeo.rod(s, Vector3(0, 1.47, 0), Vector3(0, 1.535, 0), 0.088, EnemyGeo.T_SUIT, 10)
	# --- Rückenplatte und Rückpack -------------------------------------------------
	EnemyGeo.loft(s, Vector3(0, 1.26, 0.10), Vector3(0, 1.485, 0.105), Vector2(0.37, 0.055), Vector2(0.42, 0.06), EnemyGeo.T_ARMOR)
	EnemyGeo.box(s, Vector3(0, 1.32, 0.137), Vector3(0.24, 0.03, 0.02), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.octa_loft(s, Vector3(0, 1.165, 0.185), Vector3(0, 1.50, 0.19), 0.26, 0.11, 0.03, 0.30, 0.135, 0.04, EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(s, Vector3(0, 1.508, 0.19), Vector3(0.25, 0.03, 0.10), EnemyGeo.T_ARMOR)
	EnemyGeo.box(s, Vector3(0, 1.2, 0.195), Vector3(0.23, 0.045, 0.095), EnemyGeo.T_DARK)
	EnemyGeo.box(s, Vector3(0, 1.35, 0.264), Vector3(0.17, 0.13, 0.018), EnemyGeo.T_DARK)
	for k in 3:
		EnemyGeo.box(s, Vector3(0, 1.31 + 0.036 * float(k), 0.276), Vector3(0.13, 0.018, 0.012), EnemyGeo.T_ARMOR_SHADE)
	for side: float in [-1.0, 1.0]:
		# Atemventile oben mit Ringen und Kappen
		EnemyGeo.rod(s, Vector3(0.085 * side, 1.50, 0.225), Vector3(0.085 * side, 1.565, 0.225), 0.032, EnemyGeo.T_STEEL, 8)
		EnemyGeo.rod(s, Vector3(0.085 * side, 1.54, 0.225), Vector3(0.085 * side, 1.548, 0.225), 0.038, EnemyGeo.T_DARK, 8)
		EnemyGeo.box(s, Vector3(0.085 * side, 1.578, 0.225), Vector3(0.058, 0.016, 0.058), EnemyGeo.T_DARK)
		# Atemschlauch vom Pack zum Helm
		EnemyGeo.rod(s, Vector3(0.13 * side, 1.44, 0.225), Vector3(0.158 * side, 1.52, 0.165), 0.02, EnemyGeo.T_DARK, 8)
		EnemyGeo.rod(s, Vector3(0.158 * side, 1.52, 0.165), Vector3(0.115 * side, 1.575, 0.075), 0.02, EnemyGeo.T_DARK, 8)
	EnemyGeo.rod(s, Vector3(0.125, 1.52, 0.235), Vector3(0.125, 1.86, 0.255), 0.009, EnemyGeo.T_DARK, 6)
	EnemyGeo.box(s, Vector3(0.125, 1.525, 0.235), Vector3(0.05, 0.04, 0.045), EnemyGeo.T_DARK)
	EnemyGeo.rod(s, Vector3(0.125, 1.855, 0.254), Vector3(0.125, 1.868, 0.255), 0.018, EnemyGeo.T_DARK, 6)
	EnemyGeo.box(g, Vector3(0.125, 1.888, 0.256), Vector3(0.03, 0.03, 0.03), EnemyGeo.GLOW_RED)
	# --- Schulterstücke ----------------------------------------------------------------
	for side: float in [-1.0, 1.0]:
		if side < 0.0 and variant == 1:
			continue
		EnemyGeo.loft(s, Vector3(0.225 * side, 1.50, 0.0), Vector3(0.35 * side, 1.445, 0.0), Vector2(0.13, 0.25), Vector2(0.105, 0.215), EnemyGeo.T_ARMOR)
		EnemyGeo.box(s, Vector3(0.285 * side, 1.492, 0.0), Vector3(0.07, 0.022, 0.20), EnemyGeo.T_ARMOR_LIGHT)
		EnemyGeo.box(s, Vector3(0.352 * side, 1.44, 0.0), Vector3(0.016, 0.06, 0.20), EnemyGeo.T_ARMOR_SHADE)
	if variant == 1:
		# Oranges Kommando-Schulterstück (zweilagig) mit hellem Rand
		EnemyGeo.loft(s, Vector3(-0.225, 1.505, 0.0), Vector3(-0.365, 1.44, 0.0), Vector2(0.14, 0.275), Vector2(0.115, 0.245), EnemyGeo.T_PAULDRON)
		EnemyGeo.loft(s, Vector3(-0.262, 1.442, 0.0), Vector3(-0.375, 1.395, 0.0), Vector2(0.13, 0.25), Vector2(0.11, 0.23), EnemyGeo.T_PAULDRON.darkened(0.22))
		EnemyGeo.box_rot(s, Vector3(-0.30, 1.522, 0.0), Vector3(0.095, 0.022, 0.22), EnemyGeo.T_PAULDRON.lightened(0.14), Vector3(0.0, 0.0, 0.24))
		EnemyGeo.box(s, Vector3(-0.368, 1.436, 0.0), Vector3(0.016, 0.055, 0.215), EnemyGeo.T_ARMOR_LIGHT)
	if variant == 1:
		# Kommandant: dunkler Kama-Rock mit orangefarbenem Saum, Bruststreifen und Zusatzmagazine
		EnemyGeo.loft(s, Vector3(0, 1.0, 0.125), Vector3(0, 0.60, 0.15), Vector2(0.27, 0.035), Vector2(0.31, 0.032), EnemyGeo.T_SUIT)
		EnemyGeo.box_rot(s, Vector3(0, 0.607, 0.153), Vector3(0.53, 0.032, 0.03), EnemyGeo.T_PAULDRON, Vector3(-0.06, 0.0, 0.0))
		for side_k: float in [-1.0, 1.0]:
			EnemyGeo.loft(s, Vector3(0.185 * side_k, 1.0, 0.02), Vector3(0.215 * side_k, 0.68, 0.03), Vector2(0.04, 0.19), Vector2(0.045, 0.21), EnemyGeo.T_SUIT)
			EnemyGeo.box_rot(s, Vector3(0.218 * side_k, 0.682, 0.03), Vector3(0.036, 0.032, 0.36), EnemyGeo.T_PAULDRON, Vector3(0.04, 0.0, -side_k * 0.05))
			EnemyGeo.box(s, Vector3(0.082 * side_k, 1.378, -0.190), Vector3(0.036, 0.12, 0.018), EnemyGeo.T_PAULDRON)
			EnemyGeo.box(s, Vector3(0.082 * side_k, 1.378, -0.196), Vector3(0.018, 0.10, 0.01), EnemyGeo.T_PAULDRON.lightened(0.18))
			EnemyGeo.loft(s, Vector3(0.23 * side_k, 1.15, -0.07), Vector3(0.24 * side_k, 1.02, -0.075), Vector2(0.032, 0.05), Vector2(0.036, 0.052), EnemyGeo.T_DARK)
			EnemyGeo.box(s, Vector3(0.235 * side_k, 1.158, -0.072), Vector3(0.048, 0.022, 0.058), EnemyGeo.T_STEEL)
	# --- E-11-Blastergewehr (rechte Hand am Griff, linke unter dem Gehäuse) --------
	var bx := 0.085
	EnemyGeo.box(s, Vector3(bx, 1.125, -0.31), Vector3(0.05, 0.068, 0.36), EnemyGeo.T_GUNMETAL)
	EnemyGeo.box(s, Vector3(bx, 1.163, -0.33), Vector3(0.036, 0.018, 0.28), EnemyGeo.T_STEEL)
	# ausklappbare Schulterstütze aus zwei Streben und Kappe
	EnemyGeo.rod(s, Vector3(bx, 1.15, -0.125), Vector3(bx, 1.16, 0.075), 0.012, EnemyGeo.T_STEEL, 6)
	EnemyGeo.rod(s, Vector3(bx, 1.10, -0.125), Vector3(bx, 1.09, 0.075), 0.012, EnemyGeo.T_STEEL, 6)
	EnemyGeo.box(s, Vector3(bx, 1.125, 0.085), Vector3(0.045, 0.105, 0.025), EnemyGeo.T_GUNMETAL)
	# Griff, Abzug und Magazin
	EnemyGeo.box_rot(s, Vector3(bx, 1.064, -0.085), Vector3(0.04, 0.105, 0.05), EnemyGeo.T_GUNMETAL, Vector3(0.25, 0.0, 0.0))
	EnemyGeo.box(s, Vector3(bx, 1.085, -0.135), Vector3(0.02, 0.045, 0.05), EnemyGeo.T_DARK)
	EnemyGeo.box_rot(s, Vector3(bx, 1.042, -0.365), Vector3(0.032, 0.115, 0.055), EnemyGeo.T_DARK, Vector3(-0.30, 0.0, 0.0))
	# Zielfernrohr mit Linsen und Halterungen
	EnemyGeo.rod(s, Vector3(bx, 1.188, -0.31), Vector3(bx, 1.188, -0.16), 0.021, EnemyGeo.T_STEEL, 8)
	EnemyGeo.rod(s, Vector3(bx, 1.188, -0.31), Vector3(bx, 1.188, -0.298), 0.028, EnemyGeo.T_GUNMETAL, 8)
	EnemyGeo.rod(s, Vector3(bx, 1.188, -0.17), Vector3(bx, 1.188, -0.16), 0.026, EnemyGeo.T_GUNMETAL, 8)
	EnemyGeo.box(s, Vector3(bx, 1.168, -0.27), Vector3(0.04, 0.03, 0.03), EnemyGeo.T_DARK)
	EnemyGeo.box(s, Vector3(bx, 1.168, -0.205), Vector3(0.04, 0.03, 0.03), EnemyGeo.T_DARK)
	EnemyGeo.box(g, Vector3(bx, 1.188, -0.312), Vector3(0.02, 0.02, 0.01), EnemyGeo.GLOW_RED)
	# Lauf mit Kühlrippen, Mündungstrichter und Bohrung
	EnemyGeo.box(s, Vector3(bx, 1.125, -0.475), Vector3(0.045, 0.055, 0.09), EnemyGeo.T_GUNMETAL)
	EnemyGeo.rod(s, Vector3(bx, 1.125, -0.485), Vector3(bx, 1.125, -0.70), 0.021, EnemyGeo.T_STEEL, 8)
	for k in 3:
		EnemyGeo.rod(s, Vector3(bx, 1.125, -0.545 - 0.042 * float(k)), Vector3(bx, 1.125, -0.563 - 0.042 * float(k)), 0.032, EnemyGeo.T_GUNMETAL, 8)
	EnemyGeo.rod(s, Vector3(bx, 1.125, -0.70), Vector3(bx, 1.125, -0.782), 0.022, EnemyGeo.T_STEEL, 8, 0.036)
	EnemyGeo.rod(s, Vector3(bx, 1.125, -0.782), Vector3(bx, 1.125, -0.796), 0.036, EnemyGeo.T_GUNMETAL, 8)
	EnemyGeo.box(s, Vector3(bx, 1.125, -0.798), Vector3(0.038, 0.038, 0.008), EnemyGeo.GLASS)
	# Vorderschaft
	EnemyGeo.rod(s, Vector3(bx, 1.088, -0.47), Vector3(bx, 1.088, -0.58), 0.018, EnemyGeo.T_GUNMETAL, 8)
	parts.append(EnemyGeo.part("Torso", "", Vector3.ZERO, s, g))


static func _build_head(parts: Array, variant: int) -> void:
	var s := EnemyGeo.begin()
	# Halsdichtung mit Ring
	EnemyGeo.rod(s, Vector3(0, -0.01, 0), Vector3(0, 0.07, 0), 0.070, EnemyGeo.T_SUIT, 10)
	EnemyGeo.rod(s, Vector3(0, 0.022, 0), Vector3(0, 0.046, 0), 0.082, EnemyGeo.T_DARK, 10)
	# --- Helmkalotte: facettierte Schale in drei Stufen (eckig statt kugelig) -----
	EnemyGeo.loft(s, Vector3(0, 0.195, 0.0), Vector3(0, 0.30, 0.005), Vector2(0.158, 0.168), Vector2(0.142, 0.158), EnemyGeo.T_ARMOR)
	EnemyGeo.loft(s, Vector3(0, 0.30, 0.005), Vector3(0, 0.355, 0.01), Vector2(0.142, 0.158), Vector2(0.098, 0.118), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.loft(s, Vector3(0, 0.355, 0.01), Vector3(0, 0.382, 0.012), Vector2(0.098, 0.118), Vector2(0.04, 0.055), EnemyGeo.T_ARMOR)
	# Nackenschale und Nackenschutz
	EnemyGeo.loft(s, Vector3(0, 0.24, 0.105), Vector3(0, 0.115, 0.132), Vector2(0.232, 0.085), Vector2(0.208, 0.078), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(s, Vector3(0, 0.115, 0.138), Vector3(0.235, 0.034, 0.03), EnemyGeo.T_ARMOR)
	# Scheitelkamm
	EnemyGeo.loft(s, Vector3(0, 0.378, 0.095), Vector3(0, 0.386, -0.055), Vector2(0.036, 0.028), Vector2(0.052, 0.028), EnemyGeo.T_ARMOR_LIGHT)
	# --- Braue (markant vorgezogen) und dunkler Visorkasten mit Finsterblick -----
	EnemyGeo.box_rot(s, Vector3(0, 0.272, -0.132), Vector3(0.305, 0.05, 0.075), EnemyGeo.T_ARMOR_LIGHT, Vector3(0.18, 0.0, 0.0))
	EnemyGeo.box(s, Vector3(0, 0.236, -0.150), Vector3(0.262, 0.052, 0.034), EnemyGeo.GLASS)
	for side: float in [-1.0, 1.0]:
		# Schräge Augenöffnungen (außen höher, zur Mitte fallend) + Wangenwinkel
		EnemyGeo.box_rot(s, Vector3(0.068 * side, 0.215, -0.154), Vector3(0.135, 0.034, 0.034), EnemyGeo.GLASS, Vector3(0.0, 0.0, 0.24 * side))
		EnemyGeo.box_rot(s, Vector3(0.126 * side, 0.246, -0.118), Vector3(0.05, 0.075, 0.07), EnemyGeo.T_ARMOR_SHADE, Vector3(0.0, -0.45 * side, 0.0))
		# Dezente Lichtreflexe in den Augen und Brauenkanten
		EnemyGeo.box(s, Vector3(0.082 * side, 0.232, -0.170), Vector3(0.03, 0.012, 0.008), EnemyGeo.T_STEEL)
		EnemyGeo.box_rot(s, Vector3(0.050 * side, 0.268, -0.156), Vector3(0.105, 0.024, 0.04), EnemyGeo.T_ARMOR_LIGHT, Vector3(0.0, 0.0, 0.12 * side))
	# Wangenplatten mit Facetten, Lüftungsschlitzen und Tränenlinien
	for side: float in [-1.0, 1.0]:
		EnemyGeo.loft(s, Vector3(0.104 * side, 0.19, -0.035), Vector3(0.066 * side, 0.085, -0.112), Vector2(0.052, 0.15), Vector2(0.058, 0.095), EnemyGeo.T_ARMOR)
		EnemyGeo.loft(s, Vector3(0.116 * side, 0.172, -0.092), Vector3(0.094 * side, 0.104, -0.134), Vector2(0.046, 0.085), Vector2(0.038, 0.058), EnemyGeo.T_ARMOR_LIGHT)
		for k in 2:
			EnemyGeo.box_rot(s, Vector3(0.116 * side, 0.146 - 0.026 * float(k), -0.118), Vector3(0.03, 0.011, 0.05), EnemyGeo.T_DARK, Vector3(0.0, 0.42 * side, 0.0))
		EnemyGeo.box_rot(s, Vector3(0.090 * side, 0.158, -0.132), Vector3(0.016, 0.048, 0.03), EnemyGeo.T_DARK, Vector3(0.0, 0.40 * side, 0.0))
		# Flache Ohrenkapseln mit Stahlkern
		EnemyGeo.rod(s, Vector3(0.148 * side, 0.215, -0.005), Vector3(0.172 * side, 0.215, -0.005), 0.048, EnemyGeo.T_ARMOR_SHADE, 10)
		EnemyGeo.rod(s, Vector3(0.172 * side, 0.215, -0.005), Vector3(0.184 * side, 0.215, -0.005), 0.026, EnemyGeo.T_STEEL, 8)
		EnemyGeo.rod(s, Vector3(0.184 * side, 0.215, -0.005), Vector3(0.190 * side, 0.215, -0.005), 0.013, EnemyGeo.T_DARK, 6)
		if variant == 1:
			# Kommandant: orangefarbene Schläfenbalken und Helmringe
			EnemyGeo.box_rot(s, Vector3(0.138 * side, 0.30, -0.01), Vector3(0.028, 0.024, 0.115), EnemyGeo.T_PAULDRON, Vector3(0.0, 0.0, -0.55 * side))
			EnemyGeo.box(s, Vector3(0.172 * side, 0.255, 0.0), Vector3(0.022, 0.058, 0.066), EnemyGeo.T_PAULDRON)
	# Atemmaske mit Mundgitter, runden Filtern und Kinnplatte
	EnemyGeo.loft(s, Vector3(0, 0.158, -0.140), Vector3(0, 0.118, -0.186), Vector2(0.150, 0.072), Vector2(0.112, 0.058), EnemyGeo.T_DARK)
	for k in 4:
		EnemyGeo.box(s, Vector3(-0.027 + 0.018 * float(k), 0.136, -0.196), Vector3(0.010, 0.044, 0.014), EnemyGeo.T_STEEL)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(0.068 * side, 0.122, -0.150), Vector3(0.068 * side, 0.102, -0.172), 0.030, EnemyGeo.T_ARMOR_SHADE, 8)
		EnemyGeo.rod(s, Vector3(0.068 * side, 0.105, -0.168), Vector3(0.068 * side, 0.098, -0.178), 0.021, EnemyGeo.T_DARK, 8)
	EnemyGeo.loft(s, Vector3(0, 0.092, -0.09), Vector3(0, 0.066, -0.128), Vector2(0.172, 0.085), Vector2(0.128, 0.058), EnemyGeo.T_ARMOR)
	EnemyGeo.box(s, Vector3(0, 0.076, -0.128), Vector3(0.098, 0.022, 0.04), EnemyGeo.T_ARMOR_SHADE)
	# Schnee auf dem Helm
	EnemyGeo.snow_blob(s, Vector3(0.035, 0.362, 0.045), 0.05, Vector2(1.25, 1.0), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(s, Vector3(-0.07, 0.345, 0.075), 0.036, Vector2(1.1, 1.0), EnemyGeo.SNOW_BRIGHT)
	# Kommandant: Rangefinder-Ausleger rechts am Helm mit Leuchtlinse
	if variant == 1:
		EnemyGeo.box_rot(s, Vector3(0.172, 0.285, -0.03), Vector3(0.036, 0.09, 0.05), EnemyGeo.T_DARK, Vector3(0.0, 0.0, 0.20))
		EnemyGeo.box(s, Vector3(0.186, 0.335, -0.055), Vector3(0.042, 0.036, 0.095), EnemyGeo.T_GUNMETAL)
		EnemyGeo.box(s, Vector3(0.186, 0.335, -0.106), Vector3(0.03, 0.026, 0.012), EnemyGeo.GLOW_AMBER)
	parts.append(EnemyGeo.part("Head", "", Vector3(0.0, 1.50, 0.0), s))
static func _build_arm(parts: Array, node_name: String, pivot: Vector3, elbow: Vector3, hand: Vector3, side: float) -> void:
	var s := EnemyGeo.begin()
	# Schulterkugel (facettiert) und Oberarm mit Panzerhülse
	EnemyGeo.ball(s, Vector3.ZERO, 0.08, EnemyGeo.T_SUIT, Vector3(1.0, 0.94, 1.0), 8, 5)
	EnemyGeo.loft(s, elbow * 0.07, elbow, Vector2(0.115, 0.12), Vector2(0.098, 0.105), EnemyGeo.T_ARMOR)
	# dunkler Anzugstreifen am Oberarm
	EnemyGeo.loft(s, elbow * 0.62, elbow * 0.86, Vector2(0.102, 0.11), Vector2(0.092, 0.10), EnemyGeo.T_SUIT)
	# Oberarm-Außenplatte
	var off_up := Vector3(side * 0.045, 0.0, 0.0)
	EnemyGeo.loft(s, elbow * 0.24 + off_up, elbow * 0.70 + off_up, Vector2(0.045, 0.09), Vector2(0.035, 0.085), EnemyGeo.T_ARMOR_LIGHT)
	# Ellenbogen mit Schutzplatte
	EnemyGeo.ball(s, elbow, 0.06, EnemyGeo.T_DARK, Vector3.ONE, 8, 5)
	EnemyGeo.ball(s, elbow + Vector3(side * 0.02, 0.0, 0.025), 0.05, EnemyGeo.T_ARMOR_SHADE, Vector3(0.9, 0.9, 1.0), 8, 4)
	# Unterarm mit Panzerhülse, Außenplatte und dunklem Handgelenk
	var fore := hand - elbow
	var wrist := elbow + fore * 0.86
	EnemyGeo.loft(s, elbow + fore * 0.06, wrist, Vector2(0.105, 0.11), Vector2(0.082, 0.088), EnemyGeo.T_ARMOR)
	EnemyGeo.loft(s, elbow + fore * 0.20 + Vector3(side * 0.03, 0.02, 0.0), elbow + fore * 0.70 + Vector3(side * 0.03, 0.02, 0.0), Vector2(0.045, 0.075), Vector2(0.038, 0.07), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.loft(s, wrist, elbow + fore * 0.94, Vector2(0.078, 0.082), Vector2(0.072, 0.076), EnemyGeo.T_SUIT)
	# Handschuh (Faust) mit Daumen und Knöchelplatte
	var fdir := fore.normalized()
	EnemyGeo.loft(s, elbow + fore * 0.93, hand + fdir * 0.035, Vector2(0.082, 0.088), Vector2(0.075, 0.082), EnemyGeo.T_DARK)
	EnemyGeo.box_rot(s, hand + Vector3(0.0, 0.026, -0.02), Vector3(0.07, 0.035, 0.07), EnemyGeo.T_ARMOR_SHADE, Vector3(0.2, 0.0, 0.0))
	EnemyGeo.box_rot(s, hand + Vector3(-side * 0.042, 0.012, -0.028), Vector3(0.03, 0.055, 0.035), EnemyGeo.T_DARK, Vector3(0.4, 0.0, 0.0))
	parts.append(EnemyGeo.part(node_name, "", pivot, s))


static func _build_leg(parts: Array, leg_name: String, knee_name: String, pivot: Vector3, side: float) -> void:
	var s := EnemyGeo.begin()
	# Hüftkugel und Oberschenkel (facettiert) mit Außen-, Front- und Innenplatte
	EnemyGeo.ball(s, Vector3(0.0, -0.005, 0.0), 0.085, EnemyGeo.T_SUIT, Vector3(1.0, 0.92, 1.0), 8, 5)
	var knee := Vector3(0.0, -0.42, -0.025)
	EnemyGeo.loft(s, Vector3(0, -0.02, 0.0), knee, Vector2(0.155, 0.185), Vector2(0.125, 0.15), EnemyGeo.T_ARMOR)
	EnemyGeo.loft(s, Vector3(0.052 * side, -0.07, 0.01), Vector3(0.05 * side, -0.34, -0.012), Vector2(0.05, 0.13), Vector2(0.042, 0.11), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.loft(s, Vector3(0.0, -0.075, -0.10), Vector3(0.0, -0.33, -0.082), Vector2(0.115, 0.045), Vector2(0.105, 0.04), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.loft(s, Vector3(-0.048 * side, -0.06, 0.0), Vector3(-0.045 * side, -0.34, -0.01), Vector2(0.04, 0.14), Vector2(0.035, 0.12), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.loft(s, Vector3(0, -0.03, 0.0), Vector3(0, -0.10, -0.004), Vector2(0.165, 0.195), Vector2(0.15, 0.18), EnemyGeo.T_SUIT)
	parts.append(EnemyGeo.part(leg_name, "", pivot, s))

	var k := EnemyGeo.begin()
	# Kniegelenk, Kniescheibe und Knieschutz
	EnemyGeo.ball(k, Vector3(0.0, 0.0, 0.0), 0.062, EnemyGeo.T_DARK, Vector3.ONE, 8, 5)
	EnemyGeo.loft(k, Vector3(0, 0.075, -0.07), Vector3(0, -0.06, -0.075), Vector2(0.14, 0.085), Vector2(0.125, 0.08), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.loft(k, Vector3(0, 0.045, -0.118), Vector3(0, -0.045, -0.118), Vector2(0.10, 0.035), Vector2(0.09, 0.035), EnemyGeo.T_ARMOR_LIGHT)
	# Schienbein mit Frontschiene und Wadenplatte
	var ankle := Vector3(0.0, -0.36, 0.025)
	EnemyGeo.loft(k, Vector3(0, -0.02, 0.0), ankle, Vector2(0.13, 0.15), Vector2(0.108, 0.125), EnemyGeo.T_ARMOR)
	EnemyGeo.loft(k, Vector3(0, -0.07, -0.072), Vector3(0, -0.31, -0.03), Vector2(0.105, 0.045), Vector2(0.09, 0.04), EnemyGeo.T_ARMOR_LIGHT)
	EnemyGeo.loft(k, Vector3(0, -0.10, 0.065), Vector3(0, -0.30, 0.05), Vector2(0.10, 0.04), Vector2(0.085, 0.035), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(k, Vector3(0, -0.35, 0.005), Vector3(0.115, 0.05, 0.14), EnemyGeo.T_STEEL)
	EnemyGeo.bolt(k, Vector3(0.052, -0.30, -0.062), EnemyGeo.T_ARMOR_LIGHT, 0.024)
	parts.append(EnemyGeo.part(knee_name, leg_name, Vector3(0.0, -0.42, -0.025), k))

	# Stiefel als eigener Fußteil (Drehpunkt Knöchel): bleibt beim Gehen flach am Boden
	# und kippt nicht mit dem Schienbein in den Untergrund.
	var f := EnemyGeo.begin()
	EnemyGeo.loft(f, Vector3(0, -0.365, -0.02), Vector3(0, -0.505, -0.045), Vector2(0.128, 0.15), Vector2(0.15, 0.28), EnemyGeo.T_DARK)
	EnemyGeo.loft(f, Vector3(0, -0.43, -0.13), Vector3(0, -0.485, -0.195), Vector2(0.14, 0.075), Vector2(0.135, 0.06), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.box(f, Vector3(0, -0.43, 0.075), Vector3(0.115, 0.07, 0.035), EnemyGeo.T_STEEL)
	EnemyGeo.box(f, Vector3(0, -0.515, -0.045), Vector3(0.16, 0.03, 0.30), EnemyGeo.T_SUIT)
	# Schneeklumpen am Stiefel
	EnemyGeo.snow_blob(f, Vector3(-0.05, -0.47, -0.15), 0.045, Vector2(1.2, 1.0), EnemyGeo.SNOW)
	var foot_pivot := Vector3(0.0, -0.38, 0.0)
	parts.append(EnemyGeo.part_shifted("Foot" + leg_name.substr(3), knee_name, foot_pivot, f, -foot_pivot))
