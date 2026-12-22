class_name EnemyGeo
extends RefCounted
## Gemeinsame Bauhilfen und Farbpalette der prozeduralen Gegnermodelle.
## Lokale Modellkoordinaten: +X = rechts, +Y = oben, -Z = vorn (Laufrichtung).
## Alle Teile werden ohne externe Dateien über HothGeometry erzeugt.

# --- Allgemeine Farben ----------------------------------------------------------
const SNOW := Color(0.86, 0.91, 0.98)
const SNOW_BRIGHT := Color(0.94, 0.97, 1.0)
const GLASS := Color(0.02, 0.035, 0.06)
const GLOW_RED := Color(1.0, 0.27, 0.13)
const GLOW_RED_HOT := Color(1.0, 0.62, 0.42)
const GLOW_AMBER := Color(1.0, 0.56, 0.24)
const GLOW_AMBER_HOT := Color(1.0, 0.86, 0.55)
const GLOW_CYAN := Color(0.30, 0.82, 1.0)

# --- Sturmtruppler (weiße Panzerung, dunkler Anzug, oranges Kommando-Schulterstück)
const T_ARMOR := Color(0.84, 0.88, 0.93)
const T_ARMOR_LIGHT := Color(0.94, 0.96, 0.99)
const T_ARMOR_SHADE := Color(0.56, 0.63, 0.74)
const T_SUIT := Color(0.08, 0.10, 0.14)
const T_DARK := Color(0.15, 0.19, 0.25)
const T_STEEL := Color(0.40, 0.46, 0.55)
const T_PAULDRON := Color(0.82, 0.42, 0.18)
const T_GUNMETAL := Color(0.11, 0.13, 0.17)

# --- AT-ST (graue Panzerplatten, dunkle Gelenke, Chrom-Hydraulik) ---------------
const S_ARMOR := Color(0.47, 0.51, 0.57)
const S_ARMOR_LIGHT := Color(0.62, 0.66, 0.72)
const S_ARMOR_DARK := Color(0.32, 0.36, 0.42)
const S_HULL_DARK := Color(0.16, 0.19, 0.24)
const S_JOINT := Color(0.10, 0.12, 0.16)
const S_HYDRAULIC := Color(0.75, 0.80, 0.86)
const S_METAL := Color(0.28, 0.32, 0.38)
const S_ROCKET_RED := Color(0.80, 0.36, 0.22)

# --- AT-AT (schwere graue Panzerung, dunkler Bauch, Schneeflecken) ---------------
const A_ARMOR := Color(0.46, 0.50, 0.56)
const A_ARMOR_LIGHT := Color(0.60, 0.64, 0.70)
const A_ARMOR_DARK := Color(0.31, 0.35, 0.41)
const A_BELLY := Color(0.23, 0.26, 0.32)
const A_HULL_DARK := Color(0.14, 0.17, 0.22)
const A_JOINT := Color(0.09, 0.11, 0.15)
const A_HYDRAULIC := Color(0.72, 0.77, 0.83)


static func begin() -> SurfaceTool:
	return HothGeometry.begin()


## Achsenparalleler Quader.
static func box(st: SurfaceTool, center: Vector3, size: Vector3, color: Color) -> void:
	HothGeometry.add_box(st, center, size, color)


## Gedrehter Quader (Euler-Winkel in Bogenmaß).
static func box_rot(st: SurfaceTool, center: Vector3, size: Vector3, color: Color, euler: Vector3) -> void:
	HothGeometry.add_box_basis(st, center, size, color, Basis.from_euler(euler))


## Orthonormale Basis mit lokaler Y-Achse entlang einer Richtung.
static func _axis_basis(y_dir: Vector3) -> Basis:
	var y := y_dir.normalized()
	var ref := Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.BACK
	var x := (ref - y * ref.dot(y)).normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


## Balken zwischen zwei Punkten (rechteckiger Querschnitt w × d).
static func limb(st: SurfaceTool, a: Vector3, b: Vector3, w: float, d: float, color: Color) -> void:
	var diff := b - a
	var length := diff.length()
	if length < 0.0001:
		return
	var basis := _axis_basis(diff / length)
	HothGeometry.add_box_basis(st, (a + b) * 0.5, Vector3(w, length + minf(w * 0.3, 0.05), d), color, basis)


## Stab oder Zylinder zwischen zwei Punkten (r_top an b, r an a).
static func rod(st: SurfaceTool, a: Vector3, b: Vector3, r: float, color: Color, sides: int = 8, r_top: float = -1.0) -> void:
	var diff := b - a
	var length := diff.length()
	if length < 0.0001:
		return
	var basis := _axis_basis(diff / length)
	HothGeometry.add_cyl(st, (a + b) * 0.5, r if r_top < 0.0 else r_top, r, length, sides, color, basis)


## Kugel oder Ellipsoid.
static func ball(st: SurfaceTool, center: Vector3, radius: float, color: Color, squash: Vector3 = Vector3.ONE, segments: int = 10, rings: int = 6) -> void:
	HothGeometry.add_sphere(st, center, radius, color, segments, rings, Basis.IDENTITY, squash)


## Kleine Niete / Schraube (kleiner dunkler Würfel).
static func bolt(st: SurfaceTool, center: Vector3, color: Color = S_METAL, s: float = 0.03) -> void:
	HothGeometry.add_box(st, center, Vector3(s, s, s), color)


## Baut einen Modellteil-Eintrag. pivot ist relativ zum Elternteil.
static func part(node_name: String, parent: String, pivot: Vector3, solid: SurfaceTool, glow: SurfaceTool = null) -> Dictionary:
	var entry := {"name": node_name, "parent": parent, "pivot": pivot}
	if solid != null:
		entry["solid"] = HothGeometry.commit(solid, null)
	if glow != null:
		entry["glow"] = HothGeometry.commit(glow, null)
	return entry


## Zählt Dreiecke aller Teile eines Modells (für Tests und Statistik).
static func count_triangles(parts: Array) -> int:
	var total := 0
	for entry in parts:
		for key in ["solid", "glow"]:
			var mesh: ArrayMesh = entry.get(key)
			if mesh == null or mesh.get_surface_count() == 0:
				continue
			var arrays := mesh.surface_get_arrays(0)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			total += verts.size() / 3
	return total
