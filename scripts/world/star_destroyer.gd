class_name StarDestroyer
extends Node3D
const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
## Imperialer Sternenzerstörer als imposante Low-Poly-3D-Silhouette am Himmel über Hoth
## und im Hauptmenü: keilförmiger Rumpf mit Panzerplatten, abgeschrägten Terrassen,
## Brückenturm mit facettierten Schildkuppeln, Turbolaser-Türmen, Flanken-Pods,
## Kielschnitt, Fensterbändern, Positionsleuchten und drei facettierten Triebwerken
## mit Leuchthof. Lokale Achsen: Nase +X, Breite entlang Z, Oben +Y.

const LENGTH := 260.0
const HALF_WIDTH := 74.0
const RIDGE_HEIGHT := 7.0
const BELT_DEPTH := 9.0
const KEEL_DEPTH := 24.0

var _hull_material: ShaderMaterial
var _window_material: StandardMaterial3D
var _engine_material: StandardMaterial3D
var _engine_halo_material: StandardMaterial3D
var _engine_plume_material: StandardMaterial3D


func _ready() -> void:
	_build()


func _half_width_at(x: float) -> float:
	return HALF_WIDTH * clampf((LENGTH * 0.5 - x) / LENGTH, 0.0, 1.0)


func _ridge_at(x: float) -> float:
	return RIDGE_HEIGHT * clampf((LENGTH * 0.5 - x) / LENGTH, 0.0, 1.0)


func _keel_at(x: float) -> float:
	return -KEEL_DEPTH * clampf((LENGTH * 0.5 - x) / LENGTH, 0.0, 1.0)


## Höhe der Rumpfunterseite an der Stelle (x, z): linear zwischen Kiel (z = 0) und Gürtel.
func _under_y(x: float, z: float) -> float:
	var w := _half_width_at(x) * 1.07
	var k := _keel_at(x)
	return lerpf(k, -BELT_DEPTH, clampf(absf(z) / maxf(w, 0.01), 0.0, 1.0))


## Abgeschrägter Quaderstumpf (unten breiter/tiefer als oben) für gestufte Aufbauten.
static func _add_frustum(st: SurfaceTool, cx: float, y0: float, cz: float, wb: float, db: float, wt: float, dt: float, h: float, col_side: Color, col_top: Color) -> void:
	var y1 := y0 + h
	var bx0 := cx - wb * 0.5
	var bx1 := cx + wb * 0.5
	var bz0 := cz - db * 0.5
	var bz1 := cz + db * 0.5
	var tx0 := cx - wt * 0.5
	var tx1 := cx + wt * 0.5
	var tz0 := cz - dt * 0.5
	var tz1 := cz + dt * 0.5
	HothGeometry.add_quad(st, Vector3(tx0, y1, tz0), Vector3(tx0, y1, tz1), Vector3(tx1, y1, tz1), Vector3(tx1, y1, tz0), col_top, Vector3(0.0, 1.0, 0.0))
	HothGeometry.add_quad(st, Vector3(bx0, y0, bz0), Vector3(bx1, y0, bz0), Vector3(tx1, y1, tz0), Vector3(tx0, y1, tz0), col_side, Vector3(0.0, 0.6, -1.0))
	HothGeometry.add_quad(st, Vector3(bx1, y0, bz1), Vector3(bx0, y0, bz1), Vector3(tx0, y1, tz1), Vector3(tx1, y1, tz1), col_side, Vector3(0.0, 0.6, 1.0))
	HothGeometry.add_quad(st, Vector3(bx0, y0, bz1), Vector3(bx0, y0, bz0), Vector3(tx0, y1, tz0), Vector3(tx0, y1, tz1), col_side, Vector3(-1.0, 0.6, 0.0))
	HothGeometry.add_quad(st, Vector3(bx1, y0, bz0), Vector3(bx1, y0, bz1), Vector3(tx1, y1, tz1), Vector3(tx1, y1, tz0), col_side, Vector3(1.0, 0.6, 0.0))


## Abgeschrägter Quader (Chamfer an allen zwölf Kanten, flache Normalen) mit optionaler
## Basis – für Finnen, Panzerplatten und Aufbauten statt reiner Klötze.
static func _add_beveled_box(st: SurfaceTool, center: Vector3, size: Vector3, color: Color, basis: Basis = Basis.IDENTITY, bevel_frac: float = 0.16) -> void:
	var h := size * 0.5
	var min_dim := minf(size.x, minf(size.y, size.z))
	var c := minf(min_dim * bevel_frac, min_dim * 0.30)
	if c <= 0.0001:
		HothGeometry.add_box_basis(st, center, size, color, basis)
		return
	var ix := h.x - c
	var iy := h.y - c
	var iz := h.z - c
	var p := func(x: float, y: float, z: float) -> Vector3:
		return center + basis * Vector3(x, y, z)
	var n := func(x: float, y: float, z: float) -> Vector3:
		return (basis * Vector3(x, y, z)).normalized()
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				HothGeometry.add_tri(st, p.call(sx * h.x, sy * iy, sz * iz), p.call(sx * ix, sy * h.y, sz * iz), p.call(sx * ix, sy * iy, sz * h.z), color, n.call(sx, sy, sz))
	for sx: float in [-1.0, 1.0]:
		var x := sx * h.x
		HothGeometry.add_quad(st, p.call(x, -iy, -iz), p.call(x, -iy, iz), p.call(x, iy, iz), p.call(x, iy, -iz), color, n.call(sx, 0.0, 0.0))
	for sy: float in [-1.0, 1.0]:
		var y := sy * h.y
		HothGeometry.add_quad(st, p.call(-ix, y, -iz), p.call(ix, y, -iz), p.call(ix, y, iz), p.call(-ix, y, iz), color, n.call(0.0, sy, 0.0))
	for sz: float in [-1.0, 1.0]:
		var z := sz * h.z
		HothGeometry.add_quad(st, p.call(-ix, -iy, z), p.call(ix, -iy, z), p.call(ix, iy, z), p.call(-ix, iy, z), color, n.call(0.0, 0.0, sz))
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			HothGeometry.add_quad(st, p.call(sx * h.x, sy * iy, -iz), p.call(sx * h.x, sy * iy, iz), p.call(sx * ix, sy * h.y, iz), p.call(sx * ix, sy * h.y, -iz), color, n.call(sx, sy, 0.0))
	for sy: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			HothGeometry.add_quad(st, p.call(-ix, sy * h.y, sz * iz), p.call(ix, sy * h.y, sz * iz), p.call(ix, sy * iy, sz * h.z), p.call(-ix, sy * iy, sz * h.z), color, n.call(0.0, sy, sz))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			HothGeometry.add_quad(st, p.call(sx * h.x, -iy, sz * iz), p.call(sx * h.x, iy, sz * iz), p.call(sx * ix, iy, sz * h.z), p.call(sx * ix, -iy, sz * h.z), color, n.call(sx, 0.0, sz))


func _build() -> void:
	# Rumpf mit Panzerplatten-Raster und Abnutzung; ohne Dunst, damit die Silhouette
	# über Hoth und im Weltraum klar bleibt.
	_hull_material = SurfaceLibrary.create("hull_sd_lp", {}, true)

	_window_material = StandardMaterial3D.new()
	_window_material.albedo_color = Color(1.0, 0.86, 0.66)
	_window_material.emission_enabled = true
	_window_material.emission = Color(1.0, 0.82, 0.58)
	_window_material.emission_energy_multiplier = 1.35
	_window_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_window_material.disable_fog = true

	_engine_material = StandardMaterial3D.new()
	_engine_material.albedo_color = Color(0.80, 0.92, 1.0)
	_engine_material.emission_enabled = true
	_engine_material.emission = Color(0.70, 0.86, 1.0)
	_engine_material.emission_energy_multiplier = 3.4
	_engine_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_engine_material.disable_fog = true

	# Weicher Leuchthof um die Triebwerke (additiv, transparent).
	_engine_halo_material = StandardMaterial3D.new()
	_engine_halo_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_engine_halo_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_engine_halo_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_engine_halo_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_engine_halo_material.albedo_color = Color(0.50, 0.72, 1.0, 0.34)
	_engine_halo_material.emission_enabled = true
	_engine_halo_material.emission = Color(0.42, 0.64, 1.0)
	_engine_halo_material.emission_energy_multiplier = 1.5
	_engine_halo_material.disable_fog = true

	# Längere, weiche Triebwerksfahne hinter den Düsen (additiv).
	_engine_plume_material = StandardMaterial3D.new()
	_engine_plume_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_engine_plume_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_engine_plume_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_engine_plume_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_engine_plume_material.albedo_color = Color(0.42, 0.66, 1.0, 0.42)
	_engine_plume_material.emission_enabled = true
	_engine_plume_material.emission = Color(0.36, 0.58, 1.0)
	_engine_plume_material.emission_energy_multiplier = 1.8
	_engine_plume_material.disable_fog = true

	_build_hull()
	_build_superstructure()
	_build_greebles()
	_build_windows()
	_build_nav_lights()
	_build_engines()


func _build_hull() -> void:
	var st := HothGeometry.begin()
	# Helles imperiales Grau mit klarem Hell-Dunkel zwischen Oberseite, Flanken und Kiel.
	var top_light := Color(0.72, 0.76, 0.82)
	var top_mid := Color(0.63, 0.67, 0.74)
	var top_dark := Color(0.53, 0.58, 0.66)
	var side_col := Color(0.42, 0.47, 0.56)
	var belt_col := Color(0.34, 0.39, 0.48)
	var bottom_col := Color(0.27, 0.32, 0.42)
	var bottom_dark := Color(0.20, 0.25, 0.34)

	var sections: Array[float] = [-130.0, -106.0, -82.0, -58.0, -34.0, -10.0, 14.0, 38.0, 62.0, 86.0, 108.0, 130.0]
	# Oberseite: zwei Facettenstreifen je Abschnitt (Mittelgrat + Flanken)
	for i in sections.size() - 1:
		var xa: float = sections[i]
		var xb: float = sections[i + 1]
		var wa := _half_width_at(xa)
		var wb := _half_width_at(xb)
		var ra := _ridge_at(xa)
		var rb := _ridge_at(xb)
		var col := top_light.lerp(top_mid, float(i) / float(sections.size() - 1))
		if i % 2 == 1:
			col = col.lerp(top_dark, 0.40)
		# Linke und rechte Dachfläche (leicht gewölbt durch Mittelgrat)
		HothGeometry.add_quad(st,
			Vector3(xa, 0.0, -wa), Vector3(xb, 0.0, -wb),
			Vector3(xb, rb, 0.0), Vector3(xa, ra, 0.0),
			col, Vector3(-0.1, 1.0, -0.15))
		HothGeometry.add_quad(st,
			Vector3(xa, ra, 0.0), Vector3(xb, rb, 0.0),
			Vector3(xb, 0.0, wb), Vector3(xa, 0.0, wa),
			col.lerp(top_light, 0.22), Vector3(-0.1, 1.0, 0.15))
		# Seitengürtel (Rim -> unterer Gürtel)
		for side in [-1.0, 1.0]:
			var za: float = float(side) * wa
			var zb: float = float(side) * wb
			var la: float = float(side) * wa * 1.07
			var lb: float = float(side) * wb * 1.07
			HothGeometry.add_quad(st,
				Vector3(xa, 0.0, za), Vector3(xa, -BELT_DEPTH, la),
				Vector3(xb, -BELT_DEPTH, lb), Vector3(xb, 0.0, zb),
				side_col, Vector3(0.0, 0.25, float(side)))
			# Unterer Rumpf (Gürtel -> Kiel)
			HothGeometry.add_quad(st,
				Vector3(xa, -BELT_DEPTH, la), Vector3(xa, _keel_at(xa), 0.0),
				Vector3(xb, _keel_at(xb), 0.0), Vector3(xb, -BELT_DEPTH, lb),
				bottom_col if i % 2 == 0 else bottom_dark, Vector3(0.0, -1.0, float(side) * 0.2))
	# Heckwand (obere Kante, Gürtelkanten und Kiel)
	var wback := _half_width_at(-130.0)
	var keel_back := _keel_at(-130.0)
	var top_l := Vector3(-130.0, 0.0, -wback)
	var top_r := Vector3(-130.0, 0.0, wback)
	var belt_l := Vector3(-130.0, -BELT_DEPTH, -wback * 1.07)
	var belt_r := Vector3(-130.0, -BELT_DEPTH, wback * 1.07)
	var keel := Vector3(-130.0, keel_back, 0.0)
	HothGeometry.add_tri(st, top_l, top_r, keel, belt_col, Vector3(-1.0, 0.0, 0.0))
	HothGeometry.add_tri(st, top_l, keel, belt_l, bottom_col, Vector3(-1.0, 0.0, 0.0))
	HothGeometry.add_tri(st, top_r, belt_r, keel, bottom_col, Vector3(-1.0, 0.0, 0.0))
	# Mittelgrat als erhabene Platte
	for i in sections.size() - 1:
		var xa2: float = sections[i]
		var xb2: float = sections[i + 1]
		if xa2 >= 86.0:
			continue
		var ra2 := _ridge_at(xa2)
		var rb2 := _ridge_at(xb2)
		var hw_a := 5.0 * (LENGTH * 0.5 - xa2) / LENGTH + 0.5
		var hw_b := 5.0 * (LENGTH * 0.5 - xb2) / LENGTH + 0.5
		HothGeometry.add_quad(st,
			Vector3(xa2, ra2, -hw_a), Vector3(xb2, rb2, -hw_b),
			Vector3(xb2, rb2, hw_b), Vector3(xa2, ra2, hw_a),
			top_dark, Vector3(-0.1, 1.0, 0.0))

	# --- Erhabene Facettenplatten auf der Oberseite (helle/dunkle Panzerung) -------
	var plate_specs: Array = [[-14.0, 14.0], [22.0, 48.0], [56.0, 76.0], [82.0, 96.0]]
	for side in [-1.0, 1.0]:
		var s: float = float(side)
		for i in plate_specs.size():
			var xa3: float = plate_specs[i][0]
			var xb3: float = plate_specs[i][1]
			var wa3 := _half_width_at(xa3)
			var wb3 := _half_width_at(xb3)
			var ra3 := _ridge_at(xa3)
			var rb3 := _ridge_at(xb3)
			var f0 := 0.14
			var f1 := 0.42
			var lift := 0.55
			var a0 := Vector3(xa3, ra3 * (1.0 - f0) + lift, s * wa3 * f0)
			var a1 := Vector3(xa3, ra3 * (1.0 - f1) + lift, s * wa3 * f1)
			var b0 := Vector3(xb3, rb3 * (1.0 - f0) + lift, s * wb3 * f0)
			var b1 := Vector3(xb3, rb3 * (1.0 - f1) + lift, s * wb3 * f1)
			var pc := top_light if i % 2 == 0 else top_mid
			HothGeometry.add_quad(st, a0, b0, b1, a1, pc, Vector3(0.0, 1.0, s * 0.35))
			var drop := Vector3(0.0, lift, 0.0)
			HothGeometry.add_quad(st, a1, b1, b1 - drop, a1 - drop, top_dark, Vector3(0.0, 0.15, s))
			HothGeometry.add_quad(st, a0, a1, a1 - drop, a0 - drop, top_dark, Vector3(-1.0, 0.15, s * 0.3))
			HothGeometry.add_quad(st, b0, b1, b1 - drop, b0 - drop, top_dark, Vector3(1.0, 0.15, s * 0.3))

	# --- Bugklinge auf dem Mittelgrat mit Sensorzapfen -----------------------------
	for i in 5:
		var xa4 := 82.0 + float(i) * 8.0
		var xb4 := xa4 + 8.0
		var ha := 2.9 - float(i) * 0.5
		var hb := maxf(ha - 0.5, 0.5)
		var za := 3.6 - float(i) * 0.62
		var zb := maxf(za - 0.62, 0.35)
		var ya := _ridge_at(xa4)
		var yb := _ridge_at(xb4)
		var blade_col := top_light if i % 2 == 0 else top_dark
		HothGeometry.add_quad(st, Vector3(xa4, ya, -za), Vector3(xb4, yb, -zb), Vector3(xb4, yb + hb, 0.0), Vector3(xa4, ya + ha, 0.0), blade_col, Vector3(0.5, 0.8, -1.0))
		HothGeometry.add_quad(st, Vector3(xa4, ya + ha, 0.0), Vector3(xb4, yb + hb, 0.0), Vector3(xb4, yb, zb), Vector3(xa4, ya, za), blade_col, Vector3(0.5, 0.8, 1.0))
	HothGeometry.add_cyl(st, Vector3(104.0, _ridge_at(104.0) + 3.4, 0.0), 0.0, 1.1, 5.0, 6, side_col)
	HothGeometry.add_cyl(st, Vector3(96.0, _ridge_at(96.0) + 1.9, 0.0), 0.6, 1.4, 2.4, 6, belt_col)

	# --- Facettierte Flanken-Pods (achteckige Panzerkörper) entlang des Gürtels -----
	var pod_axis := Basis(Vector3(0.0, 0.0, 1.0), -PI * 0.5)
	var pod_xs: Array[float] = [-104.0, -84.0, -64.0, -12.0, 28.0, 56.0, 80.0]
	for i in pod_xs.size():
		var px: float = pod_xs[i]
		var pw := _half_width_at(px)
		for side in [-1.0, 1.0]:
			var s2: float = float(side)
			var pz := s2 * (pw * 1.07 + 1.4)
			var pod_col := top_mid if i % 2 == 0 else side_col
			HothGeometry.add_cyl(st, Vector3(px, -4.2, pz), 2.1, 2.6, 20.0, 6, pod_col, pod_axis)
			HothGeometry.add_cyl(st, Vector3(px, -4.2, pz + s2 * 1.6), 1.0, 1.5, 6.0, 6, belt_col, pod_axis)

	# --- Kiel-Finnen unter dem Heck (facettierte Schneiden) ------------------------
	for i in 3:
		var xa5 := -126.0 + float(i) * 14.0
		var xb5 := xa5 + 14.0
		var ka := _keel_at(xa5) + 0.2
		var kb := _keel_at(xb5) + 0.2
		var depth := 6.0 - float(i) * 1.2
		var fin_z := 3.6 - float(i) * 0.5
		var fin_col := bottom_col if i % 2 == 0 else belt_col
		HothGeometry.add_quad(st, Vector3(xa5, ka, 0.0), Vector3(xb5, kb, 0.0), Vector3(xb5, kb - depth, fin_z), Vector3(xa5, ka - depth, fin_z), fin_col, Vector3(0.15, -0.6, 1.0))
		HothGeometry.add_quad(st, Vector3(xa5, ka - depth, -fin_z), Vector3(xb5, kb - depth, -fin_z), Vector3(xb5, kb, 0.0), Vector3(xa5, ka, 0.0), fin_col, Vector3(0.15, -0.6, -1.0))

	var mesh := HothGeometry.commit(st, _hull_material)
	var mi := MeshInstance3D.new()
	mi.name = "Hull"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_superstructure() -> void:
	var st := HothGeometry.begin()
	var c1 := Color(0.75, 0.78, 0.83)
	var c2 := Color(0.64, 0.68, 0.75)
	var c3 := Color(0.83, 0.86, 0.90)
	var c4 := Color(0.54, 0.58, 0.66)
	var dark := Color(0.17, 0.21, 0.28)
	# Gestufte Terrassen mit abgeschrägten Flanken (Facettenstumpf statt Quader).
	_add_frustum(st, -78.0, 2.2, 0.0, 80.0, 50.0, 66.0, 38.0, 8.4, c2, c1)
	_add_frustum(st, -80.0, 10.4, 0.0, 56.0, 33.0, 48.0, 28.0, 4.6, c1, c3)
	_add_frustum(st, -82.0, 14.8, 0.0, 44.0, 26.0, 38.0, 22.0, 4.4, c2, c1)
	_add_frustum(st, -84.0, 19.0, 0.0, 32.0, 19.0, 27.0, 16.0, 3.8, c4, c3)
	# Dunkle Zierleisten als Trennlinien zwischen den Terrassen.
	_add_frustum(st, -79.0, 10.2, 0.0, 61.5, 36.5, 61.9, 36.7, 0.55, dark, dark)
	_add_frustum(st, -83.0, 22.6, 0.0, 29.5, 17.5, 29.1, 17.3, 0.55, dark, dark)
	# Seitliche Terrassenflügel, Strebepfeiler und kleine Schildgeneratoren.
	for side in [-1.0, 1.0]:
		var s: float = float(side)
		_add_beveled_box(st, Vector3(-72.0, 5.6, s * 20.6), Vector3(26.0, 3.2, 4.4), c3)
		_add_beveled_box(st, Vector3(-50.0, 3.2, s * 17.6), Vector3(20.0, 2.4, 4.0), c1)
		for k in 3:
			var bx := -96.0 + float(k) * 13.0
			_add_beveled_box(st, Vector3(bx, 6.8, s * 20.8), Vector3(2.6, 9.0, 5.0), c2, Basis(Vector3(1.0, 0.0, 0.0), -s * 0.42))
		# Kleine Schildgeneratoren: Geodät-Facetten statt Breitengrad-Kugel.
		HothGeometry.add_icosphere(st, Vector3(-70.0, 11.9, s * 16.6), 2.2, c3, 1)
	# Brückenhals, auskragender Brückenturm und Dachplatte.
	_add_frustum(st, -90.5, 22.4, 0.0, 12.0, 9.0, 14.5, 10.5, 4.8, c2, c1)
	_add_frustum(st, -91.0, 27.0, 0.0, 16.0, 24.0, 20.0, 28.0, 4.4, c3, c3)
	_add_frustum(st, -91.0, 31.2, 0.0, 22.0, 30.0, 20.0, 29.0, 1.5, c1, c4)
	# Dunkles Fensterband der Brücke (vorn und an den Seiten).
	HothGeometry.add_box(st, Vector3(-81.9, 29.1, 0.0), Vector3(1.0, 2.1, 22.0), dark)
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(st, Vector3(-90.0, 29.0, float(side) * 13.0), Vector3(9.0, 1.7, 0.7), dark)
	# Hangarbucht an der Unterseite.
	HothGeometry.add_box(st, Vector3(-40.0, -14.5, 0.0), Vector3(70.0, 2.2, 7.0), dark)
	HothGeometry.add_box(st, Vector3(-20.0, -10.6, 0.0), Vector3(48.0, 1.6, 4.5), dark)
	# Kleiner Leitstand auf dem hinteren Aufbau mit facettiertem Sensorzapfen.
	_add_frustum(st, -66.0, 22.4, 0.0, 9.0, 9.0, 6.4, 6.4, 2.4, c2, c3)
	HothGeometry.add_cyl(st, Vector3(-66.0, 26.4, 0.0), 0.5, 1.2, 2.4, 6, c1)
	var mesh := HothGeometry.commit(st, _hull_material)
	var mi := MeshInstance3D.new()
	mi.name = "Superstructure"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	# Zwei Deflektorschild-Kuppeln auf der Brücke (grob facettiert mit Ringfuß und Zapfen).
	var dome_st := HothGeometry.begin()
	HothGeometry.add_sphere(dome_st, Vector3.ZERO, 3.3, Color.WHITE, 10, 5, Basis.IDENTITY, Vector3(1.0, 0.9, 1.0))
	HothGeometry.add_cyl(dome_st, Vector3(0.0, -2.2, 0.0), 3.7, 4.0, 1.2, 8, Color.WHITE)
	HothGeometry.add_cyl(dome_st, Vector3(0.0, 3.2, 0.0), 0.0, 0.62, 1.6, 6, Color.WHITE)
	var dome_mesh := HothGeometry.commit(dome_st)
	var dome_mat := SurfaceLibrary.create("hull_sd_lp", {
		"use_vertex_color": false, "base_color": Color(0.78, 0.81, 0.86), "grime": 0.10,
		"frost": 0.0, "facet_tint": 0.20, "facet_edge": 0.36,
	}, true)
	for side in [-1.0, 1.0]:
		var dome := MeshInstance3D.new()
		dome.name = "ShieldDome%s" % ("L" if side < 0.0 else "R")
		dome.mesh = dome_mesh
		dome.material_override = dome_mat
		dome.position = Vector3(-91.0, 34.7, float(side) * 6.8)
		dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dome)
	# Kommandoturm mit facettiertem Antennenmast und Querstäben.
	var tower_st := HothGeometry.begin()
	HothGeometry.add_cyl(tower_st, Vector3(-95.5, 34.4, 0.0), 1.3, 1.8, 3.4, 6, Color(0.72, 0.75, 0.80))
	HothGeometry.add_cyl(tower_st, Vector3(-95.5, 36.9, 0.0), 0.8, 1.0, 2.0, 6, Color(0.62, 0.66, 0.72))
	HothGeometry.add_cyl(tower_st, Vector3(-95.5, 39.7, 0.0), 0.14, 0.42, 3.8, 6, Color(0.52, 0.56, 0.63))
	HothGeometry.add_box(tower_st, Vector3(-95.5, 38.2, 0.0), Vector3(3.6, 0.22, 0.22), Color(0.52, 0.56, 0.63))
	HothGeometry.add_box(tower_st, Vector3(-95.5, 39.4, 0.0), Vector3(2.6, 0.20, 0.20), Color(0.52, 0.56, 0.63))
	var tower := MeshInstance3D.new()
	tower.name = "CommTower"
	tower.mesh = HothGeometry.commit(tower_st, _hull_material)
	tower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tower)


func _build_greebles() -> void:
	var st := HothGeometry.begin()
	var light := Color(0.75, 0.78, 0.83)
	var mid := Color(0.63, 0.67, 0.74)
	var dark := Color(0.42, 0.47, 0.56)
	var deep := Color(0.22, 0.26, 0.34)
	var axis_x := Basis(Vector3(0.0, 0.0, 1.0), -PI * 0.5)

	# --- Turbolaser-Türme auf den Schultern: Achteck-Sockel, Kopf, Zwillingrohre -----
	var turret_xs: Array[float] = [-104.0, -86.0, -72.0, -56.0, -36.0, -10.0, 14.0, 40.0, 64.0, 84.0]
	for i in turret_xs.size():
		var x: float = turret_xs[i]
		var w := _half_width_at(x)
		var ridge := _ridge_at(x)
		for side in [-1.0, 1.0]:
			var s: float = float(side)
			var zf := 0.64 if i % 2 == 0 else 0.76
			var z := s * w * zf
			var ty := ridge * (1.0 - zf) + 0.1
			var big := 1.0 if x < 20.0 else 0.82
			HothGeometry.add_cyl(st, Vector3(x, ty + 0.8 * big, z), 1.8 * big, 2.4 * big, 1.6 * big, 8, mid if i % 2 == 0 else light)
			HothGeometry.add_cyl(st, Vector3(x, ty + 1.85 * big, z), 1.25 * big, 1.55 * big, 0.6 * big, 8, deep)
			# Turmkopf als zweistufiger Facettenstumpf (verjüngt sich nach oben) statt Quader.
			_add_frustum(st, x, ty + 1.85 * big, z, 3.5 * big, 3.8 * big, 2.6 * big, 2.9 * big, 1.15 * big, mid if i % 2 == 0 else light, light if i % 2 == 0 else mid)
			_add_frustum(st, x - 0.35 * big, ty + 2.95 * big, z, 2.4 * big, 2.6 * big, 1.5 * big, 1.9 * big, 0.65 * big, light if i % 2 == 0 else mid, light)
			for b in [-1.0, 1.0]:
				HothGeometry.add_cyl(st, Vector3(x + 2.5 * big, ty + 2.65 * big, z + float(b) * 0.85 * big), 0.2 * big, 0.3 * big, 3.4 * big, 6, dark, axis_x)

	# --- Längsgräben, Belüftungsschlitze und Bugplatten ------------------------------
	for side in [-1.0, 1.0]:
		var s2: float = float(side)
		HothGeometry.add_box(st, Vector3(-8.0, 0.6, s2 * 9.0), Vector3(84.0, 0.9, 2.0), dark)
		HothGeometry.add_box(st, Vector3(6.0, 0.5, s2 * 22.0), Vector3(52.0, 0.7, 1.6), mid)
		for k in 6:
			var vx := 46.0 + float(k) * 6.0
			var vw := _half_width_at(vx)
			HothGeometry.add_box_basis(st, Vector3(vx, _ridge_at(vx) * 0.66 + 0.35, s2 * vw * 0.30), Vector3(2.6, 0.5, 5.4), deep, Basis(Vector3(1.0, 0.0, 0.0), s2 * 0.20))
	# Erhabene Bugplatten entlang des Mittelgrats.
	for i in 3:
		var bx2 := 18.0 + float(i) * 18.0
		HothGeometry.add_box_basis(st, Vector3(bx2, _ridge_at(bx2) * 0.84 + 0.75, 0.0), Vector3(12.0, 0.8, 4.4), deep, Basis(Vector3(0.0, 0.0, 1.0), 0.0))

	# --- Unterwasserschiff: Längsträger, Reaktorpods, Querstreben --------------------
	HothGeometry.add_box(st, Vector3(-30.0, -13.0, 0.0), Vector3(120.0, 2.4, 5.5), deep)
	for i in 5:
		var vx2 := -102.0 + float(i) * 16.0
		var ky := _keel_at(vx2)
		HothGeometry.add_cyl(st, Vector3(vx2, ky - 1.6, 0.0), 3.2, 3.9, 10.0, 8, mid if i % 2 == 0 else dark, axis_x)
		HothGeometry.add_cyl(st, Vector3(vx2, ky - 1.6, 0.0), 4.6, 4.6, 1.4, 8, deep, axis_x)
	for i in 3:
		var rx := -66.0 + float(i) * 22.0
		HothGeometry.add_box(st, Vector3(rx, _keel_at(rx) + 2.2, 0.0), Vector3(3.0, 5.0, 12.0), mid if i % 2 == 0 else dark)
	# Dunkle Hangaröffnungen an den Flanken (mit Rahmen).
	for side in [-1.0, 1.0]:
		var s3: float = float(side)
		HothGeometry.add_box(st, Vector3(-34.0, -4.6, s3 * _half_width_at(-34.0) * 1.085), Vector3(16.0, 2.8, 0.8), Color(0.10, 0.13, 0.19))
		HothGeometry.add_box(st, Vector3(6.0, -4.4, s3 * _half_width_at(6.0) * 1.085), Vector3(11.0, 2.2, 0.8), Color(0.10, 0.13, 0.19))
		for k in 3:
			HothGeometry.add_box(st, Vector3(-40.0 + float(k) * 6.0, -2.9, s3 * _half_width_at(-34.0) * 1.075), Vector3(0.7, 0.7, 1.0), light)
	# --- Ventrale Turbolaser-Türme (im Menü von unten sichtbar) und Kiel-Beleuchtung ----
	for def in [[-58.0, -13.0], [-58.0, 13.0], [-14.0, -20.0], [-14.0, 20.0], [22.0, -13.0], [22.0, 13.0], [52.0, -9.0], [52.0, 9.0]]:
		var ux: float = float(def[0])
		var uz: float = float(def[1])
		var uy := _under_y(ux, uz)
		_add_beveled_box(st, Vector3(ux, uy - 0.35, uz), Vector3(3.6, 1.8, 3.6), mid if uz > 0.0 else dark)
		_add_frustum(st, ux, uy - 2.35, uz, 3.0, 3.0, 2.1, 2.1, 1.1, deep, mid)
		HothGeometry.add_cyl(st, Vector3(ux, uy - 2.95, uz), 1.1, 1.04, 0.5, 8, light, axis_x)
		for b in [-1.0, 1.0]:
			HothGeometry.add_cyl(st, Vector3(ux, uy - 3.75, uz + float(b) * 0.6), 0.18, 0.28, 2.2, 6, dark)
	var mesh := HothGeometry.commit(st, _hull_material)
	var mi := MeshInstance3D.new()
	mi.name = "Greebles"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_windows() -> void:
	var st := HothGeometry.begin()
	for side in [-1.0, 1.0]:
		var s: float = float(side)
		# Fensterbänder im Seitengürtel
		var x := -122.0
		while x < 76.0:
			var w := _half_width_at(x) * 1.045
			var len := 4.6 if int(x) % 3 != 0 else 2.4
			var w2 := _half_width_at(x + len) * 1.045
			var za: float = s * w
			var zb: float = s * w2
			HothGeometry.add_quad(st,
				Vector3(x, -4.6, za + s * 0.35), Vector3(x + len, -4.6, zb + s * 0.35),
				Vector3(x + len, -5.5, zb + s * 0.35), Vector3(x, -5.5, za + s * 0.35),
				Color.WHITE, Vector3(0.0, 0.1, s))
			x += 6.8
		# Lichter an der Oberkante
		for k in 8:
			var lx := -118.0 + float(k) * 24.0
			var lw := _half_width_at(lx) * 1.01
			HothGeometry.add_box(st, Vector3(lx, -0.6, s * lw), Vector3(2.8, 0.7, 0.5), Color.WHITE)
		# Fensterreihen an den Terrassen (folgen der Schräge).
		for k in 7:
			HothGeometry.add_box(st, Vector3(-108.0 + float(k) * 9.0, 8.0, s * 21.1), Vector3(2.4, 0.7, 0.35), Color.WHITE)
		for k in 5:
			HothGeometry.add_box(st, Vector3(-100.0 + float(k) * 8.0, 12.3, s * 15.75), Vector3(2.0, 0.6, 0.35), Color.WHITE)
		for k in 4:
			HothGeometry.add_box(st, Vector3(-98.0 + float(k) * 7.0, 17.0, s * 12.25), Vector3(1.8, 0.55, 0.35), Color.WHITE)
		# Brückenturm: seitliche Fensterleisten
		HothGeometry.add_box(st, Vector3(-90.0, 29.0, s * 13.55), Vector3(7.0, 0.8, 0.24), Color.WHITE)
	# Brückenfenster (vorn, hinter dem dunklen Fensterband)
	HothGeometry.add_quad(st,
		Vector3(-81.32, 28.3, -8.8), Vector3(-81.32, 28.3, 8.8),
		Vector3(-81.32, 29.9, 8.8), Vector3(-81.32, 29.9, -8.8),
		Color.WHITE, Vector3(1.0, 0.0, 0.0))
	# Einzelne Lichter auf den Aufbauten
	for p in [Vector3(-78.0, 10.8, 17.8), Vector3(-64.0, 15.2, -13.0), Vector3(-98.0, 23.1, 8.0), Vector3(-30.0, 3.4, 13.5), Vector3(8.0, 1.8, -8.5), Vector3(-66.0, 25.0, 3.4)]:
		HothGeometry.add_box(st, p, Vector3(2.2, 0.9, 0.9), Color.WHITE)
	# Hangarbucht-Leuchtstreifen an der Unterseite (im Menü von unten sichtbar).
	HothGeometry.add_box(st, Vector3(-40.0, -15.72, 0.0), Vector3(62.0, 0.18, 1.6), Color.WHITE)
	HothGeometry.add_box(st, Vector3(-42.0, -15.72, -2.6), Vector3(46.0, 0.18, 0.5), Color.WHITE)
	HothGeometry.add_box(st, Vector3(-42.0, -15.72, 2.6), Vector3(46.0, 0.18, 0.5), Color.WHITE)
	# Lichterkette entlang der Kielkante bis zum Bug.
	for k in 8:
		var kx := -4.0 + float(k) * 9.0
		HothGeometry.add_box(st, Vector3(kx, _keel_at(kx) - 0.28, 0.0), Vector3(2.6, 0.5, 0.9), Color.WHITE)
	var mesh := HothGeometry.commit(st, _window_material)
	var mi := MeshInstance3D.new()
	mi.name = "Windows"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_nav_lights() -> void:
	# Rote Positionsleuchten an Brückenecken, Mastspitze, Kuppeln und Bug.
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.30, 0.22)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.24, 0.16)
	mat.emission_energy_multiplier = 2.4
	mat.disable_fog = true
	var st := HothGeometry.begin()
	for p in [Vector3(-81.2, 32.9, 13.6), Vector3(-81.2, 32.9, -13.6), Vector3(-95.5, 41.9, 0.0), Vector3(-66.0, 27.9, 0.0), Vector3(121.0, 1.0, 0.0), Vector3(-91.0, 38.9, 6.8), Vector3(-91.0, 38.9, -6.8)]:
		HothGeometry.add_box(st, p, Vector3(1.35, 1.35, 1.35), Color.WHITE)
	var mesh := HothGeometry.commit(st, mat)
	var mi := MeshInstance3D.new()
	mi.name = "NavLights"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_engines() -> void:
	var engine_root := Node3D.new()
	engine_root.name = "Engines"
	add_child(engine_root)
	var glow_mesh := HothGeometry.build_icosphere_mesh(1.0, 2)
	var sizes: Array[float] = [7.6, 9.0, 7.6]
	var offsets: Array[float] = [-19.5, 0.0, 19.5]
	for i in 3:
		# Heller Kern
		var glow := MeshInstance3D.new()
		glow.name = "EngineGlow%d" % i
		glow.mesh = glow_mesh
		glow.material_override = _engine_material
		glow.position = Vector3(-135.0, -2.0, offsets[i])
		glow.scale = Vector3(0.6, float(sizes[i]) * 0.44, float(sizes[i]))
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		engine_root.add_child(glow)
		# Weicher Leuchthof
		var halo := MeshInstance3D.new()
		halo.name = "EngineHalo%d" % i
		halo.mesh = glow_mesh
		halo.material_override = _engine_halo_material
		halo.position = Vector3(-136.2, -2.0, offsets[i])
		halo.scale = Vector3(1.1, float(sizes[i]) * 1.05, float(sizes[i]) * 1.45)
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		engine_root.add_child(halo)
		# Lange, weiche Triebwerksfahne (wird von der Menü-Animation mitgepulst)
		var plume := MeshInstance3D.new()
		plume.name = "EnginePlume%d" % i
		plume.mesh = glow_mesh
		plume.material_override = _engine_plume_material
		plume.position = Vector3(-149.0, -2.0, offsets[i])
		plume.scale = Vector3(6.4, float(sizes[i]) * 0.34, float(sizes[i]) * 0.50)
		plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		engine_root.add_child(plume)
	# Facettierte Düsenkränze, Heckplatte und Stabilisatorflossen (statt reiner Quader).
	var st := HothGeometry.begin()
	var ring_dark := Color(0.22, 0.27, 0.36)
	var ring_deep := Color(0.11, 0.13, 0.19)
	var housing := Color(0.34, 0.39, 0.48)
	var axis_x := Basis(Vector3(0.0, 0.0, 1.0), -PI * 0.5)
	for i in 3:
		var sz: float = sizes[i]
		var zz: float = offsets[i]
		HothGeometry.add_cyl(st, Vector3(-130.6, -2.0, zz), sz * 0.86, sz * 0.95, 7.2, 10, housing, axis_x)
		HothGeometry.add_cyl(st, Vector3(-133.2, -2.0, zz), sz * 0.74, sz * 0.82, 2.4, 10, ring_dark, axis_x)
		HothGeometry.add_cyl(st, Vector3(-134.3, -2.0, zz), sz * 0.62, sz * 0.70, 0.9, 10, ring_deep, axis_x)
	# Heckplatte und seitliche Stabilisatorflossen (abgeschrägt statt reiner Quader).
	_add_beveled_box(st, Vector3(-126.6, -2.0, 0.0), Vector3(6.4, 19.0, 72.0), ring_dark)
	_add_beveled_box(st, Vector3(-123.2, 7.6, 0.0), Vector3(10.0, 3.0, 56.0), housing)
	_add_beveled_box(st, Vector3(-123.2, -11.6, 0.0), Vector3(10.0, 3.0, 56.0), housing)
	for side in [-1.0, 1.0]:
		var s: float = float(side)
		_add_beveled_box(st, Vector3(-121.0, 12.6, s * 34.0), Vector3(14.0, 8.0, 1.8), housing)
		_add_beveled_box(st, Vector3(-122.5, 18.2, s * 34.0), Vector3(9.0, 4.0, 1.2), ring_dark, Basis.IDENTITY, 0.26)
	var mesh := HothGeometry.commit(st, _hull_material)
	var mi := MeshInstance3D.new()
	mi.name = "EngineBlock"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
