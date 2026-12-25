class_name HothWorld
extends Node3D
const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
## Hoth-Welt: Schneeterrain, Eisgipfel, neue durchgehende Eisstraße, Echo Base,
## Sternenzerstörer, Snowspeeder, fernes Gefecht am Himmel und atmosphärische Partikel.
## Pfad und Wegpunkte bleiben dieselben wie in Schritt 1/2, damit die Gegnerlogik
## unverändert funktioniert. Türme werden frei auf dem Spielfeld platziert.
## Neben der Straße stehen keine Laternen, Pfosten oder Leuchtfeuer mehr: Die
## Fläche an der Strecke bleibt frei für Türme.

const PATH_Y := 0.08
const PATH_WIDTH := 1.8
## Tangentenabstand der runden Straßenecken (Meter).
const ROAD_CORNER_RADIUS := 2.0
const ROAD_ARC_STEPS := 10
const ROAD_SHADER := preload("res://shaders/hoth_road.gdshader")
const STREAK_SHADER := preload("res://shaders/space_streak.gdshader")
const FLAK_SHADER := preload("res://shaders/fx_flak.gdshader")
## Halbe Breite der Fahrbahn und Ende der Straße am Hangartor.
const ROAD_HALF_WIDTH := 0.95
const ROAD_END_X := 13.52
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
const ECHO_BASE_POSITION := Vector3(14.4, 0.0, 3.5)
const ECHO_BASE_SCALE := 0.9
## Gletschertor am Pfadbeginn (links) und Hangartor am Pfadende (rechts).
const GLACIER_GATE_X := -17.45
const GLACIER_GATE_CAVE_X := -18.6
const GLACIER_GATE_ROAD_END_X := -17.9
const HANGAR_GATE_X := 13.42
const STAR_DESTROYER_POSITION := Vector3(430.0, 150.0, -760.0)
const STAR_DESTROYER_ROTATION := Vector3(4.0, 190.0, -18.0)

@onready var path: Path3D = $Path

var terrain: HothTerrain
var echo_base: EchoBase
var star_destroyer: StarDestroyer
var weather: HothWeather
var speeders: Array[SkySpeeder] = []

var _sky_battle: Node3D = null
var _tracers: Array[Dictionary] = []
var _flak: Array[Dictionary] = []
var _battle_rng := RandomNumberGenerator.new()
var _battle_time := 0.0
var _tracer_timer := 0.55
var _flak_timer := 0.95
var _tracer_spawned := 0
var _flak_spawned := 0
## Dekorationssichtweite: Sichtweite für ferne Kulisse je Stufe (0 = unbegrenzt).
const DECOR_RANGES := {"low": 340.0, "medium": 560.0, "high": 0.0, "ultra": 0.0}
var _decor_level: String = "high"
var _decor_space_mode: bool = false
var _decor_nodes_updated: int = 0


func _ready() -> void:
	_build_path_curve()
	_build_path_visual()
	_build_terrain()
	_build_echo_base()
	_build_glacier_gate()
	_build_hangar_gate()
	_build_star_destroyer()
	_build_speeders()
	_build_sky_battle()
	_build_weather()


func _process(delta: float) -> void:
	if _sky_battle != null and _sky_battle.visible:
		_update_sky_battle(delta)


func get_spawn_position() -> Vector3:
	return WAYPOINTS[0]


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
	# Das ferne Himmelsgefecht gehört zur Hoth-Karte und bleibt im Weltraum-Menü aus.
	if _sky_battle != null:
		_sky_battle.visible = not space_mode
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
	var corners: Array[Vector2] = []
	for point in WAYPOINTS:
		corners.append(Vector2(point.x, point.z))
	return HothGeometry.round_polyline(corners, ROAD_CORNER_RADIUS, ROAD_ARC_STEPS)


## Straßenmittellinie für die Darstellung: sie läuft durchgehend vom Gletschertor
## (linker Anfang) bis an das Hangartor (rechtes Ende), damit Fahrbahn und
## Schneewälle als ein Stück ohne Nähte gebaut werden.
func road_visual_centerline_2d() -> Array[Vector2]:
	var corners: Array[Vector2] = [Vector2(GLACIER_GATE_ROAD_END_X, WAYPOINTS[0].z)]
	for point in WAYPOINTS:
		corners.append(Vector2(point.x, point.z))
	corners.append(Vector2(ROAD_END_X, WAYPOINTS[WAYPOINTS.size() - 1].z))
	return HothGeometry.round_polyline(corners, ROAD_CORNER_RADIUS, ROAD_ARC_STEPS)


func _build_path_curve() -> void:
	var curve := Curve3D.new()
	for point in road_centerline_2d():
		curve.add_point(Vector3(point.x, PATH_Y, point.y))
	path.curve = curve


func path_points_2d() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for point in WAYPOINTS:
		out.append(Vector2(point.x, point.z))
	return out


# --- Neue Eisstraße -------------------------------------------------------------
## Die Straße besteht nur noch aus der Fahrbahn und zwei flachen Schneewällen.
## Laternen, Pfosten, Leuchtfeuer, Markierungsplatten und lose Brocken am Rand sind
## entfernt: Neben der Strecke ist damit alles frei für Türme.

func _add_path_mesh(parent: Node3D, node_name: String, mesh: ArrayMesh, material: Material, cast_shadow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _build_path_visual() -> void:
	var pts := road_visual_centerline_2d()
	var root := Node3D.new()
	root.name = "PathVisual"
	add_child(root)

	# Durchgehende Fahrbahn vom Gletschertor bis zum Hangartor: ein einziges,
	# quergewölbtes Band mit dem Straßen-Shader (Plattenfugen, Fahrspuren, Schnee,
	# Rand- und Mittellinien, eingelassene Lichtbänder). Die Kante liegt 26 mm über dem
	# ebenen Spielfeld – genug Abstand gegen Z-Flackern mit Terrain und Schneewall, und
	# der Schneewall steckt mit seiner Innenkante 1 cm darunter (kein Zipper-Rand mehr).
	var road_mat := ShaderMaterial.new()
	road_mat.shader = ROAD_SHADER
	road_mat.set_shader_parameter("road_width", ROAD_HALF_WIDTH * 2.0)
	_add_path_mesh(root, "IceRoad", HothGeometry.build_ice_road(pts, ROAD_HALF_WIDTH, 0.050, 0.030), road_mat)

	# Zwei flache, gerundete Schneewälle als saubere Kante zur Schneefläche.
	var bank_mat := SurfaceLibrary.create("snow_bank")
	for side in [-1.0, 1.0]:
		var bank_mesh := HothGeometry.build_road_banks(pts, ROAD_HALF_WIDTH, float(side), Color(0.70, 0.80, 0.93), Color(0.52, 0.66, 0.85), 0.13)
		_add_path_mesh(root, "SnowBank%+.0f" % side, bank_mesh, bank_mat, true)


# --- Fernes Gefecht am Himmel ----------------------------------------------------
## Atmosphärische Gefechtsspuren über dem Schlachtfeld: vereinzelte Leuchtspuren
## (grün/rot) ziehen hoch über den Bergen, dazu kleine orange/cyanfarbene
## Flak-Blitze. Reine Kulisse, keine Spielmechanik.

func _build_sky_battle() -> void:
	_sky_battle = Node3D.new()
	_sky_battle.name = "SkyBattle"
	add_child(_sky_battle)
	_battle_rng.seed = 60217
	var tracer_mesh := SphereMesh.new()
	tracer_mesh.radius = 1.0
	tracer_mesh.height = 2.0
	tracer_mesh.radial_segments = 8
	tracer_mesh.rings = 4
	for i in 6:
		var mat := ShaderMaterial.new()
		mat.shader = STREAK_SHADER
		mat.set_shader_parameter("color", Color(0.45, 1.0, 0.55, 1.0))
		mat.set_shader_parameter("core_boost", 2.6)
		mat.set_shader_parameter("tail_fade", 1.3)
		var mi := MeshInstance3D.new()
		mi.name = "Tracer%d" % i
		mi.mesh = tracer_mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		_sky_battle.add_child(mi)
		_tracers.append({"node": mi, "mat": mat, "active": false, "life": 0.0, "duration": 0.8, "dir": Vector3.ZERO, "speed": 0.0})
	var flak_mesh := SphereMesh.new()
	flak_mesh.radius = 1.0
	flak_mesh.height = 2.0
	flak_mesh.radial_segments = 10
	flak_mesh.rings = 6
	for i in 5:
		var mat := ShaderMaterial.new()
		mat.shader = FLAK_SHADER
		mat.set_shader_parameter("color", Color(1.0, 0.72, 0.45, 1.0))
		mat.set_shader_parameter("intensity", 2.4)
		var mi := MeshInstance3D.new()
		mi.name = "Flak%d" % i
		mi.mesh = flak_mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		_sky_battle.add_child(mi)
		_flak.append({"node": mi, "mat": mat, "active": false, "life": 0.0, "duration": 0.6, "size": 1.6})


func _update_sky_battle(delta: float) -> void:
	var dt := maxf(delta, 0.0)
	_battle_time += dt
	_tracer_timer -= dt
	if _tracer_timer <= 0.0:
		_spawn_tracer()
		_tracer_timer = _battle_rng.randf_range(0.55, 1.45)
	_flak_timer -= dt
	if _flak_timer <= 0.0:
		_spawn_flak_burst()
		_flak_timer = _battle_rng.randf_range(0.85, 2.0)
	for t in _tracers:
		if not t["active"]:
			continue
		var life: float = float(t["life"]) + dt
		t["life"] = life
		var duration: float = t["duration"]
		var node: MeshInstance3D = t["node"]
		if life >= duration:
			t["active"] = false
			node.visible = false
			continue
		var pos: Vector3 = node.position + (t["dir"] as Vector3) * float(t["speed"]) * dt
		node.position = pos
		var k := clampf(life / duration, 0.0, 1.0)
		node.transparency = clampf((k - 0.72) / 0.28, 0.0, 1.0) + (1.0 - smoothstep(0.0, 0.10, k)) * 0.5
	for fl in _flak:
		if not fl["active"]:
			continue
		var life2: float = float(fl["life"]) + dt
		fl["life"] = life2
		var dur2: float = fl["duration"]
		var node2: MeshInstance3D = fl["node"]
		if life2 >= dur2:
			fl["active"] = false
			node2.visible = false
			continue
		var k2 := clampf(life2 / dur2, 0.0, 1.0)
		var s := 0.35 + float(fl["size"]) * sqrt(k2)
		node2.scale = Vector3(s, s, s)
		node2.transparency = clampf((k2 - 0.18) / 0.62, 0.0, 1.0)


func _spawn_tracer() -> void:
	for t in _tracers:
		if t["active"]:
			continue
		var node: MeshInstance3D = t["node"]
		var mat: ShaderMaterial = t["mat"]
		var side := 1.0 if _battle_rng.randf() < 0.5 else -1.0
		var start := Vector3(-side * _battle_rng.randf_range(40.0, 52.0), _battle_rng.randf_range(14.0, 27.0), _battle_rng.randf_range(-82.0, -54.0))
		var dir := Vector3(side, _battle_rng.randf_range(-0.10, 0.10), _battle_rng.randf_range(-0.05, 0.05)).normalized()
		if _battle_rng.randf() < 0.5:
			mat.set_shader_parameter("color", Color(0.45, 1.0, 0.55, 1.0))
		else:
			mat.set_shader_parameter("color", Color(1.0, 0.42, 0.32, 1.0))
		node.transform = Transform3D(Basis.looking_at(dir, Vector3.UP).scaled(Vector3(0.11, 0.11, 2.7)), start)
		node.transparency = 0.0
		node.visible = true
		t["active"] = true
		t["life"] = 0.0
		t["duration"] = _battle_rng.randf_range(0.65, 1.05)
		t["dir"] = dir
		t["speed"] = _battle_rng.randf_range(42.0, 64.0)
		_tracer_spawned += 1
		return


func _spawn_flak_burst() -> void:
	for fl in _flak:
		if fl["active"]:
			continue
		var node: MeshInstance3D = fl["node"]
		var mat: ShaderMaterial = fl["mat"]
		var pos := Vector3(_battle_rng.randf_range(-36.0, 36.0), _battle_rng.randf_range(11.0, 25.0), _battle_rng.randf_range(-78.0, -50.0))
		if _battle_rng.randf() < 0.55:
			mat.set_shader_parameter("color", Color(1.0, 0.72, 0.45, 1.0))
		else:
			mat.set_shader_parameter("color", Color(0.70, 0.90, 1.0, 1.0))
		node.position = pos
		node.scale = Vector3.ONE * 0.35
		node.transparency = 0.0
		node.visible = true
		fl["active"] = true
		fl["life"] = 0.0
		fl["duration"] = _battle_rng.randf_range(0.45, 0.80)
		fl["size"] = _battle_rng.randf_range(1.3, 2.4)
		_flak_spawned += 1
		return


func get_sky_battle_node() -> Node3D:
	return _sky_battle


func get_tracer_count() -> int:
	return _tracers.size()


func get_spawned_tracer_total() -> int:
	return _tracer_spawned


func get_spawned_flak_total() -> int:
	return _flak_spawned


func _build_terrain() -> void:
	terrain = HothTerrain.new()
	terrain.name = "HothTerrain"
	add_child(terrain)


func _build_echo_base() -> void:
	echo_base = EchoBase.new()
	echo_base.name = "EchoBase"
	echo_base.position = ECHO_BASE_POSITION
	echo_base.scale = Vector3.ONE * ECHO_BASE_SCALE
	add_child(echo_base)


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


# --- Gletschertor am Pfadbeginn ------------------------------------------------
## Natürliches Eistor über der Straße: zwei wuchtige Eis-/Felsblöcke, ein
## überhängender Sturz und dahinter eine dunkle Passage. Die Straße läuft sichtbar
## aus der dunklen Öffnung heraus, statt im Nichts zu beginnen.
func _build_glacier_gate() -> void:
	var root := Node3D.new()
	root.name = "GlacierGate"
	add_child(root)
	var z := WAYPOINTS[0].z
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
	# Eckblöcke an den oberen Ecken des Tores: brechen die rechteckige Öffnung auf,
	# sodass der Mund wie ein unregelmäßiges Eistor wirkt (Durchfahrt bleibt frei).
	_add_rock_block(st, Vector3(gx + 1.02, 4.10, z - 1.92), Vector3(1.10, 1.30, 1.15), rock_dark, 0.22, 28)
	_add_rock_block(st, Vector3(gx + 1.02, 4.10, z + 1.92), Vector3(1.10, 1.30, 1.15), rock_mid, -0.20, 29)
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

	# Dunkle Passage hinter dem Tor: ein sich verjüngender Eistunnel mit klaren
	# Tiefenstufen (heller am Mund, fast schwarz am Ende), Gewölbe und zwei Eisspangen.
	# Die Öffnung liest so als echter Tunnel statt als flache dunkle Wand (früher lag
	# eine einzelne dunkle Rückwand direkt hinter dem Mund und wirkte wie ein schwarzes Brett).
	var cave_mat := StandardMaterial3D.new()
	cave_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cave_mat.vertex_color_use_as_albedo = true
	cave_mat.albedo_color = Color.WHITE
	cave_mat.disable_fog = true
	var cave_x := GLACIER_GATE_CAVE_X
	var front_x := gx + 1.42
	var inner_half := open_half - 0.06
	# Stationen von vorn (Mund) nach hinten: x, halbe Breite, Decke, Bandfarbe.
	# Die ersten Bänder sind deutlich hell (Tageslicht am Mund) und dunkeln dann rasch ab;
	# so bleibt die Tiefe auch aus 10–15 m Entfernung als Stufenfolge lesbar.
	# Achtung: Das Unshaded-Material gibt die Vertexfarben direkt als Bildschirmfarben aus
	# (kein Linear-nach-sRGB), deshalb sind hier bewusst kräftige Blautöne angegeben.
	var stations: Array = [
		[front_x, inner_half, open_top - 0.02, Color(0.62, 0.72, 0.84)],
		[-16.36, inner_half - 0.04, open_top - 0.08, Color(0.50, 0.61, 0.75)],
		[-16.72, inner_half - 0.11, open_top - 0.22, Color(0.40, 0.50, 0.65)],
		[-17.08, inner_half - 0.19, open_top - 0.40, Color(0.31, 0.40, 0.55)],
		[-17.45, inner_half - 0.28, open_top - 0.60, Color(0.22, 0.29, 0.42)],
		[-17.85, inner_half - 0.38, open_top - 0.80, Color(0.14, 0.19, 0.29)],
		[cave_x, inner_half - 0.44, open_top - 0.92, Color(0.08, 0.11, 0.18)],
	]
	var cave_st := HothGeometry.begin()
	for i in stations.size() - 1:
		var a: Array = stations[i]
		var b: Array = stations[i + 1]
		var ax0: float = a[0]
		var bx0: float = b[0]
		var ah: float = a[1]
		var bh: float = b[1]
		var at: float = a[2]
		var bt: float = b[2]
		var band: Color = a[3]
		# Linke und rechte Innenwand (leicht abgedunkelt).
		HothGeometry.add_quad(cave_st,
			Vector3(bx0, 0.0, z - bh), Vector3(ax0, 0.0, z - ah),
			Vector3(ax0, at, z - ah), Vector3(bx0, bt, z - bh),
			band.darkened(0.12), Vector3(0.0, 0.0, 1.0))
		HothGeometry.add_quad(cave_st,
			Vector3(bx0, 0.0, z + bh), Vector3(bx0, bt, z + bh),
			Vector3(ax0, at, z + ah), Vector3(ax0, 0.0, z + ah),
			band.darkened(0.12), Vector3(0.0, 0.0, -1.0))
		# Boden (Lichtstreifen am Mund, nach hinten dunkler) und Decke (leicht heller).
		HothGeometry.add_quad(cave_st,
			Vector3(bx0, 0.012, z - bh), Vector3(ax0, 0.012, z - ah),
			Vector3(ax0, 0.012, z + ah), Vector3(bx0, 0.012, z + bh),
			band, Vector3(0.0, 1.0, 0.0))
		HothGeometry.add_quad(cave_st,
			Vector3(bx0, bt, z - bh), Vector3(ax0, at, z - ah),
			Vector3(ax0, at, z + ah), Vector3(bx0, bt, z + bh),
			band.lightened(0.10), Vector3(0.0, -1.0, 0.0))
	# Zwei Eisspangen im Tunnel: senkrechte Streben und Deckenbalken, hell genug für die
	# Silhouette aus der Spielkamera.
	for rib in [[-16.42, 1.82, 4.30, Color(0.78, 0.86, 0.95)], [-16.90, 1.68, 4.02, Color(0.60, 0.71, 0.84)]]:
		var rx: float = rib[0]
		var rh: float = rib[1]
		var rt: float = rib[2]
		var rc: Color = rib[3]
		for side in [-1.0, 1.0]:
			HothGeometry.add_box(cave_st, Vector3(rx, rt * 0.5, z + float(side) * (rh - 0.10)), Vector3(0.26, rt, 0.20), rc)
		HothGeometry.add_box(cave_st, Vector3(rx, rt - 0.12, z), Vector3(0.26, 0.24, (rh - 0.10) * 2.0), rc)
	_add_path_mesh(root, "CaveWalls", HothGeometry.commit(cave_st), cave_mat)
	var back_st := HothGeometry.begin()
	HothGeometry.add_quad(back_st,
		Vector3(cave_x, 0.0, z - inner_half + 0.42), Vector3(cave_x, open_top - 0.90, z - inner_half + 0.42),
		Vector3(cave_x, open_top - 0.90, z + inner_half - 0.42), Vector3(cave_x, 0.0, z + inner_half - 0.42),
		Color(0.055, 0.078, 0.125), Vector3(1.0, 0.0, 0.0))
	_add_path_mesh(root, "CaveBack", HothGeometry.commit(back_st), cave_mat)


# --- Hangartor am Pfadende ------------------------------------------------------
## Pforte vor Echo Base: zwei Stahlpfeiler mit Warnstreifen, ein Querbalken mit
## Lichtleisten und eine Rampe, die die Straße auf das Fundament zum Hangartor führt.
func _build_hangar_gate() -> void:
	var root := Node3D.new()
	root.name = "HangarGate"
	add_child(root)
	var z := WAYPOINTS[WAYPOINTS.size() - 1].z
	var gx := HANGAR_GATE_X
	# Die Rampe beginnt 0,08 m unter dem Straßenende, damit die Fahrbahn sauber in sie
	# einläuft (kein Spalt, keine sichtbare offene Straßenkante).
	var ramp_x0 := 13.44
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
	# Warnfarbe klar und sauber: kräftiges Amber mit leichtem Eigenglühen, kaum Schmutz
	# (vorher wirkte das Gelb unter dem kühlen Licht schmutzig olivgrün).
	var paint_mat := SurfaceLibrary.colored("concrete", Color(1.0, 0.64, 0.12), {
		"panel_seed": 4.0, "panel_strength": 0.0, "snow_amount": 0.05, "frost": 0.03, "grime": 0.10,
		"wear": 0.08, "tint_variation": 0.03, "sparkle": 0.0, "roughness_base": 0.55, "self_light": 0.16,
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
