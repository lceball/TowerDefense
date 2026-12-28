extends SceneTree
## Wiederverwendbare Basis für Fenster-QA-Treiber (1920x1080, echtes Fenster).
## Neue QA-Szenarien leiten mit `extends "res://tools/qa/qa_base.gd"` ab und
## überschreiben `run_scenario()`. Helfer: wait_frames, wait_seconds, capture,
## start_battle, set_camera, spawn_enemy_visible, place_standard_towers.
##
## Aufruf über tools/qa/run_qa.ps1 (setzt EB_QA_OUT und temporäre EB_SETTINGS_PATH/
## EB_PROGRESS_PATH). Der Treiber schreibt nur PNGs in EB_QA_OUT.
## Jeder Treiber druckt "QA_SHOT <pfad> <breite>x<hoehe>", "QA_WINDOW ..." und am Ende
## "QA_DONE failures=N out=<ordner>". Exitcode 1 bei Fehlern (z. B. falsche Fenstergröße).

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TOWER_POINTS := [Vector2(-15.0, 2.0), Vector2(-12.0, 2.0), Vector2(-9.0, 2.0), Vector2(-4.0, 0.0), Vector2(-3.0, 2.0), Vector2(-6.0, 2.0)]
const TOWER_TYPES := ["clone_trooper", "clone_heavy", "ahsoka", "anakin", "clone_trooper", "clone_heavy"]

var game: Game = null
var out_dir: String = ""
var failures: Array[String] = []


func _initialize() -> void:
	_boot.call_deferred()


func _boot() -> void:
	await process_frame
	out_dir = OS.get_environment("EB_QA_OUT")
	if out_dir.is_empty():
		out_dir = OS.get_temp_dir().path_join("eb_qa")
	DirAccess.make_dir_recursive_absolute(out_dir)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_position(Vector2i(0, 0))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await process_frame
	game = MAIN_SCENE.instantiate() as Game
	root.add_child(game)
	await wait_frames(3)
	# Fenster und Grafikeinstellungen identisch zu einem echten 1920x1080-Spielstart setzen.
	game.settings.data["graphics"]["display_mode"] = "window"
	game.settings.data["graphics"]["resolution"] = "1920x1080"
	game.settings.data["graphics"]["vsync"] = false
	game.settings.apply(game.settings.data, false)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await wait_frames(2)
	var win_size := DisplayServer.window_get_size()
	print("QA_WINDOW window=%s screen=%s out=%s" % [str(win_size), str(DisplayServer.screen_get_size()), out_dir])
	if win_size != Vector2i(1920, 1080):
		failures.append("Fenstergröße ist %s statt 1920x1080" % str(win_size))
	await run_scenario()
	if game != null and is_instance_valid(game):
		game.queue_free()
	print("QA_DONE failures=%d out=%s" % [failures.size(), out_dir])
	for failure in failures:
		print("QA_FAILURE %s" % failure)
	quit(1 if failures.size() > 0 else 0)


func run_scenario() -> void:
	failures.append("run_scenario() wurde nicht überschrieben")


func expect(condition: bool, message: String) -> void:
	if condition:
		print("QA_CHECK ok %s" % message)
	else:
		failures.append(message)
		print("QA_CHECK FAIL %s" % message)


func wait_frames(count: int) -> void:
	for i in count:
		await process_frame


func wait_seconds(seconds: float) -> void:
	await create_timer(seconds).timeout


## Speichert einen Screenshot des Fensters (1920x1080) und prüft die Bildgröße.
func capture(file_name: String) -> String:
	await wait_frames(2)
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := out_dir.path_join(file_name)
	if image == null:
		failures.append("Screenshot %s: kein Bild" % file_name)
		return path
	if image.get_size() != Vector2i(1920, 1080):
		failures.append("Screenshot %s hat Größe %s statt 1920x1080" % [file_name, str(image.get_size())])
	var err := image.save_png(path)
	if err != OK:
		failures.append("Screenshot %s konnte nicht gespeichert werden (Fehler %d)" % [file_name, err])
		return path
	print("QA_SHOT %s %dx%d" % [path, image.get_size().x, image.get_size().y])
	return path


## Startet einen frischen Kampf ohne Menü, Welle und HUD-Autostart.
func start_battle(show_hud: bool = true) -> void:
	game.start_new_game()
	if game.main_menu != null and game.main_menu.has_method("close_instant"):
		game.main_menu.close_instant()
	if game.camera != null:
		game.camera.snap_to_gameplay()
		game.camera.complete_transition()
	game.wave_manager.set_physics_process(false)
	game._autostart = false
	game.economy.lives = 1000000
	game.hud.visible = show_hud
	Engine.time_scale = 1.0
	await wait_frames(3)


func place_standard_towers(count: int = 6, credits: int = 5000) -> void:
	game.economy.earn(credits)
	for i in mini(count, TOWER_POINTS.size()):
		game.place_tower_at(TOWER_POINTS[i], TOWER_TYPES[i % TOWER_TYPES.size()])


## Verteilt Gegner sichtbar auf dem vorderen Routenabschnitt (bleiben im Kamerabild).
func spawn_visible_enemies(total: int, types: Array = ["stormtrooper"], progress_min: float = 0.05, progress_max: float = 0.45) -> Array:
	var routes := ["main", "south", "north"]
	var spawned: Array = []
	for i in total:
		var route_id: String = str(routes[i % routes.size()])
		var enemy_type: String = str(types[i % types.size()])
		var enemy := game.spawn_enemy(enemy_type, 1, 1.0, 1.0, 0, route_id)
		if enemy == null:
			continue
		var length := game.map.get_route_length(route_id)
		var t := float(i) / float(maxi(1, total - 1))
		enemy.progress = length * lerpf(progress_min, progress_max, t)
		spawned.append(enemy)
	return spawned


func set_camera(yaw: float, pitch: float, distance: float, focus: Vector3, fov: float = -1.0) -> void:
	if game.camera == null:
		return
	var state: Dictionary = game.camera._snapshot()
	state["yaw"] = yaw
	state["pitch"] = pitch
	state["distance"] = distance
	state["focus"] = focus
	if fov > 0.0:
		state["fov"] = fov
	game.camera._set_state(state)
	game.camera._set_targets_from_current()
	await wait_frames(4)
