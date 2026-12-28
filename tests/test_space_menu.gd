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
	# Begleitschiffe: Consular-Fregatte (Republik) und zwei Gozanti-Kreuzer (Imperium).
	var escorts: Array = backdrop.get_escorts()
	check_eq(escorts.size(), 3, "Drei Begleitschiffe in der Kulisse")
	var escort_kinds: Dictionary = {}
	for escort in escorts:
		var es := escort as Node3D
		escort_kinds[str(es.call("get_kind"))] = true
		check_not_null(es.get_node_or_null("Hull"), "%s hat einen Rumpf" % str(es.name))
		check_not_null(es.get_node_or_null("Windows"), "%s hat Fenster" % str(es.name))
		check_not_null(es.get_node_or_null("Engines"), "%s hat Triebwerke" % str(es.name))
		check(int(es.call("get_engine_count")) >= 3, "%s hat mehrere Triebwerke" % str(es.name))
	check(escort_kinds.has("consular"), "Consular-Fregatte der Republik")
	check(escort_kinds.has("gozanti"), "Gozanti-Kreuzer des Imperiums")
	# Abstürzendes Schiff (verrußte Consular-Fregatte) startet unsichtbar in der Schleife.
	var crash := backdrop.get_crash_ship() as Node3D
	check_not_null(crash, "Abstürzendes Schiff")
	check_not_null(crash.get_node_or_null("Hull"))
	check_not_null(crash.get_node_or_null("Engines"))
	check(not crash.visible, "Abstürzendes Schiff startet unsichtbar")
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
	for escort in backdrop.get_escorts():
		var es := escort as Node3D
		var ehull := es.get_node("Hull") as MeshInstance3D
		var ehull_mat := (ehull.mesh as ArrayMesh).surface_get_material(0) as ShaderMaterial
		check(ehull_mat != null and ehull_mat.shader.resource_path.ends_with("hardsurface_nofog.gdshader"), "%s-Rumpf nutzt das Detail-Material" % str(es.name))
		check(float(ehull_mat.get_shader_parameter("panel_scale")) > 0.0, "%s hat Panzerplatten" % str(es.name))
	var crash := backdrop.get_crash_ship() as Node3D
	var crash_hull := crash.get_node("Hull") as MeshInstance3D
	var crash_mat := (crash_hull.mesh as ArrayMesh).surface_get_material(0) as ShaderMaterial
	check(crash_mat != null and crash_mat.shader.resource_path.ends_with("hardsurface_nofog.gdshader"), "Abstürzendes Schiff nutzt das Detail-Material")
	check(float(crash_mat.get_shader_parameter("grime")) > 0.5, "Abstürzendes Schiff hat eine verrußte Hülle")
	for fighter in backdrop.get_fighters():
		var body := (fighter as Node3D).get_node_or_null("Body") as MeshInstance3D
		check_not_null(body, "Jäger hat einen Rumpf")
		var fighter_mat := (body.mesh as ArrayMesh).surface_get_material(0) as ShaderMaterial
		check(fighter_mat != null and fighter_mat.shader.resource_path.ends_with("hardsurface_nofog.gdshader"), "%s nutzt das Detail-Material" % str(fighter.call("get_kind")))
		check(float(fighter_mat.get_shader_parameter("facet_tint")) > 0.1, "%s hat Facettentöne (Low-Poly-Malstil)" % str(fighter.call("get_kind")))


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
	# Begleitschiffe stehen ebenfalls im Bild der Menü-Kamera.
	for escort in backdrop.get_escorts():
		var es := escort as Node3D
		check(not cam.is_position_behind(es.global_position), "%s liegt vor der Kamera" % str(es.name))
		var endc := _ndc(cam, es.global_position)
		check(absf(endc.x) < 0.85 and absf(endc.y) < 0.85, "%s steht im Bild (%.2f, %.2f)" % [str(es.name), endc.x, endc.y])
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
	var escort0: Node3D = backdrop.get_escorts()[0]
	var escort_pos: Vector3 = escort0.position
	var engine_before: float = float(backdrop.get_engine_emission())
	backdrop._process(1.25)
	check(sd.position.distance_to(sd_pos) > 0.1, "Sternenzerstörer schwebt")
	check(sd.rotation_degrees.distance_to(sd_rot) > 0.05, "Sternenzerstörer neigt sich")
	check(ven.position.distance_to(ven_pos) > 0.05, "Venator bewegt sich")
	check(escort0.position.distance_to(escort_pos) > 0.05, "Begleitschiff bewegt sich")
	check(absf(planet.rotation.y - planet_rot) > 0.001, "Planet dreht sich")
	check(fighters[0].position.distance_to(fighter_pos) > 0.5, "Jäger fliegen")
	check(absf(backdrop.get_engine_emission() - engine_before) > 0.02, "Triebwerke flackern")
	for i in 220:
		backdrop._process(0.1)
	check(backdrop.get_spawned_meteor_total() >= 1, "Sternschnuppen ziehen über den Himmel")
	check(backdrop.get_spawned_laser_total() >= 1, "Laserblitze zwischen den Jägern")
	check(backdrop.get_spawned_turbo_laser_total() >= 1, "Turbolaser zwischen den Großschiffen")
	check(backdrop.get_spawned_flash_total() >= 1, "Einschlags- und Explosionsblitze")
	check(backdrop.get_crash_runs() >= 1, "Abstürzendes Schiff startet")
	check(backdrop.get_crash_explosion_total() >= 1, "Abstürzendes Schiff explodiert am Planeten")
	var crash := backdrop.get_crash_ship() as Node3D
	check(backdrop.is_crash_active() and crash.visible, "Abstürzendes Schiff ist in der Schleife wieder aktiv")
	var crash_pos: Vector3 = crash.position
	for i in 6:
		backdrop._process(0.1)
	check(not backdrop.is_crash_active() or crash.position.distance_to(crash_pos) > 0.5, "Abstürzendes Schiff stürzt weiter")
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


func test_fighters_keep_clear_of_capital_ship_hulls_and_each_other() -> void:
	var backdrop: Node3D = _game.get_space_backdrop()
	var hulls: Array = backdrop.get_ship_hulls()
	check_eq(hulls.size(), 5, "Hüllen von zwei Großschiffen und drei Begleitschiffen erfasst")
	for entry in hulls:
		var hull: AABB = entry["aabb"]
		check(hull.size.x > 40.0 and hull.size.y > 15.0 and hull.size.z > 12.0, "%s: Hülle umfasst Rumpf und Aufbauten (%s)" % [str(entry["name"]), str(hull.size)])
	# Beide Großschiffe taumeln und driften; die Jägerbahnen sind periodisch. Geprüft wird
	# eine lange Zeitachse (150 s in 0,1-s-Schritten) mit den echten, animierten Transformationen.
	var ship_clearance: float = float(backdrop.SHIP_CLEARANCE)
	var fighter_separation: float = float(backdrop.FIGHTER_SEPARATION)
	check(ship_clearance >= 10.0, "Sicherheitsabstand zur Schiffshülle ist großzügig")
	check(fighter_separation >= 10.0, "Mindestabstand zwischen Jägern ist großzügig")
	var min_ship_gap := 1e9
	var min_ship_pair := ""
	var min_fighter_gap := 1e9
	var min_fighter_pair := ""
	var samples := 0
	for step in 1500:
		backdrop._process(0.1)
		samples += 1
		var fighters: Array = backdrop.get_fighters()
		check_eq(fighters.size(), 14, "vierzehn Jäger in vier Staffeln")
		var positions: Array[Vector3] = []
		var names: Array[String] = []
		for fighter in fighters:
			var node := fighter as Node3D
			positions.append(node.global_position)
			names.append("%s (%s)" % [str(node.name), str(node.call("get_kind"))])
		for i in positions.size():
			for entry in hulls:
				var gap: float = float(backdrop.distance_to_ship_hull(entry["ship"], entry["aabb"], positions[i]))
				if gap < min_ship_gap:
					min_ship_gap = gap
					min_ship_pair = "%s ↔ %s" % [names[i], str(entry["name"])]
			for j in range(i + 1, positions.size()):
				var d := positions[i].distance_to(positions[j])
				if d < min_fighter_gap:
					min_fighter_gap = d
					min_fighter_pair = "%s ↔ %s" % [names[i], names[j]]
	check(samples == 1500)
	check(min_ship_gap >= ship_clearance, "Kein Jäger durchdringt eine Großschiff-Hülle: kleinster Abstand %.1f m bei %s (mind. %.1f m)" % [min_ship_gap, min_ship_pair, ship_clearance])
	check(min_fighter_gap >= fighter_separation, "Keine zwei Jäger kollidieren: kleinster Abstand %.1f m bei %s (mind. %.1f m)" % [min_fighter_gap, min_fighter_pair, fighter_separation])
	# Die Staffeln bleiben in getrennten Bereichen: erste TIE-Rotte oben rechts,
	# erste X-Flügler-Staffel unten rechts, zweite TIE-Rotte Mitte links vor dem
	# Planeten, zweite X-Flügler-Staffel als Geleitschutz der Consular-Fregatte.
	var all: Array = backdrop.get_fighters()
	var tie_top: Array[Node3D] = []
	var xwing_low: Array[Node3D] = []
	var tie_mid: Array[Node3D] = []
	var xwing_escort: Array[Node3D] = []
	for i in all.size():
		var node := all[i] as Node3D
		var kind := str(node.call("get_kind"))
		if i < 4:
			check_eq(kind, "tie", "TIE-Rotte oben rechts")
			tie_top.append(node)
		elif i < 7:
			check_eq(kind, "xwing", "X-Flügler-Keil unten rechts")
			xwing_low.append(node)
		elif i < 11:
			check_eq(kind, "tie", "TIE-Rotte Mitte links")
			tie_mid.append(node)
		else:
			check_eq(kind, "xwing", "X-Flügler-Geleitschutz")
			xwing_escort.append(node)
	check_eq(tie_top.size(), 4)
	check_eq(xwing_low.size(), 3)
	check_eq(tie_mid.size(), 4)
	check_eq(xwing_escort.size(), 3)
	var sd: Node3D = backdrop.get_star_destroyer()
	var ven: Node3D = backdrop.get_venator()
	for tie in tie_top:
		check(tie.position.x > sd.position.x + 70.0, "TIE-Jäger patrouillieren rechts neben dem Sternenzerstörer")
		check(tie.position.y > sd.position.y + 4.0, "TIE-Jäger fliegen oberhalb der Rumpfmitte des Sternenzerstörers")
	for xwing in xwing_low:
		check(xwing.position.y < ven.position.y - 40.0, "X-Flügler fliegen deutlich unterhalb des Venators")
		check(xwing.position.x > ven.position.x + 60.0, "X-Flügler bleiben seitlich neben dem Venator")
	for tie in tie_mid:
		check(tie.position.y < ven.position.y - 30.0, "Zweite TIE-Rotte fliegt unterhalb des Venators")
		check(tie.position.x < ven.position.x + 15.0 and tie.position.x > ven.position.x - 90.0, "Zweite TIE-Rotte bleibt im mittleren linken Bildbereich")
	var consular: Node3D = null
	for escort in backdrop.get_escorts():
		if str((escort as Node3D).call("get_kind")) == "consular":
			consular = escort as Node3D
	check_not_null(consular, "Consular-Fregatte vorhanden")
	if consular != null:
		for xwing in xwing_escort:
			check(absf(xwing.position.x - consular.position.x) < 38.0, "X-Flügler begleiten die Consular-Fregatte seitlich")
			check(xwing.position.y < consular.position.y - 15.0, "X-Flügler fliegen unterhalb der Consular-Fregatte")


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
