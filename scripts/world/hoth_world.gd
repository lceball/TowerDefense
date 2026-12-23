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

var terrain: HothTerrain
var echo_base: EchoBase
var star_destroyer: StarDestroyer
var weather: HothWeather
var speeders: Array[SkySpeeder] = []

var _beacons: Array[Dictionary] = []
var _entry_lights: Array[Dictionary] = []
var _time := 0.0


func _ready() -> void:
	_build_path_curve()
	_build_path_visual()
	_build_beacons()
	_build_entry_posts()
	_build_terrain()
	_build_echo_base()
	_build_glacier_gate()
	_build_hangar_gate()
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


## Wendet die Grafikwerte (Qualität, Einzeloptionen, Schneefall) auf Partikel und Beleuchtung an.
func apply_graphics(graphics: Dictionary) -> void:
	if weather != null:
		weather.apply_settings(str(graphics.get("snow", "normal")), str(graphics.get("quality", "high")))
	var env := get_environment()
	if env != null:
		env.apply_graphics(GameSettings.effective_graphics(graphics))


## Wendet Grafikqualität und Schneefall auf Partikel und Beleuchtung an.
func apply_quality(quality: String, snow_level: String) -> void:
	if weather != null:
		weather.apply_settings(snow_level, quality)
	var env := get_environment()
	if env != null:
		env.apply_quality(quality)


## Mittellinie der Straße mit runden Ecken (XZ). Gegner folgen derselben Linie.
func road_centerline_2d() -> Array[Vector2]:
	var corners: Array[Vector2] = []
	for point in WAYPOINTS:
		corners.append(Vector2(point.x, point.z))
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
	# Dichte, stetige Mittellinie mit runden 90°-Ecken: Straße, Wälle, Markierungen,
	# Pfosten und Felsen folgen alle derselben Linie.
	var pts := road_centerline_2d()
	var root := Node3D.new()
	root.name = "PathVisual"
	add_child(root)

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
	var start_z := WAYPOINTS[0].z
	var start_pts: Array[Vector2] = [Vector2(GLACIER_GATE_ROAD_END_X, start_z), Vector2(WAYPOINTS[0].x, start_z)]
	_add_path_mesh(root, "StartRoad", HothGeometry.build_road_camber(start_pts, 0.98, 0.036, 0.020), road_mat)
	_add_path_mesh(root, "StartSheen", HothGeometry.build_road_strip(start_pts, 0.86, 0.0, 0.060), drift_mat)
	for side in [-1.0, 1.0]:
		_add_path_mesh(root, "StartEdge%+.0f" % side, HothGeometry.build_road_strip(start_pts, 0.032, float(side) * 0.885, 0.041), edge_mat)
	# Schneewälle bis an die Torpfeiler weiterführen, damit kein Schnitt im Nichts bleibt.
	var start_bank_pts: Array[Vector2] = [Vector2(-16.25, start_z), Vector2(WAYPOINTS[0].x, start_z)]
	for side in [-1.0, 1.0]:
		_add_path_mesh(root, "StartBank%+.0f" % side, HothGeometry.build_plowed_banks(start_bank_pts, 0.98, float(side), Color(0.80, 0.86, 0.94), Color(0.62, 0.72, 0.86)), bank_mat, true)
	var end_z := WAYPOINTS[WAYPOINTS.size() - 1].z
	var end_pts: Array[Vector2] = []
	for i in range(maxi(0, pts.size() - 6), pts.size()):
		end_pts.append(pts[i])
	end_pts.append(Vector2(13.52, end_z))
	_add_path_mesh(root, "ApronRoad", HothGeometry.build_road_camber(end_pts, 0.98, 0.036, 0.020), road_mat)
	_add_path_mesh(root, "ApronSheen", HothGeometry.build_road_strip(end_pts, 0.86, 0.0, 0.060), drift_mat)
	var end_bank_pts: Array[Vector2] = [Vector2(WAYPOINTS[WAYPOINTS.size() - 1].x, end_z), Vector2(13.5, end_z)]
	for side in [-1.0, 1.0]:
		_add_path_mesh(root, "EndBank%+.0f" % side, HothGeometry.build_plowed_banks(end_bank_pts, 0.98, float(side), Color(0.80, 0.86, 0.94), Color(0.62, 0.72, 0.86)), bank_mat, true)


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
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	box.material = SurfaceLibrary.create("ice_chunk", {"base_color": Color(0.58, 0.80, 0.95)})
	var transforms: Array[Transform3D] = []
	for s in _sample_path(pts, 1.55, 0.6):
		if rng.randf() < 0.42:
			continue
		var p: Vector2 = s["pos"]
		var n: Vector2 = s["n"]
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var q := p + n * (side * rng.randf_range(0.965, 1.035))
		var sc := Vector3(rng.randf_range(0.14, 0.28), rng.randf_range(0.035, 0.075), rng.randf_range(0.08, 0.17))
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
		b = b.rotated(Vector3.RIGHT, rng.randf_range(-0.18, 0.18))
		b = b.rotated(Vector3.FORWARD, rng.randf_range(-0.22, 0.22))
		b = b.scaled(sc)
		transforms.append(Transform3D(b, Vector3(q.x, 0.020, q.y)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = box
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
			# Dunkler Pfosten mit Stahlring und leuchtender Warnkappe.
			HothGeometry.add_cyl(solid, Vector3(q.x, 0.27, q.y), 0.026, 0.045, 0.54, 8, dark)
			HothGeometry.add_cyl(solid, Vector3(q.x, 0.36, q.y), 0.060, 0.060, 0.05, 10, steel)
			HothGeometry.add_cyl(glow, Vector3(q.x, 0.56, q.y), 0.040, 0.040, 0.085, 8, amber)
			HothGeometry.add_sphere(glow, Vector3(q.x, 0.625, q.y), 0.050, amber, 8, 5)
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
	var snow_mat := SurfaceLibrary.create("snow", {
		"base_color": Color(0.76, 0.83, 0.93), "detail_scale": 1.6, "bump_height": 0.008,
		"self_light": 0.05, "sparkle": 0.35,
	})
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
	var red := Color(1.0, 0.42, 0.30)
	# Rote Warnleuchten links und rechts am Eingang des Gletschertors.
	var offsets: Array[Vector3] = [Vector3(-15.78, 0.0, -5.35), Vector3(-15.78, 0.0, -1.65)]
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
	# Linker und rechter Pfeiler aus gestapelten Blöcken, leicht verdreht.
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
	for side_blocks in pillars:
		for entry in side_blocks:
			var center: Vector3 = entry[0]
			var size: Vector3 = entry[1]
			var col: Color = entry[2]
			var yaw: float = entry[3]
			HothGeometry.add_box_basis(st, center, size, col, Basis(Vector3.UP, yaw))
	# Sturz über der Öffnung mit vorspringender Eiszunge.
	HothGeometry.add_box(st, Vector3(gx - 0.05, 5.55, z), Vector3(2.90, 1.90, 8.40), rock_mid)
	HothGeometry.add_box_basis(st, Vector3(gx + 0.90, 5.05, z), Vector3(1.30, 1.15, 3.40), rock_light, Basis(Vector3.UP, -0.03))
	HothGeometry.add_box_basis(st, Vector3(gx - 0.25, 6.72, z - 2.30), Vector3(2.40, 1.10, 3.20), rock_dark, Basis(Vector3.UP, 0.05))
	HothGeometry.add_box_basis(st, Vector3(gx + 0.05, 6.78, z + 1.70), Vector3(2.20, 1.30, 2.80), rock_mid, Basis(Vector3.UP, -0.06))
	HothGeometry.add_box_basis(st, Vector3(gx - 1.05, 2.90, z - 2.95), Vector3(1.20, 4.20, 1.10), rock_light, Basis(Vector3.UP, 0.04))
	HothGeometry.add_box_basis(st, Vector3(gx - 1.05, 2.80, z + 2.90), Vector3(1.20, 4.00, 1.10), rock_mid, Basis(Vector3.UP, -0.05))
	# Zackige Eissäulen an den Flanken und auf dem Sturz.
	var spikes: Array = [
		[Vector3(gx + 1.25, 1.55, z - 3.45), 0.80, 3.50],
		[Vector3(gx + 1.15, 1.25, z + 3.35), 0.72, 3.00],
		[Vector3(gx + 1.35, 1.30, z - 4.35), 0.62, 2.60],
		[Vector3(gx + 1.30, 1.20, z + 4.20), 0.66, 2.80],
		[Vector3(gx + 0.35, 7.15, z - 3.20), 0.62, 2.20],
		[Vector3(gx - 0.35, 7.05, z + 2.70), 0.66, 2.40],
		[Vector3(gx + 0.15, 6.60, z + 0.40), 0.55, 1.90],
		[Vector3(gx + 0.50, 6.95, z - 4.80), 0.50, 1.70],
	]
	for entry in spikes:
		var c: Vector3 = entry[0]
		HothGeometry.add_cyl(st, c, 0.04, float(entry[1]), float(entry[2]), 6, ice_col)
	var rock_mat := SurfaceLibrary.create("rock", {
		"use_vertex_color": true, "vertex_color_srgb": false, "world_space": true,
		"snow_amount": 0.92, "frost": 0.45, "strata": 0.0, "detail_scale": 0.8, "bump_height": 0.05,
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

	# Zwei Pfortenpfeiler links und rechts der Straße.
	for side in [-1.0, 1.0]:
		var pz: float = z + float(side) * 1.66
		HothGeometry.add_box(st_concrete, Vector3(gx, 0.25, pz), Vector3(0.66, 0.62, 0.62), Color(0.40, 0.50, 0.62))
		HothGeometry.add_box(st_steel, Vector3(gx, 1.66, pz), Vector3(0.36, 2.30, 0.36), Color.WHITE)
		# Warnstreifen an der Vorderseite (Blickrichtung Kamera/Straße).
		for k in 5:
			HothGeometry.add_box(st_paint, Vector3(gx - 0.195, 0.82 + float(k) * 0.40, pz), Vector3(0.035, 0.17, 0.30), Color.WHITE)
		# Lichtleisten an der Innenseite der Pfeiler.
		HothGeometry.add_box(st_cyan, Vector3(gx - 0.10, 1.55, pz - float(side) * 0.195), Vector3(0.07, 1.55, 0.045), Color.WHITE)
		# Warnleuchte oben auf dem Pfeiler.
		HothGeometry.add_sphere(st_amber, Vector3(gx, 3.24, pz), 0.085, Color.WHITE, 12, 6)
		# Schneekappen an Fuß und Kopf des Pfeilers.
		HothGeometry.add_sphere(st_snow, Vector3(gx, 0.56, pz), 1.0, Color.WHITE, 16, 8, Basis.IDENTITY, Vector3(0.40, 0.13, 0.38))
		HothGeometry.add_sphere(st_snow, Vector3(gx + 0.05, 0.04, pz), 1.0, Color.WHITE, 16, 8, Basis.IDENTITY, Vector3(0.54, 0.20, 0.50))
	# Querbalken über der Straße mit Lichtleisten und Schnee obendrauf.
	HothGeometry.add_box(st_steel, Vector3(gx, 2.98, z), Vector3(0.50, 0.34, 4.00), Color.WHITE)
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(st_steel, Vector3(gx, 2.98, z + float(side) * 1.80), Vector3(0.62, 0.42, 0.46), Color(0.56, 0.62, 0.68))
	HothGeometry.add_box(st_cyan, Vector3(gx, 2.785, z), Vector3(0.60, 0.07, 3.00), Color.WHITE)
	HothGeometry.add_box(st_cyan, Vector3(gx - 0.265, 2.99, z), Vector3(0.05, 0.10, 2.80), Color.WHITE)
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(st_amber, Vector3(gx - 0.268, 2.99, z + float(side) * 1.62), Vector3(0.05, 0.13, 0.22), Color.WHITE)
	HothGeometry.add_box(st_snow, Vector3(gx, 3.205, z), Vector3(0.46, 0.11, 3.60), Color.WHITE)

	_add_path_mesh(root, "HangarConcrete", HothGeometry.commit(st_concrete), concrete_mat, true)
	_add_path_mesh(root, "HangarSteel", HothGeometry.commit(st_steel), steel_mat, true)
	_add_path_mesh(root, "HangarPaint", HothGeometry.commit(st_paint), paint_mat, true)
	_add_path_mesh(root, "HangarCyan", HothGeometry.commit(st_cyan), cyan)
	_add_path_mesh(root, "HangarAmber", HothGeometry.commit(st_amber), amber)
	_add_path_mesh(root, "HangarSnow", HothGeometry.commit(st_snow), snow_mat, true)
