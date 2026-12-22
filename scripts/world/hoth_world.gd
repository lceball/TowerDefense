class_name HothWorld
extends Node3D
## Hoth-Welt: Schneeterrain, Eisgipfel, Pfad als Schneerinne, Leuchtfeuer,
## Echo Base, Sternenzerstörer, Snowspeeder und atmosphärische Partikel.
## Pfad, Wegpunkte und Bauplätze bleiben dieselben wie in Schritt 1/2, damit
## Gegnerlogik, Bauplätze und Klicks unverändert funktionieren.

const PATH_Y := 0.08
const PATH_WIDTH := 1.8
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
const STAR_DESTROYER_POSITION := Vector3(430.0, 150.0, -760.0)
const STAR_DESTROYER_ROTATION := Vector3(4.0, 190.0, -18.0)

const BEACON_CYAN := Color(0.35, 0.78, 1.0)
const BEACON_AMBER := Color(1.0, 0.65, 0.34)

@onready var path: Path3D = $Path
@onready var spots_root: Node3D = $Spots

var build_spots: Array[BuildSpot] = []
var terrain: HothTerrain
var echo_base: EchoBase
var star_destroyer: StarDestroyer
var weather: HothWeather
var speeders: Array[SkySpeeder] = []

var _beacons: Array[Dictionary] = []
var _entry_lights: Array[Dictionary] = []
var _time := 0.0


func _ready() -> void:
	_collect_build_spots()
	_build_path_curve()
	_build_path_visual()
	_build_beacons()
	_build_entry_posts()
	_build_terrain()
	_build_echo_base()
	_build_star_destroyer()
	_build_speeders()
	_build_weather()


func _process(delta: float) -> void:
	_time += delta
	_pulse_lights(_beacons)
	_pulse_lights(_entry_lights)


func _pulse_lights(lights: Array[Dictionary]) -> void:
	for entry in lights:
		var mat: StandardMaterial3D = entry["material"]
		var phase: float = entry["phase"]
		var base_energy: float = entry["energy"]
		mat.emission_energy_multiplier = base_energy + 0.55 * sin(_time * 2.7 + phase)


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


func get_beacon_count() -> int:
	return _beacons.size()


## Wendet Grafikqualität und Schneefall auf Partikel und Beleuchtung an.
func apply_quality(quality: String, snow_level: String) -> void:
	if weather != null:
		weather.apply_settings(snow_level, quality)
	var env := get_environment()
	if env != null:
		env.apply_quality(quality)


func _collect_build_spots() -> void:
	build_spots.clear()
	for child in spots_root.get_children():
		var spot := child as BuildSpot
		if spot != null:
			spot.spot_index = build_spots.size()
			build_spots.append(spot)


func _build_path_curve() -> void:
	var curve := Curve3D.new()
	for point in WAYPOINTS:
		curve.add_point(point)
	path.curve = curve


func path_points_2d() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for point in WAYPOINTS:
		out.append(Vector2(point.x, point.z))
	return out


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
	var pts := path_points_2d()
	var root := Node3D.new()
	root.name = "PathVisual"
	add_child(root)

	# Packeisfahrbahn (deutlich bläulicher als der Schnee, glänzend)
	var road_mat := _path_material(Color(0.36, 0.52, 0.74), 0.42, 0.14, 0.25)
	_add_path_mesh(root, "IceRoad", HothGeometry.build_ribbon(pts, 0.98, 0.0, 0.040, 0.96, Color(0.36, 0.52, 0.74)), road_mat)
	# Heller Eisschimmer in der Mitte
	var sheen_mat := _path_material(Color(0.72, 0.84, 0.95), 0.22, 0.15)
	_add_path_mesh(root, "IceSheen", HothGeometry.build_ribbon(pts, 0.20, 0.0, 0.058, 0.96, Color(0.72, 0.84, 0.95)), sheen_mat)
	# Zwei feste Spurrillen
	var rut_mat := _path_material(Color(0.22, 0.36, 0.58), 0.62, 0.08)
	for side in [-1.0, 1.0]:
		_add_path_mesh(root, "Rut%+.0f" % side, HothGeometry.build_ribbon(pts, 0.10, float(side) * 0.36, 0.068, 0.96, Color(0.22, 0.36, 0.58)), rut_mat)
	# Aufgeworfene Schneewälle links und rechts (werfen weiche Schatten)
	var bank_mat := _path_material(Color.WHITE, 0.9, 0.0)
	for side in [-1.0, 1.0]:
		var bank_mesh := HothGeometry.build_banks(pts, 0.98, float(side), Color(0.97, 0.99, 1.0), Color(0.84, 0.91, 0.98))
		_add_path_mesh(root, "SnowBank%+.0f" % side, bank_mesh, bank_mat, true)


# --- Leuchtfeuer an den Pfadecken -------------------------------------------------

func _make_beacon(pos: Vector3, color: Color, phase: float, list: Array[Dictionary], with_base: bool = true) -> Node3D:
	var beacon := Node3D.new()
	beacon.position = pos
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.26, 0.33, 0.43)
	dark.metallic = 0.35
	dark.roughness = 0.5
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.56, 0.66, 0.78)
	metal.metallic = 0.55
	metal.roughness = 0.38
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = color
	lamp.emission_enabled = true
	lamp.emission = color
	lamp.emission_energy_multiplier = 2.2
	lamp.roughness = 0.3

	var y0 := 0.0
	if with_base:
		var base_mesh := CylinderMesh.new()
		base_mesh.top_radius = 0.24
		base_mesh.bottom_radius = 0.34
		base_mesh.height = 0.26
		base_mesh.radial_segments = 12
		var base := MeshInstance3D.new()
		base.name = "Base"
		base.mesh = base_mesh
		base.material_override = dark
		base.position = Vector3(0.0, 0.13, 0.0)
		beacon.add_child(base)
		y0 = 0.26

	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.055
	pole_mesh.bottom_radius = 0.08
	pole_mesh.height = 1.15
	pole_mesh.radial_segments = 10
	var pole := MeshInstance3D.new()
	pole.name = "Pole"
	pole.mesh = pole_mesh
	pole.material_override = metal
	pole.position = Vector3(0.0, y0 + 0.575, 0.0)
	pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	beacon.add_child(pole)

	var cage_mesh := CylinderMesh.new()
	cage_mesh.top_radius = 0.16
	cage_mesh.bottom_radius = 0.19
	cage_mesh.height = 0.36
	cage_mesh.radial_segments = 12
	var lamp_mesh := MeshInstance3D.new()
	lamp_mesh.name = "Lamp"
	lamp_mesh.mesh = cage_mesh
	lamp_mesh.material_override = lamp
	lamp_mesh.position = Vector3(0.0, y0 + 1.34, 0.0)
	beacon.add_child(lamp_mesh)

	var cap_mesh := CylinderMesh.new()
	cap_mesh.top_radius = 0.05
	cap_mesh.bottom_radius = 0.22
	cap_mesh.height = 0.14
	cap_mesh.radial_segments = 12
	var cap := MeshInstance3D.new()
	cap.name = "Cap"
	cap.mesh = cap_mesh
	cap.material_override = dark
	cap.position = Vector3(0.0, y0 + 1.61, 0.0)
	beacon.add_child(cap)

	# Kleines Schneehäufchen am Fuß
	var snow_mesh := SphereMesh.new()
	snow_mesh.radius = 0.42
	snow_mesh.height = 0.84
	snow_mesh.radial_segments = 12
	snow_mesh.rings = 6
	var snow_mat := StandardMaterial3D.new()
	snow_mat.albedo_color = Color(0.91, 0.95, 0.995)
	snow_mat.roughness = 0.92
	var snow := MeshInstance3D.new()
	snow.name = "Snow"
	snow.mesh = snow_mesh
	snow.material_override = snow_mat
	snow.position = Vector3(0.06, 0.04, 0.05)
	snow.scale = Vector3(1.25, 0.28, 1.05)
	beacon.add_child(snow)

	list.append({"material": lamp, "phase": phase, "energy": 2.2})
	return beacon


func _build_beacons() -> void:
	var root := Node3D.new()
	root.name = "Beacons"
	add_child(root)
	for i in range(1, WAYPOINTS.size() - 1):
		var prev := Vector2(WAYPOINTS[i - 1].x, WAYPOINTS[i - 1].z)
		var corner := Vector2(WAYPOINTS[i].x, WAYPOINTS[i].z)
		var next := Vector2(WAYPOINTS[i + 1].x, WAYPOINTS[i + 1].z)
		var a := (prev - corner).normalized()
		var b := (next - corner).normalized()
		var bis := a + b
		if bis.length() < 0.1:
			continue
		bis = bis.normalized()
		var pos2 := corner + bis * 1.92
		var color := BEACON_CYAN if i % 2 == 1 else BEACON_AMBER
		var beacon := _make_beacon(Vector3(pos2.x, 0.0, pos2.y), color, float(i) * 1.15, _beacons)
		beacon.name = "Beacon%d" % i
		root.add_child(beacon)


func _build_entry_posts() -> void:
	var root := Node3D.new()
	root.name = "EntryPosts"
	add_child(root)
	var red := Color(1.0, 0.42, 0.30)
	var offsets: Array[Vector3] = [Vector3(-16.9, 0.0, -5.2), Vector3(-16.9, 0.0, -1.8)]
	for i in offsets.size():
		var post := _make_beacon(offsets[i], red, 0.6 + float(i) * 1.7, _entry_lights)
		post.name = "EntryPost%d" % i
		root.add_child(post)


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
