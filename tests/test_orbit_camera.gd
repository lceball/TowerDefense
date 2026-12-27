extends TestCase
## Tests der freien Orbitkamera: Standardblick, Drehen/Kippen mit Grenzen,
## Zoom auf Mauszeiger, Verschieben, Trägheit, Tasten, Reset und Übergänge
## zwischen Hauptmenü-Panorama und Spielansicht.

var _camera: CameraRig


func before_each() -> void:
	_camera = CameraRig.new()
	root.add_child(_camera)
	_camera.snap_to_gameplay()


func after_each() -> void:
	GameSettings.release_actions()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	root.remove_child(_camera)
	_camera.free()


func _step(frames: int, delta: float = 1.0 / 60.0) -> void:
	for i in frames:
		_camera._process(delta)


func test_home_view_shows_the_whole_map() -> void:
	var expected_y: float = CameraRig.HOME_FOCUS.y + CameraRig.HOME_DISTANCE * sin(CameraRig.HOME_PITCH)
	var expected_z: float = CameraRig.HOME_FOCUS.z + CameraRig.HOME_DISTANCE * cos(CameraRig.HOME_PITCH)
	check_almost_eq(_camera.global_position.y, expected_y, 0.01, "Standardhöhe")
	check_almost_eq(_camera.global_position.z, expected_z, 0.01, "Standardabstand nach hinten")
	check_almost_eq(_camera.global_position.x, CameraRig.HOME_FOCUS.x, 0.01)
	check_almost_eq(_camera.fov, CameraRig.HOME_FOV, 0.01)
	var forward := -_camera.global_transform.basis.z
	check(forward.y < -0.2, "Blick geht schräg auf die Karte")
	check_almost_eq(_camera.get_focus().x, CameraRig.HOME_FOCUS.x, 0.001)
	check_almost_eq(_camera.get_focus().z, CameraRig.HOME_FOCUS.z, 0.001)
	check(_camera.get_pitch() >= CameraRig.PITCH_MIN and _camera.get_pitch() <= CameraRig.PITCH_MAX)
	# Echo Base liegt im Standardblick (16:9) sichtbar im rechten Bilddrittel, aber nicht am Rand.
	var base_pos: Vector3 = Vector3(18.7, 2.4, 3.5)
	check(not _camera.is_position_behind(base_pos), "Echo Base liegt vor der Kamera")
	var local := _camera.global_transform.affine_inverse() * base_pos
	check(local.z < 0.0, "Echo Base liegt vor der Kamera")
	var half_h := tan(deg_to_rad(_camera.fov) * 0.5) * (-local.z)
	var design_aspect := 16.0 / 9.0
	var ndc_x: float = local.x / (half_h * design_aspect)
	var ndc_y: float = local.y / half_h
	check(ndc_x > 0.35 and ndc_x < 0.8, "Echo Base steht rechts der Mitte")
	check(not _camera.is_menu_pose())
	check(not _camera.is_transitioning())


func test_rotate_and_tilt_clamp_pitch_between_limits() -> void:
	_camera.rotate_view(0.5)
	_step(90)
	check_almost_eq(_camera.get_yaw(), 0.5, 0.01, "Yaw folgt dem Zielwert")
	_camera.tilt_view(10.0)
	_step(60)
	check_almost_eq(_camera.get_pitch(), CameraRig.PITCH_MAX, 0.001, "Kippen wird bei 70° begrenzt")
	check_almost_eq(_camera.get_target_pitch(), CameraRig.PITCH_MAX, 0.001)
	_camera.tilt_view(-10.0)
	_step(60)
	check_almost_eq(_camera.get_pitch(), CameraRig.PITCH_MIN, 0.001, "Kippen wird bei 7,4° begrenzt")
	check(_camera.global_position.y < 15.0, "flacher Blick senkt die Kamera")


func test_drag_rotate_uses_sensitivity_and_inertia() -> void:
	_camera.set_camera_options(100.0, true)
	_camera.begin_drag()
	_camera.drag_rotate(Vector2(40.0, 10.0))
	check_almost_eq(_camera.get_target_yaw(), -40.0 * CameraRig.DRAG_YAW_PER_PX, 0.0001, "Ziehen nach rechts dreht die Sicht nach links")
	check(_camera.get_target_pitch() > CameraRig.HOME_PITCH, "Ziehen nach unten kippt steiler")
	var pitch_after_drag := _camera.get_target_pitch()
	_camera.end_drag()
	_step(10, 1.0 / 60.0)
	check(_camera.get_target_yaw() < -40.0 * CameraRig.DRAG_YAW_PER_PX - 0.001, "Trägheit lässt die Drehung nachlaufen")
	check(_camera.get_target_pitch() > pitch_after_drag, "Trägheit lässt auch das Kippen nachlaufen")
	_step(240, 1.0 / 60.0)
	var settled_yaw := _camera.get_target_yaw()
	_step(60, 1.0 / 60.0)
	check_almost_eq(_camera.get_target_yaw(), settled_yaw, 0.0005, "Nachlauf kommt zur Ruhe")

	# Empfindlichkeit 180 % dreht stärker als 50 %.
	var fresh := CameraRig.new()
	root.add_child(fresh)
	fresh.snap_to_gameplay()
	fresh.set_camera_options(180.0, true)
	fresh.begin_drag()
	fresh.drag_rotate(Vector2(10.0, 0.0))
	fresh.set_camera_options(50.0, true)
	fresh.rotate_view(0.0)
	check_almost_eq(absf(fresh.get_target_yaw()), 10.0 * CameraRig.DRAG_YAW_PER_PX * 1.8, 0.0001, "180 % Empfindlichkeit")
	root.remove_child(fresh)
	fresh.free()


func test_inertia_disabled_stops_immediately() -> void:
	_camera.set_camera_options(100.0, false)
	_camera.begin_drag()
	_camera.drag_rotate(Vector2(60.0, 0.0))
	var target := _camera.get_target_yaw()
	_camera.end_drag()
	_step(30, 1.0 / 60.0)
	check_almost_eq(_camera.get_target_yaw(), target, 0.00001, "ohne Trägheit kein Nachlauf")
	check_almost_eq(_camera.get_yaw(), target, 0.002, "Ansicht folgt direkt")


func test_smoothing_is_frame_rate_independent() -> void:
	_camera.rotate_view(0.4)
	# 0,25 s bei 30 fps
	for i in 8:
		_camera._process(1.0 / 30.0)
	var yaw_30 := _camera.get_yaw()
	check(yaw_30 > 0.05 and yaw_30 < 0.4, "weiches Nachführen statt Sprung")
	# Gleiche Zeit bei 144 fps
	_camera.reset_view()
	_camera.rotate_view(0.4)
	for i in 36:
		_camera._process(1.0 / 144.0)
	var yaw_144 := _camera.get_yaw()
	check_almost_eq(yaw_30, yaw_144, 0.004, "Nachführen ist unabhängig von der Bildrate")


func test_drag_pan_moves_focus_and_clamps_bounds() -> void:
	_camera.begin_drag()
	_camera.drag_pan(Vector2(100.0, 0.0), Vector2(1280.0, 720.0))
	check(_camera.get_target_focus().x < CameraRig.HOME_FOCUS.x - 0.5, "Rechtsziehen verschiebt den Fokus nach links")
	var moved := _camera.get_target_focus().x
	var z_before := _camera.get_target_focus().z
	_camera.drag_pan(Vector2(0.0, 80.0), Vector2(1280.0, 720.0))
	check(_camera.get_target_focus().z < z_before, "Ziehen nach unten bewegt den Fokus nach hinten")
	check_almost_eq(_camera.get_target_focus().x, moved, 0.0001, "Fokus behält X-Wert")
	_camera.end_drag()
	_step(120)
	check_almost_eq(_camera.get_focus().x, _camera.get_target_focus().x, 0.02, "Fokus folgt weich")

	# Große Ziehbewegung wird an den Kartengrenzen begrenzt.
	for i in 40:
		_camera.begin_drag()
		_camera.drag_pan(Vector2(400.0, 400.0), Vector2(1280.0, 720.0))
		_camera.end_drag()
	check_almost_eq(_camera.get_target_focus().x, CameraRig.HOME_FOCUS.x - CameraRig.PAN_HALF_X, 0.001, "Pan-Grenze X")
	check_almost_eq(_camera.get_target_focus().z, CameraRig.HOME_FOCUS.z - CameraRig.PAN_HALF_Z, 0.001, "Pan-Grenze Z")


func test_zoom_clamps_and_keeps_point_under_cursor() -> void:
	var center := Vector2(640.0, 360.0)
	_camera.zoom_at(center, 1.0)
	_step(90)
	check(_camera.get_distance() < CameraRig.HOME_DISTANCE - 2.0, "Mausrad hinein zoomt näher heran")
	check(_camera.global_position.distance_to(_camera.get_focus()) < CameraRig.HOME_DISTANCE, "Kamera rückt an den Fokus heran")

	# Zoom auf einen Punkt rechts unten: Fokus wandert dorthin.
	_camera.reset_view()
	var vs := _camera.get_viewport().get_visible_rect().size
	var cursor := Vector2(vs.x * 0.76, vs.y * 0.80)
	_camera.zoom_at(cursor, 3.0)
	check(_camera.get_target_focus().x > 0.3, "Zoom richtet sich auf den Punkt unter dem Mauszeiger aus")
	check(_camera.get_target_focus().z > CameraRig.HOME_FOCUS.z + 0.2)
	for i in 30:
		_camera.zoom_at(center, 3.0)
	check_almost_eq(_camera.get_target_distance(), CameraRig.DIST_MIN, 0.001, "Zoom-in-Grenze (6,5-fach)")
	for i in 30:
		_camera.zoom_at(center, -3.0)
	check_almost_eq(_camera.get_target_distance(), CameraRig.DIST_MAX, 0.001, "Zoom-out-Grenze (0,55-fach)")

	# Zoomrichtung umkehren: positiver Mausrad-Schritt zoomt dann heraus.
	_camera.reset_view()
	_camera.invert_zoom = true
	_camera.zoom_at(center, 1.0)
	check(_camera.get_target_distance() > CameraRig.HOME_DISTANCE + 1.0, "Umgekehrte Zoomrichtung zoomt mit positivem Schritt heraus")
	_camera.invert_zoom = false
	_camera.reset_view()


func test_keyboard_actions_rotate_and_tilt() -> void:
	GameSettings.apply_keys(GameSettings.defaults()["keys"])
	Input.action_press("eb_rotate_right")
	_step(12, 1.0 / 60.0)
	Input.action_release("eb_rotate_right")
	check(_camera.get_target_yaw() > 0.2, "E dreht die Kamera")
	Input.action_press("eb_tilt_up")
	_step(12, 1.0 / 60.0)
	Input.action_release("eb_tilt_up")
	check(_camera.get_target_pitch() < CameraRig.HOME_PITCH, "R kippt flacher")
	Input.action_press("eb_tilt_down")
	_step(12, 1.0 / 60.0)
	Input.action_release("eb_tilt_down")
	check(_camera.get_target_pitch() > CameraRig.HOME_PITCH - 0.2, "F kippt wieder steiler")
	Input.action_press("eb_rotate_left")
	_step(12, 1.0 / 60.0)
	Input.action_release("eb_rotate_left")
	check_almost_eq(_camera.get_target_yaw(), 0.0, 0.01, "Q dreht zurück")


func test_reset_view_restores_home_state_immediately() -> void:
	_camera.rotate_view(0.8)
	_camera.tilt_view(-0.3)
	_camera.zoom_at(Vector2(640.0, 360.0), 2.0)
	_camera.begin_drag()
	_camera.drag_pan(Vector2(150.0, 60.0), Vector2(1280.0, 720.0))
	_camera.end_drag()
	_step(30)
	_camera.reset_view()
	var expected_y: float = CameraRig.HOME_FOCUS.y + CameraRig.HOME_DISTANCE * sin(CameraRig.HOME_PITCH)
	check_almost_eq(_camera.global_position.y, expected_y, 0.001)
	check_almost_eq(_camera.get_yaw(), CameraRig.HOME_YAW, 0.0001)
	check_almost_eq(_camera.get_pitch(), CameraRig.HOME_PITCH, 0.0001)
	check_almost_eq(_camera.get_focus().x, CameraRig.HOME_FOCUS.x, 0.0001)
	check_almost_eq(_camera.get_target_yaw(), CameraRig.HOME_YAW, 0.0001)
	check_almost_eq(_camera.fov, CameraRig.HOME_FOV, 0.0001)


func test_menu_panorama_and_smooth_transitions() -> void:
	_camera.snap_to_menu()
	check(_camera.is_menu_pose())
	check(not _camera.is_transitioning())
	check(_camera.get_pitch() < 0.02, "Weltraum-Menü blickt leicht nach oben zu den Schiffen")
	check(_camera.global_position.y > 850.0 and _camera.global_position.y < 950.0, "Menü-Kamera steht im Weltraum")
	var yaw_start := _camera.get_yaw()
	_camera._process(4.0)
	check(absf(_camera.get_yaw() - yaw_start) > 0.001, "Menüansicht schwenkt langsam")
	check(absf(_camera.get_yaw() - yaw_start) < 0.2, "Schwenk bleibt dezent")

	# Menü -> Spiel blendet weich über und endet im Standardblick.
	_camera.go_to_gameplay(true)
	check(_camera.is_transitioning())
	_camera._process(0.4)
	check(_camera.is_transitioning(), "Übergang läuft noch")
	check(_camera.get_pitch() > CameraRig.MENU_PITCH and _camera.get_pitch() < CameraRig.HOME_PITCH, "Kamera richtet sich stetig auf")
	check(_camera.global_position.y > CameraRig.HOME_FOCUS.y and _camera.global_position.y < 900.0, "Kamera sinkt aus dem Orbit zur Karte")
	var transitions := [0]
	_camera.transition_finished.connect(func() -> void: transitions[0] += 1)
	_camera.complete_transition()
	check(not _camera.is_transitioning())
	check_eq(transitions[0], 1, "Signal transition_finished wird gesendet")
	check_almost_eq(_camera.get_pitch(), CameraRig.HOME_PITCH, 0.001)
	check_almost_eq(_camera.get_distance(), CameraRig.HOME_DISTANCE, 0.001)
	check_almost_eq(_camera.fov, CameraRig.HOME_FOV, 0.001)
	check_almost_eq(_camera.global_position.y, CameraRig.HOME_FOCUS.y + CameraRig.HOME_DISTANCE * sin(CameraRig.HOME_PITCH), 0.001)

	# Spiel -> Menü ebenfalls weich.
	_camera.go_to_menu(true)
	check(_camera.is_transitioning())
	_camera.complete_transition()
	check(_camera.is_menu_pose())
	check_almost_eq(_camera.get_fov(), CameraRig.MENU_FOV, 0.001)


func test_player_input_cancels_transition() -> void:
	_camera.snap_to_menu()
	_camera.go_to_gameplay(true)
	check(_camera.is_transitioning())
	_camera.begin_drag()
	check(not _camera.is_transitioning(), "Ziehen bricht den Kameraflug ab")
	_camera.end_drag()
