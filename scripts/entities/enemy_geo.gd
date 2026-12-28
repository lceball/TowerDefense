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
## Tiefdunkle Blende (Krageninnere, Öffnungen): schluckt Licht, wirkt als Schattenloch.
const A_HOLLOW := Color(0.035, 0.045, 0.065)


static func begin() -> SurfaceTool:
	return HothGeometry.begin()


## Facettierter Block statt eines reinen Quaders: flache, ausgedehnte Teile werden
## als achteckige Platte (faceted_plate), kompakte Volumen als Achtkant-Prisma
## (faceted_box) gebaut. So bleibt kein rechteckiger Kasten in den Modellen übrig.
static func box(st: SurfaceTool, center: Vector3, size: Vector3, color: Color) -> void:
	var dims := [size.x, size.y, size.z]
	dims.sort()
	if float(dims[2]) >= float(dims[1]) * 2.0 and float(dims[1]) >= float(dims[0]) * 1.5:
		faceted_plate(st, center, size, color)
	else:
		faceted_box(st, center, size, color)


## Gedrehter facettierter Block (Euler-Winkel in Bogenmaß), siehe box().
static func box_rot(st: SurfaceTool, center: Vector3, size: Vector3, color: Color, euler: Vector3) -> void:
	var dims := [size.x, size.y, size.z]
	dims.sort()
	if float(dims[2]) >= float(dims[1]) * 2.0 and float(dims[1]) >= float(dims[0]) * 1.5:
		faceted_plate(st, center, size, color, euler)
	else:
		faceted_box(st, center, size, color, euler)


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


## Kugel oder Ellipsoid (facettiert).
static func ball(st: SurfaceTool, center: Vector3, radius: float, color: Color, squash: Vector3 = Vector3.ONE, segments: int = 10, rings: int = 6) -> void:
	HothGeometry.add_sphere(st, center, radius, color, segments, rings, Basis.IDENTITY, squash)


## Konischer, facettierter Körper: Achse a -> b, Querschnitt an a = size_a,
## an b = size_b (Breite × Tiefe in der Ebene quer zur Achse), Kanten um 26 %
## abgeschrägt (Achtkant-Querschnitt). Ergibt sich verjüngende Low-Poly-Panzerteile
## (Platten, Stiefel, Arme, Läufe) statt reiner Kästen und Zylinder.
static func loft(st: SurfaceTool, a: Vector3, b: Vector3, size_a: Vector2, size_b: Vector2, color: Color, roll: float = 0.0, chamfer: float = 0.26) -> void:
	var diff := b - a
	if diff.length() < 0.0001:
		return
	var basis := _axis_basis(diff / diff.length())
	if roll != 0.0:
		basis = basis * Basis(Vector3.UP, roll)
	_octa_prism(st, a, b, basis, size_a.x, size_a.y, minf(size_a.x, size_a.y) * chamfer, size_b.x, size_b.y, minf(size_b.x, size_b.y) * chamfer, color)


## Facettierter, sich verjüngender Körper (Achtkant-Querschnitt): wie loft(), aber
## mit einstellbarer Abschrägung. Standard für Arme, Beine, Stiefel, Helme und Panzer.
static func oct_limb(st: SurfaceTool, a: Vector3, b: Vector3, size_a: Vector2, size_b: Vector2, color: Color, chamfer: float = 0.30) -> void:
	octa_loft(st, a, b, size_a.x, size_a.y, minf(size_a.x, size_a.y) * chamfer, size_b.x, size_b.y, minf(size_b.x, size_b.y) * chamfer, color)


## Achterseitiger Prismenstumpf (Quader mit abgeschrägten Ecken): Achse a -> b,
## Querschnitt an a = Breite wa × Höhe ha mit Abschrägung ca, an b = wb × hb mit cb.
## Ideal für facettierte Rümpfe, Köpfe und Panzergehäuse im Low-Poly-Stil.
## Bei senkrechter Achse: Breite = X-Ausdehnung, Höhe = Z-Ausdehnung; bei Achse
## entlang Z: Breite = X, Höhe = Y; bei Achse entlang X: Breite = Z, Höhe = Y.
static func octa_loft(st: SurfaceTool, a: Vector3, b: Vector3, wa: float, ha: float, ca: float, wb: float, hb: float, cb: float, color: Color) -> void:
	var diff := b - a
	if diff.length() < 0.0001:
		return
	_octa_prism(st, a, b, _axis_basis(diff / diff.length()), wa, ha, ca, wb, hb, cb, color)


## Kern des Oktagon-Prismenstumpfs mit ausdrücklich vorgegebener Querschnittsbasis.
static func _octa_prism(st: SurfaceTool, a: Vector3, b: Vector3, basis: Basis, wa: float, ha: float, ca: float, wb: float, hb: float, cb: float, color: Color) -> void:
	var a_pts := _oct_pts(a, basis, wa, ha, ca)
	var b_pts := _oct_pts(b, basis, wb, hb, cb)
	var axis_mid := (a + b) * 0.5
	for i in 8:
		var j := (i + 1) % 8
		_quad_out(st, a_pts[i], a_pts[j], b_pts[j], b_pts[i], color, axis_mid)
	var dir := (b - a).normalized()
	_cap_poly(st, a_pts, color, -dir)
	_cap_poly(st, b_pts, color, dir)


## Facettierter Quader: die längste Seite ist die Achse, der Querschnitt quer dazu
## ist ein Achteck (abgeschrägte Längskanten). Ersetzt reine Kästen bei Rümpfen,
## Waffen, Rucksäcken, Stiefeln und Beschlägen. euler dreht den Körper um den Mittelpunkt.
static func faceted_box(st: SurfaceTool, center: Vector3, size: Vector3, color: Color, euler: Vector3 = Vector3.ZERO, chamfer: float = -1.0) -> void:
	var rot := Basis.from_euler(euler)
	var ax := 0
	if size.y >= size.x and size.y >= size.z:
		ax = 1
	elif size.z >= size.x and size.z >= size.y:
		ax = 2
	var a_local: Vector3
	var b_local: Vector3
	var local_basis: Basis
	var w: float
	var h: float
	match ax:
		0:
			a_local = Vector3(-size.x * 0.5, 0.0, 0.0)
			b_local = Vector3(size.x * 0.5, 0.0, 0.0)
			local_basis = _axis_basis(Vector3.RIGHT)
			w = size.z
			h = size.y
		1:
			a_local = Vector3(0.0, -size.y * 0.5, 0.0)
			b_local = Vector3(0.0, size.y * 0.5, 0.0)
			local_basis = _axis_basis(Vector3.UP)
			w = size.x
			h = size.z
		_:
			a_local = Vector3(0.0, 0.0, -size.z * 0.5)
			b_local = Vector3(0.0, 0.0, size.z * 0.5)
			local_basis = _axis_basis(Vector3.BACK)
			w = size.x
			h = size.y
	var c := chamfer if chamfer > 0.0 else minf(w, h) * 0.30
	_octa_prism(st, center + rot * a_local, center + rot * b_local, rot * local_basis, w, h, c, w, h, c, color)


## Facettierte Platte: die dünnste Seite ist die Achse, die Plattenkontur ist ein
## Achteck (abgeschrägte Ecken). Für Panzerplatten, Visiere, Luken, Taschen, Schilder
## und Anzeigen statt flacher Rechtecke. euler dreht die Platte um ihren Mittelpunkt.
static func faceted_plate(st: SurfaceTool, center: Vector3, size: Vector3, color: Color, euler: Vector3 = Vector3.ZERO, chamfer: float = -1.0) -> void:
	var rot := Basis.from_euler(euler)
	var ax := 0
	if size.y <= size.x and size.y <= size.z:
		ax = 1
	elif size.z <= size.x and size.z <= size.y:
		ax = 2
	var a_local: Vector3
	var b_local: Vector3
	var local_basis: Basis
	var w: float
	var h: float
	match ax:
		0:
			a_local = Vector3(-size.x * 0.5, 0.0, 0.0)
			b_local = Vector3(size.x * 0.5, 0.0, 0.0)
			local_basis = _axis_basis(Vector3.RIGHT)
			w = size.z
			h = size.y
		1:
			a_local = Vector3(0.0, -size.y * 0.5, 0.0)
			b_local = Vector3(0.0, size.y * 0.5, 0.0)
			local_basis = _axis_basis(Vector3.UP)
			w = size.x
			h = size.z
		_:
			a_local = Vector3(0.0, 0.0, -size.z * 0.5)
			b_local = Vector3(0.0, 0.0, size.z * 0.5)
			local_basis = _axis_basis(Vector3.BACK)
			w = size.x
			h = size.y
	var c := chamfer if chamfer > 0.0 else minf(w, h) * 0.28
	_octa_prism(st, center + rot * a_local, center + rot * b_local, rot * local_basis, w, h, c, w, h, c, color)


## Facettierter Ring / Gurt um eine Achse (z. B. Gürtel, Gelenkband, Stiefelstulpe):
## achteckiger Mantel von a nach b, der Querschnitt wächst/schrumpft wie beim octa_loft.
static func band(st: SurfaceTool, center: Vector3, width: float, depth: float, height: float, color: Color, chamfer: float = -1.0) -> void:
	var c := chamfer if chamfer > 0.0 else minf(width, depth) * 0.30
	octa_loft(st, center + Vector3(0.0, -height * 0.5, 0.0), center + Vector3(0.0, height * 0.5, 0.0), width, depth, c, width, depth, c, color)


## Spitzer Kiel / Kralle / Finne: breite Basis bei a, Spitze bei b.
static func spike(st: SurfaceTool, a: Vector3, b: Vector3, size: Vector2, color: Color) -> void:
	loft(st, a, b, size, Vector2(0.012, 0.012), color)


## Schneehäufchen: flache, facettierte Kuppe auf einer Fläche.
static func snow_blob(st: SurfaceTool, center: Vector3, radius: float, squash_xz: Vector2 = Vector2(1.3, 1.0), color: Color = SNOW) -> void:
	HothGeometry.add_sphere(st, center, radius, color, 8, 4, Basis.IDENTITY, Vector3(squash_xz.x, 0.40, squash_xz.y))


static func _quad_out(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, color: Color, ref: Vector3) -> void:
	var outward := (p0 + p1 + p2 + p3) * 0.25 - ref
	if outward.length_squared() < 0.0000000001:
		outward = Vector3.UP
	HothGeometry.add_quad(st, p0, p1, p2, p3, color, outward)


static func _cap_poly(st: SurfaceTool, pts: Array[Vector3], color: Color, outward: Vector3) -> void:
	var centroid := Vector3.ZERO
	for p in pts:
		centroid += p
	centroid /= float(pts.size())
	var n := pts.size()
	for i in n:
		HothGeometry.add_tri(st, centroid, pts[i], pts[(i + 1) % n], color, outward)


static func _oct_pts(center: Vector3, basis: Basis, w: float, h: float, c: float) -> Array[Vector3]:
	var hw := w * 0.5
	var hh := h * 0.5
	var cc := clampf(c, 0.001, minf(hw, hh) * 0.92)
	return [
		center + basis * Vector3(hw, 0.0, hh - cc),
		center + basis * Vector3(hw - cc, 0.0, hh),
		center + basis * Vector3(-hw + cc, 0.0, hh),
		center + basis * Vector3(-hw, 0.0, hh - cc),
		center + basis * Vector3(-hw, 0.0, -hh + cc),
		center + basis * Vector3(-hw + cc, 0.0, -hh),
		center + basis * Vector3(hw - cc, 0.0, -hh),
		center + basis * Vector3(hw, 0.0, -hh + cc),
	]


## Kleine Niete / Schraube (kleiner facettierter Kopf statt Würfel).
static func bolt(st: SurfaceTool, center: Vector3, color: Color = S_METAL, s: float = 0.03) -> void:
	HothGeometry.add_cyl(st, center, s * 0.34, s * 0.5, s * 0.7, 6, color, _axis_basis(Vector3.BACK))


## Baut einen Modellteil-Eintrag. pivot ist relativ zum Elternteil.
static func part(node_name: String, parent: String, pivot: Vector3, solid: SurfaceTool, glow: SurfaceTool = null) -> Dictionary:
	var entry := {"name": node_name, "parent": parent, "pivot": pivot}
	if solid != null:
		entry["solid"] = HothGeometry.commit(solid, null)
	if glow != null:
		entry["glow"] = HothGeometry.commit(glow, null)
	return entry


## Wie part(), verschiebt das Festkörper-Mesh aber um shift. Damit wird z. B. ein Fuß
## weiter in Schienbein-Koordinaten modelliert, das Mesh liegt danach aber relativ zum
## eigenen Fuß-Drehpunkt (Knöchel) und kann unabhängig gedreht werden.
static func part_shifted(node_name: String, parent: String, pivot: Vector3, solid: SurfaceTool, shift: Vector3) -> Dictionary:
	var entry := {"name": node_name, "parent": parent, "pivot": pivot}
	if solid != null:
		var mesh := HothGeometry.commit(solid, null)
		if mesh != null and mesh.get_surface_count() > 0:
			var arrays := mesh.surface_get_arrays(0)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in verts.size():
				verts[i] += shift
			arrays[Mesh.ARRAY_VERTEX] = verts
			var out := ArrayMesh.new()
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			entry["solid"] = out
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
