class_name PlanetRotationController
extends RefCounted
## Kameraausgerichtete Quaternionen-Globusrotation (virtueller Trackball).
##
## Die Nutzerdrehung D wird als Quaternion im Kameraraum (rechts = +X, oben = +Y,
## zum Betrachter = +Z) akkumuliert und linksmultipliziert:
##   D_neu = Q(UP, dx) * Q(RIGHT, dy) * D_alt
## Die Weltdrehung ist V * D * V^-1 (V = aktuelle Kamera-Basis), die
## Planetausrichtung V * D * V^-1 * Basis. Dadurch bleibt horizontales Ziehen
## immer eine Drehung um die Bild-Hochachse und vertikales Ziehen immer um die
## Bild-Rechtsachse. Es gibt keinen Kippanschlag, kein Rollen um die Blickachse
## und keine Euler-Kopplung. Ein voller vertikaler Durchlauf ist moeglich; die
## Kugel bleibt dabei um ihren Mittelpunkt stabil.
##
## Die Traegheit ist eine Winkelgeschwindigkeit im Kameraraum (rad/s) mit
## exponentiellem Abklingen und fester Ruheschwelle. Sie beschleunigt nie.

const YAW_PER_PIXEL := 0.0072
const PITCH_PER_PIXEL := 0.0052
const MAX_ANGULAR_SPEED := 3.4
const INERTIA_SCALE := 0.36
const INERTIA_DECAY := 3.4
const INERTIA_STOP := 0.032
## Kompatibilitaetswerte fuer Anzeige/Tests: es gibt keinen harten Anschlag mehr.
const MAX_PITCH := PI
const MIN_PITCH := -PI

## Anzeigewerte der aufsummierten Bildachsen-Drehung (nicht die Quelle der Basis).
var yaw := 0.0
var pitch := 0.0
var base_yaw := 0.0
var base_pitch := 0.0
var base_roll := 0.0
var velocity := Vector2.ZERO

var _delta_quat := Quaternion.IDENTITY
var _view_basis := Basis.IDENTITY
var _view_inv := Basis.IDENTITY
var _view_quat := Quaternion.IDENTITY
var _view_quat_inv := Quaternion.IDENTITY
var _base_basis := Basis.IDENTITY
var _result := Basis.IDENTITY


func _init(yaw_offset: float = 0.0, pitch_offset: float = 0.0, roll_offset: float = 0.0) -> void:
	base_yaw = yaw_offset
	base_pitch = pitch_offset
	base_roll = roll_offset
	_base_basis = Basis(Quaternion(Vector3.UP, base_yaw) * Quaternion(Vector3.RIGHT, base_pitch) * Quaternion(Vector3.BACK, base_roll)).orthonormalized()
	reset()


## Setzt die Ausrichtung auf die Ruhelage des Planeten zurueck.
func reset() -> void:
	yaw = 0.0
	pitch = 0.0
	velocity = Vector2.ZERO
	_delta_quat = Quaternion.IDENTITY
	_recompute()


## Setzt die Kamera-Basis (Rechts-, Hoch-, Rueckwaertsachse in Weltkoordinaten).
## Die akkumulierte Nutzerdrehung bleibt erhalten und wird nur neu gerahmt.
func set_view_basis(view_basis: Basis) -> void:
	var ortho := view_basis.orthonormalized()
	if ortho.is_equal_approx(_view_basis):
		return
	_view_basis = ortho
	_view_inv = ortho.inverse().orthonormalized()
	_view_quat = _view_basis.get_rotation_quaternion()
	_view_quat_inv = _view_quat.inverse()
	_recompute()


## Direkte Winkelvorgabe im Kameraraum (Rueckkehr, Tests): Q(UP, yaw) * Q(RIGHT, pitch).
func set_angles(yaw_value: float, pitch_value: float) -> void:
	yaw = yaw_value
	pitch = pitch_value
	_delta_quat = (Quaternion(Vector3.UP, yaw_value) * Quaternion(Vector3.RIGHT, pitch_value)).normalized()
	_recompute()


## Setzt die Nutzerdrehung direkt als Quaternion im Kameraraum.
func set_delta_quaternion(q: Quaternion) -> void:
	_delta_quat = q.normalized()
	velocity = Vector2.ZERO
	_sync_display_angles()
	_recompute()


## Setzt die Welt-Zusatzdrehung (vor der Ruhelage) direkt als Quaternion.
func set_world_extra_quaternion(q_world: Quaternion) -> void:
	set_delta_quaternion((_view_quat_inv * q_world.normalized() * _view_quat).normalized())


func get_delta_quaternion() -> Quaternion:
	return _delta_quat


func get_world_extra_quaternion() -> Quaternion:
	return (_view_quat * _delta_quat * _view_quat_inv).normalized()


func set_velocity(v: Vector2) -> void:
	velocity = v.limit_length(MAX_ANGULAR_SPEED)


## Addiert eine reine Bildschirm-Drehung (rechts = +Yaw um Bild-Hochachse,
## unten = +Pitch um Bild-Rechtsachse).
func apply_delta(yaw_delta: float, pitch_delta: float) -> void:
	if absf(yaw_delta) < 0.0000001 and absf(pitch_delta) < 0.0000001:
		return
	var step := (Quaternion(Vector3.UP, yaw_delta) * Quaternion(Vector3.RIGHT, pitch_delta)).normalized()
	_delta_quat = (step * _delta_quat).normalized()
	yaw = wrapf(yaw + yaw_delta, -PI, PI)
	pitch = wrapf(pitch + pitch_delta, -PI, PI)
	_recompute()


## Pixelbewegung der Maus in rad umrechnen und anwenden.
func apply_drag_pixels(delta_px: Vector2) -> void:
	apply_delta(delta_px.x * YAW_PER_PIXEL, delta_px.y * PITCH_PER_PIXEL)


## Nach dem Loslassen: Winkelgeschwindigkeit aus der letzten Ziehgeschwindigkeit
## (rad/s) begrenzen. Bei reduzierter Bewegung bleibt die Traegheit aus.
func release_with_velocity(rad_per_second: Vector2, reduce_motion: bool = false) -> void:
	if reduce_motion:
		velocity = Vector2.ZERO
		return
	velocity = (rad_per_second * INERTIA_SCALE).limit_length(MAX_ANGULAR_SPEED)


## Traegheitsintegration: gleichmaessiges Abklingen, sanfter Stillstand.
func advance(delta: float) -> bool:
	if velocity.length_squared() <= INERTIA_STOP * INERTIA_STOP:
		if velocity != Vector2.ZERO:
			velocity = Vector2.ZERO
			return true
		return false
	if delta <= 0.0:
		return false
	var step := (Quaternion(Vector3.UP, velocity.x * delta) * Quaternion(Vector3.RIGHT, velocity.y * delta)).normalized()
	_delta_quat = (step * _delta_quat).normalized()
	yaw = wrapf(yaw + velocity.x * delta, -PI, PI)
	pitch = wrapf(pitch + velocity.y * delta, -PI, PI)
	velocity *= exp(-INERTIA_DECAY * delta)
	if velocity.length() < INERTIA_STOP:
		velocity = Vector2.ZERO
	_recompute()
	return true


## Ruhelage des Planeten (Basis aus Offset-Yaw/Pitch/Roll, ohne Nutzerdrehung).
func base_basis() -> Basis:
	return _base_basis


## Aktuelle Weltbasis des Planeten (V * D * V^-1 * Basis).
func basis() -> Basis:
	return _result


func quaternion() -> Quaternion:
	return _result.get_rotation_quaternion()


## Achsen, um die die aktuelle Kameraansicht dreht (Weltkoordinaten, fuer QA).
func axes() -> Dictionary:
	return {
		"up": (_view_basis * Vector3.UP).normalized(),
		"right": (_view_basis * Vector3.RIGHT).normalized(),
		"back": (_view_basis * Vector3.BACK).normalized(),
	}


func _recompute() -> void:
	var q_world := (_view_quat * _delta_quat * _view_quat_inv).normalized()
	_result = (Basis(q_world) * _base_basis).orthonormalized()


func _sync_display_angles() -> void:
	# Bildraum-Matrix in Q(UP, yaw) * Q(RIGHT, pitch) zerlegen (nur Anzeige).
	var r_view := Basis(_view_inv * Basis(_delta_quat) * _view_basis).orthonormalized()
	var z_col := -r_view.z
	pitch = asin(clampf(-z_col.y, -1.0, 1.0))
	yaw = atan2(z_col.x, z_col.z)
