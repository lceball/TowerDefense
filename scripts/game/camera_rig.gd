class_name CameraRig
extends Camera3D
## Frei steuerbare Orbitkamera um einen Fokuspunkt auf der Karte.
## - Ziehen mit links: drehen (Yaw) und kippen (Pitch), mit Nachlauf bei Trägheit
## - Ziehen mit rechts / Mitte / Shift+links: verschieben (Pan)
## - Mausrad: zoomen auf den Punkt unter dem Mauszeiger
## - Q/E drehen, R/F kippen (auch gedrückt halten), 0 / Doppelklick setzen zurück
## Standardblick (Start einer Schlacht): flacher Dreiviertelblick über das Spielfeld,
## bei dem Sonne, Himmel, Echo Base und Sternenzerstörer im Bild liegen.
## Im Hauptmenü steht die Kamera im Weltraum und schwenkt langsam über die
## Raumschiffe und den Eisplaneten (SpaceBackdrop).

signal transition_finished

enum Mode { MENU, PLAYING }

const HOME_YAW := 0.0
const HOME_FOCUS := Vector3(7.0, 0.0, 0.6)
const HOME_PITCH := 0.25      # 14,3° – flacher Blick mit Himmel, Sonne im Gebirgspass und Spielfeld
const HOME_DISTANCE := 42.0
const HOME_FOV := 48.0
const HOME_HEIGHT := 10.39    # Kamerahöhe im Standardblick (für Doku/Tests)
const HOME_BACK := 40.69

const PITCH_MIN := 0.13      # ca. 7,4° (noch flacher, Himmel und Sternenzerstörer größer im Bild)
const PITCH_MAX := 1.22173   # 70° (steil)
const ZOOM_IN_LIMIT := 6.5
const ZOOM_OUT_LIMIT := 0.55
const DIST_MIN := HOME_DISTANCE / ZOOM_IN_LIMIT
const DIST_MAX := HOME_DISTANCE / ZOOM_OUT_LIMIT
const PAN_HALF_X := 14.0
const PAN_HALF_Z := 10.0

## Weltraum-Pose: knapp unter dem Geschehen, Blick leicht nach oben zu den
## Raumschiffen; die Kamera steht bei y ≈ 903, weit über der Hoth-Karte.
const MENU_FOCUS := Vector3(0.0, 906.0, -14.0)
const MENU_YAW := -0.08
const MENU_PITCH := -0.028
const MENU_DISTANCE := 120.0
const MENU_FOV := 52.0
const MENU_DRIFT_YAW := 0.09
const MENU_DRIFT_PITCH := 0.016
const MENU_DRIFT_DISTANCE := 6.0
const MENU_DRIFT_FOCUS := Vector3(1.8, 0.6, 0.0)

const ROTATE_YAW_SPEED := 1.45
const ROTATE_PITCH_SPEED := 0.85
const DRAG_YAW_PER_PX := 0.0075
const DRAG_PITCH_PER_PX := 0.0056
const ZOOM_STEP_FACTOR := 1.145
const YAW_RATE := 26.0
const PITCH_RATE := 19.0
const ZOOM_RATE := 10.0
const PAN_RATE := 22.0
const YAW_FLING_DAMP := 6.5
const PITCH_FLING_DAMP := 8.5
const PAN_FLING_DAMP := 7.0
const MENU_TRANSITION_TIME := 1.15
const GAMEPLAY_TRANSITION_TIME := 0.95

@export var look_target := HOME_FOCUS
@export var height := HOME_HEIGHT
@export var back_distance := HOME_BACK

var sensitivity: float = 100.0
var inertia_enabled: bool = true
## Erweiterte Kameraeinstellungen (Standard 100 % / nicht invertiert = bisheriges Gefühl).
var rotate_speed: float = 100.0
var zoom_speed: float = 100.0
var invert_x: bool = false
var invert_y: bool = false
var invert_zoom: bool = false
var shake_enabled: bool = true
var reduce_motion: bool = false

## Bildschirmwackeln: kurzer, abklingender Versatz um die Grundposition.
var _shake_time: float = 0.0
var _shake_duration: float = 0.26
var _shake_strength: float = 0.0
var _shake_clock: float = 0.0
var _base_position: Vector3 = Vector3.ZERO

var _mode: int = Mode.PLAYING
var _yaw: float = HOME_YAW
var _pitch: float = HOME_PITCH
var _distance: float = HOME_DISTANCE
var _focus: Vector3 = HOME_FOCUS
var _fov: float = HOME_FOV

var _t_yaw: float = HOME_YAW
var _t_pitch: float = HOME_PITCH
var _t_distance: float = HOME_DISTANCE
var _t_focus: Vector3 = HOME_FOCUS
var _t_fov: float = HOME_FOV

var _yaw_vel: float = 0.0
var _pitch_vel: float = 0.0
var _focus_vel: Vector3 = Vector3.ZERO

var _drag_active: bool = false
var _drag_last_ms: int = 0

var _transition_active: bool = false
var _transition_time: float = 0.0
var _transition_duration: float = 1.0
var _trans_from: Dictionary = {}
var _trans_to: Dictionary = {}

var _menu_time: float = 0.0
var _height_probe: Callable = Callable()


func _ready() -> void:
	_set_state(_home_state())
	_apply_transform()
	make_current()


func _process(delta: float) -> void:
	if _transition_active:
		_advance_transition(delta)
		return
	if _mode == Mode.MENU:
		_advance_menu(delta)
		return
	if delta <= 0.0:
		return
	_handle_held_keys(delta)
	_apply_inertia(delta)
	_clamp_targets()
	_smooth_towards_target(delta)
	_advance_shake(delta)
	_apply_transform()


# --- Modi und Übergänge -------------------------------------------------------

func snap_to_gameplay() -> void:
	go_to_gameplay(false)


func go_to_gameplay(animated: bool = true) -> void:
	_mode = Mode.PLAYING
	_reset_dynamics()
	_reset_shake()
	if reduce_motion:
		animated = false
	var to := _home_state()
	if animated:
		_start_transition(to, GAMEPLAY_TRANSITION_TIME)
	else:
		_transition_active = false
		_set_state(to)
		_set_targets_from_current()
		_apply_transform()


func snap_to_menu() -> void:
	go_to_menu(false)


func go_to_menu(animated: bool = true) -> void:
	_mode = Mode.MENU
	_reset_dynamics()
	_reset_shake()
	_menu_time = 0.0
	if reduce_motion:
		animated = false
	var to := _menu_state(0.0)
	if animated:
		_start_transition(to, MENU_TRANSITION_TIME)
	else:
		_transition_active = false
		_set_state(to)
		_set_targets_from_current()
		_apply_transform()


func is_menu_pose() -> bool:
	return _mode == Mode.MENU


func is_transitioning() -> bool:
	return _transition_active


## Hinterlegt eine Geländehöhen-Abfrage height_at(x, z), damit die Kamera nie im Boden landet.
func set_height_probe(probe: Callable) -> void:
	_height_probe = probe


## Beendet einen laufenden Kameraflug sofort (z. B. für Tests).
func complete_transition() -> void:
	if not _transition_active:
		return
	_apply_transition_end()


func _start_transition(to: Dictionary, duration: float) -> void:
	_trans_from = _snapshot()
	_trans_to = to.duplicate()
	_transition_time = 0.0
	_transition_duration = maxf(duration, 0.001)
	_transition_active = true


func _cancel_transition() -> void:
	_transition_active = false


func _advance_transition(delta: float) -> void:
	if delta <= 0.0:
		return
	_transition_time += delta
	var t := clampf(_transition_time / _transition_duration, 0.0, 1.0)
	if t >= 1.0:
		_apply_transition_end()
		return
	var e := t * t * (3.0 - 2.0 * t)
	_yaw = lerpf(float(_trans_from["yaw"]), float(_trans_to["yaw"]), e)
	_pitch = lerpf(float(_trans_from["pitch"]), float(_trans_to["pitch"]), e)
	_distance = lerpf(float(_trans_from["distance"]), float(_trans_to["distance"]), e)
	_fov = lerpf(float(_trans_from["fov"]), float(_trans_to["fov"]), e)
	_focus = (_trans_from["focus"] as Vector3).lerp(_trans_to["focus"] as Vector3, e)
	_set_targets_from_current()
	_apply_transform()


func _apply_transition_end() -> void:
	_transition_active = false
	_set_state(_trans_to)
	_set_targets_from_current()
	_reset_dynamics()
	_apply_transform()
	transition_finished.emit()


func _menu_state(time: float) -> Dictionary:
	return {
		"yaw": MENU_YAW + sin(time * 0.08) * MENU_DRIFT_YAW,
		"pitch": MENU_PITCH + sin(time * 0.06 + 1.0) * MENU_DRIFT_PITCH,
		"distance": MENU_DISTANCE + sin(time * 0.05 + 2.0) * MENU_DRIFT_DISTANCE,
		"focus": MENU_FOCUS + Vector3(sin(time * 0.07) * MENU_DRIFT_FOCUS.x, sin(time * 0.09 + 0.6) * MENU_DRIFT_FOCUS.y, 0.0),
		"fov": MENU_FOV,
	}


func _home_state() -> Dictionary:
	return {
		"yaw": HOME_YAW,
		"pitch": HOME_PITCH,
		"distance": HOME_DISTANCE,
		"focus": HOME_FOCUS,
		"fov": HOME_FOV,
	}


func _snapshot() -> Dictionary:
	return {"yaw": _yaw, "pitch": _pitch, "distance": _distance, "focus": _focus, "fov": _fov}


func _set_state(state: Dictionary) -> void:
	_yaw = float(state["yaw"])
	_pitch = float(state["pitch"])
	_distance = float(state["distance"])
	_focus = state["focus"] as Vector3
	_fov = float(state["fov"])


func _set_targets_from_current() -> void:
	_t_yaw = _yaw
	_t_pitch = _pitch
	_t_distance = _distance
	_t_focus = _focus
	_t_fov = _fov


func _reset_dynamics() -> void:
	_yaw_vel = 0.0
	_pitch_vel = 0.0
	_focus_vel = Vector3.ZERO
	_drag_active = false


func _advance_menu(delta: float) -> void:
	# Reduzierte Bewegung: feste Menü-Pose ohne schwenkende Kamerafahrt.
	_menu_time += 0.0 if reduce_motion else delta
	_set_state(_menu_state(_menu_time))
	_set_targets_from_current()
	_apply_transform()


# --- Einstellungen und Steuerung ----------------------------------------------

## Übernimmt Kamera-Empfindlichkeit (40–180 %) und Trägheit aus den Einstellungen.
func set_camera_options(sensitivity_percent: float, inertia: bool) -> void:
	sensitivity = clampf(sensitivity_percent, 40.0, 180.0)
	inertia_enabled = inertia
	if not inertia_enabled:
		_yaw_vel = 0.0
		_pitch_vel = 0.0
		_focus_vel = Vector3.ZERO


## Rotations-/Zoomtempo (50–200 %) und Achsen-Invertierung.
func set_advanced_options(p_rotate_speed: float, p_zoom_speed: float, p_invert_x: bool, p_invert_y: bool, p_invert_zoom: bool = false) -> void:
	rotate_speed = clampf(p_rotate_speed, 50.0, 200.0)
	zoom_speed = clampf(p_zoom_speed, 50.0, 200.0)
	invert_x = p_invert_x
	invert_y = p_invert_y
	invert_zoom = p_invert_zoom


## Bildschirmwackeln an/aus (Einstellung „Bildschirmwackeln“).
func set_shake_enabled(enabled: bool) -> void:
	shake_enabled = enabled
	if not shake_enabled:
		_reset_shake()


## Reduzierte Bewegung: stoppt Menü-Drift, Kamerafahrten und Wackeln.
func set_reduce_motion(enabled: bool) -> void:
	reduce_motion = enabled
	if reduce_motion:
		_reset_shake()


## Löst ein kurzes, abklingendes Bildschirmwackeln aus (Stärke in Metern).
func add_shake(strength: float, duration: float = 0.26) -> void:
	if not shake_enabled or reduce_motion or strength <= 0.0:
		return
	if _shake_time <= 0.0:
		_shake_clock = 0.0
		_shake_strength = strength
	else:
		_shake_strength = maxf(_shake_strength, strength)
	_shake_duration = maxf(duration, 0.05)
	_shake_time = _shake_duration


func _reset_shake() -> void:
	_shake_time = 0.0
	_shake_strength = 0.0
	_shake_clock = 0.0


func _advance_shake(delta: float) -> void:
	if _shake_time <= 0.0:
		return
	_shake_clock += delta
	_shake_time = maxf(0.0, _shake_time - delta)
	if _shake_time <= 0.0:
		_shake_strength = 0.0


func is_shake_active() -> bool:
	return _shake_time > 0.0 and _shake_strength > 0.0


func get_base_position() -> Vector3:
	return _base_position


## Setzt die Ansicht sofort auf den Standardblickwinkel zurück.
func reset_view() -> void:
	_transition_active = false
	_reset_dynamics()
	_set_state(_home_state())
	_set_targets_from_current()
	_apply_transform()


## Dreht die Ansicht um delta_yaw (Radiant, positiv = Kamera nach links um den Fokus).
func rotate_view(delta_yaw: float) -> void:
	if _mode != Mode.PLAYING:
		return
	_cancel_transition()
	_t_yaw += delta_yaw


## Kippt die Ansicht um delta_pitch (Radiant, positiv = steiler).
func tilt_view(delta_pitch: float) -> void:
	if _mode != Mode.PLAYING:
		return
	_cancel_transition()
	_t_pitch = clampf(_t_pitch + delta_pitch, PITCH_MIN, PITCH_MAX)


## Beginnt ein Ziehen (Maus): laufender Flug und Nachlauf stoppen.
func begin_drag() -> void:
	if _mode != Mode.PLAYING:
		return
	_cancel_transition()
	_drag_active = true
	_yaw_vel = 0.0
	_pitch_vel = 0.0
	_focus_vel = Vector3.ZERO
	_drag_last_ms = Time.get_ticks_msec() - 16


## Beendet das Ziehen. Bei Trägheit läuft die Bewegung kurz weich nach.
func end_drag() -> void:
	_drag_active = false
	if not inertia_enabled:
		_yaw_vel = 0.0
		_pitch_vel = 0.0
		_focus_vel = Vector3.ZERO
	elif Time.get_ticks_msec() - _drag_last_ms > 90:
		# Vor dem Loslassen stand die Maus still: kein Nachlauf.
		_yaw_vel = 0.0
		_pitch_vel = 0.0
		_focus_vel = Vector3.ZERO


## Ziehen zum Drehen und Kippen (Pixel-Delta der Maus).
func drag_rotate(relative: Vector2) -> void:
	if _mode != Mode.PLAYING:
		return
	_cancel_transition()
	var sens := (sensitivity / 100.0) * (rotate_speed / 100.0)
	var dir_x := -1.0 if invert_x else 1.0
	var dir_y := -1.0 if invert_y else 1.0
	var d_yaw := -relative.x * DRAG_YAW_PER_PX * sens * dir_x
	var d_pitch := relative.y * DRAG_PITCH_PER_PX * sens * dir_y
	_t_yaw += d_yaw
	_t_pitch = clampf(_t_pitch + d_pitch, PITCH_MIN, PITCH_MAX)
	if inertia_enabled:
		var dt := _consume_drag_dt()
		_yaw_vel = _yaw_vel * 0.5 + clampf(d_yaw / dt, -2.4, 2.4) * 0.5
		_pitch_vel = _pitch_vel * 0.5 + clampf(d_pitch / dt, -1.0, 1.0) * 0.5
		if _t_pitch <= PITCH_MIN or _t_pitch >= PITCH_MAX:
			_pitch_vel = 0.0
	else:
		_yaw_vel = 0.0
		_pitch_vel = 0.0


## Ziehen zum Verschieben (Pixel-Delta, Viewport-Größe für die Skalierung).
func drag_pan(relative: Vector2, viewport_size: Vector2) -> void:
	if _mode != Mode.PLAYING:
		return
	_cancel_transition()
	var world_per_pixel := 2.0 * _t_distance * tan(deg_to_rad(_t_fov) * 0.5) / maxf(viewport_size.y, 1.0)
	var right := Vector3(cos(_t_yaw), 0.0, -sin(_t_yaw))
	var forward := Vector3(-sin(_t_yaw), 0.0, -cos(_t_yaw))
	var sin_pitch := maxf(sin(_t_pitch), 0.35)
	var move := (-right * relative.x + forward * (relative.y / sin_pitch)) * world_per_pixel
	_t_focus.x = clampf(_t_focus.x + move.x, HOME_FOCUS.x - PAN_HALF_X, HOME_FOCUS.x + PAN_HALF_X)
	_t_focus.z = clampf(_t_focus.z + move.z, HOME_FOCUS.z - PAN_HALF_Z, HOME_FOCUS.z + PAN_HALF_Z)
	if inertia_enabled:
		var dt := _consume_drag_dt()
		var vel := move / dt
		if vel.length() > 24.0:
			vel = vel.normalized() * 24.0
		_focus_vel = _focus_vel * 0.5 + vel * 0.5
	else:
		_focus_vel = Vector3.ZERO


## Zoomt um Schritte (positiv = näher heran) auf den Punkt unter screen_pos.
func zoom_at(screen_pos: Vector2, steps: float) -> void:
	if _mode != Mode.PLAYING:
		return
	_cancel_transition()
	_yaw_vel = 0.0
	_pitch_vel = 0.0
	_focus_vel = Vector3.ZERO
	var old_distance := _t_distance
	var effective_steps := -steps if invert_zoom else steps
	var new_distance := clampf(old_distance * pow(ZOOM_STEP_FACTOR, -effective_steps * (zoom_speed / 100.0)), DIST_MIN, DIST_MAX)
	if absf(new_distance - old_distance) < 0.0001:
		return
	var origin := project_ray_origin(screen_pos)
	var dir := project_ray_normal(screen_pos)
	if dir.y < -0.05:
		var hit_t := -origin.y / dir.y
		if hit_t > 0.0:
			var hit := origin + dir * hit_t
			var frac := clampf(1.0 - new_distance / old_distance, 0.0, 0.75)
			_t_focus.x = clampf(_t_focus.x + (hit.x - _t_focus.x) * frac, HOME_FOCUS.x - PAN_HALF_X, HOME_FOCUS.x + PAN_HALF_X)
			_t_focus.z = clampf(_t_focus.z + (hit.z - _t_focus.z) * frac, HOME_FOCUS.z - PAN_HALF_Z, HOME_FOCUS.z + PAN_HALF_Z)
	_t_distance = new_distance


func _consume_drag_dt() -> float:
	var now := Time.get_ticks_msec()
	var dt := clampf(float(now - _drag_last_ms) / 1000.0, 0.004, 0.05)
	_drag_last_ms = now
	return dt


func _handle_held_keys(delta: float) -> void:
	if _drag_active:
		return
	var left := _action_pressed("rotate_left")
	var right := _action_pressed("rotate_right")
	var up := _action_pressed("tilt_up")
	var down := _action_pressed("tilt_down")
	var yaw_key := (1.0 if right else 0.0) - (1.0 if left else 0.0)
	var pitch_key := (1.0 if down else 0.0) - (1.0 if up else 0.0)
	if yaw_key == 0.0 and pitch_key == 0.0:
		return
	var sens := (sensitivity / 100.0) * (rotate_speed / 100.0)
	if invert_x:
		yaw_key = -yaw_key
	if invert_y:
		pitch_key = -pitch_key
	if yaw_key != 0.0:
		_t_yaw += yaw_key * ROTATE_YAW_SPEED * delta * sens
		_yaw_vel = 0.0
	if pitch_key != 0.0:
		_t_pitch = clampf(_t_pitch + pitch_key * ROTATE_PITCH_SPEED * delta * sens, PITCH_MIN, PITCH_MAX)
		_pitch_vel = 0.0


func _action_pressed(id: String) -> bool:
	var action := GameSettings.action_name(id)
	return InputMap.has_action(action) and Input.is_action_pressed(action)


func _apply_inertia(delta: float) -> void:
	if _drag_active:
		return
	if absf(_yaw_vel) > 0.002:
		_t_yaw += _yaw_vel * delta
		_yaw_vel *= exp(-YAW_FLING_DAMP * delta)
		if absf(_yaw_vel) < 0.012:
			_yaw_vel = 0.0
	if absf(_pitch_vel) > 0.002:
		_t_pitch += _pitch_vel * delta
		_pitch_vel *= exp(-PITCH_FLING_DAMP * delta)
		if _t_pitch <= PITCH_MIN or _t_pitch >= PITCH_MAX:
			_pitch_vel = 0.0
		if absf(_pitch_vel) < 0.015:
			_pitch_vel = 0.0
	if _focus_vel.length() > 0.05:
		_t_focus.x += _focus_vel.x * delta
		_t_focus.z += _focus_vel.z * delta
		_focus_vel *= exp(-PAN_FLING_DAMP * delta)
		if _focus_vel.length() < 0.25:
			_focus_vel = Vector3.ZERO


func _clamp_targets() -> void:
	_t_pitch = clampf(_t_pitch, PITCH_MIN, PITCH_MAX)
	_t_distance = clampf(_t_distance, DIST_MIN, DIST_MAX)
	_t_focus.x = clampf(_t_focus.x, HOME_FOCUS.x - PAN_HALF_X, HOME_FOCUS.x + PAN_HALF_X)
	_t_focus.z = clampf(_t_focus.z, HOME_FOCUS.z - PAN_HALF_Z, HOME_FOCUS.z + PAN_HALF_Z)


func _smooth_towards_target(delta: float) -> void:
	_yaw += (_t_yaw - _yaw) * (1.0 - exp(-YAW_RATE * delta))
	_pitch += (_t_pitch - _pitch) * (1.0 - exp(-PITCH_RATE * delta))
	_distance += (_t_distance - _distance) * (1.0 - exp(-ZOOM_RATE * delta))
	_focus = _focus.lerp(_t_focus, 1.0 - exp(-PAN_RATE * delta))
	# Kleine Reste direkt übernehmen, damit die Bewegung sauber zur Ruhe kommt.
	if absf(_t_yaw - _yaw) < 0.00015 and _yaw_vel == 0.0:
		_yaw = _t_yaw
	if absf(_t_pitch - _pitch) < 0.00015 and _pitch_vel == 0.0:
		_pitch = _t_pitch
	if absf(_t_distance - _distance) < 0.0004:
		_distance = _t_distance
	if _focus.distance_to(_t_focus) < 0.01:
		_focus = _t_focus


func _apply_transform() -> void:
	var cp := cos(_pitch)
	var offset := Vector3(sin(_yaw) * cp, sin(_pitch), cos(_yaw) * cp) * _distance
	var pos := _focus + offset
	if _height_probe.is_valid():
		var ground: float = float(_height_probe.call(pos.x, pos.z))
		if pos.y < ground + 2.8:
			pos.y = ground + 2.8
	_base_position = pos
	global_position = pos
	look_at(_focus, Vector3.UP)
	fov = _fov
	if _shake_time > 0.0 and _shake_strength > 0.0 and _mode == Mode.PLAYING:
		var k := _shake_time / maxf(_shake_duration, 0.001)
		var amp := _shake_strength * k * k
		var basis_now := global_transform.basis
		var shake_offset := basis_now.x * (sin(_shake_clock * 67.0) * amp) + basis_now.y * (sin(_shake_clock * 53.0 + 1.3) * amp * 0.85) + (-basis_now.z) * (sin(_shake_clock * 43.0 + 2.1) * amp * 0.4)
		global_position = pos + shake_offset


# --- Abfragen (auch für Tests) -------------------------------------------------

func get_yaw() -> float:
	return _yaw


func get_pitch() -> float:
	return _pitch


func get_distance() -> float:
	return _distance


func get_focus() -> Vector3:
	return _focus


func get_target_yaw() -> float:
	return _t_yaw


func get_target_pitch() -> float:
	return _t_pitch


func get_target_distance() -> float:
	return _t_distance


func get_target_focus() -> Vector3:
	return _t_focus
