class_name FXScorch
extends MeshInstance3D
## Brandfleck am Boden nach einer Artillerieexplosion (Original: scorch, Dauer 1,6 s,
## Radius 55 % des Explosionsradius). Gepoolt von CombatFX.


var _active: bool = false
var _time: float = 0.0
var _duration: float = GameData.SCORCH_DURATION
var _radius: float = 1.0
var _mat: StandardMaterial3D = null


func _init() -> void:
	name = "Scorch"
	mesh = HothGeometry.build_disc_mesh(22, 0.0)
	_mat = FXUtil.glow_material(Color(0.22, 0.28, 0.36, 0.0), false, false)
	_mat.vertex_color_use_as_albedo = false
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	set_process(false)


func play(pos: Vector3, radius: float, duration: float = GameData.SCORCH_DURATION) -> void:
	global_position = Vector3(pos.x, pos.y + 0.07, pos.z)
	_radius = maxf(radius, 0.1)
	rotation.y = fmod(absf(pos.x * 3.7 + pos.z * 5.3), TAU)
	_duration = maxf(duration, 0.05)
	_time = 0.0
	_active = true
	visible = true
	_apply()


func advance(delta: float) -> void:
	if not _active:
		return
	_time += delta
	if _time >= _duration:
		_active = false
		visible = false
		return
	_apply()


func _apply() -> void:
	var k := clampf(_time / _duration, 0.0, 1.0)
	var fade := 1.0 - k
	var sc := _radius * (0.70 + 0.30 * k)
	scale = Vector3(sc, 1.0, sc)
	_mat.albedo_color = Color(0.15, 0.19, 0.26, 0.60 * fade)


func is_active() -> bool:
	return _active


func stop() -> void:
	_active = false
	_time = 0.0
	visible = false
