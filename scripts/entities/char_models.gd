class_name CharModels
extends RefCounted
## Prozedurale Low-Poly-Charaktermodelle auf dem CharacterRig („Stylized Low-Poly Sci-Fi“-Stil).
## Alle Teile werden in Modell-Ruhepose (Figur schaut nach -Z, +Y oben, +X rechts)
## gebaut und über HothGeometry.active_bone starr an ihren Knochen gehängt.
##
## Die Körper bestehen aus facettierten, verjüngten Lofts (achteckige Querschnitte mit
## abgeschrägten Kanten), facettierten Panzerplatten mit Fase und gerundeten Kehlen –
## keine Zylinder oder rohen Quader mehr. Jede Fläche hat eine flache Facettennormale.
##
## Enthalten:
##   build_clone()  – Klon-Soldat (501st, Blau) und Klon-Schwerer (212th, Orange, Ionenwerfer)
##   build_anakin() – Anakin Skywalker (dunkle Robe, Tabarde, mechanischer rechter Arm)
##   build_sabre_hilt() – hochwertiger Lichtschwertgriff (Klinge kommt aus TowerVisual)
##   Facetten-Helfer (facet_up, facet_loft, facet_limb, facet_plate, facet_panel, ...),
##   die auch AhsokaRig und TowerVisual nutzen.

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
#  Facetten-Geometrie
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


static func rb(rx: float = 0.0, ry: float = 0.0, rz: float = 0.0) -> Basis:
	return Basis.from_euler(Vector3(rx, ry, rz))


## Basis für Platten, die seitlich (±X) liegen: lokales Z zeigt nach ±X, lokales X
## entlang der Körperlängsachse (Z), lokales Y bleibt oben.
static func side_basis(side: float) -> Basis:
	return Basis(Vector3.UP, side * PI * 0.5)


## Querschnittsprofil (Einheitsgröße, gegen den Uhrzeigersinn):
##   4 = Rechteck (für pyradmidenartige Keile), 8 = Achteck mit abgeschrägten Ecken,
##   sonst regelmäßiges n-Eck (ab 9 Seiten leicht superelliptisch für weiche Facetten).
static func _profile(sides: int, corner: float) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	if sides == 4:
		pts = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	elif sides == 8:
		var c := clampf(corner, 0.08, 0.5)
		pts = [
			Vector2(1.0 - c, 1.0), Vector2(-(1.0 - c), 1.0), Vector2(-1.0, 1.0 - c), Vector2(-1.0, -(1.0 - c)),
			Vector2(-(1.0 - c), -1.0), Vector2(1.0 - c, -1.0), Vector2(1.0, -(1.0 - c)), Vector2(1.0, 1.0 - c),
		]
	else:
		var expo := 0.80 if sides >= 9 else 1.0
		for k in sides:
			var a := TAU * (float(k) + 0.5) / float(sides)
			var cx := cos(a)
			var sy := sin(a)
			pts.append(Vector2(signf(cx) * pow(absf(cx), expo), signf(sy) * pow(absf(sy), expo)))
	return pts


## Ein Querschnittsring in der von u/v aufgespannten Ebene um center (Halbachsen hu, hv).
static func ring2(center: Vector3, u: Vector3, v: Vector3, hu: float, hv: float, sides: int, corner: float = 0.38) -> Array:
	var pts: Array = []
	for p in _profile(sides, corner):
		pts.append(center + u * (p.x * hu) + v * (p.y * hv))
	return pts


## Verbindet mehrere gleich große Ringe zu einem facettierten Körper mit flachen
## Normalen je Fläche und Fächerdeckeln an beiden Enden.
static func loft_rings(st: SurfaceTool, rings: Array, color: Color, cap_start: bool = true, cap_end: bool = true) -> void:
	if rings.size() < 2:
		return
	var n: int = (rings[0] as Array).size()
	var centers: Array = []
	for r in rings:
		var c := Vector3.ZERO
		for p in r:
			c += p as Vector3
		centers.append(c / float(n))
	for i in rings.size() - 1:
		var ra: Array = rings[i]
		var rb2: Array = rings[i + 1]
		var ca: Vector3 = centers[i]
		var cb: Vector3 = centers[i + 1]
		for j in n:
			var j1 := (j + 1) % n
			var p00: Vector3 = ra[j]
			var p01: Vector3 = ra[j1]
			var p10: Vector3 = rb2[j]
			var p11: Vector3 = rb2[j1]
			var out := (p00 + p01 + p10 + p11) * 0.25 - (ca + cb) * 0.5
			if out.length_squared() < 0.0000000001:
				continue
			HothGeometry.add_quad(st, p00, p01, p11, p10, color, out)
	if cap_start:
		var r0: Array = rings[0]
		var c0: Vector3 = centers[0]
		var n0 := c0 - (centers[1] as Vector3)
		if n0.length_squared() < 0.0000001:
			n0 = Vector3.DOWN
		for j in n:
			HothGeometry.add_tri(st, c0, r0[j], r0[(j + 1) % n], color, n0)
	if cap_end:
		var rn: Array = rings[rings.size() - 1]
		var cn: Vector3 = centers[centers.size() - 1]
		var nn := cn - (centers[centers.size() - 2] as Vector3)
		if nn.length_squared() < 0.0000001:
			nn = Vector3.UP
		for j in n:
			HothGeometry.add_tri(st, cn, rn[j], rn[(j + 1) % n], color, nn)


## Facettierter Körper aus Abschnitten entlang einer beliebigen Achse.
## sections: [[center: Vector3, hu: float, hv: float], ...]; u/v spannen den Querschnitt.
static func loft_sections(st: SurfaceTool, sections: Array, u: Vector3, v: Vector3, sides: int, color: Color, corner: float = 0.38, cap_start: bool = true, cap_end: bool = true) -> void:
	if sections.size() < 2:
		return
	var rings: Array = []
	for s in sections:
		var c: Vector3 = s[0]
		rings.append(ring2(c, u, v, float(s[1]), float(s[2]), sides, corner))
	loft_rings(st, rings, color, cap_start, cap_end)


## Senkrechter facettierter Körper (Querschnitt in X/Z, Abschnitte von unten nach oben).
## sections: [[center: Vector3, half_x: float, half_z: float], ...]
static func facet_up(st: SurfaceTool, sections: Array, sides: int, color: Color, corner: float = 0.38, caps: bool = true) -> void:
	loft_sections(st, sections, Vector3.RIGHT, Vector3.BACK, sides, color, corner, caps, caps)


## Facettierter Körper zwischen a und b. sections: [[t: float, Vector2(halbe Breite, halbe Tiefe)], ...]
## mit optionalem drittem Eintrag Vector2(Offset quer, Offset tief).
static func facet_loft(st: SurfaceTool, a: Vector3, b: Vector3, sections: Array, sides: int, color: Color, corner: float = 0.38, cap_a: bool = true, cap_b: bool = true) -> void:
	if sections.size() < 2:
		return
	var basis := _ybasis(b - a)
	var u := basis.x
	var v := basis.z
	var abs_sections: Array = []
	for s in sections:
		var t: float = s[0]
		var half: Vector2 = s[1]
		var off := Vector2.ZERO
		if s.size() > 2:
			off = s[2]
		var c := a.lerp(b, t) + u * off.x + v * off.y
		abs_sections.append([c, half.x, half.y])
	loft_sections(st, abs_sections, u, v, sides, color, corner, cap_a, cap_b)


## Verjüngtes facettiertes Glied zwischen a und b (Ersatz für Zylinder-Gliedmaßen).
static func facet_limb(st: SurfaceTool, a: Vector3, b: Vector3, ra: Vector2, rb2: Vector2, sides: int, color: Color, corner: float = 0.38, cap_a: bool = true, cap_b: bool = true) -> void:
	facet_loft(st, a, b, [[0.0, ra], [1.0, rb2]], sides, color, corner, cap_a, cap_b)


## Facettierte, an den Rändern abgeschrägte Panzerplatte. Liegt in der lokalen XY-Ebene
## von basis, die Dicke (size.z) verläuft entlang des lokalen Z (Flächennormale).
static func facet_plate(st: SurfaceTool, center: Vector3, size: Vector3, color: Color, basis: Basis = Basis.IDENTITY, sides: int = 8, edge: float = 0.30, corner: float = 0.38) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var b := basis.orthonormalized()
	var w := b.z
	var bev := minf(hz * 0.9, minf(hx, hy) * edge * 0.5)
	var shrink := clampf(edge * 0.5, 0.05, 0.45)
	var sections: Array = [
		[center - w * hz, hx * (1.0 - shrink), hy * (1.0 - shrink)],
		[center - w * (hz - bev), hx, hy],
		[center + w * (hz - bev), hx, hy],
		[center + w * hz, hx * (1.0 - shrink), hy * (1.0 - shrink)],
	]
	loft_sections(st, sections, b.x, b.y, sides, color, corner, true, true)


## Weiches, facettiertes Stoffblatt (Tabarde, Umhang, Kama) von top nach bottom.
## top_half/bot_half = (halbe Breite entlang u, halbe Dicke entlang v); leicht gebaucht.
static func facet_panel(st: SurfaceTool, top: Vector3, bottom: Vector3, top_half: Vector2, bot_half: Vector2, u: Vector3, v: Vector3, color: Color, corner: float = 0.30, bulge: float = 0.12, mid_shift: Vector3 = Vector3.ZERO) -> void:
	var mid := top.lerp(bottom, 0.5) + mid_shift
	var mid_half := Vector2(lerpf(top_half.x, bot_half.x, 0.5) * (1.0 + bulge), lerpf(top_half.y, bot_half.y, 0.5) * (1.0 + bulge * 0.5))
	var rings: Array = [
		ring2(top, u, v, top_half.x, top_half.y, 8, corner),
		ring2(mid, u, v, mid_half.x, mid_half.y, 8, corner),
		ring2(bottom, u, v, bot_half.x, bot_half.y, 8, corner),
	]
	loft_rings(st, rings, color, true, true)


## Zylinder-/Kegelstück zwischen zwei Punkten (nur noch für dünne Schläuche, Antennen, Stangen).
static func limb(st: SurfaceTool, rig: CharacterRig, bone: String, a: Vector3, b: Vector3, ra: float, rb2: float, sides: int, color: Color) -> void:
	_b(rig, bone)
	var d := b - a
	if d.length_squared() < 0.000001:
		return
	HothGeometry.add_cyl(st, (a + b) * 0.5, rb2, ra, d.length(), sides, color, _ybasis(d))


static func box(st: SurfaceTool, rig: CharacterRig, bone: String, center: Vector3, size: Vector3, color: Color, basis: Basis = Basis.IDENTITY) -> void:
	_b(rig, bone)
	HothGeometry.add_box_basis(st, center, size, color, basis)


static func ball(st: SurfaceTool, rig: CharacterRig, bone: String, center: Vector3, radius: float, color: Color, squash: Vector3 = Vector3.ONE, seg: int = 8, rings: int = 5, basis: Basis = Basis.IDENTITY) -> void:
	_b(rig, bone)
	HothGeometry.add_sphere(st, center, radius, color, seg, rings, basis, squash)


## Facettierte Kugel am aktuell gesetzten Knochen (Gelenke, Schädel, Haarmatte).
static func facet_ball(st: SurfaceTool, center: Vector3, radius: float, color: Color, squash: Vector3 = Vector3.ONE, seg: int = 8, rings: int = 5) -> void:
	HothGeometry.add_sphere(st, center, radius, color, seg, rings, Basis.IDENTITY, squash)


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
	_build_clone_legs(rig, body, detail, glow, plate, plate_hi, plate_sh, plate_dk, mark, mark_dk, heavy, level, bulk)
	_build_clone_pelvis(rig, body, detail, glow, plate, plate_hi, plate_sh, plate_dk, mark, mark_dk, heavy, level, bulk)
	_build_clone_torso(rig, body, detail, glow, plate, plate_hi, plate_sh, plate_dk, mark, mark_dk, heavy, level, bulk)
	_build_clone_arms(rig, body, detail, glow, plate, plate_hi, plate_sh, plate_dk, mark, mark_dk, heavy, level, bulk)
	_build_clone_helmet(rig, body, detail, glow, plate, plate_hi, plate_sh, plate_dk, mark, mark_dk, heavy, level, variant)


static func _build_clone_legs(rig: CharacterRig, body: SurfaceTool, detail: SurfaceTool, _glow: SurfaceTool, plate: Color, plate_hi: Color, plate_sh: Color, plate_dk: Color, mark: Color, mark_dk: Color, heavy: bool, level: int, bulk: float) -> void:
	for side: float in [-1.0, 1.0]:
		var s := "l" if side < 0.0 else "r"
		var x: float = side * (0.105 if heavy else 0.10)
		var b := bulk
		var sbas := side_basis(side)
		# --- Oberschenkel (thigh) --------------------------------------------------
		var tb := "thigh_" + s
		_b(rig, tb)
		# Dunkler Anzug als Gelenk-/Innenkern
		facet_limb(body, Vector3(x, 0.925, 0.006), Vector3(x, 0.515, 0.008), Vector2(0.074 * b, 0.082 * b), Vector2(0.056 * b, 0.064 * b), 6, SUIT, 0.45)
		# Facettierte Oberschenkelpanzerung: breit oben, verjüngt zum Knie
		facet_up(body, [
			[Vector3(x, 0.892, -0.004), 0.086 * b, 0.096 * b],
			[Vector3(x, 0.765, -0.010), 0.100 * b, 0.110 * b],
			[Vector3(x, 0.562, -0.002), 0.066 * b, 0.078 * b],
		], 8, plate, 0.36)
		# Vordere Oberschenkelplatte (erhaben, leicht geneigt) und äußere Schiene
		facet_plate(body, Vector3(x, 0.725, -0.104 * b), Vector3(0.118 * b, 0.255, 0.05 * b), plate_hi, rb(-0.045), 6, 0.34, 0.40)
		facet_plate(body, Vector3(x + side * 0.094 * b, 0.73, -0.004), Vector3(0.24, 0.235, 0.052), plate_sh, sbas, 6, 0.32, 0.40)
		# Truppfarben-Streifen auf der Frontplatte
		facet_plate(detail, Vector3(x, 0.70, -0.130 * b), Vector3(0.052 if not heavy else 0.07, 0.215, 0.022), mark, rb(-0.04), 4, 0.30, 0.30)
		facet_plate(detail, Vector3(x, 0.835, -0.110 * b), Vector3(0.054 if not heavy else 0.072, 0.045, 0.022), mark_dk, rb(0.10), 4, 0.30, 0.30)
		if heavy:
			# Zusätzliche Außenplatte (212th) – verstärkte Silhouette
			facet_plate(body, Vector3(x + side * 0.118, 0.665, -0.010), Vector3(0.185, 0.175, 0.045), plate_sh, sbas, 8, 0.30, 0.38)
			facet_plate(detail, Vector3(x + side * 0.139, 0.60, -0.010), Vector3(0.185, 0.03, 0.046), plate_dk, sbas, 6, 0.30, 0.30)
		if side > 0.0 and (heavy or level >= 2):
			# Munitionstasche am rechten Oberschenkel mit Riemen
			facet_plate(detail, Vector3(x + 0.035, 0.745, -0.142 * b), Vector3(0.085, 0.12, 0.056), GUN if heavy else W_SH, rb(-0.04), 8, 0.34, 0.32)
			facet_plate(detail, Vector3(x + 0.035, 0.795, -0.148 * b), Vector3(0.09, 0.03, 0.062), SUIT_HI, rb(-0.04), 8, 0.30, 0.30)
			facet_plate(detail, Vector3(x, 0.735, -0.160 * b), Vector3(0.04, 0.11, 0.024), mark_dk, rb(-0.04), 6, 0.30, 0.25)
		# --- Schienbein (shin) -----------------------------------------------------
		var sb := "shin_" + s
		_b(rig, sb)
		facet_ball(body, Vector3(x, 0.487, -0.002), 0.066 * b, SUIT, Vector3.ONE, 6, 4)
		# Facettierte Kniescheibe (Sechseck), Knierippe und Trupp-Winkel
		facet_plate(detail, Vector3(x, 0.492, -0.088 * b), Vector3(0.122 * b, 0.150, 0.064), plate_hi, rb(0.10), 6, 0.40, 0.42)
		facet_loft(detail, Vector3(x, 0.566, -0.080 * b), Vector3(x, 0.512, -0.114 * b), [[0.0, Vector2(0.050 * b, 0.034)], [1.0, Vector2(0.034 * b, 0.024)]], 6, plate_sh, 0.40)
		facet_plate(detail, Vector3(x, 0.497, -0.126 * b), Vector3(0.058, 0.058, 0.022), mark, rb(0.10), 4, 0.30, 0.30)
		if heavy:
			# Seitlicher Knieschutz
			facet_plate(detail, Vector3(x + side * 0.086, 0.47, 0.0), Vector3(0.12, 0.13, 0.05), plate_sh, sbas * rb(0.0, 0.0, side * -0.20), 8, 0.32, 0.36)
		# Schienbeinpanzer: Kern, Frontschiene, Mittelgrat, Wadenplatte
		facet_limb(body, Vector3(x, 0.47, 0.012), Vector3(x, 0.12, 0.012), Vector2(0.058 * b, 0.066 * b), Vector2(0.048 * b, 0.056 * b), 6, SUIT, 0.45)
		facet_up(body, [
			[Vector3(x, 0.458, -0.004), 0.074 * b, 0.082 * b],
			[Vector3(x, 0.330, -0.008), 0.082 * b, 0.090 * b],
			[Vector3(x, 0.135, 0.002), 0.059 * b, 0.065 * b],
		], 8, plate, 0.36)
		facet_plate(body, Vector3(x, 0.30, -0.094 * b), Vector3(0.088 * b, 0.265, 0.052), plate_hi, rb(0.02), 6, 0.34, 0.38)
		facet_plate(body, Vector3(x, 0.30, -0.126 * b), Vector3(0.040, 0.225, 0.03), plate_sh, rb(0.02), 6, 0.34, 0.30)
		facet_plate(body, Vector3(x, 0.33, 0.082 * b), Vector3(0.100 * b, 0.195, 0.048), plate_sh, rb(-0.06), 6, 0.32, 0.38)
		facet_plate(detail, Vector3(x, 0.365, -0.140 * b), Vector3(0.032, 0.15, 0.016), mark, rb(0.02), 4, 0.30, 0.30)
		if level >= 2 and not heavy:
			# Verstärkte Schienbeinplatte (Veteran)
			facet_plate(body, Vector3(x, 0.20, -0.100 * b), Vector3(0.10 * b, 0.075, 0.06), plate_sh, rb(-0.10), 8, 0.32, 0.36)
		# --- Fuß (foot) ------------------------------------------------------------
		var fb := "foot_" + s
		_b(rig, fb)
		facet_limb(detail, Vector3(x, 0.15, 0.01), Vector3(x, 0.07, 0.004), Vector2(0.056 * b, 0.062 * b), Vector2(0.060 * b, 0.066 * b), 6, SUIT, 0.42)
		# Facettierter Stiefel: Ferse → Spann → Zehenspitze
		loft_sections(body, [
			[Vector3(x, 0.060, 0.088 * b), 0.052 * b, 0.050],
			[Vector3(x, 0.054, -0.040 * b), 0.067 * b, 0.062],
			[Vector3(x, 0.038, -0.198 * b), 0.048 * b, 0.028],
		], Vector3.RIGHT, Vector3.UP, 8, plate, 0.40)
		# Sohle (liegende Platte), Fersenschutz, Zehenkappe, Spannplatte
		facet_plate(detail, Vector3(x, 0.016, -0.050 * b), Vector3(0.136 * b, 0.288 * b, 0.030), BLACK, Basis(Vector3.RIGHT, -PI * 0.5), 8, 0.26, 0.28)
		facet_plate(body, Vector3(x, 0.078, 0.086 * b), Vector3(0.108 * b, 0.085, 0.045), plate_sh, rb(-0.22), 6, 0.32, 0.36)
		facet_plate(body, Vector3(x, 0.050, -0.192 * b), Vector3(0.112 * b, 0.060, 0.05), plate_hi, rb(-0.25), 6, 0.32, 0.38)
		facet_plate(body, Vector3(x, 0.090, -0.095 * b), Vector3(0.095, 0.048, 0.075), plate_sh, rb(-0.55), 8, 0.30, 0.36)
		facet_plate(detail, Vector3(x, 0.042, -0.224 * b), Vector3(0.052, 0.032, 0.022), mark if not heavy else plate_sh, rb(-0.15), 4, 0.30, 0.30)


static func _build_clone_pelvis(rig: CharacterRig, body: SurfaceTool, detail: SurfaceTool, glow: SurfaceTool, plate: Color, plate_hi: Color, plate_sh: Color, plate_dk: Color, mark: Color, mark_dk: Color, heavy: bool, _level: int, bulk: float) -> void:
	var pb := "pelvis"
	var b := bulk
	_b(rig, pb)
	# Beckenkern im dunklen Anzug (achteckig, verjüngt)
	facet_up(body, [
		[Vector3(0.0, 0.915, 0.0), 0.125 * b, 0.086 * b],
		[Vector3(0.0, 0.985, 0.0), 0.164 * b, 0.104 * b],
		[Vector3(0.0, 1.075, 0.0), 0.155 * b, 0.098 * b],
	], 8, SUIT, 0.42)
	# Schrittplatte (Sechseck) mit Truppstreifen, Gesäßplatte
	facet_plate(body, Vector3(0.0, 0.938, -0.098 * b), Vector3(0.148, 0.165, 0.066), plate, rb(-0.16), 6, 0.38, 0.40)
	facet_plate(detail, Vector3(0.0, 0.955, -0.136 * b), Vector3(0.050, 0.108, 0.022), mark, rb(-0.16), 4, 0.30, 0.30)
	facet_plate(body, Vector3(0.0, 0.952, 0.096 * b), Vector3(0.272 * b, 0.14, 0.062), plate_sh, rb(0.10), 8, 0.32, 0.38)
	# Hüftplatten seitlich (facettiert, leicht ausgestellt)
	for side: float in [-1.0, 1.0]:
		facet_plate(body, Vector3(side * 0.178 * b, 0.985, -0.004), Vector3(0.165, 0.135, 0.052), plate_sh, side_basis(side) * rb(0.0, 0.0, side * -0.12), 8, 0.32, 0.38)
	# Gürtel als facettiertes Band
	facet_up(detail, [
		[Vector3(0.0, 1.012, 0.0), 0.186 * b, 0.118 * b],
		[Vector3(0.0, 1.052, 0.0), 0.192 * b, 0.123 * b],
	], 8, SUIT_HI, 0.42, false)
	# Schnalle mit Innenplatte
	facet_plate(detail, Vector3(0.0, 1.048, -0.122 * b), Vector3(0.090, 0.064, 0.034), STEEL, Basis.IDENTITY, 6, 0.34, 0.30)
	facet_plate(detail, Vector3(0.0, 1.048, -0.140 * b), Vector3(0.050, 0.038, 0.020), plate_hi, Basis.IDENTITY, 6, 0.30, 0.25)
	for side: float in [-1.0, 1.0]:
		# Große Gürteltaschen vorn/seitlich (facettierte Beutel mit Klappe)
		facet_plate(detail, Vector3(side * 0.162 * b, 1.000, -0.092 * b), Vector3(0.064, 0.105, 0.072), plate_sh, rb(0.0, side * -0.28, 0.0), 8, 0.34, 0.32)
		facet_plate(detail, Vector3(side * 0.164 * b, 1.044, -0.098 * b), Vector3(0.070, 0.030, 0.076), SUIT_HI, rb(0.0, side * -0.28, 0.0), 8, 0.30, 0.30)
		# Rückentaschen
		facet_plate(detail, Vector3(side * 0.095 * b, 1.000, 0.113 * b), Vector3(0.096, 0.105, 0.056), plate_dk, rb(0.10), 8, 0.32, 0.32)
		facet_plate(detail, Vector3(side * 0.095 * b, 1.044, 0.118 * b), Vector3(0.102, 0.028, 0.062), SUIT_HI, rb(0.10), 8, 0.30, 0.30)
		if heavy:
			# Zusätzliche Magazintaschen (212th) und Thermaldetonatoren
			facet_plate(detail, Vector3(side * 0.192 * b, 1.052, 0.030), Vector3(0.075, 0.088, 0.062), GUN, side_basis(side), 6, 0.34, 0.30)
			facet_limb(detail, Vector3(side * 0.05, 1.052, 0.138), Vector3(side * 0.05, 1.118, 0.142), Vector2(0.022, 0.022), Vector2(0.020, 0.020), 6, STEEL_HI, 0.42)
	if heavy:
		# Kama (orange gesäumter Rocksaum) als facettierte Stoffbahnen
		facet_panel(body, Vector3(0.0, 1.012, 0.126), Vector3(0.0, 0.48, 0.172), Vector2(0.202, 0.024), Vector2(0.208, 0.020), Vector3.RIGHT, Vector3.BACK, SUIT_HI, 0.30, 0.10)
		facet_plate(detail, Vector3(0.0, 0.478, 0.172), Vector3(0.412, 0.055, 0.052), ORANGE, rb(0.065), 8, 0.30, 0.30)
		for side: float in [-1.0, 1.0]:
			facet_panel(body, Vector3(side * 0.205, 1.005, 0.012), Vector3(side * 0.236, 0.53, 0.014), Vector2(0.118, 0.022), Vector2(0.122, 0.020), Vector3.BACK, Vector3.RIGHT, SUIT_HI, 0.30, 0.08)
			facet_plate(detail, Vector3(side * 0.236, 0.528, 0.014), Vector3(0.245, 0.055, 0.05), ORANGE, side_basis(side) * rb(0.0, 0.0, side * 0.06), 8, 0.30, 0.30)
			# Vordere Kama-Bahn neben der Schrittplatte
			facet_panel(body, Vector3(side * 0.136, 0.99, -0.104), Vector3(side * 0.142, 0.605, -0.128), Vector2(0.052, 0.022), Vector2(0.055, 0.020), Vector3.RIGHT, Vector3.BACK, SUIT_HI, 0.30, 0.10)
			facet_plate(detail, Vector3(side * 0.142, 0.605, -0.128), Vector3(0.108, 0.045, 0.05), ORANGE, rb(-0.06), 6, 0.30, 0.30)
	if not heavy:
		# Kleine Statusanzeige am Gürtel (leuchtet dezent)
		facet_plate(detail, Vector3(-0.115, 1.048, -0.128), Vector3(0.060, 0.040, 0.028), GUN, rb(0.0, -0.20, 0.0), 6, 0.30, 0.30)
		facet_plate(glow, Vector3(-0.130, 1.048, -0.144), Vector3(0.017, 0.017, 0.010), Color.WHITE, Basis.IDENTITY, 4, 0.3, 0.4)
		facet_plate(glow, Vector3(-0.106, 1.048, -0.139), Vector3(0.015, 0.015, 0.010), Color.WHITE, Basis.IDENTITY, 4, 0.3, 0.4)


static func _build_clone_torso(rig: CharacterRig, body: SurfaceTool, detail: SurfaceTool, glow: SurfaceTool, plate: Color, plate_hi: Color, plate_sh: Color, plate_dk: Color, mark: Color, mark_dk: Color, heavy: bool, level: int, bulk: float) -> void:
	var b := bulk
	# --- Bauch (spine) ------------------------------------------------------------
	var sb := "spine"
	_b(rig, sb)
	facet_up(body, [
		[Vector3(0.0, 1.03, 0.0), 0.146 * b, 0.098 * b],
		[Vector3(0.0, 1.10, 0.0), 0.138 * b, 0.094 * b],
		[Vector3(0.0, 1.19, 0.0), 0.150 * b, 0.100 * b],
	], 8, SUIT, 0.42)
	facet_up(body, [
		[Vector3(0.0, 1.062, -0.004), 0.160 * b, 0.108 * b],
		[Vector3(0.0, 1.115, -0.006), 0.146 * b, 0.104 * b],
		[Vector3(0.0, 1.210, 0.0), 0.158 * b, 0.111 * b],
	], 8, plate_sh, 0.38)
	# Bauchlamellen
	facet_plate(body, Vector3(0.0, 1.118, -0.104 * b), Vector3(0.220 * b, 0.026, 0.032), plate_dk, rb(0.06), 8, 0.30, 0.30)
	facet_plate(body, Vector3(0.0, 1.162, -0.107 * b), Vector3(0.224 * b, 0.026, 0.032), plate_dk, rb(0.04), 8, 0.30, 0.30)
	for side: float in [-1.0, 1.0]:
		facet_plate(body, Vector3(side * 0.152 * b, 1.135, -0.004), Vector3(0.145, 0.125, 0.044), plate_sh, side_basis(side), 8, 0.32, 0.38)
	# --- Brustkorb (chest) --------------------------------------------------------
	var cb := "chest"
	_b(rig, cb)
	# Anzugkern (sichtbar an Achseln und in Fugen)
	facet_up(body, [
		[Vector3(0.0, 1.205, 0.0), 0.155 * b, 0.104 * b],
		[Vector3(0.0, 1.38, 0.0), 0.196 * b, 0.118 * b],
		[Vector3(0.0, 1.55, 0.0), 0.182 * b, 0.108 * b],
	], 8, SUIT, 0.42)
	# Facettierter Brustpanzer: Taille → breiter Brustkorb → Schulterabsatz
	facet_up(body, [
		[Vector3(0.0, 1.205, -0.004), 0.160 * b, 0.112 * b],
		[Vector3(0.0, 1.252, -0.006), 0.176 * b, 0.122 * b],
		[Vector3(0.0, 1.335, -0.006), 0.201 * b, 0.132 * b],
		[Vector3(0.0, 1.425, -0.006), 0.222 * b, 0.134 * b],
		[Vector3(0.0, 1.495, -0.002), 0.210 * b, 0.126 * b],
		[Vector3(0.0, 1.53, 0.004), 0.176 * b, 0.108 * b],
	], 8, plate, 0.38)
	# Gewölbte Brustplatten links/rechts (facettiert, leicht nach außen gedreht)
	for side: float in [-1.0, 1.0]:
		facet_plate(body, Vector3(side * 0.098 * b, 1.415, -0.134 * b), Vector3(0.172 * b, 0.172, 0.052), plate_hi, rb(0.05, side * -0.16, 0.0), 6, 0.36, 0.42)
		facet_plate(detail, Vector3(side * 0.100 * b, 1.335, -0.140 * b), Vector3(0.152 * b, 0.024, 0.032), plate_dk, rb(0.05, side * -0.16, 0.0), 6, 0.30, 0.30)
		# Achsel-/Schulterloch dunkel
		facet_ball(body, Vector3(side * 0.215 * b, 1.435, 0.0), 0.084 * b, SUIT, Vector3(1.0, 0.94, 1.0), 6, 4)
		# Seitenrippen unter dem Arm
		facet_plate(body, Vector3(side * 0.196 * b, 1.30, 0.0), Vector3(0.135, 0.12, 0.046), plate_sh, side_basis(side), 8, 0.32, 0.38)
	# Obere Brustkante (Kragenabschluss)
	facet_plate(body, Vector3(0.0, 1.508, -0.096 * b), Vector3(0.292 * b, 0.058, 0.078), plate_hi, rb(0.30), 6, 0.34, 0.38)
	# Truppstreifen über die Brust (501st schmal / 212th breit mit Mittelstreifen)
	if heavy:
		facet_plate(detail, Vector3(0.0, 1.408, -0.160 * b), Vector3(0.078, 0.214, 0.026), mark, rb(0.05), 6, 0.30, 0.25)
		facet_plate(detail, Vector3(0.0, 1.408, -0.176 * b), Vector3(0.024, 0.214, 0.018), plate_hi, rb(0.05), 4, 0.30, 0.30)
		facet_plate(detail, Vector3(0.0, 1.522, -0.110 * b), Vector3(0.086, 0.05, 0.04), mark, rb(0.30), 6, 0.30, 0.25)
	else:
		facet_plate(detail, Vector3(0.0, 1.402, -0.160 * b), Vector3(0.062, 0.220, 0.024), mark, rb(0.05), 4, 0.30, 0.30)
		facet_plate(detail, Vector3(0.0, 1.418, -0.174 * b), Vector3(0.030, 0.168, 0.016), mark_dk, rb(0.05), 4, 0.30, 0.30)
		facet_plate(detail, Vector3(0.0, 1.524, -0.110 * b), Vector3(0.072, 0.042, 0.038), mark, rb(0.30), 4, 0.30, 0.30)
	# Rückenplatte mit Rückgrat-Rippe und oberem Abschluss
	facet_plate(body, Vector3(0.0, 1.38, 0.112 * b), Vector3(0.36 * b, 0.262, 0.068), plate_sh, rb(-0.02), 6, 0.30, 0.38)
	facet_plate(detail, Vector3(0.0, 1.38, 0.148 * b), Vector3(0.086, 0.205, 0.036), plate_hi, rb(-0.02), 6, 0.32, 0.32)
	facet_plate(detail, Vector3(0.0, 1.512, 0.114 * b), Vector3(0.29 * b, 0.055, 0.052), plate, rb(-0.15), 8, 0.30, 0.36)
	# Halskragen aus dunklem Anzug mit Gorget-Ring
	facet_limb(body, Vector3(0.0, 1.50, 0.0), Vector3(0.0, 1.585, 0.0), Vector2(0.072, 0.070), Vector2(0.060, 0.060), 8, SUIT, 0.44)
	facet_up(body, [
		[Vector3(0.0, 1.512, 0.004), 0.104 * b, 0.094 * b],
		[Vector3(0.0, 1.542, 0.004), 0.086 * b, 0.080 * b],
	], 8, plate_sh, 0.40, false)
	# --- Rucksack / Ausrüstung ----------------------------------------------------
	if heavy:
		# Großer Kraftrucksack (212th): facettierter Körper, Deckel, Kraftzellen, Schläuche, Antenne
		facet_plate(body, Vector3(0.0, 1.37, 0.188 * b), Vector3(0.29, 0.31, 0.14), plate_sh, rb(-0.03), 8, 0.30, 0.38)
		facet_plate(body, Vector3(0.0, 1.512, 0.185 * b), Vector3(0.262, 0.052, 0.156), plate, rb(-0.08), 8, 0.32, 0.36)
		facet_plate(detail, Vector3(0.0, 1.305, 0.248), Vector3(0.25, 0.052, 0.036), SUIT_HI, Basis.IDENTITY, 8, 0.30, 0.32)
		for side: float in [-1.0, 1.0]:
			# Kraftzellen (achteckige Lofts) mit Stahlkappen und Lüftungsschläuchen
			facet_limb(detail, Vector3(side * 0.085, 1.298, 0.218), Vector3(side * 0.085, 1.515, 0.218), Vector2(0.050, 0.050), Vector2(0.050, 0.050), 8, GUN, 0.42)
			facet_limb(detail, Vector3(side * 0.085, 1.515, 0.218), Vector3(side * 0.085, 1.548, 0.218), Vector2(0.056, 0.056), Vector2(0.050, 0.050), 8, STEEL_HI, 0.42)
			facet_limb(detail, Vector3(side * 0.085, 1.548, 0.218), Vector3(side * 0.085, 1.562, 0.218), Vector2(0.034, 0.034), Vector2(0.030, 0.030), 8, SUIT_HI, 0.42)
			limb(detail, rig, cb, Vector3(side * 0.13, 1.45, 0.245), Vector3(side * 0.185, 1.52, 0.155), 0.02, 0.02, 6, SUIT_HI)
			limb(detail, rig, cb, Vector3(side * 0.185, 1.52, 0.155), Vector3(side * 0.158, 1.565, 0.062), 0.02, 0.02, 6, SUIT_HI)
		# Kraftkabel vom Rucksack zum schweren Blaster (hinter dem rechten Arm)
		limb(detail, rig, cb, Vector3(0.15, 1.28, 0.21), Vector3(0.20, 1.13, 0.15), 0.022, 0.022, 6, SUIT_HI)
		facet_plate(glow, Vector3(-0.085, 1.548, 0.248), Vector3(0.022, 0.022, 0.014), Color.WHITE, Basis.IDENTITY, 4, 0.3, 0.4)
		facet_plate(glow, Vector3(0.0, 1.50, 0.268), Vector3(0.05, 0.016, 0.014), Color.WHITE, Basis.IDENTITY, 4, 0.3, 0.4)
		# Antenne
		limb(detail, rig, cb, Vector3(0.14, 1.50, 0.20), Vector3(0.14, 1.80, 0.235), 0.010, 0.007, 6, GUN)
		facet_plate(detail, Vector3(0.14, 1.815, 0.237), Vector3(0.032, 0.028, 0.032), SUIT_HI, Basis.IDENTITY, 6, 0.34, 0.3)
		# Bandelier mit Granaten quer über die Brust (linke Schulter → rechte Hüfte)
		var diag := rb(0.0, 0.0, -0.62)
		facet_plate(detail, Vector3(0.015, 1.335, -0.172 * b), Vector3(0.085, 0.40, 0.032), SUIT_HI, diag, 8, 0.30, 0.28)
		for k in 4:
			var t := -0.135 + 0.09 * float(k)
			var gp := Vector3(0.015 + sin(0.62) * t, 1.335 + cos(0.62) * t, -0.190 * b)
			facet_limb(detail, gp - Vector3(0.0, 0.034, 0.0).rotated(Vector3.BACK, -0.62), gp + Vector3(0.0, 0.034, 0.0).rotated(Vector3.BACK, -0.62), Vector2(0.022, 0.022), Vector2(0.022, 0.022), 6, BRASS, 0.42)
			facet_plate(detail, gp + Vector3(-0.02, 0.018, 0.002), Vector3(0.022, 0.022, 0.036), STEEL, diag, 4, 0.3, 0.35)
		if level >= 2:
			# Stufe 2: Munitionstrommel unter dem Rucksack, verstärkter Kragen, Kontrolllicht
			facet_limb(body, Vector3(-0.085, 1.208, 0.20), Vector3(0.085, 1.208, 0.20), Vector2(0.056, 0.06), Vector2(0.056, 0.06), 8, GUN_HI, 0.40)
			facet_plate(detail, Vector3(0.0, 1.208, 0.262), Vector3(0.12, 0.062, 0.026), ORANGE, Basis.IDENTITY, 6, 0.32, 0.30)
			facet_up(body, [
				[Vector3(0.0, 1.508, -0.010), 0.156 * b, 0.118 * b],
				[Vector3(0.0, 1.556, -0.006), 0.146 * b, 0.112 * b],
			], 8, plate_sh, 0.38)
			facet_plate(glow, Vector3(-0.115, 1.462, 0.256), Vector3(0.022, 0.022, 0.014), Color.WHITE, Basis.IDENTITY, 4, 0.3, 0.4)
		if level >= 3:
			# Stufe 3: zweite Kraftzelle, verstärkte Brustplatte und Schultermunition
			facet_limb(detail, Vector3(-0.12, 1.50, 0.212), Vector3(-0.12, 1.705, 0.230), Vector2(0.038, 0.038), Vector2(0.036, 0.036), 8, GUN_HI, 0.42)
			facet_limb(detail, Vector3(-0.12, 1.705, 0.230), Vector3(-0.12, 1.735, 0.232), Vector2(0.044, 0.044), Vector2(0.036, 0.036), 8, ORANGE, 0.42)
			facet_plate(body, Vector3(0.0, 1.508, -0.124), Vector3(0.30, 0.052, 0.056), plate_hi, rb(0.28), 8, 0.34, 0.36)
			facet_plate(detail, Vector3(0.0, 1.34, -0.170), Vector3(0.15, 0.036, 0.032), GUN, rb(0.05), 6, 0.30, 0.28)
			facet_plate(detail, Vector3(-0.18, 1.40, -0.122), Vector3(0.06, 0.09, 0.044), GUN_HI, rb(0.0, 0.30, 0.0), 6, 0.32, 0.30)
			for k in 2:
				facet_limb(detail, Vector3(-0.18, 1.392 - 0.03 * float(k), -0.148), Vector3(-0.18, 1.416 - 0.03 * float(k), -0.152), Vector2(0.018, 0.018), Vector2(0.018, 0.018), 6, BRASS, 0.42)
	else:
		# Standard-Rucksack mit Fach, zwei Zellen, Sensor und Antenne
		facet_plate(body, Vector3(0.0, 1.36, 0.168 * b), Vector3(0.252, 0.262, 0.118), plate_sh, rb(-0.02), 8, 0.30, 0.38)
		facet_plate(body, Vector3(0.0, 1.488, 0.166 * b), Vector3(0.236, 0.048, 0.132), plate, rb(-0.08), 8, 0.32, 0.36)
		facet_plate(body, Vector3(0.0, 1.248, 0.160 * b), Vector3(0.22, 0.052, 0.108), plate_dk, rb(0.08), 8, 0.30, 0.34)
		facet_plate(detail, Vector3(0.0, 1.36, 0.230 * b), Vector3(0.15, 0.11, 0.026), GUN, Basis.IDENTITY, 6, 0.34, 0.30)
		for k in 3:
			facet_plate(detail, Vector3(0.0, 1.32 + 0.038 * float(k), 0.244 * b), Vector3(0.11, 0.018, 0.016), GUN_HI, Basis.IDENTITY, 4, 0.3, 0.35)
		for side: float in [-1.0, 1.0]:
			facet_limb(detail, Vector3(side * 0.075, 1.298, 0.202 * b), Vector3(side * 0.075, 1.472, 0.202 * b), Vector2(0.028, 0.028), Vector2(0.028, 0.028), 6, GUN_HI, 0.42)
		limb(detail, rig, cb, Vector3(0.10, 1.48, 0.20), Vector3(0.10, 1.72, 0.225), 0.008, 0.006, 6, GUN)
		facet_plate(glow, Vector3(0.0, 1.42, 0.244 * b), Vector3(0.03, 0.016, 0.012), Color.WHITE, Basis.IDENTITY, 4, 0.3, 0.4)
	# --- Upgrade-Ausrüstung für Klon-Soldaten (Stufe 2/3) --------------------------
	if not heavy:
		if level >= 2:
			# Brust-Munitionstaschen und verstärkter Bauchlatz
			for side: float in [-1.0, 1.0]:
				facet_plate(detail, Vector3(side * 0.09, 1.30, -0.150), Vector3(0.07, 0.085, 0.05), W_SH, rb(0.05), 6, 0.34, 0.32)
				facet_plate(detail, Vector3(side * 0.09, 1.340, -0.155), Vector3(0.074, 0.024, 0.054), SUIT_HI, rb(0.05), 6, 0.30, 0.30)
			facet_plate(body, Vector3(0.0, 1.262, -0.118), Vector3(0.33, 0.062, 0.066), plate_sh, rb(0.06), 8, 0.32, 0.36)
		if level >= 3:
			# Veteranen-Kit: Brustkonsole (leuchtet), zweite Antenne, oberer Brustabschluss
			facet_plate(detail, Vector3(0.105, 1.32, -0.148), Vector3(0.10, 0.075, 0.042), GUN, rb(0.05, -0.10, 0.0), 6, 0.34, 0.30)
			facet_plate(glow, Vector3(0.075, 1.335, -0.172), Vector3(0.020, 0.014, 0.010), Color.WHITE, Basis.IDENTITY, 4, 0.3, 0.4)
			facet_plate(glow, Vector3(0.105, 1.335, -0.174), Vector3(0.018, 0.014, 0.010), Color.WHITE, Basis.IDENTITY, 4, 0.3, 0.4)
			facet_plate(glow, Vector3(0.132, 1.312, -0.168), Vector3(0.014, 0.012, 0.010), Color.WHITE, Basis.IDENTITY, 4, 0.3, 0.4)
			limb(detail, rig, cb, Vector3(-0.10, 1.48, 0.21), Vector3(-0.10, 1.80, 0.24), 0.009, 0.006, 6, GUN)
			facet_plate(detail, Vector3(-0.10, 1.815, 0.242), Vector3(0.03, 0.026, 0.03), SUIT_HI, Basis.IDENTITY, 6, 0.34, 0.3)
			facet_plate(detail, Vector3(0.0, 1.50, -0.140), Vector3(0.12, 0.035, 0.034), GUN, rb(0.28), 6, 0.30, 0.28)


static func _build_clone_arms(rig: CharacterRig, body: SurfaceTool, detail: SurfaceTool, glow: SurfaceTool, plate: Color, plate_hi: Color, plate_sh: Color, plate_dk: Color, mark: Color, mark_dk: Color, heavy: bool, level: int, bulk: float) -> void:
	var b := bulk
	for side: float in [-1.0, 1.0]:
		var s := "l" if side < 0.0 else "r"
		var x: float = side * 0.22
		var sbas := side_basis(side)
		var cb := "clav_" + s
		var ub := "uarm_" + s
		var fb := "farm_" + s
		var hb := "hand_" + s
		# --- Schulter (clav): facettierte Schulterschale (Glockenform) + Felgenrand ----
		_b(rig, cb)
		facet_ball(body, Vector3(side * 0.243, 1.448, 0.0), 0.090 * b, SUIT, Vector3.ONE, 8, 5)
		facet_up(body, [
			[Vector3(side * 0.248, 1.392, 0.0), 0.092 * b, 0.106 * b],
			[Vector3(side * 0.263, 1.462, 0.0), 0.118 * b, 0.130 * b],
			[Vector3(side * 0.256, 1.562, 0.0), 0.050 * b, 0.062 * b],
		], 8, plate, 0.42)
		facet_up(body, [
			[Vector3(side * 0.250, 1.378, 0.0), 0.090 * b, 0.102 * b],
			[Vector3(side * 0.256, 1.405, 0.0), 0.107 * b, 0.120 * b],
		], 8, plate_sh, 0.42, false)
		# Truppfarben-Band um die Schulterschale
		facet_up(body, [
			[Vector3(side * 0.263, 1.492, 0.0), 0.108 * b, 0.120 * b],
			[Vector3(side * 0.264, 1.520, 0.0), 0.102 * b, 0.114 * b],
		], 8, mark, 0.42, false)
		if heavy:
			if side > 0.0:
				# Große orangefarbene Schulterplatte (rechte Schulter, 212th)
				facet_plate(body, Vector3(0.286, 1.532, 0.0), Vector3(0.285, 0.205, 0.06), ORANGE, rb(0.0, 0.0, -0.26), 8, 0.34, 0.40)
				facet_plate(body, Vector3(0.338, 1.448, 0.0), Vector3(0.255, 0.17, 0.055), ORANGE_DK, rb(0.0, 0.0, -0.48), 8, 0.34, 0.40)
				facet_plate(detail, Vector3(0.380, 1.402, 0.0), Vector3(0.235, 0.024, 0.06), plate_hi, rb(0.0, 0.0, -0.50), 6, 0.30, 0.3)
				facet_plate(detail, Vector3(0.250, 1.562, 0.0), Vector3(0.10, 0.02, 0.20), plate_hi, rb(0.0, 0.0, -0.20), 6, 0.30, 0.3)
			else:
				facet_plate(body, Vector3(-0.29, 1.505, 0.0), Vector3(0.205, 0.135, 0.055), plate, rb(0.0, 0.0, 0.34), 8, 0.34, 0.40)
		elif level >= 3:
			# Veteranen-Schulterschutz links (Stufe 3)
			facet_plate(body, Vector3(-0.288, 1.505, 0.0), Vector3(0.21, 0.14, 0.05), plate_hi, rb(0.0, 0.0, 0.34), 8, 0.34, 0.40)
			facet_plate(detail, Vector3(-0.330, 1.470, 0.0), Vector3(0.20, 0.034, 0.052), mark, rb(0.0, 0.0, 0.34), 6, 0.30, 0.3)
		# --- Oberarm (uarm): Anzugkern + facettierte Panzerhülse -------------------
		_b(rig, ub)
		facet_limb(body, Vector3(x, 1.438, 0.0), Vector3(x, 1.168, 0.0), Vector2(0.060 * b, 0.064 * b), Vector2(0.052 * b, 0.056 * b), 6, SUIT, 0.44)
		facet_up(body, [
			[Vector3(x, 1.405, 0.0), 0.078 * b, 0.082 * b],
			[Vector3(x, 1.335, 0.0), 0.085 * b, 0.089 * b],
			[Vector3(x, 1.212, 0.0), 0.064 * b, 0.067 * b],
		], 8, plate, 0.40)
		facet_plate(body, Vector3(x + side * 0.076 * b, 1.315, 0.0), Vector3(0.165, 0.145, 0.046), plate_sh, sbas, 8, 0.32, 0.40)
		facet_up(detail, [
			[Vector3(x, 1.268, 0.0), 0.076 * b, 0.079 * b],
			[Vector3(x, 1.296, 0.0), 0.081 * b, 0.085 * b],
		], 8, mark, 0.40, false)
		# --- Ellbogen + Unterarm (farm) --------------------------------------------
		_b(rig, fb)
		facet_ball(body, Vector3(x, 1.158, 0.0), 0.060 * b, SUIT, Vector3.ONE, 8, 5)
		if heavy:
			facet_plate(body, Vector3(x + side * 0.012, 1.162, 0.050), Vector3(0.085, 0.085, 0.05), plate_sh, rb(-0.15), 6, 0.32, 0.36)
		facet_limb(body, Vector3(x, 1.15, 0.0), Vector3(x, 0.898, 0.0), Vector2(0.052 * b, 0.056 * b), Vector2(0.045 * b, 0.048 * b), 6, SUIT, 0.44)
		facet_up(body, [
			[Vector3(x, 1.142, 0.0), 0.070 * b, 0.074 * b],
			[Vector3(x, 1.075, 0.0), 0.077 * b, 0.081 * b],
			[Vector3(x, 0.925, 0.0), 0.056 * b, 0.058 * b],
		], 8, plate, 0.40)
		facet_plate(body, Vector3(x + side * 0.061 * b, 1.035, 0.0), Vector3(0.165, 0.16, 0.042), plate_sh, sbas, 8, 0.32, 0.38)
		facet_up(detail, [
			[Vector3(x, 0.966, 0.0), 0.066 * b, 0.069 * b],
			[Vector3(x, 0.990, 0.0), 0.070 * b, 0.073 * b],
		], 8, mark_dk, 0.40, false)
		facet_up(detail, [
			[Vector3(x, 0.905, 0.0), 0.055 * b, 0.057 * b],
			[Vector3(x, 0.934, 0.0), 0.058 * b, 0.060 * b],
		], 8, SUIT_HI, 0.40, false)
		if heavy:
			# Armcomputer am linken Unterarm, Zusatzplatte rechts
			if side < 0.0:
				facet_plate(detail, Vector3(x - 0.048, 1.03, -0.058), Vector3(0.12, 0.082, 0.058), GUN, side_basis(-1.0) * rb(0.0, 0.0, -0.12), 8, 0.34, 0.32)
				facet_plate(glow, Vector3(x - 0.076, 1.048, -0.060), Vector3(0.012, 0.032, 0.046), Color.WHITE, side_basis(-1.0) * rb(0.0, 0.0, -0.12), 4, 0.3, 0.35)
				facet_plate(detail, Vector3(x - 0.076, 1.005, -0.060), Vector3(0.016, 0.022, 0.05), STEEL, side_basis(-1.0) * rb(0.0, 0.0, -0.12), 6, 0.3, 0.3)
			else:
				facet_plate(body, Vector3(x + 0.062, 1.03, -0.028), Vector3(0.14, 0.075, 0.045), plate_sh, sbas, 8, 0.32, 0.38)
		elif level >= 2:
			# Zusatzpanzer am Unterarm
			facet_plate(body, Vector3(x + side * 0.050, 1.05, -0.050), Vector3(0.078, 0.095, 0.046), plate_sh, rb(0.0, 0.0, side * 0.12), 8, 0.32, 0.38)
		# --- Handschuh (hand): facettierte Faust mit Knöchelschutz -------------------
		_b(rig, hb)
		facet_up(body, [
			[Vector3(x, 0.878, -0.002), 0.040, 0.046],
			[Vector3(x, 0.840, -0.004), 0.046, 0.053],
			[Vector3(x, 0.786, -0.008), 0.028, 0.038],
		], 8, SUIT_HI, 0.42)
		facet_plate(body, Vector3(x, 0.864, -0.046), Vector3(0.080, 0.036, 0.036), plate_sh, rb(-0.18), 8, 0.32, 0.36)
		facet_limb(detail, Vector3(x - side * 0.040, 0.852, -0.018), Vector3(x - side * 0.047, 0.812, -0.036), Vector2(0.019, 0.021), Vector2(0.015, 0.017), 6, SUIT, 0.42)
		facet_plate(detail, Vector3(x, 0.806, -0.050), Vector3(0.070, 0.030, 0.028), SUIT, rb(-0.30), 6, 0.32, 0.32)


static func _build_clone_helmet(rig: CharacterRig, body: SurfaceTool, detail: SurfaceTool, glow: SurfaceTool, plate: Color, plate_hi: Color, plate_sh: Color, plate_dk: Color, mark: Color, mark_dk: Color, heavy: bool, level: int, variant: int) -> void:
	var hb := "head"
	_b(rig, hb)
	# --- Halsdichtung ----------------------------------------------------------------
	facet_limb(body, Vector3(0.0, 1.552, 0.004), Vector3(0.0, 1.662, 0.0), Vector2(0.066, 0.064), Vector2(0.080, 0.078), 8, SUIT, 0.44)
	# --- Helmkalotte (Phase II): Kinn → Backen → Schläfen → Scheitel → Krone --------
	facet_up(body, [
		[Vector3(0.0, 1.630, -0.014), 0.076, 0.086],
		[Vector3(0.0, 1.672, -0.012), 0.112, 0.126],
		[Vector3(0.0, 1.750, 0.000), 0.137, 0.153],
		[Vector3(0.0, 1.838, 0.006), 0.132, 0.148],
		[Vector3(0.0, 1.896, 0.008), 0.102, 0.118],
		[Vector3(0.0, 1.924, 0.010), 0.056, 0.066],
	], 10, plate_hi if heavy else plate, 0.38)
	# --- Nackenschutz (ausgestellte Platte hinten) -----------------------------------
	facet_plate(body, Vector3(0.0, 1.664, 0.132), Vector3(0.218, 0.100, 0.060), plate_sh, rb(-0.32), 8, 0.32, 0.38)
	# --- Brauenband + vorgezogene Braue ---------------------------------------------
	facet_up(body, [
		[Vector3(0.0, 1.764, 0.004), 0.143, 0.159],
		[Vector3(0.0, 1.804, 0.004), 0.136, 0.151],
	], 10, plate_hi, 0.38, false)
	facet_plate(body, Vector3(0.0, 1.786, -0.154), Vector3(0.268, 0.052, 0.062), plate_hi, rb(0.24), 8, 0.34, 0.40)
	# --- T-Visor: Augenschlitzband, senkrechter Steg, Wangenwinkel -------------------
	facet_plate(detail, Vector3(0.0, 1.741, -0.150), Vector3(0.226, 0.062, 0.032), GLASS, rb(0.06), 8, 0.26, 0.24)
	facet_plate(detail, Vector3(0.0, 1.688, -0.146), Vector3(0.058, 0.098, 0.034), GLASS, rb(-0.16), 6, 0.26, 0.24)
	for side: float in [-1.0, 1.0]:
		# Visier-Wangenwinkel (folgt der Helmrundung)
		facet_plate(detail, Vector3(side * 0.104, 1.744, -0.122), Vector3(0.032, 0.078, 0.066), GLASS, Basis(Vector3.UP, side * 0.62) * rb(0.06), 6, 0.28, 0.26)
		# Wangenplatten mit Lüftungsschlitzen
		facet_plate(body, Vector3(side * 0.108, 1.682, -0.086), Vector3(0.062, 0.098, 0.070), plate, rb(0.0, side * 0.42, side * -0.10), 8, 0.34, 0.38)
		for k in 2:
			facet_plate(detail, Vector3(side * 0.117, 1.712 - 0.028 * float(k), -0.114), Vector3(0.042, 0.013, 0.036), GUN, rb(0.0, side * 0.36, 0.0), 4, 0.3, 0.35)
		# Atemfilter (Stutzen) an der Backe
		facet_limb(detail, Vector3(side * 0.052, 1.651, -0.124), Vector3(side * 0.052, 1.636, -0.156), Vector2(0.023, 0.023), Vector2(0.019, 0.019), 8, plate_sh, 0.42)
		facet_limb(detail, Vector3(side * 0.052, 1.636, -0.155), Vector3(side * 0.052, 1.632, -0.166), Vector2(0.016, 0.016), Vector2(0.014, 0.014), 8, GUN, 0.42)
	# --- Mundgitter, Kinnlade, Kinnschutz --------------------------------------------
	facet_plate(detail, Vector3(0.0, 1.662, -0.148), Vector3(0.088, 0.058, 0.034), GUN, rb(-0.10), 6, 0.32, 0.30)
	for k in 3:
		facet_plate(detail, Vector3(-0.026 + 0.026 * float(k), 1.662, -0.168), Vector3(0.013, 0.040, 0.014), GUN_HI, rb(-0.10), 4, 0.3, 0.35)
	facet_plate(body, Vector3(0.0, 1.632, -0.106), Vector3(0.132, 0.072, 0.080), plate, rb(-0.30), 8, 0.34, 0.38)
	facet_plate(body, Vector3(0.0, 1.612, -0.122), Vector3(0.100, 0.044, 0.052), plate_sh, rb(-0.42), 8, 0.32, 0.36)
	# --- Ohrenkapseln ----------------------------------------------------------------
	for side: float in [-1.0, 1.0]:
		facet_limb(detail, Vector3(side * 0.132, 1.752, 0.004), Vector3(side * 0.174, 1.752, 0.004), Vector2(0.048, 0.048), Vector2(0.042, 0.042), 8, plate_sh, 0.42)
		facet_limb(detail, Vector3(side * 0.174, 1.752, 0.004), Vector3(side * 0.188, 1.752, 0.004), Vector2(0.024, 0.024), Vector2(0.020, 0.020), 8, GUN, 0.42)
	# --- Scheitelkamm mit Truppfarbe -------------------------------------------------
	var crest_bas := side_basis(1.0)
	facet_plate(body, Vector3(0.0, 1.918, 0.012), Vector3(0.236, 0.058, 0.050), plate_hi, crest_bas, 6, 0.32, 0.30)
	facet_plate(detail, Vector3(0.0, 1.894, -0.096), Vector3(0.076, 0.032, 0.052), mark, rb(0.42), 6, 0.30, 0.28)
	if heavy:
		facet_plate(detail, Vector3(0.0, 1.872, 0.106), Vector3(0.064, 0.044, 0.052), mark, rb(-0.30), 6, 0.30, 0.28)
		for side: float in [-1.0, 1.0]:
			facet_plate(detail, Vector3(side * 0.133, 1.668, -0.104), Vector3(0.028, 0.070, 0.036), mark, rb(0.0, side * 0.30, side * -0.34), 6, 0.30, 0.28)
	else:
		for side: float in [-1.0, 1.0]:
			# Schläfenstreifen (501st) – laufen über die Helmseite
			facet_plate(detail, Vector3(side * 0.136, 1.804, 0.038), Vector3(0.106, 0.030, 0.044), mark, side_basis(side) * rb(-0.32, 0.0, 0.0), 6, 0.30, 0.28)
			if variant == 1:
				facet_plate(detail, Vector3(side * 0.142, 1.798, -0.030), Vector3(0.030, 0.028, 0.040), mark, side_basis(side) * rb(0.0, 0.0, side * -0.20), 6, 0.30, 0.28)
	# --- Zusatzoptik / Veteranensensor ------------------------------------------------
	if heavy:
		# Makrofernglas links am Helm
		facet_limb(detail, Vector3(-0.146, 1.802, -0.016), Vector3(-0.146, 1.802, -0.118), Vector2(0.028, 0.028), Vector2(0.024, 0.024), 6, GUN, 0.42)
		facet_limb(detail, Vector3(-0.146, 1.802, -0.118), Vector3(-0.146, 1.802, -0.138), Vector2(0.024, 0.024), Vector2(0.020, 0.020), 8, GUN_HI, 0.42)
		facet_plate(glow, Vector3(-0.146, 1.802, -0.146), Vector3(0.028, 0.028, 0.012), Color.WHITE, Basis.IDENTITY, 6, 0.3, 0.35)
		facet_plate(detail, Vector3(-0.132, 1.800, 0.006), Vector3(0.052, 0.042, 0.055), GUN, side_basis(-1.0), 6, 0.34, 0.3)
		if level >= 2:
			# Stufe 2: Ausleger mit zweiter Optik und Helmantenne
			facet_plate(detail, Vector3(-0.160, 1.846, -0.030), Vector3(0.042, 0.085, 0.044), GUN, side_basis(-1.0), 6, 0.34, 0.3)
			facet_plate(glow, Vector3(-0.172, 1.864, -0.060), Vector3(0.018, 0.018, 0.014), Color.WHITE, Basis.IDENTITY, 4, 0.3, 0.4)
			limb(detail, rig, hb, Vector3(0.148, 1.80, 0.05), Vector3(0.164, 1.952, 0.076), 0.007, 0.004, 5, GUN)
		if level >= 3:
			# Stufe 3: verstärkter Helmkamm, Nackenschild und Zielbalken
			facet_plate(body, Vector3(0.0, 1.930, 0.030), Vector3(0.165, 0.040, 0.060), plate_hi, crest_bas, 6, 0.32, 0.3)
			facet_plate(body, Vector3(0.0, 1.652, 0.146), Vector3(0.242, 0.100, 0.054), plate_sh, rb(-0.22), 8, 0.32, 0.36)
			facet_plate(detail, Vector3(0.0, 1.808, -0.156), Vector3(0.178, 0.024, 0.032), ORANGE_DK, rb(0.24), 6, 0.30, 0.28)
	elif level >= 3:
		# 501st-Veteran: Sensor am rechten Helm
		facet_plate(detail, Vector3(0.150, 1.786, -0.018), Vector3(0.056, 0.112, 0.048), GUN, side_basis(1.0), 6, 0.34, 0.30)
		facet_limb(detail, Vector3(0.152, 1.836, -0.012), Vector3(0.152, 1.836, -0.086), Vector2(0.022, 0.022), Vector2(0.018, 0.018), 6, GUN_HI, 0.42)
		facet_plate(glow, Vector3(0.152, 1.836, -0.090), Vector3(0.016, 0.020, 0.012), Color.WHITE, Basis.IDENTITY, 4, 0.3, 0.4)


# =====================================================================================
#  ANAKIN SKYWALKER
# =====================================================================================

static func build_anakin(rig: CharacterRig, body: SurfaceTool, detail: SurfaceTool, skin: SurfaceTool, glow: SurfaceTool, level: int) -> void:
	# Stofffarben (jedi_cloth läuft mit linearen Farbwerten – dunkle Zahlen = sichtbare Robe)
	var robe := Color(0.115, 0.075, 0.045)
	var robe_dk := Color(0.06, 0.04, 0.026)
	var robe_hi := Color(0.175, 0.115, 0.07)
	var tunic := Color(0.26, 0.185, 0.11)
	var tunic_hi := Color(0.36, 0.26, 0.16)
	var tunic_dk := Color(0.13, 0.09, 0.055)
	var tabard := Color(0.20, 0.14, 0.085)
	var tabard_hi := Color(0.31, 0.22, 0.13)
	var pants := Color(0.05, 0.045, 0.045)
	var pants_hi := Color(0.075, 0.068, 0.065)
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
	_build_anakin_arms(rig, skin, body, detail, glow, sk, tunic, tunic_hi, robe, robe_hi, leather, leather_dk, glove, steel, steel_dk, gold, level)
	_build_anakin_head(rig, skin, sk, sk_sh, hair, hair_hi, level)


static func _build_anakin_legs(rig: CharacterRig, body: SurfaceTool, detail: SurfaceTool, pants: Color, pants_hi: Color, boots: Color, leather: Color, leather_dk: Color, leather_hi: Color, steel: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var s := "l" if side < 0.0 else "r"
		var x: float = side * 0.10
		var sbas := side_basis(side)
		var tb := "thigh_" + s
		_b(rig, tb)
		# Oberschenkel: Hose mit faltenförmigem Facettenwurf
		facet_up(body, [
			[Vector3(x, 0.925, 0.004), 0.086, 0.090],
			[Vector3(x, 0.845, 0.004), 0.098, 0.100],
			[Vector3(x, 0.705, 0.002), 0.090, 0.094],
			[Vector3(x, 0.570, 0.006), 0.080, 0.084],
			[Vector3(x, 0.512, 0.008), 0.070, 0.074],
		], 8, pants, 0.42)
		# Diagonale Stofffalten (erhabene Kämme)
		facet_limb(body, Vector3(x - side * 0.052, 0.862, -0.070), Vector3(x + side * 0.042, 0.748, -0.088), Vector2(0.030, 0.022), Vector2(0.022, 0.015), 6, pants_hi, 0.42)
		facet_limb(body, Vector3(x + side * 0.058, 0.665, -0.064), Vector3(x - side * 0.028, 0.582, -0.076), Vector2(0.026, 0.020), Vector2(0.018, 0.014), 6, pants_hi, 0.42)
		facet_plate(body, Vector3(x + side * 0.062, 0.79, 0.030), Vector3(0.085, 0.20, 0.036), pants_hi, side_basis(side) * rb(0.12, 0.0, 0.0), 6, 0.35, 0.40)
		# Lederschlaufe am unteren Oberschenkel
		facet_up(detail, [
			[Vector3(x, 0.548, 0.006), 0.086, 0.090],
			[Vector3(x, 0.584, 0.005), 0.083, 0.087],
		], 8, leather_dk, 0.42, false)
		if side > 0.0:
			facet_up(detail, [
				[Vector3(x, 0.722, 0.003), 0.102, 0.106],
				[Vector3(x, 0.752, 0.003), 0.100, 0.104],
			], 8, leather, 0.42, false)
			# Beintasche außen rechts mit Klappe
			facet_plate(detail, Vector3(x + 0.098, 0.700, -0.022), Vector3(0.100, 0.115, 0.062), leather_dk, sbas, 8, 0.34, 0.34)
			facet_plate(detail, Vector3(x + 0.104, 0.752, -0.022), Vector3(0.106, 0.030, 0.070), leather, sbas, 8, 0.30, 0.30)
		else:
			facet_up(detail, [
				[Vector3(x, 0.690, 0.003), 0.099, 0.103],
				[Vector3(x, 0.716, 0.003), 0.098, 0.102],
			], 8, leather_dk, 0.42, false)
		# --- Knie und Stiefelschaft (shin) ----------------------------------------
		var sb := "shin_" + s
		_b(rig, sb)
		facet_ball(body, Vector3(x, 0.487, -0.004), 0.070, pants, Vector3.ONE, 8, 5)
		facet_plate(detail, Vector3(x, 0.495, -0.070), Vector3(0.106, 0.140, 0.060), leather_dk, rb(0.12), 6, 0.36, 0.42)
		facet_plate(detail, Vector3(x, 0.505, -0.104), Vector3(0.066, 0.070, 0.028), leather, rb(0.12), 6, 0.32, 0.30)
		facet_up(body, [
			[Vector3(x, 0.462, 0.004), 0.088, 0.094],
			[Vector3(x, 0.400, 0.004), 0.094, 0.100],
			[Vector3(x, 0.260, 0.004), 0.082, 0.088],
			[Vector3(x, 0.128, 0.008), 0.076, 0.082],
		], 8, boots, 0.40)
		# Stiefelstulpe (breiter Umschlag)
		facet_up(body, [
			[Vector3(x, 0.424, 0.004), 0.101, 0.107],
			[Vector3(x, 0.446, 0.004), 0.102, 0.108],
			[Vector3(x, 0.466, 0.004), 0.094, 0.100],
		], 8, leather, 0.40, false)
		# Schienbeinleder mit Schnallen und Wadenlasche
		facet_plate(detail, Vector3(x, 0.290, -0.082), Vector3(0.092, 0.255, 0.042), leather, rb(0.06), 8, 0.34, 0.36)
		for k in 3:
			facet_plate(detail, Vector3(x, 0.205 + 0.07 * float(k), -0.101), Vector3(0.096, 0.019, 0.028), steel, rb(0.06), 6, 0.30, 0.28)
		facet_plate(detail, Vector3(x, 0.205, 0.086), Vector3(0.084, 0.16, 0.040), leather_dk, rb(-0.10), 8, 0.32, 0.36)
		# --- Stiefel (foot) ---------------------------------------------------------
		var fb := "foot_" + s
		_b(rig, fb)
		facet_limb(body, Vector3(x, 0.122, 0.008), Vector3(x, 0.052, 0.0), Vector2(0.070, 0.075), Vector2(0.068, 0.072), 8, boots, 0.42)
		loft_sections(body, [
			[Vector3(x, 0.058, 0.086), 0.056, 0.052],
			[Vector3(x, 0.062, 0.025), 0.068, 0.068],
			[Vector3(x, 0.055, -0.060), 0.070, 0.062],
			[Vector3(x, 0.044, -0.150), 0.060, 0.044],
			[Vector3(x, 0.036, -0.200), 0.040, 0.026],
		], Vector3.RIGHT, Vector3.UP, 8, boots, 0.40)
		facet_plate(detail, Vector3(x, 0.014, -0.052), Vector3(0.152, 0.300, 0.028), Color(0.04, 0.035, 0.03), Basis(Vector3.RIGHT, -PI * 0.5), 8, 0.25, 0.28)
		facet_plate(body, Vector3(x, 0.048, -0.196), Vector3(0.108, 0.064, 0.050), boots, rb(-0.25), 8, 0.32, 0.38)
		facet_plate(detail, Vector3(x, 0.100, -0.108), Vector3(0.058, 0.036, 0.060), leather_hi, rb(-0.45), 6, 0.30, 0.30)
		facet_plate(detail, Vector3(x, 0.100, -0.032), Vector3(0.146, 0.028, 0.034), leather, rb(0.10), 8, 0.30, 0.30)
		facet_plate(body, Vector3(x, 0.078, 0.086), Vector3(0.110, 0.082, 0.050), boots, rb(-0.22), 8, 0.32, 0.36)


static func _build_anakin_pelvis(rig: CharacterRig, body: SurfaceTool, detail: SurfaceTool, glow: SurfaceTool, pants: Color, tunic: Color, _robe: Color, _robe_dk: Color, tabard: Color, tabard_hi: Color, leather: Color, leather_dk: Color, _leather_hi: Color, steel: Color, gold: Color, level: int) -> void:
	var pb := "pelvis"
	_b(rig, pb)
	# Becken (Hose) und Tunika-Schoss
	facet_up(body, [
		[Vector3(0.0, 0.900, 0.0), 0.148, 0.096],
		[Vector3(0.0, 0.958, 0.0), 0.172, 0.108],
		[Vector3(0.0, 1.020, 0.0), 0.164, 0.104],
	], 8, pants, 0.42)
	facet_up(body, [
		[Vector3(0.0, 0.950, 0.0), 0.188, 0.122],
		[Vector3(0.0, 1.005, 0.0), 0.186, 0.120],
		[Vector3(0.0, 1.045, 0.0), 0.174, 0.110],
	], 8, tunic, 0.42, false)
	# Tabarde: vorn (lang, gebaucht, mit hellem Saum), seitlich, hinten
	facet_panel(body, Vector3(0.0, 1.020, -0.116), Vector3(0.0, 0.430, -0.148), Vector2(0.100, 0.022), Vector2(0.106, 0.020), Vector3.RIGHT, Vector3.BACK, tabard, 0.30, 0.14)
	facet_plate(body, Vector3(0.0, 0.442, -0.150), Vector3(0.210, 0.075, 0.048), tabard_hi, rb(-0.045), 8, 0.30, 0.32)
	facet_plate(detail, Vector3(0.0, 0.735, -0.154), Vector3(0.030, 0.530, 0.020), leather_dk, rb(-0.04), 6, 0.30, 0.28)
	for side: float in [-1.0, 1.0]:
		facet_panel(body, Vector3(side * 0.170, 1.010, -0.012), Vector3(side * 0.196, 0.500, -0.016), Vector2(0.096, 0.022), Vector2(0.102, 0.020), Vector3.BACK, Vector3.RIGHT, tabard, 0.30, 0.10)
		facet_plate(body, Vector3(side * 0.198, 0.512, -0.016), Vector3(0.208, 0.060, 0.048), tabard_hi, side_basis(side) * rb(0.0, 0.0, side * 0.07), 8, 0.30, 0.30)
	facet_panel(body, Vector3(0.0, 1.000, 0.108), Vector3(0.0, 0.640, 0.140), Vector2(0.126, 0.020), Vector2(0.130, 0.018), Vector3.RIGHT, Vector3.BACK, tabard, 0.30, 0.14)
	facet_plate(body, Vector3(0.0, 0.642, 0.140), Vector3(0.258, 0.058, 0.046), tabard_hi, rb(0.05), 8, 0.30, 0.30)
	# Gürtel als facettiertes Band mit großer Schnalle
	facet_up(detail, [
		[Vector3(0.0, 1.010, 0.0), 0.178, 0.113],
		[Vector3(0.0, 1.040, 0.0), 0.184, 0.117],
		[Vector3(0.0, 1.072, 0.0), 0.178, 0.113],
	], 8, leather_dk, 0.42, false)
	facet_plate(detail, Vector3(0.0, 1.040, -0.121), Vector3(0.090, 0.064, 0.032), steel, Basis.IDENTITY, 6, 0.34, 0.30)
	facet_plate(detail, Vector3(0.0, 1.040, -0.138), Vector3(0.050, 0.038, 0.020), gold, Basis.IDENTITY, 6, 0.30, 0.25)
	for side: float in [-1.0, 1.0]:
		# Große Seitentaschen mit Klappe (Ledertasche für Werkzeug/Ersatzteile)
		facet_plate(detail, Vector3(side * 0.156, 0.982, -0.100), Vector3(0.084, 0.118, 0.064), leather, rb(0.0, side * -0.28, 0.0), 8, 0.34, 0.32)
		facet_plate(detail, Vector3(side * 0.160, 1.030, -0.105), Vector3(0.090, 0.034, 0.070), leather_dk, rb(0.0, side * -0.28, 0.0), 8, 0.30, 0.30)
		facet_plate(detail, Vector3(side * 0.158, 1.000, -0.136), Vector3(0.024, 0.024, 0.014), gold, Basis(Vector3.UP, side * -0.28), 4, 0.3, 0.35)
		# Rückentaschen
		facet_plate(detail, Vector3(side * 0.102, 0.988, 0.122), Vector3(0.092, 0.102, 0.054), leather_dk, rb(0.08), 8, 0.32, 0.32)
		facet_plate(detail, Vector3(side * 0.102, 1.028, 0.127), Vector3(0.096, 0.028, 0.060), leather, rb(0.08), 8, 0.30, 0.30)
	# Kommunikator + Lichtschwert-Kristallbehälter (glüht ab Stufe 3)
	facet_plate(detail, Vector3(-0.130, 1.040, 0.102), Vector3(0.066, 0.052, 0.060), steel, rb(0.0, 0.4, 0.0), 6, 0.34, 0.30)
	_b(rig, pb)
	HothGeometry.add_box_basis(glow, Vector3(-0.134, 1.040, 0.128), Vector3(0.022, 0.016, 0.010), Color.WHITE, rb(0.0, 0.4, 0.0))
	if level >= 3:
		facet_limb(detail, Vector3(0.115, 0.988, 0.126), Vector3(0.115, 1.062, 0.126), Vector2(0.026, 0.026), Vector2(0.026, 0.026), 6, gold, 0.42)
		facet_plate(glow, Vector3(0.115, 1.045, 0.152), Vector3(0.022, 0.042, 0.014), Color.WHITE, Basis.IDENTITY, 4, 0.3, 0.35)
	else:
		facet_limb(detail, Vector3(0.115, 0.990, 0.126), Vector3(0.115, 1.058, 0.126), Vector2(0.025, 0.025), Vector2(0.025, 0.025), 6, steel.darkened(0.35), 0.42)


static func _build_anakin_torso(rig: CharacterRig, body: SurfaceTool, detail: SurfaceTool, glow: SurfaceTool, tunic: Color, tunic_hi: Color, tunic_dk: Color, robe: Color, robe_dk: Color, robe_hi: Color, tabard: Color, tabard_hi: Color, leather: Color, leather_dk: Color, steel: Color, steel_dk: Color, gold: Color, level: int) -> void:
	# --- Bauch (spine): Tunika mit gewickelten Schärpenbändern ---------------------
	var sb := "spine"
	_b(rig, sb)
	facet_up(body, [
		[Vector3(0.0, 1.028, 0.0), 0.152, 0.100],
		[Vector3(0.0, 1.110, -0.002), 0.142, 0.096],
		[Vector3(0.0, 1.205, 0.0), 0.150, 0.099],
	], 8, tunic, 0.42)
	# Zwei schräg gewickelte Schärpenbänder (facettierte Ringe entlang X)
	facet_loft(body, Vector3(-0.170, 1.112, 0.0), Vector3(0.170, 1.078, 0.0), [[0.0, Vector2(0.036, 0.104)], [0.5, Vector2(0.040, 0.109)], [1.0, Vector2(0.036, 0.104)]], 8, tabard, 0.42)
	facet_loft(body, Vector3(-0.170, 1.060, 0.0), Vector3(0.170, 1.090, 0.0), [[0.0, Vector2(0.030, 0.106)], [0.5, Vector2(0.034, 0.110)], [1.0, Vector2(0.030, 0.106)]], 8, tabard_hi, 0.42)
	# Knoten mit Goldschließe und herabhängendem Bandende
	facet_plate(detail, Vector3(-0.030, 1.088, -0.112), Vector3(0.078, 0.090, 0.042), leather_dk, rb(0.0, 0.0, 0.32), 8, 0.34, 0.34)
	facet_plate(detail, Vector3(-0.034, 1.088, -0.136), Vector3(0.042, 0.046, 0.018), gold, rb(0.0, 0.0, 0.42), 4, 0.3, 0.35)
	facet_panel(body, Vector3(-0.056, 1.056, -0.108), Vector3(-0.088, 0.862, -0.124), Vector2(0.030, 0.014), Vector2(0.024, 0.012), Vector3.RIGHT, Vector3.BACK, tabard, 0.30, 0.12)
	# Seitliche Tunikazipfel über der Hüfte
	for side: float in [-1.0, 1.0]:
		facet_panel(body, Vector3(side * 0.150, 1.07, -0.006), Vector3(side * 0.172, 0.90, -0.004), Vector2(0.026, 0.090), Vector2(0.024, 0.100), Vector3.BACK, Vector3.RIGHT, tunic_hi, 0.30, 0.08)
	# --- Brustkorb (chest): Tunika, Revers, Robenmantel, Kragen --------------------
	var cb := "chest"
	_b(rig, cb)
	facet_up(body, [
		[Vector3(0.0, 1.205, 0.0), 0.154, 0.101],
		[Vector3(0.0, 1.285, -0.002), 0.184, 0.114],
		[Vector3(0.0, 1.390, 0.0), 0.207, 0.122],
		[Vector3(0.0, 1.470, 0.004), 0.212, 0.120],
		[Vector3(0.0, 1.528, 0.008), 0.178, 0.104],
	], 8, tunic, 0.42)
	# Oberer Tunika-Absatz (heller Brustbereich)
	facet_plate(body, Vector3(0.0, 1.442, -0.118), Vector3(0.30, 0.10, 0.040), tunic_hi, rb(0.04), 8, 0.34, 0.38)
	# Dunkler Innenteil des V-Ausschnitts + gekreuzte Reversbahnen (schmaler, weniger als schwarze Fläche)
	facet_plate(body, Vector3(0.0, 1.398, -0.120), Vector3(0.104, 0.200, 0.030), robe_dk, Basis.IDENTITY, 4, 0.34, 0.45)
	facet_panel(body, Vector3(-0.108, 1.490, -0.112), Vector3(0.048, 1.225, -0.112), Vector2(0.042, 0.018), Vector2(0.034, 0.016), Vector3.RIGHT, Vector3.BACK, tabard_hi, 0.30, 0.14)
	facet_panel(body, Vector3(0.108, 1.490, -0.112), Vector3(-0.048, 1.258, -0.112), Vector2(0.042, 0.018), Vector2(0.032, 0.016), Vector3.RIGHT, Vector3.BACK, tabard_hi, 0.30, 0.14)
	# Robenmantel über den Schultern (facettierte Kappen) + Kragen
	for side: float in [-1.0, 1.0]:
		facet_up(body, [
			[Vector3(side * 0.248, 1.440, 0.004), 0.094, 0.112],
			[Vector3(side * 0.272, 1.488, 0.008), 0.108, 0.120],
			[Vector3(side * 0.252, 1.535, 0.012), 0.090, 0.104],
			[Vector3(side * 0.200, 1.562, 0.014), 0.050, 0.064],
		], 8, robe, 0.42)
		facet_plate(body, Vector3(side * 0.262, 1.536, 0.004), Vector3(0.168, 0.048, 0.246), robe_hi, rb(0.03, 0.0, -side * 0.30), 8, 0.34, 0.40)
		# Offene Robenvorderkanten neben der Tunika
		facet_panel(body, Vector3(side * 0.186, 1.500, -0.090), Vector3(side * 0.200, 1.212, -0.098), Vector2(0.042, 0.030), Vector2(0.036, 0.028), Vector3.RIGHT, Vector3.BACK, robe, 0.30, 0.12)
		facet_panel(body, Vector3(side * 0.164, 1.476, -0.108), Vector3(side * 0.178, 1.222, -0.114), Vector2(0.012, 0.018), Vector2(0.012, 0.017), Vector3.RIGHT, Vector3.BACK, robe_hi, 0.30, 0.08)
	# Stehkragen (facettiert, hinten hochgezogen) mit hellem Innenfutter
	facet_up(body, [
		[Vector3(0.0, 1.515, 0.074), 0.100, 0.056],
		[Vector3(0.0, 1.566, 0.082), 0.122, 0.066],
		[Vector3(0.0, 1.618, 0.090), 0.118, 0.058],
	], 8, robe, 0.36)
	facet_up(body, [
		[Vector3(0.0, 1.530, 0.070), 0.086, 0.050],
		[Vector3(0.0, 1.604, 0.084), 0.102, 0.056],
	], 8, robe_hi, 0.36, false)
	facet_plate(body, Vector3(0.0, 1.516, -0.106), Vector3(0.104, 0.052, 0.038), robe_hi, rb(0.30), 6, 0.34, 0.34)
	# Rückenteil der Robe (Grundlage für den Umhang)
	facet_plate(body, Vector3(0.0, 1.382, 0.114), Vector3(0.42, 0.312, 0.062), robe, rb(0.02), 8, 0.30, 0.38)
	facet_plate(body, Vector3(0.0, 1.496, 0.120), Vector3(0.342, 0.078, 0.062), robe_hi, rb(-0.18), 8, 0.32, 0.38)
	# --- Stufe 2: voller Umhang an zwei Umhang-Knochen (cape_l/cape_r) ------------
	if level >= 2:
		for side: float in [-1.0, 1.0]:
			var bone := "cape_l" if side < 0.0 else "cape_r"
			var cx: float = side * 0.118
			_b(rig, bone)
			# Hauptbahn des Umhangs (breites, leicht gebauchtes Stoffblatt) mit Falltenkämmen
			facet_panel(body, Vector3(cx, 1.500, 0.152), Vector3(cx + side * 0.016, 0.470, 0.238), Vector2(0.122, 0.024), Vector2(0.134, 0.020), Vector3.RIGHT, Vector3.BACK, robe, 0.30, 0.20, Vector3(0.0, 0.0, 0.022))
			facet_limb(body, Vector3(cx - side * 0.034, 1.45, 0.168), Vector3(cx - side * 0.030, 0.50, 0.250), Vector2(0.028, 0.022), Vector2(0.034, 0.020), 6, robe_dk, 0.36)
			facet_limb(body, Vector3(cx + side * 0.060, 1.44, 0.170), Vector3(cx + side * 0.070, 0.51, 0.246), Vector2(0.026, 0.021), Vector2(0.032, 0.020), 6, robe_hi, 0.36)
			facet_limb(body, Vector3(cx + side * 0.012, 1.40, 0.184), Vector3(cx + side * 0.018, 0.56, 0.262), Vector2(0.034, 0.023), Vector2(0.038, 0.020), 6, robe, 0.36)
			# Saum mit heller Kante
			facet_plate(body, Vector3(cx + side * 0.016, 0.486, 0.246), Vector3(0.264, 0.078, 0.054), robe_hi, rb(0.085), 8, 0.30, 0.32)
			facet_plate(body, Vector3(cx + side * 0.016, 0.450, 0.256), Vector3(0.266, 0.028, 0.044), tabard_hi, rb(0.085), 8, 0.30, 0.30)
			# Seitliche Mantelbahn (schmal, hinter der Schulter – lässt Tunika und Arme frei)
			facet_panel(body, Vector3(side * 0.258, 1.470, 0.122), Vector3(side * 0.292, 0.990, 0.162), Vector2(0.072, 0.022), Vector2(0.080, 0.020), Vector3.BACK, Vector3.RIGHT, robe, 0.30, 0.12)
			facet_plate(body, Vector3(side * 0.292, 0.994, 0.162), Vector3(0.166, 0.040, 0.048), robe_dk, side_basis(side) * rb(0.0, 0.0, side * 0.07), 6, 0.30, 0.30)
	# --- Stufe 3: „Auserwählter“ – Schulterplatten, Brustspange, Kristall ---------
	if level >= 3:
		_b(rig, cb)
		for side: float in [-1.0, 1.0]:
			# Facettierte Stahl-Schulterplatten (zwei Lagen) mit Goldkante
			facet_plate(detail, Vector3(side * 0.268, 1.548, -0.008), Vector3(0.290, 0.182, 0.058), steel, rb(0.03, 0.0, -side * 0.30), 8, 0.34, 0.40)
			facet_plate(detail, Vector3(side * 0.308, 1.494, -0.008), Vector3(0.265, 0.150, 0.052), steel_dk, rb(0.03, 0.0, -side * 0.46), 8, 0.34, 0.40)
			facet_plate(detail, Vector3(side * 0.278, 1.566, -0.008), Vector3(0.270, 0.050, 0.062), gold, rb(0.03, 0.0, -side * 0.30), 6, 0.30, 0.30)
			# Brustkante aus Stahl mit Goldniet
			facet_panel(detail, Vector3(side * 0.100, 1.520, -0.120), Vector3(side * 0.100, 1.300, -0.122), Vector2(0.020, 0.020), Vector2(0.018, 0.018), Vector3.RIGHT, Vector3.BACK, steel, 0.30, 0.10)
			facet_plate(detail, Vector3(side * 0.100, 1.512, -0.136), Vector3(0.046, 0.038, 0.044), gold, rb(0.28), 6, 0.34, 0.34)
		# Große Mantelschließe (Sechseck) mit blauem Kyber-Kristall (leuchtet)
		facet_plate(detail, Vector3(0.0, 1.420, -0.152), Vector3(0.118, 0.104, 0.044), steel, rb(0.05), 6, 0.36, 0.36)
		facet_plate(detail, Vector3(0.0, 1.420, -0.178), Vector3(0.074, 0.064, 0.028), steel_dk, rb(0.05), 6, 0.34, 0.36)
		facet_plate(glow, Vector3(0.0, 1.420, -0.194), Vector3(0.042, 0.042, 0.018), Color.WHITE, rb(0.05, 0.0, PI * 0.25), 4, 0.3, 0.45)
		facet_plate(detail, Vector3(0.0, 1.506, -0.134), Vector3(0.264, 0.034, 0.040), steel, rb(0.28), 8, 0.30, 0.30)
		facet_plate(detail, Vector3(0.0, 1.322, -0.118), Vector3(0.224, 0.036, 0.050), steel_dk, rb(0.02), 8, 0.30, 0.30)
	elif level == 1:
		# Stufe 1: schlichter Stoffmantel ohne großen Umhang, nur kurze Schulterklappe hinten
		facet_plate(body, Vector3(0.0, 1.468, 0.152), Vector3(0.36, 0.14, 0.046), robe_hi, rb(0.10), 8, 0.32, 0.38)


static func _build_anakin_arms(rig: CharacterRig, skin: SurfaceTool, body: SurfaceTool, detail: SurfaceTool, glow: SurfaceTool, sk: Color, tunic: Color, tunic_hi: Color, robe: Color, robe_hi: Color, leather: Color, leather_dk: Color, glove: Color, steel: Color, steel_dk: Color, gold: Color, level: int) -> void:
	for side: float in [-1.0, 1.0]:
		var s := "l" if side < 0.0 else "r"
		var x: float = side * 0.22
		var sbas := side_basis(side)
		var cb := "clav_" + s
		var ub := "uarm_" + s
		var fb := "farm_" + s
		var hb := "hand_" + s
		# --- Schulter (clav): runde, anliegende Robenkappe mit heller Kante und Lederriemen --
		_b(rig, cb)
		facet_ball(body, Vector3(side * 0.238, 1.438, 0.0), 0.082, robe, Vector3(1.10, 0.82, 1.02), 8, 5)
		facet_plate(body, Vector3(side * 0.254, 1.496, 0.004), Vector3(0.150, 0.052, 0.168), robe_hi, rb(0.03, 0.0, -side * 0.34), 8, 0.34, 0.42)
		facet_panel(body, Vector3(side * 0.238, 1.474, 0.006), Vector3(side * 0.292, 1.368, 0.004), Vector2(0.086, 0.024), Vector2(0.070, 0.020), Vector3.BACK, Vector3.RIGHT, robe, 0.30, 0.12)
		facet_panel(body, Vector3(side * 0.284, 1.386, 0.004), Vector3(side * 0.306, 1.304, 0.002), Vector2(0.076, 0.020), Vector2(0.062, 0.018), Vector3.BACK, Vector3.RIGHT, robe_hi, 0.30, 0.10)
		facet_plate(detail, Vector3(side * 0.246, 1.478, 0.004), Vector3(0.036, 0.112, 0.170), leather_dk, rb(0.0, 0.0, -side * 0.30), 6, 0.32, 0.40)
		# --- Oberarm (uarm): weiter Ärmel mit Faltenkamm -------------------------
		_b(rig, ub)
		facet_limb(body, Vector3(x, 1.44, 0.0), Vector3(x, 1.15, 0.0), Vector2(0.064, 0.068), Vector2(0.052, 0.056), 6, tunic, 0.44)
		facet_up(body, [
			[Vector3(x, 1.425, 0.0), 0.078, 0.084],
			[Vector3(x, 1.360, 0.0), 0.087, 0.093],
			[Vector3(x, 1.245, 0.0), 0.080, 0.086],
			[Vector3(x, 1.155, 0.0), 0.070, 0.076],
		], 8, tunic, 0.42)
		facet_limb(body, Vector3(x + side * 0.060, 1.372, -0.022), Vector3(x + side * 0.058, 1.225, -0.032), Vector2(0.026, 0.022), Vector2(0.020, 0.016), 6, tunic_hi, 0.42)
		facet_limb(body, Vector3(x - side * 0.030, 1.330, 0.058), Vector3(x - side * 0.026, 1.205, 0.052), Vector2(0.024, 0.020), Vector2(0.018, 0.015), 6, tunic_hi, 0.42)
		# --- Unterarm (farm) ------------------------------------------------------
		if side > 0.0:
			# Mechanischer rechter Arm: Ärmel endet am Ellbogen, Prothese mit Facettensegmenten
			_b(rig, fb)
			ball(detail, rig, fb, Vector3(x, 1.158, 0.0), 0.064, steel_dk, Vector3(1.0, 0.95, 1.0), 8, 5)
			facet_up(detail, [
				[Vector3(x, 1.150, 0.0), 0.058, 0.062],
				[Vector3(x, 1.105, 0.0), 0.068, 0.072],
				[Vector3(x, 1.030, 0.0), 0.060, 0.064],
			], 8, steel, 0.40)
			facet_up(detail, [
				[Vector3(x, 1.012, 0.0), 0.062, 0.066],
				[Vector3(x, 1.040, 0.0), 0.064, 0.068],
			], 8, steel_dk, 0.40, false)
			facet_up(detail, [
				[Vector3(x, 1.028, 0.0), 0.055, 0.059],
				[Vector3(x, 0.975, 0.0), 0.060, 0.064],
				[Vector3(x, 0.912, 0.0), 0.050, 0.054],
			], 8, steel, 0.40)
			facet_up(detail, [
				[Vector3(x, 0.940, 0.0), 0.058, 0.061],
				[Vector3(x, 0.966, 0.0), 0.060, 0.064],
			], 8, steel_dk, 0.40, false)
			# Außenliegende Kolbenstange (Gold) und Panzerplatte
			facet_limb(detail, Vector3(x + side * 0.054, 1.095, 0.022), Vector3(x + side * 0.047, 0.948, 0.028), Vector2(0.014, 0.014), Vector2(0.012, 0.012), 6, gold, 0.42)
			facet_plate(detail, Vector3(x + side * 0.060, 1.078, 0.0), Vector3(0.160, 0.056, 0.038), steel_dk, sbas, 8, 0.34, 0.38)
			if level >= 3:
				# Verstärkte Gold-/Stahlschiene und Kontrolllicht an der Prothese
				facet_plate(detail, Vector3(x + side * 0.064, 1.045, -0.004), Vector3(0.098, 0.082, 0.040), steel, sbas * rb(0.0, 0.0, 0.06), 6, 0.34, 0.34)
				facet_plate(detail, Vector3(x + side * 0.078, 1.063, -0.004), Vector3(0.040, 0.036, 0.024), gold, sbas, 6, 0.30, 0.30)
				facet_plate(glow, Vector3(x + side * 0.092, 1.028, -0.004), Vector3(0.020, 0.032, 0.014), Color.WHITE, sbas, 4, 0.3, 0.35)
			else:
				facet_plate(detail, Vector3(x + side * 0.062, 1.040, -0.012), Vector3(0.086, 0.072, 0.038), steel_dk, sbas, 6, 0.34, 0.34)
			# Handschuh mit Stahlknöcheln
			_b(rig, hb)
			facet_up(detail, [
				[Vector3(x, 0.880, -0.002), 0.040, 0.046],
				[Vector3(x, 0.848, -0.006), 0.046, 0.053],
				[Vector3(x, 0.808, -0.008), 0.042, 0.050],
				[Vector3(x, 0.786, -0.010), 0.028, 0.038],
			], 8, glove, 0.42)
			facet_plate(detail, Vector3(x, 0.866, -0.046), Vector3(0.080, 0.036, 0.036), steel, rb(-0.18), 8, 0.32, 0.36)
			facet_limb(detail, Vector3(x - side * 0.040, 0.852, -0.018), Vector3(x - side * 0.047, 0.812, -0.036), Vector2(0.019, 0.021), Vector2(0.015, 0.017), 6, steel_dk, 0.42)
			facet_up(detail, [
				[Vector3(x, 0.898, 0.0), 0.050, 0.056],
				[Vector3(x, 0.922, 0.0), 0.046, 0.052],
			], 8, steel_dk, 0.40, false)
		else:
			# Linker Arm: Ärmel bis zum Handgelenk, Lederstulpe, Fingerhandschuh
			ball(skin, rig, fb, Vector3(x, 1.158, 0.0), 0.064, tunic, Vector3.ONE, 8, 5)
			facet_up(body, [
				[Vector3(x, 1.150, 0.0), 0.068, 0.074],
				[Vector3(x, 1.092, 0.0), 0.074, 0.080],
				[Vector3(x, 1.000, 0.0), 0.066, 0.070],
				[Vector3(x, 0.968, 0.0), 0.060, 0.064],
			], 8, tunic, 0.42)
			facet_limb(body, Vector3(x - side * 0.050, 1.095, -0.024), Vector3(x - side * 0.048, 1.010, -0.030), Vector2(0.022, 0.018), Vector2(0.018, 0.015), 6, tunic_hi, 0.42)
			# Lederstulpe (Vambrace) mit Riemen und Stechuhr
			facet_up(detail, [
				[Vector3(x, 0.985, 0.0), 0.070, 0.074],
				[Vector3(x, 0.942, 0.0), 0.075, 0.079],
				[Vector3(x, 0.890, 0.0), 0.062, 0.066],
			], 8, leather, 0.40)
			facet_up(detail, [
				[Vector3(x, 0.930, 0.0), 0.074, 0.078],
				[Vector3(x, 0.952, 0.0), 0.078, 0.082],
			], 8, leather_dk, 0.40, false)
			facet_plate(detail, Vector3(x - 0.066, 0.945, -0.022), Vector3(0.040, 0.044, 0.036), steel_dk, sbas, 6, 0.34, 0.34)
			facet_plate(detail, Vector3(x - 0.084, 0.945, -0.022), Vector3(0.022, 0.028, 0.018), steel, sbas, 4, 0.3, 0.35)
			if level >= 2:
				# Stulpenplatte ab Stufe 2 (Leder/Gold)
				facet_plate(detail, Vector3(x - side * 0.062, 1.035, 0.0), Vector3(0.135, 0.082, 0.040), leather_dk, sbas, 8, 0.34, 0.36)
				facet_plate(detail, Vector3(x - side * 0.080, 1.058, 0.0), Vector3(0.045, 0.036, 0.022), gold, sbas, 6, 0.30, 0.30)
			# Handschuh (linke Hand)
			facet_up(detail, [
				[Vector3(x, 0.880, -0.002), 0.040, 0.046],
				[Vector3(x, 0.848, -0.006), 0.046, 0.053],
				[Vector3(x, 0.808, -0.008), 0.042, 0.050],
				[Vector3(x, 0.786, -0.010), 0.028, 0.038],
			], 8, glove, 0.42)
			facet_plate(detail, Vector3(x, 0.870, -0.044), Vector3(0.080, 0.034, 0.036), leather, rb(-0.18), 8, 0.32, 0.36)
			facet_limb(detail, Vector3(x - side * 0.040, 0.852, -0.018), Vector3(x - side * 0.047, 0.812, -0.036), Vector2(0.019, 0.021), Vector2(0.015, 0.017), 6, glove, 0.42)


static func _build_anakin_head(rig: CharacterRig, st: SurfaceTool, sk: Color, sk_sh: Color, hair: Color, hair_hi: Color, level: int) -> void:
	var hb := "head"
	# Hals (achteckig, verjüngt)
	_b(rig, "neck")
	facet_limb(st, Vector3(0.0, 1.490, 0.0), Vector3(0.0, 1.612, 0.0), Vector2(0.062, 0.058), Vector2(0.056, 0.053), 8, sk_sh, 0.44)
	_b(rig, hb)
	# Schädelkalotte (facettiert)
	ball(st, rig, hb, Vector3(0.0, 1.708, 0.002), 0.122, sk, Vector3(0.94, 1.08, 1.02), 10, 7)
	# Kieferpartie als facettierter Körper (Kinn → Kieferwinkel → Wangen)
	facet_up(st, [
		[Vector3(0.0, 1.598, -0.070), 0.040, 0.040],
		[Vector3(0.0, 1.622, -0.054), 0.066, 0.070],
		[Vector3(0.0, 1.660, -0.026), 0.090, 0.096],
		[Vector3(0.0, 1.702, -0.006), 0.100, 0.104],
	], 8, sk, 0.48)
	facet_plate(st, Vector3(0.0, 1.606, -0.096), Vector3(0.050, 0.028, 0.030), sk_sh, rb(0.20), 6, 0.32, 0.32)
	# Wangenknochen, Ohren, Nase
	for side: float in [-1.0, 1.0]:
		facet_limb(st, Vector3(side * 0.090, 1.712, -0.052), Vector3(side * 0.052, 1.688, -0.098), Vector2(0.024, 0.030), Vector2(0.020, 0.024), 6, sk, 0.46)
		facet_plate(st, Vector3(side * 0.120, 1.700, 0.006), Vector3(0.062, 0.046, 0.028), sk, side_basis(side), 6, 0.38, 0.42)
		facet_plate(st, Vector3(side * 0.128, 1.700, 0.004), Vector3(0.036, 0.024, 0.018), sk_sh, side_basis(side), 4, 0.3, 0.4)
	facet_limb(st, Vector3(0.0, 1.724, -0.112), Vector3(0.0, 1.688, -0.134), Vector2(0.018, 0.018), Vector2(0.027, 0.025), 6, sk, 0.42)
	facet_plate(st, Vector3(0.0, 1.673, -0.130), Vector3(0.050, 0.022, 0.030), sk_sh, rb(0.15), 6, 0.32, 0.32)
	# Augen mit Brauen (entschlossener Blick)
	for side: float in [-1.0, 1.0]:
		ball(st, rig, hb, Vector3(side * 0.048, 1.720, -0.101), 0.017, Color(0.94, 0.95, 0.96), Vector3(1.05, 0.58, 0.42), 8, 4)
		ball(st, rig, hb, Vector3(side * 0.048, 1.719, -0.109), 0.0095, Color(0.24, 0.42, 0.70), Vector3(1.0, 1.0, 0.42), 6, 3)
		ball(st, rig, hb, Vector3(side * 0.048, 1.719, -0.113), 0.005, Color(0.04, 0.04, 0.06), Vector3(1.0, 1.0, 0.4), 5, 3)
		facet_plate(st, Vector3(side * 0.048, 1.731, -0.104), Vector3(0.050, 0.012, 0.030), sk_sh, rb(0.0, 0.0, side * 0.12), 4, 0.3, 0.35)
		facet_plate(st, Vector3(side * 0.050, 1.745, -0.110), Vector3(0.066, 0.018, 0.026), hair, rb(0.0, side * 0.20, -side * 0.16), 4, 0.3, 0.35)
	# Mundpartie
	facet_plate(st, Vector3(0.0, 1.629, -0.108), Vector3(0.058, 0.013, 0.022), Color(0.58, 0.32, 0.27), rb(0.0), 4, 0.3, 0.4)
	facet_plate(st, Vector3(0.0, 1.615, -0.104), Vector3(0.050, 0.016, 0.022), sk_sh, rb(0.05), 4, 0.3, 0.4)
	# Narbe über dem rechten Auge (zwei Segmente: Braue → Wange)
	facet_plate(st, Vector3(0.058, 1.762, -0.112), Vector3(0.013, 0.07, 0.02), Color(0.70, 0.42, 0.36), rb(0.0, 0.0, 0.24), 4, 0.3, 0.4)
	facet_plate(st, Vector3(0.072, 1.702, -0.106), Vector3(0.012, 0.07, 0.02), Color(0.70, 0.42, 0.36), rb(0.0, 0.0, 0.30), 4, 0.3, 0.4)
	# --- Haare: volle, seitlich gescheitelte Matte aus facettierten Strähnen --------
	ball(st, rig, hb, Vector3(0.0, 1.765, 0.025), 0.130, hair, Vector3(1.0, 0.90, 1.05), 10, 6)
	# Pony: geschwungene Strähnen von der Scheitellinie nach links/right vorn
	facet_limb(st, Vector3(0.020, 1.868, -0.052), Vector3(-0.104, 1.786, -0.094), Vector2(0.048, 0.032), Vector2(0.036, 0.022), 5, hair_hi, 0.45)
	facet_limb(st, Vector3(0.018, 1.862, -0.064), Vector3(0.098, 1.790, -0.084), Vector2(0.042, 0.030), Vector2(0.032, 0.022), 5, hair, 0.45)
	facet_limb(st, Vector3(0.000, 1.856, -0.080), Vector3(-0.040, 1.800, -0.116), Vector2(0.034, 0.026), Vector2(0.026, 0.018), 5, hair, 0.45)
	facet_limb(st, Vector3(-0.040, 1.862, -0.060), Vector3(-0.118, 1.790, -0.058), Vector2(0.036, 0.028), Vector2(0.026, 0.020), 5, hair, 0.45)
	# Schläfen- und Kotelettensträhnen
	for side: float in [-1.0, 1.0]:
		facet_limb(st, Vector3(side * 0.092, 1.800, -0.040), Vector3(side * 0.116, 1.698, -0.044), Vector2(0.030, 0.034), Vector2(0.022, 0.026), 5, hair, 0.45)
		facet_limb(st, Vector3(side * 0.110, 1.760, 0.020), Vector3(side * 0.118, 1.680, 0.036), Vector2(0.028, 0.042), Vector2(0.022, 0.036), 5, hair, 0.45)
		# Hinterkopf-Stufen
		facet_limb(st, Vector3(side * 0.070, 1.790, 0.080), Vector3(side * 0.082, 1.638, 0.094), Vector2(0.048, 0.030), Vector2(0.038, 0.024), 5, hair, 0.45)
	facet_limb(st, Vector3(0.0, 1.820, 0.098), Vector3(0.0, 1.610, 0.108), Vector2(0.098, 0.036), Vector2(0.082, 0.028), 6, hair, 0.45)
	facet_limb(st, Vector3(-0.045, 1.842, 0.020), Vector3(0.030, 1.874, 0.072), Vector2(0.050, 0.034), Vector2(0.034, 0.024), 5, hair_hi, 0.45)
	if level >= 3:
		# Stufe 3: zweiter Ponysträhnen-Akzent und Schläfensträhne
		facet_limb(st, Vector3(-0.006, 1.862, -0.070), Vector3(-0.074, 1.812, -0.112), Vector2(0.030, 0.022), Vector2(0.024, 0.017), 5, hair_hi, 0.45)
		facet_limb(st, Vector3(0.088, 1.760, 0.060), Vector3(0.090, 1.664, 0.072), Vector2(0.032, 0.038), Vector2(0.024, 0.030), 5, hair_hi, 0.45)


## Baut den Lichtschwertgriff (Anakin) in den Holder-Raum: Griff um den Ursprung,
## Klinge zeigt entlang +Y. Gibt die Klingenlänge-Zuschläge für TowerVisual zurück.
static func build_sabre_hilt(st: SurfaceTool, st_glow: SurfaceTool, _len: float) -> void:
	# Griffkörper mit Rillen, aktivierter Schalter, Klingenhalter, Pommel (achteckige Facetten)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.0, 0.0), 0.021, 0.023, 0.23, 8, Color(0.66, 0.68, 0.73))
	for i in 4:
		HothGeometry.add_cyl(st, Vector3(0.0, -0.075 + 0.042 * float(i), 0.0), 0.0245, 0.0245, 0.014, 8, Color(0.10, 0.11, 0.13))
	HothGeometry.add_cyl(st, Vector3(0.0, -0.128, 0.0), 0.022, 0.028, 0.035, 8, Color(0.12, 0.13, 0.16))
	HothGeometry.add_cyl(st, Vector3(0.0, -0.152, 0.0), 0.017, 0.02, 0.02, 6, Color(0.74, 0.58, 0.26))
	HothGeometry.add_box_basis(st, Vector3(0.0, 0.098, 0.0), Vector3(0.054, 0.022, 0.044), Color(0.72, 0.56, 0.24))
	HothGeometry.add_box_basis(st, Vector3(0.03, 0.02, 0.0), Vector3(0.024, 0.07, 0.036), Color(0.14, 0.15, 0.18))
	HothGeometry.add_box_basis(st, Vector3(0.043, 0.036, 0.0), Vector3(0.012, 0.024, 0.018), Color(0.78, 0.22, 0.12))
	HothGeometry.add_box_basis(st, Vector3(-0.03, 0.06, 0.0), Vector3(0.02, 0.085, 0.03), Color(0.56, 0.58, 0.63))
	for side: float in [-1.0, 1.0]:
		HothGeometry.add_box(st, Vector3(side * 0.032, 0.135, 0.0), Vector3(0.016, 0.055, 0.04), Color(0.74, 0.76, 0.80))
	HothGeometry.add_cyl(st, Vector3(0.0, 0.135, 0.0), 0.038, 0.029, 0.055, 8, Color(0.74, 0.76, 0.80))
	HothGeometry.add_cyl(st, Vector3(0.0, 0.168, 0.0), 0.027, 0.033, 0.03, 8, Color(0.14, 0.15, 0.18))
	HothGeometry.add_cyl(st_glow, Vector3(0.0, 0.185, 0.0), 0.022, 0.024, 0.012, 8, Color.WHITE)
