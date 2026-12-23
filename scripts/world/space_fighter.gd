extends Node3D
const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
## Kleiner Raumjäger für den animierten Weltraum-Hauptbildschirm.
## "tie" = imperialer TIE-Jäger (Kugelkabine mit Fensterrahmen, zwei hexagonale
## Solarflügel mit Rahmen, Speichen und dunklen Paneelen, zwei blaue Triebwerke).
## "xwing" = Rebellen-X-Flügler (langer Rumpf, Cockpit, Astromech, vier X-förmige
## Flügel mit roten Streifen und Kanonen, vier rot-orange Triebwerke).
## Die Nase zeigt in -Z-Richtung (Godot-Standard für Basis.looking_at).

var kind: String = "tie"
var _built: bool = false
var _engine_mat: StandardMaterial3D = null
var _trail_mat: StandardMaterial3D = null
var _engine_base_energy: float = 3.0
var _engine_nodes: Array[MeshInstance3D] = []
var _engine_base_scales: Array[Vector3] = []
var _trail_nodes: Array[MeshInstance3D] = []
var _trail_base_alpha: float = 0.5


func _ready() -> void:
	if not _built:
		setup(kind)


func setup(fighter_kind: String) -> void:
	if _built:
		return
	kind = "xwing" if fighter_kind == "xwing" else "tie"
	if kind == "xwing":
		_build_xwing()
	else:
		_build_tie()
	_built = true


func _hull_material() -> ShaderMaterial:
	if kind == "xwing":
		return SurfaceLibrary.create("fighter", {
			"panel_seed": 0.6, "panel_strength": 0.40, "wear": 0.22, "grime": 0.20,
			"tint_variation": 0.07, "micro_amount": 0.55, "bump_height": 0.014,
		}, true)
	return SurfaceLibrary.create("fighter", {
		"panel_seed": 0.0, "panel_strength": 0.34, "wear": 0.16, "grime": 0.14,
		"tint_variation": 0.05, "micro_amount": 0.45, "frost": 0.0, "bump_height": 0.016,
	}, true)


func _make_engine_material(tint: Color, emission: Color, energy: float) -> StandardMaterial3D:
	_engine_base_energy = energy
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tint
	mat.emission_enabled = true
	mat.emission = emission
	mat.emission_energy_multiplier = energy
	mat.disable_fog = true
	_engine_mat = mat
	return mat


func _make_trail_material(tint: Color) -> StandardMaterial3D:
	_trail_base_alpha = tint.a
	_trail_mat = StandardMaterial3D.new()
	_trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trail_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail_mat.albedo_color = tint
	_trail_mat.disable_fog = true
	return _trail_mat


func _add_body_mesh(mesh: ArrayMesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Body"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _add_engine_glow(pos: Vector3, scale: Vector3) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 10
	sphere.rings = 6
	var mi := MeshInstance3D.new()
	mi.name = "EngineGlow%d" % _engine_nodes.size()
	mi.mesh = sphere
	mi.material_override = _engine_mat
	mi.position = pos
	mi.scale = scale
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_engine_nodes.append(mi)
	_engine_base_scales.append(scale)


func _add_trail(pos: Vector3, scale: Vector3) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 8
	sphere.rings = 4
	var mi := MeshInstance3D.new()
	mi.name = "Trail%d" % _trail_nodes.size()
	mi.mesh = sphere
	mi.material_override = _trail_mat
	mi.position = pos
	mi.scale = scale
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_trail_nodes.append(mi)


func _build_tie() -> void:
	var hull := _hull_material()
	var st := HothGeometry.begin()
	var shell := Color(0.46, 0.50, 0.58)
	var frame := Color(0.34, 0.38, 0.46)
	var frame_dark := Color(0.24, 0.28, 0.36)
	var panel := Color(0.08, 0.13, 0.27)
	var glass := Color(0.05, 0.08, 0.14)
	# Kugelkabine.
	HothGeometry.add_sphere(st, Vector3.ZERO, 0.95, shell, 18, 10)
	# Frontfenster: dunkles Achteck mit Rahmenring und Speichen.
	var z_axis := Basis(Vector3(1.0, 0.0, 0.0), PI * 0.5)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.0, -0.58), 0.72, 0.72, 0.16, 8, frame, z_axis)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.0, -0.56), 0.56, 0.56, 0.08, 8, glass, z_axis)
	for k in 4:
		var spoke_basis := Basis(Vector3(0.0, 0.0, 1.0), float(k) * PI / 4.0)
		HothGeometry.add_box_basis(st, Vector3(0.0, 0.0, -0.72), Vector3(1.2, 0.085, 0.07), frame, spoke_basis)
	# Dachluke und Rückwand-Detail.
	HothGeometry.add_cyl(st, Vector3(0.0, 0.93, 0.0), 0.32, 0.32, 0.10, 8, frame_dark)
	HothGeometry.add_box(st, Vector3(0.0, -0.88, 0.0), Vector3(0.55, 0.12, 0.55), frame_dark)
	# Halterungen und Flügelnaben.
	for sx in [-1.0, 1.0]:
		var s: float = float(sx)
		HothGeometry.add_box(st, Vector3(s * 1.06, 0.0, 0.0), Vector3(1.5, 0.44, 0.66), frame)
		HothGeometry.add_box(st, Vector3(s * 1.74, 0.0, 0.0), Vector3(0.5, 1.02, 1.02), frame_dark)
		HothGeometry.add_cyl(st, Vector3(s * 1.9, 0.0, 0.0), 0.36, 0.36, 0.7, 8, frame_dark, Basis(Vector3(0.0, 0.0, 1.0), PI * 0.5))
	# Zwei hexagonale Solarflügel: Rahmen, dunkle Paneele beidseitig, Speichen.
	var wing_basis := Basis(Vector3(0.0, 0.0, 1.0), PI * 0.5)
	for sx in [-1.0, 1.0]:
		var s2: float = float(sx)
		var wing_center := Vector3(s2 * 1.98, 0.0, 0.0)
		HothGeometry.add_cyl(st, wing_center, 2.68, 2.68, 0.18, 6, frame_dark, wing_basis)
		# Paneele und Speichen liegen bewusst mit Abstand vor dem Rahmen, damit nichts flackert.
		HothGeometry.add_cyl(st, wing_center + Vector3(-0.14 * s2, 0.0, 0.0), 2.36, 2.36, 0.06, 6, panel, wing_basis)
		HothGeometry.add_cyl(st, wing_center + Vector3(0.14 * s2, 0.0, 0.0), 2.36, 2.36, 0.06, 6, panel, wing_basis)
		for k in 3:
			var spoke := Basis(Vector3(1.0, 0.0, 0.0), float(k) * PI / 3.0)
			HothGeometry.add_box_basis(st, wing_center, Vector3(0.40, 5.05, 0.20), frame, spoke)
		HothGeometry.add_cyl(st, wing_center, 0.5, 0.5, 0.42, 8, frame, wing_basis)
	_add_body_mesh(HothGeometry.commit(st, hull))

	# Zwei Ionentriebwerke mit kurzen Leuchtspuren.
	_make_engine_material(Color(0.62, 0.84, 1.0), Color(0.50, 0.78, 1.0), 3.2)
	_add_engine_glow(Vector3(-0.26, 0.0, 1.02), Vector3(0.22, 0.22, 0.30))
	_add_engine_glow(Vector3(0.26, 0.0, 1.02), Vector3(0.22, 0.22, 0.30))
	_make_trail_material(Color(0.45, 0.72, 1.0, 0.50))
	_add_trail(Vector3(-0.26, 0.0, 2.9), Vector3(0.085, 0.085, 2.5))
	_add_trail(Vector3(0.26, 0.0, 2.9), Vector3(0.085, 0.085, 2.5))


func _build_xwing() -> void:
	var hull := _hull_material()
	var st := HothGeometry.begin()
	var white := Color(0.84, 0.86, 0.90)
	var dark := Color(0.26, 0.30, 0.38)
	var metal := Color(0.44, 0.48, 0.56)
	var red := Color(0.82, 0.21, 0.14)
	var glass := Color(0.07, 0.15, 0.28)
	# Rumpf mit Nase, Cockpit, Astromech und Heckblock.
	HothGeometry.add_box(st, Vector3(0.0, 0.0, 0.15), Vector3(0.62, 0.55, 3.3), white)
	HothGeometry.add_box(st, Vector3(0.0, -0.02, -1.95), Vector3(0.44, 0.38, 1.4), white)
	HothGeometry.add_box(st, Vector3(0.0, -0.02, -2.78), Vector3(0.26, 0.22, 0.5), dark)
	HothGeometry.add_box(st, Vector3(0.0, 0.10, -1.55), Vector3(0.66, 0.26, 0.36), red)
	HothGeometry.add_box(st, Vector3(0.0, -0.30, -1.20), Vector3(0.36, 0.10, 1.0), metal)
	# Cockpitkanzel mit Rahmen.
	HothGeometry.add_box(st, Vector3(0.0, 0.36, -0.55), Vector3(0.40, 0.28, 0.98), glass)
	for sx in [-1.0, 1.0]:
		HothGeometry.add_box(st, Vector3(float(sx) * 0.21, 0.38, -0.55), Vector3(0.05, 0.20, 1.02), white)
	HothGeometry.add_box(st, Vector3(0.0, 0.52, -0.55), Vector3(0.42, 0.05, 1.02), white)
	# Astromech-Kuppel und Heckblock.
	HothGeometry.add_box(st, Vector3(0.0, 0.33, 0.62), Vector3(0.36, 0.20, 0.56), white)
	HothGeometry.add_sphere(st, Vector3(0.0, 0.46, 0.62), 0.20, Color(0.30, 0.50, 0.82), 12, 6)
	HothGeometry.add_box(st, Vector3(0.0, 0.30, 1.40), Vector3(0.46, 0.30, 0.55), dark)
	# Vier Triebwerksgehäuse.
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var ex: float = float(sx) * 0.36
			var ey: float = float(sy) * 0.27
			HothGeometry.add_cyl(st, Vector3(ex, ey, 0.86), 0.22, 0.22, 0.80, 8, metal, Basis(Vector3(1.0, 0.0, 0.0), PI * 0.5))
			HothGeometry.add_cyl(st, Vector3(ex, ey, 0.48), 0.25, 0.25, 0.10, 8, dark, Basis(Vector3(1.0, 0.0, 0.0), PI * 0.5))
	# Vier X-förmig gestellte Flügel mit roten Streifen, Kanonen und Spitzen.
	var wing_color := Color(0.85, 0.87, 0.91)
	var wing_dark := Color(0.58, 0.62, 0.70)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var sxf: float = float(sx)
			var syf: float = float(sy)
			var wb := Basis(Vector3(0.0, 0.0, 1.0), sxf * syf * 0.36)
			var center := Vector3(0.0, syf * 0.18, 0.20) + wb * Vector3(sxf * 0.98, 0.0, 0.0)
			HothGeometry.add_box_basis(st, center, Vector3(2.0, 0.10, 1.62), wing_color, wb)
			HothGeometry.add_box_basis(st, center + wb * Vector3(sxf * 0.55, 0.065, 0.15), Vector3(0.32, 0.035, 1.15), red, wb)
			HothGeometry.add_box_basis(st, center + wb * Vector3(-sxf * 0.55, 0.0, 0.35), Vector3(0.28, 0.24, 0.95), wing_dark, wb)
			# Kanone am Flügelende und Flügelspitze.
			HothGeometry.add_box_basis(st, center + wb * Vector3(sxf * 0.98, 0.0, -0.62), Vector3(0.075, 0.075, 2.0), dark, wb)
			HothGeometry.add_box_basis(st, center + wb * Vector3(sxf * 0.98, 0.0, 0.42), Vector3(0.13, 0.13, 0.5), red, wb)
	_add_body_mesh(HothGeometry.commit(st, hull))

	_make_engine_material(Color(1.0, 0.64, 0.32), Color(1.0, 0.52, 0.26), 3.4)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var p := Vector3(float(sx) * 0.36, float(sy) * 0.27, 1.30)
			_add_engine_glow(p, Vector3(0.21, 0.21, 0.34))
	_make_trail_material(Color(1.0, 0.55, 0.28, 0.55))
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var tp := Vector3(float(sx) * 0.36, float(sy) * 0.27, 2.95)
			_add_trail(tp, Vector3(0.075, 0.075, 2.2))


## Flackern der Triebwerke und der Schweife (vom SpaceBackdrop je Frame gerufen).
func pulse_engines(time: float, phase: float) -> void:
	if _engine_mat != null:
		_engine_mat.emission_energy_multiplier = _engine_base_energy * (0.86 + 0.20 * sin(time * 7.0 + phase) + 0.08 * sin(time * 16.0 + phase * 1.7))
	for i in _engine_nodes.size():
		var node := _engine_nodes[i]
		var base := _engine_base_scales[i]
		var f := 0.82 + 0.28 * (0.5 + 0.5 * sin(time * 6.2 + phase + float(i) * 1.1))
		node.scale = Vector3(base.x, base.y, base.z * f)
	if _trail_mat != null:
		_trail_mat.albedo_color.a = _trail_base_alpha * (0.80 + 0.20 * sin(time * 5.3 + phase * 0.7))


func get_kind() -> String:
	return kind


func get_engine_count() -> int:
	return _engine_nodes.size()


func get_engine_material() -> StandardMaterial3D:
	return _engine_mat


func get_engine_emission_energy() -> float:
	return _engine_mat.emission_energy_multiplier if _engine_mat != null else 0.0
