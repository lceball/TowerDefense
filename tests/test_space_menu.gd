extends TestCase
## Tests des Weltraum-Hauptbildschirms: Kulisse mit Sternenzerstörer, Venator und
## Eisplanet, Himmel im Sternenmodus, Kamera-Bildausschnitt und Umschaltung beim
## Start einer Schlacht.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_space_menu_settings.cfg"

var _game: Game


func before_each() -> void:
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)


func after_each() -> void:
	root.remove_child(_game)
	_game.free()
	Engine.time_scale = 1.0
	Engine.max_fps = 0
	GameSettings.release_actions()
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	OS.set_environment("EB_SETTINGS_PATH", "")


func _ndc(camera: Camera3D, point: Vector3) -> Vector2:
	var local := camera.global_transform.affine_inverse() * point
	var half_h := tan(deg_to_rad(camera.fov) * 0.5) * (-local.z)
	var aspect := 16.0 / 9.0
	return Vector2(local.x / (half_h * aspect), local.y / half_h)


func test_game_is_named_star_fight() -> void:
	check_eq(str(ProjectSettings.get_setting("application/config/name")), "Star Fight")


func test_space_backdrop_has_star_destroyer_venator_planet_and_stars() -> void:
	var backdrop: Node3D = _game.get_space_backdrop()
	check_not_null(backdrop)
	check(backdrop.visible, "Kulisse ist im Hauptmenü sichtbar")
	check(_game.is_space_menu())
	var sd := backdrop.get_node_or_null("MenuStarDestroyer")
	check_not_null(sd, "Imperialer Sternenzerstörer")
	check_not_null(sd.get_node_or_null("Hull"))
	check_not_null(sd.get_node_or_null("Engines"))
	var venator := backdrop.get_node_or_null("MenuVenator")
	check_not_null(venator, "Venator-Sternenzerstörer")
	check_not_null(venator.get_node_or_null("Hull"))
	check_not_null(venator.get_node_or_null("Superstructure"))
	check_not_null(venator.get_node_or_null("Stripes"))
	check_not_null(venator.get_node_or_null("Windows"))
	check_not_null(venator.get_node_or_null("Engines"))
	var engines := venator.get_node("Engines")
	check(engines.get_child_count() >= 4, "Venator hat mehrere Triebwerke")
	var planet := backdrop.get_node_or_null("IcePlanet") as MeshInstance3D
	check_not_null(planet, "Eisplanet")
	check(planet.material_override is ShaderMaterial)
	var env := _game.get_node("WorldEnvironment") as HothEnvironment
	check(env.is_space_mode())
	var sky_mat := env.get_sky_material()
	check_almost_eq(float(sky_mat.get_shader_parameter("space_mode")), 1.0, 0.001, "Himmel zeigt Sternenfeld")
	check(sky_mat.shader.resource_path.ends_with("hoth_sky.gdshader"))
	check(not _game.snow.visible, "Kein Schneefall im Weltraum")
	var env_res := env.environment
	check(env_res.fog_enabled and env_res.fog_density > 0.0)


func test_space_ships_use_detailed_hull_materials() -> void:
	var backdrop: Node3D = _game.get_space_backdrop()
	var venator := backdrop.get_node("MenuVenator") as Node3D
	var hull := venator.get_node("Hull") as MeshInstance3D
	var hull_mat := (hull.mesh as ArrayMesh).surface_get_material(0) as ShaderMaterial
	check(hull_mat != null and hull_mat.shader.resource_path.ends_with("hardsurface_nofog.gdshader"), "Venator-Rumpf nutzt das Detail-Material")
	check(float(hull_mat.get_shader_parameter("panel_scale")) > 0.0, "Venator-Rumpf hat Panzerplatten")
	var stripes := venator.get_node("Stripes") as MeshInstance3D
	var stripe_mat := (stripes.mesh as ArrayMesh).surface_get_material(0) as ShaderMaterial
	check(stripe_mat != null and stripe_mat.shader.resource_path.ends_with("hardsurface_nofog.gdshader"), "Venator-Markierungen nutzen das Detail-Material")
	for fighter in backdrop.get_fighters():
		var body := (fighter as Node3D).get_node_or_null("Body") as MeshInstance3D
		check_not_null(body, "Jäger hat einen Rumpf")
		var fighter_mat := (body.mesh as ArrayMesh).surface_get_material(0) as ShaderMaterial
		check(fighter_mat != null and fighter_mat.shader.resource_path.ends_with("hardsurface_nofog.gdshader"), "%s nutzt das Detail-Material" % str(fighter.call("get_kind")))


func test_space_ships_and_planet_are_framed_by_menu_camera() -> void:
	var cam := _game.camera
	cam.complete_transition()
	var backdrop: Node3D = _game.get_space_backdrop()
	for ship_path in ["MenuStarDestroyer", "MenuVenator"]:
		var ship := backdrop.get_node(ship_path) as Node3D
		var center := ship.global_position
		check(not cam.is_position_behind(center), "%s liegt vor der Kamera" % ship_path)
		var ndc := _ndc(cam, center)
		check(absf(ndc.x) < 0.75 and absf(ndc.y) < 0.75, "%s steht im Bild (%.2f, %.2f)" % [ship_path, ndc.x, ndc.y])
		# Nase und Heck liegen deutlich getrennt im Bild.
		var nose := ship.global_transform * Vector3(110.0, 0.0, 0.0)
		var tail := ship.global_transform * Vector3(-110.0, 0.0, 0.0)
		check(not cam.is_position_behind(nose) and not cam.is_position_behind(tail))
		var span := _ndc(cam, nose).distance_to(_ndc(cam, tail))
		check(span > 0.18, "%s ist groß genug im Bild (Spannweite %.2f)" % [ship_path, span])
	var planet := backdrop.get_node("IcePlanet") as MeshInstance3D
	check(not cam.is_position_behind(planet.global_position))
	var pndc := _ndc(cam, planet.global_position)
	check(absf(pndc.x) < 1.2 and absf(pndc.y) < 1.3, "Planet liegt im Blickfeld (%.2f, %.2f)" % [pndc.x, pndc.y])


func test_space_scene_is_animated_with_fighters_meteors_and_lasers() -> void:
	var backdrop: Node3D = _game.get_space_backdrop()
	var fighters: Array = backdrop.get_fighters()
	check(backdrop.get_fighter_count() >= 4, "Jäger-Staffeln im Weltraum")
	var kinds: Dictionary = {}
	for fighter in fighters:
		var kind: String = str(fighter.call("get_kind"))
		kinds[kind] = true
		check(int(fighter.call("get_engine_count")) >= 1, "%s hat Triebwerke" % kind)
	check(kinds.has("tie"), "Imperiale TIE-Jäger")
	check(kinds.has("xwing"), "Rebellen-X-Flügler")
	var sd: Node3D = backdrop.get_star_destroyer()
	var ven: Node3D = backdrop.get_venator()
	var planet: MeshInstance3D = backdrop.get_planet()
	var sd_pos: Vector3 = sd.position
	var sd_rot: Vector3 = sd.rotation_degrees
	var ven_pos: Vector3 = ven.position
	var planet_rot: float = planet.rotation.y
	var fighter0: Node3D = fighters[0]
	var fighter_pos: Vector3 = fighter0.position
	var engine_before: float = float(backdrop.get_engine_emission())
	backdrop._process(1.25)
	check(sd.position.distance_to(sd_pos) > 0.1, "Sternenzerstörer schwebt")
	check(sd.rotation_degrees.distance_to(sd_rot) > 0.05, "Sternenzerstörer neigt sich")
	check(ven.position.distance_to(ven_pos) > 0.05, "Venator bewegt sich")
	check(absf(planet.rotation.y - planet_rot) > 0.001, "Planet dreht sich")
	check(fighters[0].position.distance_to(fighter_pos) > 0.5, "Jäger fliegen")
	check(absf(backdrop.get_engine_emission() - engine_before) > 0.02, "Triebwerke flackern")
	for i in 150:
		backdrop._process(0.1)
	check(backdrop.get_spawned_meteor_total() >= 1, "Sternschnuppen ziehen über den Himmel")
	check(backdrop.get_spawned_laser_total() >= 1, "Laserblitze zwischen den Jägern")
	# Auch nach längerer Zeit bleiben Schiffe und Planet im Bild der Menü-Kamera.
	var cam := _game.camera
	for i in 40:
		backdrop._process(0.5)
		cam._process(0.5)
	check(not cam.is_position_behind(sd.global_position))
	var sd_ndc := _ndc(cam, sd.global_position)
	check(absf(sd_ndc.x) < 0.9 and absf(sd_ndc.y) < 0.9, "Sternenzerstörer bleibt im Bild (%.2f, %.2f)" % [sd_ndc.x, sd_ndc.y])
	check(not cam.is_position_behind(ven.global_position))
	var ven_ndc := _ndc(cam, ven.global_position)
	check(absf(ven_ndc.x) < 0.9 and absf(ven_ndc.y) < 0.9, "Venator bleibt im Bild (%.2f, %.2f)" % [ven_ndc.x, ven_ndc.y])
	check(not cam.is_position_behind(planet.global_position), "Planet bleibt vor der Kamera")


func test_starting_a_battle_leaves_space_and_shows_snow_again() -> void:
	var env := _game.get_node("WorldEnvironment") as HothEnvironment
	_game.start_new_game()
	_game.main_menu.close_instant()
	check(not _game.get_space_backdrop().visible, "Kulisse verschwindet im Spiel")
	check(not _game.is_space_menu())
	check(not env.is_space_mode())
	check_almost_eq(float(env.get_sky_material().get_shader_parameter("space_mode")), 0.0, 0.001)
	check(_game.snow.visible, "Auf Hoth schneit es wieder")
	check(_game.sun.shadow_enabled)
	_game.camera.complete_transition()
	var sun_to_light := _game.sun.global_transform.basis.z.normalized()
	check(sun_to_light.dot(HothEnvironment.SUN_DIRECTION.normalized()) > 0.99, "Hoth-Sonnenlicht ist wiederhergestellt")
	_game._return_to_menu()
	check(_game.get_space_backdrop().visible, "Zurück im Hauptmenü erscheint der Weltraum")
	check(env.is_space_mode())
	check_almost_eq(float(env.get_sky_material().get_shader_parameter("space_mode")), 1.0, 0.001)
	check(not _game.snow.visible)
