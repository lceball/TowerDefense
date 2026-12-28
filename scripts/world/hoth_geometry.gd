class_name HothGeometry
extends RefCounted
## Prozedurale Mesh-Bauhilfen für die Hoth-Welt: Höhenfeld, Pfadbänder,
## Schneewälle, Felsen, Eissplitter, Parabolschüssel und Fahne.
## Alle Meshes entstehen ohne externe Dateien direkt im Speicher.

const UP := Vector3.UP


## Aktiver Hautknochen für skelettierte Meshes (CharacterRig): Ist er >= 0, hängt
## _add_vertex alle folgenden Vertices mit Gewicht 1 an diesen Knochen (starre
## Segment-Skinning, typisch für Low-Poly-Actionfiguren). -1 = gewöhnliches Mesh.
static var active_bone: int = -1


static func begin() -> SurfaceTool:
	active_bone = -1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func commit(st: SurfaceTool, material: Material = null) -> ArrayMesh:
	active_bone = -1
	var mesh := st.commit()
	if mesh != null and material != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, material)
	return mesh


static func _add_vertex(st: SurfaceTool, position: Vector3, normal: Vector3, color: Color, uv: Vector2) -> void:
	st.set_color(color)
	st.set_normal(normal)
	st.set_uv(uv)
	if active_bone >= 0:
		st.set_bones(PackedInt32Array([active_bone, 0, 0, 0]))
		st.set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
	st.add_vertex(position)


## Dreieck mit flacher Facetten-Normale (Low-Poly): jede Fläche wird eigenständig
## beleuchtet. Die Wicklung wird so gedreht, dass die Vorderseite in Richtung
## desired_normal zeigt (Godot: Vorderseite = im Uhrzeigersinn, deshalb zeigt die
## Frontnormale entgegen (b-a)x(c-a)). Die Normale kommt aus der Dreiecksfläche;
## bei entarteten Dreiecken gilt desired_normal.
static func add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color, desired_normal: Vector3, uva := Vector2.ZERO, uvb := Vector2.ZERO, uvc := Vector2.ZERO) -> void:
	var n := desired_normal.normalized()
	var cross := (b - a).cross(c - a)
	if cross.dot(n) > 0.0:
		var tmp := b
		b = c
		c = tmp
		var tmp_uv := uvb
		uvb = uvc
		uvc = tmp_uv
		cross = (b - a).cross(c - a)
	var face := -cross
	var face_len := face.length_squared()
	if face_len > 0.0000000001:
		n = face / sqrt(face_len)
	_add_vertex(st, a, n, color, uva)
	_add_vertex(st, b, n, color, uvb)
	_add_vertex(st, c, n, color, uvc)


## Dreieck mit eigenen Farben/UVs je Ecke. entries: [[pos, normal, color, uv], ...].
## Die Normale ist flach über die ganze Fläche (Low-Poly); die Wicklung wird so
## gedreht, dass die Vorderseite zu outward zeigt.
static func add_tri_verts(st: SurfaceTool, entries: Array, outward: Vector3) -> void:
	var p0: Vector3 = entries[0][0]
	var p1: Vector3 = entries[1][0]
	var p2: Vector3 = entries[2][0]
	if (p1 - p0).cross(p2 - p0).dot(outward) > 0.0:
		var tmp: Array = entries[1]
		entries[1] = entries[2]
		entries[2] = tmp
	var q0: Vector3 = entries[0][0]
	var q1: Vector3 = entries[1][0]
	var q2: Vector3 = entries[2][0]
	var face := (q2 - q0).cross(q1 - q0)
	var n := outward.normalized()
	var face_len := face.length_squared()
	if face_len > 0.0000000001:
		n = face / sqrt(face_len)
	for entry in entries:
		_add_vertex(st, entry[0], n, entry[2], entry[3])


## Quad als zwei Dreiecke mit einheitlicher Normale.
static func add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, desired_normal: Vector3) -> void:
	add_tri(st, a, b, c, color, desired_normal)
	add_tri(st, a, c, d, color, desired_normal)


## Achsenparalleler Quader (6 Flächen, Außennormalen) für prozedurale Modelle.
static func add_box(st: SurfaceTool, center: Vector3, size: Vector3, color: Color) -> void:
	var h := size * 0.5
	var p000 := center + Vector3(-h.x, -h.y, -h.z)
	var p100 := center + Vector3(h.x, -h.y, -h.z)
	var p010 := center + Vector3(-h.x, h.y, -h.z)
	var p110 := center + Vector3(h.x, h.y, -h.z)
	var p001 := center + Vector3(-h.x, -h.y, h.z)
	var p101 := center + Vector3(h.x, -h.y, h.z)
	var p011 := center + Vector3(-h.x, h.y, h.z)
	var p111 := center + Vector3(h.x, h.y, h.z)
	add_quad(st, p010, p110, p111, p011, color, Vector3.UP)
	add_quad(st, p000, p001, p101, p100, color, Vector3.DOWN)
	add_quad(st, p000, p100, p110, p010, color, Vector3(0.0, 0.0, -1.0))
	add_quad(st, p001, p011, p111, p101, color, Vector3(0.0, 0.0, 1.0))
	add_quad(st, p000, p010, p011, p001, color, Vector3(-1.0, 0.0, 0.0))
	add_quad(st, p100, p101, p111, p110, color, Vector3(1.0, 0.0, 0.0))


## Gedrehter Quader (Basis dreht und/oder skaliert die Kantenlängen mit).
static func add_box_basis(st: SurfaceTool, center: Vector3, size: Vector3, color: Color, basis: Basis = Basis.IDENTITY) -> void:
	var h := size * 0.5
	var c := func(lx: float, ly: float, lz: float) -> Vector3:
		return center + basis * Vector3(lx * h.x, ly * h.y, lz * h.z)
	var p000: Vector3 = c.call(-1.0, -1.0, -1.0)
	var p100: Vector3 = c.call(1.0, -1.0, -1.0)
	var p010: Vector3 = c.call(-1.0, 1.0, -1.0)
	var p110: Vector3 = c.call(1.0, 1.0, -1.0)
	var p001: Vector3 = c.call(-1.0, -1.0, 1.0)
	var p101: Vector3 = c.call(1.0, -1.0, 1.0)
	var p011: Vector3 = c.call(-1.0, 1.0, 1.0)
	var p111: Vector3 = c.call(1.0, 1.0, 1.0)
	var bx := (basis * Vector3.RIGHT).normalized()
	var by := (basis * Vector3.UP).normalized()
	var bz := (basis * Vector3.BACK).normalized()
	add_quad(st, p010, p110, p111, p011, color, by)
	add_quad(st, p000, p001, p101, p100, color, -by)
	add_quad(st, p000, p100, p110, p010, color, -bz)
	add_quad(st, p001, p011, p111, p101, color, bz)
	add_quad(st, p000, p010, p011, p001, color, -bx)
	add_quad(st, p100, p101, p111, p110, color, bx)


## Abgeschrägter Quader (Low-Poly-Bevel): 6 Hauptflächen, 12 Kantenkehlen und
## 8 Eckendreiecke (44 Dreiecke) mit flachen Normalen. Die Abschrägung bricht die
## harte Quader-Silhouette und fängt Licht auf eigenen Facetten. bevel < 0 wählt
## automatisch 16 % der kleinsten Kante (maximal 0,11 m).
static func add_chamfer_box_basis(st: SurfaceTool, center: Vector3, size: Vector3, color: Color, basis: Basis = Basis.IDENTITY, bevel: float = -1.0) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var min_dim := minf(size.x, minf(size.y, size.z))
	if min_dim < 0.03:
		add_box_basis(st, center, size, color, basis)
		return
	var c := bevel if bevel >= 0.0 else clampf(min_dim * 0.16, 0.0, minf(min_dim * 0.30, 0.11))
	c = minf(c, min_dim * 0.30)
	if c <= 0.0001:
		add_box_basis(st, center, size, color, basis)
		return
	var ix := hx - c
	var iy := hy - c
	var iz := hz - c
	var p := func(x: float, y: float, z: float) -> Vector3:
		return center + basis * Vector3(x, y, z)
	var n := func(x: float, y: float, z: float) -> Vector3:
		return (basis * Vector3(x, y, z)).normalized()
	# 8 Eckendreiecke
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				add_tri(st, p.call(sx * hx, sy * iy, sz * iz), p.call(sx * ix, sy * hy, sz * iz), p.call(sx * ix, sy * iy, sz * hz), color, n.call(sx, sy, sz))
	# 6 Hauptflächen
	for sx: float in [-1.0, 1.0]:
		var x := sx * hx
		add_quad(st, p.call(x, -iy, -iz), p.call(x, -iy, iz), p.call(x, iy, iz), p.call(x, iy, -iz), color, n.call(sx, 0.0, 0.0))
	for sy: float in [-1.0, 1.0]:
		var y := sy * hy
		add_quad(st, p.call(-ix, y, -iz), p.call(ix, y, -iz), p.call(ix, y, iz), p.call(-ix, y, iz), color, n.call(0.0, sy, 0.0))
	for sz: float in [-1.0, 1.0]:
		var z := sz * hz
		add_quad(st, p.call(-ix, -iy, z), p.call(ix, -iy, z), p.call(ix, iy, z), p.call(-ix, iy, z), color, n.call(0.0, 0.0, sz))
	# 12 Kantenkehlen
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			add_quad(st, p.call(sx * hx, sy * iy, -iz), p.call(sx * hx, sy * iy, iz), p.call(sx * ix, sy * hy, iz), p.call(sx * ix, sy * hy, -iz), color, n.call(sx, sy, 0.0))
	for sy: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			add_quad(st, p.call(-ix, sy * hy, sz * iz), p.call(ix, sy * hy, sz * iz), p.call(ix, sy * iy, sz * hz), p.call(-ix, sy * iy, sz * hz), color, n.call(0.0, sy, sz))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			add_quad(st, p.call(sx * hx, -iy, sz * iz), p.call(sx * hx, iy, sz * iz), p.call(sx * ix, iy, sz * hz), p.call(sx * ix, -iy, sz * hz), color, n.call(sx, 0.0, sz))


## Unregelmäßiger Low-Poly-Felsblock: acht versetzte Ecken, verjüngte Oberseite,
## je Fläche ein eigener Farbton und flache Normale (12 Dreiecke). Ersetzt reine
## Quader als Klippen, Felsriegel und Trümmer und erzeugt so organische Silhouetten.
static func add_rock_chunk_basis(st: SurfaceTool, center: Vector3, size: Vector3, color: Color, basis: Basis = Basis.IDENTITY, seed_value: float = 0.0, jitter: float = 0.20, top_taper: float = 0.16) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(seed_value) * 9973.0) + 31
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var top_shift := Vector3(rng.randf_range(-0.18, 0.18) * hx, rng.randf_range(-0.06, 0.06) * hy, rng.randf_range(-0.18, 0.18) * hz)
	var pts: Array[Vector3] = []
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var taper := 1.0 - (top_taper if sy > 0.0 else 0.0)
				var jx := 1.0 - rng.randf_range(0.0, jitter)
				var jy := 1.0 - rng.randf_range(0.0, jitter * 0.65)
				var jz := 1.0 - rng.randf_range(0.0, jitter)
				var local := Vector3(sx * hx * taper * jx, sy * hy * jy, sz * hz * taper * jz)
				if sy > 0.0:
					local += top_shift
				pts.append(center + basis * local)
	# Index: (sx+1)/2 * 4 + (sy+1)/2 * 2 + (sz+1)/2
	var face_tone := func() -> Color:
		var t := rng.randf_range(0.86, 1.10)
		return Color(clampf(color.r * t, 0.0, 1.0), clampf(color.g * t, 0.0, 1.0), clampf(color.b * t, 0.0, 1.0), color.a)
	# Oben / Unten
	add_quad(st, pts[2], pts[3], pts[7], pts[6], face_tone.call(), basis * Vector3.UP)
	add_quad(st, pts[0], pts[1], pts[5], pts[4], face_tone.call(), basis * Vector3.DOWN)
	# Vorne / Hinten
	add_quad(st, pts[0], pts[2], pts[6], pts[4], face_tone.call(), basis * Vector3.BACK)
	add_quad(st, pts[1], pts[3], pts[7], pts[5], face_tone.call(), basis * Vector3.FORWARD)
	# Links / Rechts
	add_quad(st, pts[0], pts[1], pts[3], pts[2], face_tone.call(), basis * Vector3.LEFT)
	add_quad(st, pts[4], pts[5], pts[7], pts[6], face_tone.call(), basis * Vector3.RIGHT)


## Facettierte Felsspitze / Eiszacken: drei versetzte, unregelmäßige Ringe laufen
## in einer schrägen Spitze zusammen. Jede Mantelfläche hat eine eigene flache
## Normale und einen eigenen Farbton (Low-Poly-Zacken statt glatter Kegel).
static func add_crag(st: SurfaceTool, base: Vector3, radius: float, height: float, color: Color, sides: int = 6, seed_value: float = 0.0, lean: Vector2 = Vector2.ZERO, twist: float = 0.35) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(seed_value) * 7331.0) + 17
	var count := clampi(sides, 4, 8)
	var ring_frac: Array[float] = [0.0, 0.40, 0.74]
	var ring_rad: Array[float] = [1.0, 0.78, 0.46]
	var rings: Array = []
	for k in 3:
		var ring: Array[Vector3] = []
		var off := Vector3(lean.x * height * float(ring_frac[k]), height * float(ring_frac[k]), lean.y * height * float(ring_frac[k]))
		var twist_angle := float(k) * twist
		for s in count:
			var a := TAU * float(s) / float(count) + twist_angle
			var rr := radius * float(ring_rad[k]) * rng.randf_range(0.82, 1.14)
			ring.append(base + off + Vector3(cos(a) * rr, rng.randf_range(-0.03, 0.03) * height, sin(a) * rr))
		rings.append(ring)
	var tip := base + Vector3(lean.x * height, height, lean.y * height) + Vector3(rng.randf_range(-0.10, 0.10) * radius, 0.0, rng.randf_range(-0.10, 0.10) * radius)
	var axis := base + Vector3(0.0, height * 0.4, 0.0)
	var tone := func(center_face: Vector3) -> Color:
		var t := rng.randf_range(0.84, 1.12)
		return Color(clampf(color.r * t, 0.0, 1.0), clampf(color.g * t, 0.0, 1.0), clampf(color.b * t, 0.0, 1.0), color.a)
	for k in 2:
		var lower: Array = rings[k]
		var upper: Array = rings[k + 1]
		for s in count:
			var s2 := (s + 1) % count
			var a0: Vector3 = lower[s]
			var a1: Vector3 = lower[s2]
			var b0: Vector3 = upper[s]
			var b1: Vector3 = upper[s2]
			var mid := (a0 + a1 + b0 + b1) * 0.25
			var out := Vector3(mid.x - axis.x, 0.0, mid.z - axis.z)
			var c1: Color = tone.call(mid)
			add_tri(st, a0, a1, b1, c1, out)
			add_tri(st, a0, b1, b0, tone.call(mid), out)
	var top_ring: Array = rings[2]
	for s in count:
		var s2 := (s + 1) % count
		var p0: Vector3 = top_ring[s]
		var p1: Vector3 = top_ring[s2]
		var mid := (p0 + p1 + tip) / 3.0
		var out := Vector3(mid.x - axis.x, radius * 0.5, mid.z - axis.z)
		add_tri(st, p0, p1, tip, tone.call(mid), out)


## Zylinder oder Kegelstumpf entlang der lokalen Y-Achse (Basis darf drehen).
## Facettierter Mantel (jede Seite eine eigene Fläche, Low-Poly), Deckel als Fächer.
## r_top = 0 ergibt eine Spitze.
static func add_cyl(st: SurfaceTool, center: Vector3, r_top: float, r_bot: float, height: float, sides: int, color: Color, basis: Basis = Basis.IDENTITY, cap_top: bool = true, cap_bottom: bool = true) -> void:
	var hh := height * 0.5
	for s in sides:
		var a0 := TAU * float(s) / float(sides)
		var a1 := TAU * float(s + 1) / float(sides)
		var am := (a0 + a1) * 0.5
		var outward := (basis * Vector3(cos(am), 0.0, sin(am))).normalized()
		var p00 := center + basis * Vector3(cos(a0) * r_bot, -hh, sin(a0) * r_bot)
		var p01 := center + basis * Vector3(cos(a1) * r_bot, -hh, sin(a1) * r_bot)
		if r_top <= 0.0001:
			add_tri(st, p00, p01, center + basis * Vector3(0.0, hh, 0.0), color, outward)
		else:
			var p10 := center + basis * Vector3(cos(a0) * r_top, hh, sin(a0) * r_top)
			var p11 := center + basis * Vector3(cos(a1) * r_top, hh, sin(a1) * r_top)
			add_tri(st, p00, p01, p11, color, outward)
			add_tri(st, p00, p11, p10, color, outward)
	var up := (basis * Vector3.UP).normalized()
	if cap_top and r_top > 0.0001:
		var ct := center + basis * Vector3(0.0, hh, 0.0)
		for s in sides:
			var a0 := TAU * float(s) / float(sides)
			var a1 := TAU * float(s + 1) / float(sides)
			add_tri(st, ct, ct + basis * Vector3(cos(a0) * r_top, 0.0, sin(a0) * r_top), ct + basis * Vector3(cos(a1) * r_top, 0.0, sin(a1) * r_top), color, up)
	if cap_bottom and r_bot > 0.0001:
		var cb := center - basis * Vector3(0.0, hh, 0.0)
		for s in sides:
			var a0 := TAU * float(s) / float(sides)
			var a1 := TAU * float(s + 1) / float(sides)
			add_tri(st, cb, cb + basis * Vector3(cos(a0) * r_bot, 0.0, sin(a0) * r_bot), cb + basis * Vector3(cos(a1) * r_bot, 0.0, sin(a1) * r_bot), color, -up)


## Kugel (oder Ellipsoid über squash) mit flachen Facetten (Low-Poly).
static func add_sphere(st: SurfaceTool, center: Vector3, radius: float, color: Color, segments: int = 12, rings: int = 7, basis: Basis = Basis.IDENTITY, squash: Vector3 = Vector3.ONE) -> void:
	for r in rings:
		var phi0 := PI * float(r) / float(rings)
		var phi1 := PI * float(r + 1) / float(rings)
		for s in segments:
			var th0 := TAU * float(s) / float(segments)
			var th1 := TAU * float(s + 1) / float(segments)
			var d00 := Vector3(sin(phi0) * cos(th0), cos(phi0), sin(phi0) * sin(th0))
			var d01 := Vector3(sin(phi0) * cos(th1), cos(phi0), sin(phi0) * sin(th1))
			var d10 := Vector3(sin(phi1) * cos(th0), cos(phi1), sin(phi1) * sin(th0))
			var d11 := Vector3(sin(phi1) * cos(th1), cos(phi1), sin(phi1) * sin(th1))
			var p00 := center + basis * Vector3(d00.x * radius * squash.x, d00.y * radius * squash.y, d00.z * radius * squash.z)
			var p01 := center + basis * Vector3(d01.x * radius * squash.x, d01.y * radius * squash.y, d01.z * radius * squash.z)
			var p10 := center + basis * Vector3(d10.x * radius * squash.x, d10.y * radius * squash.y, d10.z * radius * squash.z)
			var p11 := center + basis * Vector3(d11.x * radius * squash.x, d11.y * radius * squash.y, d11.z * radius * squash.z)
			var outward := (p00 + p01 + p10 + p11) * 0.25 - center
			if outward.length_squared() < 0.0000000001:
				outward = basis * d00
			outward = outward.normalized()
			if r == 0:
				add_tri(st, p00, p10, p11, color, outward)
			elif r == rings - 1:
				add_tri(st, p00, p01, p11, color, outward)
			else:
				add_tri(st, p00, p01, p11, color, outward)
				add_tri(st, p00, p11, p10, color, outward)


## Ikosaeder-Kugel: Einheiten-Richtungen aller Dreiecke als flache Liste
## [a0, b0, c0, a1, b1, c1, ...] mit 20 * 4^subdivisions Dreiecken. Die Dreiecke sind
## gleichmäßig groß (keine Längen-/Breitengrad-Streifen) und gegen den Uhrzeigersinn
## von außen gewickelt.
static func icosphere_triangles(subdivisions: int = 2) -> Array:
	var t := (1.0 + sqrt(5.0)) * 0.5
	var verts: Array[Vector3] = [
		Vector3(-1.0, t, 0.0), Vector3(1.0, t, 0.0), Vector3(-1.0, -t, 0.0), Vector3(1.0, -t, 0.0),
		Vector3(0.0, -1.0, t), Vector3(0.0, 1.0, t), Vector3(0.0, -1.0, -t), Vector3(0.0, 1.0, -t),
		Vector3(t, 0.0, -1.0), Vector3(t, 0.0, 1.0), Vector3(-t, 0.0, -1.0), Vector3(-t, 0.0, 1.0),
	]
	for i in verts.size():
		verts[i] = verts[i].normalized()
	var faces: Array = [
		[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11],
		[1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
		[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
		[4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1],
	]
	for _s in maxi(subdivisions, 0):
		var next: Array = []
		var cache := {}
		for f in faces:
			var fa: int = f[0]
			var fb: int = f[1]
			var fc: int = f[2]
			var ab := _icosphere_midpoint(verts, cache, fa, fb)
			var bc := _icosphere_midpoint(verts, cache, fb, fc)
			var ca := _icosphere_midpoint(verts, cache, fc, fa)
			next.append([fa, ab, ca])
			next.append([fb, bc, ab])
			next.append([fc, ca, bc])
			next.append([ab, bc, ca])
		faces = next
	var out: Array = []
	for f in faces:
		var a: Vector3 = verts[f[0]]
		var b: Vector3 = verts[f[1]]
		var c: Vector3 = verts[f[2]]
		if (b - a).cross(c - a).dot(a + b + c) < 0.0:
			var tmp := b
			b = c
			c = tmp
		out.append(a)
		out.append(b)
		out.append(c)
	return out


static func _icosphere_midpoint(verts: Array[Vector3], cache: Dictionary, a: int, b: int) -> int:
	var key := "%d_%d" % [mini(a, b), maxi(a, b)]
	if cache.has(key):
		return int(cache[key])
	var m := ((verts[a] + verts[b]) * 0.5).normalized()
	verts.append(m)
	var idx := verts.size() - 1
	cache[key] = idx
	return idx


## Kugel aus gleichmäßigen Dreiecksfacetten (unterteilter Ikosaeder, flache Normalen je
## Dreieck). Für Planeten, Monde und Kuppeln, bei denen kein Längen-/Breitengrad-Raster
## sichtbar sein soll.
static func add_icosphere(st: SurfaceTool, center: Vector3, radius: float, color: Color, subdivisions: int = 2, basis: Basis = Basis.IDENTITY) -> void:
	var tris := icosphere_triangles(subdivisions)
	for i in range(0, tris.size(), 3):
		var a: Vector3 = tris[i]
		var b: Vector3 = tris[i + 1]
		var c: Vector3 = tris[i + 2]
		var outward := (a + b + c).normalized()
		add_tri(st, center + basis * (a * radius), center + basis * (b * radius), center + basis * (c * radius), color, basis * outward)


## Kantige Schneeverwehung (Windwehe) als eigene Low-Poly-Geometrie: langgestreckter
## Dünenrücken aus vier Querschnitten (Fuß Süd, Grat, Fuß Nord), 18 flache Dreiecke
## mit Vertexfarben (helle Krone, blaue Flanken). Die Enden laufen spitz und flach
## aus, damit keine schwebende Scheibe oder Pilzform entsteht. Ersetzt das
## Standard-PrismMesh.
static func build_snow_drift_mesh() -> ArrayMesh:
	var st := begin()
	# Querschnitte entlang der Längsachse X: [x, Grat-Höhe, Grat-Z-Versatz, halbe Breite].
	var stations := [
		[-1.0, 0.10, 0.04, 0.26],
		[-0.55, 0.62, 0.14, 0.58],
		[0.02, 0.95, -0.08, 0.74],
		[0.58, 0.66, 0.10, 0.54],
		[1.0, 0.10, -0.04, 0.24],
	]
	var crest_col := Color(0.88, 0.93, 1.0)
	var flank_col := Color(0.68, 0.80, 0.95)
	var south_col := Color(0.56, 0.71, 0.92)
	var sections: Array = []
	for s in stations:
		var sx: float = s[0]
		var cy: float = s[1]
		var cz: float = s[2]
		var hw: float = s[3]
		sections.append({
			"south": Vector3(sx, 0.0, cz - hw),
			"crest": Vector3(sx, cy, cz),
			"north": Vector3(sx, 0.0, cz + hw),
		})
	for i in sections.size() - 1:
		var a: Dictionary = sections[i]
		var b: Dictionary = sections[i + 1]
		var sa: Vector3 = a["south"]
		var ca: Vector3 = a["crest"]
		var na: Vector3 = a["north"]
		var sb: Vector3 = b["south"]
		var cb: Vector3 = b["crest"]
		var nb: Vector3 = b["north"]
		# Sonnenabgewandte Südflanke (z-) und sonnige Nordflanke (z+).
		add_tri(st, sa, sb, cb, south_col, Vector3(0.0, 0.7, -1.0))
		add_tri(st, sa, cb, ca, south_col, Vector3(0.0, 0.8, -1.0))
		add_tri(st, na, ca, cb, flank_col, Vector3(0.0, 0.8, 1.0))
		add_tri(st, na, cb, nb, flank_col, Vector3(0.0, 0.7, 1.0))
	# Spitze Endkappen an beiden Längsenden.
	var first: Dictionary = sections[0]
	var last: Dictionary = sections[sections.size() - 1]
	add_tri(st, first["south"], first["crest"], first["north"], flank_col, Vector3(-1.0, 0.4, 0.0))
	add_tri(st, last["south"], last["north"], last["crest"], flank_col, Vector3(1.0, 0.4, 0.0))
	return commit(st)


## Flacher Ring in der XZ-Ebene (weiße Vertexfarbe, Material färbt ihn). skip_every > 0 lässt
## jeden n-ten Abschnitt aus (gestrichelter Ring).
static func build_ring_mesh(r_inner: float, r_outer: float, segments: int = 96, y: float = 0.0, skip_every: int = 0) -> ArrayMesh:
	var st := begin()
	for s in segments:
		if skip_every > 0 and (s % skip_every) == (skip_every - 1):
			continue
		var a0 := TAU * float(s) / float(segments)
		var a1 := TAU * float(s + 1) / float(segments)
		var p0 := Vector3(cos(a0) * r_outer, y, sin(a0) * r_outer)
		var p1 := Vector3(cos(a1) * r_outer, y, sin(a1) * r_outer)
		var p2 := Vector3(cos(a1) * r_inner, y, sin(a1) * r_inner)
		var p3 := Vector3(cos(a0) * r_inner, y, sin(a0) * r_inner)
		add_quad(st, p0, p1, p2, p3, Color.WHITE, UP)
	return commit(st)


## Reichweitenring: dünner durchgehender Ring plus gestrichelter Hauptring (Radius 1).
static func build_range_ring_mesh(segments: int = 120) -> ArrayMesh:
	var st := begin()
	for s in segments:
		var a0 := TAU * float(s) / float(segments)
		var a1 := TAU * float(s + 1) / float(segments)
		var p0 := Vector3(cos(a0) * 0.946, 0.0, sin(a0) * 0.946)
		var p1 := Vector3(cos(a1) * 0.946, 0.0, sin(a1) * 0.946)
		var p2 := Vector3(cos(a1) * 0.928, 0.0, sin(a1) * 0.928)
		var p3 := Vector3(cos(a0) * 0.928, 0.0, sin(a0) * 0.928)
		add_quad(st, p0, p1, p2, p3, Color.WHITE, UP)
		if (s % 4) != 3:
			var q0 := Vector3(cos(a0) * 1.0, 0.0, sin(a0) * 1.0)
			var q1 := Vector3(cos(a1) * 1.0, 0.0, sin(a1) * 1.0)
			var q2 := Vector3(cos(a1) * 0.972, 0.0, sin(a1) * 0.972)
			var q3 := Vector3(cos(a0) * 0.972, 0.0, sin(a0) * 0.972)
			add_quad(st, q0, q1, q2, q3, Color.WHITE, UP)
	return commit(st)


## Gefüllte Kreisscheibe in der XZ-Ebene (Radius 1, weiße Vertexfarbe).
static func build_disc_mesh(segments: int = 64, y: float = 0.0) -> ArrayMesh:
	var st := begin()
	var center := Vector3(0.0, y, 0.0)
	for s in segments:
		var a0 := TAU * float(s) / float(segments)
		var a1 := TAU * float(s + 1) / float(segments)
		add_tri(st, center, Vector3(cos(a0), y, sin(a0)), Vector3(cos(a1), y, sin(a1)), Color.WHITE, UP)
	return commit(st)


## Facettierter Zylinder/Kegel um den Ursprung (Y von -height/2 bis +height/2, flache
## Normalen je Seite, Deckel als Fächer). Low-Poly-Ersatz für CylinderMesh.
static func build_cyl_mesh(r_top: float, r_bot: float, height: float, sides: int = 12, cap_top: bool = true, cap_bottom: bool = true, material: Material = null) -> ArrayMesh:
	var st := begin()
	add_cyl(st, Vector3.ZERO, r_top, r_bot, height, sides, Color.WHITE, Basis.IDENTITY, cap_top, cap_bottom)
	return commit(st, material)


## Facettierter Torus in der XZ-Ebene (flache Normalen je Fläche). segments = Abschnitte
## um den Ring, sides = Ecken des Querschnitts (4 = kantiges Band mit flacher Ober-/Unterseite).
static func build_torus_mesh(r_inner: float, r_outer: float, segments: int = 20, sides: int = 4, material: Material = null) -> ArrayMesh:
	var st := begin()
	add_torus(st, Vector3.ZERO, r_inner, r_outer, segments, sides, Color.WHITE)
	return commit(st, material)


## Torus-Körper in der XZ-Ebene um center (Low-Poly: flache Normalen je Fläche).
static func add_torus(st: SurfaceTool, center: Vector3, r_inner: float, r_outer: float, segments: int, sides: int, color: Color, basis: Basis = Basis.IDENTITY) -> void:
	var rc := (r_inner + r_outer) * 0.5
	var rt := maxf((r_outer - r_inner) * 0.5, 0.0001)
	for s in segments:
		var a0 := TAU * float(s) / float(segments)
		var a1 := TAU * float(s + 1) / float(segments)
		var am := (a0 + a1) * 0.5
		for q in sides:
			var b0 := TAU * (float(q) + 0.5) / float(sides)
			var b1 := TAU * (float(q) + 1.5) / float(sides)
			var bm := (b0 + b1) * 0.5
			var p00 := center + basis * _torus_point(a0, b0, rc, rt)
			var p10 := center + basis * _torus_point(a1, b0, rc, rt)
			var p11 := center + basis * _torus_point(a1, b1, rc, rt)
			var p01 := center + basis * _torus_point(a0, b1, rc, rt)
			var outward := (basis * (Vector3(cos(am), 0.0, sin(am)) * cos(bm) + Vector3(0.0, sin(bm), 0.0))).normalized()
			add_quad(st, p00, p10, p11, p01, color, outward)


static func _torus_point(angle: float, tube_angle: float, rc: float, rt: float) -> Vector3:
	var rr := rc + rt * cos(tube_angle)
	return Vector3(cos(angle) * rr, rt * sin(tube_angle), sin(angle) * rr)


## Kugel aus Ikosaeder-Facetten als fertiges Mesh (Low-Poly für Leuchtkörper, Kuppeln,
## Partikel, Schalen). subdivisions 0 = 20, 1 = 80, 2 = 320, 3 = 1280 Dreiecke.
static func build_icosphere_mesh(radius: float = 1.0, subdivisions: int = 1, material: Material = null, squash: Vector3 = Vector3.ONE) -> ArrayMesh:
	var st := begin()
	var tris := icosphere_triangles(subdivisions)
	for i in range(0, tris.size(), 3):
		var a: Vector3 = tris[i]
		var b: Vector3 = tris[i + 1]
		var c: Vector3 = tris[i + 2]
		var outward := ((a + b + c) * squash).normalized()
		add_tri(st, a * radius * squash, b * radius * squash, c * radius * squash, Color.WHITE, outward)
	return commit(st, material)


## Höhenfeld-Mesh. height_fn(x, z) -> float, color_fn(x, z, height, slope) -> Color.
static func build_heightfield(x0: float, x1: float, z0: float, z1: float, nx: int, nz: int, height_fn: Callable, color_fn: Callable) -> ArrayMesh:
	var st := begin()
	var dx := (x1 - x0) / float(nx)
	var dz := (z1 - z0) / float(nz)
	var eps := 0.75
	for iz in nz:
		for ix in nx:
			var xa := x0 + dx * float(ix)
			var xb := xa + dx
			var za := z0 + dz * float(iz)
			var zb := za + dz
			var ha: float = height_fn.call(xa, za)
			var hb: float = height_fn.call(xb, za)
			var hc: float = height_fn.call(xb, zb)
			var hd: float = height_fn.call(xa, zb)
			var pa := Vector3(xa, ha, za)
			var pb := Vector3(xb, hb, za)
			var pc := Vector3(xb, hc, zb)
			var pd := Vector3(xa, hd, zb)
			var na := _grid_normal(height_fn, xa, za, eps)
			var nb := _grid_normal(height_fn, xb, za, eps)
			var nc := _grid_normal(height_fn, xb, zb, eps)
			var nd := _grid_normal(height_fn, xa, zb, eps)
			var ca: Color = color_fn.call(xa, za, ha, 1.0 - na.y)
			var cb: Color = color_fn.call(xb, za, hb, 1.0 - nb.y)
			var cc: Color = color_fn.call(xb, zb, hc, 1.0 - nc.y)
			var cd: Color = color_fn.call(xa, zb, hd, 1.0 - nd.y)
			var a_ent := [pa, na, ca, Vector2.ZERO]
			var b_ent := [pb, nb, cb, Vector2.ZERO]
			var c_ent := [pc, nc, cc, Vector2.ZERO]
			var d_ent := [pd, nd, cd, Vector2.ZERO]
			add_tri_verts(st, [a_ent, d_ent, c_ent], na + nc)
			add_tri_verts(st, [a_ent, c_ent, b_ent], na + nb)
	return commit(st)


static func _grid_normal(height_fn: Callable, x: float, z: float, eps: float) -> Vector3:
	var hl: float = height_fn.call(x - eps, z)
	var hr: float = height_fn.call(x + eps, z)
	var hd: float = height_fn.call(x, z - eps)
	var hu: float = height_fn.call(x, z + eps)
	return Vector3(hl - hr, 2.0 * eps, hd - hu).normalized()


## Rundet die Ecken einer Punktfolge (XZ): jede Innenecke wird durch einen Kreisbogen
## mit dem Tangentenabstand radius ersetzt. Liefert eine dichte, stetige Punktfolge.
static func round_polyline(points: Array[Vector2], radius: float, arc_steps: int = 10) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if points.is_empty():
		return out
	out.append(points[0])
	if points.size() < 3:
		for i in range(1, points.size()):
			out.append(points[i])
		return out
	for i in range(1, points.size() - 1):
		var prev := points[i - 1]
		var corner := points[i]
		var next := points[i + 1]
		var len_in := (corner - prev).length()
		var len_out := (next - corner).length()
		if len_in < 0.001 or len_out < 0.001:
			out.append(corner)
			continue
		var d_in := (corner - prev) / len_in
		var d_out := (next - corner) / len_out
		var cross := d_in.x * d_out.y - d_in.y * d_out.x
		var dot := clampf(d_in.dot(d_out), -1.0, 1.0)
		var theta := acos(dot)
		if theta < 0.02:
			out.append(corner)
			continue
		var half_tan := tan(theta * 0.5)
		var tangent := minf(radius * half_tan, 0.45 * minf(len_in, len_out))
		var arc_r := tangent / half_tan
		var start := corner - d_in * tangent
		var end := corner + d_out * tangent
		# Kreismittelpunkt liegt auf der Winkelhalbierenden auf der Innenseite der Kurve.
		# Abstand Ecke–Mittelpunkt = r / cos(theta/2) (rechtwinkliges Dreieck Ecke,
		# Tangentenpunkt, Mittelpunkt); bei 90° identisch mit r / sin(45°).
		var bisector := (Vector2(d_out.x - d_in.x, d_out.y - d_in.y)).normalized()
		var center := corner + bisector * (arc_r / maxf(cos(theta * 0.5), 0.001))
		var a0 := atan2(start.y - center.y, start.x - center.x)
		var sweep := theta * (1.0 if cross >= 0.0 else -1.0)
		if cross == 0.0:
			out.append(corner)
			continue
		out.append(start)
		for k in range(1, arc_steps):
			var a := a0 + sweep * float(k) / float(arc_steps)
			out.append(center + Vector2(cos(a), sin(a)) * arc_r)
		out.append(end)
	out.append(points[points.size() - 1])
	return out


## Durchgehender Straßenstreifen entlang einer Punktfolge (XZ): keine Lücken oder
## Überlappungen an Kurven. UV.x = 0..1 über die Breite, UV.y = Meter entlang der Strecke.
## v_start ist der UV.y-Wert am ersten Punkt (für nahtlose Straßenanschlüsse).
static func build_road_strip(points: Array[Vector2], half_width: float, lateral: float, y: float, color: Color = Color.WHITE, v_start: float = 0.0) -> ArrayMesh:
	var st := begin()
	if points.size() < 2:
		return commit(st)
	var lefts: Array[Vector2] = []
	var rights: Array[Vector2] = []
	for i in points.size():
		var tangent: Vector2
		if i == 0:
			tangent = (points[1] - points[0]).normalized()
		elif i == points.size() - 1:
			tangent = (points[i] - points[i - 1]).normalized()
		else:
			tangent = (points[i + 1] - points[i - 1]).normalized()
		var n := Vector2(-tangent.y, tangent.x)
		var center := points[i] + n * lateral
		lefts.append(center - n * half_width)
		rights.append(center + n * half_width)
	var dist := v_start
	for i in points.size() - 1:
		var seg := (points[i + 1] - points[i]).length()
		var v0 := dist
		var v1 := dist + seg
		var a_l := lefts[i]
		var a_r := rights[i]
		var b_l := lefts[i + 1]
		var b_r := rights[i + 1]
		var p_la := Vector3(a_l.x, y, a_l.y)
		var p_ra := Vector3(a_r.x, y, a_r.y)
		var p_lb := Vector3(b_l.x, y, b_l.y)
		var p_rb := Vector3(b_r.x, y, b_r.y)
		add_tri(st, p_la, p_ra, p_rb, color, UP, Vector2(0.0, v0), Vector2(1.0, v0), Vector2(1.0, v1))
		add_tri(st, p_la, p_rb, p_lb, color, UP, Vector2(0.0, v0), Vector2(1.0, v1), Vector2(0.0, v1))
		dist = v1
	return commit(st)


## Quergewölbte Fahrbahn: mehrere Längsstreifen über die Breite, leichte Wölbung in
## der Mitte und abgesenkte Ränder. UV.x = 0..1 über die Breite, UV.y = Meter.
## v_start ist der UV.y-Wert am ersten Punkt (für nahtlose Straßenanschlüsse).
static func build_road_camber(points: Array[Vector2], half_width: float, y: float, crown: float, color: Color = Color.WHITE, v_start: float = 0.0) -> ArrayMesh:
	var st := begin()
	if points.size() < 2:
		return commit(st)
	var fracs: Array[float] = [-1.0, -0.80, -0.45, 0.0, 0.45, 0.80, 1.0]
	var rows: Array = []
	for i in points.size():
		var tangent: Vector2
		if i == 0:
			tangent = (points[1] - points[0]).normalized()
		elif i == points.size() - 1:
			tangent = (points[i] - points[i - 1]).normalized()
		else:
			tangent = (points[i + 1] - points[i - 1]).normalized()
		var n := Vector2(-tangent.y, tangent.x)
		var row: Array[Vector3] = []
		for u in fracs:
			var lifted := y + crown * (1.0 - u * u) - 0.022 * smoothstep(0.70, 1.0, absf(u))
			var q := points[i] + n * (u * half_width)
			row.append(Vector3(q.x, lifted, q.y))
		rows.append(row)
	var dist := v_start
	for i in points.size() - 1:
		var seg := (points[i + 1] - points[i]).length()
		var v0 := dist
		var v1 := dist + seg
		for b in fracs.size() - 1:
			var u0 := (fracs[b] + 1.0) * 0.5
			var u1 := (fracs[b + 1] + 1.0) * 0.5
			var p00: Vector3 = rows[i][b]
			var p10: Vector3 = rows[i][b + 1]
			var p01: Vector3 = rows[i + 1][b]
			var p11: Vector3 = rows[i + 1][b + 1]
			add_tri(st, p00, p10, p11, color, UP, Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1))
			add_tri(st, p00, p11, p01, color, UP, Vector2(u0, v0), Vector2(u1, v1), Vector2(u0, v1))
		dist = v1
	return commit(st)


## Scharf geschnittene, geschobene Schneewälle längs der Straße: steile Innenkante,
## ebene Krone und abfallende Außenflanke, durchgehend entlang der runden Kurven.
## Vertexfarben: hell auf der Krone, bläulich an den Flanken.
static func build_plowed_banks(points: Array[Vector2], half_width: float, side: float, color_top: Color, color_side: Color) -> ArrayMesh:
	var st := begin()
	if points.size() < 2:
		return commit(st)
	var offsets: Array[float] = [0.005, 0.14, 0.27, 0.52, 0.80]
	var count := points.size()
	var rows: Array = []
	var dirs: Array[Vector3] = []
	var dists: Array[float] = []
	var dist := 0.0
	for i in count:
		if i > 0:
			dist += (points[i] - points[i - 1]).length()
		dists.append(dist)
		var tangent: Vector2
		if i == 0:
			tangent = (points[1] - points[0]).normalized()
		elif i == count - 1:
			tangent = (points[i] - points[i - 1]).normalized()
		else:
			tangent = (points[i + 1] - points[i - 1]).normalized()
		var n := Vector2(-tangent.y, tangent.x) * side
		dirs.append(Vector3(n.x, 0.0, n.y))
		var crest := 0.205 + 0.028 * sin(dist * 0.85 + 0.6) + 0.014 * sin(dist * 2.15 + 1.3)
		var heights: Array[float] = [0.012, crest * 0.74, crest, crest * 0.50, -0.012]
		var row: Array[Vector3] = []
		for k in offsets.size():
			var q := points[i] + n * (half_width + offsets[k])
			row.append(Vector3(q.x, heights[k], q.y))
		rows.append(row)
	var band_col: Array[Color] = [color_side.lerp(color_top, 0.55), color_top, color_top.lerp(color_side, 0.30), color_side]
	for i in count - 1:
		var n_avg := (dirs[i] + dirs[i + 1]).normalized()
		var v0 := dists[i]
		var v1 := dists[i + 1]
		for b in 4:
			var nn: Vector3
			match b:
				0:
					nn = (UP * 0.55 - n_avg * 0.83).normalized()
				1:
					nn = (UP + n_avg * 0.22).normalized()
				2:
					nn = (UP * 0.90 + n_avg * 0.42).normalized()
				_:
					nn = (UP * 0.55 + n_avg * 0.83).normalized()
			var u0 := float(b) / 4.0
			var u1 := float(b + 1) / 4.0
			var p00: Vector3 = rows[i][b]
			var p10: Vector3 = rows[i][b + 1]
			var p01: Vector3 = rows[i + 1][b]
			var p11: Vector3 = rows[i + 1][b + 1]
			add_tri(st, p00, p10, p11, band_col[b], nn, Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1))
			add_tri(st, p00, p11, p01, band_col[b], nn, Vector2(u0, v0), Vector2(u1, v1), Vector2(u0, v1))
	return commit(st)


# --- Felsen -------------------------------------------------------------------

const ICO_T := 1.6180339887
const ICO_VERTS: Array[Vector3] = [
	Vector3(-1, ICO_T, 0), Vector3(1, ICO_T, 0), Vector3(-1, -ICO_T, 0), Vector3(1, -ICO_T, 0),
	Vector3(0, -1, ICO_T), Vector3(0, 1, ICO_T), Vector3(0, -1, -ICO_T), Vector3(0, 1, -ICO_T),
	Vector3(ICO_T, 0, -1), Vector3(ICO_T, 0, 1), Vector3(-ICO_T, 0, -1), Vector3(-ICO_T, 0, 1),
]
const ICO_FACES: Array[int] = [
	0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11,
	1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
	3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9,
	4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1,
]


static func _hash3(p: Vector3) -> float:
	return fposmod(sin(p.dot(Vector3(127.1, 311.7, 74.7))) * 43758.5453, 1.0)


## Facettiger Schneefelsen (Grundradius 1, Höhe ca. 1,5). Ecken mit Schneekappen.
static func build_rock_mesh(variation: float = 0.0) -> ArrayMesh:
	var st := begin()
	var ico: Array[Vector3] = []
	for v in ICO_VERTS:
		ico.append(v.normalized())
	var faces: Array = []
	for f in range(0, ICO_FACES.size(), 3):
		var ia := ICO_FACES[f]
		var ib := ICO_FACES[f + 1]
		var ic := ICO_FACES[f + 2]
		var a := ico[ia]
		var b := ico[ib]
		var c := ico[ic]
		var ab := ((a + b) * 0.5).normalized()
		var bc := ((b + c) * 0.5).normalized()
		var ca := ((c + a) * 0.5).normalized()
		faces.append([a, ab, ca])
		faces.append([ab, b, bc])
		faces.append([ca, bc, c])
		faces.append([ab, bc, ca])
	var rock_dark := Color(0.27, 0.35, 0.47)
	var rock_light := Color(0.46, 0.57, 0.71)
	var snow_a := Color(0.66, 0.74, 0.87)
	var snow_b := Color(0.78, 0.85, 0.94)
	for face in faces:
		var va: Vector3 = _displace_ico(face[0], variation)
		var vb: Vector3 = _displace_ico(face[1], variation)
		var vc: Vector3 = _displace_ico(face[2], variation)
		var centroid := (va + vb + vc) / 3.0
		var cross := (vb - va).cross(vc - va)
		if cross.length_squared() < 0.000001:
			continue
		var n := cross.normalized()
		if n.dot(centroid) < 0.0:
			n = -n
		var hval := _hash3(centroid * 9.0 + Vector3(variation, 1.3, 4.1))
		var face_n_y := absf(n.y)
		var col: Color
		if face_n_y > 0.48 + (hval - 0.5) * 0.18:
			col = snow_a.lerp(snow_b, hval)
		else:
			col = rock_dark.lerp(rock_light, hval * 0.75 + maxf(0.0, n.y) * 0.35)
		# Ebene Normale verwenden (facettierte Optik)
		add_tri(st, va, vb, vc, col, n)
	return commit(st)


static func _displace_ico(dir: Vector3, variation: float) -> Vector3:
	var ph := variation * 2.31
	var bump := 1.0 + 0.20 * sin(dir.x * 3.4 + ph) * sin(dir.z * 3.1 + ph * 1.6) + 0.15 * sin(dir.y * 4.1 + dir.x * 2.3 + ph * 0.7)
	bump += 0.08 * sin(dir.z * 6.3 + ph * 2.2)
	var p := dir * bump
	p.y = p.y * 0.74 + 0.18
	p.x *= 1.12
	p.z *= 1.05
	if p.y < -0.35:
		p.y = -0.35
	return p


# --- Eissplitter --------------------------------------------------------------

## Eissplitter (Grundradius 1, Höhe ca. 3,5). Vertex-Alpha = Höhenanteil für das Eis-Shader.
static func build_ice_shard_mesh() -> ArrayMesh:
	var st := begin()
	var sides := 6
	var centers: Array[Vector3] = [
		Vector3(0.0, -0.5, 0.0), Vector3(0.05, 1.45, 0.02), Vector3(0.12, 2.55, 0.05), Vector3(0.19, 3.5, 0.08),
	]
	var radii: Array[float] = [1.0, 0.78, 0.46, 0.0]
	var levels: Array[float] = [0.0, 0.42, 0.74, 1.0]
	var col_base := Color(0.22, 0.44, 0.78)
	var col_mid := Color(0.40, 0.66, 0.93)
	var col_top := Color(0.60, 0.82, 0.98)
	var col_tip := Color(0.78, 0.92, 1.0)
	var cols: Array[Color] = [col_base, col_mid, col_top, col_tip]
	var angle0 := 0.4
	for ring in range(0, 3):
		for s in sides:
			var a0 := angle0 + TAU * float(s) / float(sides)
			var a1 := angle0 + TAU * float(s + 1) / float(sides)
			var r0: float = radii[ring]
			var r1: float = radii[ring + 1]
			var c0: Vector3 = centers[ring]
			var c1: Vector3 = centers[ring + 1]
			var p00 := c0 + Vector3(cos(a0) * r0, 0.0, sin(a0) * r0)
			var p01 := c0 + Vector3(cos(a1) * r0, 0.0, sin(a1) * r0)
			var p10 := c1 + Vector3(cos(a0) * r1, 0.0, sin(a0) * r1)
			var p11 := c1 + Vector3(cos(a1) * r1, 0.0, sin(a1) * r1)
			var n00 := Vector3(cos(a0), 0.42, sin(a0)).normalized()
			var n01 := Vector3(cos(a1), 0.42, sin(a1)).normalized()
			var t0: float = levels[ring]
			var t1: float = levels[ring + 1]
			var k0: Color = cols[ring]
			var k1: Color = cols[ring + 1]
			var col_a0 := Color(k0.r, k0.g, k0.b, t0)
			var col_a1 := Color(k0.r, k0.g, k0.b, t0)
			var col_b0 := Color(k1.r, k1.g, k1.b, t1)
			var col_b1 := Color(k1.r, k1.g, k1.b, t1)
			var e00 := [p00, n00, col_a0, Vector2.ZERO]
			var e01 := [p01, n01, col_a1, Vector2.ZERO]
			var e10 := [p10, n00, col_b0, Vector2.ZERO]
			var e11 := [p11, n01, col_b1, Vector2.ZERO]
			var outward := (n00 + n01).normalized()
			if r1 <= 0.001:
				add_tri_verts(st, [e00, e01, e10], outward)
			else:
				add_tri_verts(st, [e00, e01, e11], outward)
				add_tri_verts(st, [e00, e11, e10], outward)
	return commit(st)


# --- Parabolschüssel ----------------------------------------------------------

## Offene Parabolschüssel, Achse +Y, Radius 1, Tiefe 1 (wird per Knoten skaliert).
static func build_dish_mesh(segments: int = 22, rings: int = 4) -> ArrayMesh:
	var st := begin()
	var ts: Array[float] = [0.0, 0.32, 0.60, 0.82, 1.0]
	var col_center := Color(0.70, 0.78, 0.88)
	var col_rim := Color(0.86, 0.92, 0.97)
	for r in range(0, rings):
		var ta: float = ts[r]
		var tb: float = ts[r + 1]
		for s in segments:
			var a0 := TAU * float(s) / float(segments)
			var a1 := TAU * float(s + 1) / float(segments)
			var p00 := _dish_point(ta, a0)
			var p01 := _dish_point(ta, a1)
			var p10 := _dish_point(tb, a0)
			var p11 := _dish_point(tb, a1)
			var c0 := col_center.lerp(col_rim, ta)
			var c1 := col_center.lerp(col_rim, tb)
			var e00 := [p00, UP, c0, Vector2(ta, float(s) / float(segments))]
			var e01 := [p01, UP, c0, Vector2(ta, float(s + 1) / float(segments))]
			var e10 := [p10, UP, c1, Vector2(tb, float(s) / float(segments))]
			var e11 := [p11, UP, c1, Vector2(tb, float(s + 1) / float(segments))]
			if r == 0:
				add_tri_verts(st, [e00, e11, e10], UP)
			else:
				add_tri_verts(st, [e00, e01, e11], UP)
				add_tri_verts(st, [e00, e11, e10], UP)
	return commit(st)


static func _dish_point(t: float, angle: float) -> Vector3:
	return Vector3(cos(angle) * t, t * t, sin(angle) * t)


# --- Fahne --------------------------------------------------------------------

## Fahnenfläche in der XY-Ebene (x: 0..width, y: 0..-height), UVs für das Fahnen-Shader.
static func build_flag_mesh(width: float, height: float, cols: int = 14, rows: int = 5) -> ArrayMesh:
	var st := begin()
	for row in rows:
		for col in cols:
			var u0 := float(col) / float(cols)
			var u1 := float(col + 1) / float(cols)
			var v0 := float(row) / float(rows)
			var v1 := float(row + 1) / float(rows)
			var a := Vector3(u0 * width, -v0 * height, 0.0)
			var b := Vector3(u1 * width, -v0 * height, 0.0)
			var c := Vector3(u1 * width, -v1 * height, 0.0)
			var d := Vector3(u0 * width, -v1 * height, 0.0)
			add_tri(st, a, b, c, Color.WHITE, Vector3(0.0, 0.0, 1.0), Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1))
			add_tri(st, a, c, d, Color.WHITE, Vector3(0.0, 0.0, 1.0), Vector2(u0, v0), Vector2(u1, v1), Vector2(u0, v1))
	return commit(st)
