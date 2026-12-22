class_name StarDestroyer
extends Node3D
## Imperialer Sternenzerstörer als imposante 3D-Silhouette am Himmel über Hoth.
## Keilförmiger Rumpf mit Brückenturm, Kuppeln, Aufbauten, Fensterbändern und Triebwerken.
## Lokale Achsen: Nase +X, Breite entlang Z, Oben +Y.

const LENGTH := 260.0
const HALF_WIDTH := 74.0
const RIDGE_HEIGHT := 7.0
const BELT_DEPTH := 9.0
const KEEL_DEPTH := 24.0

var _hull_material: StandardMaterial3D
var _window_material: StandardMaterial3D
var _engine_material: StandardMaterial3D


func _ready() -> void:
	_build()


func _half_width_at(x: float) -> float:
	return HALF_WIDTH * clampf((LENGTH * 0.5 - x) / LENGTH, 0.0, 1.0)


func _ridge_at(x: float) -> float:
	return RIDGE_HEIGHT * clampf((LENGTH * 0.5 - x) / LENGTH, 0.0, 1.0)


func _keel_at(x: float) -> float:
	return -KEEL_DEPTH * clampf((LENGTH * 0.5 - x) / LENGTH, 0.0, 1.0)


func _build() -> void:
	_hull_material = StandardMaterial3D.new()
	_hull_material.vertex_color_use_as_albedo = true
	_hull_material.roughness = 0.86
	_hull_material.metallic = 0.08
	_hull_material.metallic_specular = 0.3
	_hull_material.disable_fog = true

	_window_material = StandardMaterial3D.new()
	_window_material.albedo_color = Color(1.0, 0.86, 0.66)
	_window_material.emission_enabled = true
	_window_material.emission = Color(1.0, 0.80, 0.55)
	_window_material.emission_energy_multiplier = 1.1
	_window_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_window_material.disable_fog = true

	_engine_material = StandardMaterial3D.new()
	_engine_material.albedo_color = Color(0.78, 0.90, 1.0)
	_engine_material.emission_enabled = true
	_engine_material.emission = Color(0.72, 0.87, 1.0)
	_engine_material.emission_energy_multiplier = 3.2
	_engine_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_engine_material.disable_fog = true

	_build_hull()
	_build_superstructure()
	_build_greebles()
	_build_windows()
	_build_engines()


func _build_hull() -> void:
	var st := HothGeometry.begin()
	var top_light := Color(0.34, 0.44, 0.60)
	var top_mid := Color(0.28, 0.38, 0.53)
	var top_dark := Color(0.23, 0.32, 0.46)
	var side_col := Color(0.20, 0.29, 0.43)
	var belt_col := Color(0.16, 0.24, 0.37)
	var bottom_col := Color(0.13, 0.20, 0.32)
	var bottom_dark := Color(0.10, 0.16, 0.27)

	var sections: Array[float] = [-130.0, -88.0, -44.0, 0.0, 44.0, 88.0, 130.0]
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
			col = col.lerp(top_dark, 0.35)
		# Linke und rechte Dachfläche (leicht gewölbt durch Mittelgrat)
		HothGeometry.add_quad(st,
			Vector3(xa, 0.0, -wa), Vector3(xb, 0.0, -wb),
			Vector3(xb, rb, 0.0), Vector3(xa, ra, 0.0),
			col, Vector3(-0.1, 1.0, -0.15))
		HothGeometry.add_quad(st,
			Vector3(xa, ra, 0.0), Vector3(xb, rb, 0.0),
			Vector3(xb, 0.0, wb), Vector3(xa, 0.0, wa),
			col.lerp(top_light, 0.2), Vector3(-0.1, 1.0, 0.15))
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
		if xa2 >= 88.0:
			continue
		var ra2 := _ridge_at(xa2)
		var rb2 := _ridge_at(xb2)
		var hw_a := 5.0 * (LENGTH * 0.5 - xa2) / LENGTH + 0.5
		var hw_b := 5.0 * (LENGTH * 0.5 - xb2) / LENGTH + 0.5
		HothGeometry.add_quad(st,
			Vector3(xa2, ra2, -hw_a), Vector3(xb2, rb2, -hw_b),
			Vector3(xb2, rb2, hw_b), Vector3(xa2, ra2, hw_a),
			top_dark, Vector3(-0.1, 1.0, 0.0))

	var mesh := HothGeometry.commit(st, _hull_material)
	var mi := MeshInstance3D.new()
	mi.name = "Hull"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_superstructure() -> void:
	var st := HothGeometry.begin()
	var c1 := Color(0.36, 0.46, 0.62)
	var c2 := Color(0.29, 0.39, 0.54)
	var c3 := Color(0.40, 0.51, 0.67)
	var dark := Color(0.15, 0.22, 0.33)
	# Gestufte Aufbauten hinter der Mitte
	HothGeometry.add_box(st, Vector3(-80.0, 7.2, 0.0), Vector3(58.0, 7.0, 36.0), c2)
	HothGeometry.add_box(st, Vector3(-84.0, 12.2, 0.0), Vector3(40.0, 5.0, 25.0), c1)
	HothGeometry.add_box(st, Vector3(-88.0, 16.6, 0.0), Vector3(26.0, 4.6, 16.0), c3)
	HothGeometry.add_box(st, Vector3(-78.0, 7.8, 0.0), Vector3(20.0, 1.4, 40.0), c1)
	# Brückenturm
	HothGeometry.add_box(st, Vector3(-92.0, 21.8, 0.0), Vector3(12.0, 7.0, 9.0), c2)
	HothGeometry.add_box(st, Vector3(-92.0, 27.4, 0.0), Vector3(18.0, 5.2, 25.0), c3)
	HothGeometry.add_box(st, Vector3(-92.0, 30.6, 0.0), Vector3(21.0, 1.4, 28.0), c1)
	HothGeometry.add_box(st, Vector3(-92.0, 22.8, 13.0), Vector3(10.0, 2.0, 2.0), c1)
	HothGeometry.add_box(st, Vector3(-92.0, 22.8, -13.0), Vector3(10.0, 2.0, 2.0), c1)
	# Kommandobrücke (dunkles Fensterband)
	HothGeometry.add_box(st, Vector3(-81.6, 27.6, 0.0), Vector3(1.2, 1.7, 17.0), dark)
	# Hangarbucht an der Unterseite
	HothGeometry.add_box(st, Vector3(-40.0, -14.5, 0.0), Vector3(70.0, 2.2, 7.0), dark)
	HothGeometry.add_box(st, Vector3(-20.0, -10.6, 0.0), Vector3(48.0, 1.6, 4.5), dark)
	var mesh := HothGeometry.commit(st, _hull_material)
	var mi := MeshInstance3D.new()
	mi.name = "Superstructure"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	# Zwei Deflektorschild-Kuppeln auf der Brücke
	var dome_mesh := SphereMesh.new()
	dome_mesh.radius = 3.2
	dome_mesh.height = 5.6
	dome_mesh.radial_segments = 16
	dome_mesh.rings = 8
	var dome_mat := StandardMaterial3D.new()
	dome_mat.albedo_color = Color(0.56, 0.67, 0.81)
	dome_mat.roughness = 0.7
	dome_mat.disable_fog = true
	for side in [-1.0, 1.0]:
		var dome := MeshInstance3D.new()
		dome.name = "ShieldDome%s" % ("L" if side < 0.0 else "R")
		dome.mesh = dome_mesh
		dome.material_override = dome_mat
		dome.position = Vector3(-92.0, 33.4, float(side) * 6.5)
		dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dome)
	# Kleiner Kommandoturm
	var tower_st := HothGeometry.begin()
	HothGeometry.add_box(tower_st, Vector3(-94.0, 34.6, 0.0), Vector3(2.2, 4.0, 2.2), Color(0.42, 0.53, 0.68))
	var tower := MeshInstance3D.new()
	tower.name = "CommTower"
	tower.mesh = HothGeometry.commit(tower_st, _hull_material)
	tower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tower)


func _build_greebles() -> void:
	var st := HothGeometry.begin()
	var light := Color(0.36, 0.46, 0.62)
	var mid := Color(0.28, 0.38, 0.53)
	var dark := Color(0.19, 0.28, 0.42)
	var xs: Array[float] = [-112.0, -96.0, -78.0, -58.0, -38.0, -16.0, 6.0, 28.0, 50.0, 72.0]
	for i in xs.size():
		var x: float = xs[i]
		if x < -50.0 and x > -112.0:
			# Seitliche Aufbauten neben den Türmen
			for side in [-1.0, 1.0]:
				var w := _half_width_at(x)
				var z := float(side) * w * 0.52
				var h := 2.4 + float(i % 3) * 1.1
				HothGeometry.add_box(st, Vector3(x, _ridge_at(x) * 0.5 + h * 0.5 - 0.2, z), Vector3(11.0, h, 7.0), light if i % 2 == 0 else mid)
			continue
		for side in [-1.0, 1.0]:
			var w2 := _half_width_at(x)
			var z2 := float(side) * w2 * 0.48
			var h2 := 1.6 + float((i + int(side)) % 3) * 0.9
			HothGeometry.add_box(st, Vector3(x, _ridge_at(x) * 0.55 + h2 * 0.5 - 0.15, z2), Vector3(9.0, h2, 5.0), light if i % 2 == 0 else dark)
	# Längs verlaufende Gräben / Paneele
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(st, Vector3(-22.0, 1.15, float(side) * 10.5), Vector3(150.0, 0.9, 2.2), dark)
		HothGeometry.add_box(st, Vector3(-26.0, 1.05, float(side) * 20.0), Vector3(108.0, 0.7, 1.6), mid)
	# Untere Kiel-Aufbauten
	HothGeometry.add_box(st, Vector3(-30.0, -13.0, 0.0), Vector3(120.0, 2.4, 5.5), dark)
	HothGeometry.add_box(st, Vector3(-62.0, -18.0, 0.0), Vector3(64.0, 3.2, 10.0), mid)
	for i in 6:
		var x2 := -104.0 + float(i) * 15.0
		HothGeometry.add_box(st, Vector3(x2, -12.0 - (x2 + 130.0) * 0.045, 0.0), Vector3(7.0, 2.2, 8.0), light if i % 2 == 0 else dark)
	var mesh := HothGeometry.commit(st, _hull_material)
	var mi := MeshInstance3D.new()
	mi.name = "Greebles"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_windows() -> void:
	var st := HothGeometry.begin()
	for side in [-1.0, 1.0]:
		# Fensterbänder im Seitengürtel
		var x := -122.0
		while x < 72.0:
			var w := _half_width_at(x) * 1.045
			var len := 4.6 if int(x) % 3 != 0 else 2.4
			var w2 := _half_width_at(x + len) * 1.045
			var za: float = float(side) * w
			var zb: float = float(side) * w2
			HothGeometry.add_quad(st,
				Vector3(x, -4.6, za + float(side) * 0.35), Vector3(x + len, -4.6, zb + float(side) * 0.35),
				Vector3(x + len, -5.5, zb + float(side) * 0.35), Vector3(x, -5.5, za + float(side) * 0.35),
				Color.WHITE, Vector3(0.0, 0.1, float(side)))
			x += 7.2
		# Lichter an der Oberkante
		for k in 7:
			var lx := -118.0 + float(k) * 26.0
			var lw := _half_width_at(lx) * 1.01
			HothGeometry.add_box(st, Vector3(lx, -0.6, float(side) * lw), Vector3(2.6, 0.7, 0.5), Color.WHITE)
	# Brückenfenster
	HothGeometry.add_quad(st,
		Vector3(-81.2, 26.6, -8.0), Vector3(-81.2, 26.6, 8.0),
		Vector3(-81.2, 28.2, 8.0), Vector3(-81.2, 28.2, -8.0),
		Color.WHITE, Vector3(1.0, 0.0, 0.0))
	# Einzelne Lichter auf den Aufbauten
	for p in [Vector3(-78.0, 9.4, 17.8), Vector3(-64.0, 5.2, -16.0), Vector3(-98.0, 21.0, 14.0), Vector3(-30.0, 3.4, 13.5), Vector3(8.0, 1.8, -8.5)]:
		HothGeometry.add_box(st, p, Vector3(2.4, 1.0, 1.0), Color.WHITE)
	var mesh := HothGeometry.commit(st, _window_material)
	var mi := MeshInstance3D.new()
	mi.name = "Windows"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_engines() -> void:
	var engine_root := Node3D.new()
	engine_root.name = "Engines"
	add_child(engine_root)
	var glow_mesh := SphereMesh.new()
	glow_mesh.radius = 1.0
	glow_mesh.height = 2.0
	glow_mesh.radial_segments = 18
	glow_mesh.rings = 9
	var sizes: Array[float] = [7.2, 8.6, 7.2]
	var offsets: Array[float] = [-19.0, 0.0, 19.0]
	for i in 3:
		var glow := MeshInstance3D.new()
		glow.name = "EngineGlow%d" % i
		glow.mesh = glow_mesh
		glow.material_override = _engine_material
		glow.position = Vector3(-133.0, -2.0, offsets[i])
		glow.scale = Vector3(0.55, float(sizes[i]) * 0.42, float(sizes[i]))
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		engine_root.add_child(glow)
	# Dunkle Düsenkränze um die Triebwerke
	var st := HothGeometry.begin()
	for i in 3:
		HothGeometry.add_box(st, Vector3(-130.5, -2.0, offsets[i]), Vector3(5.0, sizes[i] + 4.0, sizes[i] + 4.0), Color(0.16, 0.23, 0.33))
	HothGeometry.add_box(st, Vector3(-127.0, -2.0, 0.0), Vector3(8.0, 14.0, 64.0), Color(0.20, 0.28, 0.40))
	var mesh := HothGeometry.commit(st, _hull_material)
	var mi := MeshInstance3D.new()
	mi.name = "EngineBlock"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
