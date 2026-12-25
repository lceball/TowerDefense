class_name CharModels
extends RefCounted
## Prozedurale Low-Poly-Charaktermodelle auf dem CharacterRig („Stylized Low-Poly Sci-Fi“-Stil).
## Alle Teile werden in Modell-Ruhepose (Figur schaut nach -Z, +Y oben, +X rechts)
## gebaut und über HothGeometry.active_bone starr an ihren Knochen gehängt.
##
## Enthalten:
##   build_clone()  – Klon-Soldat (501st, Blau) und Klon-Schwerer (212th, Orange, Ionenwerfer)
##   build_anakin() – Anakin Skywalker (dunkle Robe, Tabarde, mechanischer rechter Arm)
##   build_anakin_sabre() – hochwertiger Lichtschwertgriff (Klinge kommt aus TowerVisual)

const HothGeometry := preload("res://scripts/world/hoth_geometry.gd")

# --- Paletten (sRGB, wie sie die Materialien clone_armor / trooper / jedi_skin erwarten) ---
const W := Color(0.87, 0.89, 0.91)
const W_HI := Color(0.94, 0.95, 0.97)
const W_SH := Color(0.70, 0.73, 0.78)
const W_DK := Color(0.53, 0.56, 0.62)
const SUIT := Color(0.075, 0.08, 0.10)
const SUIT_HI := Color(0.14, 0.15, 0.185)
const BLACK := Color(0.03, 0.035, 0.045)
const GLASS := Color(0.02, 0.025, 0.04)
const GUN := Color(0.13, 0.14, 0.17)
const GUN_HI := Color(0.25, 0.27, 0.31)
const STEEL := Color(0.40, 0.43, 0.48)
const STEEL_HI := Color(0.60, 0.63, 0.68)
const BRASS := Color(0.74, 0.58, 0.26)
const ORANGE := Color(0.88, 0.46, 0.10)
const ORANGE_DK := Color(0.60, 0.30, 0.06)
const BLUE := Color(0.10, 0.28, 0.72)
const BLUE_DK := Color(0.065, 0.17, 0.48)


# =====================================================================================
#  Hilfsfunktionen
# =====================================================================================

static func _b(rig: CharacterRig, bone: String) -> void:
	HothGeometry.active_bone = int(rig.bone_ids[bone])


static func _ybasis(dir: Vector3) -> Basis:
	var y := dir.normalized()
	if y.length_squared() < 0.0001:
		return Basis.IDENTITY
	var x := y.cross(Vector3.FORWARD)
	if x.length_squared() < 0.001:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


## Zylinder-/Kegelstück zwischen zwei Punkten (Gliedmaßen, Rohre, Schläuche).
static func limb(st: SurfaceTool, rig: CharacterRig, bone: String, a: Vector3, b: Vector3, ra: float, rb: float, sides: int, color: Color) -> void:
	_b(rig, bone)
	var d := b - a
	if d.length_squared() < 0.000001:
		return
	HothGeometry.add_cyl(st, (a + b) * 0.5, rb, ra, d.length(), sides, color, _ybasis(d))


static func box(st: SurfaceTool, rig: CharacterRig, bone: String, center: Vector3, size: Vector3, color: Color, basis: Basis = Basis.IDENTITY) -> void:
	_b(rig, bone)
	HothGeometry.add_box_basis(st, center, size, color, basis)


static func ball(st: SurfaceTool, rig: CharacterRig, bone: String, center: Vector3, radius: float, color: Color, squash: Vector3 = Vector3.ONE, seg: int = 8, rings: int = 5, basis: Basis = Basis.IDENTITY) -> void:
	_b(rig, bone)
	HothGeometry.add_sphere(st, center, radius, color, seg, rings, basis, squash)


static func rb(rx: float = 0.0, ry: float = 0.0, rz: float = 0.0) -> Basis:
	return Basis.from_euler(Vector3(rx, ry, rz))


# =====================================================================================
#  KLONKRIEGER
# =====================================================================================

## Baut einen Klon-Soldaten (501st, blau) oder Klon-Schweren (212th, orange).
## level 1–3 ergänzt sichtbar Ausrüstung; heavy = schwerer Waffenwerfer mit größerem Körperbau.
static func build_clone(rig: CharacterRig, body: SurfaceTool, detail: SurfaceTool, glow: SurfaceTool, heavy: bool, variant: int, level: int) -> void:
	var mark := ORANGE if heavy else BLUE
	var mark_dk := ORANGE_DK if heavy else BLUE_DK
	var plate := Color(0.85, 0.85, 0.83) if heavy else W
	var plate_hi := Color(0.92, 0.92, 0.90) if heavy else W_HI
	var plate_sh := Color(0.68, 0.69, 0.68) if heavy else W_SH
	var plate_dk := Color(0.52, 0.53, 0.54) if heavy else W_DK
	var bulk := 1.12 if heavy else 1.0
	_build_clone_legs(rig, body, detail, plate, plate_hi, plate_sh, plate_dk, mark, mark_dk, heavy, level, bulk)
	_build_clone_pelvis(rig, body, detail, glow, plate, plate_hi, plate_sh, plate_dk, mark, mark_dk, heavy, level, bulk)
	_build_clone_torso(rig, body, detail, glow, plate, plate_hi, plate_sh, plate_dk, mark, mark_dk, heavy, level, bulk)
	_build_clone_arms(rig, body, detail, glow, plate, plate_hi, plate_sh, plate_dk, mark, mark_dk, heavy, level, bulk)
	_build_clone_helmet(rig, body, detail, glow, plate, plate_hi, plate_sh, plate_dk, mark, mark_dk, heavy, level, variant)


static func _build_clone_legs(rig: CharacterRig, body: SurfaceTool, detail: SurfaceTool, plate: Color, plate_hi: Color, plate_sh: Color, plate_dk: Color, mark: Color, mark_dk: Color, heavy: bool, level: int, bulk: float) -> void:
	for side: float in [-1.0, 1.0]:
		var s := "l" if side < 0.0 else "r"
		var x: float = side * (0.105 if heavy else 0.10)
		# --- Oberschenkel (thigh) --------------------------------------------------
		var tb := "thigh_" + s
		limb(body, rig, tb, Vector3(x, 0.91, 0.0), Vector3(x, 0.52, 0.005), 0.094 * bulk, 0.074 * bulk, 8, SUIT)
		# Oberschenkelpanzer: Ober- und Unterplatte, außen + vorn, mit Truppstreifen
		box(body, rig, tb, Vector3(x, 0.80, -0.012), Vector3(0.17 * bulk, 0.17, 0.185 * bulk), plate)
		box(body, rig, tb, Vector3(x, 0.80, -0.108 * bulk), Vector3(0.155 * bulk, 0.18, 0.045), plate_hi)
		box(body, rig, tb, Vector3(x, 0.62, -0.012), Vector3(0.15 * bulk, 0.17, 0.165 * bulk), plate)
		box(body, rig, tb, Vector3(x, 0.63, -0.095 * bulk), Vector3(0.135 * bulk, 0.16, 0.04), plate_hi)
		box(body, rig, tb, Vector3(x + side * 0.088 * bulk, 0.72, -0.01), Vector3(0.035, 0.27, 0.15 * bulk), plate_sh)
		box(detail, rig, tb, Vector3(x, 0.72, -0.129 * bulk), Vector3(0.052 if not heavy else 0.07, 0.24, 0.014), mark)
		box(detail, rig, tb, Vector3(x, 0.86, -0.129 * bulk), Vector3(0.052 if not heavy else 0.07, 0.045, 0.014), mark_dk)
		if heavy:
			# Zusätzliche Oberschenkelplatte (außen) und Magazintasche am rechten Bein
			box(body, rig, tb, Vector3(x + side * 0.098, 0.80, -0.05), Vector3(0.04, 0.18, 0.16), plate_sh)
		if side > 0.0 and (heavy or level >= 2):
			# Munitionstasche am rechten Oberschenkel mit Riemen
			box(detail, rig, tb, Vector3(x + 0.035, 0.74, -0.11), Vector3(0.085, 0.12, 0.055), W_SH if not heavy else GUN)
			box(detail, rig, tb, Vector3(x + 0.035, 0.79, -0.115), Vector3(0.09, 0.03, 0.06), SUIT_HI)
			box(detail, rig, tb, Vector3(x, 0.74, -0.118), Vector3(0.04, 0.12, 0.022), mark_dk)
		# --- Schienbein (shin) -----------------------------------------------------
		var sb := "shin_" + s
		ball(body, rig, sb, Vector3(x, 0.485, -0.005), 0.078 * bulk, SUIT)
		# Kniepanzer mit Knierippe
		box(detail, rig, sb, Vector3(x, 0.49, -0.085 * bulk), Vector3(0.125 * bulk, 0.145, 0.06), plate_hi, rb(0.10))
		box(detail, rig, sb, Vector3(x, 0.548, -0.072), Vector3(0.10 * bulk, 0.04, 0.07), plate_sh, rb(0.30))
		box(detail, rig, sb, Vector3(x, 0.50, -0.119 * bulk), Vector3(0.07, 0.06, 0.016), mark)
		if heavy:
			box(detail, rig, sb, Vector3(x + side * 0.075, 0.47, 0.0), Vector3(0.05, 0.13, 0.12), plate_sh, rb(0.0, 0.0, side * -0.25))
		# Schienbeinpanzer: Kern, Frontschiene, Wadenplatte, seitliche Schiene
		limb(body, rig, sb, Vector3(x, 0.45, 0.005), Vector3(x, 0.13, 0.01), 0.086 * bulk, 0.070 * bulk, 8, plate)
		box(body, rig, sb, Vector3(x, 0.30, -0.078 * bulk), Vector3(0.088 * bulk, 0.29, 0.05), plate_hi)
		box(body, rig, sb, Vector3(x, 0.30, -0.104 * bulk), Vector3(0.045, 0.24, 0.016), plate_sh)
		box(body, rig, sb, Vector3(x, 0.33, 0.070 * bulk), Vector3(0.10 * bulk, 0.20, 0.05), plate_sh)
		box(detail, rig, sb, Vector3(x, 0.36, -0.116 * bulk), Vector3(0.036, 0.16, 0.012), mark)
		if level >= 2 and not heavy:
			# Verstärkte Schienbeinplatte (Veteran)
			box(body, rig, sb, Vector3(x, 0.20, -0.075 * bulk), Vector3(0.10, 0.07, 0.055), plate_sh, rb(-0.10))
		# --- Fuß (foot) ------------------------------------------------------------
		var fb := "foot_" + s
		limb(detail, rig, fb, Vector3(x, 0.115, 0.005), Vector3(x, 0.075, 0.0), 0.068, 0.074, 8, SUIT)
		box(body, rig, fb, Vector3(x, 0.048, -0.03), Vector3(0.129 * bulk, 0.086, 0.205), plate)
		box(body, rig, fb, Vector3(x, 0.044, -0.155 * bulk), Vector3(0.135 * bulk, 0.074, 0.105), plate_hi, rb(-0.08))
		box(body, rig, fb, Vector3(x, 0.075, -0.115 * bulk), Vector3(0.10, 0.035, 0.06), plate_sh, rb(-0.35))
		box(detail, rig, fb, Vector3(x, 0.040, -0.20 * bulk), Vector3(0.07, 0.05, 0.02), mark if not heavy else plate_sh)
		box(detail, rig, fb, Vector3(x, 0.010, -0.035), Vector3(0.14 * bulk, 0.026, 0.285), BLACK)
		box(body, rig, fb, Vector3(x, 0.075, 0.075), Vector3(0.115 * bulk, 0.075, 0.045), plate_sh)
		box(detail, rig, fb, Vector3(x, 0.03, 0.075), Vector3(0.10, 0.04, 0.03), BLACK)


static func _build_clone_pelvis(rig: CharacterRig, body: SurfaceTool, detail: SurfaceTool, glow: SurfaceTool, plate: Color, plate_hi: Color, plate_sh: Color, plate_dk: Color, mark: Color, mark_dk: Color, heavy: bool, level: int, bulk: float) -> void:
	var pb := "pelvis"
	# Becken im dunklen Anzug, Panzerschale, Gürtel
	box(body, rig, pb, Vector3(0.0, 0.965, 0.0), Vector3(0.33 * bulk, 0.16, 0.205 * bulk), SUIT)
	# Schrittplatte (vorn) und Gesäßplatte (hinten)
	box(body, rig, pb, Vector3(0.0, 0.935, -0.095 * bulk), Vector3(0.125, 0.155, 0.06), plate, rb(-0.14))
	box(detail, rig, pb, Vector3(0.0, 0.955, -0.128 * bulk), Vector3(0.05, 0.11, 0.018), mark, rb(-0.14))
	box(body, rig, pb, Vector3(0.0, 0.955, 0.098 * bulk), Vector3(0.27 * bulk, 0.14, 0.055), plate_sh)
	# Hüftplatten seitlich
	for side: float in [-1.0, 1.0]:
		box(body, rig, pb, Vector3(side * 0.175 * bulk, 0.985, -0.01), Vector3(0.05, 0.13, 0.17), plate_sh, rb(0.0, 0.0, side * 0.18))
	# Gürtel mit Schnalle und Taschen
	box(detail, rig, pb, Vector3(0.0, 1.048, 0.0), Vector3(0.365 * bulk, 0.062, 0.235 * bulk), SUIT_HI)
	box(detail, rig, pb, Vector3(0.0, 1.048, -0.122 * bulk), Vector3(0.085, 0.058, 0.03), STEEL)
	box(detail, rig, pb, Vector3(0.0, 1.048, -0.137 * bulk), Vector3(0.048, 0.036, 0.016), plate_hi)
	for side: float in [-1.0, 1.0]:
		# Große Gürteltaschen vorn/seitlich
		box(detail, rig, pb, Vector3(side * 0.165 * bulk, 1.005, -0.095), Vector3(0.06, 0.10, 0.065), plate_sh)
		box(detail, rig, pb, Vector3(side * 0.165 * bulk, 1.045, -0.10), Vector3(0.066, 0.028, 0.07), SUIT_HI)
		# Rückentaschen
		box(detail, rig, pb, Vector3(side * 0.095 * bulk, 1.005, 0.115 * bulk), Vector3(0.095, 0.10, 0.05), plate_dk)
		box(detail, rig, pb, Vector3(side * 0.095 * bulk, 1.045, 0.118 * bulk), Vector3(0.10, 0.026, 0.055), SUIT_HI)
		if heavy:
			# Zusätzliche Magazintaschen (212th) und Thermaldetonatoren
			box(detail, rig, pb, Vector3(side * 0.19 * bulk, 1.06, 0.03), Vector3(0.055, 0.085, 0.07), GUN)
			limb(detail, rig, pb, Vector3(side * 0.05, 1.06, 0.135), Vector3(side * 0.05, 1.12, 0.135), 0.022, 0.022, 6, STEEL_HI)
	if heavy:
		# Kama (orange gesäumter Rocksaum) – gibt der schweren Silhouette den Wiedererkennungswert
		box(body, rig, pb, Vector3(0.0, 0.74, 0.145), Vector3(0.40, 0.56, 0.04), SUIT_HI, rb(0.07))
		box(detail, rig, pb, Vector3(0.0, 0.465, 0.168), Vector3(0.405, 0.055, 0.045), ORANGE, rb(0.07))
		for side: float in [-1.0, 1.0]:
			box(body, rig, pb, Vector3(side * 0.21, 0.76, 0.02), Vector3(0.04, 0.46, 0.25), SUIT_HI, rb(0.0, 0.0, side * -0.10))
			box(detail, rig, pb, Vector3(side * 0.228, 0.535, 0.02), Vector3(0.045, 0.055, 0.25), ORANGE, rb(0.0, 0.0, side * -0.10))
			# Vordere Kama-Bahn neben der Schrittplatte
			box(body, rig, pb, Vector3(side * 0.135, 0.80, -0.105), Vector3(0.105, 0.38, 0.035), SUIT_HI, rb(-0.06))
			box(detail, rig, pb, Vector3(side * 0.135, 0.615, -0.125), Vector3(0.108, 0.045, 0.04), ORANGE, rb(-0.06))
	if not heavy:
		# Kleine Statusanzeige am Gürtel (leuchtet dezent)
		box(detail, rig, pb, Vector3(-0.115, 1.048, -0.126), Vector3(0.06, 0.04, 0.028), GUN)
		box(glow, rig, pb, Vector3(-0.13, 1.048, -0.142), Vector3(0.016, 0.016, 0.008), Color.WHITE)
		box(glow, rig, pb, Vector3(-0.105, 1.048, -0.142), Vector3(0.014, 0.014, 0.008), Color.WHITE)


static func _build_clone_torso(rig: CharacterRig, body: SurfaceTool, detail: SurfaceTool, glow: SurfaceTool, plate: Color, plate_hi: Color, plate_sh: Color, plate_dk: Color, mark: Color, mark_dk: Color, heavy: bool, level: int, bulk: float) -> void:
	# --- Bauch (spine) ------------------------------------------------------------
	var sb := "spine"
	box(body, rig, sb, Vector3(0.0, 1.13, 0.0), Vector3(0.31 * bulk, 0.16, 0.20 * bulk), SUIT)
	box(body, rig, sb, Vector3(0.0, 1.135, -0.092 * bulk), Vector3(0.27 * bulk, 0.125, 0.05), plate_sh)
	box(body, rig, sb, Vector3(0.0, 1.165, -0.122 * bulk), Vector3(0.22 * bulk, 0.022, 0.03), plate_dk)
	box(body, rig, sb, Vector3(0.0, 1.105, -0.122 * bulk), Vector3(0.24 * bulk, 0.022, 0.03), plate_dk)
	for side: float in [-1.0, 1.0]:
		box(body, rig, sb, Vector3(side * 0.152 * bulk, 1.135, -0.01), Vector3(0.045, 0.135, 0.165), plate_sh)
	# --- Brustkorb (chest) --------------------------------------------------------
	var cb := "chest"
	box(body, rig, cb, Vector3(0.0, 1.375, 0.0), Vector3(0.36 * bulk, 0.24, 0.22 * bulk), SUIT)
	# Brustpanzer: Grundplatte + zwei gewölbte Brustplatten + obere Kante
	box(body, rig, cb, Vector3(0.0, 1.385, -0.098 * bulk), Vector3(0.40 * bulk, 0.255, 0.075), plate)
	box(body, rig, cb, Vector3(0.0, 1.505, -0.085 * bulk), Vector3(0.36 * bulk, 0.06, 0.10), plate_hi, rb(0.28))
	for side: float in [-1.0, 1.0]:
		box(body, rig, cb, Vector3(side * 0.105 * bulk, 1.42, -0.148 * bulk), Vector3(0.175 * bulk, 0.165, 0.045), plate_hi, rb(0.05, side * -0.10, 0.0))
		box(detail, rig, cb, Vector3(side * 0.105 * bulk, 1.352, -0.168 * bulk), Vector3(0.155 * bulk, 0.02, 0.02), plate_dk)
		# Achsel-/Schulterloch dunkel
		ball(body, rig, cb, Vector3(side * 0.215 * bulk, 1.44, 0.0), 0.088, SUIT)
		# Seitenrippen unter dem Arm
		box(body, rig, cb, Vector3(side * 0.195 * bulk, 1.33, 0.0), Vector3(0.04, 0.15, 0.15), plate_sh)
	# Truppstreifen über die Brust (501st: blau schmal / 212th: orange breit mit Doppelstreifen)
	if heavy:
		box(detail, rig, cb, Vector3(0.0, 1.41, -0.178 * bulk), Vector3(0.075, 0.21, 0.022), mark)
		box(detail, rig, cb, Vector3(0.0, 1.41, -0.18 * bulk), Vector3(0.024, 0.21, 0.024), plate_hi)
		box(detail, rig, cb, Vector3(0.0, 1.525, -0.105 * bulk), Vector3(0.085, 0.05, 0.035), mark, rb(0.28))
	else:
		box(detail, rig, cb, Vector3(0.0, 1.40, -0.174 * bulk), Vector3(0.062, 0.22, 0.02), mark)
		box(detail, rig, cb, Vector3(0.0, 1.42, -0.178 * bulk), Vector3(0.03, 0.17, 0.022), mark_dk)
		box(detail, rig, cb, Vector3(0.0, 1.522, -0.108 * bulk), Vector3(0.07, 0.04, 0.035), mark, rb(0.28))
	# Rückenplatte mit Rückgrat-Rippe und Kraftzelle
	box(body, rig, cb, Vector3(0.0, 1.385, 0.105 * bulk), Vector3(0.38 * bulk, 0.25, 0.06), plate_sh)
	box(detail, rig, cb, Vector3(0.0, 1.38, 0.142 * bulk), Vector3(0.09, 0.20, 0.035), plate_hi)
	box(detail, rig, cb, Vector3(0.0, 1.52, 0.125 * bulk), Vector3(0.30 * bulk, 0.055, 0.05), plate)
	# Halskragen aus dunklem Anzug
	limb(body, rig, cb, Vector3(0.0, 1.50, 0.0), Vector3(0.0, 1.575, 0.0), 0.078, 0.070, 8, SUIT)
	# --- Rucksack / Ausrüstung ----------------------------------------------------
	if heavy:
		# Großer Kraftrucksack (212th) mit Zylinderzellen, Schläuchen, Blitzableiter
		box(body, rig, cb, Vector3(0.0, 1.37, 0.185 * bulk), Vector3(0.29, 0.31, 0.13), plate_sh)
		box(body, rig, cb, Vector3(0.0, 1.50, 0.185 * bulk), Vector3(0.26, 0.05, 0.15), plate)
		box(detail, rig, cb, Vector3(0.0, 1.305, 0.255), Vector3(0.25, 0.05, 0.03), SUIT_HI)
		for side: float in [-1.0, 1.0]:
			limb(detail, rig, cb, Vector3(side * 0.085, 1.30, 0.215), Vector3(side * 0.085, 1.52, 0.215), 0.048, 0.048, 8, GUN)
			limb(detail, rig, cb, Vector3(side * 0.085, 1.52, 0.215), Vector3(side * 0.085, 1.545, 0.215), 0.054, 0.054, 8, STEEL_HI)
			limb(detail, rig, cb, Vector3(side * 0.085, 1.545, 0.215), Vector3(side * 0.085, 1.555, 0.215), 0.03, 0.03, 8, SUIT_HI)
			# Lüftungsschläuche zum Helm/zu den Schultern
			limb(detail, rig, cb, Vector3(side * 0.13, 1.45, 0.24), Vector3(side * 0.185, 1.52, 0.15), 0.02, 0.02, 6, SUIT_HI)
			limb(detail, rig, cb, Vector3(side * 0.185, 1.52, 0.15), Vector3(side * 0.155, 1.57, 0.06), 0.02, 0.02, 6, SUIT_HI)
		# Kraftkabel vom Rucksack zum schweren Blaster (hinter dem rechten Arm)
		limb(detail, rig, cb, Vector3(0.15, 1.28, 0.21), Vector3(0.20, 1.13, 0.15), 0.022, 0.022, 6, SUIT_HI)
		box(glow, rig, cb, Vector3(-0.085, 1.545, 0.24), Vector3(0.02, 0.02, 0.012), Color.WHITE)
		box(glow, rig, cb, Vector3(0.0, 1.50, 0.264), Vector3(0.05, 0.016, 0.012), Color.WHITE)
		# Antenne
		limb(detail, rig, cb, Vector3(0.14, 1.50, 0.20), Vector3(0.14, 1.80, 0.235), 0.010, 0.007, 6, GUN)
		box(detail, rig, cb, Vector3(0.14, 1.815, 0.237), Vector3(0.032, 0.028, 0.032), SUIT_HI)
		# Bandelier mit Granaten quer über die Brust (linke Schulter → rechte Hüfte)
		var diag := rb(0.0, 0.0, -0.62)
		box(detail, rig, cb, Vector3(0.015, 1.335, -0.16 * bulk), Vector3(0.085, 0.40, 0.03), SUIT_HI, diag)
		for k in 4:
			var t := -0.135 + 0.09 * float(k)
			box(detail, rig, cb, Vector3(0.015 + sin(0.62) * t, 1.335 + cos(0.62) * t, -0.176 * bulk), Vector3(0.042, 0.062, 0.03), BRASS, diag)
			box(detail, rig, cb, Vector3(0.015 + sin(0.62) * t - 0.02, 1.335 + cos(0.62) * t + 0.015, -0.178 * bulk), Vector3(0.022, 0.02, 0.034), STEEL, diag)
		if level >= 2:
			# Stufe 2: Munitionstrommel unter dem Rucksack, verstärkter Kragen, zweite Zelle
			box(body, rig, cb, Vector3(0.0, 1.215, 0.20), Vector3(0.24, 0.10, 0.12), GUN_HI)
			box(detail, rig, cb, Vector3(0.0, 1.215, 0.265), Vector3(0.17, 0.065, 0.02), ORANGE)
			box(body, rig, cb, Vector3(0.0, 1.532, -0.015), Vector3(0.31, 0.055, 0.235), plate_sh)
			box(glow, rig, cb, Vector3(-0.115, 1.46, 0.252), Vector3(0.02, 0.02, 0.012), Color.WHITE)
		if level >= 3:
			# Stufe 3: Zweite Kraftzelle, verstärkte Brustplatte und Schultermunition
			limb(detail, rig, cb, Vector3(-0.12, 1.50, 0.21), Vector3(-0.12, 1.71, 0.228), 0.036, 0.036, 8, GUN_HI)
			limb(detail, rig, cb, Vector3(-0.12, 1.71, 0.228), Vector3(-0.12, 1.73, 0.228), 0.042, 0.042, 8, ORANGE)
			box(body, rig, cb, Vector3(0.0, 1.505, -0.122), Vector3(0.30, 0.05, 0.05), plate_hi, rb(0.28))
			box(detail, rig, cb, Vector3(0.0, 1.34, -0.168), Vector3(0.15, 0.035, 0.03), GUN)
			box(detail, rig, cb, Vector3(-0.18, 1.40, -0.12), Vector3(0.06, 0.09, 0.04), GUN_HI)
			for k in 2:
				box(detail, rig, cb, Vector3(-0.18, 1.415 - 0.03 * float(k), -0.143), Vector3(0.036, 0.02, 0.02), BRASS)
	else:
		# Standard-Rückpack mit Fach, zwei Zellen, Sensor und Antenne
		box(body, rig, cb, Vector3(0.0, 1.36, 0.165 * bulk), Vector3(0.25, 0.26, 0.105), plate_sh)
		box(body, rig, cb, Vector3(0.0, 1.485, 0.165 * bulk), Vector3(0.23, 0.045, 0.12), plate)
		box(body, rig, cb, Vector3(0.0, 1.25, 0.16 * bulk), Vector3(0.22, 0.05, 0.10), plate_dk)
		box(detail, rig, cb, Vector3(0.0, 1.36, 0.226 * bulk), Vector3(0.15, 0.11, 0.022), GUN)
		for k in 3:
			box(detail, rig, cb, Vector3(0.0, 1.32 + 0.038 * float(k), 0.238 * bulk), Vector3(0.11, 0.018, 0.014), GUN_HI)
		for side: float in [-1.0, 1.0]:
			limb(detail, rig, cb, Vector3(side * 0.075, 1.30, 0.20 * bulk), Vector3(side * 0.075, 1.47, 0.20 * bulk), 0.028, 0.028, 6, GUN_HI)
		limb(detail, rig, cb, Vector3(0.10, 1.48, 0.20), Vector3(0.10, 1.72, 0.225), 0.008, 0.006, 6, GUN)
		box(glow, rig, cb, Vector3(0.0, 1.42, 0.24 * bulk), Vector3(0.03, 0.016, 0.01), Color.WHITE)
	# --- Upgrade-Ausrüstung für Klon-Soldaten (Stufe 2/3) --------------------------
	if not heavy:
		if level >= 2:
			# Brust-Munitionstaschen und verstärkter Bauchlatz
			for side: float in [-1.0, 1.0]:
				box(detail, rig, cb, Vector3(side * 0.09, 1.30, -0.155), Vector3(0.07, 0.085, 0.045), W_SH)
				box(detail, rig, cb, Vector3(side * 0.09, 1.338, -0.158), Vector3(0.074, 0.024, 0.05), SUIT_HI)
			box(detail, rig, cb, Vector3(0.0, 1.31, -0.115), Vector3(0.33, 0.07, 0.06), plate_sh)
		if level >= 3:
			# Veteranen-Kit: Kommandosensor am Rucksack, Brustkonsole, zweite Schulterung
			box(detail, rig, cb, Vector3(0.105, 1.32, -0.047), Vector3(0.10, 0.075, 0.04), GUN)
			box(glow, rig, cb, Vector3(0.075, 1.335, -0.069), Vector3(0.02, 0.014, 0.008), Color.WHITE)
			box(glow, rig, cb, Vector3(0.105, 1.335, -0.069), Vector3(0.018, 0.014, 0.008), Color.WHITE)
			box(glow, rig, cb, Vector3(0.132, 1.312, -0.069), Vector3(0.014, 0.012, 0.008), Color.WHITE)
			limb(detail, rig, cb, Vector3(-0.10, 1.48, 0.21), Vector3(-0.10, 1.80, 0.24), 0.009, 0.006, 6, GUN)
			box(detail, rig, cb, Vector3(-0.10, 1.815, 0.242), Vector3(0.03, 0.026, 0.03), SUIT_HI)
			box(detail, rig, cb, Vector3(0.0, 1.50, -0.142), Vector3(0.12, 0.035, 0.03), GUN, rb(0.28))


static func _build_clone_arms(rig: CharacterRig, body: SurfaceTool, detail: SurfaceTool, glow: SurfaceTool, plate: Color, plate_hi: Color, plate_sh: Color, plate_dk: Color, mark: Color, mark_dk: Color, heavy: bool, level: int, bulk: float) -> void:
	for side: float in [-1.0, 1.0]:
		var s := "l" if side < 0.0 else "r"
		var x: float = side * 0.22
		var cb := "clav_" + s
		var ub := "uarm_" + s
		var fb := "farm_" + s
		var hb := "hand_" + s
		# --- Schulter (clav): Schulterschale mit Rand und Truppstreifen ------------
		ball(body, rig, cb, Vector3(side * 0.25, 1.46, 0.0), 0.108 * (1.06 if heavy else 1.0), plate, Vector3(1.0, 0.95, 1.06), 10, 6)
		box(body, rig, cb, Vector3(side * 0.295, 1.40, 0.0), Vector3(0.065, 0.07, 0.19), plate_sh, rb(0.0, 0.0, side * -0.22))
		box(detail, rig, cb, Vector3(side * 0.252, 1.505, 0.0), Vector3(0.10, 0.032, 0.17), mark, rb(0.0, 0.0, side * -0.20))
		if heavy:
			if side > 0.0:
				# Große orangefarbene Schulterplatte (rechte Schulter, 212th)
				box(body, rig, cb, Vector3(0.285, 1.525, 0.0), Vector3(0.205, 0.06, 0.27), ORANGE, rb(0.0, 0.0, -0.26))
				box(body, rig, cb, Vector3(0.335, 1.445, 0.0), Vector3(0.17, 0.055, 0.25), ORANGE_DK, rb(0.0, 0.0, -0.48))
				box(detail, rig, cb, Vector3(0.375, 1.405, 0.0), Vector3(0.022, 0.06, 0.235), plate_hi, rb(0.0, 0.0, -0.50))
				box(detail, rig, cb, Vector3(0.25, 1.558, 0.0), Vector3(0.10, 0.02, 0.20), plate_hi, rb(0.0, 0.0, -0.20))
			else:
				box(body, rig, cb, Vector3(-0.29, 1.50, 0.0), Vector3(0.13, 0.05, 0.21), plate, rb(0.0, 0.0, 0.34))
		else:
			if level >= 3:
				# Veteranen-Schulterschutz links (Stufe 3)
				box(body, rig, cb, Vector3(-0.285, 1.505, 0.0), Vector3(0.14, 0.045, 0.21), plate_hi, rb(0.0, 0.0, 0.34))
				box(detail, rig, cb, Vector3(-0.33, 1.475, 0.0), Vector3(0.02, 0.045, 0.20), mark, rb(0.0, 0.0, 0.34))
		# --- Oberarm (uarm) ----------------------------------------------------------
		limb(body, rig, ub, Vector3(x, 1.43, 0.0), Vector3(x, 1.18, 0.0), 0.066 * bulk, 0.058 * bulk, 8, SUIT)
		limb(body, rig, ub, Vector3(x, 1.405, 0.0), Vector3(x, 1.25, 0.0), 0.081 * bulk, 0.073 * bulk, 8, plate)
		box(body, rig, ub, Vector3(x + side * 0.066 * bulk, 1.325, 0.0), Vector3(0.036, 0.155, 0.105), plate_sh)
		limb(detail, rig, ub, Vector3(x, 1.295, 0.0), Vector3(x, 1.262, 0.0), 0.084 * bulk, 0.083 * bulk, 8, mark)
		# --- Ellbogen + Unterarm (farm) ---------------------------------------------
		ball(body, rig, fb, Vector3(x, 1.16, 0.0), 0.064 * bulk, SUIT, Vector3.ONE, 8, 5)
		limb(body, rig, fb, Vector3(x, 1.145, 0.0), Vector3(x, 0.915, 0.0), 0.072 * bulk, 0.061 * bulk, 8, plate)
		box(body, rig, fb, Vector3(x + side * 0.054 * bulk, 1.03, 0.0), Vector3(0.036, 0.175, 0.10), plate_sh)
		limb(detail, rig, fb, Vector3(x, 0.98, 0.0), Vector3(x, 0.95, 0.0), 0.067 * bulk, 0.066 * bulk, 8, mark_dk)
		limb(detail, rig, fb, Vector3(x, 0.925, 0.0), Vector3(x, 0.885, 0.0), 0.056, 0.054, 8, SUIT)
		if heavy:
			# Armcomputer am linken Unterarm, Zusatzplatte rechts
			if side < 0.0:
				box(detail, rig, fb, Vector3(x - 0.045, 1.03, -0.06), Vector3(0.055, 0.12, 0.08), GUN, rb(0.0, 0.0, 0.12))
				box(glow, rig, fb, Vector3(x - 0.072, 1.055, -0.062), Vector3(0.012, 0.03, 0.045), Color.WHITE)
				box(detail, rig, fb, Vector3(x - 0.072, 1.005, -0.062), Vector3(0.014, 0.022, 0.05), STEEL)
			else:
				box(body, rig, fb, Vector3(x + 0.056, 1.03, -0.03), Vector3(0.04, 0.14, 0.07), plate_sh)
		elif level >= 2:
			# Zusatzpanzer am Unterarm
			box(body, rig, fb, Vector3(x + side * 0.035, 1.055, -0.058), Vector3(0.075, 0.09, 0.04), plate_sh, rb(0.0, 0.0, side * 0.10))
		# --- Handschuh (hand) --------------------------------------------------------
		box(body, rig, hb, Vector3(x, 0.842, -0.005), Vector3(0.082, 0.105, 0.095), SUIT_HI)
		box(body, rig, hb, Vector3(x, 0.878, -0.040), Vector3(0.084, 0.034, 0.05), plate_sh)
		box(detail, rig, hb, Vector3(x + side * 0.02, 0.80, -0.02), Vector3(0.03, 0.06, 0.07), SUIT)
		box(detail, rig, hb, Vector3(x - side * 0.045, 0.845, -0.03), Vector3(0.03, 0.055, 0.045), SUIT, rb(0.3, 0.0, 0.0))


static func _build_clone_helmet(rig: CharacterRig, body: SurfaceTool, detail: SurfaceTool, glow: SurfaceTool, plate: Color, plate_hi: Color, plate_sh: Color, plate_dk: Color, mark: Color, mark_dk: Color, heavy: bool, level: int, variant: int) -> void:
	var hb := "head"
	# --- Helmdom (Phase II) --------------------------------------------------------
	ball(body, rig, hb, Vector3(0.0, 1.762, 0.008), 0.150, plate_hi if heavy else plate, Vector3(0.98, 1.04, 1.07), 12, 8)
	box(body, rig, hb, Vector3(0.0, 1.80, 0.02), Vector3(0.25, 0.11, 0.235), plate, rb(0.06))
	# Scheitelkamm mit Truppfarbe
	box(body, rig, hb, Vector3(0.0, 1.905, 0.015), Vector3(0.04, 0.055, 0.235), plate_hi, rb(0.05))
	box(detail, rig, hb, Vector3(0.0, 1.936, 0.012), Vector3(0.024, 0.022, 0.17), mark, rb(0.05))
	# Braue (vorgezogen) und Schläfenplatten
	box(body, rig, hb, Vector3(0.0, 1.782, -0.135), Vector3(0.275, 0.052, 0.07), plate_hi, rb(0.24))
	for side: float in [-1.0, 1.0]:
		box(body, rig, hb, Vector3(side * 0.112, 1.755, -0.075), Vector3(0.06, 0.085, 0.10), plate, rb(0.0, side * 0.30, 0.0))
		box(detail, rig, hb, Vector3(side * 0.136, 1.797, -0.098), Vector3(0.07, 0.026, 0.03), mark if not heavy else mark, rb(0.22, side * 0.30, 0.0))
	# T-Visor: schwarzes Augenschlitzband + senkrechter Steg + Wangenwinkel
	box(detail, rig, hb, Vector3(0.0, 1.737, -0.153), Vector3(0.22, 0.058, 0.03), GLASS, rb(0.08))
	box(detail, rig, hb, Vector3(0.0, 1.683, -0.152), Vector3(0.05, 0.085, 0.03), GLASS)
	for side: float in [-1.0, 1.0]:
		box(detail, rig, hb, Vector3(side * 0.102, 1.741, -0.132), Vector3(0.05, 0.07, 0.045), GLASS, rb(0.0, side * 0.42, 0.0))
		box(detail, rig, hb, Vector3(side * 0.075, 1.699, -0.15), Vector3(0.034, 0.05, 0.03), GLASS, rb(0.0, 0.0, side * -0.5))
	# Wangenplatten mit Lüftungsschlitzen und Atemfiltern
	for side: float in [-1.0, 1.0]:
		box(body, rig, hb, Vector3(side * 0.098, 1.688, -0.092), Vector3(0.062, 0.10, 0.095), plate, rb(0.0, side * 0.20, side * -0.08))
		for k in 2:
			box(detail, rig, hb, Vector3(side * 0.108, 1.712 - 0.026 * float(k), -0.118), Vector3(0.042, 0.012, 0.03), GUN, rb(0.0, 0.36 * side, 0.0))
		limb(detail, rig, hb, Vector3(side * 0.052, 1.651, -0.128), Vector3(side * 0.052, 1.638, -0.148), 0.022, 0.022, 8, plate_sh)
		limb(detail, rig, hb, Vector3(side * 0.052, 1.639, -0.147), Vector3(side * 0.052, 1.634, -0.155), 0.015, 0.015, 8, GUN)
	# Mundgitter, Kinnlade, Nackenschutz
	box(detail, rig, hb, Vector3(0.0, 1.665, -0.157), Vector3(0.085, 0.052, 0.03), GUN)
	for k in 3:
		box(detail, rig, hb, Vector3(-0.026 + 0.026 * float(k), 1.665, -0.173), Vector3(0.012, 0.04, 0.012), GUN_HI)
	box(body, rig, hb, Vector3(0.0, 1.648, -0.10), Vector3(0.20, 0.075, 0.115), plate, rb(-0.22))
	box(body, rig, hb, Vector3(0.0, 1.628, -0.128), Vector3(0.135, 0.05, 0.06), plate_sh, rb(-0.30))
	box(body, rig, hb, Vector3(0.0, 1.672, 0.108), Vector3(0.215, 0.11, 0.06), plate_sh, rb(-0.12))
	# Ohrenkapseln
	for side: float in [-1.0, 1.0]:
		limb(detail, rig, hb, Vector3(side * 0.138, 1.752, 0.0), Vector3(side * 0.166, 1.752, 0.0), 0.05, 0.046, 10, plate_sh)
		limb(detail, rig, hb, Vector3(side * 0.166, 1.752, 0.0), Vector3(side * 0.175, 1.752, 0.0), 0.024, 0.02, 8, GUN)
	# Helm-Markierungen: 501st blaue Streifen / 212th orange Mittelstreifen + Kommandanten-Variante
	if heavy:
		box(detail, rig, hb, Vector3(0.0, 1.868, -0.088), Vector3(0.07, 0.035, 0.10), mark, rb(0.40))
		box(detail, rig, hb, Vector3(0.0, 1.86, 0.108), Vector3(0.062, 0.045, 0.10), mark, rb(-0.30))
		for side: float in [-1.0, 1.0]:
			box(detail, rig, hb, Vector3(side * 0.132, 1.665, -0.105), Vector3(0.026, 0.07, 0.035), mark, rb(0.0, 0.0, side * -0.4))
	else:
		box(detail, rig, hb, Vector3(0.0, 1.868, -0.088), Vector3(0.052, 0.032, 0.095), mark, rb(0.40))
		for side: float in [-1.0, 1.0]:
			box(detail, rig, hb, Vector3(side * 0.090, 1.862, 0.045), Vector3(0.055, 0.03, 0.13), mark, rb(0.0, side * 0.2, side * -0.55))
			if variant == 1:
				# Zweiter Klon: zusätzlicher Querstreifen auf der Schläfe
				box(detail, rig, hb, Vector3(side * 0.143, 1.80, 0.028), Vector3(0.03, 0.028, 0.085), mark, rb(0.0, 0.0, side * -0.2))
	# Makrofernglas / Sensor (212th links am Helm, 501st-Veteran ab Stufe 3 rechts)
	if heavy:
		box(detail, rig, hb, Vector3(-0.142, 1.80, -0.038), Vector3(0.052, 0.05, 0.12), GUN, rb(0.0, 0.0, 0.10))
		box(detail, rig, hb, Vector3(-0.146, 1.80, -0.105), Vector3(0.04, 0.04, 0.028), GUN_HI)
		box(glow, rig, hb, Vector3(-0.146, 1.80, -0.121), Vector3(0.022, 0.022, 0.008), Color.WHITE)
		limb(detail, rig, hb, Vector3(-0.125, 1.80, 0.02), Vector3(-0.135, 1.775, 0.05), 0.016, 0.016, 6, GUN)
		if level >= 2:
			# Stufe 2: Ausleger mit zweiter Optik und Helmantenne
			box(detail, rig, hb, Vector3(-0.158, 1.845, -0.03), Vector3(0.03, 0.085, 0.05), GUN)
			box(glow, rig, hb, Vector3(-0.16, 1.862, -0.058), Vector3(0.016, 0.016, 0.012), Color.WHITE)
			limb(detail, rig, hb, Vector3(0.15, 1.80, 0.05), Vector3(0.165, 1.95, 0.075), 0.006, 0.004, 5, GUN)
		if level >= 3:
			# Stufe 3: verstärkter Helmkamm, Nackenschild und Zielbalken
			box(body, rig, hb, Vector3(0.0, 1.925, 0.03), Vector3(0.055, 0.035, 0.16), plate_hi, rb(0.05))
			box(body, rig, hb, Vector3(0.0, 1.655, 0.142), Vector3(0.24, 0.10, 0.05), plate_sh, rb(-0.20))
			box(detail, rig, hb, Vector3(0.0, 1.81, -0.152), Vector3(0.18, 0.022, 0.03), ORANGE_DK, rb(0.24))
	elif level >= 3:
		box(detail, rig, hb, Vector3(0.148, 1.785, -0.02), Vector3(0.04, 0.11, 0.05), GUN)
		box(detail, rig, hb, Vector3(0.155, 1.835, -0.03), Vector3(0.035, 0.035, 0.085), GUN_HI)
		box(glow, rig, hb, Vector3(0.172, 1.835, -0.072), Vector3(0.012, 0.02, 0.02), Color.WHITE)


# =====================================================================================
#  ANAKIN SKYWALKER
# =====================================================================================

static func build_anakin(rig: CharacterRig, body: SurfaceTool, detail: SurfaceTool, skin: SurfaceTool, glow: SurfaceTool, level: int) -> void:
	# Stofffarben (jedi_cloth läuft mit linearen Farbwerten – dunkle Zahlen = sichtbare Robe).
	# Runde 10: Robe/Tunika leicht aufgehellt, damit Anakin im hellen Schneelicht nicht
	# zur schwarzen Silhouette wird und Falten/Seite der Tunika lesbar bleiben.
	var robe := Color(0.155, 0.105, 0.065)
	var robe_dk := Color(0.085, 0.058, 0.038)
	var robe_hi := Color(0.23, 0.16, 0.10)
	var tunic := Color(0.31, 0.225, 0.135)
	var tunic_hi := Color(0.42, 0.31, 0.19)
	var tunic_dk := Color(0.16, 0.115, 0.07)
	var tabard := Color(0.25, 0.18, 0.105)
	var tabard_hi := Color(0.38, 0.27, 0.16)
	var pants := Color(0.075, 0.066, 0.064)
	var pants_hi := Color(0.105, 0.094, 0.088)
	var boots := Color(0.095, 0.062, 0.04)
	# Leder/Stahl/Haut (sRGB-Materialien)
	var leather := Color(0.42, 0.28, 0.16)
	var leather_dk := Color(0.20, 0.13, 0.075)
	var leather_hi := Color(0.56, 0.40, 0.24)
	var steel := Color(0.60, 0.63, 0.68)
	var steel_dk := Color(0.30, 0.32, 0.37)
	var gold := Color(0.74, 0.58, 0.26)
	var glove := Color(0.07, 0.07, 0.085)
	var sk := Color(0.86, 0.64, 0.51)
	var sk_sh := Color(0.70, 0.48, 0.37)
	var hair := Color(0.20, 0.13, 0.075)
	var hair_hi := Color(0.32, 0.215, 0.125)
	_build_anakin_legs(rig, body, detail, pants, pants_hi, boots, leather, leather_dk, leather_hi, steel)
	_build_anakin_pelvis(rig, body, detail, glow, pants, tunic, robe, robe_dk, tabard, tabard_hi, leather, leather_dk, leather_hi, steel, gold, level)
	_build_anakin_torso(rig, body, detail, glow, tunic, tunic_hi, tunic_dk, robe, robe_dk, robe_hi, tabard, tabard_hi, leather, leather_dk, steel, steel_dk, gold, level)
	_build_anakin_arms(rig, skin, body, detail, glow, sk, tunic, tunic_hi, robe, leather, leather_dk, glove, steel, steel_dk, gold, level)
	_build_anakin_head(rig, skin, sk, sk_sh, hair, hair_hi, level)


static func _build_anakin_legs(rig: CharacterRig, body: SurfaceTool, detail: SurfaceTool, pants: Color, pants_hi: Color, boots: Color, leather: Color, leather_dk: Color, leather_hi: Color, steel: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var s := "l" if side < 0.0 else "r"
		var x: float = side * 0.10
		var tb := "thigh_" + s
		# Oberschenkel: Hose mit Falten, Lederschlaufe und Beintasche rechts
		limb(body, rig, tb, Vector3(x, 0.91, 0.0), Vector3(x, 0.52, 0.008), 0.096, 0.076, 8, pants)
		box(body, rig, tb, Vector3(x, 0.80, 0.0), Vector3(0.17, 0.11, 0.175), pants_hi)
		box(body, rig, tb, Vector3(x, 0.615, 0.0), Vector3(0.155, 0.10, 0.16), pants_hi)
		box(detail, rig, tb, Vector3(x, 0.535, 0.0), Vector3(0.168, 0.036, 0.168), leather_dk)
		if side > 0.0:
			limb(detail, rig, tb, Vector3(x, 0.77, 0.0), Vector3(x, 0.735, 0.0), 0.099, 0.099, 8, leather)
			box(detail, rig, tb, Vector3(x + 0.052, 0.715, -0.03), Vector3(0.055, 0.115, 0.09), leather_dk)
			box(detail, rig, tb, Vector3(x + 0.052, 0.762, -0.03), Vector3(0.06, 0.03, 0.095), leather)
		else:
			limb(detail, rig, tb, Vector3(x, 0.73, 0.0), Vector3(x, 0.70, 0.0), 0.097, 0.096, 8, leather_dk)
		# Knie und Stiefel (shin)
		var sb := "shin_" + s
		ball(body, rig, sb, Vector3(x, 0.485, -0.005), 0.078, pants, Vector3.ONE, 8, 5)
		box(detail, rig, sb, Vector3(x, 0.495, -0.066), Vector3(0.11, 0.135, 0.06), leather_dk, rb(0.12))
		box(detail, rig, sb, Vector3(x, 0.505, -0.10), Vector3(0.07, 0.07, 0.025), leather, rb(0.12))
		limb(body, rig, sb, Vector3(x, 0.455, 0.008), Vector3(x, 0.13, 0.012), 0.094, 0.076, 8, boots)
		box(body, rig, sb, Vector3(x, 0.455, 0.006), Vector3(0.185, 0.065, 0.185), boots)
		box(body, rig, sb, Vector3(x, 0.425, 0.006), Vector3(0.175, 0.022, 0.178), leather, rb(0.0))
		# Schienbeinleder mit Schnallen
		box(detail, rig, sb, Vector3(x, 0.29, -0.076), Vector3(0.095, 0.25, 0.035), leather, rb(0.06))
		for k in 3:
			box(detail, rig, sb, Vector3(x, 0.205 + 0.07 * float(k), -0.094), Vector3(0.10, 0.016, 0.024), steel)
		box(detail, rig, sb, Vector3(x, 0.20, 0.085), Vector3(0.085, 0.16, 0.035), leather_dk, rb(-0.10))
		# Stiefel (foot) mit Zehenkappe, Spannriemen und Sohle
		var fb := "foot_" + s
		box(body, rig, fb, Vector3(x, 0.05, -0.03), Vector3(0.14, 0.09, 0.235), boots)
		box(body, rig, fb, Vector3(x, 0.045, -0.162), Vector3(0.146, 0.078, 0.105), boots, rb(-0.08))
		box(detail, rig, fb, Vector3(x, 0.10, -0.115), Vector3(0.06, 0.035, 0.06), leather_hi, rb(-0.45))
		box(detail, rig, fb, Vector3(x, 0.10, -0.035), Vector3(0.148, 0.028, 0.03), leather, rb(0.10))
		box(detail, rig, fb, Vector3(x, 0.011, -0.045), Vector3(0.15, 0.026, 0.295), Color(0.04, 0.035, 0.03))
		box(body, rig, fb, Vector3(x, 0.078, 0.082), Vector3(0.12, 0.075, 0.05), boots)


static func _build_anakin_pelvis(rig: CharacterRig, body: SurfaceTool, detail: SurfaceTool, glow: SurfaceTool, pants: Color, tunic: Color, robe: Color, robe_dk: Color, tabard: Color, tabard_hi: Color, leather: Color, leather_dk: Color, leather_hi: Color, steel: Color, gold: Color, level: int) -> void:
	var pb := "pelvis"
	box(body, rig, pb, Vector3(0.0, 0.945, 0.0), Vector3(0.32, 0.16, 0.205), pants)
	box(body, rig, pb, Vector3(0.0, 1.0, 0.0), Vector3(0.35, 0.115, 0.225), tunic)
	# Tabarde: vorn (lang, mit hellem Saum), seitlich, hinten
	box(body, rig, pb, Vector3(0.0, 0.72, -0.128), Vector3(0.195, 0.60, 0.036), tabard, rb(-0.045))
	box(body, rig, pb, Vector3(0.0, 0.44, -0.141), Vector3(0.20, 0.075, 0.042), tabard_hi, rb(-0.045))
	box(detail, rig, pb, Vector3(0.0, 0.72, -0.148), Vector3(0.03, 0.52, 0.014), leather_dk, rb(-0.045))
	for side: float in [-1.0, 1.0]:
		box(body, rig, pb, Vector3(side * 0.175, 0.75, -0.02), Vector3(0.042, 0.48, 0.205), tabard, rb(0.0, 0.0, side * 0.07))
		box(body, rig, pb, Vector3(side * 0.19, 0.525, -0.02), Vector3(0.046, 0.06, 0.205), tabard_hi, rb(0.0, 0.0, side * 0.07))
	box(body, rig, pb, Vector3(0.0, 0.80, 0.122), Vector3(0.25, 0.34, 0.038), tabard, rb(0.05))
	box(body, rig, pb, Vector3(0.0, 0.645, 0.133), Vector3(0.252, 0.055, 0.042), tabard_hi, rb(0.05))
	# Gürtel mit großer Schnalle, Taschen und Ausrüstung
	box(detail, rig, pb, Vector3(0.0, 1.04, 0.0), Vector3(0.365, 0.062, 0.24), leather_dk)
	box(detail, rig, pb, Vector3(0.0, 1.04, -0.127), Vector3(0.085, 0.06, 0.028), steel)
	box(detail, rig, pb, Vector3(0.0, 1.04, -0.143), Vector3(0.05, 0.038, 0.014), gold)
	for side: float in [-1.0, 1.0]:
		# Große Seitentaschen mit Klappe (Ledertasche für Werkzeug/Ersatzteile)
		box(detail, rig, pb, Vector3(side * 0.155, 0.985, -0.092), Vector3(0.082, 0.115, 0.06), leather)
		box(detail, rig, pb, Vector3(side * 0.155, 1.03, -0.098), Vector3(0.088, 0.035, 0.066), leather_dk)
		box(detail, rig, pb, Vector3(side * 0.155, 1.0, -0.125), Vector3(0.024, 0.024, 0.012), gold)
		# Rückentaschen
		box(detail, rig, pb, Vector3(side * 0.10, 0.99, 0.128), Vector3(0.09, 0.10, 0.05), leather_dk)
		box(detail, rig, pb, Vector3(side * 0.10, 1.03, 0.131), Vector3(0.094, 0.028, 0.054), leather)
	# Kommunikator + Lichtschwert-Kristallbehälter (glüht ab Stufe 3)
	box(detail, rig, pb, Vector3(-0.13, 1.04, 0.10), Vector3(0.06, 0.05, 0.075), steel, rb(0.0, 0.4, 0.0))
	_b(rig, pb)
	HothGeometry.add_box_basis(glow, Vector3(-0.134, 1.04, 0.126), Vector3(0.022, 0.016, 0.01), Color.WHITE, rb(0.0, 0.4, 0.0))
	if level >= 3:
		box(detail, rig, pb, Vector3(0.115, 1.025, 0.128), Vector3(0.045, 0.085, 0.04), gold)
		box(glow, rig, pb, Vector3(0.115, 1.045, 0.139), Vector3(0.022, 0.042, 0.012), Color.WHITE)
	else:
		box(detail, rig, pb, Vector3(0.115, 1.03, 0.126), Vector3(0.048, 0.075, 0.04), steel.darkened(0.35))


static func _build_anakin_torso(rig: CharacterRig, body: SurfaceTool, detail: SurfaceTool, glow: SurfaceTool, tunic: Color, tunic_hi: Color, tunic_dk: Color, robe: Color, robe_dk: Color, robe_hi: Color, tabard: Color, tabard_hi: Color, leather: Color, leather_dk: Color, steel: Color, steel_dk: Color, gold: Color, level: int) -> void:
	# --- Bauch (spine): Tunika mit gewickeltem Schärpenband ------------------------
	var sb := "spine"
	box(body, rig, sb, Vector3(0.0, 1.125, 0.0), Vector3(0.32, 0.14, 0.20), tunic)
	box(body, rig, sb, Vector3(0.0, 1.10, 0.0), Vector3(0.335, 0.07, 0.22), tabard, rb(0.0, 0.0, 0.08))
	box(body, rig, sb, Vector3(0.0, 1.065, 0.0), Vector3(0.345, 0.045, 0.23), tabard_hi, rb(0.0, 0.0, -0.06))
	box(detail, rig, sb, Vector3(0.0, 1.10, -0.104), Vector3(0.055, 0.12, 0.03), leather_dk, rb(0.0, 0.0, 0.35))
	box(detail, rig, sb, Vector3(0.0, 1.10, -0.121), Vector3(0.04, 0.045, 0.014), gold, rb(0.0, 0.0, 0.35))
	# --- Brustkorb (chest): Tunika, Revers, Robenmantel, Kragen --------------------
	var cb := "chest"
	box(body, rig, cb, Vector3(0.0, 1.36, 0.0), Vector3(0.385, 0.30, 0.225), tunic)
	box(body, rig, cb, Vector3(0.0, 1.455, 0.0), Vector3(0.42, 0.12, 0.24), tunic_hi, rb(0.04))
	# Dunkler Innenteil des V-Ausschnitts + gekreuzte Reversbahnen
	box(body, rig, cb, Vector3(0.0, 1.36, -0.114), Vector3(0.15, 0.27, 0.03), robe_dk)
	box(body, rig, cb, Vector3(-0.072, 1.395, -0.13), Vector3(0.062, 0.30, 0.035), tabard_hi, rb(0.0, 0.0, -0.14))
	box(body, rig, cb, Vector3(0.072, 1.395, -0.128), Vector3(0.062, 0.30, 0.035), tabard_hi, rb(0.0, 0.0, 0.14))
	box(body, rig, cb, Vector3(0.0, 1.485, -0.115), Vector3(0.20, 0.05, 0.04), tunic_dk, rb(0.20))
	# Robenmantel über den Schultern + Kragen (hochgeschlagen)
	box(body, rig, cb, Vector3(0.0, 1.515, 0.02), Vector3(0.54, 0.085, 0.30), robe, rb(0.05))
	for side: float in [-1.0, 1.0]:
		box(body, rig, cb, Vector3(side * 0.255, 1.50, 0.01), Vector3(0.16, 0.075, 0.29), robe_hi, rb(0.04, 0.0, -side * 0.30))
		box(body, rig, cb, Vector3(side * 0.275, 1.45, 0.02), Vector3(0.075, 0.14, 0.27), robe, rb(0.0, 0.0, -side * 0.10))
		# Offene Robenvorderkanten neben der Tunika
		box(body, rig, cb, Vector3(side * 0.192, 1.36, -0.092), Vector3(0.062, 0.30, 0.06), robe, rb(0.0, 0.0, side * 0.05))
		# Schulterkugel der Tunika unter dem Robenmantel
		ball(body, rig, cb, Vector3(side * 0.215, 1.45, 0.0), 0.088, tunic_hi, Vector3(1.0, 0.9, 1.0), 8, 5)
	# Stehkragen mit hellem Innenfutter
	box(body, rig, cb, Vector3(0.0, 1.555, 0.075), Vector3(0.24, 0.115, 0.085), robe, rb(-0.32))
	box(body, rig, cb, Vector3(0.0, 1.575, 0.02), Vector3(0.20, 0.075, 0.10), robe_hi, rb(-0.15))
	box(body, rig, cb, Vector3(0.0, 1.52, -0.108), Vector3(0.11, 0.05, 0.035), robe_hi, rb(0.30))
	# Rückenteil der Robe (Grundlage für den Umhang)
	box(body, rig, cb, Vector3(0.0, 1.39, 0.132), Vector3(0.42, 0.30, 0.05), robe)
	box(body, rig, cb, Vector3(0.0, 1.50, 0.125), Vector3(0.34, 0.08, 0.06), robe_hi, rb(-0.15))
	# --- Stufe 2: voller Umhang an zwei Umhang-Knochen (cape_l/cape_r) ------------
	if level >= 2:
		for side: float in [-1.0, 1.0]:
			var bone := "cape_l" if side < 0.0 else "cape_r"
			var cx: float = side * 0.125
			# Hauptbahn des Umhangs (breit, in Faltenbahnen unterteilt)
			box(body, rig, bone, Vector3(cx, 1.015, 0.185), Vector3(0.255, 1.02, 0.042), robe, rb(0.055))
			box(body, rig, bone, Vector3(cx, 1.015, 0.205), Vector3(0.07, 1.0, 0.03), robe_dk, rb(0.055))
			box(body, rig, bone, Vector3(cx + side * 0.095, 1.02, 0.195), Vector3(0.05, 0.96, 0.032), robe_hi, rb(0.055))
			# Saum mit heller Kante
			box(body, rig, bone, Vector3(cx, 0.505, 0.24), Vector3(0.26, 0.085, 0.045), robe_hi, rb(0.085))
			box(body, rig, bone, Vector3(cx, 0.47, 0.248), Vector3(0.262, 0.03, 0.04), tabard_hi, rb(0.085))
			# Seitliche Mantelbahn (schmal, hinter der Schulter – lässt Tunika und Arme frei)
			box(body, rig, bone, Vector3(side * 0.252, 1.22, 0.135), Vector3(0.05, 0.46, 0.17), robe, rb(0.0, 0.0, -side * 0.07))
			box(body, rig, bone, Vector3(side * 0.278, 1.22, 0.135), Vector3(0.025, 0.42, 0.155), robe_dk, rb(0.0, 0.0, -side * 0.07))
	# --- Stufe 3: „Auserwählter“ – Schulterplatten, Brustspange, Kristall ---------
	if level >= 3:
		for side: float in [-1.0, 1.0]:
			box(detail, rig, cb, Vector3(side * 0.265, 1.535, -0.01), Vector3(0.18, 0.05, 0.29), steel, rb(0.03, 0.0, -side * 0.30))
			box(detail, rig, cb, Vector3(side * 0.305, 1.49, -0.01), Vector3(0.15, 0.045, 0.265), steel_dk, rb(0.03, 0.0, -side * 0.46))
			box(detail, rig, cb, Vector3(side * 0.275, 1.558, -0.01), Vector3(0.05, 0.022, 0.27), gold, rb(0.03, 0.0, -side * 0.30))
			# Brustkante aus Stahl mit Goldniet
			box(detail, rig, cb, Vector3(side * 0.10, 1.40, -0.15), Vector3(0.035, 0.24, 0.035), steel, rb(0.0, side * -0.10, 0.0))
			box(detail, rig, cb, Vector3(side * 0.10, 1.515, -0.132), Vector3(0.045, 0.035, 0.04), gold, rb(0.28))
		# Große Mantelschließe mit blauem Kyber-Kristall (leuchtet)
		box(detail, rig, cb, Vector3(0.0, 1.42, -0.158), Vector3(0.115, 0.10, 0.04), steel, rb(0.05))
		box(detail, rig, cb, Vector3(0.0, 1.42, -0.18), Vector3(0.07, 0.06, 0.022), steel_dk, rb(0.05))
		box(glow, rig, cb, Vector3(0.0, 1.42, -0.194), Vector3(0.038, 0.038, 0.014), Color.WHITE, rb(0.05))
		box(detail, rig, cb, Vector3(0.0, 1.50, -0.136), Vector3(0.26, 0.03, 0.035), steel, rb(0.28))
		box(detail, rig, cb, Vector3(0.0, 1.325, -0.118), Vector3(0.22, 0.035, 0.045), steel_dk, rb(0.0))
	elif level == 1:
		# Stufe 1: schlichter Stoffmantel ohne großen Umhang, nur kurze Schulterklappe
		box(body, rig, cb, Vector3(0.0, 1.47, 0.152), Vector3(0.36, 0.14, 0.04), robe_hi, rb(0.10))


static func _build_anakin_arms(rig: CharacterRig, skin: SurfaceTool, body: SurfaceTool, detail: SurfaceTool, glow: SurfaceTool, sk: Color, tunic: Color, tunic_hi: Color, robe: Color, leather: Color, leather_dk: Color, glove: Color, steel: Color, steel_dk: Color, gold: Color, level: int) -> void:
	for side: float in [-1.0, 1.0]:
		var s := "l" if side < 0.0 else "r"
		var x: float = side * 0.22
		var cb := "clav_" + s
		var ub := "uarm_" + s
		var fb := "farm_" + s
		var hb := "hand_" + s
		# Schulter (clav): Robenklappe über der Schulter
		ball(body, rig, cb, Vector3(side * 0.245, 1.455, 0.0), 0.098, robe, Vector3(1.05, 0.88, 1.05), 8, 5)
		box(body, rig, cb, Vector3(side * 0.275, 1.43, 0.0), Vector3(0.09, 0.06, 0.21), robe, rb(0.0, 0.0, side * -0.45))
		# Oberarm (uarm): weiter Ärmel
		limb(body, rig, ub, Vector3(x, 1.44, 0.0), Vector3(x, 1.17, 0.0), 0.080, 0.070, 8, tunic)
		limb(body, rig, ub, Vector3(x, 1.17, 0.0), Vector3(x, 1.02, 0.0), 0.070, 0.062, 8, tunic)
		box(body, rig, ub, Vector3(x + side * 0.05, 1.30, 0.0), Vector3(0.03, 0.17, 0.09), tunic_hi, rb(0.0, 0.0, side * -0.08))
		# --- Unterarm (farm) --------------------------------------------------------
		if side > 0.0:
			# Mechanischer rechter Arm: Ärmel endet am Ellbogen, Prothese mit Segmenten
			ball(detail, rig, fb, Vector3(x, 1.16, 0.0), 0.066, steel_dk, Vector3(1.0, 0.95, 1.0), 8, 5)
			limb(detail, rig, fb, Vector3(x, 1.14, 0.0), Vector3(x, 1.01, 0.0), 0.062, 0.056, 8, steel)
			limb(detail, rig, fb, Vector3(x, 1.055, 0.0), Vector3(x, 1.035, 0.0), 0.064, 0.064, 8, steel_dk)
			limb(detail, rig, fb, Vector3(x, 1.01, 0.0), Vector3(x, 0.905, 0.0), 0.056, 0.047, 8, steel)
			limb(detail, rig, fb, Vector3(x, 0.955, 0.0), Vector3(x, 0.935, 0.0), 0.056, 0.055, 8, steel_dk)
			box(detail, rig, fb, Vector3(x + 0.052, 1.08, 0.0), Vector3(0.026, 0.16, 0.05), steel_dk)
			limb(detail, rig, fb, Vector3(x + 0.048, 1.05, 0.03), Vector3(x + 0.048, 0.97, 0.035), 0.014, 0.014, 6, gold)
			if level >= 3:
				# Verstärkte Gold-/Stahlschiene und Kontrolllicht an der Prothese
				box(detail, rig, fb, Vector3(x + 0.058, 1.045, -0.02), Vector3(0.022, 0.085, 0.075), steel, rb(0.0, 0.0, 0.06))
				box(detail, rig, fb, Vector3(x + 0.07, 1.065, -0.02), Vector3(0.012, 0.035, 0.045), gold)
				box(glow, rig, fb, Vector3(x + 0.07, 1.025, -0.02), Vector3(0.01, 0.018, 0.024), Color.WHITE)
			else:
				box(detail, rig, fb, Vector3(x + 0.054, 1.04, -0.015), Vector3(0.03, 0.07, 0.06), steel_dk)
			# Handschuh mit Stahlknöcheln
			box(detail, rig, hb, Vector3(x, 0.842, -0.005), Vector3(0.084, 0.105, 0.098), glove)
			box(detail, rig, hb, Vector3(x, 0.878, -0.045), Vector3(0.086, 0.034, 0.045), steel)
			box(detail, rig, hb, Vector3(x + 0.02, 0.80, -0.02), Vector3(0.03, 0.06, 0.07), steel_dk)
			box(detail, rig, hb, Vector3(x - 0.045, 0.845, -0.03), Vector3(0.032, 0.058, 0.048), glove, rb(0.3, 0.0, 0.0))
		else:
			# Linker Arm: Ärmel bis zum Handgelenk, Lederstulpe, Fingerhandschuh
			ball(skin, rig, fb, Vector3(x, 1.16, 0.0), 0.064, tunic, Vector3.ONE, 8, 5)
			limb(body, rig, fb, Vector3(x, 1.15, 0.0), Vector3(x, 0.985, 0.0), 0.072, 0.064, 8, tunic)
			limb(detail, rig, fb, Vector3(x, 0.985, 0.0), Vector3(x, 0.905, 0.0), 0.068, 0.060, 8, leather)
			limb(detail, rig, fb, Vector3(x, 0.95, 0.0), Vector3(x, 0.93, 0.0), 0.071, 0.070, 8, leather_dk)
			# Kleine Stechuhr am linken Handgelenk (grünes/oranges Leuchten entfällt – dezent)
			box(detail, rig, fb, Vector3(x - 0.046, 0.955, -0.03), Vector3(0.03, 0.05, 0.05), steel_dk)
			box(detail, rig, fb, Vector3(x - 0.06, 0.962, -0.03), Vector3(0.012, 0.028, 0.03), steel)
			if level >= 2:
				# Stulpenplatte ab Stufe 2 (Stoff-/Lederwechsel)
				box(detail, rig, fb, Vector3(x - 0.056, 1.04, 0.0), Vector3(0.034, 0.13, 0.085), leather_dk)
				box(detail, rig, fb, Vector3(x - 0.07, 1.06, 0.0), Vector3(0.016, 0.04, 0.06), gold)
			# Handschuh (linke Hand)
			box(detail, rig, hb, Vector3(x, 0.842, -0.005), Vector3(0.082, 0.105, 0.095), glove)
			box(detail, rig, hb, Vector3(x, 0.878, -0.040), Vector3(0.084, 0.034, 0.05), leather)
			box(detail, rig, hb, Vector3(x - 0.05, 0.845, -0.03), Vector3(0.03, 0.055, 0.045), glove, rb(0.3, 0.0, 0.0))


static func _build_anakin_head(rig: CharacterRig, st: SurfaceTool, sk: Color, sk_sh: Color, hair: Color, hair_hi: Color, level: int) -> void:
	var hb := "head"
	# Hals
	limb(st, rig, "neck", Vector3(0.0, 1.49, 0.0), Vector3(0.0, 1.60, 0.0), 0.066, 0.060, 8, sk_sh)
	# Schädel, Kinnbacken, Kinn
	ball(st, rig, hb, Vector3(0.0, 1.71, 0.005), 0.122, sk, Vector3(0.94, 1.10, 1.02), 12, 8)
	box(st, rig, hb, Vector3(0.0, 1.645, -0.038), Vector3(0.155, 0.095, 0.13), sk, rb(0.08))
	box(st, rig, hb, Vector3(0.0, 1.605, -0.075), Vector3(0.095, 0.055, 0.075), sk, rb(0.20))
	box(st, rig, hb, Vector3(0.0, 1.595, -0.10), Vector3(0.06, 0.03, 0.035), sk_sh, rb(0.2))
	# Wangenknochen
	for side: float in [-1.0, 1.0]:
		box(st, rig, hb, Vector3(side * 0.072, 1.69, -0.088), Vector3(0.05, 0.045, 0.045), sk, rb(0.0, side * 0.35, side * 0.2))
		box(st, rig, hb, Vector3(side * 0.118, 1.70, 0.0), Vector3(0.028, 0.062, 0.048), sk_sh)
		# Ohren
		box(st, rig, hb, Vector3(side * 0.121, 1.70, 0.008), Vector3(0.022, 0.055, 0.038), sk)
	# Nase
	box(st, rig, hb, Vector3(0.0, 1.70, -0.122), Vector3(0.032, 0.07, 0.05), sk, rb(0.22))
	box(st, rig, hb, Vector3(0.0, 1.675, -0.142), Vector3(0.042, 0.026, 0.034), sk)
	# Augen mit Brauen (entschlossener Blick)
	for side: float in [-1.0, 1.0]:
		ball(st, rig, hb, Vector3(side * 0.048, 1.720, -0.103), 0.017, Color(0.94, 0.95, 0.96), Vector3(1.05, 0.58, 0.42), 8, 4)
		ball(st, rig, hb, Vector3(side * 0.048, 1.719, -0.111), 0.0095, Color(0.24, 0.42, 0.70), Vector3(1.0, 1.0, 0.42), 6, 3)
		ball(st, rig, hb, Vector3(side * 0.048, 1.719, -0.115), 0.005, Color(0.04, 0.04, 0.06), Vector3(1.0, 1.0, 0.4), 5, 3)
		box(st, rig, hb, Vector3(side * 0.048, 1.731, -0.106), Vector3(0.05, 0.011, 0.032), sk_sh, rb(0.0, 0.0, side * 0.12))
		box(st, rig, hb, Vector3(side * 0.05, 1.744, -0.112), Vector3(0.066, 0.018, 0.026), hair, rb(0.0, side * 0.20, -side * 0.16))
	# Mund
	box(st, rig, hb, Vector3(0.0, 1.628, -0.108), Vector3(0.058, 0.013, 0.022), Color(0.58, 0.32, 0.27))
	box(st, rig, hb, Vector3(0.0, 1.614, -0.104), Vector3(0.05, 0.016, 0.022), sk_sh)
	# Narbe über dem rechten Auge (zwei Segmente: Braue → Wange)
	box(st, rig, hb, Vector3(0.058, 1.762, -0.114), Vector3(0.013, 0.07, 0.02), Color(0.70, 0.42, 0.36), rb(0.0, 0.0, 0.24))
	box(st, rig, hb, Vector3(0.072, 1.702, -0.108), Vector3(0.012, 0.07, 0.02), Color(0.70, 0.42, 0.36), rb(0.0, 0.0, 0.30))
	# --- Haare: volle, seitlich gescheitelte Matte mit Ponysträhnen ----------------
	ball(st, rig, hb, Vector3(0.0, 1.765, 0.025), 0.129, hair, Vector3(1.0, 0.90, 1.05), 10, 7)
	box(st, rig, hb, Vector3(0.0, 1.845, -0.02), Vector3(0.21, 0.06, 0.18), hair_hi, rb(0.10))
	box(st, rig, hb, Vector3(-0.052, 1.805, -0.092), Vector3(0.135, 0.052, 0.075), hair_hi, rb(0.30, 0.0, 0.28))
	box(st, rig, hb, Vector3(0.062, 1.80, -0.085), Vector3(0.105, 0.05, 0.07), hair, rb(0.32, 0.0, -0.26))
	box(st, rig, hb, Vector3(-0.098, 1.765, -0.06), Vector3(0.045, 0.10, 0.09), hair, rb(0.10, 0.0, 0.12))
	box(st, rig, hb, Vector3(0.10, 1.765, -0.055), Vector3(0.045, 0.11, 0.085), hair, rb(0.10, 0.0, -0.12))
	for side: float in [-1.0, 1.0]:
		box(st, rig, hb, Vector3(side * 0.112, 1.70, 0.025), Vector3(0.036, 0.13, 0.11), hair, rb(0.0, 0.0, side * 0.05))
		box(st, rig, hb, Vector3(side * 0.128, 1.735, 0.03), Vector3(0.022, 0.08, 0.09), hair_hi, rb(0.0, 0.0, side * 0.10))
	box(st, rig, hb, Vector3(0.0, 1.69, 0.10), Vector3(0.225, 0.19, 0.075), hair, rb(0.16))
	box(st, rig, hb, Vector3(0.0, 1.60, 0.108), Vector3(0.21, 0.08, 0.06), hair, rb(0.28))
	box(st, rig, hb, Vector3(-0.055, 1.64, 0.095), Vector3(0.075, 0.075, 0.05), hair, rb(0.30, 0.0, 0.20))
	box(st, rig, hb, Vector3(0.06, 1.635, 0.10), Vector3(0.075, 0.085, 0.05), hair, rb(0.25, 0.0, -0.18))
	box(st, rig, hb, Vector3(0.0, 1.83, 0.065), Vector3(0.20, 0.055, 0.14), hair_hi, rb(-0.25))
	if level >= 3:
		# Stufe 3: einzelne Adamsapfel-/Kieferkante kräftiger, dazu zweiter Ponysträhnen-Akzent
		box(st, rig, hb, Vector3(-0.005, 1.836, -0.065), Vector3(0.075, 0.035, 0.06), hair_hi, rb(0.38, 0.0, -0.12))
		box(st, rig, hb, Vector3(0.085, 1.70, 0.06), Vector3(0.04, 0.10, 0.075), hair_hi, rb(0.0, 0.0, -0.08))


## Baut den Lichtschwertgriff (Anakin) in den Holder-Raum: Griff um den Ursprung,
## Klinge zeigt entlang +Y. Gibt die Klingenlänge-Zuschläge für TowerVisual zurück.
static func build_sabre_hilt(st: SurfaceTool, st_glow: SurfaceTool, len: float) -> void:
	# Griffkörper mit Rillen, aktivierter Schalter, Klingenhalter, Pommel
	HothGeometry.add_cyl(st, Vector3(0.0, 0.0, 0.0), 0.021, 0.023, 0.23, 10, Color(0.66, 0.68, 0.73))
	for i in 4:
		HothGeometry.add_cyl(st, Vector3(0.0, -0.075 + 0.042 * float(i), 0.0), 0.0245, 0.0245, 0.014, 10, Color(0.10, 0.11, 0.13))
	HothGeometry.add_cyl(st, Vector3(0.0, -0.128, 0.0), 0.022, 0.028, 0.035, 10, Color(0.12, 0.13, 0.16))
	HothGeometry.add_cyl(st, Vector3(0.0, -0.152, 0.0), 0.017, 0.02, 0.02, 8, Color(0.74, 0.58, 0.26))
	HothGeometry.add_box_basis(st, Vector3(0.0, 0.098, 0.0), Vector3(0.054, 0.022, 0.044), Color(0.72, 0.56, 0.24))
	HothGeometry.add_box_basis(st, Vector3(0.03, 0.02, 0.0), Vector3(0.024, 0.07, 0.036), Color(0.14, 0.15, 0.18))
	HothGeometry.add_box_basis(st, Vector3(0.043, 0.036, 0.0), Vector3(0.012, 0.024, 0.018), Color(0.78, 0.22, 0.12))
	HothGeometry.add_box_basis(st, Vector3(-0.03, 0.06, 0.0), Vector3(0.02, 0.085, 0.03), Color(0.56, 0.58, 0.63))
	for side: float in [-1.0, 1.0]:
		HothGeometry.add_box(st, Vector3(side * 0.032, 0.135, 0.0), Vector3(0.016, 0.055, 0.04), Color(0.74, 0.76, 0.80))
	HothGeometry.add_cyl(st, Vector3(0.0, 0.135, 0.0), 0.038, 0.029, 0.055, 10, Color(0.74, 0.76, 0.80))
	HothGeometry.add_cyl(st, Vector3(0.0, 0.168, 0.0), 0.027, 0.033, 0.03, 10, Color(0.14, 0.15, 0.18))
	HothGeometry.add_cyl(st_glow, Vector3(0.0, 0.185, 0.0), 0.022, 0.024, 0.012, 10, Color.WHITE)
