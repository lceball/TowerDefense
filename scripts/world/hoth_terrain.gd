class_name HothTerrain
extends Node3D
const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
## Hoth-Landschaft: Höhenfeld mit Schneewehen und Beckenrand, ferner Eisgebirgsring,
## Schneewehen (MultiMesh), Schneefelsen und Gletschergipfel aus Eissplittern.

const X_MIN := -138.0
const X_MAX := 148.0
const Z_MIN := -146.0
const Z_MAX := 120.0
const GRID_X := 114
const GRID_Z := 106
const BASIN_CENTER := Vector2(5.0, -22.0)
const FLAT_MIN_X := -20.5
const FLAT_MAX_X := 27.5
const FLAT_MIN_Z := -15.5
const FLAT_MAX_Z := 15.5
## Blickpunkt der Standardkamera und Azimut der sichtbaren Sonne (rechts von Norden).
## Hügel, Nordwand und Gebirgsring werden in diesem Sektor zu einem Gebirgspass abgesenkt.
const SUN_VIEW_REF := Vector2(7.0, 41.0)
const SUN_AZIMUTH := 0.262
const SUN_PASS_WIDTH := 0.17

## Gletschergipfel-Standorte (jeweils mit Hauptsplitter und Nebensplittern).
const ICE_CLUSTERS: Array[Vector2] = [
	Vector2(-23.0, -13.6), Vector2(-23.2, 9.8), Vector2(-12.5, -19.2), Vector2(-2.0, -19.6),
	Vector2(8.6, -19.4), Vector2(20.0, -19.2), Vector2(30.2, -13.0), Vector2(30.4, 1.8),
	Vector2(30.6, 13.2), Vector2(20.6, 19.6), Vector2(6.4, 19.8), Vector2(-6.6, 19.6),
	Vector2(-18.4, 19.4), Vector2(-33.5, -9.0), Vector2(37.5, -2.5), Vector2(-37.0, 7.0),
	Vector2(11.0, -27.0), Vector2(-15.0, -26.0), Vector2(35.0, 22.0), Vector2(-31.0, 23.0),
	Vector2(44.0, -14.0), Vector2(-46.0, -18.0),
]

## Schneeverwehungen am Spielfeldrand (x, z, Radius, Höhe) – Teil des Höhenfelds,
## damit sie nahtlos in den Schnee übergehen.
const DRIFT_BUMPS: Array[Vector4] = [
	Vector4(-18.0, -17.4, 2.4, 0.60), Vector4(-11.0, -17.2, 2.0, 0.45), Vector4(-4.5, -17.8, 2.8, 0.75),
	Vector4(3.0, -17.4, 2.2, 0.55), Vector4(10.5, -18.0, 2.6, 0.70), Vector4(17.5, -17.4, 2.0, 0.50),
	Vector4(24.0, -18.2, 2.6, 0.70), Vector4(-17.5, 17.2, 2.2, 0.38), Vector4(-11.5, 17.6, 2.6, 0.48),
	Vector4(-4.0, 17.1, 1.8, 0.32), Vector4(2.5, 17.8, 2.8, 0.52), Vector4(9.0, 17.2, 2.0, 0.38),
	Vector4(19.0, 18.6, 2.6, 0.5), Vector4(26.0, 17.4, 2.2, 0.42), Vector4(-22.6, -9.5, 2.2, 0.55),
	Vector4(-23.0, 4.5, 2.4, 0.60), Vector4(-22.4, 11.5, 2.0, 0.45), Vector4(29.8, -8.5, 2.2, 0.55),
	Vector4(30.6, -2.0, 1.8, 0.40), Vector4(30.0, 8.5, 2.2, 0.55), Vector4(-22.9, -17.2, 2.6, 0.70),
	Vector4(30.4, -17.4, 2.8, 0.75), Vector4(30.8, 16.8, 2.4, 0.42), Vector4(-23.2, 17.0, 2.2, 0.38),
]

var _rolling_noise: FastNoiseLite
var _drift_noise: FastNoiseLite
var _ridge_noise: FastNoiseLite
var _rng := RandomNumberGenerator.new()
var _drift_instance_count := 0
var _rock_instance_count := 0
var _shard_instance_count := 0
## Levelkonfiguration (vor add_child setzen): terrain_seed, relief/style.
var config: Dictionary = {}
var _theme_seed: int = 0
var _relief: String = "open"


## Setzt die Geländekonfiguration eines Levels (vor dem Hinzufügen zum Szenenbaum).
func configure(cfg: Dictionary) -> void:
	config = cfg.duplicate(true)
	_theme_seed = int(config.get("terrain_seed", 0))
	_relief = str(config.get("relief", config.get("style", "open")))


func _ready() -> void:
	if config.is_empty():
		_level_from_meta()
	_setup_noise()
	_build_terrain()
	_build_mountain_ring()
	_build_drifts()
	_build_rocks()
	_build_ice_clusters()


func _level_from_meta() -> void:
	var world := get_parent()
	if world != null and world.has_method("get_level_theme"):
		var theme: Dictionary = world.get_level_theme()
		if not theme.is_empty():
			config = theme.duplicate(true)
			_theme_seed = int(config.get("terrain_seed", 0))
			_relief = str(config.get("relief", config.get("style", "open")))


func _setup_noise() -> void:
	var seed_offset := _theme_seed * 37
	_rolling_noise = FastNoiseLite.new()
	_rolling_noise.seed = 1337 + seed_offset
	_rolling_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_rolling_noise.frequency = 0.048
	_rolling_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_rolling_noise.fractal_octaves = 4

	_drift_noise = FastNoiseLite.new()
	_drift_noise.seed = 4242 + seed_offset
	_drift_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_drift_noise.frequency = 0.11
	_drift_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_drift_noise.fractal_octaves = 3

	_ridge_noise = FastNoiseLite.new()
	_ridge_noise.seed = 9001 + seed_offset
	_ridge_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_ridge_noise.frequency = 0.03
	_ridge_noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridge_noise.fractal_octaves = 3


## Geländehöhe an einer Weltposition. Innerhalb des Spielfelds exakt 0.
## Direkt um das Spielfeld liegen sanfte Schneewehen (Kamera bleibt frei),
## erst weiter außen steigen Hügel, Beckenrand und Nordwand an.
func height_at(x: float, z: float) -> float:
	var dx := maxf(maxf(FLAT_MIN_X - x, x - FLAT_MAX_X), 0.0)
	var dz := maxf(maxf(FLAT_MIN_Z - z, z - FLAT_MAX_Z), 0.0)
	var dist := sqrt(dx * dx + dz * dz)
	if dist <= 0.0:
		return 0.0
	var blend := smoothstep(0.0, 14.0, dist)
	var drift := maxf(_rolling_noise.get_noise_2d(x, z) * 1.5 + _drift_noise.get_noise_2d(x, z) * 0.35 + 0.55, 0.0)
	var hills := smoothstep(26.0, 90.0, dist)
	var ridge := _ridge_noise.get_noise_2d(x * 1.25, z * 1.25) + 0.62
	var hill_h := hills * (7.0 + clampf(ridge, 0.0, 1.8) * 9.0)
	var north := smoothstep(-40.0, -108.0, z)
	var north_h := north * (5.0 + (_rolling_noise.get_noise_2d(x * 0.8 + 40.0, z * 0.8) + 0.55) * 9.0)
	var rim_r := sqrt((x - BASIN_CENTER.x) * (x - BASIN_CENTER.x) + (z - BASIN_CENTER.y) * (z - BASIN_CENTER.y))
	var rim := smoothstep(155.0, 240.0, rim_r)
	var rim_h := rim * (10.0 + clampf(ridge, 0.0, 1.8) * 8.0)
	var bumps := 0.0
	for b in DRIFT_BUMPS:
		var bdx := x - b.x
		var bdz := z - b.y
		var br: float = b.z
		var d2 := bdx * bdx + bdz * bdz
		if d2 < br * br:
			var t := 1.0 - sqrt(d2) / br
			bumps += b.w * t * t * (3.0 - 2.0 * t)
	# Gebirgspass zur Sonne: nördliche Hügel und Nordwand im schmalen Sektor absenken.
	var sun_mask := 0.0
	if z < -18.0:
		var az := atan2(x - SUN_VIEW_REF.x, -(z - SUN_VIEW_REF.y))
		var g := wrapf(az - SUN_AZIMUTH, -PI, PI) / SUN_PASS_WIDTH
		sun_mask = exp(-g * g)
	var pass_scale := 1.0 - 0.92 * sun_mask
	var base_h := blend * drift * (1.0 - 0.6 * sun_mask) + bumps * blend + (hill_h + north_h + rim_h) * pass_scale
	# Eigenständige Geländesilhouette je Level (innerhalb des Spielfelds bleibt dist = 0
	# und damit height_at exakt 0 – Platzierung und Pfade bleiben eben).
	# Südlich des Spielfelds bleibt ein breiter Korridor zur Standardkamera frei von
	# zusätzlichen Reliefbergen, damit der Blick auf die Karte nie verdeckt wird.
	var south_cam_mask := 0.0
	if z > FLAT_MAX_Z:
		var cam_x := (x - 7.0) / 17.0
		south_cam_mask = smoothstep(FLAT_MAX_Z, FLAT_MAX_Z + 6.0, z) * exp(-cam_x * cam_x)
	var relief_scale := 1.0 - south_cam_mask
	var base_original := base_h
	var relief_extra := 0.0
	var nz := _rolling_noise.get_noise_2d(x * 0.7 + 19.0, z * 0.7 - 11.0)
	match _relief:
		"canyon":
			relief_extra = smoothstep(0.0, 6.5, dist) * (3.4 + maxf(nz + 0.6, 0.0) * 4.8)
			base_h = base_h * 0.75 + blend * drift * 0.2
		"lake":
			relief_extra = smoothstep(48.0, 118.0, dist) * (6.0 + maxf(nz + 0.5, 0.0) * 9.0)
			base_h *= 1.0 - 0.55 * (1.0 - smoothstep(30.0, 90.0, dist))
		"industrial":
			relief_extra = smoothstep(3.0, 20.0, dist) * 1.25 * (1.0 + round(clampf(nz + 0.6, 0.0, 1.4) * 2.0) * 0.6)
			base_h *= 0.78
		"ridge":
			relief_extra = smoothstep(0.0, 12.0, dist) * (4.4 + clampf(ridge, 0.0, 1.7) * 7.2)
			base_h *= 1.15
		"fortress":
			relief_extra = smoothstep(0.0, 11.0, dist) * (3.6 + clampf(nz + 0.55, 0.0, 1.6) * 5.8)
			base_h = base_h * 1.1 + smoothstep(22.0, 80.0, dist) * (5.0 + clampf(ridge, 0.0, 1.8) * 8.0)
	base_h = lerpf(base_original, base_h, relief_scale)
	return maxf(base_h + relief_extra * relief_scale * (1.0 - 0.6 * sun_mask), 0.0)


func _terrain_color(x: float, z: float, h: float, slope: float) -> Color:
	var n1 := _rolling_noise.get_noise_2d(x * 1.7 + 11.0, z * 1.7 + 5.0)
	var n2 := _drift_noise.get_noise_2d(x * 1.3 + 3.0, z * 1.3 + 9.0)
	var bright := clampf(0.86 + n1 * 0.16 + n2 * 0.08 - slope * 1.2, 0.46, 1.0)
	var valley := clampf(0.26 - h * 0.025 + n2 * 0.14, 0.0, 0.4)
	# Blau = Hangneigung (0 flach .. 1 steil): der Schnee-Shader setzt steile Hänge als Fels.
	return Color(bright, valley, clampf(slope, 0.0, 1.0), 1.0)


func _build_terrain() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/hoth_snow.gdshader")
	var mesh := HothGeometry.build_heightfield(X_MIN, X_MAX, Z_MIN, Z_MAX, GRID_X, GRID_Z, Callable(self, "_height_for_mesh"), Callable(self, "_color_for_mesh"))
	mesh.surface_set_material(0, material)
	var mi := MeshInstance3D.new()
	mi.name = "SnowTerrain"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)


func _height_for_mesh(x: float, z: float) -> float:
	return height_at(x, z)


func _color_for_mesh(x: float, z: float, h: float, slope: float) -> Color:
	return _terrain_color(x, z, h, slope)


func _build_mountain_ring() -> void:
	var st := HothGeometry.begin()
	var segments := 160
	var radii: Array[float] = [86.0, 122.0, 158.0, 205.0, 268.0, 350.0, 470.0, 640.0, 860.0]
	var base_heights: Array[float] = [-12.0, 2.0, 11.0, 20.0, 27.0, 20.0, 24.0, 17.0, 4.0]
	# Gebirgspass, in dem die sichtbare Sonne über dem Sattel steht (Azimut wie in
	# height_at, vom Blickpunkt der Standardkamera aus gemessen).
	var pass_saddle: Array[float] = [-8.0, 0.5, 5.0, 13.5, 22.0, 14.0, 9.0, 4.5, 1.0]
	# Stützpunkte [Zeile][Spalte]
	var pts: Array = []
	var cols: Array = []
	for row in radii.size():
		var row_pts: Array[Vector3] = []
		var row_cols: Array[Color] = []
		var radius: float = radii[row]
		for s in segments:
			var angle := TAU * float(s) / float(segments)
			var dx := cos(angle)
			var dz := sin(angle)
			# Nahtloser Ridged-Noise entlang des Kreises + Richtungsbias (Norden/Westen höher).
			var ridge := _ridge_noise.get_noise_2d(BASIN_CENTER.x + dx * 300.0, BASIN_CENTER.y + dz * 300.0)
			var ridge_f := clampf(0.72 + ridge * 0.62 + 0.16 * sin(angle * 5.0 + 1.3) + 0.1 * sin(angle * 11.0 + 0.4), 0.35, 1.6)
			var bias := 1.0 + 0.30 * maxf(0.0, -dz) + 0.14 * maxf(0.0, -dx) - 0.12 * maxf(0.0, dz)
			var base_h: float = base_heights[row]
			var y := base_h * ridge_f * bias
			if row >= 2 and row <= 6:
				y += _drift_noise.get_noise_2d(BASIN_CENTER.x + dx * radius * 0.6, BASIN_CENTER.y + dz * radius * 0.6) * 9.0
			var px := BASIN_CENTER.x + dx * radius
			var pz := BASIN_CENTER.y + dz * radius
			# Sanfte Senke um die Sonnenrichtung: hohe Gipfel links und rechts, flacher Sattel in der Mitte.
			var az := atan2(px - SUN_VIEW_REF.x, -(pz - SUN_VIEW_REF.y))
			var az_diff := wrapf(az - SUN_AZIMUTH, -PI, PI)
			var g := az_diff / SUN_PASS_WIDTH
			var pass_mask := exp(-g * g)
			if pass_mask > 0.001:
				var saddle: float = pass_saddle[row]
				var saddle_y := saddle + (saddle + 12.0) * 0.10 * sin(az_diff * 24.0 + float(row) * 1.4)
				y = lerpf(y, saddle_y, pass_mask * 0.95)
			row_pts.append(Vector3(px, y, pz))
			var bright := clampf(0.86 - (y / 95.0) * 0.14 + _drift_noise.get_noise_2d(px * 1.4, pz * 1.4) * 0.18, 0.60, 1.0)
			var col := Color(0.48, 0.62, 0.88).lerp(Color(0.28, 0.42, 0.74), clampf(0.40 - y / 130.0, 0.0, 0.45))
			col = col.lerp(Color(0.86, 0.92, 0.99), clampf((y - 16.0) / 46.0, 0.0, 1.0) * bright)
			row_cols.append(col)
		pts.append(row_pts)
		cols.append(row_cols)
	for row in radii.size() - 1:
		for s in segments:
			var s2 := (s + 1) % segments
			var p00: Vector3 = pts[row][s]
			var p01: Vector3 = pts[row][s2]
			var p10: Vector3 = pts[row + 1][s]
			var p11: Vector3 = pts[row + 1][s2]
			var c00: Color = cols[row][s]
			var c01: Color = cols[row][s2]
			var c10: Color = cols[row + 1][s]
			var c11: Color = cols[row + 1][s2]
			# Flächennormale mit positiver Y-Komponente (sichtbare Himmelsseite).
			var n1 := (p10 - p00).cross(p11 - p00)
			if n1.y < 0.0:
				n1 = -n1
			if n1.length_squared() > 0.000001:
				n1 = n1.normalized()
			var n2 := (p10 - p11).cross(p01 - p11)
			if n2.y < 0.0:
				n2 = -n2
			if n2.length_squared() > 0.000001:
				n2 = n2.normalized()
			var avg1 := Color((c00.r + c10.r + c11.r) / 3.0, (c00.g + c10.g + c11.g) / 3.0, (c00.b + c10.b + c11.b) / 3.0, 1.0)
			var avg2 := Color((c00.r + c11.r + c01.r) / 3.0, (c00.g + c11.g + c01.g) / 3.0, (c00.b + c11.b + c01.b) / 3.0, 1.0)
			# Flache Normale je Dreieck für die typische Facettenoptik der Eisberge.
			HothGeometry.add_tri(st, p00, p10, p11, avg1, n1)
			HothGeometry.add_tri(st, p00, p11, p01, avg2, n2)
	var material := SurfaceLibrary.create("mountain")
	var mesh := HothGeometry.commit(st, material)
	var mi := MeshInstance3D.new()
	mi.name = "MountainRing"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_drifts() -> void:
	_rng.seed = 77123
	# Low-Poly-Schneewehen als kantige Dünenrücken aus eigener Geometrie (vier
	# Querschnitte, spitz auslaufende Enden, Grat mit Vertexfarben) statt eines
	# Standard-Primitivs oder weicher Kugeln.
	var drift_mesh := HothGeometry.build_snow_drift_mesh()
	drift_mesh.surface_set_material(0, SurfaceLibrary.create("snow_lp", {
		"use_vertex_color": true, "vertex_color_srgb": false, "world_space": true,
		"base_color": Color.WHITE, "self_light": 0.05, "sparkle": 0.18,
		"facet_tint": 0.18, "facet_edge": 0.22, "micro_amount": 0.02,
	}))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = drift_mesh
	var transforms: Array[Transform3D] = []
	var attempts := 0
	while transforms.size() < 40 and attempts < 900:
		attempts += 1
		var x := _rng.randf_range(-70.0, 80.0)
		var z := _rng.randf_range(-72.0, 62.0)
		# Nah am Spielfeld übernehmen die ins Höhenfeld modellierten Verwehungen;
		# die Instanzen liegen nur im weiteren Umland.
		var ddx := maxf(maxf(FLAT_MIN_X - x, x - FLAT_MAX_X), 0.0)
		var ddz := maxf(maxf(FLAT_MIN_Z - z, z - FLAT_MAX_Z), 0.0)
		if sqrt(ddx * ddx + ddz * ddz) < 22.0:
			continue
		# Der Südstreifen vor dem Spielfeld ist die Kameralinie: dort würden die
		# Wehen als große helle Flächen zwischen Kamera und Gefecht liegen.
		if z > 16.0 and x > -42.0 and x < 42.0:
			continue
		var y := height_at(x, z)
		# Langgestreckte, flache Windwehen (Längsachse entlang der Windrichtung).
		var sx := _rng.randf_range(2.2, 4.4)
		var sy := _rng.randf_range(0.34, 0.58)
		var sz := _rng.randf_range(1.0, 1.9)
		var yaw := _rng.randf_range(-0.55, 0.65) + PI * 0.5
		var basis := Basis(Vector3.UP, yaw).scaled(Vector3(sx, sy, sz))
		transforms.append(Transform3D(basis, Vector3(x, y - 0.10, z)))
	# Ein paar markante Verwehungen weiter draußen auf den Hängen.
	var edge_positions: Array[Vector3] = [
		Vector3(-34.0, 0.0, -24.0), Vector3(-36.0, 0.0, 6.0), Vector3(-34.0, 0.0, 22.0),
		Vector3(38.0, 0.0, 10.0), Vector3(38.0, 0.0, -12.0), Vector3(40.0, 0.0, 24.0),
		Vector3(16.0, 0.0, -26.0), Vector3(-12.0, 0.0, -26.0),
	]
	for p in edge_positions:
		var sx2 := _rng.randf_range(2.4, 3.8)
		var sy2 := _rng.randf_range(0.42, 0.68)
		var sz2 := _rng.randf_range(1.1, 1.8)
		var b := Basis(Vector3.UP, _rng.randf_range(-0.4, 0.5) + PI * 0.5).scaled(Vector3(sx2, sy2, sz2))
		transforms.append(Transform3D(b, Vector3(p.x, height_at(p.x, p.z) - 0.12, p.z)))
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	_drift_instance_count = transforms.size()
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "SnowDrifts"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mmi.visibility_range_end = 170.0
	mmi.visibility_range_end_margin = 20.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(mmi)


# --- Eigene Low-Poly-Fels- und Eismodelle ----------------------------------

const ROCK_T := 1.6180339887
const ROCK_VERTS: Array[Vector3] = [
	Vector3(-1, ROCK_T, 0), Vector3(1, ROCK_T, 0), Vector3(-1, -ROCK_T, 0), Vector3(1, -ROCK_T, 0),
	Vector3(0, -1, ROCK_T), Vector3(0, 1, ROCK_T), Vector3(0, -1, -ROCK_T), Vector3(0, 1, -ROCK_T),
	Vector3(ROCK_T, 0, -1), Vector3(ROCK_T, 0, 1), Vector3(-ROCK_T, 0, -1), Vector3(-ROCK_T, 0, 1),
]
const ROCK_FACES: Array[int] = [
	0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11,
	1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
	3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9,
	4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1,
]


func _rock_hash(p: Vector3) -> float:
	return fposmod(sin(p.dot(Vector3(127.1, 311.7, 74.7))) * 43758.5453, 1.0)


func _rock_point(dir: Vector3, variation: float) -> Vector3:
	var ph := variation * 2.31
	var bump := 1.0 + 0.20 * sin(dir.x * 3.4 + ph) * sin(dir.z * 3.1 + ph * 1.6) + 0.15 * sin(dir.y * 4.1 + dir.x * 2.3 + ph * 0.7)
	bump += 0.08 * sin(dir.z * 6.3 + ph * 2.2)
	var p := dir * bump
	p.y = p.y * 0.74 + 0.18
	p.x *= 1.12
	p.z *= 1.05
	if p.y < -0.35:
		p.y = -0.35
	return p


## Detaillierter Low-Poly-Schneefelsen: Ikosaeder mit 1× Unterteilung (80 harte
## Dreiecksflächen), unregelmäßig verschoben, mit klaren Gesteinsflächen und
## Schneekappen auf den oberen Facetten (Grundradius 1, Höhe ca. 1,5).
func _build_rock_mesh(variation: float) -> ArrayMesh:
	var st := HothGeometry.begin()
	# 20 Ikosaeder-Flächen, jede in vier kleinere Facetten geteilt (80 Dreiecke).
	var rock_dark := Color(0.22, 0.31, 0.46)
	var rock_mid := Color(0.36, 0.47, 0.63)
	var rock_light := Color(0.52, 0.64, 0.80)
	var snow_a := Color(0.74, 0.82, 0.93)
	var snow_b := Color(0.88, 0.93, 0.99)
	for f in range(0, ROCK_FACES.size(), 3):
		var ia := ROCK_FACES[f]
		var ib := ROCK_FACES[f + 1]
		var ic := ROCK_FACES[f + 2]
		var a: Vector3 = ROCK_VERTS[ia].normalized()
		var b: Vector3 = ROCK_VERTS[ib].normalized()
		var c: Vector3 = ROCK_VERTS[ic].normalized()
		var ab := ((a + b) * 0.5).normalized()
		var bc := ((b + c) * 0.5).normalized()
		var ca := ((c + a) * 0.5).normalized()
		var tris: Array = [[a, ab, ca], [ab, b, bc], [ca, bc, c], [ab, bc, ca]]
		for tri in tris:
			var da: Vector3 = tri[0]
			var db: Vector3 = tri[1]
			var dc: Vector3 = tri[2]
			var va := _rock_point(da, variation)
			var vb := _rock_point(db, variation)
			var vc := _rock_point(dc, variation)
			var centroid := (va + vb + vc) / 3.0
			var cross := (vb - va).cross(vc - va)
			var hval := _rock_hash(centroid * 9.0 + Vector3(variation, 1.3, 4.1))
			if cross.length_squared() < 0.0000001:
				continue
			var n := cross.normalized()
			if n.dot(centroid) < 0.0:
				n = -n
			var col: Color
			# Klare Schneekappen auf steilen oberen Facetten, klare Gesteinsflächen darunter.
			if n.y > 0.52 + (hval - 0.5) * 0.20 and centroid.y > 0.25:
				col = snow_a.lerp(snow_b, hval)
			else:
				var rock_t := clampf(hval * 0.62 + maxf(0.0, n.y) * 0.30 + (centroid.y + 0.3) * 0.15, 0.0, 1.0)
				if rock_t < 0.42:
					col = rock_dark.lerp(rock_mid, rock_t / 0.42)
				else:
					col = rock_mid.lerp(rock_light, (rock_t - 0.42) / 0.58)
			HothGeometry.add_tri(st, va, vb, vc, col, n)
	return HothGeometry.commit(st)


## Facettierter Eissplitter (Grundradius 1, Höhe 3,5): sieben unregelmäßige
## Seiten, vier Höhenstufen mit versetzten Kanten und klarer Spitze.
## Vertex-Alpha = Höhenanteil für das Eis-Shader.
func _build_ice_shard_mesh() -> ArrayMesh:
	var st := HothGeometry.begin()
	var sides := 7
	var levels_y: Array[float] = [-0.5, 0.72, 1.80, 2.68, 3.5]
	var radii: Array[float] = [1.0, 0.88, 0.62, 0.36, 0.0]
	var heights: Array[float] = [0.0, 0.30, 0.56, 0.80, 1.0]
	var cols: Array[Color] = [
		Color(0.18, 0.40, 0.78), Color(0.30, 0.56, 0.90), Color(0.46, 0.72, 0.97),
		Color(0.64, 0.85, 1.0), Color(0.84, 0.94, 1.0),
	]
	var rings: Array = []
	for l in levels_y.size() - 1:
		var ring: Array[Vector3] = []
		var twist := float(l) * 0.24
		for s in sides:
			var a := 0.35 + TAU * float(s) / float(sides) + twist
			var rr: float = radii[l] * (1.0 + 0.14 * sin(float(s) * 2.3 + float(l) * 1.7))
			ring.append(Vector3(cos(a) * rr * 1.08, levels_y[l], sin(a) * rr * 0.92))
		rings.append(ring)
	var apex := Vector3(0.20, levels_y[levels_y.size() - 1], 0.05)
	for l in levels_y.size() - 1:
		var r0: Array = rings[l]
		var t0: float = heights[l]
		var t1: float = heights[l + 1]
		var k0: Color = cols[l]
		var k1: Color = cols[l + 1]
		for s in sides:
			var s2 := (s + 1) % sides
			var p00: Vector3 = r0[s]
			var p01: Vector3 = r0[s2]
			var outward := Vector3(p00.x + p01.x, 0.25, p00.z + p01.z).normalized()
			var c00 := Color(k0.r, k0.g, k0.b, t0)
			var c01 := Color(k0.r, k0.g, k0.b, t0)
			if l == levels_y.size() - 2:
				HothGeometry.add_tri_verts(st, [
					[p00, Vector3.UP, c00, Vector2.ZERO], [p01, Vector3.UP, c01, Vector2.ZERO],
					[apex, Vector3.UP, Color(k1.r, k1.g, k1.b, t1), Vector2.ZERO]], outward)
			else:
				var r1: Array = rings[l + 1]
				var p10: Vector3 = r1[s]
				var p11: Vector3 = r1[s2]
				var c10 := Color(k1.r, k1.g, k1.b, t1)
				var c11 := Color(k1.r, k1.g, k1.b, t1)
				HothGeometry.add_tri_verts(st, [
					[p00, Vector3.UP, c00, Vector2.ZERO], [p01, Vector3.UP, c01, Vector2.ZERO],
					[p11, Vector3.UP, c11, Vector2.ZERO]], outward)
				HothGeometry.add_tri_verts(st, [
					[p00, Vector3.UP, c00, Vector2.ZERO], [p11, Vector3.UP, c11, Vector2.ZERO],
					[p10, Vector3.UP, c10, Vector2.ZERO]], outward)
	return HothGeometry.commit(st)


func _build_rocks() -> void:
	_rng.seed = 55101
	var material := SurfaceLibrary.create("rock")
	var mesh := _build_rock_mesh(0.37)
	mesh.surface_set_material(0, material)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	var transforms: Array[Transform3D] = []
	var attempts := 0
	while transforms.size() < 54 and attempts < 900:
		attempts += 1
		var angle := _rng.randf_range(0.0, TAU)
		var radius := _rng.randf_range(24.0, 74.0)
		var x := BASIN_CENTER.x + cos(angle) * radius
		var z := BASIN_CENTER.y + sin(angle) * radius * 0.85
		if x > FLAT_MIN_X - 2.5 and x < FLAT_MAX_X + 2.5 and z > FLAT_MIN_Z - 2.5 and z < FLAT_MAX_Z + 2.5:
			continue
		if x < X_MIN + 6.0 or x > X_MAX - 6.0 or z < Z_MIN + 6.0 or z > Z_MAX - 6.0:
			continue
		var y := height_at(x, z)
		var sc := _rng.randf_range(0.7, 2.7)
		if radius < 34.0:
			sc = _rng.randf_range(0.55, 1.3)
		var b := Basis(Vector3.UP, _rng.randf_range(0.0, TAU))
		b = b.rotated(Vector3.RIGHT, _rng.randf_range(-0.16, 0.16))
		b = b.scaled(Vector3(sc * _rng.randf_range(0.85, 1.25), sc * _rng.randf_range(0.62, 1.05), sc * _rng.randf_range(0.85, 1.2)))
		transforms.append(Transform3D(b, Vector3(x, y - 0.16 * sc, z)))
	# Ein paar kleinere Felsen als Blickfang am Rand des Spielfelds.
	var near: Array[Vector2] = [
		Vector2(-22.0, -2.5), Vector2(-22.6, 5.2), Vector2(-8.0, 17.6), Vector2(4.5, -17.8),
		Vector2(18.5, -17.6), Vector2(30.0, 5.0), Vector2(30.2, -9.5), Vector2(14.0, 17.8), Vector2(-15.5, -17.4),
	]
	for p in near:
		var sc2 := _rng.randf_range(0.62, 1.15)
		var b2 := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(sc2 * 1.1, sc2 * 0.8, sc2))
		transforms.append(Transform3D(b2, Vector3(p.x, height_at(p.x, p.y) - 0.14 * sc2, p.y)))
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	_rock_instance_count = transforms.size()
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "SnowRocks"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mmi.visibility_range_end = 190.0
	mmi.visibility_range_end_margin = 25.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(mmi)


func _build_ice_clusters() -> void:
	_rng.seed = 88031
	var ice_mat := ShaderMaterial.new()
	ice_mat.shader = preload("res://shaders/hoth_ice.gdshader")
	var shard := _build_ice_shard_mesh()
	shard.surface_set_material(0, ice_mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = shard
	var transforms: Array[Transform3D] = []
	for center in ICE_CLUSTERS:
		var base_y := height_at(center.x, center.y)
		# Hauptsplitter: hoch, leicht geneigt, unterschiedlich gedreht.
		var main_h := _rng.randf_range(2.0, 3.7)
		var main_r := _rng.randf_range(0.56, 0.95)
		var main_b := Basis(Vector3.UP, _rng.randf_range(0.0, TAU))
		main_b = main_b.rotated(Vector3.RIGHT, _rng.randf_range(-0.16, 0.16))
		main_b = main_b.rotated(Vector3.FORWARD, _rng.randf_range(-0.18, 0.18))
		main_b = main_b.scaled(Vector3(main_r, main_h / 3.5, main_r * _rng.randf_range(0.85, 1.1)))
		transforms.append(Transform3D(main_b, Vector3(center.x, base_y - 0.2, center.y)))
		var extras := _rng.randi_range(3, 5)
		for k in extras:
			var ang := _rng.randf_range(0.0, TAU)
			var off := _rng.randf_range(0.7, 2.3)
			var ex := center.x + cos(ang) * off
			var ez := center.y + sin(ang) * off
			var ey := height_at(ex, ez)
			var hh := _rng.randf_range(0.9, 2.2) * (0.75 if k > 1 else 1.0)
			var rr := _rng.randf_range(0.30, 0.58) * (0.8 if k > 1 else 1.0)
			var b := Basis(Vector3.UP, _rng.randf_range(0.0, TAU))
			b = b.rotated(Vector3.RIGHT, _rng.randf_range(-0.42, 0.42))
			b = b.rotated(Vector3.FORWARD, _rng.randf_range(-0.42, 0.42))
			b = b.scaled(Vector3(rr, hh / 3.5, rr))
			transforms.append(Transform3D(b, Vector3(ex, ey - 0.2, ez)))
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	_shard_instance_count = transforms.size()
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "IceClusters"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mmi.visibility_range_end = 210.0
	mmi.visibility_range_end_margin = 30.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(mmi)


func get_drift_instance_count() -> int:
	return _drift_instance_count


func get_rock_instance_count() -> int:
	return _rock_instance_count


func get_shard_instance_count() -> int:
	return _shard_instance_count
