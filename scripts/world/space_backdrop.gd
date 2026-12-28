extends Node3D
## Lebendige Weltraum-Kulisse für den Hauptbildschirm: ein imperialer Sternenzerstörer,
## ein Venator-Sternenzerstörer der Republik, drei Begleitschiffe (Consular-Fregatte der
## Republik, zwei Gozanti-Kreuzer des Imperiums), ein großer Eisplanet mit kleinem Mond,
## zwei TIE-Jäger-Rotten und zwei X-Flügler-Staffeln auf Patrouillenflug, treibende
## Asteroiden, Sternschnuppen mit Schweif, Laserblitze zwischen den Jägern, ein
## Turbolaser-Gefecht zwischen den Großschiffen mit Einschlägen und Explosionen sowie
## ein brennendes Schiff, das in einer Schleife rauchend in den Planeten stürzt und
## dort explodiert. Liegt weit über der Hoth-Karte und wird nur im Hauptmenü gezeigt.
## Alle Bewegungen sind weich und wiederholen sich ohne Sprünge; bei t = 0 stehen die
## Schiffe auf ihrer Grundpose, das abstürzende Schiff startet unsichtbar.

const STAR_DESTROYER_SCRIPT := preload("res://scripts/world/star_destroyer.gd")
const VENATOR_SCRIPT := preload("res://scripts/world/venator_star_destroyer.gd")
const ESCORT_SCRIPT := preload("res://scripts/world/escort_ship.gd")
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
const SD_SCALE := 0.49
## Nase des Sternenzerstörers (lokale +X-Achse) in Weltkoordinaten.
const SD_FORWARD := Vector3(0.9135, 0.0, 0.4067)
const VENATOR_BASE_POSITION := Vector3(12.0, 22.0, -90.0)
const VENATOR_BASE_ROTATION := Vector3(-6.0, 198.0, 10.0)
const VENATOR_SCALE := 0.47
## Nase des Venators (lokale +X-Achse) in Weltkoordinaten.
const VENATOR_FORWARD := Vector3(-0.9511, 0.0, 0.3090)
## Begleitschiffe: Republik-Fregatte über dem Venator-Bug (rechts des Titels),
## Gozanti zwischen Sternenzerstörer-Bug und Venator-Heck (links vom Panel) und
## ein zweiter Gozanti oben links (über dem Titel, links neben dem Heck des
## Sternenzerstörers).
const ESCORT_DEFS := [
	{"kind": "consular", "pos": Vector3(-40.0, 38.0, -100.0), "rot": Vector3(-8.0, 196.0, 9.0), "scale": 0.92},
	{"kind": "gozanti", "pos": Vector3(50.0, 34.0, -106.0), "rot": Vector3(4.0, -22.0, -10.0), "scale": 0.82},
	{"kind": "gozanti", "pos": Vector3(-132.0, 64.0, -112.0), "rot": Vector3(-6.0, 22.0, 9.0), "scale": 0.90},
]
## Abstürzendes Schiff (Consular-Fregatte mit verrußter Hülle): Start oben Mitte,
## Bahn hinter dem Venator vorbei bis vor die Planetenscheibe.
const CRASH_START := Vector3(30.0, 92.0, -126.0)
const CRASH_CTRL := Vector3(26.0, 26.0, -114.0)
const CRASH_END := Vector3(-4.0, -58.0, -102.0)
const CRASH_SCALE := 0.62
const CRASH_WAIT := 4.5
const CRASH_FLIGHT := 13.0
## Brennpunkte rund um den Rumpf des abstürzenden Schiffs (lokal): Heck, Rücken,
## Bauch und Flanken, damit der Feuerschweif beim Taumeln aus jeder Blickrichtung sichtbar ist.
const CRASH_BURN_LOCAL := [Vector3(-33.0, 0.5, 0.0), Vector3(-27.0, 3.8, 4.0), Vector3(-21.0, -4.6, -2.6), Vector3(-13.0, 5.6, -3.2), Vector3(-5.0, -4.8, 3.4), Vector3(5.0, 4.4, 2.6), Vector3(14.0, -3.0, -2.4)]
const BOLT_GREEN := Color(0.45, 1.0, 0.55, 1.0)
const BOLT_RED := Color(1.0, 0.42, 0.32, 1.0)
const FLASH_ORANGE := Color(1.0, 0.50, 0.16, 1.0)
const FLASH_SHIELD := Color(0.55, 0.82, 1.0, 1.0)
## Frei im Bild unten mittig (nicht hinter dem Menü-Panel) und vollständig sichtbar.
const PLANET_POSITION := Vector3(170.0, -170.0, -890.0)
const PLANET_RADIUS := 175.0
## Schräg von links oben: der Terminator liegt sichtbar über der rechten unteren Hälfte.
const PLANET_LIGHT_DIR := Vector3(-0.94, 0.30, -0.10)
## Links unterhalb des Planeten, frei zwischen Leittext und Planet (vorher hinter dem Menü-Panel bzw. den Jägern versteckt).
const MOON_POSITION := Vector3(-153.0, -287.0, -800.0)
const MOON_RADIUS := 22.0
const FIGHTER_SCALE := 2.0
## Sicherheitsabstand zwischen Jäger-Mitte und Großschiff-Hülle (Weltmeter, > Jägerradius).
const SHIP_CLEARANCE := 12.0
## Mindestabstand zwischen zwei Jägern (Weltmeter, Mitte zu Mitte, > 2 × Jägerradius).
const FIGHTER_SEPARATION := 12.0

var star_destroyer: Node3D
var venator: Node3D
var escorts: Array[Node3D] = []
var crash_ship: Node3D
var planet: MeshInstance3D
var moon: MeshInstance3D

var _time: float = 0.0
var _rng := RandomNumberGenerator.new()
var _fighters: Array[Dictionary] = []
var _fighter_nodes: Array[Node3D] = []
## Lokale Hüllen-Boxen der Groß- und Begleitschiffe (einmalig aus allen Meshes berechnet).
var _ship_hulls: Array[Dictionary] = []
var _engine_nodes: Array[Dictionary] = []
var _engine_mats: Array[Dictionary] = []
var _meteors: Array[Dictionary] = []
var _meteor_timer: float = 0.7
var _meteors_spawned: int = 0
var _lasers: Array[Dictionary] = []
var _laser_timer: float = 0.45
var _lasers_spawned: int = 0
var _turbo_lasers: Array[Dictionary] = []
var _turbo_timer: float = 0.9
var _turbo_lasers_spawned: int = 0
var _flashes: Array[Dictionary] = []
var _flashes_spawned: int = 0
var _smoke_puffs: Array[Dictionary] = []
var _fire_puffs: Array[Dictionary] = []
var _crash_active: bool = false
var _crash_timer: float = 2.5
var _crash_t: float = 0.0
var _crash_smoke_timer: float = 0.0
var _crash_fire_timer: float = 0.0
var _crash_runs: int = 0
var _crash_explosions: int = 0
var _crash_vel_dir: Vector3 = Vector3.DOWN
var _crash_burn_world: Array[Vector3] = []
var _debris: Array[Dictionary] = []
var _debris_mm: MultiMesh = null
var _debris_root: MultiMeshInstance3D = null


func _ready() -> void:
	position = ORIGIN
	_rng.seed = 424242
	_build_ships()
	_collect_ship_hulls()
	_collect_engines()
	_build_debris()
	_build_fighters()
	_build_meteors()
	_build_lasers()
	_build_battle_fx()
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
	star_destroyer.scale = Vector3.ONE * SD_SCALE
	add_child(star_destroyer)

	venator = VENATOR_SCRIPT.new()
	venator.name = "MenuVenator"
	venator.position = VENATOR_BASE_POSITION
	venator.rotation_degrees = VENATOR_BASE_ROTATION
	venator.scale = Vector3.ONE * VENATOR_SCALE
	add_child(venator)

	# Begleitschiffe: erst einrichten, dann einhängen (die Modelle bauen in _ready).
	for i in ESCORT_DEFS.size():
		var def: Dictionary = ESCORT_DEFS[i]
		var ship: Node3D = ESCORT_SCRIPT.new()
		ship.name = "MenuEscort%d" % i
		ship.setup(str(def["kind"]))
		ship.position = def["pos"]
		ship.rotation_degrees = def["rot"]
		ship.scale = Vector3.ONE * float(def["scale"])
		add_child(ship)
		escorts.append(ship)

	# Abstürzendes Schiff: verrußte Consular-Fregatte, startet unsichtbar.
	crash_ship = ESCORT_SCRIPT.new()
	crash_ship.name = "MenuCrashShip"
	crash_ship.setup("consular", true)
	crash_ship.position = CRASH_START
	crash_ship.scale = Vector3.ONE * CRASH_SCALE
	crash_ship.visible = false
	add_child(crash_ship)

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


## Erfasst die lokalen Hüllen-Boxen von Groß- und Begleitschiffen samt Aufbauten,
## Triebwerksleuchten und Antennen. Die Jägerbahnen werden daran geprüft.
func _collect_ship_hulls() -> void:
	_ship_hulls.clear()
	var ships: Array = [star_destroyer, venator]
	ships.append_array(escorts)
	for ship in ships:
		if ship == null:
			continue
		var hull: AABB = compute_ship_hull_bounds(ship as Node3D)
		_ship_hulls.append({"name": str(ship.name), "ship": ship, "aabb": hull})


## Achsenparallele Hülle eines Schiffsmodells im Raum des Schiffs-Knotens: alle
## MeshInstance3D-Nachfahren werden mit ihren lokalen Transformationen einbezogen.
func compute_ship_hull_bounds(ship: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for node in ship.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var rel := _relative_transform(mi, ship)
		var mesh_box := mi.mesh.get_aabb()
		for i in 8:
			var corner := rel * mesh_box.get_endpoint(i)
			if first:
				box = AABB(corner, Vector3.ZERO)
				first = false
			else:
				box = box.expand(corner)
	return box


func _relative_transform(node: Node3D, ancestor: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != ancestor:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf


## Abstand eines Weltpunkts zur Hülle eines Schiffs in Weltmetern (0 im Inneren).
func distance_to_ship_hull(ship: Node3D, local_hull: AABB, world_point: Vector3) -> float:
	var inv := ship.global_transform.affine_inverse()
	var local := inv * world_point
	var closest := Vector3(
		clampf(local.x, local_hull.position.x, local_hull.end.x),
		clampf(local.y, local_hull.position.y, local_hull.end.y),
		clampf(local.z, local_hull.position.z, local_hull.end.z))
	var scale_x := ship.global_transform.basis.x.length()
	return local.distance_to(closest) * scale_x


func _collect_engines() -> void:
	var ships: Array = [star_destroyer, venator]
	ships.append_array(escorts)
	var idx := 0
	for ship in ships:
		idx += 1
		var engines: Node = ship.get_node_or_null("Engines") as Node
		if engines == null:
			continue
		var ship_phase := float(idx) * 1.7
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
	var count := 24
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
	# Vier Staffeln in geschlossenen Formationen mit festen Staffelabständen:
	#   0–3  TIE-Rotte oben rechts (gestaffelte Reihe neben dem Sternenzerstörer).
	#   4–6  X-Flügler-Keil unten rechts (unter dem Venator, neben dem Planeten).
	#   7–10 TIE-Rotte Mitte links (frei zwischen Leittext und Planetenscheibe).
	#   11–13 X-Flügler-Keil Mitte links (Geleitschutz der Consular-Fregatte).
	# Weil alle Jäger einer Staffel dieselbe sanfte Schleife mit identischer Phase fliegen,
	# bleibt der Abstand zueinander jederzeit konstant und keine zwei Jäger überholen sich.
	var specs: Array[Dictionary] = []
	var tie_offsets: Array[Vector3] = [Vector3(-36.0, 5.0, 0.0), Vector3(-12.0, -4.0, 1.5), Vector3(12.0, 5.0, -1.5), Vector3(36.0, -4.0, 0.0)]
	for offset in tie_offsets:
		specs.append({"kind": "tie", "center": Vector3(103.0, 86.5, -108.0) + offset, "rx": 10.0, "rz": 6.0, "y_amp": 1.6, "speed": 0.40, "phase": 0.0, "dy": 0.0})
	var xwing_offsets: Array[Vector3] = [Vector3(0.0, 2.5, 0.0), Vector3(-20.0, -4.5, 3.0), Vector3(20.0, -4.5, -3.0)]
	for offset in xwing_offsets:
		specs.append({"kind": "xwing", "center": Vector3(120.0, -65.5, -102.0) + offset, "rx": 10.0, "rz": 6.0, "y_amp": 1.4, "speed": -0.36, "phase": 0.10, "dy": 0.0})
	for offset in tie_offsets:
		specs.append({"kind": "tie", "center": Vector3(-32.0, -44.0, -96.0) + offset, "rx": 7.5, "rz": 4.5, "y_amp": 1.4, "speed": -0.43, "phase": 0.9, "dy": 0.0})
	var xwing_offsets2: Array[Vector3] = [Vector3(0.0, 2.2, 0.0), Vector3(-18.0, -4.0, 2.5), Vector3(18.0, -4.0, -2.5)]
	for offset in xwing_offsets2:
		specs.append({"kind": "xwing", "center": Vector3(-46.0, 2.0, -94.0) + offset, "rx": 8.5, "rz": 5.0, "y_amp": 1.4, "speed": 0.38, "phase": 0.3, "dy": 0.0})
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
	for i in 5:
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
	for i in 14:
		var mat := ShaderMaterial.new()
		mat.shader = STREAK_SHADER
		mat.set_shader_parameter("color", BOLT_GREEN)
		mat.set_shader_parameter("core_boost", 2.6)
		mat.set_shader_parameter("tail_fade", 1.1)
		var mi := MeshInstance3D.new()
		mi.name = "LaserBolt%d" % i
		mi.mesh = mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_lasers.append({"node": mi, "mat": mat, "active": false, "life": 0.0, "duration": 1.0, "dir": Vector3.ZERO, "speed": 0.0, "impact": false, "color": BOLT_GREEN})


## Pool für Turbolaser-Salven, Einschlagsblitze, Rauchwolken und Feuerbälle.
func _build_battle_fx() -> void:
	# Turbolaser: große, lange Bolts der Großschiffe (grün imperial, rot republikanisch).
	var turbo_mesh := SphereMesh.new()
	turbo_mesh.radius = 1.0
	turbo_mesh.height = 2.0
	turbo_mesh.radial_segments = 8
	turbo_mesh.rings = 4
	for i in 12:
		var mat := ShaderMaterial.new()
		mat.shader = STREAK_SHADER
		mat.set_shader_parameter("color", BOLT_GREEN)
		mat.set_shader_parameter("core_boost", 3.4)
		mat.set_shader_parameter("tail_fade", 1.5)
		var mi := MeshInstance3D.new()
		mi.name = "TurboLaser%d" % i
		mi.mesh = turbo_mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_turbo_lasers.append({"node": mi, "mat": mat, "active": false, "life": 0.0, "duration": 1.0, "dir": Vector3.ZERO, "speed": 0.0, "target": Vector3.ZERO, "color": BOLT_GREEN})

	# Einschlags- und Explosionsblitze (additive Kugeln, wachsen und verblassen).
	var flash_mesh := GEO.build_icosphere_mesh(1.0, 2)
	for i in 26:
		var fmat := _make_flash_material(FLASH_ORANGE)
		var fmi := MeshInstance3D.new()
		fmi.name = "Flash%d" % i
		fmi.mesh = flash_mesh
		fmi.material_override = fmat
		fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fmi.visible = false
		add_child(fmi)
		_flashes.append({"node": fmi, "mat": fmat, "active": false, "life": 0.0, "duration": 0.4, "size": 1.0})

	# Rauchfahne des abstürzenden Schiffs (dunkle, langsam wachsende Wolken).
	var puff_mesh := GEO.build_icosphere_mesh(1.0, 2)
	for i in 30:
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.albedo_color = Color(0.09, 0.095, 0.12, 1.0)
		smat.disable_fog = true
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var smi := MeshInstance3D.new()
		smi.name = "SmokePuff%d" % i
		smi.mesh = puff_mesh
		smi.material_override = smat
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		smi.visible = false
		add_child(smi)
		_smoke_puffs.append({"node": smi, "active": false, "life": 0.0, "duration": 2.6, "vel": Vector3.ZERO, "size": 3.0, "spin": Vector3.ZERO})

	# Feuerbälle und Glut am Heck (additive, schnell schrumpfende Kugeln).
	for i in 26:
		var fmat2 := _make_flash_material(Color(1.0, 0.56, 0.22, 1.0))
		var fmi2 := MeshInstance3D.new()
		fmi2.name = "FirePuff%d" % i
		fmi2.mesh = puff_mesh
		fmi2.material_override = fmat2
		fmi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fmi2.visible = false
		add_child(fmi2)
		_fire_puffs.append({"node": fmi2, "mat": fmat2, "active": false, "life": 0.0, "duration": 0.4, "vel": Vector3.ZERO, "size": 2.2})


func _make_flash_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	mat.albedo_color = color
	return mat


# --- Animation ----------------------------------------------------------------

func _update_animation(delta: float) -> void:
	var dt := maxf(delta, 0.0)
	_time += dt
	_update_capital_ships()
	_update_escorts()
	_update_engines()
	_update_debris()
	_update_fighters(_time)
	_update_meteors(dt)
	_update_lasers(dt)
	_update_turbolasers(dt)
	_update_crash(dt)
	_update_crash_fx(dt)
	_update_flashes(dt)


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


func _update_escorts() -> void:
	var t := _time
	for i in escorts.size():
		var ship: Node3D = escorts[i]
		var def: Dictionary = ESCORT_DEFS[i]
		var base_pos: Vector3 = def["pos"]
		var base_rot: Vector3 = def["rot"]
		var k := float(i) + 1.0
		ship.position = base_pos + Vector3(sin(t * 0.23 * k) * 1.6, sin(t * 0.31 * k) * 1.2, sin(t * 0.19 * k) * 0.9)
		ship.rotation_degrees = base_rot + Vector3(sin(t * 0.27 * k) * 1.1, sin(t * 0.21 * k) * 1.8, sin(t * 0.33 * k) * 2.2)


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
		_meteor_timer = _rng.randf_range(1.2, 2.6)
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


# --- Jäger-Laserblitze ----------------------------------------------------------

func _imperial_target_ships() -> Array[Node3D]:
	var list: Array[Node3D] = [venator]
	for ship in escorts:
		if str(ship.call("get_kind")) == "consular":
			list.append(ship)
	return list


func _rebel_target_ships() -> Array[Node3D]:
	var list: Array[Node3D] = [star_destroyer]
	for ship in escorts:
		if str(ship.call("get_kind")) == "gozanti":
			list.append(ship)
	return list


func _random_ship_point(ship: Node3D, spread: Vector3) -> Vector3:
	return ship.transform * Vector3(_rng.randf_range(-spread.x, spread.x), _rng.randf_range(-spread.y, spread.y), _rng.randf_range(-spread.z, spread.z))


func _spawn_laser() -> void:
	if _fighters.is_empty():
		return
	for l in _lasers:
		if l["active"]:
			continue
		var entry: Dictionary = _fighters[_rng.randi_range(0, _fighters.size() - 1)]
		var fighter: Node3D = entry["node"]
		var is_imperial: bool = str(entry["kind"]) == "tie"
		var origin := fighter.position + Vector3(_rng.randf_range(-1.2, 1.2), _rng.randf_range(-1.2, 1.2), _rng.randf_range(-1.2, 1.2))
		var target: Vector3
		var impact := false
		if _rng.randf() < 0.45:
			# Luftkampf: Schuss auf einen gegnerischen Jäger.
			var foes: Array[Node3D] = []
			for other in _fighters:
				if (str(other["kind"]) == "tie") != is_imperial:
					foes.append(other["node"])
			var foe: Node3D = foes[_rng.randi_range(0, foes.size() - 1)]
			target = foe.position + Vector3(_rng.randf_range(-2.0, 2.0), _rng.randf_range(-2.0, 2.0), _rng.randf_range(-2.0, 2.0))
		else:
			# Angriff auf ein gegnerisches Schiff.
			var candidates: Array[Node3D] = _imperial_target_ships() if is_imperial else _rebel_target_ships()
			var ship: Node3D = candidates[_rng.randi_range(0, candidates.size() - 1)]
			var big: bool = ship == venator or ship == star_destroyer
			target = _random_ship_point(ship, Vector3(55.0, 9.0, 16.0) if big else Vector3(20.0, 3.0, 5.0))
			impact = _rng.randf() < 0.55
		var delta_vec := target - origin
		var dist := maxf(delta_vec.length(), 1.0)
		var dir := delta_vec / dist
		var speed := _rng.randf_range(95.0, 145.0)
		var mat: ShaderMaterial = l["mat"]
		var color := BOLT_GREEN if is_imperial else BOLT_RED
		mat.set_shader_parameter("color", color)
		var node: MeshInstance3D = l["node"]
		node.transform = Transform3D(Basis.looking_at(dir, Vector3.UP).scaled(Vector3(0.34, 0.34, 5.4)), origin)
		node.visible = true
		l["active"] = true
		l["life"] = 0.0
		l["duration"] = clampf(dist / speed, 0.30, 1.6)
		l["dir"] = dir
		l["speed"] = speed
		l["impact"] = impact
		l["color"] = color
		_lasers_spawned += 1
		return


func _update_lasers(delta: float) -> void:
	var dt := maxf(delta, 0.0)
	_laser_timer -= dt
	if _laser_timer <= 0.0:
		_spawn_laser()
		if _rng.randf() < 0.45:
			_spawn_laser()
		_laser_timer = _rng.randf_range(0.22, 0.55)
	for l in _lasers:
		if not l["active"]:
			continue
		var life: float = float(l["life"]) + dt
		l["life"] = life
		var duration: float = l["duration"]
		var node: MeshInstance3D = l["node"]
		var pos := node.position + (l["dir"] as Vector3) * float(l["speed"]) * dt
		node.position = pos
		if life >= duration:
			l["active"] = false
			node.visible = false
			if bool(l["impact"]):
				_spawn_flash(pos, _rng.randf_range(2.4, 4.0), l["color"] as Color, 0.28)


# --- Turbolaser der Großschiffe ---------------------------------------------------

func _spawn_turbolaser() -> void:
	for l in _turbo_lasers:
		if l["active"]:
			continue
		var roll := _rng.randf()
		var color := BOLT_GREEN
		var origin: Vector3
		var target: Vector3
		if roll < 0.50:
			# Sternenzerstörer feuert grün auf Venator oder die Consular-Fregatte.
			var spots: Array = [Vector3(20.0, 2.0, 18.0), Vector3(-10.0, 4.0, -14.0), Vector3(46.0, 0.0, 8.0), Vector3(-40.0, 8.0, 4.0), Vector3(8.0, -13.0, 6.0)]
			origin = star_destroyer.transform * (spots[_rng.randi_range(0, spots.size() - 1)] as Vector3)
			var rep := _imperial_target_ships()
			var tgt: Node3D = rep[_rng.randi_range(0, rep.size() - 1)]
			target = _random_ship_point(tgt, Vector3(45.0, 7.0, 14.0) if tgt == venator else Vector3(18.0, 3.0, 4.0))
		elif roll < 0.90:
			# Venator feuert rot auf den Sternenzerstörer oder einen Gozanti.
			var spots2: Array = [Vector3(40.0, 1.0, 8.0), Vector3(-20.0, 0.0, 22.0), Vector3(70.0, 0.0, 2.0), Vector3(12.0, 4.0, -12.0), Vector3(-50.0, 4.0, 12.0)]
			origin = venator.transform * (spots2[_rng.randi_range(0, spots2.size() - 1)] as Vector3)
			var imp := _rebel_target_ships()
			var tgt2: Node3D = imp[_rng.randi_range(0, imp.size() - 1)]
			target = _random_ship_point(tgt2, Vector3(45.0, 7.0, 14.0) if tgt2 == star_destroyer else Vector3(18.0, 3.0, 4.0))
		else:
			# Ein Begleitschiff schießt mit.
			var ship: Node3D = escorts[_rng.randi_range(0, escorts.size() - 1)]
			var is_rep := str(ship.call("get_kind")) == "consular"
			color = BOLT_RED if is_rep else BOLT_GREEN
			origin = ship.transform * Vector3(_rng.randf_range(-12.0, 12.0), _rng.randf_range(1.0, 5.0), _rng.randf_range(-4.0, 4.0))
			var foes: Array[Node3D] = _rebel_target_ships() if is_rep else _imperial_target_ships()
			var tgt3: Node3D = foes[_rng.randi_range(0, foes.size() - 1)]
			target = _random_ship_point(tgt3, Vector3(45.0, 7.0, 14.0) if (tgt3 == venator or tgt3 == star_destroyer) else Vector3(18.0, 3.0, 4.0))
		var delta_vec := target - origin
		var dist := maxf(delta_vec.length(), 1.0)
		var dir := delta_vec / dist
		var speed := _rng.randf_range(78.0, 105.0)
		var mat: ShaderMaterial = l["mat"]
		mat.set_shader_parameter("color", color)
		var node: MeshInstance3D = l["node"]
		var width := _rng.randf_range(1.15, 1.55)
		node.transform = Transform3D(Basis.looking_at(dir, Vector3.UP).scaled(Vector3(width, width, _rng.randf_range(9.0, 12.5))), origin)
		node.visible = true
		l["active"] = true
		l["life"] = 0.0
		l["duration"] = clampf(dist / speed, 0.45, 1.5)
		l["dir"] = dir
		l["speed"] = speed
		l["target"] = target
		l["color"] = color
		_turbo_lasers_spawned += 1
		return


func _update_turbolasers(delta: float) -> void:
	var dt := maxf(delta, 0.0)
	_turbo_timer -= dt
	if _turbo_timer <= 0.0:
		_spawn_turbolaser()
		if _rng.randf() < 0.45:
			_spawn_turbolaser()
		_turbo_timer = _rng.randf_range(0.45, 1.05)
	for l in _turbo_lasers:
		if not l["active"]:
			continue
		var life: float = float(l["life"]) + dt
		l["life"] = life
		var node: MeshInstance3D = l["node"]
		var pos := node.position + (l["dir"] as Vector3) * float(l["speed"]) * dt
		node.position = pos
		if life >= float(l["duration"]):
			l["active"] = false
			node.visible = false
			var target: Vector3 = l["target"]
			var hit_color := FLASH_SHIELD if _rng.randf() < 0.55 else FLASH_ORANGE
			_spawn_flash(target, _rng.randf_range(5.0, 8.5), hit_color, _rng.randf_range(0.32, 0.5))
			if hit_color == FLASH_ORANGE and _rng.randf() < 0.5:
				_spawn_flash(target + Vector3(_rng.randf_range(-3.0, 3.0), _rng.randf_range(-2.0, 2.0), 0.0), _rng.randf_range(3.0, 4.6), Color(1.0, 0.82, 0.5, 1.0), 0.26)


# --- Einschlagsblitze --------------------------------------------------------------

## Erzeugt einen Blitz/Ballen. additive = true leuchtet auf (Schilde, Glut, kleine
## Einschläge), additive = false deckt satt (Feuerbälle vor hellem Planetenhintergrund).
func _spawn_flash(pos: Vector3, size: float, color: Color, duration: float = 0.4, additive: bool = true) -> void:
	for f in _flashes:
		if f["active"]:
			continue
		f["active"] = true
		f["life"] = 0.0
		f["duration"] = maxf(duration, 0.05)
		f["size"] = size
		var node: MeshInstance3D = f["node"]
		var mat: StandardMaterial3D = f["mat"]
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
		mat.albedo_color = color
		node.position = pos
		node.scale = Vector3.ONE * size * 0.55
		node.transparency = 0.0
		node.visible = true
		_flashes_spawned += 1
		return


func _update_flashes(delta: float) -> void:
	var dt := maxf(delta, 0.0)
	for f in _flashes:
		if not f["active"]:
			continue
		var life: float = float(f["life"]) + dt
		f["life"] = life
		var duration: float = f["duration"]
		var node: MeshInstance3D = f["node"]
		if life >= duration:
			f["active"] = false
			node.visible = false
			continue
		var k := life / duration
		var grow := 1.0 - (1.0 - k) * (1.0 - k)
		node.scale = Vector3.ONE * float(f["size"]) * lerpf(0.55, 1.25, grow)
		node.transparency = clampf(k * k * 0.85 + k * 0.15, 0.0, 1.0)


# --- Abstürzendes Schiff -----------------------------------------------------------

func _place_crash_ship(t: float) -> void:
	# Beschleunigter Sturz entlang einer quadratischen Bézier-Kurve.
	var u := pow(clampf(t, 0.0, 1.0), 1.35)
	var pos := CRASH_START.lerp(CRASH_CTRL, u).lerp(CRASH_CTRL.lerp(CRASH_END, u), u)
	var u2 := minf(u + 0.02, 1.0)
	var pos2 := CRASH_START.lerp(CRASH_CTRL, u2).lerp(CRASH_CTRL.lerp(CRASH_END, u2), u2)
	var vel := (pos2 - pos)
	if vel.length() < 0.0001:
		vel = Vector3(-0.35, -0.9, 0.1)
	vel = vel.normalized()
	var right := vel.cross(Vector3.UP)
	if right.length() < 0.01:
		right = Vector3.RIGHT
	right = right.normalized()
	var up := right.cross(vel).normalized()
	var basis := Basis(vel, up, right)
	# Taumeln: Rolle wächst mit dem Sturz, dazu leichtes Nicken und Schlingern.
	basis = basis.rotated(vel, 0.35 + t * 3.4)
	basis = basis.rotated(up, sin(t * 9.0) * 0.16)
	basis = basis.rotated(right, cos(t * 7.0) * 0.10)
	crash_ship.transform = Transform3D(basis.scaled(Vector3.ONE * CRASH_SCALE), pos)
	_crash_vel_dir = vel
	_crash_burn_world.clear()
	for bp in CRASH_BURN_LOCAL:
		_crash_burn_world.append(crash_ship.transform * bp)


func _update_crash(delta: float) -> void:
	var dt := maxf(delta, 0.0)
	if not _crash_active:
		_crash_timer -= dt
		if _crash_timer <= 0.0:
			_crash_active = true
			_crash_t = 0.0
			_crash_smoke_timer = 0.0
			_crash_fire_timer = 0.0
			_crash_runs += 1
			crash_ship.visible = true
			_place_crash_ship(0.0)
		return
	_crash_t = minf(_crash_t + dt / CRASH_FLIGHT, 1.0)
	_place_crash_ship(_crash_t)
	_crash_smoke_timer -= dt
	if _crash_smoke_timer <= 0.0:
		_crash_smoke_timer = 0.075
		_spawn_crash_smoke()
	_crash_fire_timer -= dt
	if _crash_fire_timer <= 0.0:
		_crash_fire_timer = 0.035
		_spawn_crash_fire()
	if _crash_t >= 1.0:
		_crash_active = false
		crash_ship.visible = false
		_crash_timer = CRASH_WAIT
		_spawn_crash_explosion(CRASH_END)


func _crash_burn_point() -> Vector3:
	if _crash_burn_world.is_empty():
		return CRASH_END
	return _crash_burn_world[_rng.randi_range(0, _crash_burn_world.size() - 1)]


func _spawn_crash_smoke() -> void:
	for s in _smoke_puffs:
		if s["active"]:
			continue
		var origin := _crash_burn_point() + Vector3(_rng.randf_range(-1.8, 1.8), _rng.randf_range(-1.8, 1.8), _rng.randf_range(-1.8, 1.8))
		s["active"] = true
		s["life"] = 0.0
		s["duration"] = _rng.randf_range(1.4, 2.4)
		s["vel"] = _crash_vel_dir * _rng.randf_range(4.0, 9.0) + Vector3(_rng.randf_range(-2.2, 2.2), _rng.randf_range(-0.6, 2.2), 0.0)
		var size := _rng.randf_range(2.1, 3.8)
		s["size"] = size
		s["spin"] = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0))
		var node: MeshInstance3D = s["node"]
		node.position = origin
		node.rotation = Vector3(_rng.randf_range(0.0, TAU), _rng.randf_range(0.0, TAU), 0.0)
		node.scale = Vector3.ONE * size * 0.5
		node.transparency = 1.0
		node.visible = true
		return


func _spawn_crash_fire() -> void:
	for f in _fire_puffs:
		if f["active"]:
			continue
		var origin := _crash_burn_point() + Vector3(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-1.5, 1.5), _rng.randf_range(-1.5, 1.5))
		f["active"] = true
		f["life"] = 0.0
		f["duration"] = _rng.randf_range(0.36, 0.60)
		f["vel"] = _crash_vel_dir * _rng.randf_range(5.0, 13.0) + Vector3(_rng.randf_range(-2.6, 2.6), _rng.randf_range(-2.6, 2.6), _rng.randf_range(-2.6, 2.6))
		var size := _rng.randf_range(2.4, 4.6)
		f["size"] = size
		var node: MeshInstance3D = f["node"]
		var mat: StandardMaterial3D = f["mat"]
		mat.albedo_color = Color(1.0, _rng.randf_range(0.55, 0.86), _rng.randf_range(0.16, 0.42), 1.0)
		node.position = origin
		node.scale = Vector3.ONE * size
		node.transparency = 0.0
		node.visible = true
		return


func _update_crash_fx(delta: float) -> void:
	var dt := maxf(delta, 0.0)
	for s in _smoke_puffs:
		if not s["active"]:
			continue
		var life: float = float(s["life"]) + dt
		s["life"] = life
		var duration: float = s["duration"]
		var node: MeshInstance3D = s["node"]
		if life >= duration:
			s["active"] = false
			node.visible = false
			continue
		var k := life / duration
		var vel: Vector3 = s["vel"]
		vel *= 1.0 - minf(dt * 1.1, 0.9)
		s["vel"] = vel
		node.position += vel * dt
		var spin: Vector3 = s["spin"]
		node.rotation += spin * dt
		node.scale = Vector3.ONE * float(s["size"]) * lerpf(0.55, 1.45, k)
		var opacity := clampf(k / 0.12, 0.0, 1.0) * pow(1.0 - k, 1.25) * 0.58
		node.transparency = clampf(1.0 - opacity, 0.0, 1.0)
	for f in _fire_puffs:
		if not f["active"]:
			continue
		var life2: float = float(f["life"]) + dt
		f["life"] = life2
		var duration2: float = f["duration"]
		var node2: MeshInstance3D = f["node"]
		if life2 >= duration2:
			f["active"] = false
			node2.visible = false
			continue
		var k2 := life2 / duration2
		node2.position += (f["vel"] as Vector3) * dt
		node2.scale = Vector3.ONE * float(f["size"]) * lerpf(1.1, 0.35, k2)
		node2.transparency = clampf(k2 * k2, 0.0, 1.0)


func _spawn_crash_explosion(pos: Vector3) -> void:
	_crash_explosions += 1
	# Feuerball-Traube statt einer großen Kugel: satte Mix-Blend-Feuerbälle (bleiben auch
	# vor dem hellen Planeten orange), dazwischen additive Glut und ein heller Kern.
	_spawn_flash(pos, 7.5, Color(1.0, 0.80, 0.42, 1.0), 0.36, true)
	for i in 6:
		var off := Vector3(_rng.randf_range(-7.0, 7.0), _rng.randf_range(-5.5, 5.5), _rng.randf_range(-2.0, 2.0))
		_spawn_flash(pos + off, _rng.randf_range(6.5, 11.0), Color(1.0, _rng.randf_range(0.38, 0.52), _rng.randf_range(0.05, 0.12), 1.0), _rng.randf_range(0.55, 0.85), false)
	for i in 5:
		var off2 := Vector3(_rng.randf_range(-8.0, 8.0), _rng.randf_range(-6.0, 6.0), _rng.randf_range(-2.0, 2.0))
		_spawn_flash(pos + off2, _rng.randf_range(4.0, 7.0), Color(1.0, _rng.randf_range(0.42, 0.58), 0.10, 1.0), _rng.randf_range(0.45, 0.70), true)
	# Feuerbälle, Glut und Rauchwolke aus dem Explosionszentrum.
	_crash_vel_dir = Vector3.UP
	_crash_burn_world.clear()
	for i in 7:
		_crash_burn_world.append(pos + Vector3(_rng.randf_range(-5.0, 5.0), _rng.randf_range(-4.0, 4.0), _rng.randf_range(-2.5, 2.5)))
	for i in 16:
		_spawn_crash_fire()
	for i in 10:
		_spawn_crash_smoke()


# --- Abfragen (auch für Tests) ------------------------------------------------

func get_star_destroyer() -> Node3D:
	return star_destroyer


func get_venator() -> Node3D:
	return venator


func get_escorts() -> Array[Node3D]:
	return escorts


func get_crash_ship() -> Node3D:
	return crash_ship


func get_planet() -> MeshInstance3D:
	return planet


func get_fighters() -> Array:
	return _fighter_nodes


## Hüllen-Boxen der Groß- und Begleitschiffe (lokal, im Raum des jeweiligen Schiffs-Knotens).
func get_ship_hulls() -> Array[Dictionary]:
	if _ship_hulls.is_empty():
		_collect_ship_hulls()
	return _ship_hulls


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


func get_spawned_turbo_laser_total() -> int:
	return _turbo_lasers_spawned


func get_spawned_flash_total() -> int:
	return _flashes_spawned


func is_crash_active() -> bool:
	return _crash_active


func get_crash_runs() -> int:
	return _crash_runs


func get_crash_explosion_total() -> int:
	return _crash_explosions
