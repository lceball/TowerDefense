class_name EnemyModelHothKit
extends RefCounted
## Arktik-Ausrüstung der Hoth-Fraktion („Arktische Garnison") für die bestehenden Modelle.
## Wird von EnemyModelTrooper/AtSt/AtAt aufgerufen und hängt zusätzliche Geometrie als
## eigene Teile an (Kapuze, Kältekragen, Schneebrille, Heizofen, Eisschild, Kühlfinnen,
## Gamaschen, Schneeschuhe …). Die Modelle bleiben eigenständig erkennbar, erhalten aber
## auf den ersten Blick ihre Eiswelt-Identität. Die Fußkontaktpunkte der Gangmechanik
## bleiben unverändert (Zusatzteile liegen oberhalb der Sohlen-Hülle; Schneeschuhe des
## Sturmtrupplers liegen nur 5 mm unter der Sohle und wirken wie Einsinken im Schnee).

const FUR := Color(0.93, 0.95, 0.99)
const FUR_SHADE := Color(0.74, 0.82, 0.92)
const CLOTH := Color(0.78, 0.84, 0.92)
const CLOTH_DARK := Color(0.50, 0.60, 0.74)
const WHITE_WASH := Color(0.90, 0.93, 0.97)
const PARKA_BLUE := Color(0.36, 0.52, 0.72)
const ICE := Color(0.72, 0.90, 1.0)
const HEAT_GLOW := Color(1.0, 0.62, 0.26)
const COOL_GLOW := Color(0.34, 0.78, 1.0)


# =====================================================================================
#  Sturmtruppler (alle Varianten): Kapuze, Schal, Heizgerät, Schneebrille, Gamaschen
# =====================================================================================
static func apply_trooper(parts: Array, variant: int) -> void:
	var trim := EnemyGeo.T_PAULDRON if variant == 1 else PARKA_BLUE
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	# --- Kapuze: drapierte Stoffbahn hinter Helm und Nacken mit Fellkante -----------
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.50, 0.06), Vector3(0.0, 1.70, 0.11), 0.44, 0.30, 0.08, 0.42, 0.26, 0.08, CLOTH)
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.70, 0.11), Vector3(0.0, 1.885, 0.10), 0.42, 0.26, 0.08, 0.26, 0.17, 0.05, CLOTH)
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.885, 0.10), Vector3(0.0, 1.955, 0.07), 0.26, 0.17, 0.05, 0.12, 0.09, 0.025, FUR)
	EnemyGeo.loft(s, Vector3(-0.15, 1.895, 0.03), Vector3(0.15, 1.895, 0.03), Vector2(0.19, 0.05), Vector2(0.19, 0.05), FUR)
	for side: float in [-1.0, 1.0]:
		# Fellbesatz entlang der Kapuzenöffnung + Farbkeder (Kommandant: orange)
		EnemyGeo.loft(s, Vector3(0.20 * side, 1.55, 0.015), Vector3(0.175 * side, 1.86, 0.02), Vector2(0.065, 0.105), Vector2(0.06, 0.11), FUR)
		EnemyGeo.loft(s, Vector3(0.228 * side, 1.60, 0.03), Vector3(0.203 * side, 1.82, 0.035), Vector2(0.028, 0.07), Vector2(0.026, 0.075), trim)
	# --- Kältekragen / Schal (bis unter die Atemmaske) --------------------------------
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.495, 0.03), Vector3(0.0, 1.555, 0.03), 0.42, 0.33, 0.09, 0.35, 0.28, 0.08, CLOTH)
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.545, 0.03), Vector3(0.0, 1.585, 0.03), 0.36, 0.30, 0.08, 0.29, 0.245, 0.07, FUR)
	# --- Heizgerät an der linken Brust (Glühlamellen, Rahmen, Kabel) -------------------
	EnemyGeo.box(s, Vector3(-0.105, 1.325, -0.185), Vector3(0.125, 0.105, 0.05), EnemyGeo.T_DARK)
	EnemyGeo.box(s, Vector3(-0.105, 1.325, -0.205), Vector3(0.10, 0.078, 0.016), EnemyGeo.T_STEEL)
	for k in 3:
		EnemyGeo.box(g, Vector3(-0.135 + 0.03 * float(k), 1.326, -0.216), Vector3(0.017, 0.052, 0.008), HEAT_GLOW)
	EnemyGeo.box(s, Vector3(-0.105, 1.386, -0.188), Vector3(0.14, 0.022, 0.062), trim)
	EnemyGeo.rod(s, Vector3(-0.18, 1.40, -0.16), Vector3(-0.225, 1.42, 0.02), 0.014, EnemyGeo.T_DARK, 6)
	EnemyGeo.rod(s, Vector3(-0.225, 1.42, 0.02), Vector3(-0.20, 1.40, 0.24), 0.014, EnemyGeo.T_DARK, 6)
	# --- Isolierter Rucksack mit Heizofen, Kaminen und Seitenfächern -------------------
	EnemyGeo.octa_loft(s, Vector3(0.0, 1.15, 0.195), Vector3(0.0, 1.54, 0.20), 0.365, 0.20, 0.05, 0.385, 0.215, 0.055, CLOTH_DARK)
	EnemyGeo.box(s, Vector3(0.0, 1.345, 0.302), Vector3(0.25, 0.24, 0.035), EnemyGeo.T_DARK)
	EnemyGeo.box(s, Vector3(0.0, 1.475, 0.305), Vector3(0.27, 0.022, 0.045), EnemyGeo.T_STEEL)
	EnemyGeo.box(s, Vector3(0.0, 1.215, 0.305), Vector3(0.27, 0.022, 0.045), EnemyGeo.T_STEEL)
	for k in 3:
		EnemyGeo.box(g, Vector3(0.0, 1.30 + 0.055 * float(k), 0.324), Vector3(0.17, 0.02, 0.01), HEAT_GLOW)
	for side: float in [-1.0, 1.0]:
		# Abgaskamine mit Kappe und Glut
		EnemyGeo.rod(s, Vector3(0.115 * side, 1.53, 0.245), Vector3(0.115 * side, 1.73, 0.25), 0.03, EnemyGeo.T_STEEL, 8)
		EnemyGeo.rod(s, Vector3(0.115 * side, 1.726, 0.25), Vector3(0.115 * side, 1.744, 0.25), 0.043, EnemyGeo.T_DARK, 8)
		EnemyGeo.box(g, Vector3(0.115 * side, 1.75, 0.25), Vector3(0.04, 0.012, 0.04), HEAT_GLOW)
		# Seitenfächer mit Schnalle
		EnemyGeo.loft(s, Vector3(0.20 * side, 1.30, 0.20), Vector3(0.205 * side, 1.17, 0.205), Vector2(0.07, 0.15), Vector2(0.075, 0.16), CLOTH)
		EnemyGeo.box(s, Vector3(0.207 * side, 1.285, 0.20), Vector3(0.076, 0.03, 0.16), EnemyGeo.T_DARK)
		EnemyGeo.box(s, Vector3(0.243 * side, 1.235, 0.20), Vector3(0.012, 0.05, 0.04), EnemyGeo.T_STEEL)
	EnemyGeo.snow_blob(s, Vector3(-0.04, 1.555, 0.20), 0.07, Vector2(1.5, 1.0), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(s, Vector3(0.10, 1.552, 0.165), 0.05, Vector2(1.2, 1.0), EnemyGeo.SNOW_BRIGHT)
	# --- Fell-Schultermantel (Kommandant: nur rechte Schulter, links bleibt orange) ---
	for side: float in [-1.0, 1.0]:
		if side < 0.0 and variant == 1:
			continue
		EnemyGeo.loft(s, Vector3(0.22 * side, 1.515, 0.0), Vector3(0.372 * side, 1.468, 0.0), Vector2(0.15, 0.27), Vector2(0.13, 0.24), FUR)
		EnemyGeo.box(s, Vector3(0.30 * side, 1.536, 0.0), Vector3(0.10, 0.028, 0.20), FUR_SHADE)
	parts.append(EnemyGeo.part("ArcticTorso", "Torso", Vector3.ZERO, s, g))

	# --- Kopf: Schneebrille, Ohrenschützer, Kinntuch, Eiszapfen ----------------------
	var h := EnemyGeo.begin()
	var hg := EnemyGeo.begin()
	EnemyGeo.box_rot(h, Vector3(0.0, 0.312, -0.10), Vector3(0.24, 0.07, 0.05), EnemyGeo.T_DARK, Vector3(-0.22, 0.0, 0.0))
	EnemyGeo.box_rot(h, Vector3(0.0, 0.312, -0.125), Vector3(0.195, 0.048, 0.022), Color(0.24, 0.52, 0.74), Vector3(-0.22, 0.0, 0.0))
	EnemyGeo.box_rot(hg, Vector3(-0.05, 0.318, -0.137), Vector3(0.055, 0.014, 0.008), Color(0.58, 0.86, 1.0), Vector3(-0.22, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:
		EnemyGeo.box(h, Vector3(0.155 * side, 0.30, 0.0), Vector3(0.024, 0.045, 0.31), EnemyGeo.T_DARK)
		# Fell-Ohrenschützer über den Kapseln
		EnemyGeo.rod(h, Vector3(0.172 * side, 0.215, -0.005), Vector3(0.212 * side, 0.215, -0.005), 0.068, FUR, 10)
		EnemyGeo.rod(h, Vector3(0.212 * side, 0.215, -0.005), Vector3(0.224 * side, 0.215, -0.005), 0.032, trim, 8)
		# Eiszapfen am Helmrand hinten
		EnemyGeo.spike(h, Vector3(0.07 * side, 0.118, 0.146), Vector3(0.07 * side, 0.052, 0.15), Vector2(0.024, 0.024), ICE)
	EnemyGeo.spike(h, Vector3(0.0, 0.112, 0.152), Vector3(0.0, 0.04, 0.156), Vector2(0.026, 0.026), ICE)
	EnemyGeo.octa_loft(h, Vector3(0.0, 0.045, 0.0), Vector3(0.0, 0.102, 0.0), 0.205, 0.215, 0.05, 0.185, 0.20, 0.045, CLOTH)
	EnemyGeo.box(h, Vector3(0.0, 0.074, -0.10), Vector3(0.10, 0.024, 0.022), trim)
	parts.append(EnemyGeo.part("ArcticHead", "Head", Vector3.ZERO, h, hg))

	# --- Beine: Oberschenkel-Wickel, Schienbein-Gamaschen, Schneeschuhe ---------------
	for side: float in [-1.0, 1.0]:
		var suffix := "L" if side < 0.0 else "R"
		var s_leg := EnemyGeo.begin()
		EnemyGeo.octa_loft(s_leg, Vector3(0.0, -0.10, 0.0), Vector3(0.0, -0.30, -0.006), 0.175, 0.205, 0.035, 0.152, 0.178, 0.03, CLOTH)
		EnemyGeo.box(s_leg, Vector3(0.0, -0.155, -0.004), Vector3(0.178, 0.024, 0.208), CLOTH_DARK)
		EnemyGeo.box(s_leg, Vector3(0.098 * side, -0.155, -0.004), Vector3(0.016, 0.05, 0.06), trim)
		parts.append(EnemyGeo.part("ArcticLeg" + suffix, "Leg" + suffix, Vector3.ZERO, s_leg))

		var k := EnemyGeo.begin()
		EnemyGeo.octa_loft(k, Vector3(0.0, -0.07, 0.022), Vector3(0.0, -0.318, 0.024), 0.15, 0.17, 0.035, 0.132, 0.152, 0.03, CLOTH)
		EnemyGeo.octa_loft(k, Vector3(0.0, -0.036, 0.022), Vector3(0.0, -0.062, 0.022), 0.158, 0.178, 0.04, 0.162, 0.182, 0.04, FUR)
		for y: float in [-0.14, -0.25]:
			EnemyGeo.box(k, Vector3(0.0, y, -0.058), Vector3(0.152, 0.022, 0.022), CLOTH_DARK)
			EnemyGeo.box(k, Vector3(0.079 * side, y, 0.022), Vector3(0.02, 0.022, 0.16), CLOTH_DARK)
		parts.append(EnemyGeo.part("ArcticShin" + suffix, "Knee" + suffix, Vector3.ZERO, k))

		# Schneeschuh (Fuß-lokale Koordinaten; Sohle des Stiefels liegt bei y = -0.15)
		var f := EnemyGeo.begin()
		EnemyGeo.box(f, Vector3(0.0, -0.144, -0.06), Vector3(0.205, 0.02, 0.47), EnemyGeo.T_STEEL)
		EnemyGeo.loft(f, Vector3(0.0, -0.146, -0.295), Vector3(0.0, -0.085, -0.385), Vector2(0.195, 0.02), Vector2(0.13, 0.016), EnemyGeo.T_STEEL)
		EnemyGeo.loft(f, Vector3(0.0, -0.146, 0.175), Vector3(0.0, -0.115, 0.24), Vector2(0.18, 0.02), Vector2(0.13, 0.016), EnemyGeo.T_STEEL)
		EnemyGeo.box(f, Vector3(0.0, -0.128, -0.17), Vector3(0.17, 0.02, 0.035), EnemyGeo.T_DARK)
		EnemyGeo.box(f, Vector3(0.0, -0.128, 0.06), Vector3(0.17, 0.02, 0.035), EnemyGeo.T_DARK)
		EnemyGeo.box(f, Vector3(0.0, -0.07, -0.02), Vector3(0.172, 0.022, 0.03), EnemyGeo.T_DARK)
		EnemyGeo.box(f, Vector3(0.0, -0.132, -0.34), Vector3(0.10, 0.014, 0.035), trim)
		EnemyGeo.snow_blob(f, Vector3(0.035 * side, -0.128, -0.21), 0.036, Vector2(1.3, 1.0), EnemyGeo.SNOW_BRIGHT)
		parts.append(EnemyGeo.part("ArcticFoot" + suffix, "Foot" + suffix, Vector3.ZERO, f))


# =====================================================================================
#  AT-ST: Eisschild (Pflugschar), Wintertarnung, Heizofen mit Kaminen, Gamaschen
# =====================================================================================
static func apply_at_st(parts: Array) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	# --- Eisschild / Pflugschar vor der Nase -----------------------------------------
	EnemyGeo.loft(s, Vector3(0.0, 0.31, -0.70), Vector3(0.0, 0.135, -1.06), Vector2(0.68, 0.15), Vector2(0.54, 0.055), WHITE_WASH)
	EnemyGeo.loft(s, Vector3(0.0, 0.33, -0.64), Vector3(0.0, 0.30, -0.74), Vector2(0.60, 0.08), Vector2(0.68, 0.09), EnemyGeo.S_ARMOR_DARK)
	EnemyGeo.box_rot(s, Vector3(0.0, 0.224, -0.885), Vector3(0.05, 0.042, 0.40), EnemyGeo.S_ARMOR_LIGHT, Vector3(0.45, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(0.29 * side, 0.40, -0.60), Vector3(0.24 * side, 0.19, -0.96), 0.026, EnemyGeo.S_METAL, 6)
		EnemyGeo.snow_blob(s, Vector3(0.16 * side, 0.238, -0.90), 0.055, Vector2(1.3, 1.2), EnemyGeo.SNOW)
	# --- Wintertarnung: weiße Panzerplatten, blaue Kennstreifen, Eiszapfen -----------
	EnemyGeo.box_rot(s, Vector3(0.0, 0.994, -0.25), Vector3(0.50, 0.022, 0.19), WHITE_WASH, Vector3(-0.05, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:
		EnemyGeo.loft(s, Vector3(0.49 * side, 0.72, 0.30), Vector3(0.494 * side, 0.70, -0.08), Vector2(0.02, 0.18), Vector2(0.02, 0.16), WHITE_WASH)
		EnemyGeo.box(s, Vector3(0.503 * side, 0.59, 0.12), Vector3(0.014, 0.08, 0.26), PARKA_BLUE)
		EnemyGeo.box_rot(s, Vector3(0.338 * side, 0.56, -0.61), Vector3(0.10, 0.26, 0.035), WHITE_WASH, Vector3(0.0, 0.34 * side, 0.0))
	for x: float in [-0.20, -0.06, 0.10, 0.24]:
		EnemyGeo.spike(s, Vector3(x, 0.385, -0.652), Vector3(x, 0.30 - absf(x) * 0.05, -0.655), Vector2(0.028, 0.028), ICE)
	# --- Heizofen am Heck: isolierter Kasten, Glühlamellen, zwei Kamine ---------------
	EnemyGeo.loft(s, Vector3(0.0, 0.55, 0.755), Vector3(0.0, 0.55, 0.93), Vector2(0.42, 0.30), Vector2(0.36, 0.24), CLOTH_DARK)
	EnemyGeo.box(s, Vector3(0.0, 0.55, 0.938), Vector3(0.28, 0.18, 0.022), EnemyGeo.S_HULL_DARK)
	for k in 3:
		EnemyGeo.box(g, Vector3(0.0, 0.50 + 0.045 * float(k), 0.952), Vector3(0.21, 0.02, 0.01), HEAT_GLOW)
	EnemyGeo.box(s, Vector3(0.0, 0.70, 0.84), Vector3(0.34, 0.03, 0.16), EnemyGeo.S_ARMOR_DARK)
	for side: float in [-1.0, 1.0]:
		var top_y := 1.02 if side > 0.0 else 0.95
		EnemyGeo.rod(s, Vector3(0.15 * side, 0.70, 0.86), Vector3(0.15 * side, top_y, 0.875), 0.034, EnemyGeo.S_METAL, 8)
		EnemyGeo.rod(s, Vector3(0.15 * side, top_y - 0.02, 0.875), Vector3(0.15 * side, top_y, 0.876), 0.052, EnemyGeo.S_HULL_DARK, 8)
		EnemyGeo.box(g, Vector3(0.15 * side, top_y + 0.008, 0.876), Vector3(0.05, 0.012, 0.05), HEAT_GLOW)
		EnemyGeo.box(s, Vector3(0.215 * side, 0.55, 0.93), Vector3(0.025, 0.20, 0.03), EnemyGeo.S_ARMOR_DARK)
	# Warmluftleitung vom Ofen zur Kabine
	EnemyGeo.rod(s, Vector3(0.30, 0.72, 0.62), Vector3(0.42, 0.68, 0.34), 0.026, EnemyGeo.S_HYDRAULIC, 6)
	EnemyGeo.rod(s, Vector3(0.42, 0.68, 0.34), Vector3(0.452, 0.66, 0.10), 0.026, EnemyGeo.S_HYDRAULIC, 6)
	EnemyGeo.snow_blob(s, Vector3(-0.08, 0.725, 0.84), 0.085, Vector2(1.5, 1.0), EnemyGeo.SNOW)
	EnemyGeo.snow_blob(s, Vector3(-0.20, 0.815, -0.53), 0.065, Vector2(1.4, 1.0), EnemyGeo.SNOW_BRIGHT)
	parts.append(EnemyGeo.part("ArcticCockpit", "Cockpit", Vector3.ZERO, s, g))

	# --- Bein-Isolierung: Thermo-Gamaschen an Ober- und Unterschenkeln -----------------
	for side: float in [-1.0, 1.0]:
		var suffix := "L" if side < 0.0 else "R"
		var knee := Vector3(side * 0.088, -0.58, -0.155)
		var s_leg := EnemyGeo.begin()
		EnemyGeo.loft(s_leg, knee * 0.16, knee * 0.62, Vector2(0.25, 0.29), Vector2(0.205, 0.245), CLOTH)
		EnemyGeo.loft(s_leg, knee * 0.26, knee * 0.32, Vector2(0.262, 0.302), Vector2(0.255, 0.295), FUR)
		EnemyGeo.box(s_leg, knee * 0.44 + Vector3(0.11 * side, 0.0, 0.0), Vector3(0.03, 0.045, 0.13), PARKA_BLUE)
		parts.append(EnemyGeo.part("ArcticLeg" + suffix, "Leg" + suffix, Vector3.ZERO, s_leg))
		var k := EnemyGeo.begin()
		EnemyGeo.loft(k, Vector3(0.0, -0.10, 0.02), Vector3(0.0, -0.40, 0.075), Vector2(0.195, 0.225), Vector2(0.155, 0.185), CLOTH)
		EnemyGeo.octa_loft(k, Vector3(0.0, -0.062, 0.012), Vector3(0.0, -0.105, 0.022), 0.212, 0.242, 0.05, 0.206, 0.236, 0.05, FUR)
		EnemyGeo.box(k, Vector3(0.10 * side, -0.25, 0.05), Vector3(0.028, 0.045, 0.15), CLOTH_DARK)
		parts.append(EnemyGeo.part("ArcticShin" + suffix, "Shin" + suffix, Vector3.ZERO, k))


# =====================================================================================
#  AT-AT: Kühlfinnen, Kühlkreis, Wintertarnung, Eisbrecher-Kufe, Gamaschen
# =====================================================================================
static func apply_at_at(parts: Array) -> void:
	var s := EnemyGeo.begin()
	var g := EnemyGeo.begin()
	# --- Kühlfinnen auf dem Heckdach --------------------------------------------------
	for side: float in [-1.0, 1.0]:
		for k in 5:
			var z := 0.58 + 0.15 * float(k)
			EnemyGeo.loft(s, Vector3(0.36 * side, 1.02, z), Vector3(0.36 * side, 1.21, z + 0.025), Vector2(0.036, 0.22), Vector2(0.03, 0.15), EnemyGeo.A_ARMOR_DARK)
			EnemyGeo.box(s, Vector3(0.36 * side, 1.216, z + 0.025), Vector3(0.046, 0.024, 0.155), EnemyGeo.A_ARMOR_LIGHT)
		EnemyGeo.rod(s, Vector3(0.36 * side, 1.06, 0.56), Vector3(0.36 * side, 1.06, 1.22), 0.03, EnemyGeo.A_HYDRAULIC, 6)
	# --- Kühlkreis: Leitungen längs der Schürze und blaue Kühlfeld-Leuchten -----------
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(0.888 * side, 0.845, 0.92), Vector3(0.888 * side, 0.845, -0.86), 0.022, EnemyGeo.A_HYDRAULIC, 6)
		for k in 3:
			EnemyGeo.box(g, Vector3(0.90 * side, 0.60, -0.55 + 0.62 * float(k)), Vector3(0.02, 0.035, 0.24), COOL_GLOW)
	# --- Wintertarnung auf den Seitenschürzen -----------------------------------------
	for side: float in [-1.0, 1.0]:
		EnemyGeo.loft(s, Vector3(0.902 * side, 0.615, 1.05), Vector3(0.902 * side, 0.61, 0.36), Vector2(0.022, 0.30), Vector2(0.022, 0.30), WHITE_WASH)
		EnemyGeo.loft(s, Vector3(0.902 * side, 0.60, -0.50), Vector3(0.902 * side, 0.595, -1.12), Vector2(0.022, 0.28), Vector2(0.022, 0.26), WHITE_WASH)
		EnemyGeo.box(s, Vector3(0.907 * side, 0.60, 0.705), Vector3(0.018, 0.07, 0.64), PARKA_BLUE)
		EnemyGeo.box(s, Vector3(0.908 * side, 0.62, -0.80), Vector3(0.016, 0.045, 0.36), PARKA_BLUE)
	# --- Eisbrecher-Kufe unter dem Bug ------------------------------------------------
	EnemyGeo.octa_loft(s, Vector3(0.0, -0.245, -1.15), Vector3(0.0, -0.255, -1.78), 0.86, 0.11, 0.04, 0.46, 0.07, 0.025, WHITE_WASH)
	EnemyGeo.octa_loft(s, Vector3(0.0, -0.288, -1.20), Vector3(0.0, -0.294, -1.76), 0.80, 0.035, 0.02, 0.40, 0.03, 0.015, EnemyGeo.A_ARMOR_DARK)
	EnemyGeo.snow_blob(s, Vector3(0.10, -0.205, -1.50), 0.07, Vector2(1.6, 1.2), EnemyGeo.SNOW)
	# --- Zusätzliche Schneewehen und Heck-Kamine --------------------------------------
	EnemyGeo.snow_blob(s, Vector3(-0.10, 1.048, -1.04), 0.13, Vector2(1.5, 1.2), EnemyGeo.SNOW_BRIGHT)
	EnemyGeo.snow_blob(s, Vector3(-0.30, 1.045, 1.24), 0.10, Vector2(1.3, 1.4), EnemyGeo.SNOW)
	for side: float in [-1.0, 1.0]:
		EnemyGeo.rod(s, Vector3(0.39 * side, 0.72, 1.90), Vector3(0.39 * side, 1.08, 1.92), 0.042, EnemyGeo.A_HULL_DARK, 8)
		EnemyGeo.rod(s, Vector3(0.39 * side, 1.075, 1.92), Vector3(0.39 * side, 1.10, 1.92), 0.06, EnemyGeo.A_ARMOR_DARK, 8)
		EnemyGeo.snow_blob(s, Vector3(0.39 * side, 1.112, 1.92), 0.04, Vector2(1.2, 1.0), EnemyGeo.SNOW_BRIGHT)
	parts.append(EnemyGeo.part("ArcticBody", "Body", Vector3.ZERO, s, g))

	# --- Thermo-Gamaschen an allen vier Beinen ----------------------------------------
	for leg_id in ["FL", "FR", "BL", "BR"]:
		var id := str(leg_id)
		var side := -1.0 if (id == "FL" or id == "BL") else 1.0
		var knee := Vector3(side * 0.185, -0.94, 0.16)
		var s_leg := EnemyGeo.begin()
		EnemyGeo.loft(s_leg, knee * 0.14, knee * 0.56, Vector2(0.37, 0.45), Vector2(0.295, 0.365), CLOTH)
		EnemyGeo.loft(s_leg, knee * 0.22, knee * 0.28, Vector2(0.385, 0.465), Vector2(0.375, 0.455), FUR)
		EnemyGeo.box(s_leg, knee * 0.42 + Vector3(0.165 * side, 0.0, 0.0), Vector3(0.03, 0.07, 0.20), PARKA_BLUE)
		parts.append(EnemyGeo.part("ArcticLeg" + id, "Leg" + id, Vector3.ZERO, s_leg))
		var k := EnemyGeo.begin()
		EnemyGeo.loft(k, Vector3(0.0, -0.12, -0.012), Vector3(0.0, -0.50, -0.082), Vector2(0.34, 0.405), Vector2(0.27, 0.32), CLOTH)
		EnemyGeo.loft(k, Vector3(0.0, -0.10, -0.008), Vector3(0.0, -0.155, -0.02), Vector2(0.36, 0.425), Vector2(0.35, 0.415), FUR)
		EnemyGeo.box(k, Vector3(0.155 * side, -0.34, -0.06), Vector3(0.03, 0.07, 0.20), CLOTH_DARK)
		parts.append(EnemyGeo.part("ArcticShin" + id, "Shin" + id, Vector3.ZERO, k))
