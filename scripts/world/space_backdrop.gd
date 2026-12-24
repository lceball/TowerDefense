extends Node3D
## Lebendige Weltraum-Kulisse für den Hauptbildschirm: ein imperialer Sternenzerstörer,
## ein Venator-Sternenzerstörer der Republik, ein großer Eisplanet mit kleinem Mond,
## TIE-Jäger-Rotte und X-Flügler-Staffel auf Patrouillenflug, treibende Asteroiden,
## Sternschnuppen mit Schweif und Laserblitze zwischen den Jägern. Liegt weit über
## der Hoth-Karte und wird nur im Hauptmenü gezeigt. Alle Bewegungen sind weich und
## wiederholen sich ohne Sprünge; bei t = 0 stehen die Schiffe auf ihrer Grundpose.

const STAR_DESTROYER_SCRIPT := preload("res://scripts/world/star_destroyer.gd")
const VENATOR_SCRIPT := preload("res://scripts/world/venator_star_destroyer.gd")
const FIGHTER_SCRIPT := preload("res://scripts/world/space_fighter.gd")
const PLANET_SHADER := preload("res://shaders/space_planet.gdshader")
const STREAK_SHADER := preload("res://shaders/space_streak.gdshader")
const GEO := preload("res://scripts/world/hoth_geometry.gd")
const SURFACES := preload("res://scripts/world/surface_library.gd")
const ORIGIN := Vector3(0.0, 900.0, 0.0)
## Lichtrichtung im Weltraum (kommt von links oben vorn, zur Menü-Kamera hin).
const SPACE_LIGHT_DIR := Vector3(-0.52, 0.46, 0.72)

const SD_BASE_POSITION := Vector3(-22.0, 62.0, -112.0)
const SD_BASE_ROTATION := Vector3(2.0, -24.0, -13.0)
## Nase des Sternenzerstörers (lokale +X-Achse) in Weltkoordinaten.
const SD_FORWARD := Vector3(0.9135, 0.0, 0.4067)
const VENATOR_BASE_POSITION := Vector3(14.0, 10.0, -94.0)
const VENATOR_BASE_ROTATION := Vector3(-4.0, 198.0, 10.0)
## Nase des Venators (lokale +X-Achse) in Weltkoordinaten.
const VENATOR_FORWARD := Vector3(-0.9511, 0.0, 0.3090)
## Frei im Bild unten mittig (nicht hinter dem Menü-Panel) und vollständig sichtbar.
const PLANET_POSITION := Vector3(170.0, -170.0, -890.0)
const PLANET_RADIUS := 175.0
## Schräg von links oben: der Terminator liegt sichtbar über der rechten unteren Hälfte.
const PLANET_LIGHT_DIR := Vector3(-0.94, 0.30, -0.10)
## Links unterhalb des Planeten, frei zwischen Leittext und Planet (vorher hinter dem Menü-Panel bzw. den Jägern versteckt).
const MOON_POSITION := Vector3(-153.0, -287.0, -800.0)
const MOON_RADIUS := 22.0
const FIGHTER_SCALE := 2.0

var star_destroyer: Node3D
var venator: Node3D
var planet: MeshInstance3D
var moon: MeshInstance3D

var _time: float = 0.0
var _rng := RandomNumberGenerator.new()
var _fighters: Array[Dictionary] = []
var _fighter_nodes: Array[Node3D] = []
var _engine_nodes: Array[Dictionary] = []
var _engine_mats: Array[Dictionary] = []
var _meteors: Array[Dictionary] = []
var _meteor_timer: float = 0.7
var _meteors_spawned: int = 0
var _lasers: Array[Dictionary] = []
var _laser_timer: float = 0.45
var _lasers_spawned: int = 0
var _debris: Array[Dictionary] = []
var _debris_mm: MultiMesh = null
var _debris_root: MultiMeshInstance3D = null


func _ready() -> void:
	position = ORIGIN
	_rng.seed = 424242
	_build_ships()
	_collect_engines()
	_build_debris()
	_build_fighters()
	_build_meteors()
	_build_lasers()
	_update_animation(0.0)


func _process(delta: float) -> void:
	# Im Kampf ist die Kulisse ausgeblendet und muss nicht weiter animiert werden.
	if not visible:
		return
	_update_animation(delta)


# --- Aufbau -------------------------------------------------------------------

func _build_ships() -> void:
	star_destroyer = STAR_DESTROYER_SCRIPT.new()
	star_destroyer.name = "MenuStarDestroyer"
	star_destroyer.position = SD_BASE_POSITION
	star_destroyer.rotation_degrees = SD_BASE_ROTATION
	star_destroyer.scale = Vector3.ONE * 0.47
	add_child(star_destroyer)

	venator = VENATOR_SCRIPT.new()
	venator.name = "MenuVenator"
	venator.position = VENATOR_BASE_POSITION
	venator.rotation_degrees = VENATOR_BASE_ROTATION
	venator.scale = Vector3.ONE * 0.44
	add_child(venator)

	planet = MeshInstance3D.new()
	planet.name = "IcePlanet"
	# Facettierte Low-Poly-Kugel aus gleichmäßigen Dreiecken (Ikosaeder, 1280 Facetten,
	# flache Normalen je Fläche) – keine sichtbaren Längen-/Breitengrad-Streifen.
	var st := GEO.begin()
	GEO.add_icosphere(st, Vector3.ZERO, 1.0, Color.WHITE, 3)
	planet.mesh = GEO.commit(st)
	var mat := ShaderMaterial.new()
	mat.shader = PLANET_SHADER
	mat.set_shader_parameter("light_dir", PLANET_LIGHT_DIR.normalized())
	planet.material_override = mat
	planet.position = PLANET_POSITION
	planet.scale = Vector3.ONE * PLANET_RADIUS
	planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(planet)

	# Kleiner, graublauer Eis-Mond, der den Planeten langsam umkreist.
	moon = MeshInstance3D.new()
	moon.name = "Moon"
	var moon_st := GEO.begin()
	GEO.add_icosphere(moon_st, Vector3.ZERO, 1.0, Color.WHITE, 2)
	moon.mesh = GEO.commit(moon_st)
	var moon_mat := ShaderMaterial.new()
	moon_mat.shader = PLANET_SHADER
	moon_mat.set_shader_parameter("light_dir", PLANET_LIGHT_DIR.normalized())
	moon_mat.set_shader_parameter("ice_light", Color(0.80, 0.83, 0.88))
	moon_mat.set_shader_parameter("ice_mid", Color(0.44, 0.48, 0.56))
	moon_mat.set_shader_parameter("ice_deep", Color(0.10, 0.12, 0.17))
	moon_mat.set_shader_parameter("rock_color", Color(0.34, 0.36, 0.42))
	moon_mat.set_shader_parameter("rim_color", Color(0.48, 0.60, 0.82))
	moon_mat.set_shader_parameter("ice_amount", 1.0)
	moon_mat.set_shader_parameter("cloud_amount", 0.0)
	moon_mat.set_shader_parameter("spin_speed", 0.03)
	moon.material_override = moon_mat
	moon.position = MOON_POSITION
	moon.scale = Vector3.ONE * MOON_RADIUS
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(moon)


func _collect_engines() -> void:
	for ship in [star_destroyer, venator]:
		var engines: Node = ship.get_node_or_null("Engines") as Node
		if engines == null:
			continue
		var ship_phase := 0.0 if ship == star_destroyer else 2.1
		var seen_mats: Array = []
		for i in engines.get_child_count():
			var glow := engines.get_child(i) as MeshInstance3D
			if glow == null:
				continue
			_engine_nodes.append({"node": glow, "base": glow.scale, "phase": float(i) * 1.37 + ship_phase})
			var mat := glow.material_override as StandardMaterial3D
			if mat != null and not seen_mats.has(mat):
				seen_mats.append(mat)
				_engine_mats.append({"mat": mat, "base": mat.emission_energy_multiplier, "phase": ship_phase + 0.4})


## Treibende Asteroiden und Eisbrocken im Mittelgrund: geben Tiefe und Bewegung.
func _build_debris() -> void:
	var rock := GEO.build_rock_mesh(0.37)
	var mat := SURFACES.create("rock", {
		"use_vertex_color": false, "base_color": Color(0.33, 0.37, 0.46),
		"snow_amount": 0.0, "frost": 0.10, "strata": 0.55, "wear": 0.28, "grime": 0.18,
		"sparkle": 0.0, "micro_amount": 0.25, "detail_scale": 1.0, "bump_height": 0.035,
	}, true)
	rock.surface_set_material(0, mat)
	_debris_mm = MultiMesh.new()
	_debris_mm.transform_format = MultiMesh.TRANSFORM_3D
	_debris_mm.mesh = rock
	var rng := RandomNumberGenerator.new()
	rng.seed = 771102
	var count := 22
	for i in count:
		var base := Vector3(rng.randf_range(-118.0, 118.0), rng.randf_range(-30.0, 86.0), rng.randf_range(-186.0, -96.0))
		var scale := rng.randf_range(1.2, 3.8)
		var axis := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
		_debris.append({
			"base": base,
			"drift": Vector3(rng.randf_range(1.2, 3.4), rng.randf_range(-0.25, 0.25), 0.0),
			"axis": axis,
			"spin": rng.randf_range(0.05, 0.22) * (1.0 if rng.randf() > 0.5 else -1.0),
			"phase": rng.randf_range(0.0, TAU),
			"scale": Vector3(scale * rng.randf_range(0.8, 1.25), scale * rng.randf_range(0.7, 1.05), scale * rng.randf_range(0.8, 1.2)),
		})
	_debris_mm.instance_count = count
	_debris_root = MultiMeshInstance3D.new()
	_debris_root.name = "Debris"
	_debris_root.multimesh = _debris_mm
	_debris_root.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_debris_root)
	_update_debris()


func _update_debris() -> void:
	if _debris_mm == null:
		return
	var t := _time
	for i in _debris.size():
		var d: Dictionary = _debris[i]
		var base: Vector3 = d["base"]
		var drift: Vector3 = d["drift"]
		var pos := base + drift * t
		pos.x = fposmod(pos.x + 130.0, 260.0) - 130.0
		pos.y = fposmod(pos.y + 30.0, 116.0) - 30.0
		var basis := Basis(d["axis"], float(d["phase"]) + t * float(d["spin"])).scaled(d["scale"])
		_debris_mm.set_instance_transform(i, Transform3D(basis, pos))


func _build_fighters() -> void:
	# Vier TIE-Jäger kreisen als Rotte über dem Sternenzerstörer, drei X-Flügler
	# fliegen gegenläufig um den Venator.
	var specs: Array[Dictionary] = [
		# Gleichmäßig über die Bahn verteilt, damit die Jäger im Menü nie zu einem Knäuel
		# übereinanderliegen (vorher lagen alle Phasen dicht beieinander).
		{"kind": "tie", "center": Vector3(-22.0, 78.0, -106.0), "rx": 46.0, "rz": 15.0, "y_amp": 4.0, "speed": 0.19, "phase": 0.0, "dy": 0.0},
		{"kind": "tie", "center": Vector3(-22.0, 78.0, -106.0), "rx": 46.0, "rz": 15.0, "y_amp": 4.0, "speed": 0.19, "phase": 1.55, "dy": 3.4},
		{"kind": "tie", "center": Vector3(-22.0, 78.0, -106.0), "rx": 46.0, "rz": 15.0, "y_amp": 4.0, "speed": 0.19, "phase": 3.10, "dy": -2.6},
		{"kind": "tie", "center": Vector3(-22.0, 78.0, -106.0), "rx": 46.0, "rz": 15.0, "y_amp": 4.0, "speed": 0.19, "phase": 4.65, "dy": 1.2},
		{"kind": "xwing", "center": Vector3(-8.0, -12.0, -90.0), "rx": 42.0, "rz": 14.0, "y_amp": 2.6, "speed": -0.22, "phase": 0.10, "dy": 0.0},
		{"kind": "xwing", "center": Vector3(-8.0, -12.0, -90.0), "rx": 42.0, "rz": 14.0, "y_amp": 2.6, "speed": -0.22, "phase": 2.15, "dy": 2.0},
		{"kind": "xwing", "center": Vector3(-8.0, -12.0, -90.0), "rx": 42.0, "rz": 14.0, "y_amp": 2.6, "speed": -0.22, "phase": 4.20, "dy": -1.8},
	]
	for i in specs.size():
		var spec: Dictionary = specs[i]
		var fighter: Node3D = FIGHTER_SCRIPT.new()
		fighter.name = "Fighter%d" % i
		fighter.setup(str(spec["kind"]))
		add_child(fighter)
		_fighter_nodes.append(fighter)
		_fighters.append({
			"node": fighter,
			"kind": str(spec["kind"]),
			"center": spec["center"],
			"rx": float(spec["rx"]),
			"rz": float(spec["rz"]),
			"y_amp": float(spec["y_amp"]),
			"speed": float(spec["speed"]),
			"phase": float(spec["phase"]),
			"dy": float(spec["dy"]),
		})
	_update_fighters(0.0)


func _make_streak_mesh(color: Color, core_boost: float, tail_fade: float, radial: int, rings: int) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = radial
	mesh.rings = rings
	var mat := ShaderMaterial.new()
	mat.shader = STREAK_SHADER
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("core_boost", core_boost)
	mat.set_shader_parameter("tail_fade", tail_fade)
	mesh.material = mat
	return mesh


func _build_meteors() -> void:
	var mesh := _make_streak_mesh(Color(0.82, 0.92, 1.0, 0.95), 3.2, 1.8, 10, 6)
	for i in 4:
		var mi := MeshInstance3D.new()
		mi.name = "Meteor%d" % i
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_meteors.append({"node": mi, "active": false, "life": 0.0, "duration": 0.9, "dir": Vector3.ZERO, "speed": 0.0})


func _build_lasers() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	for i in 10:
		var mat := ShaderMaterial.new()
		mat.shader = STREAK_SHADER
		mat.set_shader_parameter("color", Color(0.45, 1.0, 0.55, 1.0))
		mat.set_shader_parameter("core_boost", 2.6)
		mat.set_shader_parameter("tail_fade", 1.1)
		var mi := MeshInstance3D.new()
		mi.name = "LaserBolt%d" % i
		mi.mesh = mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_lasers.append({"node": mi, "mat": mat, "active": false, "life": 0.0, "duration": 1.0, "dir": Vector3.ZERO, "speed": 0.0})


# --- Animation ----------------------------------------------------------------

func _update_animation(delta: float) -> void:
	_time += maxf(delta, 0.0)
	_update_capital_ships()
	_update_engines()
	_update_debris()
	_update_fighters(_time)
	_update_meteors(delta)
	_update_lasers(delta)


func _update_capital_ships() -> void:
	var t := _time
	star_destroyer.position = SD_BASE_POSITION \
		+ Vector3(0.0, sin(t * 0.34) * 1.5, sin(t * 0.21) * 0.9) \
		+ SD_FORWARD * (sin(t * 0.11) * 5.0)
	star_destroyer.rotation_degrees = SD_BASE_ROTATION + Vector3(sin(t * 0.19) * 0.7, sin(t * 0.13) * 1.4, sin(t * 0.27) * 1.7)
	venator.position = VENATOR_BASE_POSITION \
		+ Vector3(sin(t * 0.17) * 1.4, sin(t * 0.29) * 1.3, sin(t * 0.23) * 0.8) \
		+ VENATOR_FORWARD * (sin(t * 0.09) * 4.0)
	venator.rotation_degrees = VENATOR_BASE_ROTATION + Vector3(sin(t * 0.22) * 0.9, sin(t * 0.15) * 1.6, sin(t * 0.31) * 1.9)
	# Langsame Drehung des Planeten mit leichter Achsenschwankung.
	planet.rotation = Vector3(deg_to_rad(-12.0) + sin(t * 0.15) * 0.02, t * 0.018, deg_to_rad(8.0) + sin(t * 0.11) * 0.02)
	if moon != null:
		moon.position = MOON_POSITION + Vector3(sin(t * 0.045) * 7.0, sin(t * 0.06) * 4.0, 0.0)
		moon.rotation = Vector3(deg_to_rad(10.0), t * 0.05, deg_to_rad(-6.0))


func _update_engines() -> void:
	var t := _time
	for entry in _engine_nodes:
		var node: MeshInstance3D = entry["node"]
		var base: Vector3 = entry["base"]
		var phase: float = entry["phase"]
		var f := 0.78 + 0.42 * (0.5 + 0.5 * sin(t * 5.1 + phase))
		node.scale = Vector3(base.x * f, base.y, base.z)
	for entry in _engine_mats:
		var mat: StandardMaterial3D = entry["mat"]
		var base_e: float = entry["base"]
		var phase2: float = entry["phase"]
		mat.emission_energy_multiplier = base_e * (0.86 + 0.20 * sin(t * 4.3 + phase2) + 0.08 * sin(t * 11.0 + phase2 * 1.7))


func _fighter_pose(entry: Dictionary, t: float) -> Dictionary:
	var phase: float = entry["phase"]
	var speed: float = entry["speed"]
	var a := phase + t * speed
	var center: Vector3 = entry["center"]
	var rx: float = entry["rx"]
	var rz: float = entry["rz"]
	var y_amp: float = entry["y_amp"]
	var dy: float = entry["dy"]
	var pos := center + Vector3(cos(a) * rx, sin(a * 2.0 + phase) * y_amp + dy, sin(a) * rz)
	var a2 := a + 0.02 * signf(speed)
	var pos2 := center + Vector3(cos(a2) * rx, sin(a2 * 2.0 + phase) * y_amp + dy, sin(a2) * rz)
	var tangent := (pos2 - pos).normalized()
	return {"pos": pos, "tangent": tangent, "a": a}


func _update_fighters(t: float) -> void:
	for entry in _fighters:
		var node: Node3D = entry["node"]
		var pose := _fighter_pose(entry, t)
		var pos: Vector3 = pose["pos"]
		var tangent: Vector3 = pose["tangent"]
		var basis := Basis.looking_at(tangent, Vector3.UP)
		# Schräglage in der Kurve.
		var speed: float = entry["speed"]
		var bank := 0.26 * sin(float(pose["a"])) * (1.0 if speed < 0.0 else -1.0)
		basis = basis.rotated(basis.z, bank)
		node.transform = Transform3D(basis.scaled(Vector3.ONE * FIGHTER_SCALE), pos)
		if node.has_method("pulse_engines"):
			node.call("pulse_engines", t, float(entry["phase"]) * 7.0 + float(entry["dy"]))


func _update_meteors(delta: float) -> void:
	var dt := maxf(delta, 0.0)
	_meteor_timer -= dt
	if _meteor_timer <= 0.0:
		_spawn_meteor()
		_meteor_timer = _rng.randf_range(1.5, 3.2)
	for m in _meteors:
		if not m["active"]:
			continue
		var life: float = float(m["life"]) + dt
		m["life"] = life
		var duration: float = m["duration"]
		var node: MeshInstance3D = m["node"]
		if life >= duration:
			m["active"] = false
			node.visible = false
			continue
		var pos := node.position + (m["dir"] as Vector3) * float(m["speed"]) * dt
		node.position = pos
		# Schnell einblenden, am Ende weich ausblenden.
		var k := clampf(life / duration, 0.0, 1.0)
		node.transparency = clampf((k - 0.68) / 0.32, 0.0, 1.0) + (1.0 - smoothstep(0.0, 0.08, k)) * 0.6


func _spawn_meteor() -> void:
	for m in _meteors:
		if m["active"]:
			continue
		var node: MeshInstance3D = m["node"]
		var start := Vector3(_rng.randf_range(-130.0, 130.0), _rng.randf_range(42.0, 98.0), _rng.randf_range(-250.0, -180.0))
		var dir := Vector3(_rng.randf_range(-1.0, -0.5), _rng.randf_range(-0.58, -0.36), _rng.randf_range(-0.20, 0.25)).normalized()
		m["active"] = true
		m["life"] = 0.0
		m["duration"] = _rng.randf_range(0.80, 1.15)
		m["dir"] = dir
		m["speed"] = _rng.randf_range(105.0, 165.0)
		node.position = start
		node.transform = Transform3D(Basis.looking_at(dir, Vector3.UP).scaled(Vector3(0.50, 0.50, 7.5)), start)
		node.transparency = 0.0
		node.visible = true
		_meteors_spawned += 1
		return


func _update_lasers(delta: float) -> void:
	var dt := maxf(delta, 0.0)
	_laser_timer -= dt
	if _laser_timer <= 0.0:
		_spawn_laser()
		if _rng.randf() < 0.35:
			_spawn_laser()
		_laser_timer = _rng.randf_range(0.45, 1.05)
	for l in _lasers:
		if not l["active"]:
			continue
		var life: float = float(l["life"]) + dt
		l["life"] = life
		var duration: float = l["duration"]
		var node: MeshInstance3D = l["node"]
		if life >= duration:
			l["active"] = false
			node.visible = false
			continue
		var pos := node.position + (l["dir"] as Vector3) * float(l["speed"]) * dt
		node.position = pos


func _spawn_laser() -> void:
	if _fighters.is_empty():
		return
	for l in _lasers:
		if l["active"]:
			continue
		var entry: Dictionary = _fighters[_rng.randi_range(0, _fighters.size() - 1)]
		var fighter: Node3D = entry["node"]
		var is_imperial: bool = str(entry["kind"]) == "tie"
		var origin := fighter.position + Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0))
		var target: Vector3
		if is_imperial:
			target = venator.position + Vector3(_rng.randf_range(-18.0, 18.0), _rng.randf_range(-8.0, 12.0), _rng.randf_range(-10.0, 10.0))
		else:
			target = star_destroyer.position + Vector3(_rng.randf_range(-18.0, 18.0), _rng.randf_range(-8.0, 12.0), _rng.randf_range(-10.0, 10.0))
		var delta_vec := target - origin
		var dist := maxf(delta_vec.length(), 1.0)
		var dir := delta_vec / dist
		var speed := _rng.randf_range(80.0, 120.0)
		var mat: ShaderMaterial = l["mat"]
		if is_imperial:
			mat.set_shader_parameter("color", Color(0.45, 1.0, 0.55, 1.0))
		else:
			mat.set_shader_parameter("color", Color(1.0, 0.42, 0.32, 1.0))
		var node: MeshInstance3D = l["node"]
		node.position = origin
		node.transform = Transform3D(Basis.looking_at(dir, Vector3.UP).scaled(Vector3(0.32, 0.32, 4.6)), origin)
		node.visible = true
		l["active"] = true
		l["life"] = 0.0
		l["duration"] = clampf(dist / speed, 0.55, 1.8)
		l["dir"] = dir
		l["speed"] = speed
		_lasers_spawned += 1
		return


# --- Abfragen (auch für Tests) ------------------------------------------------

func get_star_destroyer() -> Node3D:
	return star_destroyer


func get_venator() -> Node3D:
	return venator


func get_planet() -> MeshInstance3D:
	return planet


func get_fighters() -> Array:
	return _fighter_nodes


func get_fighter_count() -> int:
	return _fighter_nodes.size()


func get_engine_emission() -> float:
	if _engine_mats.is_empty():
		return 0.0
	var mat: StandardMaterial3D = _engine_mats[0]["mat"]
	return mat.emission_energy_multiplier


func get_spawned_meteor_total() -> int:
	return _meteors_spawned


func get_spawned_laser_total() -> int:
	return _lasers_spawned
