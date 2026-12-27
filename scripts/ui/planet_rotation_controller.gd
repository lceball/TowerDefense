class_name PlanetRotationController
extends RefCounted
## Stabile, quaternionenbasierte Globus-Rotation (Turntable-/Arcball-Modell).
##
## Die Ausrichtung ist Q = Qy(yaw) * Qx(pitch) * Basis. Horizontales Ziehen
## dreht ausschliesslich um die senkrechte Weltachse (+Y), vertikales Ziehen
## ausschliesslich um die waagerechte Achse (+X). Dadurch entstehen keine
## Euler-Kopplung, kein Rollen und keine plotzlichen Achsenwechsel: auch nach
## starkem Kippen bleibt horizontales Ziehen eine reine Links-/Rechts-Drehung.
## Die Trägheit ist eine Winkelgeschwindigkeit (rad/s) mit exponentiellem
## Abklingen und fester Ruheschwelle; sie kann niemals beschleunigen.

const MAX_PITCH := 1.12
const MIN_PITCH := -1.12
const YAW_PER_PIXEL := 0.0072
const PITCH_PER_PIXEL := 0.0052
const MAX_ANGULAR_SPEED := 4.2
const INERTIA_SCALE := 0.42
const INERTIA_DECAY := 3.4
const INERTIA_STOP := 0.040

var yaw := 0.0
var pitch := 0.0
var base_yaw := 0.0
var base_pitch := 0.0
var base_roll := 0.0
var velocity := Vector2.ZERO

var _base_basis := Basis.IDENTITY
var _result := Basis.IDENTITY


func _init(yaw_offset: float = 0.0, pitch_offset: float = 0.0, roll_offset: float = 0.0) -> void:
	base_yaw = yaw_offset
	base_pitch = pitch_offset
	base_roll = roll_offset
	_base_basis = Basis(Quaternion(Vector3.UP, base_yaw) * Quaternion(Vector3.RIGHT, base_pitch) * Quaternion(Vector3.BACK, base_roll))
	reset()


## Setzt die Ausrichtung auf die Ruhelage des Planeten zurueck.
func reset() -> void:
	yaw = 0.0
	pitch = 0.0
	velocity = Vector2.ZERO
	_recompute()


## Direkte Winkelvorgabe (Rueckkehr, Fokusdrehung, Tests). yaw/pitch sind Deltas
## gegenueber der Ruhelage; pitch wird weich begrenzt.
func set_angles(yaw_value: float, pitch_value: float) -> void:
	yaw = wrapf(yaw_value, -PI, PI)
	pitch = clampf(pitch_value, MIN_PITCH, MAX_PITCH)
	_recompute()


func set_velocity(v: Vector2) -> void:
	velocity = v.limit_length(MAX_ANGULAR_SPEED)


## Addiert eine reine Bildschirm-Drehung (rechts = +yaw, unten = +pitch).
func apply_delta(yaw_delta: float, pitch_delta: float) -> void:
	yaw = wrapf(yaw + yaw_delta, -PI, PI)
	pitch = clampf(pitch + pitch_delta, MIN_PITCH, MAX_PITCH)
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
	var before := yaw
	apply_delta(velocity.x * delta, velocity.y * delta)
	# Am Neigungsanschlag darf keine Geschwindigkeit weiterlaufen.
	if (pitch >= MAX_PITCH and velocity.y > 0.0) or (pitch <= MIN_PITCH and velocity.y < 0.0):
		velocity.y = 0.0
	velocity *= exp(-INERTIA_DECAY * delta)
	if velocity.length() < INERTIA_STOP:
		velocity = Vector2.ZERO
	return not is_equal_approx(before, yaw) or true


## Ruhelage des Planeten (Basis aus Offset-Yaw/Pitch/Roll, ohne Nutzerdrehung).
func base_basis() -> Basis:
	return _base_basis


## Aktuelle Weltbasis des Planeten (Quaternion Qy * Qx * Basis).
func basis() -> Basis:
	return _result


func quaternion() -> Quaternion:
	return _result.get_rotation_quaternion()


## Richtung der senkrechten Achse und der Bildschirm-Rechtsachse, die die
## Rotation verwendet (fuer Debug/QA).
func axes() -> Dictionary:
	return {"up": Vector3.UP, "right": Vector3.RIGHT}


func _recompute() -> void:
	var q := Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, pitch)
	_result = Basis(q) * _base_basis
	_result = _result.orthonormalized()
