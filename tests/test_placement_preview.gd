extends TestCase
## Tests der Platzierungsvorschau: Modell, Reichweitenring, Nahkampf-/Mindestreichweite und
## Grün/Rot-Anzeige beim Bauen, Verschwinden über dem HUD und nach dem Abwählen.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const PREVIEW_SCRIPT := preload("res://scripts/entities/placement_preview.gd")
const TEST_SETTINGS_PATH := "user://test_placement_preview_settings.cfg"
const FREE_POINT := Vector2(-15.0, 2.0)
const ROAD_POINT := Vector2(-0.2, -7.2)  # gerades Mittelstück des neuen L1-Hauptwegs

var _game: Game = null


func before_each() -> void:
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)


func after_each() -> void:
	if _game != null:
		root.remove_child(_game)
		_game.free()
		_game = null
	Engine.time_scale = 1.0
	GameSettings.release_actions()
	OS.set_environment("EB_SETTINGS_PATH", "")
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))


func _begin_battle() -> void:
	_game.start_new_game()
	_game.main_menu.close_instant()
	_game.camera.snap_to_gameplay()


func _screen(point: Vector2) -> Vector2:
	return _game.camera.unproject_position(Vector3(point.x, 0.0, point.y))


func _key(keycode: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode as Key
	event.pressed = true
	return event


func test_preview_is_hidden_without_build_selection() -> void:
	_begin_battle()
	var preview := _game.get_placement_preview()
	check_not_null(preview)
	check(not preview.visible, "ohne Baumenü ist keine Vorschau sichtbar")
	_game.update_placement_preview(_screen(FREE_POINT))
	check(not preview.visible, "ohne gewählten Turmtyp bleibt die Vorschau aus")


func test_selecting_tower_shows_ghost_and_range_ring() -> void:
	_begin_battle()
	var preview := _game.get_placement_preview()
	_game.hud.get_card("clone_trooper").pressed.emit()
	check_eq(_game.get_build_type(), "clone_trooper")
	_game.update_placement_preview(_screen(FREE_POINT))
	check(preview.visible, "mit gewähltem Turmtyp erscheint die Vorschau")
	check_eq(preview.get_preview_type(), "clone_trooper")
	check(preview.is_valid_state(), "freie Schneefläche ist gültig")
	check(preview.is_range_ring_visible(), "Reichweitenring ist sichtbar")
	check(not preview.is_min_range_ring_visible(), "Klon-Soldat hat keine Mindestreichweite")
	check_almost_eq(preview.get_range_value(), float(GameData.tower_stats("clone_trooper", 1)["range"]), 0.001)
	check_almost_eq(preview.position.x, FREE_POINT.x, 0.05)
	check_almost_eq(preview.position.z, FREE_POINT.y, 0.05)
	var ghost := preview.get_node_or_null("Ghost")
	check_not_null(ghost, "Vorschaumodell existiert")
	check(ghost.get_child_count() > 0, "Vorschaumodell ist aufgebaut")
	# Schlichter Umriss statt starkem Leuchten: alle Teile nutzen den Umriss-Shader.
	var outline_meshes := 0
	for node in ghost.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.name == "MuzzleFlash":
			check(not mi.visible, "Mündungsfeuer bleibt in der Vorschau aus")
			continue
		var mat := mi.material_override as ShaderMaterial
		check(mat != null, "Vorschauteil %s nutzt ein Umriss-Material" % mi.name)
		check(mat.shader != null and mat.shader.resource_path.ends_with("placement_outline.gdshader"), "Vorschau nutzt den Umriss-Shader")
		outline_meshes += 1
	check(outline_meshes > 0, "Vorschaumodell hat Umriss-Teile")
	var ghost_mat: ShaderMaterial = null
	for node in ghost.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.name != "MuzzleFlash" and mi.material_override is ShaderMaterial:
			ghost_mat = mi.material_override as ShaderMaterial
			break
	check_not_null(ghost_mat)
	check_almost_eq(float(ghost_mat.get_shader_parameter("fill_alpha")), PREVIEW_SCRIPT.GHOST_FILL_ALPHA, 0.001)
	check(float(ghost_mat.get_shader_parameter("fill_alpha")) <= 0.25, "Füllung ist dezent")
	check(float(ghost_mat.get_shader_parameter("rim_alpha")) < 0.95, "Umriss leuchtet nur schlicht")
	check(float(ghost_mat.get_shader_parameter("rim_power")) > 1.0, "Umriss ist ein weicher Rand")
	check(not ghost_mat.shader.code.contains("blend_add"), "kein additives Leuchten im Umriss-Shader")
	var ghost_color: Color = ghost_mat.get_shader_parameter("outline_color")
	check_almost_eq(ghost_color.g, PREVIEW_SCRIPT.VALID_COLOR.g, 0.01, "gültiger Umriss ist grün")

	# Jedi: Die Nahkampfreichweite wird als Mindestreichweite angezeigt.
	_game.hud.get_card("ahsoka").pressed.emit()
	_game.update_placement_preview(_screen(FREE_POINT))
	check_eq(preview.get_preview_type(), "ahsoka")
	check(preview.is_min_range_ring_visible(), "Jedi zeigt ihre Nahkampfreichweite als Mindestreichweite")
	check_almost_eq(preview.get_min_range_value(), GameData.px(78.0), 0.001)


func test_preview_turns_red_on_road_and_green_on_free_snow() -> void:
	_begin_battle()
	var preview := _game.get_placement_preview()
	_game.hud.get_card("clone_trooper").pressed.emit()
	_game.update_placement_preview(_screen(FREE_POINT))
	check(preview.is_valid_state())
	var green: Color = preview.get_range_color()
	check(green.g > green.r, "gültige Fläche zeigt grünen Reichweitenring")
	check(preview.get_status_color() == PREVIEW_SCRIPT.VALID_COLOR)

	_game.update_placement_preview(_screen(ROAD_POINT))
	check(preview.visible, "Vorschau bleibt auf der Straße sichtbar")
	check(not preview.is_valid_state(), "Straße ist gesperrt")
	var red: Color = preview.get_range_color()
	check(red.r > red.g, "gesperrte Fläche zeigt roten Reichweitenring")
	check(preview.get_status_color() == PREVIEW_SCRIPT.INVALID_COLOR)

	_game.update_placement_preview(_screen(Vector2(15.0, 4.0)))
	check(not preview.is_valid_state(), "Echo Base ist gesperrt")


func test_preview_hides_over_hud_and_after_placing_or_cancelling() -> void:
	_begin_battle()
	var preview := _game.get_placement_preview()
	_game.hud.get_card("clone_trooper").pressed.emit()
	var stats_center: Vector2 = _game.hud.get_blocker_rects()[0].get_center()
	_game.update_placement_preview(stats_center)
	check(not preview.visible, "über dem HUD verschwindet die Vorschau")
	_game.update_placement_preview(Vector2(6.0, 6.0))
	check(not preview.visible, "am Himmel verschwindet die Vorschau")

	# Bauen: danach ist die Fläche belegt und die Vorschau wird rot.
	var screen := _screen(FREE_POINT)
	_game.update_placement_preview(screen)
	check(preview.visible and preview.is_valid_state())
	_game._handle_world_click(screen)
	check_eq(_game.towers_root.get_child_count(), 1)
	check_eq(_game.economy.resources, 140)
	check(preview.visible, "nach dem Bauen bleibt die Vorschau für weitere Türme aktiv")
	check(not preview.is_valid_state(), "die belegte Fläche ist jetzt gesperrt")

	# Rechtsklick bricht das Bauen ab und blendet die Vorschau aus.
	_game.hud.get_card("clone_trooper").pressed.emit()  # Bauauswahl aufheben
	check_eq(_game.get_build_type(), "")
	_game.hud.get_card("clone_trooper").pressed.emit()
	_game.update_placement_preview(_screen(Vector2(-12.0, 2.0)))
	check(preview.visible)
	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	right_click.pressed = true
	_game._unhandled_input(right_click)
	check_eq(_game.get_build_type(), "", "Rechtsklick hebt die Bauauswahl auf")
	check(not preview.visible, "Rechtsklick blendet die Vorschau aus")

	# Esc blendet die Vorschau ebenfalls aus.
	_game.hud.get_card("clone_heavy").pressed.emit()
	_game.update_placement_preview(_screen(Vector2(-12.0, 2.0)))
	check(preview.visible)
	_game._unhandled_input(_key(KEY_ESCAPE))
	check_eq(_game.get_build_type(), "")
	check(not preview.visible, "Esc blendet die Vorschau aus")
