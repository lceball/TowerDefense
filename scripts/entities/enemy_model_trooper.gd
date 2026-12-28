class_name EnemyModelTrooper
extends RefCounted
## Sturmtruppler-Modell (ca. 1,87 m) im facettierten Low-Poly-Stil: Helm aus mehreren
## achteckigen Schalenstufen mit Nackenschild, Scheitelkamm, vorgezogener Braue,
## dunklem Visier mit schrägen Augenöffnungen, Wangenplatten, Atemmaske und
## Ohrkapseln; geschichteter Plattenpanzer über dunklem Anzug, facettierter Gürtel
## mit Taschen und Thermaldetonatoren, Rückpack mit Atemventilen, Schläuchen und
## Antenne, E-11-Blaster im Anschlag. Variante 1 trägt das orange Kommando-
## Schulterstück und Helm-Markierungen.
## Alle Körperteile sind facettierte Achtkant-Stümpfe (oct_limb) oder abgeschrägte
## Platten (faceted_plate) statt Quader und Zylinder.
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
	EnemyGeo.oct_limb(s, Vector3(0, 0.93, 0.0), Vector3(0, 1.10, 0.0), Vector2(0.30, 0.21), Vector2(0.35, 0.245), EnemyGeo.T_SUIT)
	# Schrittplatte (nach unten verjüngtes, facettiertes Panzerstück)
	EnemyGeo.oct_limb(s, Vector3(0, 1.08, -0.095), Vector3(0, 0.94, -0.085), Vector2(0.18, 0.07), Vector2(0.085, 0.055), EnemyGeo.T_ARMOR_SHADE, 0.32)
	EnemyGeo.faceted_plate(s, Vector3(0, 1.012, -0.131), Vector3(0.11, 0.062, 0.045), EnemyGeo.T_ARMOR_LIGHT, Vector3(0.16, 0.0, 0.0), 0.022)
	# Facettierter Gürtel mit achteckigem Schnallenkasten
	EnemyGeo.band(s, Vector3(0, 1.085, 0.0), 0.388, 0.288, 0.062, EnemyGeo.T_DARK)
	EnemyGeo.faceted_plate(s, Vector3(0, 1.085, -0.143), Vector3(0.10, 0.062, 0.03), EnemyGeo.T_STEEL)
	EnemyGeo.faceted_plate(s, Vector3(0, 1.085, -0.160), Vector3(0.056, 0.036, 0.016), EnemyGeo.T_ARMOR_LIGHT)
	for side: float in [-1.0, 1.0]:
		# Seitliche Munitionstaschen (achteckig, leicht konisch) mit Deckel und Niete
		EnemyGeo.oct_limb(s, Vector3(0.19 * side, 1.12, -0.045), Vector3(0.196 * side, 1.015, -0.05), Vector2(0.06, 0.108), Vector2(0.068, 0.12), EnemyGeo.T_ARMOR, 0.26)
		EnemyGeo.faceted_plate(s, Vector3(0.19 * side, 1.119, -0.045), Vector3(0.07, 0.028, 0.116), EnemyGeo.T_DARK)
		EnemyGeo.faceted_plate(s, Vector3(0.226 * side, 1.07, -0.045), Vector3(0.014, 0.05, 0.05), EnemyGeo.T_STEEL)
		EnemyGeo.bolt(s, Vector3(0.19 * side, 1.062, -0.101), EnemyGeo.T_STEEL, 0.018)
		# Rückentaschen
		EnemyGeo.oct_limb(s, Vector3(0.095 * side, 1.118, 0.14), Vector3(0.098 * side, 1.02, 0.145), Vector2(0.095, 0.05), Vector2(0.102, 0.056), EnemyGeo.T_ARMOR_SHADE, 0.26)
		EnemyGeo.faceted_plate(s, Vector3(0.095 * side, 1.119, 0.142), Vector3(0.106, 0.026, 0.06), EnemyGeo.T_DARK)
		# Thermaldetonatoren hinten am Gürtel (sechskantig facettiert)
		EnemyGeo.rod(s, Vector3(0.028 * side, 1.05, 0.16), Vector3(0.028 * side, 1.135, 0.16), 0.024, EnemyGeo.T_STEEL, 6)
		EnemyGeo.rod(s, Vector3(0.028 * side, 1.096, 0.16), Vector3(0.028 * side, 1.108, 0.16), 0.028, EnemyGeo.T_DARK, 6)
		EnemyGeo.faceted_plate(s, Vector3(0.028 * side, 1.142, 0.16), Vector3(0.038, 0.016, 0.038), EnemyGeo.T_DARK)
	# --- Bauch mit facettiertem Panzerlame --------------------------------------
	EnemyGeo.oct_limb(s, Vector3(0, 1.08, 0.0), Vector3(0, 1.25, 0.0), Vector2(0.32, 0.205), Vector2(0.355, 0.225), EnemyGeo.T_SUIT)
	EnemyGeo.oct_limb(s, Vector3(0, 1.225, -0.10), Vector3(0, 1.095, -0.114), Vector2(0.30, 0.056), Vector2(0.275, 0.052), EnemyGeo.T_ARMOR, 0.32)
	EnemyGeo.faceted_box(s, Vector3(0, 1.236, -0.13), Vector3(0.30, 0.026, 0.032), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.faceted_box(s, Vector3(0, 1.098, -0.14), Vector3(0.285, 0.026, 0.032), EnemyGeo.T_ARMOR_SHADE)
	for k in 2:
		EnemyGeo.faceted_box(s, Vector3(0, 1.14 + 0.04 * float(k), -0.137), Vector3(0.235, 0.02, 0.032), EnemyGeo.T_DARK)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.oct_limb(s, Vector3(0.15 * side, 1.225, -0.02), Vector3(0.158 * side, 1.10, -0.02), Vector2(0.048, 0.175), Vector2(0.044, 0.16), EnemyGeo.T_ARMOR_SHADE, 0.28)
	# --- Brustkorb mit geschichtetem, facettiertem Brustpanzer -------------------
	EnemyGeo.oct_limb(s, Vector3(0, 1.24, 0.0), Vector3(0, 1.50, 0.0), Vector2(0.35, 0.215), Vector2(0.415, 0.24), EnemyGeo.T_SUIT)
	EnemyGeo.oct_limb(s, Vector3(0, 1.252, -0.095), Vector3(0, 1.49, -0.09), Vector2(0.36, 0.085), Vector2(0.45, 0.098), EnemyGeo.T_ARMOR, 0.30)
	for side: float in [-1.0, 1.0]:
		# Brustplatten links/rechts, leicht überlappend und nach oben breiter
		EnemyGeo.oct_limb(s, Vector3(0.105 * side, 1.312, -0.158), Vector3(0.118 * side, 1.458, -0.152), Vector2(0.18, 0.056), Vector2(0.205, 0.058), EnemyGeo.T_ARMOR_LIGHT, 0.30)
		# dunkler Achselspalt
		EnemyGeo.oct_limb(s, Vector3(0.208 * side, 1.40, 0.0), Vector3(0.216 * side, 1.40, 0.0), Vector2(0.058, 0.21), Vector2(0.052, 0.20), EnemyGeo.T_SUIT, 0.28)
		# seitliche Rippenplatten
		EnemyGeo.oct_limb(s, Vector3(0.175 * side, 1.27, 0.02), Vector3(0.205 * side, 1.455, 0.01), Vector2(0.05, 0.16), Vector2(0.04, 0.17), EnemyGeo.T_ARMOR_SHADE, 0.28)
	# Halsausschnitt und Kragen (achteckiger Ring)
	EnemyGeo.oct_limb(s, Vector3(0, 1.468, 0.0), Vector3(0, 1.525, 0.0), Vector2(0.36, 0.225), Vector2(0.31, 0.205), EnemyGeo.T_ARMOR, 0.36)
	EnemyGeo.oct_limb(s, Vector3(0, 1.525, 0.085), Vector3(0, 1.462, 0.12), Vector2(0.30, 0.036), Vector2(0.24, 0.036), EnemyGeo.T_ARMOR_SHADE, 0.30)
	# Steuergerät auf der Brust mit Leuchtdioden
	EnemyGeo.faceted_box(s, Vector3(0.105, 1.335, -0.172), Vector3(0.122, 0.086, 0.042), EnemyGeo.T_DARK, Vector3(0.05, 0.0, 0.0))
	EnemyGeo.faceted_plate(s, Vector3(0.105, 1.379, -0.167), Vector3(0.105, 0.016, 0.036), EnemyGeo.T_STEEL)
	EnemyGeo.faceted_plate(g, Vector3(0.07, 1.35, -0.197), Vector3(0.03, 0.018, 0.012), EnemyGeo.GLOW_CYAN)
	EnemyGeo.faceted_plate(g, Vector3(0.105, 1.35, -0.197), Vector3(0.026, 0.018, 0.012), EnemyGeo.GLOW_AMBER)
	EnemyGeo.faceted_plate(g, Vector3(0.136, 1.32, -0.197), Vector3(0.024, 0.016, 0.012), EnemyGeo.GLOW_RED)
	# Halsdichtung (achteckig)
	EnemyGeo.oct_limb(s, Vector3(0, 1.47, 0.0), Vector3(0, 1.54, 0.0), Vector2(0.17, 0.17), Vector2(0.155, 0.155), EnemyGeo.T_SUIT, 0.36)
	# --- Rückenplatte und Rückpack -------------------------------------------------
	EnemyGeo.oct_limb(s, Vector3(0, 1.252, 0.10), Vector3(0, 1.49, 0.105), Vector2(0.37, 0.062), Vector2(0.42, 0.068), EnemyGeo.T_ARMOR, 0.30)
	EnemyGeo.faceted_box(s, Vector3(0, 1.32, 0.139), Vector3(0.24, 0.032, 0.024), EnemyGeo.T_ARMOR_SHADE)
	EnemyGeo.oct_limb(s, Vector3(0, 1.16, 0.185), Vector3(0, 1.50, 0.19), Vector2(0.27, 0.12), Vector2(0.31, 0.145), EnemyGeo.T_ARMOR_SHADE, 0.30)
	EnemyGeo.faceted_plate(s, Vector3(0, 1.51, 0.19), Vector3(0.26, 0.036, 0.108), EnemyGeo.T_ARMOR)
	EnemyGeo.faceted_box(s, Vector3(0, 1.2, 0.195), Vector3(0.235, 0.048, 0.10), EnemyGeo.T_DARK)
	EnemyGeo.faceted_plate(s, Vector3(0, 1.35, 0.264), Vector3(0.18, 0.135, 0.022), EnemyGeo.T_DARK)
	for k in 3:
		EnemyGeo.faceted_box(s, Vector3(0, 1.31 + 0.036 * float(k), 0.277), Vector3(0.13, 0.018, 0.014), EnemyGeo.T_ARMOR_SHADE)
	for side: float in [-1.0, 1.0]:
		# Atemventile oben mit Ringen und facettierten Kappen
		EnemyGeo.rod(s, Vector3(0.085 * side, 1.50, 0.225), Vector3(0.085 * side, 1.565, 0.225), 0.032, EnemyGeo.T_STEEL, 6)
		EnemyGeo.rod(s, Vector3(0.085 * side, 1.54, 0.225), Vector3(0.085 * side, 1.548, 0.225), 0.038, EnemyGeo.T_DARK, 6)
		EnemyGeo.faceted_plate(s, Vector3(0.085 * side, 1.58, 0.225), Vector3(0.062, 0.02, 0.062), EnemyGeo.T_DARK)
		# Atemschlauch vom Pack zum Helm
		EnemyGeo.rod(s, Vector3(0.13 * side, 1.44, 0.225), Vector3(0.158 * side, 1.52, 0.165), 0.02, EnemyGeo.T_DARK, 6)
		EnemyGeo.rod(s, Vector3(0.158 * side, 1.52, 0.165), Vector3(0.115 * side, 1.575, 0.075), 0.02, EnemyGeo.T_DARK, 6)
	EnemyGeo.rod(s, Vector3(0.125, 1.52, 0.235), Vector3(0.125, 1.86, 0.255), 0.009, EnemyGeo.T_DARK, 6)
	EnemyGeo.faceted_box(s, Vector3(0.125, 1.525, 0.235), Vector3(0.052, 0.042, 0.048), EnemyGeo.T_DARK)
	EnemyGeo.rod(s, Vector3(0.125, 1.855, 0.254), Vector3(0.125, 1.868, 0.255), 0.018, EnemyGeo.T_DARK, 6)
	EnemyGeo.faceted_box(g, Vector3(0.125, 1.888, 0.256), Vector3(0.032, 0.032, 0.032), EnemyGeo.GLOW_RED)
	# --- Schulterstücke (facettierte Schalen mit Rand und Deckplatte) --------------
	for side: float in [-1.0, 1.0]:
		if side < 0.0 and variant == 1:
			continue
		EnemyGeo.oct_limb(s, Vector3(0.222 * side, 1.505, 0.0), Vector3(0.355 * side, 1.448, 0.0), Vector2(0.13, 0.25), Vector2(0.105, 0.215), EnemyGeo.T_ARMOR, 0.34)
		EnemyGeo.faceted_plate(s, Vector3(0.286 * side, 1.50, 0.0), Vector3(0.075, 0.024, 0.20), EnemyGeo.T_ARMOR_LIGHT, Vector3(0.0, 0.0, 0.24 * side))
		EnemyGeo.faceted_plate(s, Vector3(0.356 * side, 1.444, 0.0), Vector3(0.02, 0.062, 0.20), EnemyGeo.T_ARMOR_SHADE, Vector3(0.0, 0.0, 0.24 * side))
	if variant == 1:
		# Oranges Kommando-Schulterstück (zweilagig, facettiert) mit hellem Rand
		EnemyGeo.oct_limb(s, Vector3(-0.222, 1.51, 0.0), Vector3(-0.368, 1.442, 0.0), Vector2(0.14, 0.275), Vector2(0.115, 0.245), EnemyGeo.T_PAULDRON, 0.34)
		EnemyGeo.oct_limb(s, Vector3(-0.26, 1.443, 0.0), Vector3(-0.378, 1.395, 0.0), Vector2(0.13, 0.25), Vector2(0.11, 0.23), EnemyGeo.T_PAULDRON.darkened(0.22), 0.34)
		EnemyGeo.faceted_plate(s, Vector3(-0.298, 1.525, 0.0), Vector3(0.095, 0.024, 0.22), EnemyGeo.T_PAULDRON.lightened(0.14), Vector3(0.0, 0.0, 0.24))
		EnemyGeo.faceted_plate(s, Vector3(-0.37, 1.436, 0.0), Vector3(0.02, 0.056, 0.215), EnemyGeo.T_ARMOR_LIGHT, Vector3(0.0, 0.0, 0.24))
		# Kommandant: dunkler Kama-Rock mit orangefarbenem Saum, Bruststreifen und Zusatzmagazine
		EnemyGeo.oct_limb(s, Vector3(0, 1.0, 0.125), Vector3(0, 0.60, 0.15), Vector2(0.27, 0.04), Vector2(0.32, 0.038), EnemyGeo.T_SUIT, 0.30)
		EnemyGeo.faceted_plate(s, Vector3(0, 0.607, 0.153), Vector3(0.54, 0.036, 0.036), EnemyGeo.T_PAULDRON, Vector3(-0.06, 0.0, 0.0))
		for side_k: float in [-1.0, 1.0]:
			EnemyGeo.oct_limb(s, Vector3(0.185 * side_k, 1.0, 0.02), Vector3(0.215 * side_k, 0.68, 0.03), Vector2(0.046, 0.19), Vector2(0.05, 0.21), EnemyGeo.T_SUIT, 0.30)
			EnemyGeo.faceted_plate(s, Vector3(0.218 * side_k, 0.682, 0.03), Vector3(0.042, 0.034, 0.36), EnemyGeo.T_PAULDRON, Vector3(0.04, 0.0, -side_k * 0.05))
			EnemyGeo.faceted_plate(s, Vector3(0.082 * side_k, 1.378, -0.193), Vector3(0.038, 0.122, 0.022), EnemyGeo.T_PAULDRON)
			EnemyGeo.faceted_plate(s, Vector3(0.082 * side_k, 1.378, -0.2), Vector3(0.02, 0.10, 0.014), EnemyGeo.T_PAULDRON.lightened(0.18))
			EnemyGeo.oct_limb(s, Vector3(0.23 * side_k, 1.15, -0.07), Vector3(0.24 * side_k, 1.02, -0.075), Vector2(0.036, 0.054), Vector2(0.04, 0.056), EnemyGeo.T_DARK, 0.30)
			EnemyGeo.faceted_plate(s, Vector3(0.235 * side_k, 1.16, -0.072), Vector3(0.052, 0.024, 0.062), EnemyGeo.T_STEEL)
	# --- E-11-Blastergewehr (rechte Hand am Griff, linke unter dem Gehäuse) --------
	var bx := 0.085
	# Facettiertes Gehäuse mit Achtkant-Querschnitt, Deckelschiene und Schulterstütze
	EnemyGeo.faceted_box(s, Vector3(bx, 1.125, -0.31), Vector3(0.054, 0.072, 0.365), EnemyGeo.T_GUNMETAL)
	EnemyGeo.faceted_box(s, Vector3(bx, 1.167, -0.33), Vector3(0.036, 0.02, 0.28), EnemyGeo.T_STEEL)
	EnemyGeo.rod(s, Vector3(bx, 1.15, -0.125), Vector3(bx, 1.16, 0.075), 0.012, EnemyGeo.T_STEEL, 6)
	EnemyGeo.rod(s, Vector3(bx, 1.10, -0.125), Vector3(bx, 1.09, 0.075), 0.012, EnemyGeo.T_STEEL, 6)
	EnemyGeo.faceted_plate(s, Vector3(bx, 1.125, 0.087), Vector3(0.05, 0.108, 0.03), EnemyGeo.T_GUNMETAL)
	# Griff, Abzug und Magazin
	EnemyGeo.faceted_box(s, Vector3(bx, 1.064, -0.085), Vector3(0.042, 0.108, 0.054), EnemyGeo.T_GUNMETAL, Vector3(0.25, 0.0, 0.0))
	EnemyGeo.faceted_plate(s, Vector3(bx, 1.085, -0.135), Vector3(0.022, 0.046, 0.052), EnemyGeo.T_DARK)
	EnemyGeo.faceted_box(s, Vector3(bx, 1.042, -0.365), Vector3(0.034, 0.118, 0.058), EnemyGeo.T_DARK, Vector3(-0.30, 0.0, 0.0))
	# Zielfernrohr (sechskantig) mit Linsen, Halterungen und Leuchtlinse
	EnemyGeo.rod(s, Vector3(bx, 1.19, -0.31), Vector3(bx, 1.19, -0.16), 0.021, EnemyGeo.T_STEEL, 6)
	EnemyGeo.rod(s, Vector3(bx, 1.19, -0.322), Vector3(bx, 1.19, -0.30), 0.029, EnemyGeo.T_GUNMETAL, 6)
	EnemyGeo.rod(s, Vector3(bx, 1.19, -0.17), Vector3(bx, 1.19, -0.155), 0.027, EnemyGeo.T_GUNMETAL, 6)
	EnemyGeo.faceted_plate(s, Vector3(bx, 1.168, -0.27), Vector3(0.042, 0.034, 0.032), EnemyGeo.T_DARK)
	EnemyGeo.faceted_plate(s, Vector3(bx, 1.168, -0.205), Vector3(0.042, 0.034, 0.032), EnemyGeo.T_DARK)
	EnemyGeo.faceted_plate(g, Vector3(bx, 1.19, -0.325), Vector3(0.022, 0.022, 0.012), EnemyGeo.GLOW_RED)
	# Lauf mit Kühlrippen, Mündungstrichter und Bohrung
	EnemyGeo.faceted_box(s, Vector3(bx, 1.125, -0.478), Vector3(0.048, 0.058, 0.095), EnemyGeo.T_GUNMETAL)
	EnemyGeo.rod(s, Vector3(bx, 1.125, -0.485), Vector3(bx, 1.125, -0.70), 0.021, EnemyGeo.T_STEEL, 6)
	for k in 3:
		EnemyGeo.rod(s, Vector3(bx, 1.125, -0.545 - 0.042 * float(k)), Vector3(bx, 1.125, -0.563 - 0.042 * float(k)), 0.033, EnemyGeo.T_GUNMETAL, 6)
	EnemyGeo.rod(s, Vector3(bx, 1.125, -0.70), Vector3(bx, 1.125, -0.782), 0.022, EnemyGeo.T_STEEL, 6, 0.036)
	EnemyGeo.rod(s, Vector3(bx, 1.125, -0.782), Vector3(bx, 1.125, -0.798), 0.036, EnemyGeo.T_GUNMETAL, 6)
	EnemyGeo.faceted_plate(s, Vector3(bx, 1.125, -0.80), Vector3(0.04, 0.04, 0.012), EnemyGeo.GLASS)
	# Vorderschaft
	EnemyGeo.rod(s, Vector3(bx, 1.088, -0.47), Vector3(bx, 1.088, -0.58), 0.018, EnemyGeo.T_GUNMETAL, 6)
	parts.append(EnemyGeo.part("Torso", "", Vector3.ZERO, s, g))


static func _build_head(parts: Array, variant: int) -> void:
	var s := EnemyGeo.begin()
	# Halsdichtung mit facettiertem Ring
	EnemyGeo.oct_limb(s, Vector3(0, -0.02, 0), Vector3(0, 0.075, 0), Vector2(0.135, 0.135), Vector2(0.15, 0.15), EnemyGeo.T_SUIT, 0.34)
	EnemyGeo.oct_limb(s, Vector3(0, 0.022, 0), Vector3(0, 0.048, 0), Vector2(0.168, 0.168), Vector2(0.16, 0.16), EnemyGeo.T_DARK, 0.34)
	# --- Helmkalotte: vier facettierte Achtkant-Schalenstufen ---------------------
	EnemyGeo.oct_limb(s, Vector3(0, 0.185, 0.005), Vector3(0, 0.30, 0.006), Vector2(0.168, 0.18), Vector2(0.15, 0.166), EnemyGeo.T_ARMOR, 0.36)
	EnemyGeo.oct_limb(s, Vector3(0, 0.30, 0.006), Vector3(0, 0.36, 0.012), Vector2(0.15, 0.166), Vector2(0.104, 0.124), EnemyGeo.T_ARMOR_LIGHT, 0.36)
	EnemyGeo.oct_limb(s, Vector3(0, 0.36, 0.012), Vector3(0, 0.388, 0.014), Vector2(0.104, 0.124), Vector2(0.044, 0.06), EnemyGeo.T_ARMOR, 0.36)
	# Nackenschale und Nackenschutz
	EnemyGeo.oct_limb(s, Vector3(0, 0.245, 0.10), Vector3(0, 0.115, 0.132), Vector2(0.238, 0.09), Vector2(0.212, 0.08), EnemyGeo.T_ARMOR_SHADE, 0.30)
	EnemyGeo.faceted_plate(s, Vector3(0, 0.114, 0.138), Vector3(0.242, 0.042, 0.04), EnemyGeo.T_ARMOR)
	# Scheitelkamm (achteckiger Grat vorn bis hinten)
	EnemyGeo.oct_limb(s, Vector3(0, 0.384, 0.10), Vector3(0, 0.394, -0.06), Vector2(0.042, 0.03), Vector2(0.06, 0.03), EnemyGeo.T_ARMOR_LIGHT, 0.32)
	# --- Braue (markant vorgezogen) und dunkler Visorkasten mit Finsterblick ------
	EnemyGeo.faceted_plate(s, Vector3(0, 0.274, -0.132), Vector3(0.318, 0.056, 0.084), EnemyGeo.T_ARMOR_LIGHT, Vector3(0.18, 0.0, 0.0), 0.026)
	EnemyGeo.faceted_box(s, Vector3(0, 0.236, -0.146), Vector3(0.272, 0.054, 0.038), EnemyGeo.GLASS)
	for side: float in [-1.0, 1.0]:
		# Schräge Augenöffnungen (außen höher, zur Mitte fallend) + Wangenwinkel
		EnemyGeo.faceted_plate(s, Vector3(0.068 * side, 0.215, -0.156), Vector3(0.14, 0.036, 0.038), EnemyGeo.GLASS, Vector3(0.0, 0.0, 0.24 * side))
		EnemyGeo.faceted_plate(s, Vector3(0.128 * side, 0.248, -0.118), Vector3(0.054, 0.08, 0.074), EnemyGeo.T_ARMOR_SHADE, Vector3(0.0, -0.45 * side, 0.0))
		# Dezente Lichtreflexe in den Augen und Brauenkanten
		EnemyGeo.faceted_plate(s, Vector3(0.082 * side, 0.233, -0.172), Vector3(0.032, 0.014, 0.01), EnemyGeo.T_STEEL)
		EnemyGeo.faceted_plate(s, Vector3(0.052 * side, 0.27, -0.157), Vector3(0.108, 0.026, 0.042), EnemyGeo.T_ARMOR_LIGHT, Vector3(0.0, 0.0, 0.12 * side))
	# Wangenplatten mit Facetten, Lüftungsschlitzen und Tränenlinien
	for side: float in [-1.0, 1.0]:
		EnemyGeo.oct_limb(s, Vector3(0.105 * side, 0.195, -0.03), Vector3(0.07 * side, 0.085, -0.108), Vector2(0.056, 0.15), Vector2(0.062, 0.10), EnemyGeo.T_ARMOR, 0.32)
		EnemyGeo.oct_limb(s, Vector3(0.117 * side, 0.172, -0.09), Vector3(0.094 * side, 0.104, -0.132), Vector2(0.048, 0.085), Vector2(0.04, 0.06), EnemyGeo.T_ARMOR_LIGHT, 0.32)
		for k in 2:
			EnemyGeo.faceted_plate(s, Vector3(0.117 * side, 0.146 - 0.026 * float(k), -0.12), Vector3(0.032, 0.012, 0.052), EnemyGeo.T_DARK, Vector3(0.0, 0.42 * side, 0.0))
		EnemyGeo.faceted_plate(s, Vector3(0.09 * side, 0.158, -0.134), Vector3(0.018, 0.05, 0.032), EnemyGeo.T_DARK, Vector3(0.0, 0.40 * side, 0.0))
		# Flache, achteckige Ohrenkapseln mit Stahlkern
		EnemyGeo.rod(s, Vector3(0.148 * side, 0.215, -0.005), Vector3(0.172 * side, 0.215, -0.005), 0.05, EnemyGeo.T_ARMOR_SHADE, 8)
		EnemyGeo.rod(s, Vector3(0.172 * side, 0.215, -0.005), Vector3(0.184 * side, 0.215, -0.005), 0.027, EnemyGeo.T_STEEL, 8)
		EnemyGeo.rod(s, Vector3(0.184 * side, 0.215, -0.005), Vector3(0.191 * side, 0.215, -0.005), 0.014, EnemyGeo.T_DARK, 6)
		if variant == 1:
			# Kommandant: orangefarbene Schläfenbalken und Helmringe
			EnemyGeo.faceted_plate(s, Vector3(0.14 * side, 0.30, -0.01), Vector3(0.032, 0.028, 0.118), EnemyGeo.T_PAULDRON, Vector3(0.0, 0.0, -0.55 * side))
			EnemyGeo.faceted_plate(s, Vector3(0.174 * side, 0.255, 0.0), Vector3(0.026, 0.062, 0.07), EnemyGeo.T_PAULDRON)
	# Atemmaske mit Mundgitter, facettierten Filtern und Kinnplatte
	EnemyGeo.oct_limb(s, Vector3(0, 0.16, -0.138), Vector3(0, 0.118, -0.188), Vector2(0.155, 0.075), Vector2(0.115, 0.06), EnemyGeo.T_DARK, 0.32)
	for k in 4:
		EnemyGeo.faceted_box(s, Vector3(-0.027 + 0.018 * float(k), 0.136, -0.198), Vector3(0.011, 0.046, 0.016), EnemyGeo.T_STEEL)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(0.068 * side, 0.122, -0.148), Vector3(0.068 * side, 0.102, -0.172), 0.031, EnemyGeo.T_ARMOR_SHADE, 6)
		EnemyGeo.rod(s, Vector3(0.068 * side, 0.104, -0.168), Vector3(0.068 * side, 0.097, -0.18), 0.022, EnemyGeo.T_DARK, 6)
	EnemyGeo.oct_limb(s, Vector3(0, 0.096, -0.085), Vector3(0, 0.064, -0.13), Vector2(0.18, 0.09), Vector2(0.132, 0.062), EnemyGeo.T_ARMOR, 0.32)
	EnemyGeo.faceted_plate(s, Vector3(0, 0.074, -0.134), Vector3(0.102, 0.026, 0.042), EnemyGeo.T_ARMOR_SHADE)
	# Schnee auf dem Helm
	EnemyGeo.snow_blob(s, Vector3(0.035, 0.366, 0.045), 0.05, Vector2(1.25, 1.0), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(s, Vector3(-0.07, 0.348, 0.075), 0.036, Vector2(1.1, 1.0), EnemyGeo.SNOW_BRIGHT)
	# Kommandant: Rangefinder-Ausleger rechts am Helm mit Leuchtlinse
	if variant == 1:
		EnemyGeo.faceted_box(s, Vector3(0.174, 0.287, -0.03), Vector3(0.04, 0.095, 0.054), EnemyGeo.T_DARK, Vector3(0.0, 0.0, 0.2))
		EnemyGeo.faceted_box(s, Vector3(0.188, 0.338, -0.058), Vector3(0.046, 0.04, 0.10), EnemyGeo.T_GUNMETAL)
		EnemyGeo.faceted_plate(s, Vector3(0.188, 0.338, -0.112), Vector3(0.032, 0.028, 0.014), EnemyGeo.GLOW_AMBER)
	parts.append(EnemyGeo.part("Head", "", Vector3(0.0, 1.50, 0.0), s))


static func _build_arm(parts: Array, node_name: String, pivot: Vector3, elbow: Vector3, hand: Vector3, side: float) -> void:
	var s := EnemyGeo.begin()
	# Schulterkugel (facettiert) und Oberarm mit facettierter Panzerhülse
	EnemyGeo.ball(s, Vector3.ZERO, 0.082, EnemyGeo.T_SUIT, Vector3(1.0, 0.94, 1.0), 8, 4)
	EnemyGeo.oct_limb(s, elbow * 0.07, elbow, Vector2(0.118, 0.124), Vector2(0.1, 0.108), EnemyGeo.T_ARMOR, 0.32)
	# dunkler Anzugstreifen am Oberarm
	EnemyGeo.oct_limb(s, elbow * 0.6, elbow * 0.86, Vector2(0.106, 0.114), Vector2(0.094, 0.102), EnemyGeo.T_SUIT, 0.32)
	# Oberarm-Außenplatte
	var off_up := Vector3(side * 0.045, 0.0, 0.0)
	EnemyGeo.oct_limb(s, elbow * 0.24 + off_up, elbow * 0.70 + off_up, Vector2(0.05, 0.092), Vector2(0.04, 0.088), EnemyGeo.T_ARMOR_LIGHT, 0.32)
	# Ellenbogen mit Schutzplatte
	EnemyGeo.ball(s, elbow, 0.062, EnemyGeo.T_DARK, Vector3.ONE, 8, 4)
	EnemyGeo.ball(s, elbow + Vector3(side * 0.02, 0.0, 0.025), 0.052, EnemyGeo.T_ARMOR_SHADE, Vector3(0.9, 0.9, 1.0), 8, 4)
	# Unterarm mit Panzerhülse, Außenplatte und dunklem Handgelenk
	var fore := hand - elbow
	var wrist := elbow + fore * 0.86
	EnemyGeo.oct_limb(s, elbow + fore * 0.06, wrist, Vector2(0.108, 0.114), Vector2(0.084, 0.09), EnemyGeo.T_ARMOR, 0.32)
	EnemyGeo.oct_limb(s, elbow + fore * 0.20 + Vector3(side * 0.03, 0.02, 0.0), elbow + fore * 0.70 + Vector3(side * 0.03, 0.02, 0.0), Vector2(0.05, 0.078), Vector2(0.042, 0.072), EnemyGeo.T_ARMOR_LIGHT, 0.32)
	EnemyGeo.oct_limb(s, wrist, elbow + fore * 0.94, Vector2(0.08, 0.084), Vector2(0.074, 0.078), EnemyGeo.T_SUIT, 0.32)
	# Handschuh (Faust) mit Daumen und Knöchelplatte
	var fdir := fore.normalized()
	EnemyGeo.oct_limb(s, elbow + fore * 0.93, hand + fdir * 0.035, Vector2(0.084, 0.09), Vector2(0.076, 0.084), EnemyGeo.T_DARK, 0.32)
	EnemyGeo.faceted_plate(s, hand + Vector3(0.0, 0.026, -0.02), Vector3(0.072, 0.038, 0.072), EnemyGeo.T_ARMOR_SHADE, Vector3(0.2, 0.0, 0.0))
	EnemyGeo.oct_limb(s, hand + Vector3(-side * 0.044, 0.012, -0.026), hand + Vector3(-side * 0.05, -0.008, -0.05), Vector2(0.032, 0.04), Vector2(0.026, 0.03), EnemyGeo.T_DARK, 0.32)
	parts.append(EnemyGeo.part(node_name, "", pivot, s))


static func _build_leg(parts: Array, leg_name: String, knee_name: String, pivot: Vector3, side: float) -> void:
	var s := EnemyGeo.begin()
	# Hüftkugel und Oberschenkel (facettiert) mit Außen-, Front- und Innenplatte
	EnemyGeo.ball(s, Vector3(0.0, -0.005, 0.0), 0.088, EnemyGeo.T_SUIT, Vector3(1.0, 0.92, 1.0), 8, 4)
	var knee := Vector3(0.0, -0.42, -0.025)
	EnemyGeo.oct_limb(s, Vector3(0, -0.02, 0.0), knee, Vector2(0.158, 0.188), Vector2(0.128, 0.152), EnemyGeo.T_ARMOR, 0.32)
	EnemyGeo.oct_limb(s, Vector3(0.052 * side, -0.07, 0.01), Vector3(0.05 * side, -0.34, -0.012), Vector2(0.054, 0.132), Vector2(0.046, 0.112), EnemyGeo.T_ARMOR_LIGHT, 0.32)
	EnemyGeo.oct_limb(s, Vector3(0.0, -0.075, -0.10), Vector3(0.0, -0.33, -0.082), Vector2(0.118, 0.048), Vector2(0.108, 0.044), EnemyGeo.T_ARMOR_LIGHT, 0.32)
	EnemyGeo.oct_limb(s, Vector3(-0.048 * side, -0.06, 0.0), Vector3(-0.045 * side, -0.34, -0.01), Vector2(0.044, 0.142), Vector2(0.038, 0.122), EnemyGeo.T_ARMOR_SHADE, 0.32)
	EnemyGeo.oct_limb(s, Vector3(0, -0.03, 0.0), Vector3(0, -0.10, -0.004), Vector2(0.168, 0.198), Vector2(0.152, 0.182), EnemyGeo.T_SUIT, 0.32)
	parts.append(EnemyGeo.part(leg_name, "", pivot, s))

	var k := EnemyGeo.begin()
	# Kniegelenk, Kniescheibe und Knieschutz
	EnemyGeo.ball(k, Vector3(0.0, 0.0, 0.0), 0.064, EnemyGeo.T_DARK, Vector3.ONE, 8, 4)
	EnemyGeo.oct_limb(k, Vector3(0, 0.075, -0.068), Vector3(0, -0.06, -0.075), Vector2(0.142, 0.088), Vector2(0.126, 0.082), EnemyGeo.T_ARMOR_SHADE, 0.32)
	EnemyGeo.oct_limb(k, Vector3(0, 0.045, -0.118), Vector3(0, -0.045, -0.118), Vector2(0.102, 0.038), Vector2(0.092, 0.038), EnemyGeo.T_ARMOR_LIGHT, 0.32)
	# Schienbein mit Frontschiene und Wadenplatte
	var ankle := Vector3(0.0, -0.36, 0.025)
	EnemyGeo.oct_limb(k, Vector3(0, -0.02, 0.0), ankle, Vector2(0.132, 0.152), Vector2(0.11, 0.127), EnemyGeo.T_ARMOR, 0.32)
	EnemyGeo.oct_limb(k, Vector3(0, -0.07, -0.072), Vector3(0, -0.31, -0.03), Vector2(0.108, 0.048), Vector2(0.092, 0.044), EnemyGeo.T_ARMOR_LIGHT, 0.32)
	EnemyGeo.oct_limb(k, Vector3(0, -0.10, 0.065), Vector3(0, -0.30, 0.05), Vector2(0.102, 0.044), Vector2(0.088, 0.04), EnemyGeo.T_ARMOR_SHADE, 0.32)
	EnemyGeo.faceted_plate(k, Vector3(0, -0.35, 0.005), Vector3(0.118, 0.052, 0.142), EnemyGeo.T_STEEL)
	EnemyGeo.bolt(k, Vector3(0.052, -0.30, -0.066), EnemyGeo.T_ARMOR_LIGHT, 0.024)
	parts.append(EnemyGeo.part(knee_name, leg_name, Vector3(0.0, -0.42, -0.025), k))

	# Stiefel als eigener Fußteil (Drehpunkt Knöchel): bleibt beim Gehen flach am Boden
	# und kippt nicht mit dem Schienbein in den Untergrund. Sohlenunterkante bleibt
	# bei y = -0.53 (Fuß-lokal nach Verschiebung -0.15, Welt y = 0).
	var f := EnemyGeo.begin()
	EnemyGeo.oct_limb(f, Vector3(0, -0.365, -0.02), Vector3(0, -0.505, -0.045), Vector2(0.13, 0.152), Vector2(0.154, 0.284), EnemyGeo.T_DARK, 0.30)
	EnemyGeo.oct_limb(f, Vector3(0, -0.43, -0.128), Vector3(0, -0.487, -0.198), Vector2(0.144, 0.078), Vector2(0.138, 0.062), EnemyGeo.T_ARMOR_SHADE, 0.32)
	EnemyGeo.faceted_plate(f, Vector3(0, -0.43, 0.077), Vector3(0.118, 0.072, 0.04), EnemyGeo.T_STEEL)
	EnemyGeo.faceted_plate(f, Vector3(0, -0.515, -0.045), Vector3(0.164, 0.03, 0.304), EnemyGeo.T_SUIT)
	# Schneeklumpen am Stiefel
	EnemyGeo.snow_blob(f, Vector3(-0.05, -0.47, -0.15), 0.045, Vector2(1.2, 1.0), EnemyGeo.SNOW)
	var foot_pivot := Vector3(0.0, -0.38, 0.0)
	parts.append(EnemyGeo.part_shifted("Foot" + leg_name.substr(3), knee_name, foot_pivot, f, -foot_pivot))
