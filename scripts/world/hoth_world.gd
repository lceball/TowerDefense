class_name HothWorld
extends Node3D
const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
## Hoth-Welt: Schneeterrain, Eisgipfel, Pfad als Schneerinne, Leuchtfeuer,
## Echo Base, Sternenzerstörer, Snowspeeder und atmosphärische Partikel.
## Pfad und Wegpunkte bleiben dieselben wie in Schritt 1/2, damit die Gegnerlogik
## unverändert funktioniert. Türme werden frei auf dem Spielfeld platziert.

const PATH_Y := 0.08
const PATH_WIDTH := 1.8
## Tangentenabstand der runden Straßenecken (Meter).
const ROAD_CORNER_RADIUS := 2.0
const ROAD_ARC_STEPS := 10
const ROAD_SHADER := preload("res://shaders/hoth_road.gdshader")
const ROAD_DRIFT_SHADER := preload("res://shaders/hoth_road_drift.gdshader")
const WAYPOINTS: Array[Vector3] = [
	Vector3(-15.5, PATH_Y, -3.5),
	Vector3(-7.0, PATH_Y, -3.5),
	Vector3(-7.0, PATH_Y, 3.5),
	Vector3(0.0, PATH_Y, 3.5),
	Vector3(0.0, PATH_Y, -3.5),
	Vector3(7.0, PATH_Y, -3.5),
	Vector3(7.0, PATH_Y, 3.5),
	Vector3(13.2, PATH_Y, 3.5),
]
## Phase 2: Nordrinne (nördlich, stärker gewunden, längerer Weg; Späher bevorzugen sie).
const NORTH_WAYPOINTS: Array[Vector3] = [
	Vector3(-15.5, PATH_Y, -8.5),
	Vector3(-11.5, PATH_Y, -8.5),
	Vector3(-11.5, PATH_Y, -5.6),
	Vector3(-5.5, PATH_Y, -5.6),
	Vector3(-5.5, PATH_Y, -9.8),
	Vector3(0.5, PATH_Y, -9.8),
	Vector3(0.5, PATH_Y, -6.0),
	Vector3(5.5, PATH_Y, -6.0),
	Vector3(5.5, PATH_Y, -9.4),
	Vector3(11.0, PATH_Y, -9.4),
	Vector3(11.0, PATH_Y, 3.5),
	Vector3(13.2, PATH_Y, 3.5),
]
## Phase 2: Südschneise (südlicher Außenbogen, gemischte Gruppen/Schildträger).
const SOUTH_WAYPOINTS: Array[Vector3] = [
	Vector3(-15.5, PATH_Y, 8.5),
	Vector3(-12.5, PATH_Y, 8.5),
	Vector3(-12.5, PATH_Y, 10.5),
	Vector3(-7.0, PATH_Y, 10.5),
	Vector3(-7.0, PATH_Y, 6.4),
	Vector3(-1.5, PATH_Y, 6.4),
	Vector3(-1.5, PATH_Y, 10.3),
	Vector3(4.0, PATH_Y, 10.3),
	Vector3(4.0, PATH_Y, 6.2),
	Vector3(8.5, PATH_Y, 6.2),
	Vector3(8.5, PATH_Y, 9.8),
	Vector3(11.0, PATH_Y, 9.8),
	Vector3(11.0, PATH_Y, 3.5),
	Vector3(13.2, PATH_Y, 3.5),
]
## Treffpunkt der Nebenrouten mit dem Hauptweg kurz vor Basis/Hangartor.
const ROUTE_MERGE_POINT := Vector2(11.0, 3.5)
const ECHO_BASE_POSITION := Vector3(14.4, 0.0, 3.5)
const ECHO_BASE_SCALE := 0.9
## Gletschertor am Pfadbeginn (links) und Hangartor am Pfadende (rechts).
const GLACIER_GATE_X := -17.45
const GLACIER_GATE_CAVE_X := -18.6
const GLACIER_GATE_ROAD_END_X := -17.9
const HANGAR_GATE_X := 13.42
const STAR_DESTROYER_POSITION := Vector3(430.0, 150.0, -760.0)
const STAR_DESTROYER_ROTATION := Vector3(4.0, 190.0, -18.0)

const BEACON_CYAN := Color(0.35, 0.78, 1.0)
const BEACON_AMBER := Color(1.0, 0.65, 0.34)

@onready var path: Path3D = $Path
## Eigene Path3D-Nodes der Nebenrouten (werden in _ready ergänzt, keine Szenenänderung).
var path_north: Path3D = null
var path_south: Path3D = null
var route_visuals: RouteVisuals = null
var event_visuals: EventVisuals = null

var terrain: HothTerrain
var echo_base: EchoBase
var star_destroyer: StarDestroyer
var weather: HothWeather
var speeders: Array[SkySpeeder] = []

var _beacons: Array[Dictionary] = []
var _entry_lights: Array[Dictionary] = []
var _time := 0.0
## Aktives Level und dynamische Levelgeometrie (sechs Hoth-Karten).
var level_id: String = HothLevels.DEFAULT_LEVEL_ID
var _level_def: Dictionary = {}
var _route_waypoints: Dictionary = {}
var _route_paths: Dictionary = {}
var _path_visual: Node3D = null
var _beacons_root: Node3D = null
var _entry_root: Node3D = null
var _gate_root: Node3D = null
var _hangar_root: Node3D = null
var _theme_root: LevelThemes = null
var _terminals_root: RouteTerminals = null
var _built_level: String = ""
const LEVEL_THEMES := preload("res://scripts/world/level_themes.gd")
## Dekorationssichtweite: Sichtweite für ferne Kulisse je Stufe (0 = unbegrenzt).
const DECOR_RANGES := {"low": 340.0, "medium": 560.0, "high": 0.0, "ultra": 0.0}
var _decor_level: String = "high"
var _decor_space_mode: bool = false
var _decor_nodes_updated: int = 0


func _ready() -> void:
	_ensure_route_paths()
	_level_def = HothLevels.get_level(level_id)
	_build_star_destroyer()
	_build_speeders()
	_build_weather()
	_build_event_visuals()
	_built_level = ""
	_apply_level_geometry()


func _process(delta: float) -> void:
	_time += delta
	_pulse_lights(_beacons)
	_pulse_lights(_entry_lights)


## Wendet ein Hoth-Level vollständig an: Routen, Fahrbahn, Gelände, Basis, Theme,
## Beleuchtung. Vorhandene Path3D-Knoten bleiben erhalten (stabile Referenzen für den
## Gegner-Pool); Kurven und Visuals werden neu aufgebaut.
func apply_level(new_level_id: String) -> void:
	var resolved := new_level_id if HothLevels.has_level(new_level_id) else HothLevels.DEFAULT_LEVEL_ID
	if resolved == _built_level:
		return
	level_id = resolved
	_level_def = HothLevels.get_level(level_id)
	_apply_level_geometry()


func get_level_theme() -> Dictionary:
	return _level_def.get("theme", {})


func get_level_def() -> Dictionary:
	return _level_def


func _apply_level_geometry() -> void:
	_built_level = level_id
	_route_waypoints.clear()
	var defs: Dictionary = _level_def.get("routes", {})
	for rid in RouteData.ORDER:
		var src: Array = (defs.get(rid, {}) as Dictionary).get("waypoints", [])
		var typed: Array[Vector3] = []
		for p in src:
			typed.append(p)
		if typed.size() >= 2:
			_route_waypoints[rid] = typed
	if not _route_waypoints.has(RouteData.MAIN):
		var fallback: Array[Vector3] = WAYPOINTS.duplicate()
		_route_waypoints[RouteData.MAIN] = fallback
	_free_node(_path_visual)
	_path_visual = null
	_free_node(route_visuals)
	route_visuals = null
	_free_node(_theme_root)
	_theme_root = null
	_build_path_curve()
	_build_route_curves()
	_build_path_visual()
	_build_route_visuals()
	_free_node(_beacons_root)
	_beacons_root = null
	_free_node(_entry_root)
	_entry_root = null
	_beacons.clear()
	_entry_lights.clear()
	_build_beacons()
	_build_entry_posts()
	_build_terrain()
	_build_echo_base()
	_apply_gates()
	_build_route_terminals()
	_build_level_theme()
	_apply_level_atmosphere()
	clear_route_alerts()
	apply_decor_range(_decor_level, _decor_space_mode)


func _free_node(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.free()


func _apply_gates() -> void:
	if level_id == "echo_base":
		if _gate_root == null:
			_build_glacier_gate()
		if _hangar_root == null:
			_build_hangar_gate()
	else:
		_free_node(_gate_root)
		_gate_root = null
		_free_node(_hangar_root)
		_hangar_root = null


## Baut die themenbezogenen Start- und Endportale aller Routen (Level 1 nutzt
## weiterhin GlacierGate/HangarGate).
func _build_route_terminals() -> void:
	_free_node(_terminals_root)
	_terminals_root = null
	_terminals_root = RouteTerminals.new()
	_terminals_root.name = "RouteTerminals"
	add_child(_terminals_root)
	_terminals_root.build(self)


func _build_level_theme() -> void:
	_theme_root = LevelThemes.new()
	_theme_root.name = "LevelTheme"
	add_child(_theme_root)
	_theme_root.build(_level_def)


func _apply_level_atmosphere() -> void:
	var theme: Dictionary = _level_def.get("theme", {})
	var env := get_environment()
	if env != null and env.environment != null:
		env.environment.fog_density = clampf(float(theme.get("fog_density", 0.0045)) * 0.42, 0.001, 0.0035)
	var sun := get_node_or_null("../Sun") as DirectionalLight3D
	if sun != null:
		sun.light_color = theme.get("sun_color", HothEnvironment.SUN_COLOR)
		sun.light_energy = float(theme.get("sun_energy", 1.15)) * 1.8
	var weather_node := get_node_or_null("../HothWeather") as HothWeather
	if weather_node != null:
		weather_node.set_storm(false)


func _ensure_route_paths() -> void:
	if path_north == null:
		path_north = Path3D.new()
		path_north.name = "PathNorth"
		add_child(path_north)
	if path_south == null:
		path_south = Path3D.new()
		path_south.name = "PathSouth"
		add_child(path_south)
	_route_paths = {"main": path, "north": path_north, "south": path_south}


# --- Phase 2: Angriffsrouten ----------------------------------------------------------------

func get_route_path(route_id: String) -> Path3D:
	var norm := RouteData.normalize(route_id)
	var node: Path3D = _route_paths.get(norm, path) as Path3D
	return node if node != null else path


func get_route_waypoints(route_id: String) -> Array[Vector3]:
	var norm := RouteData.normalize(route_id)
	var out: Array[Vector3] = []
	var src: Array = _route_waypoints.get(norm, _route_waypoints.get(RouteData.MAIN, WAYPOINTS))
	for p in src:
		out.append(p)
	return out


func _waypoints_2d(waypoints: Array[Vector3]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for point in waypoints:
		out.append(Vector2(point.x, point.z))
	return out


## Mittellinie einer Route (XZ) mit runden Ecken; Hauptweg unverändert.
func route_centerline_2d(route_id: String) -> Array[Vector2]:
	return HothGeometry.round_polyline(_waypoints_2d(get_route_waypoints(route_id)), ROAD_CORNER_RADIUS, ROAD_ARC_STEPS)


func _build_route_curves() -> void:
	# Nicht aktive Nebenrouten leeren, damit keine alte Kurve weiterverwendet wird.
	for inactive_id in [RouteData.NORTH, RouteData.SOUTH]:
		if not RouteData.ORDER.has(inactive_id):
			var stale: Variant = _route_paths.get(inactive_id, null)
			if stale is Path3D:
				(stale as Path3D).curve = null
	for route_id in RouteData.ORDER:
		if route_id == RouteData.MAIN:
			continue
		var route_path := get_route_path(route_id)
		if route_path == null:
			continue
		var curve := Curve3D.new()
		for point in route_centerline_2d(route_id):
			curve.add_point(Vector3(point.x, PATH_Y, point.y))
		route_path.curve = curve


func _build_route_visuals() -> void:
	route_visuals = RouteVisuals.new()
	route_visuals.name = "RouteVisuals"
	add_child(route_visuals)
	route_visuals.build(self)


func _build_event_visuals() -> void:
	event_visuals = EventVisuals.new()
	event_visuals.name = "EventVisuals"
	add_child(event_visuals)


func get_route_length(route_id: String) -> float:
	var route_path := get_route_path(route_id)
	if route_path == null or route_path.curve == null:
		return 0.0
	return route_path.curve.get_baked_length()


## Wegpunkte (XZ) einer Route (Eckpunkte für Platzierungsregeln).
func route_points_2d(route_id: String) -> Array[Vector2]:
	if RouteData.normalize(route_id) == RouteData.MAIN:
		return path_points_2d()
	return _waypoints_2d(get_route_waypoints(route_id))


## Alle Streckenführungen (Hauptweg + Nebenrouten) für die Platzierungsprüfung.
func all_route_points_2d() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for route_id in RouteData.ORDER:
		out.append_array(route_points_2d(route_id))
	return out


func get_route_start(route_id: String) -> Vector3:
	var waypoints := get_route_waypoints(route_id)
	return waypoints[0] if not waypoints.is_empty() else Vector3(-17.2, PATH_Y, -8.2)


## Startposition (3D) für einen Gegner auf der angegebenen Route.
func spawn_position_for_route(route_id: String) -> Vector3:
	return get_route_start(route_id)


## Markiert gefährdete Routen für die Wellenvorschau (count = Gegnerzahl, 0 = aus).
func set_route_alert(route_id: String, count: int) -> void:
	if route_visuals != null:
		route_visuals.set_alert(route_id, count)
	if RouteData.normalize(route_id) == RouteData.MAIN:
		# Hauptweg: vorhandene Leuchtfeuer pulsieren stärker, wenn er stark belastet ist.
		var boost := 0.0
		if count >= 13:
			boost = 0.9
		elif count >= 6:
			boost = 0.5
		elif count >= 1:
			boost = 0.25
		for entry in _beacons:
			entry["energy"] = 2.2 + boost
		for entry in _entry_lights:
			entry["energy"] = 2.2 + boost


func set_route_alerts(counts: Dictionary) -> void:
	for route_id in RouteData.ORDER:
		set_route_alert(route_id, int(counts.get(route_id, 0)))


func clear_route_alerts() -> void:
	for route_id in RouteData.ORDER:
		set_route_alert(route_id, 0)


# --- Phase 2: Dynamische Ereignis-Visuals ----------------------------------------------

## Schwerer Schneesturm: verstärkter Schneefall/Wind und trübere Sicht.
func set_blizzard(active: bool) -> void:
	if weather != null:
		weather.set_storm(active)
	var env := get_environment()
	if env != null:
		env.set_blizzard(active)


func is_blizzard() -> bool:
	return weather != null and weather.is_storm()


func play_supply_ship(duration: float) -> void:
	if event_visuals != null:
		event_visuals.play_supply(duration)


func stop_supply_ship(instant: bool = false) -> void:
	if event_visuals != null:
		event_visuals.stop_supply(instant)


func is_supply_ship_active() -> bool:
	return event_visuals != null and event_visuals.is_supply_active()


func get_supply_ship_node() -> Node3D:
	return event_visuals.get_supply_ship_node() if event_visuals != null else null


func play_ice_zone(zone: Dictionary, radius: float) -> void:
	if event_visuals != null:
		event_visuals.play_ice(zone, radius)


func stop_ice_zone() -> void:
	if event_visuals != null:
		event_visuals.stop_ice()


func is_ice_zone_active() -> bool:
	return event_visuals != null and event_visuals.is_ice_active()


func get_ice_zone_center() -> Vector2:
	return event_visuals.get_ice_center() if event_visuals != null else Vector2.ZERO


## Setzt alle Ereignis-Visuals in den Ruhezustand zurück (Neustart/Menü).
func reset_dynamic_events() -> void:
	set_blizzard(false)
	if event_visuals != null:
		event_visuals.reset()
	clear_route_alerts()


func _pulse_lights(lights: Array[Dictionary]) -> void:
	for entry in lights:
		var mat: StandardMaterial3D = entry["material"]
		var phase: float = entry["phase"]
		var base_energy: float = entry["energy"]
		mat.emission_energy_multiplier = base_energy + 0.55 * sin(_time * 2.7 + phase)


func get_spawn_position() -> Vector3:
	return get_route_start(RouteData.MAIN)


func get_echo_base() -> EchoBase:
	return echo_base


func get_star_destroyer() -> StarDestroyer:
	return star_destroyer


func get_terrain() -> HothTerrain:
	return terrain


func get_weather() -> HothWeather:
	return weather


func get_environment() -> HothEnvironment:
	return get_node_or_null("../WorldEnvironment") as HothEnvironment


func get_beacon_count() -> int:
	return _beacons.size()


## Wendet die Grafikwerte (Profil/Einzeloptionen, Schneefall, Effekte) auf Partikel,
## Beleuchtung und Dekorationssichtweite an.
func apply_graphics(graphics: Dictionary, high_contrast: bool = false) -> void:
	var effective := GameSettings.effective_graphics(graphics)
	if weather != null:
		weather.apply_settings(str(effective["snow"]), str(effective["env_detail"]))
	var env := get_environment()
	if env != null:
		env.apply_graphics(effective, high_contrast)
	apply_decor_range(str(effective["decor"]), _decor_space_mode)


## Dekorationssichtweite: ferne Kulisse (Sternenzerstörer) wird bei niedrigen Stufen
## früher ausgeblendet. Im Weltraum-Hauptmenü bleibt sie immer vollständig sichtbar.
func apply_decor_range(decor_level: String, space_mode: bool = false) -> void:
	_decor_level = decor_level
	_decor_space_mode = space_mode
	var range_end := 0.0
	if not space_mode:
		range_end = float(DECOR_RANGES.get(decor_level, 0.0))
	var count := 0
	if star_destroyer != null:
		count += _set_decor_range_recursive(star_destroyer, range_end)
	_decor_nodes_updated = count


func set_decor_space_mode(space_mode: bool) -> void:
	apply_decor_range(_decor_level, space_mode)


func get_decor_range_nodes_updated() -> int:
	return _decor_nodes_updated


func _set_decor_range_recursive(node: Node, range_end: float) -> int:
	var count := 0
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).visibility_range_end = range_end
		count += 1
	for child in node.get_children():
		count += _set_decor_range_recursive(child, range_end)
	return count


## Wendet Umgebungsdetails und Schneefall auf die Atmosphäre an.
func apply_quality(quality: String, snow_level: String) -> void:
	if weather != null:
		var env_detail := quality if quality in GameSettings.ENV_DETAIL_LEVELS else "high"
		weather.apply_settings(snow_level, env_detail)
	var env := get_environment()
	if env != null:
		env.apply_quality(quality)


## Mittellinie der Straße mit runden Ecken (XZ). Gegner folgen derselben Linie.
func road_centerline_2d() -> Array[Vector2]:
	var corners: Array[Vector2] = _waypoints_2d(get_route_waypoints(RouteData.MAIN))
	return HothGeometry.round_polyline(corners, ROAD_CORNER_RADIUS, ROAD_ARC_STEPS)


func _build_path_curve() -> void:
	var curve := Curve3D.new()
	for point in road_centerline_2d():
		curve.add_point(Vector3(point.x, PATH_Y, point.y))
	path.curve = curve


func path_points_2d() -> Array[Vector2]:
	return _waypoints_2d(get_route_waypoints(RouteData.MAIN))


# --- Pfad als Schneerinne -------------------------------------------------------

func _path_material(color: Color, roughness: float, metallic: float = 0.05, rim: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = roughness
	mat.metallic = metallic
	mat.metallic_specular = 0.55
	if rim > 0.0:
		mat.rim_enabled = true
		mat.rim = rim
		mat.rim_tint = 0.5
	return mat


func _add_path_mesh(parent: Node3D, node_name: String, mesh: ArrayMesh, material: Material, cast_shadow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _build_path_visual() -> void:
	var root := Node3D.new()
	root.name = "PathVisual"
	add_child(root)
	_path_visual = root
	if level_id != "echo_base":
		# Level 2–6: Hauptstraße mit eigenem Stilprofil und Anschlussstücken bis in
		# die Start-/Endportale (Level 1 behält GlacierGate/HangarGate und Aprons).
		var styled_pts := RouteRoadBuilder.styled_points(self, RouteData.MAIN)
		var main_style := RouteStyleData.style_of_route(RouteData.MAIN)
		RouteRoadBuilder.build(root, styled_pts, main_style, RouteData.route_color(RouteData.MAIN), true)
		return
	# Dichte, stetige Mittellinie mit runden 90°-Ecken: Straße, Wälle, Markierungen,
	# Pfosten und Felsen folgen alle derselben Linie.
	var pts := road_centerline_2d()

	# Neue Fahrbahn: quergewölbtes Band aus blauweißem Packeis mit Relief, klar
	# geschnittenen Fahrspuren, Schneepolstern und Rissen (Straßen-Shader).
	var road_mat := ShaderMaterial.new()
	road_mat.shader = ROAD_SHADER
	road_mat.set_shader_parameter("road_width", 1.96)
	_add_path_mesh(root, "IceRoad", HothGeometry.build_road_camber(pts, 0.98, 0.036, 0.020), road_mat)
	# Dünner, windverwehter Schneeschleier über der Fahrbahn.
	var drift_mat := ShaderMaterial.new()
	drift_mat.shader = ROAD_DRIFT_SHADER
	drift_mat.render_priority = 1
	_add_path_mesh(root, "IceSheen", HothGeometry.build_road_strip(pts, 0.86, 0.0, 0.060), drift_mat)
	# Glänzende vereiste Ränder als klare Kante zwischen Fahrbahn und Schneewall.
	var edge_col := Color(0.74, 0.88, 0.99)
	var edge_mat := SurfaceLibrary.create("ice_trim", {"base_color": edge_col})
	for side in [-1.0, 1.0]:
		_add_path_mesh(root, "EdgeLine%+.0f" % side, HothGeometry.build_road_strip(pts, 0.032, float(side) * 0.885, 0.041), edge_mat)
	# Scharf geschobene Schneewälle: steile Innenkante, ebene Krone, Außenflanke.
	var bank_mat := SurfaceLibrary.create("snow_bank")
	for side in [-1.0, 1.0]:
		var bank_mesh := HothGeometry.build_plowed_banks(pts, 0.98, float(side), Color(0.80, 0.86, 0.94), Color(0.62, 0.72, 0.86))
		_add_path_mesh(root, "SnowBank%+.0f" % side, bank_mesh, bank_mat, true)

	_build_path_markings(root, pts)
	_build_road_ice_chunks(root, pts)
	_build_path_posts(root, pts)
	_build_path_rocks(root, pts)
	_build_path_aprons(root, pts, road_mat, drift_mat, edge_mat, bank_mat)


## Straßenanschlüsse an beiden Enden: links läuft die Fahrbahn in das Gletschertor,
## rechts bis an das Hangartor von Echo Base. Der Gegnerpfad bleibt unverändert.
func _build_path_aprons(root: Node3D, pts: Array[Vector2], road_mat: ShaderMaterial, drift_mat: ShaderMaterial, edge_mat: Material, bank_mat: Material) -> void:
	var wps := get_route_waypoints(RouteData.MAIN)
	var start_wp: Vector3 = wps[0]
	var start_z := start_wp.z
	var start_pts: Array[Vector2] = [Vector2(GLACIER_GATE_ROAD_END_X, start_z), Vector2(start_wp.x, start_z)]
	# UV.y läuft über die Anschlüsse hinweg durch: der Start endet bei 0 (Beginn der
	# Hauptstraße), der Endanschluss beginnt bei deren Gesamtlänge. So setzt das
	# Straßenmuster an der Naht ohne Sprung fort.
	var start_v := -_polyline_length(start_pts)
	_add_path_mesh(root, "StartRoad", HothGeometry.build_road_camber(start_pts, 0.98, 0.036, 0.020, Color.WHITE, start_v), road_mat)
	_add_path_mesh(root, "StartSheen", HothGeometry.build_road_strip(start_pts, 0.86, 0.0, 0.060, Color.WHITE, start_v), drift_mat)
	for side in [-1.0, 1.0]:
		_add_path_mesh(root, "StartEdge%+.0f" % side, HothGeometry.build_road_strip(start_pts, 0.032, float(side) * 0.885, 0.041, Color.WHITE, start_v), edge_mat)
	# Schneewälle bis an die Torpfeiler weiterführen, damit kein Schnitt im Nichts bleibt.
	var start_bank_pts: Array[Vector2] = [Vector2(-16.25, start_z), Vector2(start_wp.x, start_z)]
	for side in [-1.0, 1.0]:
		_add_path_mesh(root, "StartBank%+.0f" % side, HothGeometry.build_plowed_banks(start_bank_pts, 0.98, float(side), Color(0.80, 0.86, 0.94), Color(0.62, 0.72, 0.86)), bank_mat, true)
	# Der Endanschluss setzt nur am letzten Straßenpunkt an und verlängert die Fahrbahn
	# bis an das Hangartor. Die Punkte davor gehören bereits zur Hauptstraße und dürfen
	# nicht erneut gebaut werden (sonst überlagern sich die Flächen).
	var end_wp: Vector3 = wps[wps.size() - 1]
	var end_z := end_wp.z
	var end_pts: Array[Vector2] = [pts[pts.size() - 1], Vector2(13.52, end_z)]
	var end_v := _polyline_length(pts)
	_add_path_mesh(root, "ApronRoad", HothGeometry.build_road_camber(end_pts, 0.98, 0.036, 0.020, Color.WHITE, end_v), road_mat)
	_add_path_mesh(root, "ApronSheen", HothGeometry.build_road_strip(end_pts, 0.86, 0.0, 0.060, Color.WHITE, end_v), drift_mat)
	var end_bank_pts: Array[Vector2] = [Vector2(end_wp.x, end_z), Vector2(13.5, end_z)]
	for side in [-1.0, 1.0]:
		_add_path_mesh(root, "EndBank%+.0f" % side, HothGeometry.build_plowed_banks(end_bank_pts, 0.98, float(side), Color(0.80, 0.86, 0.94), Color(0.62, 0.72, 0.86)), bank_mat, true)


## Länge einer Punktfolge (XZ) in Metern.
func _polyline_length(points: Array[Vector2]) -> float:
	var total := 0.0
	for i in range(1, points.size()):
		total += points[i].distance_to(points[i - 1])
	return total


# --- Pfad-Details: Markierung, Leitpfosten, Eisbrocken --------------------------

## Gleichmäßige Stützpunkte entlang der Pfadlinie (XZ).
func _sample_path(pts: Array[Vector2], spacing: float, inset: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var carry := 0.0
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var seg := b - a
		var length := seg.length()
		if length < 0.001:
			continue
		var dir := seg / length
		var n := Vector2(-dir.y, dir.x)
		var t := carry
		var t_min := inset if i == 0 else 0.0
		var t_max := length - (inset if i == pts.size() - 2 else 0.0)
		while t <= t_max:
			if t >= t_min:
				out.append({"pos": a + dir * t, "dir": dir, "n": n})
			t += spacing
		carry = t - length
	return out


func _build_path_markings(root: Node3D, pts: Array[Vector2]) -> void:
	var st := HothGeometry.begin()
	var col := Color(0.84, 0.92, 0.99)
	for s in _sample_path(pts, 2.0, 0.9):
		var p: Vector2 = s["pos"]
		var d: Vector2 = s["dir"]
		var basis := Basis(Vector3.UP, atan2(d.x, d.y))
		HothGeometry.add_box_basis(st, Vector3(p.x, 0.058, p.y), Vector3(0.070, 0.012, 0.58), col, basis)
	_add_path_mesh(root, "RoadMarkings", HothGeometry.commit(st), SurfaceLibrary.create("ice_trim", {"base_color": col, "roughness_base": 0.30, "frost": 0.22, "sparkle": 0.35}))


## Lose blaue Eisbrocken am Straßenrand als plastische Modell-Details.
func _build_road_ice_chunks(root: Node3D, pts: Array[Vector2]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9187
	var chunk_mesh := _ice_chunk_mesh()
	chunk_mesh.surface_set_material(0, SurfaceLibrary.create("ice_chunk", {
		"use_vertex_color": true, "vertex_color_srgb": false, "base_color": Color(0.84, 0.93, 1.0),
		"snow_amount": 0.45, "strata": 0.25, "sparkle": 0.5, "frost": 0.4,
	}))
	var transforms: Array[Transform3D] = []
	for s in _sample_path(pts, 1.55, 0.6):
		if rng.randf() < 0.42:
			continue
		var p: Vector2 = s["pos"]
		var n: Vector2 = s["n"]
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var q := p + n * (side * rng.randf_range(0.965, 1.035))
		var sc := Vector3(rng.randf_range(0.17, 0.32), rng.randf_range(0.06, 0.11), rng.randf_range(0.14, 0.26))
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
		b = b.rotated(Vector3.RIGHT, rng.randf_range(-0.18, 0.18))
		b = b.rotated(Vector3.FORWARD, rng.randf_range(-0.22, 0.22))
		b = b.scaled(sc)
		transforms.append(Transform3D(b, Vector3(q.x, 0.030, q.y)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = chunk_mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "RoadIceChunks"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mmi)


func _build_path_posts(root: Node3D, pts: Array[Vector2]) -> void:
	var solid := HothGeometry.begin()
	var glow := HothGeometry.begin()
	var dark := Color(0.10, 0.12, 0.16)
	var steel := Color(0.44, 0.50, 0.58)
	var amber := Color(1.0, 0.62, 0.28)
	for s in _sample_path(pts, 3.4, 1.4):
		var p: Vector2 = s["pos"]
		var n: Vector2 = s["n"]
		for side in [-1.0, 1.0]:
			var q := p + n * (float(side) * 1.80)
			# Low-Poly-Leitpfosten: sechseckiger Fuß, facettierter Schaft mit Stahlring,
			# kleines Reflexschild zur Fahrbahn und leuchtende Kristall-Warnkappe.
			HothGeometry.add_cyl(solid, Vector3(q.x, 0.075, q.y), 0.075, 0.095, 0.15, 6, dark)
			HothGeometry.add_cyl(solid, Vector3(q.x, 0.34, q.y), 0.030, 0.052, 0.52, 6, dark)
			HothGeometry.add_cyl(solid, Vector3(q.x, 0.40, q.y), 0.068, 0.068, 0.05, 6, steel)
			HothGeometry.add_cyl(solid, Vector3(q.x, 0.585, q.y), 0.050, 0.062, 0.06, 6, steel)
			var plate_pos := Vector3(q.x - n.x * float(side) * 0.062, 0.31, q.y - n.y * float(side) * 0.062)
			var plate_yaw := atan2(n.x, n.y)
			HothGeometry.add_box_basis(solid, plate_pos, Vector3(0.024, 0.15, 0.12), steel, Basis(Vector3.UP, plate_yaw))
			HothGeometry.add_box_basis(solid, plate_pos, Vector3(0.030, 0.055, 0.085), amber, Basis(Vector3.UP, plate_yaw))
			HothGeometry.add_cyl(glow, Vector3(q.x, 0.635, q.y), 0.020, 0.048, 0.055, 6, amber)
			HothGeometry.add_sphere(glow, Vector3(q.x, 0.672, q.y), 0.045, amber, 6, 3)
	var solid_mat := SurfaceLibrary.create("post")
	_add_path_mesh(root, "GuidePosts", HothGeometry.commit(solid), solid_mat, true)
	var glow_mat := _path_material(Color(1.0, 0.62, 0.28), 0.4, 0.0)
	glow_mat.emission_enabled = true
	glow_mat.emission = Color(1.0, 0.60, 0.26)
	glow_mat.emission_energy_multiplier = 2.0
	_add_path_mesh(root, "GuidePostLights", HothGeometry.commit(glow), glow_mat)


func _build_path_rocks(root: Node3D, pts: Array[Vector2]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4417
	var material := SurfaceLibrary.create("rock")
	var mesh := HothGeometry.build_rock_mesh(0.23)
	mesh.surface_set_material(0, material)
	var transforms: Array[Transform3D] = []
	var samples := _sample_path(pts, 2.05, 1.4)
	for i in samples.size():
		if rng.randf() < 0.22:
			continue
		var s: Dictionary = samples[i]
		var p: Vector2 = s["pos"]
		var n: Vector2 = s["n"]
		var side := 1.0 if (i % 2 == 0) else -1.0
		var off := rng.randf_range(1.82, 2.12)
		var q := p + n * (side * off)
		var sc := rng.randf_range(0.20, 0.36)
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
		b = b.scaled(Vector3(sc * rng.randf_range(0.9, 1.3), sc * rng.randf_range(0.7, 1.05), sc * rng.randf_range(0.9, 1.25)))
		transforms.append(Transform3D(b, Vector3(q.x, -0.03, q.y)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "PathRocks"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mmi)


# --- Leuchtfeuer an den Pfadecken -------------------------------------------------

func _make_beacon(pos: Vector3, color: Color, phase: float, list: Array[Dictionary], with_base: bool = true) -> Node3D:
	# Low-Poly-Leuchtfeuer: achteckiger Stufensockel, facettierter Mast mit Ringen und
	# Querstreben, Kristall-Laterne im Käfig und sechseckiges Pyramidendach.
	var beacon := Node3D.new()
	beacon.position = pos
	var dark := SurfaceLibrary.create("base_metal", {
		"base_color": Color(0.26, 0.33, 0.43), "panel_scale": 3.2, "panel_seed": 1.0,
		"metallic_base": 0.4, "roughness_base": 0.5, "snow_amount": 0.5, "grime_height": 0.35,
	})
	var metal := SurfaceLibrary.create("base_metal", {
		"base_color": Color(0.56, 0.66, 0.78), "panel_scale": 0.0, "metallic_base": 0.6,
		"roughness_base": 0.38, "snow_amount": 0.45, "frost": 0.4, "grime_height": 0.35,
		"ground_grime": 0.35, "bump_height": 0.004,
	})
	var snow_mat := SurfaceLibrary.create("snow", {
		"base_color": Color(0.76, 0.83, 0.93), "detail_scale": 1.6,
		"self_light": 0.05, "sparkle": 0.35,
	})
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = color
	lamp.emission_enabled = true
	lamp.emission = color
	lamp.emission_energy_multiplier = 2.2
	lamp.roughness = 0.3

	var y0 := 0.0
	if with_base:
		var base_st := HothGeometry.begin()
		HothGeometry.add_cyl(base_st, Vector3(0.0, 0.07, 0.0), 0.30, 0.35, 0.14, 8, Color.WHITE)
		HothGeometry.add_cyl(base_st, Vector3(0.0, 0.20, 0.0), 0.22, 0.29, 0.12, 8, Color.WHITE)
		for k in 4:
			var ba := TAU * float(k) / 4.0 + PI * 0.25
			HothGeometry.add_box_basis(base_st, Vector3(cos(ba) * 0.30, 0.075, sin(ba) * 0.30), Vector3(0.22, 0.15, 0.09), Color(0.80, 0.84, 0.90), Basis(Vector3.UP, PI * 0.5 - ba))
		var base := MeshInstance3D.new()
		base.name = "Base"
		base.mesh = HothGeometry.commit(base_st)
		base.material_override = dark
		beacon.add_child(base)
		y0 = 0.26

	var pole_st := HothGeometry.begin()
	HothGeometry.add_cyl(pole_st, Vector3(0.0, y0 + 0.575, 0.0), 0.055, 0.085, 1.15, 8, Color.WHITE)
	HothGeometry.add_cyl(pole_st, Vector3(0.0, y0 + 0.10, 0.0), 0.12, 0.16, 0.10, 6, Color.WHITE)
	HothGeometry.add_cyl(pole_st, Vector3(0.0, y0 + 0.62, 0.0), 0.10, 0.10, 0.07, 6, Color.WHITE)
	HothGeometry.add_cyl(pole_st, Vector3(0.0, y0 + 1.13, 0.0), 0.13, 0.09, 0.08, 6, Color.WHITE)
	for k in 4:
		var pa := TAU * float(k) / 4.0 + 0.4
		HothGeometry.add_box_basis(pole_st, Vector3(cos(pa) * 0.24, y0 + 1.12, sin(pa) * 0.24), Vector3(0.06, 0.06, 0.34), Color(0.8, 0.84, 0.9), Basis(Vector3.UP, PI * 0.5 - pa))
	var pole := MeshInstance3D.new()
	pole.name = "Pole"
	pole.mesh = HothGeometry.commit(pole_st)
	pole.material_override = metal
	pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	beacon.add_child(pole)

	# Leuchtlaterne als facettierter Kristall (sechseckig, unten und oben verjüngt).
	var ly := y0 + 1.34
	var lamp_st := HothGeometry.begin()
	HothGeometry.add_cyl(lamp_st, Vector3(0.0, ly - 0.11, 0.0), 0.165, 0.085, 0.14, 6, Color.WHITE)
	HothGeometry.add_cyl(lamp_st, Vector3(0.0, ly, 0.0), 0.165, 0.165, 0.14, 6, Color.WHITE)
	HothGeometry.add_cyl(lamp_st, Vector3(0.0, ly + 0.15, 0.0), 0.02, 0.165, 0.16, 6, Color.WHITE)
	var lamp_mesh := MeshInstance3D.new()
	lamp_mesh.name = "Lamp"
	lamp_mesh.mesh = HothGeometry.commit(lamp_st)
	lamp_mesh.material_override = lamp
	beacon.add_child(lamp_mesh)

	var cage_st := HothGeometry.begin()
	for k in 3:
		var ca := TAU * float(k) / 3.0 + 0.5
		HothGeometry.add_box_basis(cage_st, Vector3(cos(ca) * 0.21, ly + 0.02, sin(ca) * 0.21), Vector3(0.045, 0.46, 0.045), Color.WHITE, Basis(Vector3.UP, 0.5 - ca))
	HothGeometry.add_cyl(cage_st, Vector3(0.0, ly - 0.20, 0.0), 0.20, 0.20, 0.05, 6, Color.WHITE)
	HothGeometry.add_cyl(cage_st, Vector3(0.0, ly + 0.23, 0.0), 0.18, 0.18, 0.05, 6, Color.WHITE)
	var cage := MeshInstance3D.new()
	cage.name = "Cage"
	cage.mesh = HothGeometry.commit(cage_st)
	cage.material_override = metal
	beacon.add_child(cage)

	# Pyramidendach mit Kugelspitze
	var cap_st := HothGeometry.begin()
	HothGeometry.add_cyl(cap_st, Vector3(0.0, y0 + 1.56, 0.0), 0.30, 0.25, 0.06, 6, Color.WHITE)
	HothGeometry.add_cyl(cap_st, Vector3(0.0, y0 + 1.66, 0.0), 0.03, 0.30, 0.16, 6, Color.WHITE)
	HothGeometry.add_sphere(cap_st, Vector3(0.0, y0 + 1.78, 0.0), 0.055, Color.WHITE, 6, 3)
	var cap := MeshInstance3D.new()
	cap.name = "Cap"
	cap.mesh = HothGeometry.commit(cap_st)
	cap.material_override = dark
	beacon.add_child(cap)

	# Facettierte Schneehäufchen am Fuß
	var snow_st := HothGeometry.begin()
	HothGeometry.add_sphere(snow_st, Vector3.ZERO, 1.0, Color.WHITE, 9, 4, Basis.IDENTITY, Vector3(0.58, 0.13, 0.46))
	HothGeometry.add_sphere(snow_st, Vector3(0.18, 0.06, -0.16), 1.0, Color.WHITE, 7, 3, Basis.IDENTITY, Vector3(0.24, 0.09, 0.20))
	var snow := MeshInstance3D.new()
	snow.name = "Snow"
	snow.mesh = HothGeometry.commit(snow_st)
	snow.material_override = snow_mat
	snow.position = Vector3(0.06, 0.04, 0.05)
	beacon.add_child(snow)

	list.append({"material": lamp, "phase": phase, "energy": 2.2})
	return beacon


func _build_beacons() -> void:
	var root := Node3D.new()
	root.name = "Beacons"
	add_child(root)
	_beacons_root = root
	if level_id != "echo_base":
		# Level 2–6: Hauptweg-Leuchtfeuer übernehmen die Routenportale/RouteVisuals.
		return
	var wps := get_route_waypoints(RouteData.MAIN)
	for i in range(1, wps.size() - 1):
		var prev := Vector2(wps[i - 1].x, wps[i - 1].z)
		var corner := Vector2(wps[i].x, wps[i].z)
		var next := Vector2(wps[i + 1].x, wps[i + 1].z)
		var a := (prev - corner).normalized()
		var b := (next - corner).normalized()
		var bis := a + b
		if bis.length() < 0.1:
			continue
		bis = bis.normalized()
		# Abstand so, dass das Leuchtfeuer außerhalb von Rundung und Schneewall steht.
		var pos2 := corner + bis * 2.65
		var color := BEACON_CYAN if i % 2 == 1 else BEACON_AMBER
		var beacon := _make_beacon(Vector3(pos2.x, 0.0, pos2.y), color, float(i) * 1.15, _beacons)
		beacon.name = "Beacon%d" % i
		root.add_child(beacon)


func _build_entry_posts() -> void:
	var root := Node3D.new()
	root.name = "EntryPosts"
	add_child(root)
	_entry_root = root
	if level_id != "echo_base":
		# Level 2–6: Eingänge sitzen an den Startportalen (eigene Leuchtstreifen/Feuer).
		return
	var red := Color(1.0, 0.42, 0.30)
	# Rote Warnleuchten am Gletschertor des Hauptwegs (Level 1).
	var wps := get_route_waypoints(RouteData.MAIN)
	if wps.is_empty():
		return
	var start := wps[0]
	var post_index := 0
	for side in [-1.0, 1.0]:
		var pos := Vector3(start.x + 1.42, 0.0, start.z + float(side) * 1.85)
		var post := _make_beacon(pos, red, 0.6 + float(post_index) * 1.7, _entry_lights)
		post.name = "EntryPost%d" % post_index
		root.add_child(post)
		post_index += 1


func _build_terrain() -> void:
	_free_node(terrain)
	terrain = HothTerrain.new()
	terrain.name = "HothTerrain"
	terrain.configure(_level_def.get("theme", {}))
	add_child(terrain)


func _build_echo_base() -> void:
	if echo_base == null:
		echo_base = EchoBase.new()
		echo_base.name = "EchoBase"
		add_child(echo_base)
	echo_base.position = _level_def.get("base_position", ECHO_BASE_POSITION)
	var base_scale := ECHO_BASE_SCALE * (1.14 if level_id == "glacier_fortress" else 1.0)
	echo_base.scale = Vector3.ONE * base_scale


func _build_star_destroyer() -> void:
	star_destroyer = StarDestroyer.new()
	star_destroyer.name = "StarDestroyer"
	star_destroyer.position = STAR_DESTROYER_POSITION
	star_destroyer.rotation_degrees = STAR_DESTROYER_ROTATION
	add_child(star_destroyer)


func _build_speeders() -> void:
	var root := Node3D.new()
	root.name = "Snowspeeders"
	add_child(root)
	var s1 := SkySpeeder.new()
	s1.name = "Speeder1"
	s1.orbit_center = Vector3(0.0, 0.0, -14.0)
	s1.orbit_radius_x = 30.0
	s1.orbit_radius_z = 15.0
	s1.altitude = 15.5
	s1.angular_speed = 0.16
	s1.phase = 0.7
	root.add_child(s1)
	var s2 := SkySpeeder.new()
	s2.name = "Speeder2"
	s2.orbit_center = Vector3(6.0, 0.0, -22.0)
	s2.orbit_radius_x = 24.0
	s2.orbit_radius_z = 18.0
	s2.altitude = 21.0
	s2.angular_speed = -0.13
	s2.phase = 2.6
	root.add_child(s2)
	speeders.append(s1)
	speeders.append(s2)


func _build_weather() -> void:
	weather = HothWeather.new()
	weather.name = "HothWeather"
	add_child(weather)


# --- Low-Poly-Helfer für Felsblöcke und Eisbrocken -------------------------------

func _rock_hash(v: int, seed: int) -> float:
	return fposmod(sin(float(v) * 127.1 + float(seed) * 311.7) * 43758.5453, 1.0)


## Unregelmäßiger Low-Poly-Felsblock: Quader mit verschobenen Ecken und leichter
## Verjüngung nach oben, alle sechs Flächen als eigene Facetten (keine glatten Kästen).
func _add_rock_block(st: SurfaceTool, center: Vector3, size: Vector3, color: Color, yaw: float, seed: int) -> void:
	var basis := Basis(Vector3.UP, yaw)
	var h := size * 0.5
	var corner := func(lx: float, ly: float, lz: float) -> Vector3:
		var idx := (0 if lx < 0.0 else 1) + (0 if ly < 0.0 else 3) + (0 if lz < 0.0 else 7)
		var jx := (_rock_hash(idx, seed) - 0.5) * 0.26
		var jy := (_rock_hash(idx + 11, seed) - 0.5) * 0.16
		var jz := (_rock_hash(idx + 23, seed) - 0.5) * 0.26
		var taper := 1.0 - 0.14 * (ly * 0.5 + 0.5)
		return center + basis * Vector3((lx + jx) * h.x * taper, (ly + jy) * h.y, (lz + jz) * h.z * taper)
	var bx := (basis * Vector3.RIGHT).normalized()
	var bz := (basis * Vector3.BACK).normalized()
	HothGeometry.add_quad(st, corner.call(-1.0, 1.0, -1.0), corner.call(1.0, 1.0, -1.0), corner.call(1.0, 1.0, 1.0), corner.call(-1.0, 1.0, 1.0), color, Vector3.UP)
	HothGeometry.add_quad(st, corner.call(-1.0, -1.0, -1.0), corner.call(-1.0, -1.0, 1.0), corner.call(1.0, -1.0, 1.0), corner.call(1.0, -1.0, -1.0), color, Vector3.DOWN)
	HothGeometry.add_quad(st, corner.call(-1.0, -1.0, -1.0), corner.call(-1.0, 1.0, -1.0), corner.call(-1.0, 1.0, 1.0), corner.call(-1.0, -1.0, 1.0), color, -bx)
	HothGeometry.add_quad(st, corner.call(1.0, -1.0, -1.0), corner.call(1.0, -1.0, 1.0), corner.call(1.0, 1.0, 1.0), corner.call(1.0, 1.0, -1.0), color, bx)
	HothGeometry.add_quad(st, corner.call(-1.0, -1.0, -1.0), corner.call(1.0, -1.0, -1.0), corner.call(1.0, 1.0, -1.0), corner.call(-1.0, 1.0, -1.0), color, -bz)
	HothGeometry.add_quad(st, corner.call(-1.0, -1.0, 1.0), corner.call(-1.0, 1.0, 1.0), corner.call(1.0, 1.0, 1.0), corner.call(1.0, -1.0, 1.0), color, bz)


## Facettierter loser Eisbrocken (oktaeder-artig, ca. 1,1 breit, 0,96 hoch, 0,8 tief)
## mit Eisspitzen- und Schneekappen-Flächen für den Straßenrand.
func _ice_chunk_mesh() -> ArrayMesh:
	var st := HothGeometry.begin()
	var top := Vector3(0.12, 0.50, 0.08)
	var bottom := Vector3(-0.06, -0.46, -0.04)
	var ring: Array[Vector3] = [
		Vector3(0.54, 0.02, 0.12), Vector3(0.04, 0.10, 0.40),
		Vector3(-0.50, 0.04, 0.14), Vector3(-0.10, -0.06, -0.36),
	]
	var ice_a := Color(0.42, 0.70, 0.94)
	var ice_b := Color(0.62, 0.84, 0.98)
	var ice_cap := Color(0.86, 0.94, 1.0)
	var tris: Array = []
	for i in ring.size():
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % ring.size()]
		tris.append([top, a, b])
		tris.append([bottom, b, a])
	for t in tris:
		var va: Vector3 = t[0]
		var vb: Vector3 = t[1]
		var vc: Vector3 = t[2]
		var centroid := (va + vb + vc) / 3.0
		var cross := (vb - va).cross(vc - va)
		if cross.length_squared() < 0.000001:
			continue
		var nrm := cross.normalized()
		if nrm.dot(centroid) < 0.0:
			nrm = -nrm
		var hval := fposmod(sin(centroid.x * 12.9 + centroid.y * 78.2 + centroid.z * 37.7) * 43758.5453, 1.0)
		var col := ice_a.lerp(ice_b, hval)
		if nrm.y > 0.45:
			col = col.lerp(ice_cap, 0.75)
		HothGeometry.add_tri(st, va, vb, vc, col, nrm)
	return HothGeometry.commit(st)


# --- Gletschertor am Pfadbeginn ------------------------------------------------
## Natürliches Eistor über der Straße: zwei wuchtige Eis-/Felsblöcke, ein
## überhängender Sturz und dahinter eine dunkle Passage. Die Straße läuft sichtbar
## aus der dunklen Öffnung heraus, statt im Nichts zu beginnen.
func _build_glacier_gate() -> void:
	var root := Node3D.new()
	root.name = "GlacierGate"
	add_child(root)
	_gate_root = root
	var gate_wps := get_route_waypoints(RouteData.MAIN)
	var z := gate_wps[0].z if not gate_wps.is_empty() else -3.5
	var gx := GLACIER_GATE_X
	var rock_dark := Color(0.27, 0.35, 0.47)
	var rock_mid := Color(0.36, 0.46, 0.60)
	var rock_light := Color(0.47, 0.58, 0.72)
	var ice_col := Color(0.58, 0.76, 0.92)
	var open_half := 2.2
	var open_top := 4.6
	var st := HothGeometry.begin()
	# Linker und rechter Pfeiler aus gestapelten, kantig verschobenen Felsblöcken.
	var pillars: Array = [
		[[Vector3(gx - 0.10, 1.00, z - 3.65), Vector3(3.40, 2.40, 2.90), rock_dark, -0.06],
		[Vector3(gx + 0.10, 3.20, z - 3.45), Vector3(3.00, 2.30, 2.50), rock_mid, 0.05],
		[Vector3(gx - 0.15, 5.00, z - 3.55), Vector3(2.70, 1.90, 2.50), rock_light, -0.03],
		[Vector3(gx - 0.75, 1.40, z - 5.40), Vector3(2.40, 3.40, 2.20), rock_mid, 0.08]],
		[[Vector3(gx - 0.05, 1.05, z + 3.65), Vector3(3.40, 2.50, 2.90), rock_dark, 0.05],
		[Vector3(gx + 0.15, 3.25, z + 3.45), Vector3(3.00, 2.30, 2.50), rock_mid, -0.07],
		[Vector3(gx - 0.10, 5.00, z + 3.55), Vector3(2.70, 1.90, 2.50), rock_light, 0.04],
		[Vector3(gx - 0.70, 1.50, z + 5.30), Vector3(2.30, 3.20, 2.10), rock_mid, -0.06]],
	]
	var block_seed := 1
	for side_blocks in pillars:
		for entry in side_blocks:
			var center: Vector3 = entry[0]
			var size: Vector3 = entry[1]
			var col: Color = entry[2]
			var yaw: float = entry[3]
			_add_rock_block(st, center, size, col, yaw, block_seed)
			block_seed += 1
	# Sturz über der Öffnung: mehrere kantige Blöcke statt eines glatten Balkens.
	_add_rock_block(st, Vector3(gx - 0.05, 5.55, z - 2.10), Vector3(2.90, 1.90, 4.50), rock_mid, 0.02, 21)
	_add_rock_block(st, Vector3(gx - 0.02, 5.50, z + 2.05), Vector3(2.80, 1.80, 4.40), rock_mid, -0.03, 22)
	_add_rock_block(st, Vector3(gx + 0.90, 5.05, z), Vector3(1.30, 1.15, 3.40), rock_light, -0.03, 23)
	_add_rock_block(st, Vector3(gx - 0.25, 6.72, z - 2.30), Vector3(2.40, 1.10, 3.20), rock_dark, 0.05, 24)
	_add_rock_block(st, Vector3(gx + 0.05, 6.78, z + 1.70), Vector3(2.20, 1.30, 2.80), rock_mid, -0.06, 25)
	_add_rock_block(st, Vector3(gx - 1.05, 2.90, z - 2.95), Vector3(1.20, 4.20, 1.10), rock_light, 0.04, 26)
	_add_rock_block(st, Vector3(gx - 1.05, 2.80, z + 2.90), Vector3(1.20, 4.00, 1.10), rock_mid, -0.05, 27)
	# Zackige Eissäulen an den Flanken und auf dem Sturz (leicht geneigt).
	var spikes: Array = [
		[Vector3(gx + 1.25, 1.55, z - 3.45), 0.80, 3.50, 0.10, -0.08],
		[Vector3(gx + 1.15, 1.25, z + 3.35), 0.72, 3.00, -0.12, 0.06],
		[Vector3(gx + 1.35, 1.30, z - 4.35), 0.62, 2.60, 0.14, 0.10],
		[Vector3(gx + 1.30, 1.20, z + 4.20), 0.66, 2.80, -0.10, -0.12],
		[Vector3(gx + 0.35, 7.15, z - 3.20), 0.62, 2.20, 0.08, 0.12],
		[Vector3(gx - 0.35, 7.05, z + 2.70), 0.66, 2.40, -0.09, -0.07],
		[Vector3(gx + 0.15, 6.60, z + 0.40), 0.55, 1.90, 0.12, -0.10],
		[Vector3(gx + 0.50, 6.95, z - 4.80), 0.50, 1.70, 0.06, 0.14],
	]
	for entry in spikes:
		var c: Vector3 = entry[0]
		var spike_basis := Basis(Vector3.RIGHT, float(entry[3])) * Basis(Vector3.BACK, float(entry[4]))
		HothGeometry.add_cyl(st, c, 0.02, float(entry[1]), float(entry[2]), 6, ice_col, spike_basis)
	# Kleine Eiszapfen an der Sturzunterseite (klar über der Durchfahrt).
	var icicles: Array = [
		[Vector3(gx + 1.02, 4.46, z - 3.0), 0.13, 0.40], [Vector3(gx + 1.22, 4.46, z - 1.8), 0.11, 0.32],
		[Vector3(gx + 0.95, 4.46, z - 0.6), 0.12, 0.36], [Vector3(gx + 1.18, 4.46, z + 0.7), 0.10, 0.30],
		[Vector3(gx + 1.00, 4.46, z + 2.0), 0.13, 0.38], [Vector3(gx + 1.28, 4.46, z + 3.2), 0.11, 0.33],
	]
	for entry in icicles:
		HothGeometry.add_cyl(st, entry[0], 0.0, float(entry[1]), float(entry[2]), 5, ice_col, Basis(Vector3.RIGHT, PI))
	var rock_mat := SurfaceLibrary.create("rock", {
		"use_vertex_color": true, "vertex_color_srgb": false, "world_space": true,
		"snow_amount": 0.92, "frost": 0.45, "strata": 0.28, "panel_scale": 0.0, "detail_scale": 0.8,
	})
	_add_path_mesh(root, "GateRock", HothGeometry.commit(st), rock_mat, true)

	# Schneekappen auf Pfeilern, Sturz und am Fuß.
	var snow_mat := SurfaceLibrary.colored("snow", Color(0.80, 0.86, 0.94), {
		"self_light": 0.05, "detail_scale": 1.6, "bump_height": 0.012, "sparkle": 0.3,
	})
	var snow_st := HothGeometry.begin()
	var snow_caps: Array = [
		[Vector3(gx - 0.15, 5.86, z - 3.55), Vector3(1.25, 0.34, 1.15)],
		[Vector3(gx - 0.10, 5.86, z + 3.55), Vector3(1.25, 0.34, 1.15)],
		[Vector3(gx - 0.25, 7.22, z - 2.20), Vector3(1.20, 0.34, 1.60)],
		[Vector3(gx + 0.05, 7.36, z + 1.70), Vector3(1.10, 0.36, 1.40)],
		[Vector3(gx + 0.20, 6.52, z - 0.20), Vector3(1.20, 0.36, 2.60)],
		[Vector3(gx - 0.75, 3.08, z - 5.30), Vector3(1.00, 0.32, 1.00)],
		[Vector3(gx + 0.95, 5.66, z), Vector3(0.62, 0.20, 1.65)],
		[Vector3(gx + 1.38, 4.37, z - 3.45), Vector3(0.26, 0.16, 1.05)],
		[Vector3(gx + 1.40, 4.37, z + 3.45), Vector3(0.26, 0.15, 1.00)],
		[Vector3(gx + 0.45, 0.06, z - 2.75), Vector3(0.52, 0.22, 0.62)],
		[Vector3(gx + 0.50, 0.06, z + 2.72), Vector3(0.50, 0.20, 0.58)],
		[Vector3(gx + 0.45, 7.40, z - 0.95), Vector3(0.85, 0.24, 0.95)],
		[Vector3(gx + 0.10, 7.44, z + 2.75), Vector3(0.90, 0.24, 0.90)],
		[Vector3(gx + 0.92, 5.02, z - 2.0), Vector3(0.58, 0.18, 0.85)],
		[Vector3(gx + 0.95, 5.02, z + 1.9), Vector3(0.55, 0.18, 0.80)],
		[Vector3(gx - 0.35, 0.07, z - 4.6), Vector3(0.72, 0.24, 0.9)],
		[Vector3(gx - 0.30, 0.07, z + 4.5), Vector3(0.72, 0.24, 0.9)],
	]
	for entry in snow_caps:
		var sc: Vector3 = entry[1]
		HothGeometry.add_sphere(snow_st, entry[0], 1.0, Color.WHITE, 18, 9, Basis.IDENTITY, sc)
	_add_path_mesh(root, "GateSnow", HothGeometry.commit(snow_st), snow_mat, true)

	# Dunkle Passage hinter dem Tor: Wände, Boden und Decke laufen schräg in die
	# Tiefe und enden an einer fast schwarzen Rückwand.
	var wall_mat := StandardMaterial3D.new()
	wall_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wall_mat.albedo_color = Color(0.24, 0.32, 0.45)
	wall_mat.disable_fog = true
	var back_mat := StandardMaterial3D.new()
	back_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	back_mat.albedo_color = Color(0.12, 0.17, 0.27)
	back_mat.disable_fog = true
	var cave_x := GLACIER_GATE_CAVE_X
	var front_x := gx + 1.42
	var inner_half := open_half - 0.06
	var cave_st := HothGeometry.begin()
	# Linke und rechte Innenwand (Blick in die Passage).
	HothGeometry.add_quad(cave_st,
		Vector3(cave_x, 0.0, z - inner_half), Vector3(front_x, 0.0, z - inner_half),
		Vector3(front_x, open_top, z - inner_half), Vector3(cave_x, open_top, z - inner_half),
		Color.WHITE, Vector3(0.0, 0.0, 1.0))
	HothGeometry.add_quad(cave_st,
		Vector3(cave_x, 0.0, z + inner_half), Vector3(cave_x, open_top, z + inner_half),
		Vector3(front_x, open_top, z + inner_half), Vector3(front_x, 0.0, z + inner_half),
		Color.WHITE, Vector3(0.0, 0.0, -1.0))
	# Boden und Decke.
	HothGeometry.add_quad(cave_st,
		Vector3(cave_x, 0.012, z - inner_half), Vector3(front_x, 0.012, z - inner_half),
		Vector3(front_x, 0.012, z + inner_half), Vector3(cave_x, 0.012, z + inner_half),
		Color.WHITE, Vector3(0.0, 1.0, 0.0))
	HothGeometry.add_quad(cave_st,
		Vector3(cave_x, open_top - 0.02, z - inner_half), Vector3(front_x, open_top - 0.02, z - inner_half),
		Vector3(front_x, open_top - 0.02, z + inner_half), Vector3(cave_x, open_top - 0.02, z + inner_half),
		Color.WHITE, Vector3(0.0, -1.0, 0.0))
	_add_path_mesh(root, "CaveWalls", HothGeometry.commit(cave_st), wall_mat)
	var back_st := HothGeometry.begin()
	HothGeometry.add_quad(back_st,
		Vector3(cave_x, 0.0, z - inner_half), Vector3(cave_x, open_top, z - inner_half),
		Vector3(cave_x, open_top, z + inner_half), Vector3(cave_x, 0.0, z + inner_half),
		Color.WHITE, Vector3(1.0, 0.0, 0.0))
	_add_path_mesh(root, "CaveBack", HothGeometry.commit(back_st), back_mat)


# --- Hangartor am Pfadende ------------------------------------------------------
## Pforte vor Echo Base: zwei Stahlpfeiler mit Warnstreifen, ein Querbalken mit
## Lichtleisten und eine Rampe, die die Straße auf das Fundament zum Hangartor führt.
func _build_hangar_gate() -> void:
	var root := Node3D.new()
	root.name = "HangarGate"
	add_child(root)
	_hangar_root = root
	var z := WAYPOINTS[WAYPOINTS.size() - 1].z
	var gx := HANGAR_GATE_X
	var ramp_x0 := 13.50
	var ramp_x1 := ECHO_BASE_POSITION.x + 0.08
	var ramp_y0 := 0.045
	var ramp_y1 := 0.665
	var ramp_half := 1.12
	var concrete_mat := SurfaceLibrary.colored("concrete", Color(0.44, 0.54, 0.66), {
		"panel_seed": 2.4, "snow_amount": 0.30, "frost": 0.30, "grime": 0.35, "roughness_base": 0.70,
	})
	var steel_mat := SurfaceLibrary.colored("base_metal", Color(0.24, 0.32, 0.43), {
		"panel_seed": 1.1, "snow_amount": 0.25, "grime_height": 0.4, "roughness_base": 0.48,
	})
	var paint_mat := SurfaceLibrary.colored("concrete", Color(0.95, 0.68, 0.22), {
		"panel_seed": 4.0, "snow_amount": 0.15, "frost": 0.18, "grime": 0.25, "roughness_base": 0.55,
	})
	var snow_mat := SurfaceLibrary.colored("snow", Color(0.80, 0.86, 0.94), {
		"self_light": 0.05, "detail_scale": 1.6, "bump_height": 0.012, "sparkle": 0.3,
	})
	var cyan := StandardMaterial3D.new()
	cyan.albedo_color = Color(0.35, 0.78, 1.0)
	cyan.emission_enabled = true
	cyan.emission = Color(0.35, 0.78, 1.0)
	cyan.emission_energy_multiplier = 2.8
	cyan.roughness = 0.35
	var amber := StandardMaterial3D.new()
	amber.albedo_color = Color(1.0, 0.64, 0.34)
	amber.emission_enabled = true
	amber.emission = Color(1.0, 0.64, 0.34)
	amber.emission_energy_multiplier = 2.4
	amber.roughness = 0.4

	var st_concrete := HothGeometry.begin()
	var st_steel := HothGeometry.begin()
	var st_paint := HothGeometry.begin()
	var st_cyan := HothGeometry.begin()
	var st_amber := HothGeometry.begin()
	var st_snow := HothGeometry.begin()

	# Rampe zum Hangartor (Oberseite, Stirnseite, Seitenwangen).
	HothGeometry.add_quad(st_concrete,
		Vector3(ramp_x0, ramp_y0, z - ramp_half), Vector3(ramp_x1, ramp_y1, z - ramp_half),
		Vector3(ramp_x1, ramp_y1, z + ramp_half), Vector3(ramp_x0, ramp_y0, z + ramp_half),
		Color(0.48, 0.58, 0.70), Vector3(-0.45, 1.0, 0.0))
	HothGeometry.add_quad(st_concrete,
		Vector3(ramp_x0, -0.05, z - ramp_half), Vector3(ramp_x0, ramp_y0, z - ramp_half),
		Vector3(ramp_x0, ramp_y0, z + ramp_half), Vector3(ramp_x0, -0.05, z + ramp_half),
		Color(0.33, 0.42, 0.54), Vector3(-1.0, 0.0, 0.0))
	for side in [-1.0, 1.0]:
		var sz: float = z + float(side) * ramp_half
		HothGeometry.add_quad(st_concrete,
			Vector3(ramp_x0, -0.05, sz), Vector3(ramp_x1, -0.05, sz),
			Vector3(ramp_x1, ramp_y1, sz), Vector3(ramp_x0, ramp_y0, sz),
			Color(0.35, 0.44, 0.56), Vector3(0.0, 0.0, float(side)))
	# Leuchtende Kantenstreifen auf der Rampe.
	var ramp_angle := atan2(ramp_y1 - ramp_y0, ramp_x1 - ramp_x0)
	var ramp_len := Vector2(ramp_x1 - ramp_x0, ramp_y1 - ramp_y0).length()
	var ramp_mid := Vector3((ramp_x0 + ramp_x1) * 0.5, (ramp_y0 + ramp_y1) * 0.5 + 0.016, z)
	var ramp_basis := Basis(Vector3(0.0, 0.0, 1.0), ramp_angle)
	for side in [-1.0, 1.0]:
		HothGeometry.add_box_basis(st_cyan, ramp_mid + Vector3(0.0, 0.0, float(side) * (ramp_half - 0.16)), Vector3(ramp_len * 0.94, 0.03, 0.07), Color.WHITE, ramp_basis)
		# Bordsteinkante und Schneeräumer längs der Rampe
		HothGeometry.add_box_basis(st_concrete, ramp_mid + Vector3(0.0, 0.03, float(side) * (ramp_half + 0.07)), Vector3(ramp_len, 0.20, 0.14), Color(0.36, 0.46, 0.58), ramp_basis)
		HothGeometry.add_sphere(st_snow, ramp_mid + Vector3(0.0, 0.09, float(side) * (ramp_half + 0.08)), 1.0, Color.WHITE, 10, 5, ramp_basis, Vector3(ramp_len * 0.34, 0.10, 0.15))
	# Querstreifen auf der Rampe als Warnmarkierung
	for k in 4:
		var rt := 0.18 + float(k) * 0.21
		var rp := Vector3(lerpf(ramp_x0, ramp_x1, rt), lerpf(ramp_y0, ramp_y1, rt) + 0.020, z)
		HothGeometry.add_box_basis(st_paint, rp, Vector3(0.16, 0.024, ramp_half * 1.5), Color.WHITE, ramp_basis)

	# Zwei Pfortenpfeiler links und rechts der Straße (achteckige Stahlsäulen).
	for side in [-1.0, 1.0]:
		var pz: float = z + float(side) * 1.66
		HothGeometry.add_box(st_concrete, Vector3(gx, 0.25, pz), Vector3(0.66, 0.62, 0.62), Color(0.40, 0.50, 0.62))
		HothGeometry.add_cyl(st_steel, Vector3(gx, 0.60, pz), 0.26, 0.30, 0.12, 8, Color(0.34, 0.42, 0.52))
		HothGeometry.add_cyl(st_steel, Vector3(gx, 1.66, pz), 0.225, 0.245, 2.30, 8, Color.WHITE)
		HothGeometry.add_cyl(st_steel, Vector3(gx, 2.56, pz), 0.29, 0.29, 0.10, 8, Color(0.56, 0.62, 0.68))
		HothGeometry.add_cyl(st_steel, Vector3(gx, 2.86, pz), 0.30, 0.24, 0.14, 8, Color(0.56, 0.62, 0.68))
		# Schräge Konsolen zum Querbalken
		for kside in [-1.0, 1.0]:
			var gb := Basis(Vector3.RIGHT, float(kside) * 0.62)
			HothGeometry.add_box_basis(st_steel, Vector3(gx, 2.62, pz + float(kside) * 0.38), Vector3(0.16, 0.16, 0.62), Color(0.70, 0.76, 0.82), gb)
		# Warnstreifen an der Vorderseite (Blickrichtung Kamera/Straße).
		for k in 5:
			HothGeometry.add_box(st_paint, Vector3(gx - 0.222, 0.82 + float(k) * 0.40, pz), Vector3(0.035, 0.17, 0.28), Color.WHITE)
		# Lichtleisten an der Innenseite der Pfeiler.
		HothGeometry.add_box(st_cyan, Vector3(gx - 0.10, 1.55, pz - float(side) * 0.195), Vector3(0.07, 1.55, 0.045), Color.WHITE)
		# Warnleuchte oben auf dem Pfeiler.
		HothGeometry.add_sphere(st_amber, Vector3(gx, 3.04, pz), 0.085, Color.WHITE, 10, 5)
		# Schneekappen an Fuß und Kopf des Pfeilers.
		HothGeometry.add_sphere(st_snow, Vector3(gx, 2.95, pz), 1.0, Color.WHITE, 10, 5, Basis.IDENTITY, Vector3(0.31, 0.10, 0.31))
		HothGeometry.add_sphere(st_snow, Vector3(gx, 0.58, pz), 1.0, Color.WHITE, 12, 6, Basis.IDENTITY, Vector3(0.38, 0.12, 0.36))
		HothGeometry.add_sphere(st_snow, Vector3(gx + 0.05, 0.04, pz), 1.0, Color.WHITE, 12, 6, Basis.IDENTITY, Vector3(0.54, 0.20, 0.50))
	# Querbalken über der Straße mit Lichtleisten und Schnee obendrauf.
	HothGeometry.add_box(st_steel, Vector3(gx, 2.98, z), Vector3(0.50, 0.34, 4.00), Color.WHITE)
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(st_steel, Vector3(gx, 2.98, z + float(side) * 1.80), Vector3(0.62, 0.42, 0.46), Color(0.56, 0.62, 0.68))
		for vz in [-0.14, 0.14]:
			HothGeometry.add_cyl(st_steel, Vector3(gx - 0.265, 2.98, z + float(side) * 1.80 + vz), 0.038, 0.038, 0.09, 6, Color(0.84, 0.88, 0.92), Basis(Vector3.BACK, PI * 0.5))
	HothGeometry.add_box(st_cyan, Vector3(gx, 2.785, z), Vector3(0.60, 0.07, 3.00), Color.WHITE)
	HothGeometry.add_box(st_cyan, Vector3(gx - 0.265, 2.99, z), Vector3(0.05, 0.10, 2.80), Color.WHITE)
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(st_amber, Vector3(gx - 0.268, 2.99, z + float(side) * 1.62), Vector3(0.05, 0.13, 0.22), Color.WHITE)
	HothGeometry.add_box(st_amber, Vector3(gx - 0.330, 3.02, z), Vector3(0.05, 0.10, 0.16), Color.WHITE)
	HothGeometry.add_box(st_snow, Vector3(gx, 3.205, z), Vector3(0.46, 0.11, 3.60), Color.WHITE)
	for side in [-1.0, 1.0]:
		HothGeometry.add_sphere(st_snow, Vector3(gx, 3.24, z + float(side) * 1.80), 1.0, Color.WHITE, 9, 4, Basis.IDENTITY, Vector3(0.34, 0.08, 0.26))
	# Schräg anlaufende Betonsperren neben dem Tor mit Schneekappen
	for side in [-1.0, 1.0]:
		var bz: float = z + float(side) * 2.62
		HothGeometry.add_box_basis(st_concrete, Vector3(gx - 0.85, 0.32, bz), Vector3(0.46, 0.56, 1.05), Color(0.38, 0.48, 0.60), Basis(Vector3.UP, float(side) * 0.16))
		HothGeometry.add_sphere(st_snow, Vector3(gx - 0.85, 0.62, bz), 1.0, Color.WHITE, 10, 5, Basis.IDENTITY, Vector3(0.28, 0.09, 0.55))
		HothGeometry.add_box(st_amber, Vector3(gx - 1.09, 0.44, bz), Vector3(0.04, 0.09, 0.20), Color.WHITE)

	_add_path_mesh(root, "HangarConcrete", HothGeometry.commit(st_concrete), concrete_mat, true)
	_add_path_mesh(root, "HangarSteel", HothGeometry.commit(st_steel), steel_mat, true)
	_add_path_mesh(root, "HangarPaint", HothGeometry.commit(st_paint), paint_mat, true)
	_add_path_mesh(root, "HangarCyan", HothGeometry.commit(st_cyan), cyan)
	_add_path_mesh(root, "HangarAmber", HothGeometry.commit(st_amber), amber)
	_add_path_mesh(root, "HangarSnow", HothGeometry.commit(st_snow), snow_mat, true)
