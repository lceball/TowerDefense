class_name StarDestroyer
extends Node3D
const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
## Imperialer Sternenzerstörer als imposante 3D-Silhouette am Himmel über Hoth und im
## Hauptmenü: keilförmiger Rumpf mit hellem Panzerplatten-Raster, gestufter Brücke mit
## Kuppeln und Kommandoturm, Aufbauten, Fensterbändern, Positionsleuchten und drei
## Triebwerken mit Leuchthof. Lokale Achsen: Nase +X, Breite entlang Z, Oben +Y.

const LENGTH := 260.0
const HALF_WIDTH := 74.0
const RIDGE_HEIGHT := 7.0
const BELT_DEPTH := 9.0
const KEEL_DEPTH := 24.0

var _hull_material: ShaderMaterial
var _window_material: StandardMaterial3D
var _engine_material: StandardMaterial3D
var _engine_halo_material: StandardMaterial3D


func _ready() -> void:
	_build()


func _half_width_at(x: float) -> float:
	return HALF_WIDTH * clampf((LENGTH * 0.5 - x) / LENGTH, 0.0, 1.0)


func _ridge_at(x: float) -> float:
	return RIDGE_HEIGHT * clampf((LENGTH * 0.5 - x) / LENGTH, 0.0, 1.0)


func _keel_at(x: float) -> float:
	return -KEEL_DEPTH * clampf((LENGTH * 0.5 - x) / LENGTH, 0.0, 1.0)


func _build() -> void:
	# Rumpf mit Plattenraster, Fugen, Nieten und feiner Abnutzung; ohne Dunst,
	# damit die Silhouette über Hoth und im Weltraum klar bleibt.
	_hull_material = SurfaceLibrary.create("hull_sd", {}, true)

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

	_build_hull()
	_build_superstructure()
	_build_greebles()
	_build_windows()
	_build_nav_lights()
	_build_engines()


func _build_hull() -> void:
	var st := HothGeometry.begin()
	# Helles imperiales Grau mit klarem Hell-Dunkel zwischen Oberseite, Flanken und Kiel.
	var top_light := Color(0.64, 0.68, 0.74)
	var top_mid := Color(0.56, 0.60, 0.68)
	var top_dark := Color(0.48, 0.53, 0.61)
	var side_col := Color(0.36, 0.41, 0.50)
	var belt_col := Color(0.30, 0.35, 0.44)
	var bottom_col := Color(0.23, 0.28, 0.37)
	var bottom_dark := Color(0.17, 0.21, 0.29)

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

	var mesh := HothGeometry.commit(st, _hull_material)
	var mi := MeshInstance3D.new()
	mi.name = "Hull"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_superstructure() -> void:
	var st := HothGeometry.begin()
	var c1 := Color(0.68, 0.71, 0.77)
	var c2 := Color(0.58, 0.62, 0.69)
	var c3 := Color(0.74, 0.77, 0.82)
	var dark := Color(0.17, 0.21, 0.28)
	# Gestufte Aufbauten hinter der Mitte (breite Terrassen, nach oben schmaler).
	HothGeometry.add_box(st, Vector3(-78.0, 7.4, 0.0), Vector3(66.0, 7.4, 38.0), c2)
	HothGeometry.add_box(st, Vector3(-80.0, 11.6, 0.0), Vector3(54.0, 4.8, 31.0), c1)
	HothGeometry.add_box(st, Vector3(-82.0, 15.4, 0.0), Vector3(42.0, 4.4, 25.0), c2)
	HothGeometry.add_box(st, Vector3(-84.0, 18.6, 0.0), Vector3(31.0, 4.0, 19.0), c3)
	# Seitliche Terrassenflügel und Längsrippen.
	for side in [-1.0, 1.0]:
		var s: float = float(side)
		HothGeometry.add_box(st, Vector3(-72.0, 6.2, s * 21.0), Vector3(28.0, 2.6, 5.0), c3)
		HothGeometry.add_box(st, Vector3(-58.0, 4.6, s * 19.0), Vector3(18.0, 2.0, 4.0), c1)
		HothGeometry.add_box(st, Vector3(-90.0, 12.0, s * 15.5), Vector3(22.0, 4.2, 4.0), c1)
	# Brückenhals und Brückenturm.
	HothGeometry.add_box(st, Vector3(-90.0, 21.6, 0.0), Vector3(14.0, 6.6, 10.0), c2)
	HothGeometry.add_box(st, Vector3(-91.0, 26.8, 0.0), Vector3(18.0, 5.0, 26.0), c3)
	HothGeometry.add_box(st, Vector3(-91.0, 30.2, 0.0), Vector3(21.0, 1.5, 29.0), c1)
	HothGeometry.add_box(st, Vector3(-91.0, 22.6, 12.5), Vector3(10.0, 2.0, 2.4), c1)
	HothGeometry.add_box(st, Vector3(-91.0, 22.6, -12.5), Vector3(10.0, 2.0, 2.4), c1)
	# Kommandobrücke (dunkles Fensterband vorn und an den Seiten).
	HothGeometry.add_box(st, Vector3(-81.4, 27.2, 0.0), Vector3(1.2, 1.9, 19.0), dark)
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(st, Vector3(-91.0, 27.2, float(side) * 13.2), Vector3(8.0, 1.6, 0.9), dark)
	# Hangarbucht an der Unterseite.
	HothGeometry.add_box(st, Vector3(-40.0, -14.5, 0.0), Vector3(70.0, 2.2, 7.0), dark)
	HothGeometry.add_box(st, Vector3(-20.0, -10.6, 0.0), Vector3(48.0, 1.6, 4.5), dark)
	# Kleiner Leitstand auf dem hinteren Aufbau.
	HothGeometry.add_box(st, Vector3(-66.0, 10.4, 0.0), Vector3(8.0, 2.6, 8.0), c2)
	HothGeometry.add_box(st, Vector3(-66.0, 12.2, 0.0), Vector3(5.0, 1.2, 5.0), c3)
	var mesh := HothGeometry.commit(st, _hull_material)
	var mi := MeshInstance3D.new()
	mi.name = "Superstructure"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	# Zwei Deflektorschild-Kuppeln auf der Brücke
	var dome_mesh := SphereMesh.new()
	dome_mesh.radius = 3.3
	dome_mesh.height = 5.8
	dome_mesh.radial_segments = 20
	dome_mesh.rings = 10
	var dome_mat := SurfaceLibrary.create("hull_sd", {
		"use_vertex_color": false, "base_color": Color(0.70, 0.74, 0.80), "panel_scale": 0.30,
		"panel_seed": 4.0, "wear": 0.14, "grime": 0.12, "frost": 0.04, "bump_height": 0.12,
		"detail_scale": 0.5,
	}, true)
	for side in [-1.0, 1.0]:
		var dome := MeshInstance3D.new()
		dome.name = "ShieldDome%s" % ("L" if side < 0.0 else "R")
		dome.mesh = dome_mesh
		dome.material_override = dome_mat
		dome.position = Vector3(-91.0, 33.2, float(side) * 6.8)
		dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dome)
	# Kommandoturm mit Antennenmast.
	var tower_st := HothGeometry.begin()
	HothGeometry.add_box(tower_st, Vector3(-93.5, 34.4, 0.0), Vector3(2.4, 4.2, 2.4), Color(0.72, 0.75, 0.80))
	HothGeometry.add_box(tower_st, Vector3(-93.5, 37.0, 0.0), Vector3(1.1, 2.8, 1.1), Color(0.62, 0.66, 0.72))
	HothGeometry.add_box(tower_st, Vector3(-93.5, 39.4, 0.0), Vector3(0.45, 3.2, 0.45), Color(0.52, 0.56, 0.63))
	var tower := MeshInstance3D.new()
	tower.name = "CommTower"
	tower.mesh = HothGeometry.commit(tower_st, _hull_material)
	tower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tower)


func _build_greebles() -> void:
	var st := HothGeometry.begin()
	var light := Color(0.68, 0.71, 0.77)
	var mid := Color(0.56, 0.60, 0.68)
	var dark := Color(0.38, 0.43, 0.52)
	var xs: Array[float] = [-118.0, -104.0, -90.0, -76.0, -62.0, -50.0, -30.0, -8.0, 16.0, 40.0, 64.0, 86.0, 102.0]
	for i in xs.size():
		var x: float = xs[i]
		var w := _half_width_at(x)
		var ridge := _ridge_at(x)
		if x < -48.0:
			# Seitliche Aufbauten neben den Türmen
			for side in [-1.0, 1.0]:
				var z := float(side) * w * 0.55
				var h := 2.6 + float(i % 3) * 1.2
				HothGeometry.add_box(st, Vector3(x, ridge * 0.5 + h * 0.5 - 0.2, z), Vector3(11.0, h, 7.0), light if i % 2 == 0 else mid)
			continue
		for side in [-1.0, 1.0]:
			var z2 := float(side) * w * 0.50
			var h2 := 1.7 + float((i + int(side)) % 3) * 1.0
			HothGeometry.add_box(st, Vector3(x, ridge * 0.55 + h2 * 0.5 - 0.15, z2), Vector3(9.0, h2, 5.0), light if i % 2 == 0 else dark)
			# Kleinere Aufbauten weiter innen und außen für dichteren Detailgrad.
			var z3 := float(side) * w * 0.26
			var h3 := 1.1 + float((i + 1) % 2) * 0.9
			HothGeometry.add_box(st, Vector3(x + 7.0, ridge * 0.7 + h3 * 0.5 - 0.1, z3), Vector3(6.0, h3, 4.0), mid if i % 2 == 0 else light)
			HothGeometry.add_box(st, Vector3(x - 6.0, ridge * 0.4 + 0.7, float(side) * w * 0.70), Vector3(8.0, 1.4, 4.0), dark)
	# Längs verlaufende Gräben / Paneele.
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(st, Vector3(-22.0, 1.15, float(side) * 10.5), Vector3(156.0, 0.9, 2.2), dark)
		HothGeometry.add_box(st, Vector3(-26.0, 1.05, float(side) * 20.0), Vector3(112.0, 0.7, 1.6), mid)
		HothGeometry.add_box(st, Vector3(-30.0, 0.9, float(side) * 30.0), Vector3(88.0, 0.6, 1.4), dark)
	# Erhabene Bugplatten entlang des Mittelgrats.
	for i in 4:
		var bx := 22.0 + float(i) * 20.0
		HothGeometry.add_box(st, Vector3(bx, _ridge_at(bx) + 0.25, 0.0), Vector3(13.0, 0.7, 2.6), dark)
	# Untere Kiel-Aufbauten.
	HothGeometry.add_box(st, Vector3(-30.0, -13.0, 0.0), Vector3(120.0, 2.4, 5.5), dark)
	HothGeometry.add_box(st, Vector3(-62.0, -18.0, 0.0), Vector3(64.0, 3.2, 10.0), mid)
	for i in 6:
		var x2 := -104.0 + float(i) * 15.0
		HothGeometry.add_box(st, Vector3(x2, -12.0 - (x2 + 130.0) * 0.045, 0.0), Vector3(7.0, 2.2, 8.0), light if i % 2 == 0 else dark)
	# Dunkle Hangaröffnungen an der Seite.
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(st, Vector3(-34.0, -4.4, float(side) * _half_width_at(-34.0) * 1.04), Vector3(16.0, 2.6, 0.8), Color(0.12, 0.15, 0.21))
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
		while x < 76.0:
			var w := _half_width_at(x) * 1.045
			var len := 4.6 if int(x) % 3 != 0 else 2.4
			var w2 := _half_width_at(x + len) * 1.045
			var za: float = float(side) * w
			var zb: float = float(side) * w2
			HothGeometry.add_quad(st,
				Vector3(x, -4.6, za + float(side) * 0.35), Vector3(x + len, -4.6, zb + float(side) * 0.35),
				Vector3(x + len, -5.5, zb + float(side) * 0.35), Vector3(x, -5.5, za + float(side) * 0.35),
				Color.WHITE, Vector3(0.0, 0.1, float(side)))
			x += 6.8
		# Lichter an der Oberkante
		for k in 8:
			var lx := -118.0 + float(k) * 24.0
			var lw := _half_width_at(lx) * 1.01
			HothGeometry.add_box(st, Vector3(lx, -0.6, float(side) * lw), Vector3(2.8, 0.7, 0.5), Color.WHITE)
		# Fensterreihen an den Terrassen und Brückentürmen
		for k in 7:
			HothGeometry.add_box(st, Vector3(-102.0 + float(k) * 9.0, 8.2, float(side) * 19.35), Vector3(2.4, 0.7, 0.35), Color.WHITE)
		for k in 5:
			HothGeometry.add_box(st, Vector3(-96.0 + float(k) * 8.0, 12.3, float(side) * 15.85), Vector3(2.0, 0.6, 0.35), Color.WHITE)
		for k in 4:
			HothGeometry.add_box(st, Vector3(-99.0, 26.4 + float(k % 2) * 1.2, float(side) * 12.9), Vector3(1.6, 0.5, 0.3), Color.WHITE)
	# Brückenfenster
	HothGeometry.add_quad(st,
		Vector3(-80.7, 26.3, -9.0), Vector3(-80.7, 26.3, 9.0),
		Vector3(-80.7, 28.1, 9.0), Vector3(-80.7, 28.1, -9.0),
		Color.WHITE, Vector3(1.0, 0.0, 0.0))
	# Einzelne Lichter auf den Aufbauten
	for p in [Vector3(-78.0, 9.4, 17.8), Vector3(-64.0, 5.2, -16.0), Vector3(-98.0, 21.0, 14.0), Vector3(-30.0, 3.4, 13.5), Vector3(8.0, 1.8, -8.5), Vector3(-66.0, 9.2, 4.2)]:
		HothGeometry.add_box(st, p, Vector3(2.2, 0.9, 0.9), Color.WHITE)
	var mesh := HothGeometry.commit(st, _window_material)
	var mi := MeshInstance3D.new()
	mi.name = "Windows"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_nav_lights() -> void:
	# Rote Positionsleuchten an Brückenecken und Mastspitze.
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.30, 0.22)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.24, 0.16)
	mat.emission_energy_multiplier = 2.4
	mat.disable_fog = true
	var st := HothGeometry.begin()
	for p in [Vector3(-81.9, 31.0, 14.7), Vector3(-81.9, 31.0, -14.7), Vector3(-93.5, 41.2, 0.0), Vector3(-64.8, 13.0, 0.0), Vector3(122.0, 0.4, 0.0)]:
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
	var glow_mesh := SphereMesh.new()
	glow_mesh.radius = 1.0
	glow_mesh.height = 2.0
	glow_mesh.radial_segments = 20
	glow_mesh.rings = 10
	var sizes: Array[float] = [7.6, 9.0, 7.6]
	var offsets: Array[float] = [-19.5, 0.0, 19.5]
	for i in 3:
		# Heller Kern
		var glow := MeshInstance3D.new()
		glow.name = "EngineGlow%d" % i
		glow.mesh = glow_mesh
		glow.material_override = _engine_material
		glow.position = Vector3(-133.5, -2.0, offsets[i])
		glow.scale = Vector3(0.6, float(sizes[i]) * 0.44, float(sizes[i]))
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		engine_root.add_child(glow)
		# Weicher Leuchthof
		var halo := MeshInstance3D.new()
		halo.name = "EngineHalo%d" % i
		halo.mesh = glow_mesh
		halo.material_override = _engine_halo_material
		halo.position = Vector3(-134.6, -2.0, offsets[i])
		halo.scale = Vector3(1.1, float(sizes[i]) * 1.05, float(sizes[i]) * 1.45)
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		engine_root.add_child(halo)
	# Dunkle Düsenkränze um die Triebwerke
	var st := HothGeometry.begin()
	for i in 3:
		HothGeometry.add_box(st, Vector3(-130.5, -2.0, offsets[i]), Vector3(5.0, sizes[i] + 4.2, sizes[i] + 4.2), Color(0.20, 0.25, 0.34))
		HothGeometry.add_box(st, Vector3(-133.0, -2.0, offsets[i]), Vector3(1.6, sizes[i] + 2.0, sizes[i] + 2.0), Color(0.10, 0.12, 0.17))
	HothGeometry.add_box(st, Vector3(-127.0, -2.0, 0.0), Vector3(8.0, 14.0, 66.0), Color(0.24, 0.29, 0.38))
	var mesh := HothGeometry.commit(st, _hull_material)
	var mi := MeshInstance3D.new()
	mi.name = "EngineBlock"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
