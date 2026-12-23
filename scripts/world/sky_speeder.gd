class_name SkySpeeder
extends Node3D
const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
## Snowspeeder, der weit über Hoth seine Runde dreht (Atmosphäre, keine Spielmechanik).

@export var orbit_center := Vector3(0.0, 0.0, -14.0)
@export var orbit_radius_x := 30.0
@export var orbit_radius_z := 15.0
@export var altitude := 15.5
@export var angular_speed := 0.16
@export var phase := 0.0
@export var bob_amount := 1.1

var _time := 0.0
var _materials: Dictionary = {}


func _ready() -> void:
	_build()
	_update_pose()


func _process(delta: float) -> void:
	_time += delta
	_update_pose()


func _mat(color: Color, metallic: float = 0.15, roughness: float = 0.55) -> ShaderMaterial:
	var key := "%s_%.2f_%.2f" % [color.to_html(), metallic, roughness]
	if _materials.has(key):
		return _materials[key] as ShaderMaterial
	var m := SurfaceLibrary.colored("speeder", color, {
		"metallic_base": clampf(metallic, 0.1, 0.9), "roughness_base": roughness,
		"panel_seed": float(abs(hash(key)) % 7) * 0.31,
	})
	_materials[key] = m
	return m


func _add_box(node_name: String, center: Vector3, size: Vector3, material: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = material
	mi.position = center
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _build() -> void:
	var body := _mat(Color(0.80, 0.84, 0.89), 0.25, 0.42)
	var body_dark := _mat(Color(0.55, 0.62, 0.71), 0.25, 0.5)
	var stripe := _mat(Color(0.88, 0.45, 0.18), 0.1, 0.5)
	var glass := _mat(Color(0.13, 0.24, 0.38), 0.4, 0.2)
	var dark := _mat(Color(0.16, 0.20, 0.27), 0.4, 0.45)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.66, 0.36)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.60, 0.32)
	glow.emission_energy_multiplier = 2.4
	glow.roughness = 0.4

	# Rumpf (Nase zeigt in -Z-Richtung)
	_add_box("Fuselage", Vector3(0.0, 0.0, 0.05), Vector3(0.62, 0.34, 1.72), body)
	_add_box("Nose", Vector3(0.0, -0.01, -1.02), Vector3(0.44, 0.25, 0.55), body)
	_add_box("NoseTip", Vector3(0.0, -0.01, -1.34), Vector3(0.26, 0.16, 0.18), body_dark)
	_add_box("NoseStripe", Vector3(0.0, 0.02, -0.72), Vector3(0.64, 0.12, 0.26), stripe)
	_add_box("RearBlock", Vector3(0.0, 0.02, 0.88), Vector3(0.52, 0.30, 0.34), body_dark)
	_add_box("Canopy", Vector3(0.0, 0.22, -0.16), Vector3(0.40, 0.22, 0.62), glass)
	_add_box("CanopyFrame", Vector3(0.0, 0.33, 0.08), Vector3(0.44, 0.05, 0.08), body)
	# Flügel mit orangefarbenen Streifen, Luftbremsen und Kanonen
	for side in [-1.0, 1.0]:
		var s: float = float(side)
		_add_box("Wing%+.0f" % s, Vector3(s * 0.82, -0.02, 0.16), Vector3(1.08, 0.07, 0.64), body)
		_add_box("WingStripe%+.0f" % s, Vector3(s * 0.88, 0.022, 0.02), Vector3(0.86, 0.03, 0.16), stripe)
		_add_box("AirBrake%+.0f" % s, Vector3(s * 0.95, 0.11, 0.52), Vector3(0.44, 0.24, 0.05), body_dark, Vector3(-28.0, 0.0, 0.0))
		_add_box("WingCannon%+.0f" % s, Vector3(s * 1.34, -0.04, -0.44), Vector3(0.05, 0.05, 0.78), dark)
		_add_box("WingTip%+.0f" % s, Vector3(s * 1.36, -0.02, 0.0), Vector3(0.10, 0.09, 0.32), stripe)
	# Harpunen-Kabelkanone am Heck
	_add_box("TowCable", Vector3(0.0, -0.05, 1.12), Vector3(0.10, 0.10, 0.38), dark)
	# Zwillings-Triebwerke
	for side in [-1.0, 1.0]:
		var s2: float = float(side)
		var engine := SphereMesh.new()
		engine.radius = 0.085
		engine.height = 0.17
		engine.radial_segments = 10
		engine.rings = 5
		var mi := MeshInstance3D.new()
		mi.name = "EngineGlow%+.0f" % s2
		mi.mesh = engine
		mi.material_override = glow
		mi.position = Vector3(s2 * 0.19, 0.02, 1.07)
		mi.scale = Vector3(1.0, 1.0, 1.8)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _update_pose() -> void:
	var angle := phase + _time * angular_speed
	var pos := orbit_center + Vector3(
		cos(angle) * orbit_radius_x,
		altitude + sin(angle * 2.0 + phase) * bob_amount,
		sin(angle) * orbit_radius_z
	)
	var vel := Vector3(
		-sin(angle) * orbit_radius_x * angular_speed,
		cos(angle * 2.0 + phase) * 2.0 * angular_speed * bob_amount,
		cos(angle) * orbit_radius_z * angular_speed
	)
	global_position = pos
	var dir := vel.normalized()
	if dir.length_squared() > 0.5:
		var target := pos + dir
		if pos.distance_to(target) > 0.01:
			look_at(target, Vector3.UP)
			rotate_object_local(Vector3.FORWARD, 0.38 * signf(angular_speed))
			rotate_object_local(Vector3.RIGHT, 0.12)


func get_current_speed() -> float:
	return angular_speed
