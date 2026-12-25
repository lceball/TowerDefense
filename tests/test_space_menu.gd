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


func test_space_backdrop_has_flak_and_ice_sparkles() -> void:
	var backdrop: Node3D = _game.get_space_backdrop()
	check_eq(backdrop.get_sparkle_instance_count(), 30, "Eiskristall-Glitzer um den Planeten")
	var sparkles := backdrop.get_node_or_null("IceSparkles") as MultiMeshInstance3D
	check_not_null(sparkles)
	check_eq(sparkles.multimesh.instance_count, 30)
	var t_a: Vector3 = backdrop.get_sparkle_position(0)
	backdrop._process(2.0)
	var t_b: Vector3 = backdrop.get_sparkle_position(0)
	check(t_a.distance_to(t_b) > 0.01, "Eiskristalle treiben um den Planeten")
	check(t_a.distance_to(backdrop.get_planet().position) > 100.0, "Eiskristalle umkreisen den Planeten außerhalb seiner Oberfläche")
	for i in 60:
		backdrop._process(0.1)
	check(backdrop.get_spawned_flak_total() >= 1, "Flak-Blitze zwischen den Schiffen")
	var flak_visible := false
	for i in 30:
		backdrop._process(0.03)
		for child in backdrop.get_children():
			if str(child.name).begins_with("FlakBurst") and (child as MeshInstance3D).visible:
				flak_visible = true
	check(flak_visible, "Flak-Blitze leuchten sichtbar auf")


func test_menu_fighters_stay_separated_from_each_other_and_capital_ships() -> void:
	var cam := _game.camera
	cam.snap_to_menu()
	cam.set_process(false)
	var backdrop: Node3D = _game.get_space_backdrop()
	var ties: Array = []
	var xwings: Array = []
	for f in backdrop.get_fighters():
		if str(f.call("get_kind")) == "tie":
			ties.append(f)
		else:
			xwings.append(f)
	check_eq(ties.size(), 3, "drei TIE-Jäger in geschlossener Formation")
	check_eq(xwings.size(), 3, "drei X-Flügler in geschlossener Formation")
	check_eq(backdrop.get_fighter_count(), 6)
	var problems: Array[String] = []
	var min_pair_ndc := INF
	var min_pair_world := INF
	var tie_lo := Vector2(INF, INF)
	var tie_hi := Vector2(-INF, -INF)
	var xw_lo := Vector2(INF, INF)
	var xw_hi := Vector2(-INF, -INF)
	# 150 s Menu-Zeit in kleinen Schritten (ganze Bahnperioden inklusive).
	for step in 1200:
		backdrop._update_animation(0.125 if step > 0 else 0.0)
		var t := float(step) * 0.125
		var ndcs: Array[Vector2] = []
		var world: Array[Vector3] = []
		for f in backdrop.get_fighters():
			var node := f as Node3D
			var p := node.global_position
			var q := _ndc(cam, p)
			ndcs.append(q)
			world.append(p)
			var kind := str(node.call("get_kind"))
			if cam.is_position_behind(p):
				if problems.size() < 4:
					problems.append("%s hinter der Kamera bei t=%.2f" % [kind, t])
			if kind == "tie":
				tie_lo = Vector2(minf(tie_lo.x, q.x), minf(tie_lo.y, q.y))
				tie_hi = Vector2(maxf(tie_hi.x, q.x), maxf(tie_hi.y, q.y))
				# Freier Himmel über dem Sternenzerstörer: unterhalb der oberen Leiste,
				# rechts der Brücke und mit Abstand zur Menüfläche.
				if q.y < 0.67 or q.y > 0.80 or q.x < -0.19 or q.x > 0.27:
					if problems.size() < 4:
						problems.append("TIE fliegt aus seiner Himmelsbahn (%.3f, %.3f bei t=%.2f)" % [q.x, q.y, t])
			else:
				xw_lo = Vector2(minf(xw_lo.x, q.x), minf(xw_lo.y, q.y))
				xw_hi = Vector2(maxf(xw_hi.x, q.x), maxf(xw_hi.y, q.y))
				# Unter dem Venator, über der Unterkante, mit Abstand zu Text und Menüfläche.
				if q.y > -0.28 or q.y < -0.39 or q.x < -0.28 or q.x > 0.23:
					if problems.size() < 4:
						problems.append("X-Flügler fliegt aus seiner Bahn (%.3f, %.3f bei t=%.2f)" % [q.x, q.y, t])
		for i in world.size():
			for j in range(i + 1, world.size()):
				var d_ndc := ndcs[i].distance_to(ndcs[j])
				min_pair_ndc = minf(min_pair_ndc, d_ndc)
				min_pair_world = minf(min_pair_world, world[i].distance_to(world[j]))
				# Kein Jägerpaar überlappt sich im Bild (Abstand > halbe Jägerbreite mal zwei).
				if d_ndc < 0.115:
					if problems.size() < 4:
						problems.append("Jäger zu dicht beieinander (%.3f bei t=%.2f)" % [d_ndc, t])
				var dx := absf(ndcs[i].x - ndcs[j].x)
				var dy := absf(ndcs[i].y - ndcs[j].y)
				if dx < 0.10 and dy < 0.12:
					if problems.size() < 4:
						problems.append("Jäger überlagern sich im Bild (dx=%.3f dy=%.3f bei t=%.2f)" % [dx, dy, t])
				if world[i].distance_to(world[j]) < 12.0:
					if problems.size() < 4:
						problems.append("Jäger zu dicht im Raum (%.2f m bei t=%.2f)" % [world[i].distance_to(world[j]), t])
	check(problems.is_empty(), "Jäger bleiben getrennt: %s" % "; ".join(problems))
	check(min_pair_ndc > 0.115, "kleinster Bildabstand zweier Jäger: %.3f" % min_pair_ndc)
	check(min_pair_world > 12.0, "kleinster Weltabstand zweier Jäger: %.2f m" % min_pair_world)
	# TIE-Rotte oben (y > 0.67), X-Flügler unten (y < -0.28): getrennte Höhenbänder.
	check(tie_lo.y > 0.67 and tie_hi.y < 0.80, "TIE-Band ndc y[%.3f..%.3f]" % [tie_lo.y, tie_hi.y])
	check(tie_lo.x > -0.19 and tie_hi.x < 0.27, "TIE-Band ndc x[%.3f..%.3f]" % [tie_lo.x, tie_hi.x])
	check(xw_lo.y > -0.39 and xw_hi.y < -0.28, "X-Flügler-Band ndc y[%.3f..%.3f]" % [xw_lo.y, xw_hi.y])
	check(xw_lo.x > -0.28 and xw_hi.x < 0.23, "X-Flügler-Band ndc x[%.3f..%.3f]" % [xw_lo.x, xw_hi.x])
	check(xw_hi.y + 0.05 < -0.16, "X-Flügler bleiben unter dem Venator (ndc y <= -0.16)")
	check(tie_lo.x - 0.06 > -0.33, "TIE-Rotte bleibt rechts der Brücke (ndc x -0.33)")
	check(tie_hi.x + 0.06 < 0.35, "TIE-Rotte bleibt links der Menüfläche (ndc x 0.35)")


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
