class_name EchoBase
extends Node3D
const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
## Echo Base als echtes 3D-Gebäude im Low-Poly-Stil: Bunker mit Hangartor,
## Schildgenerator, drehbarer Radarschüssel, Antennenmast, Generatorenhof,
## Frachtkisten und Fahne. Alle Bauteile sind facettiert und abgeschrägt
## (Stil „Stylized Low-Poly Sci-Fi“, Eiswelt-Palette) statt glatter Quader und Zylinder.
## Lokale Achsen: -x zeigt zum Pfad (Hangartor), +x ist das Generatorheck,
## +z ist die Vorderseite zur Kamera.

const ROOF_Y := 3.62

var _materials: Dictionary = {}
var _mesh_cache: Dictionary = {}
var _radar_pivot: Node3D = null
var _small_dish_pivot: Node3D = null
var _generator_glow_mat: StandardMaterial3D = null
var _beacon_mat: StandardMaterial3D = null
var _flag_mesh: MeshInstance3D = null
var _time: float = 0.0


func _ready() -> void:
	_build()


func _process(delta: float) -> void:
	_time += delta
	if _radar_pivot != null:
		_radar_pivot.rotate_y(delta * 0.55)
	if _small_dish_pivot != null:
		_small_dish_pivot.rotate_y(delta * 0.32)
	if _generator_glow_mat != null:
		_generator_glow_mat.emission_energy_multiplier = 2.5 + 0.85 * sin(_time * 3.3)
	if _beacon_mat != null:
		var on := sin(_time * 4.6) > 0.15
		_beacon_mat.emission_energy_multiplier = 3.2 if on else 0.35


# --- Bausteine ----------------------------------------------------------------

func _mat(key: String, color: Color, metallic: float = 0.0, roughness: float = 0.72) -> ShaderMaterial:
	if _materials.has(key):
		return _materials[key] as ShaderMaterial
	# Werkstoff wählen: Beton mit Schalungsfugen, Metall mit Platten und Rost,
	# Holz mit Bretterfugen oder weicher Schnee.
	var preset := "concrete"
	if key == "snow":
		preset = "snow"
	elif key.find("wood") >= 0 or key == "crate_dark":
		preset = "wood"
	elif metallic >= 0.24 or key == "crate_stripe" or key.find("steel") >= 0:
		preset = "base_metal"
	var overrides := {"roughness_base": roughness}
	if preset == "base_metal":
		overrides["metallic_base"] = clampf(metallic, 0.25, 0.9)
		overrides["panel_seed"] = float(abs(hash(key)) % 7) * 0.53
	elif preset == "snow":
		overrides["self_light"] = 0.05
	elif preset == "concrete":
		overrides["panel_seed"] = float(abs(hash(key)) % 5) + 0.4
	else:
		overrides["panel_seed"] = float(abs(hash(key)) % 5) * 0.6
	var m := SurfaceLibrary.colored(preset, color, overrides)
	_materials[key] = m
	return m


func _emissive(key: String, color: Color, energy: float) -> StandardMaterial3D:
	if _materials.has(key):
		return _materials[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.roughness = 0.4
	_materials[key] = m
	return m


## Abgeschrägter Quader (Low-Poly-Bevel): sechs Flächen, zwölf Kantenkehlen und
## acht Eckendreiecke mit flachen Normalen. Eingepackt in einem Cache, weil viele
## Bauteile dieselben Maße haben.
func _chamfer_box_mesh(size: Vector3) -> ArrayMesh:
	var key := "box|%.3f|%.3f|%.3f" % [size.x, size.y, size.z]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var min_dim := minf(size.x, minf(size.y, size.z))
	var c := clampf(min_dim * 0.16, 0.0, minf(min_dim * 0.30, 0.11))
	if min_dim < 0.03:
		c = 0.0
	var st := HothGeometry.begin()
	if c <= 0.0001:
		HothGeometry.add_box(st, Vector3.ZERO, size, Color.WHITE)
	else:
		var ix := hx - c
		var iy := hy - c
		var iz := hz - c
		# 8 Eckendreiecke
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					HothGeometry.add_tri(st,
						Vector3(sx * hx, sy * iy, sz * iz), Vector3(sx * ix, sy * hy, sz * iz), Vector3(sx * ix, sy * iy, sz * hz),
						Color.WHITE, Vector3(sx, sy, sz))
		# 6 Hauptflächen (innenliegende Rechtecke)
		for sx in [-1.0, 1.0]:
			var x: float = sx * hx
			HothGeometry.add_quad(st, Vector3(x, -iy, -iz), Vector3(x, -iy, iz), Vector3(x, iy, iz), Vector3(x, iy, -iz), Color.WHITE, Vector3(sx, 0.0, 0.0))
		for sy in [-1.0, 1.0]:
			var y: float = sy * hy
			HothGeometry.add_quad(st, Vector3(-ix, y, -iz), Vector3(ix, y, -iz), Vector3(ix, y, iz), Vector3(-ix, y, iz), Color.WHITE, Vector3(0.0, sy, 0.0))
		for sz in [-1.0, 1.0]:
			var z: float = sz * hz
			HothGeometry.add_quad(st, Vector3(-ix, -iy, z), Vector3(ix, -iy, z), Vector3(ix, iy, z), Vector3(-ix, iy, z), Color.WHITE, Vector3(0.0, 0.0, sz))
		# 12 Kantenkehlen
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				HothGeometry.add_quad(st,
					Vector3(sx * hx, sy * iy, -iz), Vector3(sx * hx, sy * iy, iz),
					Vector3(sx * ix, sy * hy, iz), Vector3(sx * ix, sy * hy, -iz),
					Color.WHITE, Vector3(sx, sy, 0.0))
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				HothGeometry.add_quad(st,
					Vector3(-ix, sy * hy, sz * iz), Vector3(ix, sy * hy, sz * iz),
					Vector3(ix, sy * iy, sz * hz), Vector3(-ix, sy * iy, sz * hz),
					Color.WHITE, Vector3(0.0, sy, sz))
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				HothGeometry.add_quad(st,
					Vector3(sx * hx, -iy, sz * iz), Vector3(sx * hx, iy, sz * iz),
					Vector3(sx * ix, iy, sz * hz), Vector3(sx * ix, -iy, sz * hz),
					Color.WHITE, Vector3(sx, 0.0, sz))
	var mesh := HothGeometry.commit(st)
	_mesh_cache[key] = mesh
	return mesh


## Facettierter Zylinder/Kegelstumpf mit flachen Normalen je Mantelseite.
func _faceted_cyl_mesh(r_top: float, r_bot: float, height: float, sides: int) -> ArrayMesh:
	var key := "cyl|%.3f|%.3f|%.3f|%d" % [r_top, r_bot, height, sides]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := HothGeometry.begin()
	HothGeometry.add_cyl(st, Vector3.ZERO, r_top, r_bot, height, sides, Color.WHITE)
	var mesh := HothGeometry.commit(st)
	_mesh_cache[key] = mesh
	return mesh


## Facettierte Einheitskugel (Radius 1), flache Normalen.
func _faceted_sphere_mesh(segments: int, rings: int) -> ArrayMesh:
	var key := "sph|%d|%d" % [segments, rings]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := HothGeometry.begin()
	HothGeometry.add_sphere(st, Vector3.ZERO, 1.0, Color.WHITE, segments, rings)
	var mesh := HothGeometry.commit(st)
	_mesh_cache[key] = mesh
	return mesh


func _box(parent: Node3D, node_name: String, center: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = _chamfer_box_mesh(size)
	mi.material_override = material
	mi.position = center
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, node_name: String, center: Vector3, radius_top: float, radius_bottom: float, height: float, material: Material, segments: int = 20) -> MeshInstance3D:
	# Aus den weichen Segmentzahlen werden bewusst wenige, klar sichtbare Facetten.
	var sides := clampi(int(round(float(segments) * 0.5)), 6, 12)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = _faceted_cyl_mesh(radius_top, radius_bottom, height, sides)
	mi.material_override = material
	mi.position = center
	parent.add_child(mi)
	return mi


func _sphere(parent: Node3D, node_name: String, center: Vector3, radius: float, material: Material, scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = _faceted_sphere_mesh(10, 5)
	mi.material_override = material
	mi.position = center
	mi.scale = scale * radius
	parent.add_child(mi)
	return mi


func _snow_drift(parent: Node3D, node_name: String, center: Vector3, radius: float, height: float, scale_x: float = 1.0, scale_z: float = 1.0) -> MeshInstance3D:
	var mat := _mat("snow", Color(0.92, 0.96, 0.995), 0.0, 0.92)
	var mi := _sphere(parent, node_name, center, radius, mat, Vector3(scale_x, height / radius, scale_z))
	return mi


## Radial ausgerichteter Rippen-Quader (Kühlrippen, Streben) um eine Y-Achse.
func _radial_box(parent: Node3D, node_name: String, angle: float, radius: float, y: float, size: Vector3, material: Material) -> MeshInstance3D:
	var mi := _box(parent, node_name, Vector3(cos(angle) * radius, y, sin(angle) * radius), size, material)
	mi.rotation.y = PI * 0.5 - angle
	return mi


# --- Aufbau -------------------------------------------------------------------

func _build() -> void:
	_build_bunker()
	_build_facade()
	_build_front_side()
	_build_roof_gear()
	_build_generator_yard()
	_build_crates()
	_build_flag()
	_build_lights()


func _build_bunker() -> void:
	var plinth := _mat("plinth", Color(0.24, 0.31, 0.41), 0.1, 0.85)
	var concrete := _mat("concrete", Color(0.46, 0.56, 0.68), 0.05, 0.76)
	var concrete_dark := _mat("concrete_dark", Color(0.34, 0.44, 0.56), 0.08, 0.78)
	var lip := _mat("lip", Color(0.62, 0.72, 0.84), 0.12, 0.6)
	var snow := _mat("snow", Color(0.78, 0.85, 0.94), 0.0, 0.9)

	# Fundament, Hauptblock, Dachplatte (abgeschrägt)
	var base_step := _box(self, "PlinthStep", Vector3(4.8, 0.10, -0.1), Vector3(10.0, 0.20, 11.6), concrete_dark)
	base_step.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_box(self, "Plinth", Vector3(4.8, 0.36, -0.1), Vector3(9.6, 0.72, 11.2), plinth)
	_box(self, "MainBlock", Vector3(4.8, 2.0, -0.1), Vector3(8.6, 2.7, 10.2), concrete)
	_box(self, "RoofSlab", Vector3(4.8, 3.40, -0.1), Vector3(9.1, 0.36, 10.7), lip)
	# Strukturfugen / dunkle Bänder an der Vorder- und Rückseite
	_box(self, "BandFrontLower", Vector3(4.8, 0.95, 5.02), Vector3(8.3, 0.14, 0.10), concrete_dark)
	_box(self, "BandFrontUpper", Vector3(4.8, 2.85, 5.02), Vector3(8.3, 0.12, 0.10), concrete_dark)
	_box(self, "CornerLeft", Vector3(0.72, 2.0, 4.94), Vector3(0.55, 2.8, 0.42), lip)
	_box(self, "CornerRight", Vector3(8.88, 2.0, 4.94), Vector3(0.55, 2.8, 0.42), lip)
	# Schräge Eckpfeiler (45° gedreht) geben der Fassade Tiefe
	for side in [-1.0, 1.0]:
		var cx: float = 0.62 if side < 0.0 else 8.98
		var brace := _box(self, "CornerBrace%s" % ("L" if side < 0.0 else "R"), Vector3(cx, 1.45, 5.32), Vector3(0.72, 2.75, 0.72), concrete)
		brace.rotation_degrees = Vector3(0.0, 45.0, 0.0)
		var cap_b := _box(self, "CornerBraceCap%s" % ("L" if side < 0.0 else "R"), Vector3(cx, 2.92, 5.32), Vector3(0.86, 0.22, 0.86), lip)
		cap_b.rotation_degrees = Vector3(0.0, 45.0, 0.0)
	# Wand-Reliefs links und rechts der Front
	for side in [-1.0, 1.0]:
		var rx: float = 1.95 if side < 0.0 else 7.8
		_box(self, "WallInset%s" % ("L" if side < 0.0 else "R"), Vector3(rx, 1.9, 5.06), Vector3(1.45, 1.15, 0.14), concrete_dark)
		_box(self, "WallInsetBar%s" % ("L" if side < 0.0 else "R"), Vector3(rx, 1.9, 5.14), Vector3(1.0, 0.16, 0.08), lip)
	_box(self, "BackWing", Vector3(10.5, 1.25, 0.1), Vector3(2.9, 2.5, 6.6), concrete_dark)
	_box(self, "BackWingCap", Vector3(10.5, 2.62, 0.1), Vector3(3.2, 0.3, 6.9), lip)
	for bz in [-2.6, 2.8]:
		var butt := _box(self, "ButtressBack%d" % int(bz * 10.0), Vector3(11.9, 1.5, bz), Vector3(0.7, 3.0, 0.8), concrete)
		butt.rotation_degrees = Vector3(0.0, 0.0, -6.0)
		_box(self, "ButtressBackCap%d" % int(bz * 10.0), Vector3(11.98, 3.04, bz), Vector3(0.82, 0.2, 0.92), lip)
	# Lüftungsschacht und Leitungen am Heckflügel
	_cyl(self, "RearVent", Vector3(11.72, 2.86, 1.7), 0.26, 0.32, 0.44, lip, 16)
	_cyl(self, "RearVentTop", Vector3(11.72, 3.14, 1.7), 0.34, 0.30, 0.14, concrete_dark, 16)
	_box(self, "RearPanelA", Vector3(11.97, 1.45, 1.6), Vector3(0.10, 0.9, 1.5), concrete)
	_box(self, "RearPanelB", Vector3(11.97, 1.45, -1.2), Vector3(0.10, 0.9, 1.5), concrete)
	# Wartungsleiter am Heckflügel
	for rail in [-0.22, 0.22]:
		_box(self, "LadderRail%s" % ("A" if rail < 0.0 else "B"), Vector3(11.98, 1.5, 1.7 + rail), Vector3(0.07, 2.0, 0.07), lip)
	for rung in 5:
		_box(self, "LadderRung%d" % rung, Vector3(11.98, 0.68 + float(rung) * 0.40, 1.7), Vector3(0.06, 0.06, 0.44), lip)

	# Dachkante: umlaufende Brüstung mit Lücken für die Technik
	_box(self, "ParapetFrontL", Vector3(1.9, 3.74, 5.16), Vector3(2.9, 0.32, 0.30), lip)
	_box(self, "ParapetFrontR", Vector3(7.9, 3.74, 5.16), Vector3(2.3, 0.32, 0.30), lip)
	_box(self, "ParapetBackL", Vector3(1.7, 3.74, -5.36), Vector3(2.5, 0.32, 0.30), lip)
	_box(self, "ParapetBackR", Vector3(8.0, 3.74, -5.36), Vector3(2.1, 0.32, 0.30), lip)
	_box(self, "ParapetLeft", Vector3(0.38, 3.74, -0.2), Vector3(0.30, 0.32, 9.2), lip)
	_box(self, "ParapetRight", Vector3(9.22, 3.74, 0.0), Vector3(0.30, 0.32, 7.0), lip)
	for px2 in [2.0, 4.6, 7.3]:
		_box(self, "ParapetPost%d" % int(px2 * 10.0), Vector3(px2, 3.78, 5.20), Vector3(0.34, 0.44, 0.38), concrete_dark)
	# Dachkante vorn als Schneewehe
	_box(self, "RoofSnowEdge", Vector3(4.7, 3.68, 5.02), Vector3(8.8, 0.16, 0.62), snow)
	_box(self, "RoofSnowEdge2", Vector3(4.7, 3.70, 4.55), Vector3(7.6, 0.14, 0.5), snow)
	_box(self, "BackSnowCap", Vector3(10.5, 2.86, 0.1), Vector3(3.1, 0.22, 6.7), snow)
	# Schneewehen an den Ecken und Kanten (facettierte Hügel)
	_snow_drift(self, "SnowCornerA", Vector3(0.5, 0.10, -5.3), 1.4, 0.34, 1.2, 0.9)
	_snow_drift(self, "SnowCornerB", Vector3(9.2, 0.10, -5.4), 1.5, 0.36, 1.2, 1.0)
	_snow_drift(self, "SnowCornerC", Vector3(9.3, 0.10, 5.3), 1.3, 0.32, 1.1, 0.9)
	_snow_drift(self, "SnowCornerD", Vector3(-0.2, 0.10, 5.5), 1.2, 0.30, 1.0, 0.9)
	_snow_drift(self, "SnowRoofA", Vector3(1.5, 3.66, 3.9), 1.25, 0.24, 1.1, 0.8)
	_snow_drift(self, "SnowRoofB", Vector3(8.1, 3.66, 3.7), 1.35, 0.26, 1.0, 0.85)
	_snow_drift(self, "SnowRoofC", Vector3(8.3, 3.66, -4.2), 1.3, 0.24, 1.0, 0.8)
	_snow_drift(self, "SnowRoofD", Vector3(1.2, 3.66, -4.4), 1.2, 0.22, 1.0, 0.8)
	_snow_drift(self, "SnowRoofE", Vector3(4.6, 3.64, 0.6), 1.05, 0.18, 1.3, 0.75)
	# Eingegrabener Fels-/Eiskamm hinter dem Gebäude
	_snow_drift(self, "SnowRearA", Vector3(12.4, 0.08, -3.8), 1.7, 0.72, 1.35, 1.0)
	_snow_drift(self, "SnowRearB", Vector3(12.5, 0.08, 4.5), 1.8, 0.80, 1.3, 1.05)
	_snow_drift(self, "SnowFrontLow", Vector3(5.0, 0.06, 5.65), 1.0, 0.22, 2.6, 0.42)


func _build_facade() -> void:
	var frame := _mat("frame", Color(0.21, 0.30, 0.41), 0.25, 0.6)
	var door := _mat("door", Color(0.11, 0.17, 0.25), 0.3, 0.55)
	var rib := _mat("rib", Color(0.24, 0.34, 0.47), 0.35, 0.5)
	var pillar := _mat("pillar", Color(0.37, 0.47, 0.59), 0.1, 0.72)
	var cyan := _emissive("cyan_strip", Color(0.35, 0.78, 1.0), 3.2)
	var amber := _emissive("amber_dot", Color(1.0, 0.64, 0.34), 2.4)
	var plate := _mat("sign_plate", Color(0.13, 0.20, 0.29), 0.2, 0.6)
	var snow := _mat("snow", Color(0.92, 0.96, 0.995), 0.0, 0.92)

	# Hangartor an der Westseite (x = 0.5 ist die Wandfläche)
	_box(self, "DoorFrame", Vector3(0.34, 1.52, 0.0), Vector3(0.34, 3.04, 4.3), frame)
	_box(self, "DoorRecess", Vector3(0.22, 1.30, 0.0), Vector3(0.16, 2.42, 3.35), door)
	for side in [-1.0, 1.0]:
		var z: float = float(side) * 0.84
		_box(self, "DoorLeaf%d" % int(side), Vector3(0.12, 1.30, z), Vector3(0.14, 2.34, 1.56), rib)
		for k in 4:
			_box(self, "DoorRib%d_%d" % [int(side), k], Vector3(0.04, 0.48 + k * 0.52, z), Vector3(0.08, 0.10, 1.42), door)
		# Schräge Verstrebung und Scharnierklötze auf jedem Torflügel
		var brace := _box(self, "DoorBrace%d" % int(side), Vector3(0.03, 1.30, z), Vector3(0.07, 0.12, 1.75), frame)
		brace.rotation_degrees = Vector3(float(side) * 31.0, 0.0, 0.0)
		for hy in [0.34, 1.30, 2.26]:
			_box(self, "DoorHinge%d_%d" % [int(side), int(hy * 10.0)], Vector3(0.05, hy, float(side) * 1.60), Vector3(0.10, 0.20, 0.14), frame)
	_box(self, "DoorSeam", Vector3(0.05, 1.30, 0.0), Vector3(0.09, 2.34, 0.10), frame)
	# Leuchtbalken über und neben dem Tor
	_box(self, "DoorLightTop", Vector3(0.10, 3.02, 0.0), Vector3(0.10, 0.16, 3.9), cyan)
	_box(self, "DoorLightLeft", Vector3(0.10, 1.48, -2.12), Vector3(0.10, 2.25, 0.13), cyan)
	_box(self, "DoorLightRight", Vector3(0.10, 1.48, 2.12), Vector3(0.10, 2.25, 0.13), cyan)
	# Strebepfeiler und Schild mit Schriftzug
	for z in [-2.55, 2.55]:
		_box(self, "FacadePillar%+.1f" % z, Vector3(0.30, 1.7, z), Vector3(0.62, 3.4, 0.62), pillar)
		_box(self, "FacadePillarCap%+.1f" % z, Vector3(0.28, 3.50, z), Vector3(0.74, 0.22, 0.74), frame)
		_sphere(self, "FacadePillarSnow%+.1f" % z, Vector3(0.28, 3.66, z), 1.0, snow, Vector3(0.40, 0.13, 0.40))
		# Schräge Konsole über dem Pfeiler
		var corbel := _box(self, "FacadeCorbel%+.1f" % z, Vector3(0.52, 2.98, z), Vector3(0.62, 0.24, 0.44), frame)
		corbel.rotation_degrees = Vector3(0.0, 0.0, -22.0)
	for z in [-4.35, 4.35]:
		_box(self, "FacadeRib%+.1f" % z, Vector3(0.42, 1.65, z), Vector3(0.42, 3.3, 0.72), pillar)
		_box(self, "FacadeRibFoot%+.1f" % z, Vector3(0.42, 0.28, z), Vector3(0.58, 0.56, 0.88), frame)
	# Schild über dem Tor mit seitlichen Haltern
	_box(self, "SignPlate", Vector3(0.24, 3.96, 0.0), Vector3(0.18, 0.64, 4.6), plate)
	for sz in [-2.0, 2.0]:
		_box(self, "SignBracket%+.0f" % sz, Vector3(0.34, 3.96, sz), Vector3(0.20, 0.30, 0.36), frame)
	var sign := Label3D.new()
	sign.name = "BaseSign"
	sign.text = "ECHO BASE"
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "sans-serif"])
	font.font_weight = 700
	sign.font = font
	sign.font_size = 96
	sign.pixel_size = 0.0026
	sign.position = Vector3(0.13, 3.96, 0.0)
	sign.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	sign.modulate = Color(0.88, 0.95, 1.0)
	sign.outline_size = 10
	sign.outline_modulate = Color(0.05, 0.10, 0.17, 0.9)
	sign.shaded = false
	add_child(sign)
	# Kleine Statusleuchten am Fundament
	for i in 7:
		var z2 := -4.2 + float(i) * 1.4
		var light_mat := cyan if i % 2 == 0 else amber
		_box(self, "StatusLight%d" % i, Vector3(0.46, 0.78, z2), Vector3(0.08, 0.10, 0.22), light_mat)
		_box(self, "StatusLightFrame%d" % i, Vector3(0.42, 0.78, z2), Vector3(0.07, 0.20, 0.32), frame)
	# Lüftungsgitter rechts neben dem Tor
	for k in 3:
		_box(self, "FacadeVent%d" % k, Vector3(0.44, 1.55 + k * 0.36, 3.55), Vector3(0.10, 0.14, 1.05), frame)


func _build_front_side() -> void:
	# Vorderseite (+z) mit Wartungstür, Lüftung, Rohren und Leitungen
	var wall := _mat("front_wall", Color(0.38, 0.47, 0.59), 0.05, 0.76)
	var dark := _mat("front_dark", Color(0.15, 0.23, 0.33), 0.2, 0.62)
	var metal := _mat("metal_pipe", Color(0.55, 0.65, 0.77), 0.55, 0.38)
	var amber := _emissive("amber_dot", Color(1.0, 0.64, 0.34), 2.4)
	var cyan := _emissive("cyan_strip", Color(0.35, 0.78, 1.0), 3.2)

	# Wartungstür mit Rahmen, Scharnieren und kleinem Vordach
	_box(self, "ServiceDoorFrame", Vector3(3.0, 1.38, 5.18), Vector3(1.72, 2.34, 0.16), dark)
	_box(self, "ServiceDoor", Vector3(3.0, 1.34, 5.24), Vector3(1.36, 2.08, 0.12), wall)
	_box(self, "ServiceDoorSeam", Vector3(3.0, 1.34, 5.31), Vector3(0.05, 2.0, 0.05), dark)
	_box(self, "ServiceDoorLamp", Vector3(3.0, 2.72, 5.26), Vector3(0.44, 0.14, 0.12), amber)
	_box(self, "ServiceDoorLight", Vector3(3.0, 2.92, 5.16), Vector3(0.95, 0.08, 0.12), cyan)
	for hy in [0.66, 2.02]:
		_box(self, "ServiceDoorHinge%d" % int(hy * 10.0), Vector3(2.36, hy, 5.30), Vector3(0.10, 0.22, 0.08), dark)
	_box(self, "ServiceDoorHandle", Vector3(3.52, 1.32, 5.31), Vector3(0.10, 0.26, 0.08), dark)
	var awning := _box(self, "ServiceDoorAwning", Vector3(3.0, 2.62, 5.36), Vector3(1.9, 0.10, 0.42), dark)
	awning.rotation_degrees = Vector3(14.0, 0.0, 0.0)
	# Lüftungsgitter mit Schacht
	for k in 5:
		_box(self, "VentSlat%d" % k, Vector3(6.55, 1.05 + k * 0.30, 5.06), Vector3(1.75, 0.14, 0.10), dark)
	_box(self, "VentFrame", Vector3(6.55, 1.65, 5.02), Vector3(2.05, 1.72, 0.08), wall)
	for vx in [5.42, 7.68]:
		_box(self, "VentPost%d" % int(vx * 10.0), Vector3(vx, 1.65, 5.10), Vector3(0.16, 1.84, 0.16), dark)
	_box(self, "VentHood", Vector3(6.55, 2.58, 5.16), Vector3(2.2, 0.14, 0.36), dark)
	# Rohrleitungen entlang der Wand mit Schellen und Bogen
	var pipe_a := _cyl(self, "PipeA", Vector3(6.5, 2.86, 5.16), 0.10, 0.10, 5.6, metal, 14)
	pipe_a.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	var pipe_b := _cyl(self, "PipeB", Vector3(5.4, 0.62, 5.18), 0.075, 0.075, 3.6, metal, 12)
	pipe_b.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	var pipe_c := _cyl(self, "PipeElbow", Vector3(8.35, 2.48, 5.16), 0.10, 0.10, 0.78, metal, 12)
	_box(self, "PipeElbowJoint", Vector3(8.35, 2.86, 5.16), Vector3(0.28, 0.28, 0.28), dark)
	for x in [4.2, 6.0, 7.8]:
		_box(self, "PipeClamp%d" % int(x * 10.0), Vector3(x, 2.86, 5.14), Vector3(0.14, 0.30, 0.26), dark)
	_box(self, "PipeClampLow", Vector3(5.4, 0.62, 5.14), Vector3(0.14, 0.24, 0.22), dark)
	# Kabelkanäle und Wandplatten
	_box(self, "ConduitA", Vector3(1.2, 2.2, 5.06), Vector3(0.10, 0.10, 0.08), dark)
	_box(self, "ConduitB", Vector3(1.2, 0.9, 5.06), Vector3(0.10, 2.6, 0.08), dark)
	_box(self, "WallPanelA", Vector3(2.1, 2.2, 5.05), Vector3(1.3, 0.9, 0.10), wall)
	_box(self, "WallPanelB", Vector3(4.85, 2.5, 5.05), Vector3(1.4, 0.7, 0.10), wall)
	_box(self, "WallPanelC", Vector3(4.85, 3.18, 5.06), Vector3(1.6, 0.16, 0.12), dark)
	# Eckpfeiler vorn mit Schneekappe
	_box(self, "FrontPillarL", Vector3(0.95, 1.9, 5.12), Vector3(0.5, 3.2, 0.38), _mat("pillar", Color(0.37, 0.47, 0.59), 0.1, 0.72))
	_box(self, "FrontPillarR", Vector3(8.65, 1.9, 5.12), Vector3(0.5, 3.2, 0.38), _mat("pillar", Color(0.37, 0.47, 0.59), 0.1, 0.72))
	var snow := _mat("snow", Color(0.92, 0.96, 0.995), 0.0, 0.92)
	_sphere(self, "FrontPillarSnowL", Vector3(0.95, 3.54, 5.12), 1.0, snow, Vector3(0.34, 0.13, 0.28))
	_sphere(self, "FrontPillarSnowR", Vector3(8.65, 3.54, 5.12), 1.0, snow, Vector3(0.34, 0.13, 0.28))


func _build_roof_gear() -> void:
	var metal := _mat("roof_metal", Color(0.48, 0.58, 0.70), 0.45, 0.42)
	var dark := _mat("roof_dark", Color(0.20, 0.28, 0.38), 0.35, 0.55)
	var light := _mat("roof_light", Color(0.66, 0.75, 0.86), 0.3, 0.45)
	var snow := _mat("snow", Color(0.92, 0.96, 0.995), 0.0, 0.92)

	# --- Schildgenerator ---
	var gen := Node3D.new()
	gen.name = "ShieldGenerator"
	gen.position = Vector3(3.25, ROOF_Y, -1.45)
	add_child(gen)
	_cyl(gen, "GenBaseStep", Vector3(0.0, 0.07, 0.0), 1.34, 1.42, 0.14, dark, 16)
	_cyl(gen, "GenBase", Vector3(0.0, 0.24, 0.0), 1.14, 1.26, 0.26, dark, 16)
	_cyl(gen, "GenRingLower", Vector3(0.0, 0.44, 0.0), 0.98, 0.98, 0.14, light, 16)
	_cyl(gen, "GenDrum", Vector3(0.0, 0.86, 0.0), 0.86, 0.90, 0.78, _mat("gen_drum", Color(0.22, 0.36, 0.52), 0.5, 0.38), 16)
	_generator_glow_mat = _emissive("gen_glow", Color(0.36, 0.80, 1.0), 2.8)
	for k in 3:
		_cyl(gen, "GenCoil%d" % k, Vector3(0.0, 0.62 + float(k) * 0.27, 0.0), 0.93, 0.93, 0.09, _generator_glow_mat, 16)
	# Kühlrippen rund um die Trommel
	for k in 8:
		var ang_fin := TAU * float(k) / 8.0 + 0.39
		_radial_box(gen, "GenFin%d" % k, ang_fin, 0.92, 0.86, Vector3(0.13, 0.60, 0.24), dark)
	# Ringband und Streben
	_cyl(gen, "GenBand", Vector3(0.0, 1.16, 0.0), 0.98, 0.98, 0.08, metal, 8)
	_cyl(gen, "GenUpper", Vector3(0.0, 1.46, 0.0), 0.66, 0.80, 0.44, metal, 16)
	_cyl(gen, "GenCap", Vector3(0.0, 1.80, 0.0), 0.36, 0.62, 0.26, light, 8)
	_cyl(gen, "GenEmitter", Vector3(0.0, 2.04, 0.0), 0.16, 0.26, 0.30, _generator_glow_mat, 8)
	_sphere(gen, "GenCore", Vector3(0.0, 2.16, 0.0), 0.20, _generator_glow_mat)
	for k in 4:
		var ang := TAU * float(k) / 4.0 + 0.4
		var strut := _box(gen, "GenStrut%d" % k, Vector3(cos(ang) * 1.06, 0.72, sin(ang) * 1.06), Vector3(0.15, 0.98, 0.15), metal)
		strut.rotation.y = -ang
		var foot := _box(gen, "GenStrutFoot%d" % k, Vector3(cos(ang) * 1.10, 0.24, sin(ang) * 1.10), Vector3(0.30, 0.16, 0.30), dark)
		foot.rotation.y = -ang
	_sphere(gen, "GenCapSnow", Vector3(0.0, 1.90, 0.0), 1.0, snow, Vector3(0.42, 0.11, 0.42))

	# --- Große Radarschüssel (dreht sich) ---
	var radar := Node3D.new()
	radar.name = "RadarAssembly"
	radar.position = Vector3(6.35, ROOF_Y, -1.9)
	add_child(radar)
	_box(radar, "RadarFoot", Vector3(0.0, 0.16, 0.0), Vector3(1.15, 0.32, 1.15), dark)
	_box(radar, "RadarFootTop", Vector3(0.0, 0.36, 0.0), Vector3(0.8, 0.14, 0.8), metal)
	for k in 4:
		var fa := TAU * float(k) / 4.0 + PI * 0.25
		var foot_bolt := _box(radar, "RadarFootBolt%d" % k, Vector3(cos(fa) * 0.44, 0.30, sin(fa) * 0.44), Vector3(0.14, 0.10, 0.14), light)
		foot_bolt.rotation.y = -fa
	_cyl(radar, "RadarMast", Vector3(0.0, 1.42, 0.0), 0.12, 0.16, 2.1, metal, 14)
	_cyl(radar, "RadarMastBase", Vector3(0.0, 0.62, 0.0), 0.20, 0.28, 0.22, dark, 8)
	_cyl(radar, "RadarBearing", Vector3(0.0, 2.48, 0.0), 0.24, 0.24, 0.22, dark, 8)
	for k in 4:
		var ra := TAU * float(k) / 4.0 + 0.2
		_box(radar, "RadarRib%d" % k, Vector3(cos(ra) * 0.24, 1.42, sin(ra) * 0.24), Vector3(0.07, 1.55, 0.07), light)
	_radar_pivot = Node3D.new()
	_radar_pivot.name = "RadarPivot"
	_radar_pivot.position = Vector3(0.0, 2.6, 0.0)
	radar.add_child(_radar_pivot)
	var dish_mat := SurfaceLibrary.create("base_metal", {
		"use_vertex_color": true, "vertex_color_srgb": false, "world_space": false,
		"panel_scale": 2.2, "panel_seed": 4.0, "wear": 0.35, "grime": 0.4,
		"snow_amount": 0.35, "frost": 0.4, "roughness_base": 0.34, "metallic_base": 0.5,
		"bump_height": 0.02, "ground_grime": 0.0,
	}, false, true)
	var dish_mesh := HothGeometry.build_dish_mesh(24, 4)
	dish_mesh.surface_set_material(0, dish_mat)
	var dish_rig := Node3D.new()
	dish_rig.name = "DishRig"
	dish_rig.position = Vector3(0.0, 0.26, 0.30)
	dish_rig.rotation_degrees = Vector3(56.0, 0.0, 0.0)
	_radar_pivot.add_child(dish_rig)
	var dish := MeshInstance3D.new()
	dish.name = "RadarDish"
	dish.mesh = dish_mesh
	dish.position = Vector3(0.0, 0.45, 0.0)
	dish.scale = Vector3(1.32, 0.62, 1.32)
	dish_rig.add_child(dish)
	# Schüsselrückseite mit Verstrebungen und Gegengewicht
	_cyl(dish_rig, "DishHub", Vector3(0.0, 0.30, 0.0), 0.24, 0.34, 0.42, dark, 14)
	_cyl(dish_rig, "DishBack", Vector3(0.0, 0.04, 0.0), 0.46, 0.30, 0.22, dark, 8)
	# Hals verbindet Drehlager und Schüsselhubbel lückenlos.
	_cyl(dish_rig, "DishNeck", Vector3(0.0, -0.04, 0.0), 0.11, 0.15, 0.67, dark, 12)
	for k in 4:
		var ba := TAU * float(k) / 4.0 + PI * 0.25
		var brace := _box(dish_rig, "DishBrace%d" % k, Vector3(cos(ba) * 0.34, 0.26, sin(ba) * 0.34), Vector3(0.09, 0.40, 0.09), metal)
		brace.rotation = Vector3(sin(ba) * 0.5, 0.0, -cos(ba) * 0.5)
	_box(dish_rig, "DishCounterweight", Vector3(0.0, -0.02, 0.16), Vector3(0.34, 0.24, 0.22), light)
	# Der Speisestab reicht bis in den Hub an der Schüsselmitte (kein Spalt mehr).
	var feed := _cyl(dish_rig, "DishFeedArm", Vector3(0.0, 0.88, 0.0), 0.035, 0.035, 1.50, metal, 8)
	feed.name = "DishFeedArm"
	_box(dish_rig, "DishFeed", Vector3(0.0, 1.66, 0.0), Vector3(0.20, 0.22, 0.20), _emissive("feed_orange", Color(1.0, 0.62, 0.32), 1.2))
	for k in 3:
		var ang2 := TAU * float(k) / 3.0
		var strut := _box(dish_rig, "DishStrut%d" % k, Vector3(cos(ang2) * 0.30, 0.98, sin(ang2) * 0.30), Vector3(0.05, 1.12, 0.05), metal)
		strut.rotation = Vector3(sin(ang2) * 0.22, 0.0, -cos(ang2) * 0.22)

	# --- Kleine Kommandoschüssel ---
	var small := Node3D.new()
	small.name = "SmallRadar"
	small.position = Vector3(7.75, ROOF_Y, 2.35)
	add_child(small)
	_cyl(small, "SmallFoot", Vector3(0.0, 0.14, 0.0), 0.36, 0.42, 0.28, dark, 14)
	_cyl(small, "SmallFootRing", Vector3(0.0, 0.32, 0.0), 0.28, 0.34, 0.10, metal, 8)
	_cyl(small, "SmallMast", Vector3(0.0, 0.86, 0.0), 0.07, 0.09, 1.2, metal, 12)
	_small_dish_pivot = Node3D.new()
	_small_dish_pivot.name = "SmallDishPivot"
	_small_dish_pivot.position = Vector3(0.0, 1.5, 0.0)
	small.add_child(_small_dish_pivot)
	var small_rig := Node3D.new()
	small_rig.rotation_degrees = Vector3(38.0, 0.0, 0.0)
	_small_dish_pivot.add_child(small_rig)
	var dish2 := MeshInstance3D.new()
	dish2.name = "SmallDish"
	dish2.mesh = dish_mesh
	dish2.position = Vector3(0.0, 0.2, 0.0)
	dish2.scale = Vector3(0.62, 0.30, 0.62)
	small_rig.add_child(dish2)
	_cyl(small_rig, "SmallNeck", Vector3(0.0, 0.02, 0.0), 0.06, 0.08, 0.36, dark, 10)
	_cyl(small_rig, "SmallFeed", Vector3(0.0, 0.40, 0.0), 0.05, 0.06, 0.58, dark, 10)
	_box(small_rig, "SmallFeedTip", Vector3(0.0, 0.70, 0.0), Vector3(0.14, 0.14, 0.14), _emissive("feed_orange", Color(1.0, 0.62, 0.32), 1.2))

	# --- Antennenmast mit Warnlicht ---
	var mast := Node3D.new()
	mast.name = "AntennaMast"
	mast.position = Vector3(1.15, ROOF_Y, -3.55)
	add_child(mast)
	_box(mast, "MastFoot", Vector3(0.0, 0.16, 0.0), Vector3(0.62, 0.32, 0.62), dark)
	_cyl(mast, "MastPole", Vector3(0.0, 2.1, 0.0), 0.055, 0.10, 3.9, metal, 10)
	for k in 3:
		var ga := TAU * float(k) / 3.0 + 0.5
		var guy := _box(mast, "MastGuy%d" % k, Vector3(cos(ga) * 0.24, 0.58, sin(ga) * 0.24), Vector3(0.05, 0.92, 0.05), light)
		guy.rotation = Vector3(sin(ga) * 0.5, 0.0, -cos(ga) * 0.5)
	_box(mast, "MastBarA", Vector3(0.0, 2.55, 0.0), Vector3(1.55, 0.05, 0.05), light)
	_box(mast, "MastBarB", Vector3(0.0, 3.15, 0.0), Vector3(1.0, 0.05, 0.05), light)
	_box(mast, "MastBarC", Vector3(0.0, 3.55, 0.0), Vector3(0.6, 0.05, 0.05), light)
	for side_x in [-0.72, 0.72]:
		_box(mast, "MastElement%s" % ("L" if side_x < 0.0 else "R"), Vector3(side_x, 2.55, 0.0), Vector3(0.08, 0.34, 0.08), dark)
	_cyl(mast, "MastTop", Vector3(0.0, 4.06, 0.0), 0.10, 0.14, 0.18, dark, 10)
	_beacon_mat = _emissive("beacon_red", Color(1.0, 0.30, 0.22), 3.2)
	_sphere(mast, "Beacon", Vector3(0.0, 4.28, 0.0), 0.13, _beacon_mat)
	_cyl(mast, "MastSnowRing", Vector3(0.0, 0.36, 0.0), 0.46, 0.54, 0.10, snow, 8)

	# --- Dachluken und Kabel ---
	for pos in [Vector2(1.7, 2.6), Vector2(5.15, 3.25), Vector2(7.9, 0.2)]:
		var hatch_pos: Vector3 = Vector3(pos.x, ROOF_Y + 0.16, pos.y)
		_box(self, "RoofHatch%d_%d" % [int(pos.x * 10.0), int(pos.y * 10.0)], hatch_pos, Vector3(1.10, 0.30, 1.30), metal)
		_box(self, "RoofHatchSnow%d_%d" % [int(pos.x * 10.0), int(pos.y * 10.0)], hatch_pos + Vector3(0.0, 0.19, 0.0), Vector3(1.02, 0.12, 1.22), snow)
		_box(self, "RoofHatchRim%d_%d" % [int(pos.x * 10.0), int(pos.y * 10.0)], hatch_pos + Vector3(0.0, -0.10, 0.0), Vector3(1.26, 0.10, 1.46), dark)
	_box(self, "RoofDuct", Vector3(5.5, ROOF_Y + 0.22, 0.85), Vector3(3.4, 0.28, 0.42), dark)
	_box(self, "RoofDuctRibA", Vector3(4.5, ROOF_Y + 0.24, 0.85), Vector3(0.16, 0.38, 0.52), metal)
	_box(self, "RoofDuctRibB", Vector3(6.5, ROOF_Y + 0.24, 0.85), Vector3(0.16, 0.38, 0.52), metal)
	_box(self, "RoofDuctSnow", Vector3(5.5, ROOF_Y + 0.40, 0.85), Vector3(2.9, 0.08, 0.34), snow)
	_box(self, "RoofConduit", Vector3(2.4, ROOF_Y + 0.10, -3.9), Vector3(4.8, 0.10, 0.16), dark)
	# Steuerkasten auf dem Dach
	_box(self, "RoofConsole", Vector3(4.7, ROOF_Y + 0.42, -3.9), Vector3(1.05, 0.86, 0.62), metal)
	_box(self, "RoofConsoleTop", Vector3(4.7, ROOF_Y + 0.88, -3.9), Vector3(1.15, 0.10, 0.72), dark)
	_box(self, "RoofConsoleScreen", Vector3(4.98, ROOF_Y + 0.48, -3.58), Vector3(0.36, 0.22, 0.05), _emissive("cyan_strip", Color(0.35, 0.78, 1.0), 3.2))
	_sphere(self, "RoofConsoleSnow", Vector3(4.7, ROOF_Y + 0.94, -3.9), 1.0, snow, Vector3(0.56, 0.11, 0.36))


func _build_generator_yard() -> void:
	var dark := _mat("yard_dark", Color(0.20, 0.28, 0.38), 0.35, 0.55)
	var housing := _mat("yard_housing", Color(0.36, 0.45, 0.56), 0.25, 0.6)
	var metal := _mat("roof_metal", Color(0.48, 0.58, 0.70), 0.45, 0.42)
	var tank := _mat("tank", Color(0.55, 0.65, 0.77), 0.4, 0.42)
	var orange := _emissive("vent_orange", Color(1.0, 0.56, 0.30), 2.2)
	var cyan := _emissive("cyan_strip", Color(0.35, 0.78, 1.0), 3.2)
	var snow := _mat("snow", Color(0.92, 0.96, 0.995), 0.0, 0.92)

	var yard := Node3D.new()
	yard.name = "GeneratorYard"
	yard.position = Vector3(10.6, 0.0, -3.4)
	add_child(yard)
	_box(yard, "YardPad", Vector3(0.0, 0.14, 0.0), Vector3(3.2, 0.28, 3.6), _mat("plinth", Color(0.24, 0.31, 0.41), 0.1, 0.85))
	_box(yard, "YardHousing", Vector3(0.2, 1.05, 0.0), Vector3(2.2, 1.62, 2.5), housing)
	_box(yard, "YardHousingTop", Vector3(0.2, 1.94, 0.0), Vector3(2.36, 0.22, 2.66), metal)
	_box(yard, "YardSnow", Vector3(0.2, 2.12, 0.0), Vector3(2.1, 0.18, 2.4), snow)
	# Eckstreben und Seitenplatten am Gehäuse
	for sx in [-0.86, 1.26]:
		for sz in [-1.12, 1.12]:
			_box(yard, "YardPost%.0f_%.0f" % [sx * 10.0, sz * 10.0], Vector3(sx, 1.08, sz), Vector3(0.20, 1.70, 0.20), dark)
	_box(yard, "YardSidePlate", Vector3(-0.92, 1.05, 0.0), Vector3(0.10, 0.96, 1.6), housing)
	for k in 4:
		_box(yard, "YardFin%d" % k, Vector3(-0.55 + float(k) * 0.5, 1.05, 1.31), Vector3(0.14, 1.15, 0.14), dark)
	_box(yard, "YardGlowSlit", Vector3(0.2, 1.52, 1.31), Vector3(1.65, 0.15, 0.10), orange)
	_box(yard, "YardGlowSlitLow", Vector3(0.2, 0.48, 1.31), Vector3(1.65, 0.10, 0.10), orange)
	# Dachlüfter auf dem Gehäuse
	_cyl(yard, "YardFanBase", Vector3(0.2, 2.20, -0.35), 0.42, 0.48, 0.16, dark, 12)
	_cyl(yard, "YardFanCowl", Vector3(0.2, 2.34, -0.35), 0.30, 0.40, 0.16, metal, 8)
	_cyl(yard, "YardFanHub", Vector3(0.2, 2.44, -0.35), 0.12, 0.14, 0.08, dark, 8)
	# Zwei Kühltanks mit cyanem Ring
	for k in 2:
		var tx := 1.15 - float(k) * 0.95
		var tz := 2.15 + float(k) * 0.5
		_cyl(yard, "Tank%d" % k, Vector3(tx, 0.95, tz), 0.42, 0.46, 1.5, tank, 18)
		_sphere(yard, "TankCap%d" % k, Vector3(tx, 1.70, tz), 0.42, tank, Vector3(1.0, 0.45, 1.0))
		_cyl(yard, "TankBand%d" % k, Vector3(tx, 1.22, tz), 0.47, 0.47, 0.10, cyan, 18)
		_cyl(yard, "TankBase%d" % k, Vector3(tx, 0.22, tz), 0.52, 0.56, 0.16, dark, 18)
		_cyl(yard, "TankSkirt%d" % k, Vector3(tx, 0.36, tz), 0.48, 0.52, 0.12, metal, 8)
		_cyl(yard, "TankVent%d" % k, Vector3(tx, 1.94, tz), 0.07, 0.10, 0.20, dark, 8)
		_sphere(yard, "TankSnow%d" % k, Vector3(tx, 1.88, tz), 1.0, snow, Vector3(0.34, 0.09, 0.34))
	var pipe := _cyl(yard, "YardPipe", Vector3(-0.9, 1.1, 1.55), 0.09, 0.09, 1.6, metal, 12)
	pipe.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	_cyl(yard, "YardPipeRiser", Vector3(-0.36, 0.72, 2.15), 0.08, 0.08, 0.9, metal, 8)
	_cyl(yard, "YardPipeCorner", Vector3(-0.36, 1.12, 2.15), 0.14, 0.14, 0.20, dark, 8)
	_box(yard, "YardPipeClamp", Vector3(-1.1, 1.1, 1.55), Vector3(0.16, 0.30, 0.30), dark)
	_snow_drift(yard, "YardSnowA", Vector3(-1.0, 0.16, 1.6), 0.9, 0.3, 1.0, 0.8)
	_snow_drift(yard, "YardSnowB", Vector3(1.1, 0.16, 2.9), 1.0, 0.3, 1.0, 0.8)


func _build_crates() -> void:
	var wood := _mat("crate_wood", Color(0.58, 0.46, 0.34), 0.05, 0.85)
	var wood_dark := _mat("crate_dark", Color(0.42, 0.34, 0.26), 0.05, 0.88)
	var steel := _mat("crate_steel", Color(0.36, 0.44, 0.55), 0.35, 0.55)
	var orange := _mat("crate_stripe", Color(0.86, 0.48, 0.22), 0.05, 0.7)
	var snow := _mat("snow", Color(0.92, 0.96, 0.995), 0.0, 0.92)
	# Frachtkisten vor der rechten Vorderseite
	_box(self, "CrateA", Vector3(1.1, 0.50, 6.05), Vector3(1.25, 1.0, 1.05), wood)
	_box(self, "CrateASnow", Vector3(1.1, 1.04, 6.05), Vector3(1.30, 0.12, 1.10), snow)
	_box(self, "CrateAStripe", Vector3(1.1, 0.58, 6.59), Vector3(1.26, 0.20, 0.06), orange)
	for sx in [-0.58, 0.58]:
		for sz in [-0.48, 0.48]:
			_box(self, "CrateACorner%.0f_%.0f" % [sx * 100.0, sz * 100.0], Vector3(1.1 + sx, 0.52, 6.05 + sz), Vector3(0.11, 0.96, 0.11), steel)
	_box(self, "CrateABand", Vector3(1.1, 0.86, 6.05), Vector3(1.10, 0.07, 1.12), steel)
	_box(self, "CrateAClamp", Vector3(1.1, 0.72, 6.60), Vector3(0.20, 0.16, 0.06), steel)
	_box(self, "CrateB", Vector3(2.45, 0.42, 6.25), Vector3(1.0, 0.84, 0.95), steel)
	_box(self, "CrateBSnow", Vector3(2.45, 0.88, 6.25), Vector3(1.05, 0.12, 1.0), snow)
	_box(self, "CrateBStripe", Vector3(2.45, 0.50, 6.74), Vector3(0.82, 0.16, 0.05), orange)
	_box(self, "CrateBLatch", Vector3(2.45, 0.78, 6.74), Vector3(0.24, 0.16, 0.06), wood_dark)
	_box(self, "CrateC", Vector3(1.25, 1.32, 6.10), Vector3(0.85, 0.52, 0.8), wood_dark)
	_box(self, "CrateCSnow", Vector3(1.25, 1.60, 6.10), Vector3(0.90, 0.10, 0.85), snow)
	_box(self, "CrateCStripe", Vector3(1.25, 1.34, 6.52), Vector3(0.70, 0.12, 0.05), orange)
	_box(self, "CrateD", Vector3(3.45, 0.36, 5.95), Vector3(0.8, 0.72, 0.75), wood)
	_box(self, "CrateDSnow", Vector3(3.45, 0.76, 5.95), Vector3(0.84, 0.10, 0.80), snow)
	_box(self, "CrateDStripe", Vector3(3.45, 0.40, 6.34), Vector3(0.62, 0.14, 0.05), orange)
	# Kisten an der Generatorecke
	_box(self, "YardCrateA", Vector3(12.1, 0.42, -0.4), Vector3(1.1, 0.84, 1.0), wood_dark)
	_box(self, "YardCrateASnow", Vector3(12.1, 0.88, -0.4), Vector3(1.15, 0.11, 1.05), snow)
	_box(self, "YardCrateAStripe", Vector3(12.1, 0.46, 0.11), Vector3(0.9, 0.14, 0.05), orange)
	_box(self, "YardCrateB", Vector3(12.0, 0.34, 0.65), Vector3(0.9, 0.68, 0.9), steel)
	_box(self, "YardCrateBSnow", Vector3(12.0, 0.72, 0.65), Vector3(0.94, 0.10, 0.94), snow)


func _build_flag() -> void:
	var pole := _mat("flag_pole", Color(0.68, 0.75, 0.84), 0.6, 0.35)
	var base := _mat("plinth", Color(0.24, 0.31, 0.41), 0.1, 0.85)
	var gold := _mat("flag_gold", Color(0.86, 0.72, 0.42), 0.65, 0.35)

	var flag_root := Node3D.new()
	flag_root.name = "Flag"
	flag_root.position = Vector3(-0.15, 0.0, 6.6)
	add_child(flag_root)
	_cyl(flag_root, "FlagBaseStep", Vector3(0.0, 0.10, 0.0), 0.60, 0.68, 0.20, base, 12)
	_cyl(flag_root, "FlagBase", Vector3(0.0, 0.34, 0.0), 0.38, 0.50, 0.32, base, 12)
	_cyl(flag_root, "FlagBaseCollar", Vector3(0.0, 0.54, 0.0), 0.20, 0.30, 0.12, pole, 8)
	_snow_drift(flag_root, "FlagBaseSnow", Vector3(0.0, 0.10, 0.0), 0.72, 0.22, 1.0, 0.9)
	_cyl(flag_root, "FlagPole", Vector3(0.0, 3.05, 0.0), 0.055, 0.085, 5.3, pole, 12)
	_cyl(flag_root, "FlagPoleBand", Vector3(0.0, 0.68, 0.0), 0.10, 0.10, 0.14, base, 12)
	_cyl(flag_root, "FlagPoleBand2", Vector3(0.0, 4.94, 0.0), 0.08, 0.08, 0.10, base, 8)
	_box(flag_root, "FlagCantileverTop", Vector3(0.06, 5.58, 0.0), Vector3(0.22, 0.09, 0.09), pole)
	_box(flag_root, "FlagCantileverLow", Vector3(0.06, 4.36, 0.0), Vector3(0.22, 0.09, 0.09), pole)
	_sphere(flag_root, "FlagFinial", Vector3(0.0, 5.76, 0.0), 0.13, gold)
	_cyl(flag_root, "FlagFinialTip", Vector3(0.0, 5.96, 0.0), 0.004, 0.06, 0.26, gold, 6)
	var flag_shader := ShaderMaterial.new()
	flag_shader.shader = preload("res://shaders/hoth_flag.gdshader")
	var banner := MeshInstance3D.new()
	banner.name = "FlagBanner"
	banner.mesh = HothGeometry.build_flag_mesh(2.25, 1.25, 14, 5)
	banner.material_override = flag_shader
	banner.position = Vector3(0.07, 5.58, 0.0)
	flag_root.add_child(banner)
	_flag_mesh = banner


func _build_lights() -> void:
	# Kaltes Torlicht und warmes Generatorlicht (ohne Schatten, günstig).
	var door_light := OmniLight3D.new()
	door_light.name = "DoorLight"
	door_light.position = Vector3(-0.5, 1.9, 0.0)
	door_light.light_color = Color(0.38, 0.78, 1.0)
	door_light.light_energy = 1.15
	door_light.omni_range = 7.5
	door_light.omni_attenuation = 1.4
	door_light.shadow_enabled = false
	add_child(door_light)
	var vent_light := OmniLight3D.new()
	vent_light.name = "VentLight"
	vent_light.position = Vector3(10.8, 1.4, -1.6)
	vent_light.light_color = Color(1.0, 0.58, 0.32)
	vent_light.light_energy = 0.85
	vent_light.omni_range = 5.5
	vent_light.omni_attenuation = 1.5
	vent_light.shadow_enabled = false
	add_child(vent_light)


func get_radar_pivot() -> Node3D:
	return _radar_pivot


func get_flag_mesh() -> MeshInstance3D:
	return _flag_mesh


func get_generator_node() -> Node3D:
	return get_node_or_null("ShieldGenerator") as Node3D
