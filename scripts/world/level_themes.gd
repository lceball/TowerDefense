class_name LevelThemes
extends Node3D
## Prozedurale Level-Dekoration für die sechs Hoth-Karten.
##
## Jedes Level besitzt ein eigenes Theme (outpost, canyon, lake, industrial, ridge,
## fortress). Die Geometrie wird pro Level einmalig aus Low-Poly-Bausteinen erzeugt und
## in wenigen Material-Surfaces zusammengefasst (keine Textur-/Material-Kopien).
## Große Strukturen stehen ausschließlich außerhalb des Spielfelds (|x| > 18 bzw.
## |z| > 12) oder auf den in HothLevels definierten Bau-Sperrflächen.

const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
const HALF_X := 18.0
const HALF_Z := 12.0

var _rock_st: SurfaceTool
var _metal_st: SurfaceTool
var _snow_st: SurfaceTool
var _ice_st: SurfaceTool
var _glow_st: SurfaceTool
var _dark_st: SurfaceTool
var _glow_color: Color = Color(0.5, 0.8, 1.0)
var _has: Dictionary = {}
var _puffs: Array[Dictionary] = []
var _rotors: Array[Dictionary] = []
var _anim_time: float = 0.0

const ROCK_DARK := Color(0.24, 0.32, 0.46)
const ROCK_MID := Color(0.34, 0.44, 0.60)
const ROCK_LIGHT := Color(0.46, 0.58, 0.74)
const ICE_COL := Color(0.55, 0.78, 0.96)
const ICE_DEEP := Color(0.34, 0.60, 0.86)
const SNOW_COL := Color(0.92, 0.96, 1.0)
const METAL_COL := Color(0.46, 0.54, 0.64)
const METAL_DARK := Color(0.22, 0.28, 0.36)
const METAL_RUST := Color(0.48, 0.34, 0.26)


func _process(delta: float) -> void:
	_anim_time += delta
	for entry in _puffs:
		var node: MeshInstance3D = entry["node"]
		var mat: StandardMaterial3D = entry["mat"]
		var life := fposmod(_anim_time * float(entry["speed"]) + float(entry["phase"]), 1.0)
		var origin: Vector3 = entry["origin"]
		var dir: Vector3 = entry["dir"]
		var wob := sin(life * 6.0 + float(entry["phase"]) * 11.0) * float(entry["wobble"])
		node.position = origin + dir * (float(entry["rise"]) * life) + Vector3(wob, 0.0, wob * 0.6)
		var sc := float(entry["size"]) * (0.55 + 1.9 * life)
		node.scale = Vector3(sc, sc * 0.86, sc)
		var col: Color = entry["color"]
		mat.albedo_color = Color(col.r, col.g, col.b, float(entry["alpha"]) * sin(life * PI))
	for rotor in _rotors:
		var pivot: Node3D = rotor["node"]
		pivot.rotation.y += float(rotor["speed"]) * delta


func build(level_def: Dictionary) -> void:
	_begin_tools()
	_puffs.clear()
	_rotors.clear()
	_anim_time = 0.0
	var theme: Dictionary = level_def.get("theme", {})
	var style := str(theme.get("style", "outpost"))
	_glow_color = theme.get("accent", Color(0.5, 0.8, 1.0))
	match style:
		"canyon":
			_build_canyon(level_def)
		"lake":
			_build_lake(level_def)
		"industrial":
			_build_industrial(level_def)
		"ridge":
			_build_ridge(level_def)
		"fortress":
			_build_fortress(level_def)
		_:
			_build_outpost(level_def)
	_finish_tools()
	_build_atmosphere(level_def)


func _begin_tools() -> void:
	_rock_st = HothGeometry.begin()
	_metal_st = HothGeometry.begin()
	_snow_st = HothGeometry.begin()
	_ice_st = HothGeometry.begin()
	_glow_st = HothGeometry.begin()
	_dark_st = HothGeometry.begin()
	_has = {"rock": false, "metal": false, "snow": false, "ice": false, "glow": false, "dark": false}


func _finish_tools() -> void:
	# Einheitliche Low-Poly-Werkstoffe: Facetten-Malstil ohne Plattenraster, Körnung
	# oder Bump. Fels, Metall, Holz, Schnee und Eis teilen sich Farbton- und
	# Kantenregeln; die Farben kommen aus den Vertexfarben der Geometrie.
	var rock_mat := SurfaceLibrary.create("rock", {
		"use_vertex_color": true, "vertex_color_srgb": false, "world_space": true,
		"snow_amount": 0.82, "frost": 0.34, "strata": 0.08, "panel_scale": 0.0, "detail_scale": 0.5,
		"bump_height": 0.0, "micro_amount": 0.02, "tint_variation": 0.08, "sparkle": 0.12,
		"facet_tint": 0.24, "facet_edge": 0.28, "facet_chip": 0.0,
	})
	var metal_mat := SurfaceLibrary.create("metal_lp", {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": true,
		"snow_amount": 0.58, "frost": 0.30, "metallic_base": 0.28, "roughness_base": 0.58,
		"ground_grime": 0.36, "grime_height": 0.55, "facet_chip": 0.12,
	})
	var dark_mat := SurfaceLibrary.create("metal_lp", {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": true,
		"snow_amount": 0.38, "frost": 0.24, "metallic_base": 0.34, "roughness_base": 0.54,
		"facet_chip": 0.08,
	})
	var snow_mat := SurfaceLibrary.create("snow_lp", {"base_color": Color(0.86, 0.92, 0.985), "self_light": 0.05})
	var ice_mat := SurfaceLibrary.create("ice_lp", {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": true,
		"snow_amount": 0.16, "frost": 0.32, "metallic_base": 0.06, "roughness_base": 0.24,
	})
	var glow_mat := StandardMaterial3D.new()
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.albedo_color = _glow_color
	glow_mat.emission_enabled = true
	glow_mat.emission = _glow_color
	glow_mat.emission_energy_multiplier = 2.4
	_add_surface("rock", "ThemeRock", _rock_st, rock_mat, true)
	_add_surface("metal", "ThemeMetal", _metal_st, metal_mat, true)
	_add_surface("dark", "ThemeDark", _dark_st, dark_mat, true)
	_add_surface("snow", "ThemeSnow", _snow_st, snow_mat, true)
	_add_surface("ice", "ThemeIce", _ice_st, ice_mat, true)
	_add_surface("glow", "ThemeGlow", _glow_st, glow_mat, false)
	if has_meta("lake_surface"):
		_add_lake_sheet()


func _add_surface(key: String, node_name: String, st: SurfaceTool, material: Material, shadow: bool) -> void:
	if not bool(_has.get(key, false)):
		return
	var mesh: ArrayMesh = st.commit()
	if mesh == null or mesh.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# --- Gemeinsame Bausteine ----------------------------------------------------------------

func _rock(center: Vector3, size: Vector3, color: Color = ROCK_MID, yaw: float = 0.0, tilt: float = 0.0) -> void:
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt)
	# Unregelmäßiger Felsblock (12 Dreiecke, facettiert) statt Quader.
	HothGeometry.add_rock_chunk_basis(_rock_st, center, size, color, basis, center.x * 0.37 + center.z * 0.61 + yaw * 3.1 + size.y * 0.7, 0.26, 0.28)
	_has["rock"] = true


func _rock_peak(base: Vector3, radius: float, height: float, color: Color = ICE_COL, lean: Vector2 = Vector2.ZERO) -> void:
	HothGeometry.add_crag(_rock_st, base, radius, height, color, 6, base.x * 0.53 + base.z * 0.71 + radius * 5.0, lean)
	_has["rock"] = true


func _ice_peak(base: Vector3, radius: float, height: float, lean: float = 0.0) -> void:
	HothGeometry.add_crag(_ice_st, base, radius, height, ICE_COL, 5, base.x * 0.43 + base.z * 0.97 + radius * 7.0, Vector2(lean, lean * 0.4), 0.55)
	_has["ice"] = true


func _snow_cap(center: Vector3, size: Vector3, yaw: float = 0.0) -> void:
	HothGeometry.add_chamfer_box_basis(_snow_st, center, size, SNOW_COL, Basis(Vector3.UP, yaw), minf(0.06, minf(size.x, size.z) * 0.12))
	_has["snow"] = true


func _snow_box(center: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> void:
	HothGeometry.add_chamfer_box_basis(_snow_st, center, size, SNOW_COL, basis, minf(0.05, minf(size.x, size.z) * 0.10))
	_has["snow"] = true


func _snow_sphere(center: Vector3, radius: float, segments: int = 8, rings: int = 4, squash: Vector3 = Vector3.ONE) -> void:
	HothGeometry.add_sphere(_snow_st, center, radius, SNOW_COL, segments, rings, Basis.IDENTITY, squash)
	_has["snow"] = true


func _snow_drift(center: Vector3, radius: float, flat: float = 0.22) -> void:
	# Facettierte Schneewehe aus einem unregelmäßigen, flach gedrückten Low-Poly-Körper
	# statt einer plattgedrückten Kugel (keine Scheiben- oder Tischform).
	var h := radius * flat * 2.3
	var basis := Basis(Vector3.UP, center.x * 0.41 + center.z * 0.67 + radius * 1.7)
	HothGeometry.add_rock_chunk_basis(_snow_st, center + Vector3(0.0, h * 0.32, 0.0), Vector3(radius * 1.95, h, radius * 1.45), SNOW_COL, basis, center.x * 0.23 + center.z * 0.57 + radius * 3.1, 0.22, 0.30)
	_has["snow"] = true


func _box(center: Vector3, size: Vector3, color: Color = METAL_COL, yaw: float = 0.0) -> void:
	HothGeometry.add_chamfer_box_basis(_metal_st, center, size, color, Basis(Vector3.UP, yaw))
	_has["metal"] = true


func _dark_box(center: Vector3, size: Vector3, color: Color = METAL_DARK, yaw: float = 0.0) -> void:
	HothGeometry.add_chamfer_box_basis(_dark_st, center, size, color, Basis(Vector3.UP, yaw))
	_has["dark"] = true


func _dark_box_basis(center: Vector3, size: Vector3, color: Color, basis: Basis) -> void:
	HothGeometry.add_chamfer_box_basis(_dark_st, center, size, color, basis)
	_has["dark"] = true


func _box_basis(center: Vector3, size: Vector3, color: Color, basis: Basis) -> void:
	HothGeometry.add_chamfer_box_basis(_metal_st, center, size, color, basis)
	_has["metal"] = true


func _sphere(center: Vector3, radius: float, color: Color = METAL_COL, segments: int = 12, rings: int = 7, basis: Basis = Basis.IDENTITY, squash: Vector3 = Vector3.ONE) -> void:
	HothGeometry.add_sphere(_metal_st, center, radius, color, segments, rings, basis, squash)
	_has["metal"] = true


func _cyl(center: Vector3, r_top: float, r_bot: float, height: float, color: Color = METAL_COL, sides: int = 8, basis: Basis = Basis.IDENTITY, dark: bool = false) -> void:
	HothGeometry.add_cyl(_metal_st if not dark else _dark_st, center, r_top, r_bot, height, sides, color, basis)
	_has["dark" if dark else "metal"] = true


func _pipe(a: Vector3, b: Vector3, radius: float, color: Color = METAL_COL) -> void:
	var mid := (a + b) * 0.5
	var span := b - a
	var length := span.length()
	if length < 0.01:
		return
	var dir := span / length
	var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
	# Basis mit Y-Achse entlang dir:
	var x_axis := up.cross(dir).normalized()
	var z_axis := x_axis.cross(dir).normalized()
	var cyl_basis := Basis(x_axis, dir, z_axis)
	HothGeometry.add_cyl(_metal_st, mid, radius, radius, length, 7, color, cyl_basis)
	_has["metal"] = true


func _glow(center: Vector3, size: Vector3 = Vector3(0.16, 0.16, 0.16)) -> void:
	HothGeometry.add_box(_glow_st, center, size, Color.WHITE)
	_has["glow"] = true


func _blocked_rects(level_def: Dictionary) -> Array:
	var out: Array = []
	for raw in level_def.get("build_blocked", []):
		if raw is Rect2:
			out.append(raw)
	return out


func _frame_peaks(seed_value: int, count: int, color: Color, _snow_peaks: bool = true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + 5
	var placed := 0
	var attempts := 0
	while placed < count and attempts < count * 8:
		attempts += 1
		var side := placed % 4
		var x := 0.0
		var z := 0.0
		match side:
			0:
				x = rng.randf_range(-23.0, 25.0)
				z = rng.randf_range(-16.5, -13.4)
			1:
				x = rng.randf_range(-23.0, 25.0)
				z = rng.randf_range(13.4, 16.5)
			2:
				x = rng.randf_range(-22.5, -19.4)
				z = rng.randf_range(-12.5, 12.5)
			_:
				x = rng.randf_range(24.5, 29.0)
				z = rng.randf_range(-13.5, 13.5)
		# Schonbezirk um Echo Base und die südliche Kameralinie freihalten: Felsen
		# rahmen die Basis, verdecken sie aber nicht.
		var blocks_view := x > 11.5 and x < 27.0 and z > -10.0 and z < 11.0
		var blocks_camera := z > 0.0 and x > -9.0 and x < 11.0
		if blocks_view or blocks_camera:
			continue
		# Südliche (kameranahe) Felsen bleiben niedrig, nördliche Zacken dürfen hoch sein.
		var is_south := z > 3.0
		var h := rng.randf_range(1.7, 3.2) if is_south else rng.randf_range(3.2, 7.4)
		var r := rng.randf_range(0.9, 1.5) if is_south else rng.randf_range(1.0, 2.1)
		var yaw := rng.randf_range(-0.6, 0.6)
		var rock_col := ROCK_DARK.lerp(ROCK_MID, rng.randf_range(0.0, 0.55))
		# Mehrteilige Felssilhouette: breiter Sockel, hohe Hauptzacke und kleinere
		# Nebenzacke – keine Quaderblöcke und keine frei schwebenden Schneescheiben.
		# Schnee entsteht über die Facettenfarbe des Fels-Shaders (snow_peaks bleibt
		# als Aufrufparameter erhalten).
		_rock(Vector3(x, h * 0.28, z), Vector3(r * 2.5, h * 0.70, r * 2.2), rock_col.darkened(0.06), yaw, rng.randf_range(-0.08, 0.08))
		_rock_peak(Vector3(x, h * 0.42, z), r * 0.98, h * 0.76, rock_col.lerp(color, 0.42), Vector2(rng.randf_range(-0.07, 0.07), rng.randf_range(-0.05, 0.05)))
		var sx := x + rng.randf_range(-1.0, 1.0) * r
		var sz := z + rng.randf_range(-0.6, 0.6) * r
		_rock_peak(Vector3(sx, 0.0, sz), r * 0.60, h * 0.56, rock_col.lerp(ROCK_LIGHT, 0.30), Vector2(rng.randf_range(-0.10, 0.10), rng.randf_range(-0.06, 0.06)))
		placed += 1


# --- Level 1: Echo Base Perimeter – schlichtes Außenposten-Vorfeld ------------------------

func _build_outpost(level_def: Dictionary) -> void:
	var rects := _blocked_rects(level_def)
	# Zwei kleine technische Außenanlagen exakt auf den Bau-Sperrflächen.
	if rects.size() > 0:
		_outpost_relay(rects[0], 0.4)
	if rects.size() > 1:
		_outpost_generator(rects[1])
	# Dezente Schneewehen und Felsgruppen außerhalb des Spielfelds.
	_frame_peaks(7, 16, ROCK_MID, true)
	_ice_peak(Vector3(-21.5, 0.0, -13.0), 1.8, 5.6, -0.08)
	_ice_peak(Vector3(23.0, 0.0, 10.5), 2.0, 6.2, 0.07)
	_ice_peak(Vector3(22.0, 0.0, -10.0), 1.4, 4.4, 0.04)
	_snow_drift(Vector3(-20.2, 0.1, 2.0), 1.8, 0.35)
	_snow_drift(Vector3(20.0, 0.1, -3.0), 2.0, 0.3)
	# Zusaetzliches Leben am Echo-Base-Vorfeld: Funkmaste, Frachtkapseln, Schneewehen.
	_comm_mast(Vector3(21.8, 0.0, 6.2), 6.4, 0.30)
	_comm_mast(Vector3(-21.4, 0.0, -6.6), 5.2, -0.36)
	for i in 3:
		_cargo_pod(Vector3(-21.6 + float(i) * 1.25, 0.56, 8.4 - float(i) * 1.15), 0.30 * float(i), i)
	for i in 5:
		_snow_drift(Vector3(-19.5 + float(i) * 9.6, 0.12, 12.6 - 0.4 * float(i % 2)), 1.5, 0.30)


func _outpost_relay(rect: Rect2, yaw: float) -> void:
	var c := rect.get_center()
	var w := rect.size.x - 0.6
	var d := rect.size.y - 0.6
	# Flache Relaisstation mit Schneedach, Antennenmast und Solarpaneel.
	_box(Vector3(c.x, 0.42, c.y), Vector3(w, 0.84, d), METAL_COL, 0.0)
	_snow_cap(Vector3(c.x, 0.92, c.y), Vector3(w + 0.25, 0.22, d + 0.25), 0.0)
	_dark_box(Vector3(c.x - w * 0.2, 0.5, c.y + d * 0.5 + 0.05), Vector3(0.42, 0.7, 0.08), METAL_DARK)
	_glow(Vector3(c.x - w * 0.2, 0.72, c.y + d * 0.5 + 0.1), Vector3(0.3, 0.12, 0.04))
	_cyl(Vector3(c.x + w * 0.28, 2.2, c.y), 0.06, 0.09, 3.2, METAL_COL)
	_cyl(Vector3(c.x + w * 0.28, 3.4, c.y), 0.5, 0.12, 0.28, METAL_COL, 10, Basis(Vector3.RIGHT, 0.55))
	_glow(Vector3(c.x + w * 0.28, 3.86, c.y), Vector3(0.14, 0.14, 0.14))
	# Schneewehe an der Rückseite.
	_snow_drift(Vector3(c.x, 0.12, c.y - d * 0.35), 0.9, 0.28)


func _outpost_generator(rect: Rect2) -> void:
	var c := rect.get_center()
	var w := rect.size.x - 0.8
	var d := rect.size.y - 0.8
	_box(Vector3(c.x, 0.35, c.y), Vector3(w, 0.7, d), METAL_COL)
	_snow_cap(Vector3(c.x, 0.78, c.y), Vector3(w + 0.2, 0.18, d + 0.2))
	for i in 3:
		_cyl(Vector3(c.x - w * 0.3 + float(i) * w * 0.3, 1.05, c.y), 0.16, 0.2, 1.5, METAL_DARK, 8)
		_glow(Vector3(c.x - w * 0.3 + float(i) * w * 0.3, 1.86, c.y), Vector3(0.1, 0.08, 0.1))
	_cyl(Vector3(c.x + w * 0.5 + 0.35, 0.55, c.y + 0.3), 0.22, 0.22, 1.1, METAL_RUST, 8)
	_dark_box(Vector3(c.x - w * 0.5 - 0.3, 0.3, c.y - 0.2), Vector3(0.6, 0.6, 0.8), Color(0.36, 0.42, 0.5), 0.15)
	_snow_drift(Vector3(c.x + 0.2, 0.1, c.y - d * 0.5), 0.85, 0.25)


# --- Level 2: Whiteout Canyon – enge Schluchten und hohe Eiswände ------------------------

func _build_canyon(level_def: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1902
	# Durchgehende Canyonwand im Norden; im Süden nur niedrige Felsriegel außerhalb
	# der Kameralinie, damit der Standardblick über das Spielfeld frei bleibt.
	for side in [-1.0, 1.0]:
		var is_south: bool = side > 0.0
		var z_wall: float = float(side) * (20.0 if is_south else 14.6)
		var x := -24.0
		while x < 26.0:
			# Breite, tief in den Boden eingelassene Felsmassen mit aufgesetzten
			# Zacken statt hochkantiger Quader oder schmaler Türme.
			var w := rng.randf_range(3.2, 5.0)
			var h := rng.randf_range(1.4, 2.5) if is_south else rng.randf_range(2.8, 4.6)
			var depth := rng.randf_range(3.0, 4.0) if is_south else rng.randf_range(4.8, 6.2)
			var c := Vector3(x + w * 0.5, h * 0.36, z_wall + rng.randf_range(-0.35, 0.35))
			_rock(c, Vector3(w * 1.06, h, depth), ROCK_DARK.lerp(ROCK_MID, rng.randf_range(0.0, 0.6)), rng.randf_range(-0.18, 0.18))
			if not is_south:
				_rock_peak(Vector3(c.x + rng.randf_range(-0.8, 0.8), h * 0.60, z_wall - 0.35), rng.randf_range(0.9, 1.5), rng.randf_range(2.6, 4.4), ROCK_MID.lerp(ROCK_LIGHT, rng.randf_range(0.1, 0.5)), Vector2(rng.randf_range(-0.08, 0.08), 0.0))
			if rng.randf() < 0.55:
				_ice_peak(Vector3(x + w * 0.5 + rng.randf_range(-1.2, 1.2), h * 0.45, z_wall - float(side) * 0.9), rng.randf_range(0.5, 0.95), rng.randf_range(2.2, 4.0), rng.randf_range(-0.12, 0.12))
			x += w * 0.86
		# Canyonwände an den Schmalseiten (West/Ost) mit Lücke für die Startpunkte.
		for sz in [-8.0, 0.0, 8.5]:
			_rock_peak(Vector3(-22.0, 0.0, float(side) * 3.0 + sz * 0.5), 2.2, 6.4, ROCK_MID, Vector2(0.06, 0.0))
	# Felsplateaus auf den Bau-Sperrflächen (unpassierbare Klippen).
	var rects := _blocked_rects(level_def)
	for i in rects.size():
		var rect: Rect2 = rects[i]
		var c := rect.get_center()
		var w := rect.size.x - 0.4
		var d := rect.size.y - 0.4
		# Schroffe Felsspitzen-Gruppe als unpassierbare Klippe (keine flächige
		# Schneetischplatte): jede Fläche ist eine schräge Crag-Facette.
		var h := 1.9 if i < 2 else 1.45
		var base_col := ROCK_DARK.lerp(ROCK_MID, float(i % 3) * 0.30)
		_rock_peak(Vector3(c.x - w * 0.20, 0.0, c.y + d * 0.08), w * 0.50, h + 0.75, base_col, Vector2(rng.randf_range(-0.07, 0.07), rng.randf_range(-0.04, 0.04)))
		_rock_peak(Vector3(c.x + w * 0.24, 0.0, c.y - d * 0.10), w * 0.40, h + 0.15, base_col.lerp(ROCK_LIGHT, 0.35), Vector2(rng.randf_range(-0.08, 0.08), rng.randf_range(-0.04, 0.04)))
		_rock_peak(Vector3(c.x + w * 0.04, 0.0, c.y + d * 0.28), w * 0.30, h * 0.72, base_col.lerp(ROCK_MID, 0.3), Vector2(rng.randf_range(-0.08, 0.08), 0.0))
		_ice_peak(Vector3(c.x - w * 0.30, 0.2, c.y - d * 0.22), 0.42, 1.9, rng.randf_range(-0.2, 0.2))
	# Verlassener Außenposten auf der nördlichen Sperrfläche (Radiohütte).
	if rects.size() > 2:
		var hut: Rect2 = rects[2]
		var hc := hut.get_center()
		_box(Vector3(hc.x - 0.4, 0.55, hc.y + 0.4), Vector3(1.8, 1.1, 1.4), Color(0.40, 0.48, 0.56), 0.2)
		_snow_cap(Vector3(hc.x - 0.4, 1.2, hc.y + 0.4), Vector3(2.05, 0.22, 1.65), 0.2)
		_cyl(Vector3(hc.x + 0.9, 1.9, hc.y - 0.2), 0.05, 0.07, 2.0, METAL_DARK)
		_glow(Vector3(hc.x + 0.9, 2.92, hc.y - 0.2), Vector3(0.12, 0.12, 0.12))
	# Schmale vereiste Übergänge / Schneebrücken-Markierungen an den Rändern.
	_snow_drift(Vector3(-20.2, 0.1, -5.0), 1.6, 0.32)
	_snow_drift(Vector3(20.4, 0.1, 6.0), 1.8, 0.3)
	# Felsbruecken, Eiswasserfaelle und Findlinge in der Schlucht.
	for ax_v in [-11.0, 1.0, 12.0]:
		_canyon_arch(Vector3(float(ax_v), 0.0, -15.4), 2.2, 7.8)
	for fx_v in [-13.5, -5.5, 7.5, 16.0]:
		_ice_fall(Vector3(float(fx_v), 2.2, -13.9), 4.6, 0.90)
	for bz_v in [-11.5, 11.0]:
		var bz := float(bz_v)
		for i in 5:
			var rx := -19.0 + float(i) * 9.2 + bz * 0.2
			_rock_peak(Vector3(rx, 0.0, bz + float(i % 2) * 1.2), 0.85, 1.6 + float(i % 3) * 0.5, ROCK_MID.lerp(ROCK_DARK, 0.4), Vector2(0.05, 0.0))
			_snow_drift(Vector3(rx, 0.06, bz + float(i % 2) * 1.2 + 0.5), 0.95, 0.30)


# --- Level 3: Frozen Lake Crossing – weiter See, Risse, Inseln, Stationen ---------------

func _build_lake(level_def: Dictionary) -> void:
	set_meta("lake_surface", true)
	_lake_rect = Rect2(-16.6, -11.2, 30.8, 22.4)
	# Gebirgskulisse im Hintergrund (außerhalb des Spielfelds).
	for i in 14:
		var side := i % 2
		var x := -24.0 + float(i) * 3.8
		var is_south := side == 1
		# Südkulisse niedrig halten und die Kameralinie freilassen; dort stehen
		# sonst große Zacken zwischen Kamera und Spielfeld.
		if is_south and x > -10.5 and x < 12.5:
			continue
		var z := -17.5 - float((i * 7) % 4) * 1.2 if side == 0 else 18.2 + float((i * 5) % 3) * 1.1
		var h := (1.5 + float((i * 13) % 3) * 0.35) if is_south else (4.5 + float((i * 13) % 5) * 1.3)
		_rock_peak(Vector3(x, 0.0, z), 2.3, h, ROCK_MID.lerp(ICE_COL, 0.45), Vector2(float((i % 3) - 1) * 0.05, 0.0))
	_ice_peak(Vector3(22.5, 0.0, -11.5), 2.4, 7.5, 0.06)
	_ice_peak(Vector3(-21.2, 0.0, 9.8), 2.0, 6.2, -0.05)
	_ice_peak(Vector3(23.0, 0.0, 9.0), 1.7, 5.0, 0.04)
	# Eisrisse (dekorativ, flach auf der Eisfläche, außerhalb der Wege nicht nötig).
	_add_ice_cracks()
	# Kleine Eisinseln auf den Bau-Sperrflächen + zwei verlassene Messstationen.
	var rects := _blocked_rects(level_def)
	for i in rects.size():
		var rect: Rect2 = rects[i]
		var c := rect.get_center()
		if i == 0 or i == 4 or i == 5:
			# Verlassene technische Station.
			_lake_station(c, float(i) * 0.7)
		else:
			# Kleine Eisinsel mit Felssockel und Schneehaube.
			var r := minf(rect.size.x, rect.size.y) * 0.34
			_rock_peak(Vector3(c.x, 0.0, c.y), r, 1.15, ROCK_MID.lerp(ICE_COL, 0.5), Vector2(0.04, -0.03))
			_ice_peak(Vector3(c.x + r * 0.35, 0.2, c.y - r * 0.2), r * 0.55, 1.9, 0.07)
			_ice_peak(Vector3(c.x - r * 0.4, 0.2, c.y + r * 0.25), r * 0.45, 1.4, -0.05)
			_snow_sphere(Vector3(c.x, 0.15, c.y), r * 1.15, 10, 4, Vector3(1.15, 0.18, 0.9))
	# Schneebedeckte Uferstreifen an den Rändern.
	for side in [-1.0, 1.0]:
		_snow_drift(Vector3(-15.5, 0.05, float(side) * 11.6), 3.2, 0.16)
		_snow_drift(Vector3(14.0, 0.05, float(side) * 11.6), 3.2, 0.16)
	# Eisschollen, Messbojen, Windrad und Funkmast beleben die Seeflaeche.
	for i in 7:
		var fx := -14.5 + float(i) * 4.6 + float((i * 3) % 2) * 0.8
		var fz := -10.6 if i % 2 == 0 else 10.4
		_ice_floe(Vector3(fx, 0.03, fz), 1.0 + 0.25 * float(i % 3))
	for i in 3:
		_buoy(Vector3(-12.0 + float(i) * 11.0, 0.0, 8.6 if i % 2 == 0 else -8.4), 0.22 * float(i))
	_build_wind_turbine(Vector3(-22.8, 7.6, -18.0), 2.4, 2.0)
	_comm_mast(Vector3(22.6, 0.0, 11.4), 5.0, 0.45)


var _lake_rect: Rect2 = Rect2(-16.6, -11.2, 30.8, 22.4)


## Facettierte Eisdecke des Sees: konzentrische Dreiecksringe mit leicht
## versetzten Höhen und Farbtönen. Jedes Dreieck hat eine flache Normale und
## fängt das Licht anders ein – eine Polygonal-Eisfläche statt einer glatten Scheibe.
func _build_lake_facet_mesh(segments: int, rings: int) -> ArrayMesh:
	var st := HothGeometry.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7731
	var ice_a := Color(0.40, 0.64, 0.90)
	var ice_b := Color(0.66, 0.84, 0.98)
	var ring_pts: Array = []
	for k in rings:
		var frac := float(k + 1) / float(rings)
		var pts_k: Array[Vector3] = []
		var twist := float(k) * PI / float(segments)
		for s in segments:
			var a := TAU * float(s) / float(segments) + twist
			var rr := frac * (1.0 + (1.0 - frac) * 0.04)
			var yy := 0.012 + 0.020 * (1.0 - frac) + rng.randf_range(-0.004, 0.004)
			pts_k.append(Vector3(cos(a) * rr, yy, sin(a) * rr))
		ring_pts.append(pts_k)
	var col_tone := func() -> Color:
		return ice_a.lerp(ice_b, rng.randf_range(0.15, 0.95))
	var center := Vector3(0.0, 0.030, 0.0)
	var inner: Array = ring_pts[0]
	for s in segments:
		var s2 := (s + 1) % segments
		HothGeometry.add_tri(st, center, inner[s], inner[s2], col_tone.call(), Vector3.UP)
	for k in rings - 1:
		var lower: Array = ring_pts[k]
		var upper: Array = ring_pts[k + 1]
		for s in segments:
			var s2 := (s + 1) % segments
			var a0: Vector3 = lower[s]
			var a1: Vector3 = lower[s2]
			var b0: Vector3 = upper[s]
			var b1: Vector3 = upper[s2]
			HothGeometry.add_tri(st, a0, b0, b1, col_tone.call(), Vector3.UP)
			HothGeometry.add_tri(st, a0, b1, a1, col_tone.call(), Vector3.UP)
	return HothGeometry.commit(st)


func _add_lake_sheet() -> void:
	var lake_mat := SurfaceLibrary.create("ice_lp", {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": false,
		"roughness_base": 0.18, "metallic_base": 0.08, "snow_amount": 0.06, "frost": 0.18,
		"facet_tint": 0.20, "facet_edge": 0.28, "sparkle": 0.22, "facet_chip": 0.0,
	})
	var mi := MeshInstance3D.new()
	mi.name = "FrozenLakeSheet"
	mi.mesh = _build_lake_facet_mesh(28, 3)
	mi.material_override = lake_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(_lake_rect.get_center().x, 0.018, _lake_rect.get_center().y)
	mi.scale = Vector3(_lake_rect.size.x * 0.5, 1.0, _lake_rect.size.y * 0.5)
	add_child(mi)
	# Helle, facettierte Eiskante um die Fläche.
	var rim := MeshInstance3D.new()
	rim.name = "FrozenLakeRim"
	var rim_mat := SurfaceLibrary.colored("ice_lp", Color(0.80, 0.90, 0.98), {
		"use_vertex_color": false, "vertex_color_srgb": true, "roughness_base": 0.36,
		"metallic_base": 0.04, "snow_amount": 0.25, "frost": 0.20, "facet_tint": 0.16, "facet_edge": 0.24,
	})
	rim.mesh = HothGeometry.build_range_ring_mesh(48)
	rim.material_override = rim_mat
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rim.position = Vector3(_lake_rect.get_center().x, 0.03, _lake_rect.get_center().y)
	rim.scale = Vector3(_lake_rect.size.x * 0.505, 1.0, _lake_rect.size.y * 0.505)
	add_child(rim)


func _add_ice_cracks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3103
	var st := HothGeometry.begin()
	# Risse als dunkle, dünne Linien auf der Eisfläche (y knapp über dem Eis).
	var crack_mat := StandardMaterial3D.new()
	crack_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	crack_mat.albedo_color = Color(0.26, 0.46, 0.68)
	for i in 16:
		var x := rng.randf_range(-15.0, 13.0)
		var z := rng.randf_range(-10.2, 10.2)
		var ang := rng.randf_range(0.0, TAU)
		var segments := rng.randi_range(2, 4)
		for s in segments:
			var length := rng.randf_range(1.0, 2.6)
			var dir := Vector2(cos(ang), sin(ang))
			var a := Vector3(x, 0.034, z)
			var b := Vector3(x + dir.x * length, 0.034, z + dir.y * length)
			var mid := (a + b) * 0.5
			var perp := Vector3(-dir.y, 0.0, dir.x)
			var basis := Basis(Vector3.UP, -ang)
			HothGeometry.add_box_basis(st, mid, Vector3(length, 0.008, 0.055), Color(0.24, 0.45, 0.68), basis)
			if s == 0 and (i % 3) == 0:
				HothGeometry.add_box_basis(st, mid + perp * 0.45, Vector3(length * 0.45, 0.008, 0.045), Color(0.30, 0.52, 0.74), Basis(Vector3.UP, -ang + 0.55))
			x = b.x
			z = b.z
			ang += rng.randf_range(-0.5, 0.5)
	var mi := MeshInstance3D.new()
	mi.name = "IceCracks"
	mi.mesh = st.commit()
	mi.material_override = crack_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _lake_station(c: Vector2, yaw: float) -> void:
	_box(Vector3(c.x, 0.5, c.y), Vector3(1.9, 1.0, 1.4), Color(0.42, 0.50, 0.60), yaw)
	_snow_cap(Vector3(c.x, 1.1, c.y), Vector3(2.1, 0.22, 1.6), yaw)
	# Schräges Solarpaneel.
	_dark_box_basis(Vector3(c.x + 0.35, 1.48, c.y), Vector3(1.5, 0.07, 0.9), Color(0.16, 0.26, 0.44), Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -0.42))
	_cyl(Vector3(c.x - 0.8, 1.35, c.y - 0.35), 0.05, 0.07, 1.8, METAL_DARK)
	_glow(Vector3(c.x - 0.8, 2.3, c.y - 0.35), Vector3(0.13, 0.13, 0.13))
	# Messboje daneben.
	_cyl(Vector3(c.x + 0.9, 0.5, c.y + 0.45), 0.16, 0.22, 0.9, Color(0.85, 0.45, 0.3), 8)


# --- Level 4: Abandoned Iceworks – Industrieanlage ---------------------------------------

func _build_industrial(level_def: Dictionary) -> void:
	var rects := _blocked_rects(level_def)
	# Jede Sperrfläche trägt ein Industriegebäude (Halle, Tank, Förderanlage, Container).
	for i in rects.size():
		var rect: Rect2 = rects[i]
		var c := rect.get_center()
		var w := rect.size.x - 0.35
		var d := rect.size.y - 0.35
		match i % 4:
			0:
				_industrial_hall(c, w, d, 1.9 + float(i % 3) * 0.35)
			1:
				_industrial_tank(c, w, d)
			2:
				_industrial_container_stack(c, w, d)
			_:
				_industrial_hall(c, w, d, 1.5)
	# Förderbrücke / Rohrleitung entlang des Nordrands (außerhalb des Spielfelds).
	for x in [-14.0, -7.0, 0.0, 7.0, 14.0]:
		_box(Vector3(x, 1.6, -14.2), Vector3(0.5, 3.2, 0.5), METAL_DARK)
		_snow_cap(Vector3(x, 3.24, -14.2), Vector3(0.72, 0.14, 0.72))
	_pipe(Vector3(-18.0, 3.1, -14.2), Vector3(18.0, 3.1, -14.2), 0.34, METAL_RUST)
	_pipe(Vector3(-18.0, 2.5, -14.2), Vector3(18.0, 2.5, -14.2), 0.18, METAL_COL)
	# Zwei hohe Schornsteine und Kühltürme im Hintergrund.
	for sx in [-21.0, 21.8]:
		_cyl(Vector3(sx, 4.2, -15.6), 0.55, 0.8, 8.4, Color(0.40, 0.46, 0.54), 10)
		_cyl(Vector3(sx, 8.5, -15.6), 0.62, 0.62, 0.3, METAL_DARK, 10)
		_glow(Vector3(sx, 8.74, -15.6), Vector3(0.42, 0.1, 0.42))
	for sx in [-21.5, 21.5]:
		_cyl(Vector3(sx, 1.5, 18.8), 2.2, 2.6, 3.0, Color(0.44, 0.50, 0.58), 12)
		_cyl(Vector3(sx, 3.05, 18.8), 2.05, 2.2, 0.2, METAL_DARK, 12)
	# Container am Ostrand (hinter der Basis, außerhalb des Spielfelds).
	for i in 5:
		var cz := -10.0 + float(i) * 4.6
		_box(Vector3(20.3, 0.95, cz), Vector3(2.2, 1.9, 1.9), Color(0.72, 0.38, 0.24) if i % 2 == 0 else Color(0.28, 0.46, 0.62), 0.08 * float(i % 3 - 1))
		_snow_cap(Vector3(20.3, 1.98, cz), Vector3(2.36, 0.16, 2.04), 0.08 * float(i % 3 - 1))
	# Westliche Rohrbrücke über dem Werksgelände (nur Deko an der Außenkante).
	_pipe(Vector3(-20.8, 2.4, -10.0), Vector3(-20.8, 2.4, 10.0), 0.36, METAL_COL)
	for z in [-8.0, 0.0, 8.0]:
		_cyl(Vector3(-20.8, 1.1, z), 0.12, 0.16, 2.2, METAL_DARK, 6)
	# Laufkrane, Tanklager, Erzfoerderband und Wartungsbuehnen.
	_gantry_crane(Vector3(23.0, 0.0, 1.5), 7.6, 0.6)
	_gantry_crane(Vector3(-22.8, 0.0, -3.0), 6.4, PI - 0.5)
	_tank_cluster(Vector3(21.8, 0.0, 7.6))
	_tank_cluster(Vector3(-22.2, 0.0, 5.6))
	_ore_conveyor(Vector3(-15.0, 2.9, -14.2), Vector3(15.0, 2.9, -14.2))
	for i in 4:
		_industrial_crate_stack(Vector3(21.2, 0.0, -12.0 + float(i) * 2.2), float(i) * 0.35)
	for i in 3:
		var cx := -8.0 + float(i) * 9.5
		var cc := Color(0.66, 0.36, 0.24) if i % 2 == 0 else Color(0.28, 0.46, 0.62)
		_box(Vector3(cx, 0.95, 14.6), Vector3(2.4, 1.9, 1.7), cc, 0.12 * float(i - 1))
		_snow_cap(Vector3(cx, 1.98, 14.6), Vector3(2.56, 0.16, 1.84), 0.12 * float(i - 1))


func _industrial_hall(c: Vector2, w: float, d: float, h: float) -> void:
	_box(Vector3(c.x, h * 0.5, c.y), Vector3(w, h, d), Color(0.44, 0.50, 0.58))
	_dark_box(Vector3(c.x, h + 0.08, c.y), Vector3(w + 0.15, 0.16, d + 0.15), METAL_DARK)
	# Sheddach mit Schnee.
	_snow_box(Vector3(c.x, h + 0.32, c.y), Vector3(w * 0.86, 0.2, d * 0.86), Basis.IDENTITY)
	for sx in [-0.32, 0.32]:
		_dark_box(Vector3(c.x + sx * w, h * 0.58, c.y + d * 0.5 + 0.04), Vector3(0.5, 0.9, 0.06), Color(0.2, 0.27, 0.36))
		_glow(Vector3(c.x + sx * w, h * 0.86, c.y + d * 0.5 + 0.1), Vector3(0.36, 0.07, 0.04))
	for i in 3:
		_cyl(Vector3(c.x - w * 0.3 + float(i) * w * 0.3, h + 0.75, c.y - d * 0.15), 0.12, 0.15, 0.9, METAL_RUST, 7)
		_cyl(Vector3(c.x - w * 0.3 + float(i) * w * 0.3, h + 1.22, c.y - d * 0.15), 0.2, 0.14, 0.2, METAL_DARK, 7)
	_snow_drift(Vector3(c.x, 0.08, c.y + d * 0.5 + 0.35), 0.85, 0.2)


func _industrial_tank(c: Vector2, w: float, d: float) -> void:
	var r := minf(w, d) * 0.44
	_cyl(Vector3(c.x, 1.15, c.y), r, r * 1.06, 2.3, Color(0.56, 0.60, 0.66), 12)
	_cyl(Vector3(c.x, 2.35, c.y), r * 0.96, r, 0.18, METAL_DARK, 12)
	_snow_cap(Vector3(c.x, 2.5, c.y), Vector3(r * 1.5, 0.18, r * 1.5))
	_glow(Vector3(c.x + r, 2.1, c.y), Vector3(0.1, 0.16, 0.1))
	_pipe(Vector3(c.x, 2.0, c.y + r * 0.8), Vector3(c.x + w * 0.35, 0.5, c.y + d * 0.35), 0.12, METAL_RUST)


func _industrial_container_stack(c: Vector2, w: float, d: float) -> void:
	_box(Vector3(c.x - w * 0.22, 0.7, c.y), Vector3(w * 0.42, 1.4, d * 0.82), Color(0.66, 0.36, 0.24), 0.05)
	_box(Vector3(c.x + w * 0.24, 0.65, c.y + 0.1), Vector3(w * 0.42, 1.3, d * 0.7), Color(0.28, 0.46, 0.62), -0.06)
	_snow_cap(Vector3(c.x - w * 0.22, 1.48, c.y), Vector3(w * 0.44, 0.14, d * 0.84), 0.05)
	_snow_cap(Vector3(c.x + w * 0.24, 1.38, c.y + 0.1), Vector3(w * 0.44, 0.14, d * 0.72), -0.06)
	_box(Vector3(c.x + w * 0.04, 1.85, c.y - 0.1), Vector3(w * 0.4, 1.1, d * 0.56), Color(0.50, 0.40, 0.26), 0.12)
	_snow_cap(Vector3(c.x + w * 0.04, 2.46, c.y - 0.1), Vector3(w * 0.42, 0.14, d * 0.58), 0.12)


# --- Level 5: Shattered Ridge – zerklüftete Gipfel und Pässe -----------------------------

func _build_ridge(level_def: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5905
	# Mächtige Gebirgszüge im Norden; im Süden nur niedrige Vorberge, damit die
	# Standardkamera von Süden frei über das Spielfeld blicken kann.
	for side in [-1.0, 1.0]:
		var x := -25.0
		while x < 27.0:
			var w := rng.randf_range(2.2, 4.6)
			var is_south: bool = side > 0.0
			var h := rng.randf_range(1.6, 2.8) if is_south else rng.randf_range(5.0, 11.0)
			var z: float = float(side) * ((19.5 + rng.randf_range(0.0, 2.0)) if is_south else (15.8 + rng.randf_range(0.0, 2.0)))
			_rock_peak(Vector3(x + w * 0.5, 0.0, z), w * 0.62, h, ROCK_DARK.lerp(ROCK_MID, rng.randf()), Vector2(rng.randf_range(-0.07, 0.07), rng.randf_range(-0.05, 0.05)))
			_ice_peak(Vector3(x + w * 0.45, h * 0.32, z - float(side) * 0.7), w * 0.26, h * 0.72, rng.randf_range(-0.12, 0.12))
			x += w * 0.84
	# Seitliche Grate.
	for z in [-12.0, -4.0, 4.0, 12.0]:
		_rock_peak(Vector3(-22.6, 0.0, z), 2.3, rng.randf_range(6.0, 9.5), ROCK_MID, Vector2(0.06, 0.0))
		_ice_peak(Vector3(-21.4, 1.0, z + 1.6), 0.8, 3.4, -0.14)
	for z in [-11.0, -2.0, 7.0]:
		_rock_peak(Vector3(23.6, 0.0, z), 2.5, rng.randf_range(6.5, 10.0), ROCK_MID, Vector2(-0.06, 0.0))
		_ice_peak(Vector3(22.2, 1.2, z - 1.4), 0.85, 3.8, 0.12)
	# Felsspitzen und Eiszacken auf den Sperrflächen (Gratfelsen).
	var rects := _blocked_rects(level_def)
	for i in rects.size():
		var rect: Rect2 = rects[i]
		var c := rect.get_center()
		var w := rect.size.x - 0.4
		var d := rect.size.y - 0.4
		# Schroffe Gratfelsen-Gruppe (Crags) statt einer flächigen Schneetischplatte.
		var ridge_col := ROCK_DARK.lerp(ROCK_MID, 0.4)
		_rock_peak(Vector3(c.x - w * 0.22, 0.0, c.y + d * 0.08), w * 0.46, rng.randf_range(2.2, 2.9), ridge_col, Vector2(rng.randf_range(-0.10, 0.10), 0.0))
		_rock_peak(Vector3(c.x + w * 0.20, 0.0, c.y - d * 0.10), w * 0.42, rng.randf_range(1.7, 2.3), ridge_col.lerp(ROCK_MID, 0.4), Vector2(rng.randf_range(-0.10, 0.10), 0.0))
		_rock_peak(Vector3(c.x - w * 0.10, 0.4, c.y + d * 0.2), 0.5, rng.randf_range(2.6, 4.4), ROCK_LIGHT, Vector2(rng.randf_range(-0.15, 0.15), 0.0))
		_ice_peak(Vector3(c.x + w * 0.25, 0.3, c.y - d * 0.15), 0.48, rng.randf_range(2.2, 3.6), rng.randf_range(-0.2, 0.2))
	# Kleine technische Außenstation auf einer Sperrfläche (Radar + Hütte).
	if rects.size() > 2:
		var rect3: Rect2 = rects[2]
		var sc := rect3.get_center()
		_box(Vector3(sc.x, 0.5, sc.y), Vector3(1.15, 1.0, 1.0), Color(0.42, 0.50, 0.60), 0.0)
		_snow_cap(Vector3(sc.x, 1.08, sc.y), Vector3(1.3, 0.18, 1.15))
		_cyl(Vector3(sc.x + 0.55, 1.9, sc.y - 0.3), 0.05, 0.07, 2.2, METAL_DARK)
		_cyl(Vector3(sc.x + 0.55, 2.75, sc.y - 0.3), 0.45, 0.1, 0.22, METAL_COL, 10, Basis(Vector3.RIGHT, 0.5))
		_glow(Vector3(sc.x + 0.55, 3.02, sc.y - 0.3), Vector3(0.12, 0.12, 0.12))
	# Gebetsfahnen-Reihen, Gedenksteinmale, Eiswasserfaelle und Windrad.
	_banner_line(Vector3(-20.5, 6.2, -9.5), Vector3(-20.5, 4.0, -1.5), 8)
	_banner_line(Vector3(21.0, 6.8, 3.5), Vector3(21.0, 4.2, 10.5), 7)
	for i in 4:
		_cairn(Vector3(-19.2 + float(i) * 12.6, 0.0, 12.0 - float(i % 2) * 0.8), 0.75 + 0.12 * float(i % 2))
		_ice_fall(Vector3(-18.8 + float(i) * 11.4, 3.6, -14.7), 5.2, 0.75)
	_build_wind_turbine(Vector3(23.2, 8.2, -9.0), 2.2, 1.8)
	for i in 4:
		_snow_drift(Vector3(-17.5 + float(i) * 11.5, 0.12, 11.4), 1.6, 0.30)


# --- Level 6: Glacier Fortress – Gletscherfestung ----------------------------------------

func _build_fortress(level_def: Dictionary) -> void:
	# Riesige Gletscherwand im Norden; im Süden eine niedrige Vorbergkette außerhalb
	# der Kameralinie, damit der Standardblick frei auf die Festung fällt.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7306
	for side in [-1.0, 1.0]:
		var is_south: bool = side > 0.0
		var z_wall: float = float(side) * (21.0 if is_south else 17.2)
		for i in 9:
			var x := -25.0 + float(i) * 6.1
			var h := (2.0 + float((i * 5) % 3) * 0.45) if is_south else (10.0 + float((i * 7) % 4) * 2.0)
			_rock(Vector3(x, h * 0.5, z_wall), Vector3(5.6, h, 4.6), ROCK_DARK.lerp(ICE_COL, 0.28), rng.randf_range(-0.08, 0.08))
			if not is_south:
				_ice_peak(Vector3(x - 1.2, h * 0.45, z_wall - float(side) * 1.6), 2.0, h * 0.8, rng.randf_range(-0.08, 0.08))
				_ice_peak(Vector3(x + 1.6, h * 0.3, z_wall - float(side) * 1.9), 1.3, h * 0.62, rng.randf_range(-0.1, 0.1))
	# Massive Festungsmauer an der Nordgrenze; der Süden bleibt für die Kamera offen.
	for side in [-1.0]:
		var z: float = float(side) * 12.9
		_box(Vector3(0.0, 1.3, z), Vector3(38.5, 2.6, 1.1), Color(0.46, 0.53, 0.62))
		_dark_box(Vector3(0.0, 2.68, z), Vector3(38.7, 0.22, 1.3), METAL_DARK)
		_snow_cap(Vector3(0.0, 2.9, z), Vector3(38.2, 0.2, 1.05))
		# Zinnen.
		for i in 19:
			var bx := -18.0 + float(i) * 2.0
			_box(Vector3(bx, 3.18, z + float(side) * 0.45), Vector3(0.86, 0.6, 0.34), Color(0.50, 0.57, 0.66))
			_snow_cap(Vector3(bx, 3.53, z + float(side) * 0.45), Vector3(0.94, 0.12, 0.42))
		# Wandpfeiler mit Leuchtfeuern.
		for tx in [-18.5, -9.5, 0.0, 9.5, 18.5]:
			_box(Vector3(tx, 2.4, z), Vector3(2.4, 4.8, 2.2), Color(0.42, 0.49, 0.58))
			_dark_box(Vector3(tx, 4.9, z), Vector3(2.7, 0.35, 2.5), METAL_DARK)
			_snow_cap(Vector3(tx, 5.16, z), Vector3(2.5, 0.18, 2.3))
			_glow(Vector3(tx, 3.65, z - float(side) * 1.12), Vector3(0.32, 0.42, 0.08))
	# Westmauer mit Torlücken für die drei Startpunkte.
	var wall_spans := [[-11.3, -3.0], [0.0, 8.8]]
	for span in wall_spans:
		var za: float = span[0]
		var zb: float = span[1]
		var zc := (za + zb) * 0.5
		var length := absf(zb - za)
		_box(Vector3(-20.2, 1.5, zc), Vector3(1.2, 3.0, length), Color(0.44, 0.51, 0.60))
		_snow_cap(Vector3(-20.2, 3.12, zc), Vector3(1.4, 0.2, length))
		for i in int(length / 1.6) + 1:
			_box(Vector3(-19.55, 3.45, za + float(i) * 1.6), Vector3(0.36, 0.55, 0.8), Color(0.50, 0.57, 0.66))
	# Ostmauer (Basisseite) und gewaltiges Festungszentrum hinter der Echo Base.
	_box(Vector3(19.8, 1.6, 0.0), Vector3(1.4, 3.2, 23.0), Color(0.42, 0.49, 0.58))
	_snow_cap(Vector3(19.8, 3.3, 0.0), Vector3(1.62, 0.2, 23.2))
	for tz in [-10.5, -3.0, 3.4, 10.5]:
		_box(Vector3(19.4, 2.6, tz), Vector3(2.6, 5.2, 2.6), Color(0.44, 0.51, 0.60))
		_dark_box(Vector3(19.4, 5.28, tz), Vector3(2.9, 0.32, 2.9), METAL_DARK)
		_snow_cap(Vector3(19.4, 5.54, tz), Vector3(2.7, 0.18, 2.7))
		_glow(Vector3(18.05, 4.3, tz), Vector3(0.08, 0.5, 0.32))
	# Zentraler Kommandoturm hinter der Basis (imposantes Verteidigungszentrum).
	var keep := Vector3(18.6, 0.0, 3.4)
	_cyl(Vector3(keep.x, 3.2, keep.z), 2.2, 3.1, 6.4, Color(0.40, 0.47, 0.57), 10)
	_cyl(Vector3(keep.x, 5.2, keep.z), 2.75, 2.75, 0.45, METAL_DARK, 10)
	_cyl(Vector3(keep.x, 7.0, keep.z), 1.5, 2.1, 1.2, Color(0.46, 0.53, 0.63), 10)
	_cyl(Vector3(keep.x, 8.1, keep.z), 0.9, 1.35, 1.0, METAL_DARK, 10)
	_cyl(Vector3(keep.x, 9.4, keep.z), 0.1, 0.55, 1.8, METAL_COL, 8)
	_snow_sphere(Vector3(keep.x, 7.68, keep.z), 1.55, 10, 5, Vector3(1.0, 0.24, 1.0))
	for i in 6:
		var a := float(i) / 6.0 * TAU
		_glow(Vector3(keep.x + cos(a) * 2.5, 5.45, keep.z + sin(a) * 2.5), Vector3(0.22, 0.22, 0.22))
	_glow(Vector3(keep.x, 10.4, keep.z), Vector3(0.3, 0.3, 0.3))
	# Gletscherzapfen, die die Mauern durchbrechen (Eisintegration).
	for i in 7:
		var gx := -17.0 + float(i) * 5.6
		_ice_peak(Vector3(gx, 0.0, -13.3), 1.0, rng.randf_range(2.8, 4.2), rng.randf_range(-0.1, 0.1))
		_ice_peak(Vector3(gx + 2.4, 0.0, 13.2), 0.9, rng.randf_range(2.4, 3.8), rng.randf_range(-0.1, 0.1))
	# Festungsplattformen / Geschütztürme auf den Bau-Sperrflächen.
	var rects := _blocked_rects(level_def)
	for i in rects.size():
		var rect: Rect2 = rects[i]
		var c := rect.get_center()
		var w := rect.size.x - 0.3
		var d := rect.size.y - 0.3
		# Kleiner Felssockel für das Geschütz, flankiert von Schroffzacken (Crags) –
		# keine große weiße Tischplatte.
		var pd := maxf(d, 0.9)
		_rock(Vector3(c.x, 0.42, c.y), Vector3(w * 0.50, 0.98, pd * 0.50), Color(0.40, 0.47, 0.58), 0.12, 0.02)
		_rock_peak(Vector3(c.x - w * 0.32, 0.0, c.y + pd * 0.20), w * 0.30, 1.65, Color(0.38, 0.45, 0.56), Vector2(0.08, -0.03))
		_rock_peak(Vector3(c.x + w * 0.30, 0.0, c.y - pd * 0.16), w * 0.28, 1.35, Color(0.45, 0.52, 0.63), Vector2(-0.06, 0.04))
		_box(Vector3(c.x, 0.92, c.y), Vector3(1.05, 0.22, 1.0), METAL_DARK, 0.1)
		if i % 2 == 0:
			_cyl(Vector3(c.x, 1.85, c.y), 0.28, 0.42, 1.5, Color(0.34, 0.41, 0.50), 8)
			_glow(Vector3(c.x, 2.66, c.y), Vector3(0.16, 0.14, 0.16))
		else:
			_dark_box(Vector3(c.x, 1.45, c.y), Vector3(minf(w * 0.6, 1.2), 0.55, 0.7), METAL_DARK)
			_glow(Vector3(c.x, 1.82, c.y), Vector3(0.12, 0.1, 0.1))
	# Banner, Eiswasserfaelle und Eisbogen-Bruecken an der Nordmauer.
	for tx_v in [-18.5, -9.5, 0.0, 9.5, 18.5]:
		var tx := float(tx_v)
		_box(Vector3(tx, 3.9, -11.45), Vector3(0.9, 1.2, 0.08), Color(0.80, 0.28, 0.22))
		_box(Vector3(tx, 3.9, -11.41), Vector3(0.28, 0.62, 0.06), METAL_DARK)
	for i in 5:
		_ice_fall(Vector3(-16.0 + float(i) * 8.0, 3.8, -14.6), 5.6, 1.0)
	for ax_v in [-12.5, 8.0]:
		_canyon_arch(Vector3(float(ax_v), 2.2, -14.8), 2.4, 5.6)


# --- Animierte Atmosphaere und zusaetzliche Kulissen-Bausteine ----------------------------

## Dampfschwaden, Schneetreiben und drehende Radare/Windraeder je Level.
func _build_atmosphere(level_def: Dictionary) -> void:
	var style := str(level_def.get("theme", {}).get("style", "outpost"))
	match style:
		"canyon":
			_add_steam(Vector3(-16.5, 1.0, -11.2), Vector3(1.0, 0.03, 0.10), 6, 10.5, 0.42, Color(0.90, 0.94, 1.0), 0.24, 0.30, 0.30)
			_add_steam(Vector3(16.0, 0.9, 11.2), Vector3(-1.0, 0.03, -0.08), 6, 10.0, 0.40, Color(0.90, 0.94, 1.0), 0.22, 0.28, 0.28)
		"lake":
			_add_steam(Vector3(-11.0, 2.6, -11.6), Vector3(0.25, 1.0, 0.0), 4, 3.2, 0.34, Color(0.88, 0.92, 0.97), 0.22, 0.14, 0.22)
			_add_steam(Vector3(9.0, 2.4, 10.8), Vector3(-0.2, 1.0, 0.0), 4, 2.8, 0.30, Color(0.88, 0.92, 0.97), 0.20, 0.13, 0.20)
		"industrial":
			_add_steam(Vector3(-21.0, 8.9, -15.6), Vector3(-0.25, 1.0, 0.10), 5, 5.5, 0.55, Color(0.62, 0.62, 0.64), 0.30, 0.12, 0.36)
			_add_steam(Vector3(21.8, 8.9, -15.6), Vector3(0.25, 1.0, 0.10), 5, 5.5, 0.55, Color(0.62, 0.62, 0.64), 0.30, 0.12, 0.36)
			_add_steam(Vector3(-21.5, 3.35, 18.8), Vector3(-0.2, 1.0, 0.0), 5, 4.6, 0.95, Color(0.90, 0.92, 0.95), 0.26, 0.10, 0.40)
			_add_steam(Vector3(21.5, 3.35, 18.8), Vector3(0.2, 1.0, 0.0), 5, 4.6, 0.95, Color(0.90, 0.92, 0.95), 0.26, 0.10, 0.40)
			# Drehender Radar-/Windanzeiger auf dem Schornstein der Turbinenhalle.
			_add_small_rotor(Vector3(16.75, 7.72, 0.95), 0.95, 0.50, Color(0.62, 0.68, 0.74), "dish", -PI * 0.5)
		"ridge":
			_add_steam(Vector3(-15.0, 1.2, 11.0), Vector3(1.0, 0.04, -0.06), 5, 9.0, 0.36, Color(0.90, 0.94, 1.0), 0.22, 0.26, 0.30)
		"fortress":
			_add_steam(Vector3(-13.5, 5.2, -13.9), Vector3(0.20, 1.0, 0.15), 5, 4.4, 0.55, Color(0.80, 0.86, 0.94), 0.26, 0.11, 0.34)
			_add_steam(Vector3(11.0, 5.6, -13.9), Vector3(-0.15, 1.0, 0.12), 5, 4.6, 0.55, Color(0.80, 0.86, 0.94), 0.26, 0.11, 0.34)
			_add_small_rotor(Vector3(18.6, 9.80, 3.4), 0.60, 0.85, Color(0.56, 0.64, 0.76), "dish")
		_:
			_add_steam(Vector3(15.8, 2.0, 2.4), Vector3(0.15, 1.0, 0.0), 4, 2.8, 0.30, Color(0.86, 0.90, 0.94), 0.22, 0.16, 0.18)
			_add_small_rotor(Vector3(21.8, 6.78, 6.2), 0.90, 0.62, Color(0.70, 0.78, 0.86), "dish")


## Dampf-, Schnee- oder Rauchschwade: jeder Puff steigt entlang drift, waechst und
## blendet weich ein/aus. Wird fuer Dampf, Kuehlturm-Nebel und Schneetreiben genutzt.
func _add_steam(origin: Vector3, drift: Vector3, count: int, rise: float, size: float, color: Color, alpha: float, speed: float, wobble: float) -> void:
	var dir := drift.normalized() if drift.length() > 0.001 else Vector3.UP
	var mesh := HothGeometry.build_icosphere_mesh(1.0, 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(origin.x * 37.0 + origin.z * 91.0 + float(count) * 13.0)
	for i in count:
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		mat.roughness = 1.0
		mat.metallic = 0.0
		mat.albedo_color = Color(color.r, color.g, color.b, 0.0)
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 0.22
		mat.disable_receive_shadows = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var mi := MeshInstance3D.new()
		mi.name = "AtmoPuff%d" % _puffs.size()
		mi.mesh = mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_puffs.append({
			"node": mi, "mat": mat, "origin": origin, "dir": dir,
			"rise": rise, "size": size * rng.randf_range(0.82, 1.18), "speed": speed,
			"phase": (float(i) + rng.randf_range(0.0, 0.35)) / float(maxi(1, count)),
			"wobble": wobble, "alpha": alpha, "color": color,
		})


## Kleiner drehender Rotor (Radarspiegel oder Windrad) fuer die Kulisse.
func _add_small_rotor(pos: Vector3, speed: float, size: float, color: Color, kind: String = "dish", yaw: float = 0.0) -> void:
	var st := HothGeometry.begin()
	if kind == "turbine":
		HothGeometry.add_cyl(st, Vector3.ZERO, 0.12, 0.16, 0.36, 8, color, Basis(Vector3.RIGHT, PI * 0.5))
		for i in 3:
			var a := TAU * float(i) / 3.0
			HothGeometry.add_box_basis(st, Vector3(cos(a) * size * 0.62, sin(a) * size * 0.62, 0.10), Vector3(size * 0.16, size * 1.20, 0.06), color, Basis(Vector3.BACK, a - PI * 0.5))
	else:
		HothGeometry.add_box_basis(st, Vector3(0.0, 0.0, 0.12), Vector3(size * 2.0, 0.14, 0.12), color)
		HothGeometry.add_sphere(st, Vector3(0.0, 0.0, 0.30), size * 0.85, color, 8, 4, Basis(Vector3.RIGHT, PI * 0.5), Vector3(1.0, 0.36, 1.0))
	var mesh := HothGeometry.commit(st)
	if mesh == null or mesh.get_surface_count() == 0:
		return
	var rmat := SurfaceLibrary.create("metal_lp", {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": false,
		"snow_amount": 0.40, "frost": 0.26, "metallic_base": 0.40, "roughness_base": 0.50, "facet_chip": 0.06,
	})
	mesh.surface_set_material(0, rmat)
	var mi := MeshInstance3D.new()
	mi.name = "AnimatedRotor"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var pivot := Node3D.new()
	pivot.name = "AtmoRotor%d" % _rotors.size()
	pivot.position = pos
	pivot.rotation.y = yaw
	add_child(pivot)
	pivot.add_child(mi)
	_rotors.append({"node": pivot, "speed": speed})


func _comm_mast(pos: Vector3, h: float, tilt: float) -> void:
	_cyl(Vector3(pos.x, pos.y + h * 0.5, pos.z), 0.055, 0.12, h, METAL_DARK, 7, Basis(Vector3.BACK, tilt))
	for k in 3:
		var my := pos.y + h * (0.52 + 0.13 * float(k))
		_box(Vector3(pos.x + sin(tilt) * h * 0.12, my, pos.z), Vector3(1.05 - 0.22 * float(k), 0.05, 0.08), METAL_COL, 0.38 * float(k))
	_cyl(Vector3(pos.x + tilt * 0.9, pos.y + h * 0.80, pos.z + 0.22), 0.56, 0.12, 0.26, METAL_COL, 10, Basis(Vector3.RIGHT, 0.55))
	_glow(Vector3(pos.x + sin(tilt) * h * 0.5, pos.y + h + 0.08, pos.z), Vector3(0.12, 0.12, 0.12))


func _cargo_pod(pos: Vector3, yaw: float, idx: int) -> void:
	var cols := [Color(0.66, 0.36, 0.24), Color(0.28, 0.46, 0.62), Color(0.50, 0.48, 0.40)]
	var cc: Color = cols[idx % cols.size()]
	_box(pos + Vector3(0.0, 0.52, 0.0), Vector3(2.35, 1.04, 1.35), cc, yaw)
	_dark_box(Vector3(pos.x, pos.y + 0.06, pos.z), Vector3(2.15, 0.18, 1.50), METAL_DARK, yaw)
	for k in 3:
		var off := Basis(Vector3.UP, yaw) * Vector3((float(k) - 1.0) * 0.70, 0.0, 0.69)
		_dark_box(pos + off + Vector3(0.0, 0.52, 0.0), Vector3(0.10, 0.86, 0.05), METAL_DARK, yaw)
	_snow_cap(pos + Vector3(0.0, 1.07, 0.0), Vector3(2.42, 0.16, 1.42), yaw)


func _canyon_arch(base: Vector3, radius: float, height: float) -> void:
	for side in [-1.0, 1.0]:
		_rock_peak(base + Vector3(float(side) * radius, 0.0, 0.0), radius * 0.72, height, ROCK_MID.lerp(ROCK_DARK, 0.35), Vector2(float(side) * -0.06, 0.03))
		_rock_peak(base + Vector3(float(side) * radius * 1.25, 0.0, 0.5), radius * 0.55, height * 0.62, ROCK_DARK.lerp(ICE_COL, 0.25), Vector2(float(side) * -0.10, -0.02))
	_rock(base + Vector3(0.0, height * 0.86, 0.0), Vector3(radius * 3.0, radius * 0.85, radius * 1.55), ROCK_MID.lightened(0.05), 0.06, 0.03)
	_rock(base + Vector3(radius * 0.25, height * 1.02, 0.1), Vector3(radius * 1.7, radius * 0.55, radius * 1.15), ROCK_LIGHT, -0.05, -0.02)
	_snow_sphere(base + Vector3(0.0, height * 0.94, 0.1), radius * 1.35, 10, 4, Vector3(1.05, 0.22, 0.75))
	_ice_peak(base + Vector3(-radius * 0.6, height * 0.78, 0.3), radius * 0.22, radius * 1.15, -0.08)
	_ice_peak(base + Vector3(radius * 0.55, height * 0.80, -0.2), radius * 0.18, radius * 0.85, 0.10)


func _ice_fall(pos: Vector3, height: float, radius: float) -> void:
	HothGeometry.add_cyl(_ice_st, pos + Vector3(0.0, height * 0.5, 0.0), radius * 0.48, radius, height, 7, ICE_COL.lerp(ICE_DEEP, 0.22))
	HothGeometry.add_cyl(_ice_st, pos + Vector3(radius * 0.55, height * 0.36, 0.18), radius * 0.20, radius * 0.40, height * 0.72, 6, ICE_COL.lightened(0.08), Basis(Vector3.BACK, 0.08))
	HothGeometry.add_cyl(_ice_st, pos + Vector3(-radius * 0.50, height * 0.26, 0.22), radius * 0.16, radius * 0.34, height * 0.52, 6, ICE_COL.lightened(0.04), Basis(Vector3.BACK, -0.10))
	_has["ice"] = true
	_ice_peak(pos + Vector3(-radius * 0.7, 0.0, 0.45), radius * 0.42, height * 0.28, 0.10)
	_ice_peak(pos + Vector3(radius * 0.75, 0.0, 0.35), radius * 0.36, height * 0.22, -0.12)
	_snow_sphere(pos + Vector3(0.0, 0.12, 0.55), radius * 1.15, 8, 4, Vector3(1.25, 0.26, 0.72))


func _ice_floe(center: Vector3, size: float) -> void:
	_snow_sphere(center, size, 10, 4, Vector3(1.40, 0.10, 1.00))
	_snow_box(center + Vector3(size * 0.45, 0.05, size * 0.30), Vector3(size * 0.95, 0.08, size * 0.62), Basis(Vector3.UP, 0.45))
	HothGeometry.add_cyl(_ice_st, center + Vector3(0.0, 0.06, 0.0), size * 0.62, size * 0.72, 0.07, 9, ICE_COL.lightened(0.10))
	_has["ice"] = true


func _buoy(pos: Vector3, yaw: float) -> void:
	_cyl(pos + Vector3(0.0, 0.34, 0.0), 0.20, 0.28, 0.68, Color(0.88, 0.44, 0.28), 9)
	_cyl(pos + Vector3(0.0, 0.70, 0.0), 0.24, 0.24, 0.10, METAL_DARK, 9)
	_cyl(pos + Vector3(0.0, 1.20, 0.0), 0.035, 0.05, 1.00, METAL_COL, 6)
	_box(pos + Vector3(0.18, 1.56, 0.0), Vector3(0.36, 0.24, 0.03), Color(0.98, 0.62, 0.30), yaw)
	_snow_sphere(pos + Vector3(0.0, 0.08, 0.0), 0.48, 8, 4, Vector3(1.20, 0.24, 1.0))


func _build_wind_turbine(base: Vector3, tower_h: float, blade_size: float) -> void:
	_cyl(base + Vector3(0.0, tower_h * 0.5, 0.0), 0.14, 0.26, tower_h, Color(0.78, 0.85, 0.91), 8)
	_cyl(base + Vector3(0.0, 0.35, 0.0), 0.42, 0.50, 0.70, Color(0.42, 0.48, 0.56), 8)
	_box(base + Vector3(0.0, tower_h + 0.10, 0.0), Vector3(0.48, 0.34, 1.15), Color(0.72, 0.78, 0.85))
	_snow_cap(base + Vector3(0.0, tower_h + 0.30, 0.05), Vector3(0.46, 0.12, 0.95))
	_add_small_rotor(base + Vector3(0.0, tower_h + 0.10, 0.68), 1.05, blade_size, Color(0.86, 0.92, 0.97), "turbine", 0.30)


func _gantry_crane(pos: Vector3, height: float, yaw: float) -> void:
	var basis := Basis(Vector3.UP, yaw)
	_box_basis(pos + Vector3(0.0, height * 0.5, 0.0), Vector3(0.85, height, 0.85), Color(0.44, 0.48, 0.52), basis)
	_dark_box_basis(pos + Vector3(0.0, 0.55, 0.0), Vector3(1.15, 0.90, 1.15), METAL_DARK, basis)
	for k in 3:
		var by := height * (0.30 + 0.20 * float(k))
		_box_basis(pos + basis * Vector3(0.0, by, 0.44), Vector3(0.14, height * 0.34, 0.08), METAL_DARK, basis * Basis(Vector3.BACK, 0.45))
	var boom_center := pos + basis * Vector3(height * 0.28, height + 0.18, 0.0)
	_box_basis(boom_center, Vector3(height * 0.86, 0.30, 0.38), Color(0.74, 0.48, 0.28), basis)
	_box_basis(pos + basis * Vector3(height * 0.10, height + 0.44, 0.0), Vector3(0.24, 0.55, 0.24), METAL_DARK, basis)
	_box_basis(pos + basis * Vector3(-height * 0.14, height + 0.16, 0.0), Vector3(0.62, 0.58, 0.62), METAL_DARK, basis)
	var hook_base := pos + basis * Vector3(height * 0.64, height + 0.06, 0.0)
	_cyl(hook_base + Vector3(0.0, -1.25, 0.0), 0.03, 0.03, 2.40, METAL_DARK, 5)
	_cyl(hook_base + Vector3(0.0, -2.55, 0.0), 0.032, 0.032, 0.24, METAL_DARK, 5, Basis(Vector3.BACK, PI * 0.5))
	_glow(hook_base + Vector3(0.0, -0.12, 0.0), Vector3(0.12, 0.12, 0.12))
	_snow_cap(pos + Vector3(0.0, height + 0.05, 0.0), Vector3(0.95, 0.14, 0.95), yaw)


func _tank_cluster(pos: Vector3) -> void:
	var offsets := [Vector3(-0.95, 0.0, 0.0), Vector3(0.90, 0.0, 0.35)]
	for i in offsets.size():
		var off: Vector3 = offsets[i]
		var h := 3.2 - float(i) * 0.55
		# Achteckige Facettenbehälter statt runder 12-Eck-Zylinder.
		_cyl(pos + off + Vector3(0.0, h * 0.5, 0.0), 0.78, 0.86, h, Color(0.56, 0.60, 0.64), 8)
		_cyl(pos + off + Vector3(0.0, h * 0.35, 0.0), 0.89, 0.89, 0.14, METAL_DARK, 8)
		_cyl(pos + off + Vector3(0.0, h * 0.78, 0.0), 0.86, 0.86, 0.12, METAL_RUST, 8)
		_cyl(pos + off + Vector3(0.0, h + 0.02, 0.0), 0.10, 0.80, 0.22, Color(0.46, 0.50, 0.56), 8)
		_snow_cap(pos + off + Vector3(0.0, h + 0.20, 0.0), Vector3(1.10, 0.14, 1.10))
	_sphere(pos + Vector3(0.15, 2.25, -1.55), 0.95, Color(0.60, 0.64, 0.68), 8, 4, Basis.IDENTITY, Vector3(1.0, 0.92, 1.0))
	_snow_sphere(pos + Vector3(0.15, 3.18, -1.55), 0.72, 8, 4, Vector3(1.0, 0.24, 1.0))
	_pipe(pos + Vector3(-0.95, 2.55, 0.75), pos + Vector3(0.90, 2.35, 1.05), 0.13, METAL_RUST)
	_pipe(pos + Vector3(0.90, 2.35, 1.05), pos + Vector3(0.90, 0.45, 1.05), 0.13, METAL_RUST)
	_glow(pos + Vector3(0.90, 2.02, 1.94), Vector3(0.16, 0.16, 0.08))


func _ore_conveyor(a: Vector3, b: Vector3) -> void:
	var span := b - a
	var length := span.length()
	if length < 0.5:
		return
	var dir := span / length
	var yaw := atan2(dir.x, dir.z) - PI * 0.5
	var mid := (a + b) * 0.5
	_box(mid + Vector3(0.0, 0.36, 0.0), Vector3(length, 0.12, 0.92), Color(0.24, 0.26, 0.28), yaw)
	for side in [-1.0, 1.0]:
		_dark_box(mid + Vector3(0.0, 0.48, float(side) * 0.46), Vector3(length, 0.22, 0.10), METAL_RUST, yaw)
	var carts := 5
	for i in carts:
		var t := (float(i) + 0.5) / float(carts)
		var cp := a.lerp(b, t)
		var col := Color(0.50, 0.42, 0.34) if i % 2 == 0 else Color(0.44, 0.40, 0.36)
		_box(cp + Vector3(0.0, 0.66, 0.0), Vector3(0.72, 0.46, 0.62), col, yaw)
		_box(cp + Vector3(0.0, 0.92, 0.0), Vector3(0.56, 0.18, 0.48), Color(0.30, 0.28, 0.30), yaw)
	var supports := 4
	for i in supports:
		var t2 := (float(i) + 0.5) / float(supports)
		var sp := a.lerp(b, t2)
		_box(sp + Vector3(0.0, 0.18, 0.0), Vector3(0.20, 0.36, 1.08), METAL_DARK, yaw)


func _industrial_crate_stack(pos: Vector3, yaw: float) -> void:
	var cols := [Color(0.46, 0.38, 0.28), Color(0.38, 0.44, 0.46), Color(0.52, 0.42, 0.30)]
	_box(pos + Vector3(0.0, 0.46, 0.0), Vector3(1.15, 0.92, 1.05), cols[0], yaw)
	_box(pos + Vector3(0.0, 1.16, 0.0), Vector3(0.92, 0.52, 0.88), cols[1], yaw + 0.12)
	_box(pos + Vector3(0.58, 0.34, 0.18), Vector3(0.62, 0.68, 0.72), cols[2], yaw - 0.25)
	_snow_cap(pos + Vector3(0.02, 1.46, 0.0), Vector3(0.96, 0.12, 0.92), yaw + 0.12)
	_snow_cap(pos + Vector3(0.58, 0.72, 0.18), Vector3(0.66, 0.10, 0.76), yaw - 0.25)


func _banner_line(a: Vector3, b: Vector3, count: int) -> void:
	var cols := [Color(0.82, 0.34, 0.24), Color(0.24, 0.56, 0.72), Color(0.90, 0.88, 0.82), Color(0.88, 0.62, 0.26), Color(0.34, 0.62, 0.50)]
	var seg_count := maxi(1, count - 1)
	for i in count:
		var t := float(i) / float(seg_count)
		var sag := sin(t * PI) * 0.85
		var p := a.lerp(b, t) + Vector3(0.0, -sag, 0.0)
		var col: Color = cols[i % cols.size()]
		var yaw := atan2(b.x - a.x, b.z - a.z) + PI * 0.5
		_box(p + Vector3(0.0, -0.28, 0.0), Vector3(0.44, 0.52, 0.035), col, yaw)
		_dark_box(p + Vector3(0.0, -0.02, 0.0), Vector3(0.38, 0.045, 0.05), METAL_DARK, yaw)
	# Durchhaengende Schnur zwischen den Fahnen.
	for i in seg_count:
		var t0 := float(i) / float(seg_count)
		var t1 := float(i + 1) / float(seg_count)
		var p0 := a.lerp(b, t0) + Vector3(0.0, -sin(t0 * PI) * 0.85, 0.0)
		var p1 := a.lerp(b, t1) + Vector3(0.0, -sin(t1 * PI) * 0.85, 0.0)
		var mid := (p0 + p1) * 0.5
		var yaw2 := atan2((p1 - p0).x, (p1 - p0).z) + PI * 0.5
		_dark_box(mid, Vector3((p1 - p0).length(), 0.035, 0.035), METAL_DARK, yaw2)


func _cairn(pos: Vector3, size: float) -> void:
	_rock(pos + Vector3(0.0, 0.26 * size, 0.0), Vector3(1.15, 0.52, 0.95) * size, ROCK_DARK.lerp(ROCK_MID, 0.4), 0.25)
	_rock(pos + Vector3(0.06, 0.68 * size, -0.04), Vector3(0.86, 0.40, 0.72) * size, ROCK_MID, -0.30)
	_rock(pos + Vector3(-0.05, 1.00 * size, 0.04), Vector3(0.58, 0.30, 0.50) * size, ROCK_LIGHT, 0.40)
	_rock(pos + Vector3(0.02, 1.23 * size, 0.0), Vector3(0.34, 0.22, 0.30) * size, ROCK_MID.lightened(0.1), -0.2)
	_snow_sphere(pos + Vector3(0.0, 1.36 * size, 0.0), 0.20 * size, 8, 4, Vector3(1.0, 0.45, 1.0))
	# Kleine Stofffahne als Wegzeichen (keine Laterne).
	_cyl(pos + Vector3(0.10, 1.05 * size + 0.55, 0.0), 0.024, 0.036, 1.10, METAL_DARK, 6)
	_box(pos + Vector3(0.32, 1.05 * size + 0.90, 0.0), Vector3(0.48, 0.30, 0.03), Color(0.90, 0.56, 0.30), 0.20)
