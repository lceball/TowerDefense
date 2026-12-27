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

const ROCK_DARK := Color(0.24, 0.32, 0.46)
const ROCK_MID := Color(0.34, 0.44, 0.60)
const ROCK_LIGHT := Color(0.46, 0.58, 0.74)
const ICE_COL := Color(0.55, 0.78, 0.96)
const ICE_DEEP := Color(0.34, 0.60, 0.86)
const SNOW_COL := Color(0.92, 0.96, 1.0)
const METAL_COL := Color(0.46, 0.54, 0.64)
const METAL_DARK := Color(0.22, 0.28, 0.36)
const METAL_RUST := Color(0.48, 0.34, 0.26)


func build(level_def: Dictionary) -> void:
	_begin_tools()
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


func _begin_tools() -> void:
	_rock_st = HothGeometry.begin()
	_metal_st = HothGeometry.begin()
	_snow_st = HothGeometry.begin()
	_ice_st = HothGeometry.begin()
	_glow_st = HothGeometry.begin()
	_dark_st = HothGeometry.begin()
	_has = {"rock": false, "metal": false, "snow": false, "ice": false, "glow": false, "dark": false}


func _finish_tools() -> void:
	var rock_mat := SurfaceLibrary.create("rock", {
		"use_vertex_color": true, "vertex_color_srgb": false, "world_space": true,
		"snow_amount": 0.9, "frost": 0.42, "strata": 0.26, "panel_scale": 0.0, "detail_scale": 0.8,
	})
	var metal_mat := SurfaceLibrary.create("base_metal", {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": true,
		"panel_scale": 0.45, "panel_strength": 0.75, "snow_amount": 0.72, "frost": 0.38,
		"metallic_base": 0.32, "roughness_base": 0.56, "ground_grime": 0.45, "grime_height": 0.5,
	})
	var dark_mat := SurfaceLibrary.create("base_metal", {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": true,
		"panel_scale": 0.3, "snow_amount": 0.45, "frost": 0.3,
		"metallic_base": 0.45, "roughness_base": 0.5,
	})
	var snow_mat := SurfaceLibrary.colored("snow", Color(0.86, 0.92, 0.985), {"self_light": 0.04})
	var ice_mat := SurfaceLibrary.create("base_metal", {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": true,
		"panel_scale": 0.0, "snow_amount": 0.25, "frost": 0.55,
		"metallic_base": 0.12, "roughness_base": 0.22, "bump_height": 0.004,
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
	HothGeometry.add_box_basis(_rock_st, center, size, color, basis)
	_has["rock"] = true


func _rock_peak(base: Vector3, radius: float, height: float, color: Color = ICE_COL, lean: Vector2 = Vector2.ZERO) -> void:
	var basis := Basis(Vector3.RIGHT, lean.y) * Basis(Vector3.BACK, lean.x)
	HothGeometry.add_cyl(_rock_st, base + Vector3(0.0, height * 0.5, 0.0), 0.04, radius, height, 6, color, basis)
	_has["rock"] = true


func _ice_peak(base: Vector3, radius: float, height: float, lean: float = 0.0) -> void:
	var basis := Basis(Vector3.RIGHT, lean * 0.4) * Basis(Vector3.BACK, lean)
	HothGeometry.add_cyl(_ice_st, base + Vector3(0.0, height * 0.5, 0.0), 0.02, radius, height, 6, ICE_COL, basis)
	_has["ice"] = true


func _snow_cap(center: Vector3, size: Vector3, yaw: float = 0.0) -> void:
	HothGeometry.add_box_basis(_snow_st, center, size, SNOW_COL, Basis(Vector3.UP, yaw))
	_has["snow"] = true


func _snow_box(center: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> void:
	HothGeometry.add_box_basis(_snow_st, center, size, SNOW_COL, basis)
	_has["snow"] = true


func _snow_sphere(center: Vector3, radius: float, segments: int = 8, rings: int = 4, squash: Vector3 = Vector3.ONE) -> void:
	HothGeometry.add_sphere(_snow_st, center, radius, SNOW_COL, segments, rings, Basis.IDENTITY, squash)
	_has["snow"] = true


func _snow_drift(center: Vector3, radius: float, flat: float = 0.22) -> void:
	HothGeometry.add_sphere(_snow_st, center, radius, SNOW_COL, 10, 5, Basis.IDENTITY, Vector3(1.0, flat, 0.72))
	_has["snow"] = true


func _box(center: Vector3, size: Vector3, color: Color = METAL_COL, yaw: float = 0.0) -> void:
	HothGeometry.add_box_basis(_metal_st, center, size, color, Basis(Vector3.UP, yaw))
	_has["metal"] = true


func _dark_box(center: Vector3, size: Vector3, color: Color = METAL_DARK, yaw: float = 0.0) -> void:
	HothGeometry.add_box_basis(_dark_st, center, size, color, Basis(Vector3.UP, yaw))
	_has["dark"] = true


func _dark_box_basis(center: Vector3, size: Vector3, color: Color, basis: Basis) -> void:
	HothGeometry.add_box_basis(_dark_st, center, size, color, basis)
	_has["dark"] = true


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


func _frame_peaks(seed_value: int, count: int, color: Color, snow_peaks: bool = true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + 5
	for i in count:
		var side := i % 4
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
				x = rng.randf_range(20.2, 24.5)
				z = rng.randf_range(-12.5, 12.5)
		var h := rng.randf_range(2.6, 7.5)
		var r := rng.randf_range(1.0, 2.4)
		_rock(Vector3(x, h * 0.5, z), Vector3(r * 1.3, h, r * 1.3), color.lerp(ROCK_DARK, rng.randf() * 0.5), rng.randf_range(-0.5, 0.5))
		_rock_peak(Vector3(x, 0.0, z), r, h * 0.9, color.lerp(ICE_COL.lerp(Color.WHITE, 0.25), rng.randf()), Vector2(rng.randf_range(-0.06, 0.06), rng.randf_range(-0.04, 0.04)))
		if snow_peaks:
			_snow_sphere(Vector3(x, h * 0.92, z), r * 0.55, 8, 4, Vector3(1.0, 0.32, 1.0))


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
			var w := rng.randf_range(2.6, 4.4)
			var h := rng.randf_range(1.5, 2.6) if is_south else rng.randf_range(4.6, 9.2)
			var c := Vector3(x + w * 0.5, h * 0.5, z_wall + rng.randf_range(-0.5, 0.5))
			_rock(c, Vector3(w, h, rng.randf_range(3.0, 4.4)), ROCK_DARK.lerp(ROCK_MID, rng.randf()), rng.randf_range(-0.25, 0.25))
			_rock(Vector3(c.x, h * 0.72, c.z - float(side) * 0.9), Vector3(w * 0.72, h * 0.56, 2.6), ROCK_LIGHT, rng.randf_range(-0.3, 0.3))
			_ice_peak(Vector3(x + w * 0.5 + rng.randf_range(-0.8, 0.8), h * 0.55, z_wall - float(side) * 0.4), rng.randf_range(0.5, 1.1), rng.randf_range(2.2, 4.8), rng.randf_range(-0.12, 0.12))
			_snow_sphere(Vector3(c.x, h * 0.98, c.z), w * 0.5, 8, 4, Vector3(1.0, 0.22, 0.8))
			x += w * 0.82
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
		var h := 1.25 if i < 2 else 0.9
		_rock(Vector3(c.x, h * 0.5, c.y), Vector3(w, h, d), ROCK_DARK.lerp(ROCK_MID, float(i % 3) * 0.35), rng.randf_range(-0.18, 0.18))
		_rock(Vector3(c.x + 0.15, h + 0.28, c.y - 0.1), Vector3(w * 0.72, 0.6, d * 0.72), ROCK_LIGHT, rng.randf_range(-0.25, 0.25))
		_snow_cap(Vector3(c.x, h + 0.66, c.y), Vector3(w * 0.66, 0.14, d * 0.62))
		_ice_peak(Vector3(c.x - w * 0.25, h + 0.5, c.y + d * 0.15), 0.42, 1.8, rng.randf_range(-0.2, 0.2))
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


# --- Level 3: Frozen Lake Crossing – weiter See, Risse, Inseln, Stationen ---------------

func _build_lake(level_def: Dictionary) -> void:
	set_meta("lake_surface", true)
	_lake_rect = Rect2(-16.6, -11.2, 30.8, 22.4)
	# Gebirgskulisse im Hintergrund (außerhalb des Spielfelds).
	for i in 14:
		var side := i % 2
		var x := -24.0 + float(i) * 3.8
		var z := -17.5 - float((i * 7) % 4) * 1.2 if side == 0 else 17.2 + float((i * 5) % 3) * 1.1
		var h := 4.5 + float((i * 13) % 5) * 1.3
		_rock_peak(Vector3(x, 0.0, z), 2.3, h, ROCK_MID.lerp(ICE_COL, 0.45), Vector2(float((i % 3) - 1) * 0.05, 0.0))
		_snow_sphere(Vector3(x, h * 0.86, z), 1.0, 8, 4, Vector3(1.6, 0.28, 1.3))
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


var _lake_rect: Rect2 = Rect2(-16.6, -11.2, 30.8, 22.4)


func _add_lake_sheet() -> void:
	var lake_mat := StandardMaterial3D.new()
	lake_mat.albedo_color = Color(0.50, 0.74, 0.93)
	lake_mat.roughness = 0.16
	lake_mat.metallic = 0.28
	lake_mat.metallic_specular = 0.7
	var mi := MeshInstance3D.new()
	mi.name = "FrozenLakeSheet"
	mi.mesh = HothGeometry.build_disc_mesh(48, 0.0)
	mi.material_override = lake_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(_lake_rect.get_center().x, 0.018, _lake_rect.get_center().y)
	mi.scale = Vector3(_lake_rect.size.x * 0.5, 1.0, _lake_rect.size.y * 0.5)
	add_child(mi)
	# Helle Eiskante um die Fläche.
	var rim := MeshInstance3D.new()
	rim.name = "FrozenLakeRim"
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(0.80, 0.90, 0.98)
	rim_mat.roughness = 0.42
	rim.mesh = HothGeometry.build_range_ring_mesh(64)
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
			_snow_sphere(Vector3(x + w * 0.5, h * 0.72, z), w * 0.42, 8, 4, Vector3(1.0, 0.42, 0.9))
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
		_rock(Vector3(c.x, 0.55, c.y), Vector3(w, 1.1, d), ROCK_DARK.lerp(ROCK_MID, 0.4), rng.randf_range(-0.15, 0.15))
		_rock_peak(Vector3(c.x - w * 0.22, 0.9, c.y + d * 0.1), 0.5, rng.randf_range(2.6, 4.4), ROCK_LIGHT, Vector2(rng.randf_range(-0.15, 0.15), 0.0))
		_ice_peak(Vector3(c.x + w * 0.22, 1.0, c.y - d * 0.12), 0.48, rng.randf_range(2.2, 3.6), rng.randf_range(-0.2, 0.2))
		_snow_cap(Vector3(c.x, 1.16, c.y + d * 0.2), Vector3(w * 0.7, 0.16, d * 0.46))
	# Kleine technische Außenstation auf einer Sperrfläche (Radar + Hütte).
	if rects.size() > 2:
		var rect3: Rect2 = rects[2]
		var sc := rect3.get_center()
		_box(Vector3(sc.x, 0.5, sc.y), Vector3(1.15, 1.0, 1.0), Color(0.42, 0.50, 0.60), 0.0)
		_snow_cap(Vector3(sc.x, 1.08, sc.y), Vector3(1.3, 0.18, 1.15))
		_cyl(Vector3(sc.x + 0.55, 1.9, sc.y - 0.3), 0.05, 0.07, 2.2, METAL_DARK)
		_cyl(Vector3(sc.x + 0.55, 2.75, sc.y - 0.3), 0.45, 0.1, 0.22, METAL_COL, 10, Basis(Vector3.RIGHT, 0.5))
		_glow(Vector3(sc.x + 0.55, 3.02, sc.y - 0.3), Vector3(0.12, 0.12, 0.12))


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
			_snow_sphere(Vector3(x, h * 0.98, z_wall - float(side) * 0.85), 2.7, 10, 4, Vector3(1.05, 0.26, 0.9))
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
		_box(Vector3(c.x, 0.5, c.y), Vector3(w, 1.0, maxf(d, 0.9)), Color(0.42, 0.49, 0.58))
		_snow_cap(Vector3(c.x, 1.08, c.y), Vector3(w + 0.18, 0.16, maxf(d, 0.9) + 0.18))
		if i % 2 == 0:
			_cyl(Vector3(c.x, 1.85, c.y), 0.28, 0.42, 1.5, Color(0.34, 0.41, 0.50), 8)
			_glow(Vector3(c.x, 2.66, c.y), Vector3(0.16, 0.14, 0.16))
		else:
			_dark_box(Vector3(c.x, 1.45, c.y), Vector3(minf(w * 0.6, 1.2), 0.55, 0.7), METAL_DARK)
			_glow(Vector3(c.x, 1.82, c.y), Vector3(0.12, 0.1, 0.1))
