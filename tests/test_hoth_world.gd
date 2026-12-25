extends TestCase
## Tests der Hoth-Welt (Schritt 3): Terrain, Instancing, Echo Base, Sternenzerstörer,
## Himmel/Sonne/SSAO, Partikel, Snowspeeder, Leuchtfeuer und Einstellungen.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_hoth_world_settings.cfg"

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


func _begin_battle() -> void:
	_game.start_new_game()
	_game.main_menu.close_instant()


# --- Welt und Spielvertrag -----------------------------------------------------

func test_world_keeps_path_without_fixed_spots_and_flat_ground() -> void:
	var map := _game.map
	check_not_null(map)
	check_eq(map.get_spawn_position(), HothWorld.WAYPOINTS[0], "Startpunkt bleibt am linken Pfadeingang")
	check(map.path.curve.get_baked_length() > 40.0)
	check(not map.has_node("Spots"), "die sechs festen Bauplätze sind entfernt")
	check(not ("build_spots" in map), "die Karte verwaltet keine Bauplätze mehr")
	var terrain := map.get_terrain()
	check_not_null(terrain)
	# Spielfeld und Echo Base stehen auf ebenem Boden (y = 0).
	for point in [Vector2(0.0, 0.0), Vector2(-12.0, 2.0), Vector2(10.0, -8.0), Vector2(5.0, 9.0)]:
		check_almost_eq(terrain.height_at(point.x, point.y), 0.0, 0.0001, "Spielfeld ist ebener Schnee")
	check_almost_eq(terrain.height_at(0.0, 0.0), 0.0, 0.0001)
	check_almost_eq(terrain.height_at(20.0, 6.0), 0.0, 0.0001, "Echo-Base-Bereich ist eben")
	# Außerhalb des Spielfelds steigt das Gelände zu Schneewehen und Hügeln an.
	check(terrain.height_at(-75.0, 0.0) > 2.0, "Hügel außerhalb des Spielfelds")
	check(terrain.height_at(0.0, 70.0) > 2.0, "Hügel südlich")
	check(terrain.height_at(-26.0, 22.0) < 2.5, "sanfte Schwelle direkt am Spielfeld (Kamera bleibt frei)")
	# Der Pfad liegt auf der Höhe, auf der die Gegner laufen (PATH_Y = 0.08) nahe am Boden.
	for point in HothWorld.WAYPOINTS:
		check_almost_eq(terrain.height_at(point.x, point.z), 0.0, 0.0001)


func test_terrain_has_mountains_drifts_rocks_and_ice_clusters() -> void:
	var terrain := _game.map.get_terrain()
	check_not_null(terrain.get_node_or_null("SnowTerrain"))
	check_not_null(terrain.get_node_or_null("MountainRing"))
	var snow_mesh := terrain.get_node("SnowTerrain") as MeshInstance3D
	check(snow_mesh.mesh is ArrayMesh)
	check(snow_mesh.mesh.surface_get_material(0) is ShaderMaterial, "Schnee nutzt das Hoth-Schnee-Shader")
	var mountain := terrain.get_node("MountainRing") as MeshInstance3D
	var mountain_verts := (mountain.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	check(mountain_verts.size() > 1500, "Eisgebirgsring hat genügend Geometrie")
	var max_mountain_y := -INF
	var min_radius := INF
	for v in mountain_verts:
		max_mountain_y = maxf(max_mountain_y, v.y)
		min_radius = minf(min_radius, Vector2(v.x - HothTerrain.BASIN_CENTER.x, v.z - HothTerrain.BASIN_CENTER.y).length())
	check(max_mountain_y > 25.0, "Eisberge ragen deutlich auf")
	check(min_radius < 100.0, "Gebirgsring beginnt am Beckenrand")

	check(terrain.get_drift_instance_count() >= 45, "viele Schneeverwehungen")
	check(terrain.get_rock_instance_count() >= 50, "viele Schneefelsen")
	check(terrain.get_shard_instance_count() >= 60, "viele Eissplitter")

	var drifts := terrain.get_node("SnowDrifts") as MultiMeshInstance3D
	check_not_null(drifts)
	check_eq(drifts.multimesh.instance_count, terrain.get_drift_instance_count())
	check_not_null(drifts.multimesh.mesh)
	check(drifts.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "Verwehungen werfen weiche Schatten")
	var rocks := terrain.get_node("SnowRocks") as MultiMeshInstance3D
	check_eq(rocks.multimesh.instance_count, terrain.get_rock_instance_count())
	check(rocks.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	check(rocks.visibility_range_end > 0.0, "Felsen nutzen Sichtweiten-LOD")
	var ice := terrain.get_node("IceClusters") as MultiMeshInstance3D
	check_eq(ice.multimesh.instance_count, terrain.get_shard_instance_count())
	check(ice.multimesh.mesh.surface_get_material(0) is ShaderMaterial, "Eis nutzt das Eis-Shader")
	check(ice.visibility_range_end > 0.0, "Eissplitter nutzen Sichtweiten-LOD")
	# MultiMesh: alle drei Requisitengruppen kommen mit je einem Zeichenaufruf aus.
	check(drifts.multimesh.instance_count > 40 and rocks.multimesh.instance_count > 50, "Instancing aktiv")


# --- Echo Base ------------------------------------------------------------------

func test_echo_base_has_generator_radar_dish_flag_and_sign() -> void:
	var base := _game.map.get_echo_base()
	check_not_null(base)
	check_almost_eq(base.global_position.x, HothWorld.ECHO_BASE_POSITION.x, 0.001)
	check_not_null(base.get_generator_node(), "Schildgenerator vorhanden")
	check_not_null(base.get_node_or_null("RadarAssembly/RadarPivot/DishRig/RadarDish"), "Radarschüssel vorhanden")
	check_not_null(base.get_node_or_null("SmallRadar"), "zweite kleine Schüssel vorhanden")
	check_not_null(base.get_node_or_null("AntennaMast/Beacon"), "Antennenmast mit Warnlicht")
	check_not_null(base.get_node_or_null("GeneratorYard"), "Generatorenhof")
	var flag := base.get_flag_mesh()
	check_not_null(flag, "Fahne vorhanden")
	check(flag.mesh is ArrayMesh)
	check(flag.material_override is ShaderMaterial, "Fahne weht im Fahnen-Shader")
	var sign_label := base.get_node_or_null("BaseSign") as Label3D
	check_not_null(sign_label)
	check_eq(sign_label.text, "ECHO BASE")
	var mesh_count := 0
	for child in base.get_children():
		if child is MeshInstance3D or child is Node3D:
			mesh_count += 1
	check(mesh_count >= 20, "Echo Base besteht aus vielen Bauteilen")


func test_echo_base_animates_radar_generator_and_beacon() -> void:
	var base := _game.map.get_echo_base()
	var pivot := base.get_radar_pivot()
	check_not_null(pivot)
	var yaw_before := pivot.rotation.y
	base._process(0.5)
	base._process(0.5)
	check(absf(pivot.rotation.y - yaw_before) > 0.3, "Radarschüssel dreht sich")
	var gen := base.get_generator_node()
	check_not_null(gen)
	var glow_mesh := gen.get_node("GenCoil0") as MeshInstance3D
	var glow_mat := glow_mesh.material_override as StandardMaterial3D
	var energy_a := glow_mat.emission_energy_multiplier
	base._process(0.35)
	var energy_b := glow_mat.emission_energy_multiplier
	check(absf(energy_a - energy_b) > 0.05, "Schildgenerator pulsiert")
	var beacon := base.get_node("AntennaMast/Beacon") as MeshInstance3D
	var beacon_mat := beacon.material_override as StandardMaterial3D
	var beacon_a := beacon_mat.emission_energy_multiplier
	base._process(0.3)
	var beacon_b := beacon_mat.emission_energy_multiplier
	check(absf(beacon_a - beacon_b) > 0.1, "Warnlicht blinkt")


# --- Himmel, Sonne, Beleuchtung ---------------------------------------------------

func test_sun_disc_is_visible_in_default_gameplay_view() -> void:
	_begin_battle()
	_game.camera.complete_transition()
	var env_node := _game.get_node("WorldEnvironment") as HothEnvironment
	var sun_dir: Vector3 = env_node.get_sky_material().get_shader_parameter("sun_dir")
	var cam := _game.camera
	var point := cam.global_position + sun_dir * 500.0
	check(not cam.is_position_behind(point), "Sonne liegt vor der Kamera")
	var local := cam.global_transform.affine_inverse() * point
	check(local.z < 0.0)
	var half_h := tan(deg_to_rad(cam.fov) * 0.5) * (-local.z)
	var aspect := 16.0 / 9.0
	var ndc_x: float = local.x / (half_h * aspect)
	var ndc_y: float = local.y / half_h
	check(ndc_x > 0.05 and ndc_x < 0.75, "Sonne steht rechts der Bildmitte im freien Himmel")
	check(ndc_y > 0.55 and ndc_y < 0.97, "Sonne steht oben im Bild und ist vollständig sichtbar")
	# Der Gebirgspass senkt Hügel und Ring in Sonnenrichtung ab.
	var terrain := _game.map.get_terrain()
	var ref := HothTerrain.SUN_VIEW_REF
	var az := HothTerrain.SUN_AZIMUTH
	var pass_h := terrain.height_at(ref.x + sin(az) * 118.0, ref.y - cos(az) * 118.0)
	var side_h := terrain.height_at(ref.x - sin(0.34) * 118.0, ref.y - cos(0.34) * 118.0)
	check(pass_h < side_h * 0.45, "Gelände im Sonnenpass ist deutlich niedriger als daneben")


func test_sky_sun_shadows_ssao_and_fog_are_configured() -> void:
	_begin_battle()
	var env_node := _game.get_node("WorldEnvironment") as HothEnvironment
	check_not_null(env_node)
	var env := env_node.environment
	check_not_null(env)
	check_eq(env.background_mode, Environment.BG_SKY)
	check(env.sky != null)
	var sky_mat := env.sky.sky_material as ShaderMaterial
	check_not_null(sky_mat)
	check(sky_mat.shader.resource_path.ends_with("hoth_sky.gdshader"))
	var sun_dir: Vector3 = sky_mat.get_shader_parameter("sun_dir")
	check_almost_eq(sun_dir.length(), 1.0, 0.001, "Sonnenrichtung ist normiert")
	check(sun_dir.z < -0.9 and sun_dir.x > 0.2, "Sichtbare Sonne steht im Norden, leicht rechts")
	check(sun_dir.y > 0.05 and sun_dir.y < 0.12, "Sichtbare Sonne steht tief über dem Horizont im Gebirgspass")
	check(not env.ssao_enabled, "SSAO ist im Standard (Hoch) für die Leistung aus")
	check(env.ssao_radius > 0.5 and env.ssao_intensity > 0.5, "SSAO-Parameter sind vorbereitet")
	check(not env.ssil_enabled, "SSIL ist im Standard (Hoch) für die Leistung aus")
	check(env.glow_enabled)
	check(env.fog_enabled)
	check(env.fog_density > 0.0)
	check(env.tonemap_mode == Environment.TONE_MAPPER_ACES)

	var sun := _game.sun
	check_not_null(sun)
	check(sun.shadow_enabled, "Sonne wirft Schatten")
	check(sun.light_energy > 1.2)
	check_eq(sun.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)
	check(sun.directional_shadow_max_distance >= 80.0)
	check(sun.shadow_blur > 1.0, "weiche Schatten")
	var sun_to_light := sun.global_transform.basis.z.normalized()
	check(sun_to_light.dot(HothEnvironment.SUN_DIRECTION.normalized()) > 0.99, "Lichtrichtung folgt der Sonnenrichtung")
	check(sun_to_light.y > sun_dir.y + 0.2 and sun_to_light.x > 0.1, "Licht steht höher als die Scheibe, gleiche Seite")
	var fill := _game.get_node_or_null("SkyFill") as DirectionalLight3D
	check_not_null(fill, "kühles Fülllicht")
	check(not fill.shadow_enabled)
	check(fill.light_energy > 0.2 and fill.light_color.b > fill.light_color.r)


func test_star_destroyer_is_a_detailed_3d_silhouette_in_the_sky() -> void:
	var ship := _game.map.get_star_destroyer()
	check_not_null(ship)
	var dist := ship.global_position.length()
	check(dist > 400.0, "Sternenzerstörer steht weit im Hintergrund")
	check(ship.global_position.y > 40.0, "am Himmel über dem Horizont")
	check_not_null(ship.get_node_or_null("Hull"))
	check_not_null(ship.get_node_or_null("Superstructure"))
	check_not_null(ship.get_node_or_null("Greebles"))
	check_not_null(ship.get_node_or_null("Windows"))
	check_not_null(ship.get_node_or_null("Engines"))
	var engines := ship.get_node("Engines")
	check(engines.get_child_count() >= 3, "drei Triebwerke")
	var hull := ship.get_node("Hull") as MeshInstance3D
	var hull_mesh := hull.mesh as ArrayMesh
	var verts := hull_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	check(verts.size() > 120, "Rumpf besteht aus mehreren Facetten")
	var hull_mat := hull_mesh.surface_get_material(0) as ShaderMaterial
	check_not_null(hull_mat)
	check(hull_mat.shader.resource_path.ends_with("hardsurface_nofog.gdshader"), "Rumpf nutzt das Detail-Material ohne Dunst")
	# Die Nase zeigt quer über den Himmel (nicht direkt auf die Kamera).
	var nose_dir := ship.global_transform.basis.x.normalized()
	check(absf(nose_dir.x) > 0.6, "Schiff liegt quer im Himmel")


# --- Straße, Snowspeeder, Himmelsgefecht, Partikel -------------------------------

func test_new_road_speeders_and_sky_battle_bring_the_map_to_life() -> void:
	_begin_battle()
	var map := _game.map
	var visual := map.get_node_or_null("PathVisual")
	check_not_null(visual)
	# Die neue Straße besteht nur aus Fahrbahn und zwei flachen Schneewällen.
	check_not_null(visual.get_node_or_null("IceRoad"))
	check_not_null(visual.get_node_or_null("SnowBank-1"))
	check_not_null(visual.get_node_or_null("SnowBank+1"))
	check_eq(visual.get_child_count(), 3, "keine Laternen, Pfosten oder losen Brocken mehr an der Straße")
	for gone in ["GuidePosts", "GuidePostLights", "RoadMarkings", "PathRocks", "RoadIceChunks", "IceSheen", "EdgeLine-1", "EdgeLine+1", "StartRoad", "ApronRoad"]:
		check(visual.get_node_or_null(gone) == null, "alter Straßenrand %s ist entfernt" % gone)
	for gone in ["Beacons", "EntryPosts"]:
		check(map.get_node_or_null(gone) == null, "Laternen %s sind entfernt" % gone)
	var road := visual.get_node("IceRoad") as MeshInstance3D
	var road_mat := road.material_override as ShaderMaterial
	check_not_null(road_mat, "Straße nutzt das neue Straßen-Shader")
	check_not_null(road_mat.shader)
	check(road_mat.shader.resource_path.ends_with("hoth_road.gdshader"))
	check_almost_eq(float(road_mat.get_shader_parameter("road_width")), HothWorld.ROAD_HALF_WIDTH * 2.0, 0.01, "Straßenbreite für die Shader-Muster")
	check(road_mat.shader.code.contains("glow_cyan") and road_mat.shader.code.contains("EMISSION"), "Straße hat eingelassene Lichtbänder")
	var road_arrays := (road.mesh as ArrayMesh).surface_get_arrays(0)
	check(road_arrays[Mesh.ARRAY_TEX_UV] != null, "Straße hat UV-Koordinaten für die Textur")
	var cl_preview := map.road_centerline_2d()
	var road_verts := road_arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	check(road_verts.size() > cl_preview.size() * 12, "Fahrbahn ist quergewölbt aus mehreren Längsstreifen")
	# Die Fahrbahn läuft als ein Stück vom Gletschertor bis an das Hangartor.
	var min_x := INF
	var max_x := -INF
	for v in road_verts:
		min_x = minf(min_x, v.x)
		max_x = maxf(max_x, v.x)
	check(min_x <= HothWorld.GLACIER_GATE_ROAD_END_X + 0.15, "Fahrbahn reicht bis in das Gletschertor")
	check(max_x >= HothWorld.ROAD_END_X - 0.15, "Fahrbahn reicht bis an das Hangartor")
	for bank_name in ["SnowBank-1", "SnowBank+1"]:
		var bank := visual.get_node(bank_name) as MeshInstance3D
		var bank_arrays := (bank.mesh as ArrayMesh).surface_get_arrays(0)
		check(bank_arrays[Mesh.ARRAY_COLOR] != null, "%s hat Vertexfarben" % bank_name)
		check(bank_arrays[Mesh.ARRAY_TEX_UV] != null, "%s hat UVs" % bank_name)
		check(bank.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		# Flache Wälle: niedriger als 0,25 m, damit neben der Straße frei gebaut werden kann.
		var bank_verts := bank_arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var bank_max_y := -INF
		for bv in bank_verts:
			bank_max_y = maxf(bank_max_y, bv.y)
		check(bank_max_y < 0.25, "%s bleibt flach" % bank_name)
	check(visual.get_node("SnowBank+1").material_override is ShaderMaterial, "Schneewälle nutzen das Schnee-Detail-Material")
	# Runde Ecken: Die Mittellinie meidet die scharfen Wegpunkte deutlich und läuft
	# in einem Bogen um jede Innenecke.
	var centerline := map.road_centerline_2d()
	check(centerline.size() > HothWorld.WAYPOINTS.size() + 30, "dichte, runde Kurvenpunkte")
	for i in range(1, HothWorld.WAYPOINTS.size() - 1):
		var corner := Vector2(HothWorld.WAYPOINTS[i].x, HothWorld.WAYPOINTS[i].z)
		var nearest := INF
		for p in centerline:
			nearest = minf(nearest, p.distance_to(corner))
		check(nearest > 0.6, "Innenecke %d ist rund statt spitz" % i)
		check(nearest < HothWorld.ROAD_CORNER_RADIUS + 0.1, "Kurve bleibt kompakt")
	# Der Gegnerpfad folgt derselben gerundeten Linie.
	var curve_pts := map.path.curve.get_baked_points()
	var curve_nearest := INF
	var c0 := Vector2(HothWorld.WAYPOINTS[1].x, HothWorld.WAYPOINTS[1].z)
	for cp in curve_pts:
		curve_nearest = minf(curve_nearest, Vector2(cp.x, cp.z).distance_to(c0))
	check(curve_nearest > 0.6, "Gegner laufen um die runde Ecke, nicht über den scharfen Punkt")
	# Die Darstellungslinie der Straße reicht durchgehend bis an beide Tore.
	var visual_line := map.road_visual_centerline_2d()
	check(visual_line[0].x <= HothWorld.GLACIER_GATE_ROAD_END_X + 0.01, "Straße beginnt am Gletschertor")
	check(visual_line[visual_line.size() - 1].x >= HothWorld.ROAD_END_X - 0.01, "Straße endet am Hangartor")

	check_eq(map.speeders.size(), 2, "zwei Snowspeeder kreisen")
	var s1 := map.speeders[0]
	var p_before := s1.global_position
	s1._process(1.0)
	check(s1.global_position.distance_to(p_before) > 1.0, "Snowspeeder bewegen sich")
	check(s1.global_position.y > 8.0, "Snowspeeder fliegen über der Karte")

	# Fernes Gefecht am Himmel: Leuchtspuren und Flak-Blitze erscheinen und bewegen sich.
	var battle := map.get_sky_battle_node()
	check_not_null(battle)
	check_eq(map.get_tracer_count(), 6, "sechs Leuchtspuren im Pool")
	for i in 160:
		map._process(0.05)
	check(map.get_spawned_tracer_total() >= 1, "Leuchtspuren ziehen über den Himmel")
	check(map.get_spawned_flak_total() >= 1, "Flak-Blitze leuchten am Himmel")
	var visible_battle := 0
	for i in 40:
		map._process(0.03)
		for child in battle.get_children():
			if (child as MeshInstance3D).visible:
				visible_battle += 1
	check(visible_battle > 0, "Gefecht am Himmel ist sichtbar")
	# Im Weltraum-Hauptmenü bleibt das Himmelsgefecht der Hoth-Karte aus.
	map.set_decor_space_mode(true)
	check(not battle.visible)
	map.set_decor_space_mode(false)
	check(battle.visible)


func _pick(panel: SettingsPanel, key: String, value: Variant) -> void:
	var select := panel.get_select(key)
	var values: Array = select.get_meta("values")
	var index := values.find(value)
	select.select(index)
	select.item_selected.emit(index)


func test_weather_particles_follow_snow_and_quality_settings() -> void:
	var weather := _game.map.get_weather()
	check_not_null(weather)
	var snow := weather.get_snow_particles()
	var dust := weather.get_dust_particles()
	check_not_null(snow)
	check_not_null(dust)
	check_eq(weather.get_active_snow_count(), 400, "Normal: 400 Schneeflocken in 3D")
	check(snow.emitting and snow.visible)
	check(weather.get_active_dust_count() > 0, "feiner Eiskristallstaub")
	check(dust.emitting and dust.visible)
	check(snow.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Niedriges Schneefegen dicht über dem Boden gehört zur lebendigen Szene.
	var spindrift := weather.get_spindrift_particles()
	check_not_null(spindrift)
	check(weather.get_active_spindrift_count() > 0, "Schneefegen über dem Boden ist aktiv")
	check(spindrift.emitting and spindrift.visible)
	check(spindrift.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Einstellung Schneefall "Aus": keine 3D-Partikel mehr.
	_game.open_settings()
	var panel := _game.settings_panel
	_pick(panel, "snow", "off")
	panel.press_apply()
	check_eq(_game.settings.data["graphics"]["quality"], "custom", "Einzeländerung -> Benutzerdefiniert")
	check_eq(weather.get_active_snow_count(), 0)
	check(not snow.visible and not snow.emitting)
	check(not dust.visible)
	check_eq(weather.get_active_spindrift_count(), 0, "auch das Schneefegen bleibt aus")
	check(not spindrift.visible and not spindrift.emitting)
	check_eq(_game.snow.get_flake_count(), 0, "auch das 2D-Overlay bleibt aus")

	# Grafikprofil Niedrig: weniger Schnee, kein SSAO, niedrige Schatten (2 Stufen, 56 m).
	_game.open_settings()
	panel = _game.settings_panel
	_pick(panel, "quality", "low")
	panel.press_apply()
	check_eq(_game.settings.data["graphics"]["quality"], "low")
	check_eq(_game.settings.data["graphics"]["snow"], "low", "Profil Niedrig setzt auch den Schneefall")
	check_eq(weather.get_active_snow_count(), 83, "3D-Schnee Wenig (150) mal Faktor 0,55 bei niedriger Umgebungsqualität")
	check_eq(_game.snow.get_flake_count(), 30)
	check(snow.visible and snow.emitting)
	var env := (_game.get_node("WorldEnvironment") as HothEnvironment).environment
	check(not env.ssao_enabled, "Niedrige Qualität schaltet SSAO aus")
	check(_game.sun.shadow_enabled, "Niedrige Schatten bleiben aktiv, nur günstiger")
	check_eq(_game.sun.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)
	check_almost_eq(_game.sun.directional_shadow_max_distance, 56.0, 0.1)
	check(env.glow_enabled)

	# Schnee einzeln auf Normal erhöhen (bleibt bei Umgebungsdetail Niedrig) -> Benutzerdefiniert.
	_game.open_settings()
	panel = _game.settings_panel
	_pick(panel, "snow", "normal")
	check_eq(panel.get_select("quality").selected, 5, "Auswahl zeigt Benutzerdefiniert")
	panel.press_apply()
	check_eq(_game.settings.data["graphics"]["quality"], "custom")
	check_eq(weather.get_active_snow_count(), 220, "Normal (400) mal Faktor 0,55 bei niedriger Umgebungsqualität")
	check_eq(_game.snow.get_flake_count(), 72, "Overlay: 130 mal Faktor 0,55")

	# Zurück auf Hoch: SSAO aus, Schatten Hoch (4 Stufen, 95 m), volle Partikelmenge.
	_game.open_settings()
	panel = _game.settings_panel
	_pick(panel, "quality", "high")
	panel.press_apply()
	check_eq(_game.settings.data["graphics"]["quality"], "high")
	check(not env.ssao_enabled, "Hoch lässt SSAO standardmäßig aus")
	check(_game.sun.shadow_enabled)
	check_eq(_game.sun.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)
	check_almost_eq(_game.sun.directional_shadow_max_distance, 95.0, 0.1)
	check_eq(weather.get_active_snow_count(), 400)
	check_eq(_game.snow.get_flake_count(), 130)


func test_individual_graphics_options_apply_and_switch_quality_to_custom() -> void:
	_begin_battle()
	var env := (_game.get_node("WorldEnvironment") as HothEnvironment).environment
	var vp := _game.get_viewport()
	# SSAO einzeln auf Hoch → Qualität wird Benutzerdefiniert.
	_game.open_settings()
	var panel := _game.settings_panel
	_pick(panel, "ssao", "high")
	check_eq(_game.settings.data["graphics"]["quality"], "high", "Vorschau speichert nicht")
	panel.press_apply()
	check_eq(_game.settings.data["graphics"]["quality"], "custom")
	check_eq(_game.settings.data["graphics"]["ssao"], "high")
	check(env.ssao_enabled, "SSAO lässt sich einzeln einschalten")
	check_almost_eq(env.ssao_radius, 1.7, 0.001)
	check_almost_eq(env.ssao_intensity, 2.1, 0.001)
	# Leuchteffekte einzeln ausschalten.
	_game.open_settings()
	panel = _game.settings_panel
	_pick(panel, "glow", false)
	panel.press_apply()
	check(not env.glow_enabled, "Glow lässt sich einzeln ausschalten")
	check(env.ssao_enabled, "andere Einzeloptionen bleiben erhalten")
	# Voreinstellung Hoch stellt Einzelwerte und Effekte wieder her.
	_game.open_settings()
	panel = _game.settings_panel
	_pick(panel, "quality", "high")
	panel.press_apply()
	check_eq(_game.settings.data["graphics"]["quality"], "high")
	check_eq(_game.settings.data["graphics"]["ssao"], "off")
	check_eq(_game.settings.data["graphics"]["glow"], true)
	check(env.glow_enabled and not env.ssao_enabled)
	# MSAA 4×, 50 % 3D-Auflösung, Schatten aus → Benutzerdefiniert.
	_game.open_settings()
	panel = _game.settings_panel
	_pick(panel, "aa", "msaa4")
	_pick(panel, "scaling", 0.5)
	_pick(panel, "shadows", "off")
	check_eq(panel.get_select("quality").selected, 5, "Abweichende Einzeloption zeigt Benutzerdefiniert")
	check(not panel.get_quality_hint_text().is_empty(), "Hinweis erklärt die Stufe")
	panel.press_apply()
	check_eq(vp.msaa_3d, Viewport.MSAA_4X, "MSAA 4× wird angewendet")
	check_eq(vp.screen_space_aa, Viewport.SCREEN_SPACE_AA_DISABLED, "FXAA ist bei MSAA aus")
	check(not vp.use_taa, "TAA ist aus")
	check_almost_eq(vp.scaling_3d_scale, 0.5, 0.001, "3D-Auflösung 50 %")
	check(not _game.sun.shadow_enabled, "Schatten aus")
	check_eq(str(_game.settings.data["graphics"]["quality"]), "custom")
	# FXAA einzeln einschalten (MSAA aus), Schatten Mittel, FSR 2.2, 85 %, Nebel Niedrig, Aniso-Texturen.
	_game.open_settings()
	panel = _game.settings_panel
	_pick(panel, "aa", "fxaa")
	_pick(panel, "shadows", "medium")
	_pick(panel, "scaling_mode", "fsr2")
	_pick(panel, "scaling", 0.85)
	_pick(panel, "fog", "low")
	panel.press_apply()
	check_eq(vp.msaa_3d, Viewport.MSAA_DISABLED, "FXAA schaltet MSAA aus")
	check_eq(vp.screen_space_aa, Viewport.SCREEN_SPACE_AA_FXAA)
	check_eq(vp.scaling_3d_mode, Viewport.SCALING_3D_MODE_FSR2, "FSR 2.2 als Skalierungsmodus")
	check_almost_eq(vp.scaling_3d_scale, 0.85, 0.001)
	check(_game.sun.shadow_enabled)
	check_eq(_game.sun.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)
	check_almost_eq(_game.sun.directional_shadow_max_distance, 74.0, 0.1, "Mittlere Schattenstufe reicht 74 m")
	check_almost_eq(env.fog_density, 0.0007, 0.00001, "Nebel Niedrig ist dünner")
	var filter_level: String = str(_game.settings.data["graphics"]["texture_filter"])
	check_eq(filter_level, "trilinear")
	_pick(panel, "texture_filter", "aniso")
	# TAA löst FXAA/MSAA ab.
	_game.open_settings()
	panel = _game.settings_panel
	_pick(panel, "aa", "taa")
	panel.press_apply()
	check(vp.use_taa, "TAA wird über Viewport.use_taa aktiviert")
	check_eq(vp.screen_space_aa, Viewport.SCREEN_SPACE_AA_DISABLED, "TAA und FXAA schließen sich aus")
	check_eq(vp.msaa_3d, Viewport.MSAA_DISABLED, "TAA und MSAA schließen sich aus")
	check_eq(str(_game.settings.data["graphics"]["quality"]), "custom")
	# SSAO-Qualitätsstufen ändern echte Parameter.
	_game.open_settings()
	panel = _game.settings_panel
	_pick(panel, "ssao", "low")
	panel.press_apply()
	check(env.ssao_enabled)
	check_almost_eq(env.ssao_radius, 1.2, 0.001, "SSAO Niedrig: kleinerer Radius")
	check_almost_eq(env.ssao_intensity, 1.4, 0.001)
	_game.open_settings()
	panel = _game.settings_panel
	_pick(panel, "ssao", "ultra")
	panel.press_apply()
	check_almost_eq(env.ssao_radius, 1.9, 0.001, "SSAO Ultra: größerer Radius")
	check_almost_eq(env.ssao_intensity, 2.3, 0.001)
	# Nebel Aus.
	_game.open_settings()
	panel = _game.settings_panel
	_pick(panel, "fog", "off")
	panel.press_apply()
	check(not env.fog_enabled, "Nebel Aus deaktiviert den Dunst")


# --- Zusammenspiel mit dem Spiel ------------------------------------------------

func test_battle_starts_with_camera_zoom_to_gameplay_and_world_stays_interactive() -> void:
	check(_game.camera.is_menu_pose(), "Hauptmenü zeigt die Panoramapose")
	_begin_battle()
	check(_game.camera.is_transitioning(), "Beim Start fliegt die Kamera in den Standardblick")
	_game.camera.complete_transition()
	check_almost_eq(_game.camera.global_position.y, CameraRig.HOME_FOCUS.y + CameraRig.HOME_DISTANCE * sin(CameraRig.HOME_PITCH), 0.01)
	_game.hud.get_card("clone_trooper").pressed.emit()
	check(_game.place_tower_at(Vector2(-15.0, 2.0), "clone_trooper"), "Bauen funktioniert auf der Hoth-Welt")
	check_eq(_game.towers_root.get_child_count(), 1)
	check_eq(_game.economy.resources, 140)
	# Rückkehr ins Hauptmenü fährt die Panoramakamera wieder an.
	_game._return_to_menu()
	check(_game.camera.is_menu_pose())
	check(_game.camera.is_transitioning() or _game.camera.global_position.y < 15.0)


func test_world_and_base_surfaces_use_detailed_procedural_materials() -> void:
	_begin_battle()
	var terrain := _game.map.get_terrain()
	var mountain := terrain.get_node("MountainRing") as MeshInstance3D
	var mountain_mat := mountain.mesh.surface_get_material(0) as ShaderMaterial
	check(mountain_mat != null and mountain_mat.shader.resource_path.ends_with("hardsurface.gdshader"), "Gebirge nutzt das Detail-Material")
	check(float(mountain_mat.get_shader_parameter("strata")) > 0.1, "Gebirge hat Gesteinsschichten")
	var rocks := terrain.get_node("SnowRocks") as MultiMeshInstance3D
	var rock_mat := rocks.multimesh.mesh.surface_get_material(0) as ShaderMaterial
	check(rock_mat != null and rock_mat.shader.resource_path.ends_with("hardsurface.gdshader"), "Felsen nutzen das Detail-Material")
	check(float(rock_mat.get_shader_parameter("strata")) > 0.1, "Felsen haben Risse und Schichtung")
	var drifts := terrain.get_node("SnowDrifts") as MultiMeshInstance3D
	check(drifts.multimesh.mesh.material is ShaderMaterial, "Schneewehen nutzen das Schnee-Detail-Material")
	var base := _game.map.get_echo_base()
	var block := base.get_node("MainBlock") as MeshInstance3D
	var block_mat := block.material_override as ShaderMaterial
	check(block_mat != null and block_mat.shader.resource_path.ends_with("hardsurface.gdshader"), "Echo Base nutzt das Beton-Detail-Material")
	check(float(block_mat.get_shader_parameter("panel_scale")) > 0.0, "Betonwände haben Schalungsfugen")
	var crate := base.get_node("CrateC") as MeshInstance3D
	var crate_mat := crate.material_override as ShaderMaterial
	check(crate_mat != null and crate_mat.get_shader_parameter("strata") != null, "Holzkisten nutzen das Holz-Detail-Material")
	var rails := _game.map.get_node("PathVisual/SnowBank+1") as MeshInstance3D
	check(rails.material_override is ShaderMaterial, "Schneewälle nutzen das Schnee-Detail-Material")
	var road := _game.map.get_node("PathVisual/IceRoad") as MeshInstance3D
	check(road.material_override is ShaderMaterial, "Eisstraße nutzt das Straßen-Shader")
	# Neben der Straße stehen keine Laternen oder Leuchtfeuer mehr.
	for gone in ["PathVisual/GuidePosts", "PathVisual/GuidePostLights", "Beacons", "EntryPosts"]:
		check(_game.map.get_node_or_null(gone) == null, "%s ist entfernt" % gone)
	var ship := _game.map.get_star_destroyer()
	var dome := ship.get_node("ShieldDomeL") as MeshInstance3D
	var dome_mat := dome.material_override as ShaderMaterial
	check(dome_mat != null and dome_mat.shader.resource_path.ends_with("hardsurface_nofog.gdshader"), "Schildkuppeln nutzen das Rumpf-Detail-Material")
