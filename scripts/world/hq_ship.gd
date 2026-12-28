class_name HQShip
extends Node3D
## Prozedurales Low-Poly-Modell des republikanischen Venator-Sternenzerstörers
## „RSS Venator“ (Venator-Klasse, Kommandoschiff). Wird im Hauptmenü und auf der
## Kommandobrücke als Außenansicht vor dem Panoramafenster verwendet.
## Getter-Namen bleiben zur Kompatibilität mit Tests/Bridge erhalten:
## Triebwerke (4), Begleitdrohnen (2), Navigationslichter, Triebwerks-Glow.
## Keine Physics-Körper; gemeinsame Materialien mit prozeduralen Oberflächentexturen
## (SurfaceTextureLibrary, triplanar).

const SHIP_NAME := "Venator"
const SHIP_CLASS := "Venator-Klasse · Kommandoschiff der Republik"
const DRONE_COUNT := 2

const COL_HULL := Color(0.60, 0.64, 0.70)
const COL_HULL_LIGHT := Color(0.74, 0.77, 0.82)
const COL_HULL_MID := Color(0.43, 0.47, 0.54)
const COL_HULL_DARK := Color(0.25, 0.29, 0.35)
const COL_INK := Color(0.09, 0.11, 0.14)
const COL_RED := Color(0.66, 0.17, 0.14)
const COL_GLOW_BLUE := Color(0.42, 0.74, 1.0)
const COL_GLOW_CORE := Color(0.82, 0.95, 1.0)

var _mats: Dictionary = {}
var _engine_nodes: Array[MeshInstance3D] = []
var _drone_nodes: Array[Node3D] = []
var _nav_materials: Array[StandardMaterial3D] = []
var _steam: Array[GPUParticles3D] = []
var _mesh_root: Node3D
var _time: float = 0.0
var _triangles: int = 0
var _highlight: bool = false
var _reduce_motion: bool = false
var _built: bool = false


func _ready() -> void:
	_ensure_built()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_build_materials()
	_build_geometry()
	_build_engines()
	_build_nav_lights()
	_build_drones()
	_apply_animation()


func _mat(key: String, color: Color, metallic: float = 0.28, roughness: float = 0.62, emission: Color = Color.BLACK, energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	_mats[key] = m
	return m


func _emissive(key: String, color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.disable_receive_shadows = true
	_mats[key] = m
	return m


func _build_materials() -> void:
	# Texturen sind helligkeitsmoduliert; die Hüllenfarben sind entsprechend angehoben.
	var hull := _mat("hull", Color(0.70, 0.74, 0.80), 0.32, 0.58)
	SurfaceTextureLibrary.apply_triplanar(hull, "ship_hull", 0.10)
	var hull_light := _mat("hull_light", Color(0.86, 0.89, 0.93), 0.28, 0.56)
	SurfaceTextureLibrary.apply_triplanar(hull_light, "ship_light", 0.14)
	var hull_mid := _mat("hull_mid", Color(0.54, 0.58, 0.66), 0.34, 0.60)
	SurfaceTextureLibrary.apply_triplanar(hull_mid, "ship_hull", 0.09)
	var hull_dark := _mat("hull_dark", Color(0.33, 0.37, 0.44), 0.40, 0.58)
	SurfaceTextureLibrary.apply_triplanar(hull_dark, "frame", 0.16)
	var ink := _mat("ink", Color(0.14, 0.17, 0.21), 0.30, 0.52)
	SurfaceTextureLibrary.apply_triplanar(ink, "frame", 0.20)
	_mat("red", COL_RED, 0.18, 0.64)
	_emissive("engine", Color(0.36, 0.66, 1.0) * 1.7)
	_emissive("engine_core", Color(0.80, 0.94, 1.0) * 1.9)
	_emissive("window", Color(1.0, 0.86, 0.58) * 1.25)
	_emissive("hangar", Color(0.48, 0.76, 1.0) * 1.1)


func _box(st: SurfaceTool, center: Vector3, size: Vector3, color: Color, basis: Basis = Basis.IDENTITY, bevel: float = -1.0) -> void:
	HothGeometry.add_chamfer_box_basis(st, center, size, color, basis, bevel)


func _cyl(st: SurfaceTool, center: Vector3, r_top: float, r_bot: float, height: float, sides: int, color: Color, basis: Basis = Basis.IDENTITY) -> void:
	HothGeometry.add_cyl(st, center, r_top, r_bot, height, sides, color, basis, true, true)


func _emit(key: String, node_name: String, st: SurfaceTool, shadows: bool = true) -> MeshInstance3D:
	var mesh := HothGeometry.commit(st, _mats[key])
	if mesh == null:
		return null
	_triangles += mesh.get_faces().size() / 3
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh_root.add_child(mi)
	return mi


func _build_geometry() -> void:
	_mesh_root = Node3D.new()
	_mesh_root.name = "VenatorHull"
	add_child(_mesh_root)
	var hull := HothGeometry.begin()
	var light := HothGeometry.begin()
	var mid := HothGeometry.begin()
	var dark := HothGeometry.begin()
	var ink := HothGeometry.begin()
	var red := HothGeometry.begin()
	var win := HothGeometry.begin()
	# Länge entlang -Z (Bug bei z=-20, Heck bei z=+20), Breite entlang X.
	# Bug: zwei weit auslaufende Klingen mit offenem Flugdeck in der Mitte.
	_box(hull, Vector3(-4.4, 0.0, -7.0), Vector3(4.6, 1.5, 26.0), Color.WHITE, Basis(Vector3.UP, deg_to_rad(4.0)), 0.5)
	_box(hull, Vector3(4.4, 0.0, -7.0), Vector3(4.6, 1.5, 26.0), Color.WHITE, Basis(Vector3.UP, deg_to_rad(-4.0)), 0.5)
	_box(mid, Vector3(0.0, 0.0, -4.0), Vector3(5.0, 0.8, 27.0), Color.WHITE, Basis.IDENTITY, 0.3)
	# Bugspitzen verjüngt.
	_box(light, Vector3(-4.9, 0.05, -19.5), Vector3(2.2, 1.0, 5.5), Color.WHITE, Basis(Vector3.UP, deg_to_rad(7.0)), 0.35)
	_box(light, Vector3(4.9, 0.05, -19.5), Vector3(2.2, 1.0, 5.5), Color.WHITE, Basis(Vector3.UP, deg_to_rad(-7.0)), 0.35)
	# Mittelrumpf und Heckblock.
	_box(hull, Vector3(0.0, 0.55, 3.0), Vector3(13.0, 2.0, 28.0), Color.WHITE, Basis.IDENTITY, 0.6)
	_box(mid, Vector3(0.0, 1.35, 5.5), Vector3(11.6, 1.3, 20.5), Color.WHITE, Basis.IDENTITY, 0.5)
	_box(light, Vector3(0.0, 1.9, -1.5), Vector3(7.6, 0.65, 21.0), Color.WHITE, Basis.IDENTITY, 0.35)
	# Seitliche Rumpfschultern.
	for sx: float in [-1.0, 1.0]:
		_box(mid, Vector3(7.4 * sx, 0.7, 9.5), Vector3(3.4, 1.7, 17.0), Color.WHITE, Basis(Vector3.UP, deg_to_rad(-6.0 * sx)), 0.4)
		_box(hull, Vector3(9.6 * sx, 0.35, 11.0), Vector3(1.9, 1.1, 12.5), Color.WHITE, Basis(Vector3.UP, deg_to_rad(-8.0 * sx)), 0.3)
		# Republikanische Kennungsstreifen auf den Flügeln.
		_box(red, Vector3(7.5 * sx, 1.62, -3.2), Vector3(2.8, 0.16, 2.0), Color.WHITE, Basis.IDENTITY, 0.04)
		_box(red, Vector3(8.9 * sx, 1.05, 6.2), Vector3(2.2, 0.14, 3.1), Color.WHITE, Basis.IDENTITY, 0.04)
	# Offenes Flugdeck (dunkle Bahn mit Randbeleuchtung) auf dem Rücken.
	_box(ink, Vector3(0.0, 2.28, -2.5), Vector3(4.6, 0.16, 22.0), Color.WHITE, Basis.IDENTITY, 0.05)
	for i in 7:
		_box(win, Vector3(-2.15, 2.38, -11.5 + float(i) * 3.0), Vector3(0.16, 0.08, 1.1), Color.WHITE, Basis.IDENTITY, 0.0)
		_box(win, Vector3(2.15, 2.38, -11.5 + float(i) * 3.0), Vector3(0.16, 0.08, 1.1), Color.WHITE, Basis.IDENTITY, 0.0)
	# Kommandoturm am Heck: zwei Seitentürme mit Brückenbrücke.
	for sx: float in [-1.0, 1.0]:
		_box(hull, Vector3(2.9 * sx, 3.3, 13.0), Vector3(2.6, 2.8, 4.6), Color.WHITE, Basis.IDENTITY, 0.35)
		_box(light, Vector3(2.9 * sx, 4.9, 12.7), Vector3(2.0, 0.9, 3.2), Color.WHITE, Basis.IDENTITY, 0.25)
		_box(ink, Vector3(2.9 * sx, 4.35, 10.85), Vector3(1.6, 0.22, 0.16), Color.WHITE, Basis.IDENTITY, 0.0)
		_box(win, Vector3(2.9 * sx, 5.25, 11.4), Vector3(1.5, 0.26, 0.12), Color.WHITE, Basis.IDENTITY, 0.0)
		_cyl(dark, Vector3(4.9 * sx, 5.6, 14.0), 0.14, 0.2, 2.4, 6, Color.WHITE)
	_box(hull, Vector3(0.0, 4.45, 12.9), Vector3(7.4, 1.15, 3.4), Color.WHITE, Basis.IDENTITY, 0.3)
	_box(light, Vector3(0.0, 5.1, 12.9), Vector3(6.4, 0.42, 2.6), Color.WHITE, Basis.IDENTITY, 0.2)
	_box(win, Vector3(0.0, 4.72, 11.12), Vector3(5.4, 0.26, 0.12), Color.WHITE, Basis.IDENTITY, 0.0)
	# Technische Aufbauten, Hangartor und Rumpflinien.
	for i in 5:
		_box(dark, Vector3(-3.6 + float(i) * 1.8, 2.75, 7.2 + float(i % 2) * 0.7), Vector3(1.1, 0.6, 2.2), Color.WHITE, Basis.IDENTITY, 0.14)
	_box(ink, Vector3(0.0, 1.25, 17.0), Vector3(8.2, 1.5, 0.7), Color.WHITE, Basis.IDENTITY, 0.12)
	_box(dark, Vector3(0.0, 0.95, -12.0), Vector3(2.6, 0.5, 5.0), Color.WHITE, Basis.IDENTITY, 0.2)
	_box(win, Vector3(0.0, 1.22, -11.0), Vector3(1.8, 0.12, 0.8), Color.WHITE, Basis.IDENTITY, 0.0)
	for i in 4:
		_box(dark, Vector3(-5.0 + float(i) * 3.3, -0.55, 4.0), Vector3(1.8, 0.5, 8.0), Color.WHITE, Basis.IDENTITY, 0.2)
	# Heckabschluss mit Triebwerksdüsen-Aufnahme.
	_box(ink, Vector3(0.0, 0.65, 19.3), Vector3(11.4, 1.9, 0.9), Color.WHITE, Basis.IDENTITY, 0.25)
	# --- Zusätzliche Außenhaut-Details: Paneele, Luken, Türme, Rippen, Antennen, Lichter. ---
	for sx: float in [-1.0, 1.0]:
		# Rumpfseiten: Längsträger, Luken, Belüftungen, Fensterbänder.
		_box(ink, Vector3(6.52 * sx, 0.42, 3.0), Vector3(0.08, 0.24, 24.0), Color.WHITE, Basis.IDENTITY, 0.02)
		_box(dark, Vector3(6.53 * sx, 1.12, 3.0), Vector3(0.10, 0.10, 25.0), Color.WHITE, Basis.IDENTITY, 0.02)
		for i in 9:
			var gz := -8.5 + float(i) * 2.7
			_box(mid, Vector3(6.53 * sx, 0.82, gz), Vector3(0.07, 0.30, 1.1), Color.WHITE, Basis.IDENTITY, 0.02)
			_box(dark, Vector3(6.55 * sx, 0.82, gz + 0.95), Vector3(0.06, 0.20, 0.55), Color.WHITE, Basis.IDENTITY, 0.015)
			if i % 2 == 0:
				_box(win, Vector3(6.56 * sx, 1.30, gz + 0.2), Vector3(0.04, 0.045, 0.34), Color.WHITE, Basis.IDENTITY, 0.0)
		# Schwere Turbolaser-Türme auf den Flügelschultern.
		for i in 3:
			var tz := 4.5 + float(i) * 4.2
			var tx := 8.1 * sx
			_cyl(dark, Vector3(tx, 1.72, tz), 0.55, 0.72, 0.55, 8, Color.WHITE)
			_box(mid, Vector3(tx, 2.12, tz), Vector3(1.05, 0.5, 1.5), Color.WHITE, Basis.IDENTITY, 0.14)
			for b in 2:
				_cyl(ink, Vector3(tx + (0.22 + float(b) * 0.05) * sx, 2.1, tz - 1.05), 0.07, 0.09, 1.35, 5, Color.WHITE, Basis(Vector3.RIGHT, deg_to_rad(90.0)))
			_box(red, Vector3(tx, 2.40, tz + 0.25), Vector3(0.5, 0.04, 0.5), Color.WHITE, Basis.IDENTITY, 0.0)
		# Flügel-Hinterkante: Querruder-Rippen und Positionslicht.
		for i in 8:
			_box(mid, Vector3(9.65 * sx, 0.93, 6.2 + float(i) * 1.35), Vector3(1.35, 0.07, 0.42), Color.WHITE, Basis.IDENTITY, 0.03)
		_box(win, Vector3(10.52 * sx, 0.80, 17.3), Vector3(0.1, 0.12, 0.42), Color.WHITE, Basis.IDENTITY, 0.0)
		# Bugklingen: Längsrillen, Wartungsstreifen, Sensorleisten.
		for i in 5:
			var bz := -16.8 + float(i) * 2.3
			_box(mid, Vector3((4.55 - 1.4) * sx, 0.78, bz), Vector3(0.10, 0.05, 1.8), Color.WHITE, Basis(Vector3.UP, deg_to_rad(4.0 * sx)), 0.02)
			_box(ink, Vector3((4.55 + 1.3) * sx, -0.78, bz - 0.6), Vector3(0.12, 0.06, 1.6), Color.WHITE, Basis(Vector3.UP, deg_to_rad(4.0 * sx)), 0.02)
		# Kommandoturm: Fensterbänder, Seitenlüftung, Antennenmast mit Radarspiegel.
		_box(ink, Vector3(2.9 * sx, 3.3, 10.66), Vector3(2.2, 0.14, 0.08), Color.WHITE, Basis.IDENTITY, 0.02)
		_box(win, Vector3(2.9 * sx, 4.0, 10.68), Vector3(1.5, 0.12, 0.06), Color.WHITE, Basis.IDENTITY, 0.0)
		_box(dark, Vector3(4.22 * sx, 4.15, 13.0), Vector3(0.14, 1.1, 1.9), Color.WHITE, Basis.IDENTITY, 0.04)
		_cyl(dark, Vector3(4.9 * sx, 6.95, 14.0), 0.05, 0.08, 0.5, 6, Color.WHITE)
		_cyl(light, Vector3(4.9 * sx, 7.15, 13.86), 0.30, 0.30, 0.10, 8, Color.WHITE, Basis(Vector3.RIGHT, deg_to_rad(90.0)))
	# Flugdeck: Leitlinien, Quermarkierungen, Aufzüge, Containerreihen.
	for i in 5:
		_box(win, Vector3(0.95, 2.372, -11.5 + float(i) * 2.8), Vector3(0.06, 0.03, 1.4), Color.WHITE, Basis.IDENTITY, 0.0)
		_box(ink, Vector3(0.0, 2.37, -10.4 + float(i) * 4.4), Vector3(3.4, 0.03, 0.16), Color.WHITE, Basis.IDENTITY, 0.0)
	for i in 4:
		_box(dark, Vector3(-3.1 + float(i) * 2.05, 2.18, 4.6), Vector3(1.2, 0.28, 3.4), Color.WHITE, Basis.IDENTITY, 0.1)
		_box(mid, Vector3(-3.1 + float(i) * 2.05, 2.2, -13.9), Vector3(1.1, 0.26, 1.4), Color.WHITE, Basis.IDENTITY, 0.08)
	# Hangartor-Rahmen, Beleuchtung, Hecklüftungen, Heckkanzel.
	_box(ink, Vector3(0.0, 1.25, 17.04), Vector3(6.8, 0.12, 0.1), Color.WHITE, Basis.IDENTITY, 0.02)
	for i in 5:
		_box(win, Vector3(-3.0 + float(i) * 1.5, 1.95, 17.02), Vector3(0.8, 0.1, 0.1), Color.WHITE, Basis.IDENTITY, 0.0)
	for i in 6:
		_box(mid, Vector3(-4.5 + float(i) * 1.8, 2.1, 15.9), Vector3(0.6, 0.22, 0.42), Color.WHITE, Basis.IDENTITY, 0.06)
	_box(dark, Vector3(0.0, 0.62, -14.6), Vector3(3.0, 0.55, 1.6), Color.WHITE, Basis.IDENTITY, 0.2)
	_cyl(dark, Vector3(0.0, 5.72, 12.9), 0.06, 0.09, 1.2, 6, Color.WHITE)
	_box(win, Vector3(0.0, 6.36, 12.9), Vector3(0.16, 0.12, 0.16), Color.WHITE, Basis.IDENTITY, 0.0)
	_emit("hull", "VenatorHullPlates", hull)
	_emit("hull_light", "VenatorHullHighlight", light)
	_emit("hull_mid", "VenatorHullMid", mid)
	_emit("hull_dark", "VenatorHullDark", dark)
	_emit("ink", "VenatorHullInk", ink)
	_emit("red", "VenatorRepublicMarkings", red)
	_emit("window", "VenatorWindowLights", win, false)


func _build_engines() -> void:
	var st := HothGeometry.begin()
	var core := HothGeometry.begin()
	# Vier große Ionentriebwerke am Heck (z = +20).
	for i in 4:
		var x := -6.0 + float(i) * 4.0
		var z := 20.6
		_cyl(st, Vector3(x, 0.35, z - 0.5), 1.45 if i % 2 == 0 else 1.25, 1.7 if i % 2 == 0 else 1.5, 2.2, 10, Color.WHITE)
		_cyl(core, Vector3(x, 0.35, z + 0.62), 1.08 if i % 2 == 0 else 0.92, 1.08 if i % 2 == 0 else 0.92, 0.18, 10, Color.WHITE)
	_emit("hull_dark", "VenatorEngineHousings", st)
	var engine_mi := _emit("engine", "VenatorEngineGlow", core, false)
	if engine_mi != null:
		for i in 4:
			# Getter erwartet 4 Glow-Knoten mit gemeinsam genutztem Mesh.
			var g := MeshInstance3D.new()
			g.name = "EngineGlow%d" % (i + 1)
			g.mesh = engine_mi.mesh
			g.material_override = _mats["engine"]
			g.position = Vector3(0.0, 0.0, float(i) * 0.0001)
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_mesh_root.add_child(g)
			_engine_nodes.append(g)
		engine_mi.visible = false


func _build_nav_lights() -> void:
	_nav_materials.clear()
	var defs := [
		[Vector3(-11.2, 1.1, 8.0), Color(1.0, 0.24, 0.20)],
		[Vector3(11.2, 1.1, 8.0), Color(0.25, 1.0, 0.45)],
		[Vector3(0.0, 6.0, 13.0), Color(1.0, 0.96, 0.86)],
	]
	for entry in defs:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = entry[1]
		_nav_materials.append(m)
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.22
		sm.height = 0.44
		sm.radial_segments = 8
		sm.rings = 4
		mi.mesh = sm
		mi.material_override = m
		mi.position = entry[0]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mesh_root.add_child(mi)


func _build_drones() -> void:
	# Zwei Begleitdrohnen/Wartungsskiffs, die dezent um das Schiff patrouillieren.
	for i in DRONE_COUNT:
		var pivot := Node3D.new()
		pivot.name = "EscortDrone%d" % (i + 1)
		_mesh_root.add_child(pivot)
		var st := HothGeometry.begin()
		_box(st, Vector3.ZERO, Vector3(1.5, 0.34, 1.0), Color.WHITE, Basis.IDENTITY, 0.08)
		_box(st, Vector3(0.0, 0.0, -0.72), Vector3(0.42, 0.28, 0.62), Color.WHITE, Basis.IDENTITY, 0.06)
		_box(st, Vector3(-0.95, 0.0, 0.18), Vector3(0.8, 0.14, 0.52), Color.WHITE, Basis.IDENTITY, 0.05)
		_box(st, Vector3(0.95, 0.0, 0.18), Vector3(0.8, 0.14, 0.52), Color.WHITE, Basis.IDENTITY, 0.05)
		var mesh := HothGeometry.commit(st, _mats["hull_mid"])
		if mesh != null:
			_triangles += mesh.get_faces().size() / 3
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pivot.add_child(mi)
		_drone_nodes.append(pivot)


func add_steam_emitter(local_pos: Vector3, amount: int = 8) -> GPUParticles3D:
	_ensure_built()
	var p := GPUParticles3D.new()
	p.name = "Venting%d" % (_steam.size() + 1)
	p.position = local_pos
	p.amount = maxi(amount, 4)
	p.lifetime = 1.6
	p.emitting = true
	p.visibility_aabb = AABB(Vector3(-6, -4, -6), Vector3(12, 8, 12))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.25, 0.9)
	pm.spread = 14.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3(0.0, 0.0, 0.0)
	pm.scale_min = 0.25
	pm.scale_max = 0.6
	p.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.8, 0.8)
	var qmat := StandardMaterial3D.new()
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qmat.albedo_color = Color(0.55, 0.72, 0.95, 0.12)
	qm.material = qmat
	p.draw_pass_1 = qm
	add_child(p)
	_steam.append(p)
	return p


func set_reduce_motion(enabled: bool) -> void:
	_reduce_motion = enabled


func set_highlight(enabled: bool) -> void:
	_highlight = enabled


func set_steam_enabled(enabled: bool) -> void:
	for p in _steam:
		if is_instance_valid(p):
			p.emitting = enabled and not _reduce_motion


func advance(delta: float) -> void:
	_time += delta
	_apply_animation()


func _apply_animation() -> void:
	var t := 0.0 if _reduce_motion else _time
	for i in _drone_nodes.size():
		var d := _drone_nodes[i]
		var a := t * 0.22 + float(i) * PI
		d.position = Vector3(cos(a) * 15.5, 3.6 + 1.4 * sin(t * 0.5 + float(i) * 1.7), 6.0 + sin(a) * 9.0)
		d.rotation.y = -a + PI * 0.5
	for m in _nav_materials.size():
		var nav := _nav_materials[m]
		var pulse := 0.55 + 0.45 * sin(t * 2.6 + float(m) * 2.1)
		nav.albedo_color.a = pulse
		nav.emission_enabled = true
		nav.emission = nav.albedo_color
		nav.emission_energy_multiplier = 0.8 + 1.4 * pulse
	for g in _engine_nodes:
		if g != null:
			var sc := 0.94 + 0.08 * sin(t * 3.1) + (0.06 if _highlight else 0.0)
			g.scale = Vector3(sc, sc, 1.0)


func get_ship_name() -> String:
	return SHIP_NAME


func get_ship_class() -> String:
	return SHIP_CLASS


func get_engine_count() -> int:
	_ensure_built()
	return _engine_nodes.size()


func get_drone_count() -> int:
	return DRONE_COUNT


func get_triangle_count() -> int:
	_ensure_built()
	return _triangles


func get_engine_glow_nodes() -> Array[MeshInstance3D]:
	_ensure_built()
	return _engine_nodes


func get_drone_nodes() -> Array[Node3D]:
	_ensure_built()
	return _drone_nodes


func get_nav_materials() -> Array[StandardMaterial3D]:
	_ensure_built()
	return _nav_materials
