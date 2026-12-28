class_name EscortShip
extends Node3D
const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
## Kleine Begleitschiffe für den Weltraum-Hauptbildschirm (prozedurale Low-Poly-Silhouetten):
## "consular" = Fregatte der Consular-Klasse (Republik): langer, schlanker Rumpf mit
## zwei Bug-Gabeln, Brückenturm, roten Markierungen und drei Triebwerken.
## "gozanti" = Gozanti-Kreuzer (Imperium): kompakter Keilrumpf mit vier großen
## Zylindertriebwerken an Pylonen, Brückenrücken, zwei ventralen Andockklammern.
## Mit is_damaged = true bekommt der Rumpf eine verrußte Hülle (für das abstürzende Schiff).
## Lokale Achsen wie bei den Großschiffen: Nase +X, Breite entlang Z, Oben +Y.

var kind: String = "consular"
var damaged: bool = false
var _built: bool = false
var _hull_mat: ShaderMaterial
var _stripe_mat: ShaderMaterial
var _glow_mat: StandardMaterial3D
var _engine_mat: StandardMaterial3D
var _engine_halo_mat: StandardMaterial3D
var _engine_plume_mat: StandardMaterial3D
var _rear_local := Vector3(-32.0, 0.0, 0.0)
var _length := 66.0
var _engine_count := 0


func _ready() -> void:
	if not _built:
		setup(kind, damaged)


func setup(ship_kind: String, is_damaged: bool = false) -> void:
	if _built:
		return
	kind = "gozanti" if ship_kind == "gozanti" else "consular"
	damaged = is_damaged
	_build_materials()
	if kind == "gozanti":
		_length = 46.0
		_rear_local = Vector3(-23.0, 0.0, 0.0)
		_build_gozanti()
	else:
		_length = 68.0
		_rear_local = Vector3(-33.0, 0.0, 0.0)
		_build_consular()
	_built = true


func _build_materials() -> void:
	if kind == "gozanti":
		_hull_mat = SurfaceLibrary.create("hull_sd_lp", {
			"base_color": Color(0.60, 0.63, 0.68), "grime": 0.14,
		}, true)
		_stripe_mat = SurfaceLibrary.create("hull_stripe_lp", {}, true)
	else:
		_hull_mat = SurfaceLibrary.create("hull_venator_lp", {
			"base_color": Color(0.68, 0.70, 0.74), "grime": 0.12,
		}, true)
		_stripe_mat = SurfaceLibrary.create("hull_stripe_lp", {}, true)
	if damaged:
		# Verrußte, dunklere Hülle für das abstürzende Schiff.
		_hull_mat.set_shader_parameter("base_color", Color(0.60, 0.57, 0.56))
		_hull_mat.set_shader_parameter("wear", 0.55)
		_hull_mat.set_shader_parameter("grime", 0.64)
		_hull_mat.set_shader_parameter("frost", 0.0)
		_stripe_mat.set_shader_parameter("grime", 0.60)
		_stripe_mat.set_shader_parameter("base_color", Color(0.72, 0.58, 0.52))

	_glow_mat = StandardMaterial3D.new()
	_glow_mat.albedo_color = Color(1.0, 0.86, 0.66)
	_glow_mat.emission_enabled = true
	_glow_mat.emission = Color(1.0, 0.82, 0.58)
	_glow_mat.emission_energy_multiplier = 1.35
	_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_mat.disable_fog = true

	_engine_mat = StandardMaterial3D.new()
	if damaged:
		_engine_mat.albedo_color = Color(1.0, 0.62, 0.34)
		_engine_mat.emission_enabled = true
		_engine_mat.emission = Color(1.0, 0.48, 0.20)
		_engine_mat.emission_energy_multiplier = 3.6
	else:
		_engine_mat.albedo_color = Color(0.78, 0.91, 1.0)
		_engine_mat.emission_enabled = true
		_engine_mat.emission = Color(0.60, 0.82, 1.0)
		_engine_mat.emission_energy_multiplier = 3.3
	_engine_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_engine_mat.disable_fog = true

	_engine_halo_mat = StandardMaterial3D.new()
	_engine_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_engine_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_engine_halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_engine_halo_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_engine_halo_mat.albedo_color = Color(0.50, 0.72, 1.0, 0.34)
	_engine_halo_mat.emission_enabled = true
	_engine_halo_mat.emission = Color(0.42, 0.64, 1.0)
	_engine_halo_mat.emission_energy_multiplier = 1.5
	_engine_halo_mat.disable_fog = true

	_engine_plume_mat = StandardMaterial3D.new()
	_engine_plume_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_engine_plume_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_engine_plume_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_engine_plume_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_engine_plume_mat.albedo_color = Color(0.42, 0.66, 1.0, 0.40)
	_engine_plume_mat.emission_enabled = true
	_engine_plume_mat.emission = Color(0.36, 0.58, 1.0)
	_engine_plume_mat.emission_energy_multiplier = 1.7
	_engine_plume_mat.disable_fog = true


## Verjüngter Keilkörper entlang X (Wurzel x0, Spitze x1) mit rechteckigem Querschnitt.
static func _wedge(st: SurfaceTool, x0: float, x1: float, y0: float, z0: float, hw0: float, hh0: float, y1: float, z1: float, hw1: float, hh1: float, col_top: Color, col_side: Color, col_bot: Color, cap_front: bool = true, cap_back: bool = true) -> void:
	var r_lo_l := Vector3(x0, y0 - hh0, z0 - hw0)
	var r_lo_r := Vector3(x0, y0 - hh0, z0 + hw0)
	var r_hi_l := Vector3(x0, y0 + hh0, z0 - hw0)
	var r_hi_r := Vector3(x0, y0 + hh0, z0 + hw0)
	var t_lo_l := Vector3(x1, y1 - hh1, z1 - hw1)
	var t_lo_r := Vector3(x1, y1 - hh1, z1 + hw1)
	var t_hi_l := Vector3(x1, y1 + hh1, z1 - hw1)
	var t_hi_r := Vector3(x1, y1 + hh1, z1 + hw1)
	HothGeometry.add_quad(st, r_hi_l, r_hi_r, t_hi_r, t_hi_l, col_top, Vector3(0.0, 1.0, 0.0))
	HothGeometry.add_quad(st, r_lo_l, t_lo_l, t_lo_r, r_lo_r, col_bot, Vector3(0.0, -1.0, 0.0))
	HothGeometry.add_quad(st, r_lo_l, r_hi_l, t_hi_l, t_lo_l, col_side, Vector3(0.0, 0.0, -1.0))
	HothGeometry.add_quad(st, r_lo_r, t_lo_r, t_hi_r, r_hi_r, col_side, Vector3(0.0, 0.0, 1.0))
	if cap_front:
		HothGeometry.add_quad(st, t_lo_l, t_hi_l, t_hi_r, t_lo_r, col_side, Vector3(1.0, 0.0, 0.0))
	if cap_back:
		HothGeometry.add_quad(st, r_lo_l, r_lo_r, r_hi_r, r_hi_l, col_side, Vector3(-1.0, 0.0, 0.0))


func _finish_mesh(st: SurfaceTool, mesh_name: String, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = mesh_name
	mi.mesh = HothGeometry.commit(st, mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Triebwerk hinzufügen: Leuchtkern, Leuchthof und Fahne landen im Knoten "Engines".
func _add_engine(root: Node3D, glow_mesh: Mesh, pos: Vector3, glow_scale: Vector3, halo_scale: Vector3, plume_pos: Vector3, plume_scale: Vector3) -> void:
	var idx := _engine_count
	_engine_count += 1
	var glow := MeshInstance3D.new()
	glow.name = "EngineGlow%d" % idx
	glow.mesh = glow_mesh
	glow.material_override = _engine_mat
	glow.position = pos
	glow.scale = glow_scale
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(glow)
	var halo := MeshInstance3D.new()
	halo.name = "EngineHalo%d" % idx
	halo.mesh = glow_mesh
	halo.material_override = _engine_halo_mat
	halo.position = pos + Vector3(-1.2, 0.0, 0.0)
	halo.scale = halo_scale
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(halo)
	var plume := MeshInstance3D.new()
	plume.name = "EnginePlume%d" % idx
	plume.mesh = glow_mesh
	plume.material_override = _engine_plume_mat
	plume.position = plume_pos
	plume.scale = plume_scale
	plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(plume)


# --- Consular-Klasse (Republik) ------------------------------------------------

func _consular_top_at(x: float) -> float:
	# Oberkante des Rumpfs entlang X (Stützstellen wie in _build_consular).
	var pts: Array = [[-31.0, 3.4], [-22.0, 4.2], [-6.0, 4.4], [8.0, 3.6], [17.0, 2.8], [23.0, 2.4]]
	for i in pts.size() - 1:
		var xa: float = pts[i][0]
		var xb: float = pts[i + 1][0]
		if x <= xb or i == pts.size() - 2:
			var t := clampf((x - xa) / (xb - xa), 0.0, 1.0)
			return lerpf(float(pts[i][1]), float(pts[i + 1][1]), t)
	return 2.4


func _build_consular() -> void:
	var st := HothGeometry.begin()
	var top_light := Color(0.88, 0.90, 0.93)
	var top_mid := Color(0.76, 0.79, 0.85)
	var top_dark := Color(0.60, 0.64, 0.72)
	var side_col := Color(0.52, 0.57, 0.66)
	var belt_col := Color(0.38, 0.43, 0.53)
	var bottom_col := Color(0.27, 0.31, 0.40)
	var dark := Color(0.14, 0.17, 0.24)
	var deep := Color(0.09, 0.11, 0.16)
	var axis_x := Basis(Vector3(0.0, 0.0, 1.0), -PI * 0.5)

	# --- Rumpf: sechs Stationen vom Heck zur Nase (Facettenkeile) -------------------
	var stations: Array = [
		[-31.0, 6.2, 3.4], [-22.0, 7.2, 4.2], [-6.0, 7.4, 4.4],
		[8.0, 5.8, 3.6], [17.0, 4.2, 2.8], [23.0, 3.6, 2.4],
	]
	for i in stations.size() - 1:
		var a: Array = stations[i]
		var b: Array = stations[i + 1]
		var col_top := top_light.lerp(top_mid, float(i) / 5.0)
		if i % 2 == 1:
			col_top = col_top.lerp(top_dark, 0.30)
		var col_side := side_col if i % 2 == 0 else belt_col.lerp(side_col, 0.5)
		var col_bot := bottom_col if i % 2 == 0 else bottom_col.lerp(belt_col, 0.45)
		_wedge(st, float(a[0]), float(b[0]), 0.0, 0.0, float(a[1]), float(a[2]), 0.0, 0.0, float(b[1]), float(b[2]), col_top, col_side, col_bot, i == stations.size() - 2, i == 0)

	# --- Rückgrat und Brückenturm ---------------------------------------------------
	StarDestroyer._add_beveled_box(st, Vector3(-9.0, 4.85, 0.0), Vector3(32.0, 1.9, 5.8), top_light, Basis.IDENTITY, 0.22)
	StarDestroyer._add_beveled_box(st, Vector3(12.0, 3.9, 0.0), Vector3(10.0, 1.2, 4.4), top_mid, Basis.IDENTITY, 0.24)
	# Brückenturm: zwei gestufte Facettenstümpfe mit dunklem Fensterband.
	StarDestroyer._add_frustum(st, -12.0, 5.3, 0.0, 14.5, 7.2, 9.6, 5.2, 3.6, top_mid, top_light)
	StarDestroyer._add_frustum(st, -13.2, 8.8, 0.0, 8.0, 4.8, 6.2, 3.8, 1.5, top_light, top_light)
	StarDestroyer._add_frustum(st, -13.2, 10.3, 0.0, 6.2, 3.8, 4.8, 2.8, 0.8, top_mid, top_dark)
	HothGeometry.add_box(st, Vector3(-10.15, 9.6, 0.0), Vector3(0.5, 1.15, 5.6), dark)
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(st, Vector3(-13.2, 9.6, float(side) * 3.15), Vector3(4.6, 0.95, 0.5), dark)
	# Antennenmast mit Querstäben und zwei kleinen Sensorzapfen.
	HothGeometry.add_cyl(st, Vector3(-14.6, 12.9, 0.0), 0.10, 0.36, 4.2, 6, top_mid)
	HothGeometry.add_box(st, Vector3(-14.6, 13.6, 0.0), Vector3(2.4, 0.18, 0.18), top_mid)
	HothGeometry.add_box(st, Vector3(-14.6, 14.5, 0.0), Vector3(1.6, 0.16, 0.16), top_mid)
	HothGeometry.add_icosphere(st, Vector3(-13.0, 11.35, 0.0), 0.9, top_light, 1)
	for side in [-1.0, 1.0]:
		HothGeometry.add_icosphere(st, Vector3(-24.5, 4.05, float(side) * 4.9), 0.85, top_light, 1)

	# --- Flankige Seitenwülste und erhabene Panzerplatten ---------------------------
	for side in [-1.0, 1.0]:
		var s: float = float(side)
		StarDestroyer._add_beveled_box(st, Vector3(-7.0, -0.4, s * 7.8), Vector3(22.0, 3.4, 2.4), top_mid, Basis.IDENTITY, 0.24)
		StarDestroyer._add_beveled_box(st, Vector3(4.0, -0.9, s * 7.5), Vector3(12.0, 2.0, 1.8), belt_col, Basis.IDENTITY, 0.24)
		# Erhabene Dachplatten links und rechts des Rückgrats.
		StarDestroyer._add_beveled_box(st, Vector3(-1.0, 4.65, s * 4.9), Vector3(15.0, 0.65, 2.4), top_light, Basis.IDENTITY, 0.28)
		StarDestroyer._add_beveled_box(st, Vector3(3.0, 3.85, s * 3.6), Vector3(9.0, 0.6, 2.0), top_mid, Basis.IDENTITY, 0.28)
	for k in 4:
		HothGeometry.add_cyl(st, Vector3(-15.0 + float(k) * 2.6, 4.55, 0.0), 0.34, 0.34, 0.6, 6, deep)

	# --- Bug-Gabel: zwei schlanke, verjüngte Klingen mit rotem Spitzenmantel ----------
	for side in [-1.0, 1.0]:
		var s2: float = float(side)
		_wedge(st, 19.0, 34.6, -0.4, s2 * 3.3, 1.55, 1.65, -0.7, s2 * 3.0, 0.48, 0.40, top_light, side_col, bottom_col)
		_wedge(st, 31.6, 35.2, -0.68, s2 * 3.02, 0.72, 0.66, -0.76, s2 * 2.98, 0.30, 0.26, top_light, top_light, top_light)
		StarDestroyer._add_beveled_box(st, Vector3(21.4, -0.7, s2 * 3.4), Vector3(5.0, 2.2, 2.2), top_mid, Basis.IDENTITY, 0.26)
		HothGeometry.add_box(st, Vector3(25.0, 1.28, s2 * 3.2), Vector3(8.0, 0.12, 0.5), top_light)

	# --- Kleine Zwillingstürme auf dem Rücken ---------------------------------------
	for def in [[1.0, 5.9], [9.0, 5.4], [17.5, 4.9]]:
		var tx: float = float(def[0])
		var ty: float = _consular_top_at(tx) + 0.35
		HothGeometry.add_cyl(st, Vector3(tx, ty + 0.35, 0.0), 1.05, 1.35, 0.8, 8, belt_col)
		HothGeometry.add_cyl(st, Vector3(tx, ty + 0.95, 0.0), 0.68, 0.9, 0.6, 8, top_light)
		for b in [-1.0, 1.0]:
			HothGeometry.add_cyl(st, Vector3(tx + 1.35, ty + 0.95, float(b) * 0.38), 0.12, 0.19, 2.3, 6, dark, axis_x)

	# --- Heck: drei Düsenkränze -----------------------------------------------------
	var nozzles: Array = [[0.5, 0.0, 2.7], [0.0, -4.0, 2.05], [0.0, 4.0, 2.05]]
	for noz in nozzles:
		var ny: float = noz[0]
		var nz: float = noz[1]
		var nr: float = noz[2]
		HothGeometry.add_cyl(st, Vector3(-31.2, ny, nz), nr * 0.86, nr * 0.98, 3.4, 10, belt_col, axis_x)
		HothGeometry.add_cyl(st, Vector3(-32.4, ny, nz), nr * 0.74, nr * 0.86, 1.6, 10, dark, axis_x)
		HothGeometry.add_cyl(st, Vector3(-33.0, ny, nz), nr * 0.60, nr * 0.70, 0.7, 10, deep, axis_x)
	# Heckplatte und Kielschneide.
	StarDestroyer._add_beveled_box(st, Vector3(-29.0, -0.2, 0.0), Vector3(4.6, 8.6, 13.6), belt_col, Basis.IDENTITY, 0.22)
	_wedge(st, -27.0, -16.0, -4.6, 0.0, 1.3, 1.2, -4.2, 0.0, 0.6, 0.5, belt_col, belt_col, belt_col)
	_finish_mesh(st, "Hull", _hull_mat)

	# --- Rote Markierungen (Streifen auf den Flanken, Bugspitzen, Turmkanten) -------
	var sst := HothGeometry.begin()
	var red := Color(0.88, 0.24, 0.10)
	var orange := Color(0.94, 0.48, 0.18)
	for side in [-1.0, 1.0]:
		var s3: float = float(side)
		HothGeometry.add_box(sst, Vector3(-7.0, 0.9, s3 * 9.06), Vector3(18.0, 0.85, 0.22), red)
		HothGeometry.add_box(sst, Vector3(4.0, -0.2, s3 * 8.46), Vector3(9.0, 0.55, 0.18), orange)
		HothGeometry.add_box(sst, Vector3(-12.0, 9.62, s3 * 3.42), Vector3(4.4, 0.30, 0.12), red)
		# Schräge rote Streifen auf den Dachplatten.
		HothGeometry.add_box(sst, Vector3(-1.0, 5.0, s3 * 4.9), Vector3(4.2, 0.10, 1.5), red)
		HothGeometry.add_box(sst, Vector3(-19.0, 1.1, s3 * 6.55), Vector3(4.6, 0.75, 0.2), orange)
	HothGeometry.add_box(sst, Vector3(12.0, _consular_top_at(12.0) + 0.12, 0.0), Vector3(2.6, 0.10, 2.6), red)
	_finish_mesh(sst, "Stripes", _stripe_mat)

	# --- Fenster und Positionsleuchten ------------------------------------------------
	var gst := HothGeometry.begin()
	for side in [-1.0, 1.0]:
		var s4: float = float(side)
		var wx := -24.0
		while wx < 12.0:
			HothGeometry.add_box(gst, Vector3(wx, -1.6 + 0.9 * fposmod(wx, 3.0) / 3.0, s4 * 7.46), Vector3(2.2, 0.55, 0.24), Color.WHITE)
			wx += 5.2
		HothGeometry.add_box(gst, Vector3(-10.4, 5.75, s4 * 2.7), Vector3(1.6, 0.35, 0.3), Color.WHITE)
		HothGeometry.add_box(gst, Vector3(-33.5, 1.2, s4 * 6.0), Vector3(0.5, 0.5, 0.5), Color.WHITE)
	for k in 5:
		HothGeometry.add_box(gst, Vector3(-12.6 + float(k) * 1.15, 9.6, 0.0), Vector3(0.62, 0.72, 0.2), Color.WHITE)
	HothGeometry.add_box(gst, Vector3(-14.7, 15.15, 0.0), Vector3(0.6, 0.6, 0.6), Color.WHITE)
	_finish_mesh(gst, "Windows", _glow_mat)

	# --- Triebwerke -------------------------------------------------------------------
	var engines := Node3D.new()
	engines.name = "Engines"
	add_child(engines)
	var glow_mesh := HothGeometry.build_icosphere_mesh(1.0, 2)
	var defs: Array = [[0.5, 0.0, 2.7], [0.0, -4.0, 2.05], [0.0, 4.0, 2.05]]
	for d in defs:
		var ey: float = d[0]
		var ez: float = d[1]
		var er: float = d[2]
		_add_engine(engines, glow_mesh, Vector3(-34.0, ey, ez), Vector3(0.60, er, er), Vector3(1.0, er * 1.50, er * 1.50), Vector3(-39.2, ey, ez), Vector3(3.6, er * 0.62, er * 0.62))


# --- Gozanti-Kreuzer (Imperium) ------------------------------------------------

func _build_gozanti() -> void:
	var st := HothGeometry.begin()
	var grey_light := Color(0.70, 0.73, 0.78)
	var grey_mid := Color(0.56, 0.60, 0.66)
	var grey_dark := Color(0.40, 0.44, 0.52)
	var panel := Color(0.28, 0.32, 0.40)
	var dark := Color(0.14, 0.17, 0.23)
	var deep := Color(0.08, 0.10, 0.15)
	var axis_x := Basis(Vector3(0.0, 0.0, 1.0), -PI * 0.5)

	# --- Kompakter Keilrumpf ---------------------------------------------------------
	var stations: Array = [
		[-18.0, 5.2, 3.0], [-9.0, 6.7, 4.2], [6.0, 6.6, 4.2], [14.0, 5.4, 3.4], [20.0, 4.2, 2.6],
	]
	for i in stations.size() - 1:
		var a: Array = stations[i]
		var b: Array = stations[i + 1]
		var col_top := grey_light.lerp(grey_mid, float(i) / 4.0)
		if i % 2 == 1:
			col_top = col_top.lerp(grey_dark, 0.35)
		var col_side := grey_mid if i % 2 == 0 else grey_dark
		var col_bot := panel if i % 2 == 0 else grey_dark.lerp(panel, 0.5)
		_wedge(st, float(a[0]), float(b[0]), 0.0, 0.0, float(a[1]), float(a[2]), 0.0, 0.0, float(b[1]), float(b[2]), col_top, col_side, col_bot, i == stations.size() - 2, i == 0)
	# Abgeschrägte Bugspitze.
	_wedge(st, 20.0, 23.2, -0.2, 0.0, 4.2, 2.6, -0.5, 0.0, 2.6, 1.5, grey_dark, panel, panel)

	# --- Vier große Zylindertriebwerke an Pylonen (oben/unten, links/rechts) --------
	var eng_pos: Array = [[4.85, -4.5], [4.85, 4.5], [-4.85, -4.5], [-4.85, 4.5]]
	for ep in eng_pos:
		var ey: float = ep[0]
		var ez: float = ep[1]
		var sy: float = signf(ey)
		# Pylon vom Rumpf zum Triebwerk.
		StarDestroyer._add_beveled_box(st, Vector3(-15.4, sy * 3.9, ez * 0.86), Vector3(10.5, 2.8, 2.6), grey_dark, Basis.IDENTITY, 0.26)
		# Triebwerksgehäuse mit zwei Ringen.
		HothGeometry.add_cyl(st, Vector3(-16.4, ey, ez), 1.86, 2.06, 12.6, 10, grey_mid, axis_x)
		HothGeometry.add_cyl(st, Vector3(-12.6, ey, ez), 2.22, 2.22, 0.9, 10, grey_dark, axis_x)
		HothGeometry.add_cyl(st, Vector3(-19.8, ey, ez), 2.22, 2.22, 0.9, 10, grey_dark, axis_x)
		HothGeometry.add_cyl(st, Vector3(-22.8, ey, ez), 1.68, 1.94, 2.0, 10, panel, axis_x)
		HothGeometry.add_cyl(st, Vector3(-23.6, ey, ez), 1.38, 1.56, 1.0, 10, deep, axis_x)
		# Kleine Kühlrippen auf dem Gehäuse.
		for k in 3:
			HothGeometry.add_box(st, Vector3(-16.4, ey + sy * 2.08, ez), Vector3(0.5, 0.22, 2.4), grey_dark)

	# --- Brückenrücken mit Kommandostand ---------------------------------------------
	StarDestroyer._add_beveled_box(st, Vector3(-3.0, 4.75, 0.0), Vector3(21.0, 1.6, 5.2), grey_mid, Basis.IDENTITY, 0.24)
	StarDestroyer._add_frustum(st, -8.0, 5.5, 0.0, 8.6, 5.0, 6.4, 3.8, 2.0, grey_mid, grey_light)
	StarDestroyer._add_frustum(st, -8.6, 7.5, 0.0, 5.6, 3.4, 4.6, 2.8, 1.0, grey_light, grey_dark)
	HothGeometry.add_box(st, Vector3(-5.15, 6.55, 0.0), Vector3(0.5, 0.95, 4.0), dark)
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(st, Vector3(-8.4, 6.55, float(side) * 2.28), Vector3(3.4, 0.8, 0.45), dark)
	# Antennenmast.
	HothGeometry.add_cyl(st, Vector3(-9.6, 9.85, 0.0), 0.09, 0.32, 3.7, 6, grey_mid)
	HothGeometry.add_box(st, Vector3(-9.6, 10.4, 0.0), Vector3(2.2, 0.16, 0.16), grey_mid)
	HothGeometry.add_box(st, Vector3(-9.6, 11.2, 0.0), Vector3(1.4, 0.14, 0.14), grey_mid)

	# --- Erhabene Panzerplatten, Lüftungsschlitze und Flankentaschen -----------------
	for side in [-1.0, 1.0]:
		var s: float = float(side)
		StarDestroyer._add_beveled_box(st, Vector3(2.5, 4.5, s * 3.4), Vector3(11.0, 0.7, 3.0), grey_light, Basis.IDENTITY, 0.28)
		StarDestroyer._add_beveled_box(st, Vector3(1.0, -0.3, s * 7.15), Vector3(11.5, 2.8, 1.8), grey_mid, Basis.IDENTITY, 0.26)
		StarDestroyer._add_beveled_box(st, Vector3(-6.5, -0.1, s * 7.0), Vector3(6.0, 2.2, 1.6), panel, Basis.IDENTITY, 0.26)
		for k in 3:
			HothGeometry.add_box(st, Vector3(8.0 + float(k) * 3.0, 3.25, s * 3.0), Vector3(1.6, 0.35, 2.0), deep)
		HothGeometry.add_box(st, Vector3(14.5, 1.5, s * 4.95), Vector3(4.2, 0.6, 0.4), deep)
	# Bug: Sensorblock und Andockring.
	StarDestroyer._add_beveled_box(st, Vector3(13.5, 3.55, 0.0), Vector3(6.5, 0.9, 4.2), grey_light, Basis.IDENTITY, 0.28)
	HothGeometry.add_icosphere(st, Vector3(18.4, 2.5, 0.0), 0.85, grey_dark, 1)

	# --- Zwei ventrale Andockklammern (charakteristische Gozanti-Silhouette) --------
	for cx in [-4.5, 5.5]:
		StarDestroyer._add_beveled_box(st, Vector3(cx, -5.9, 0.0), Vector3(2.4, 4.4, 2.4), grey_dark, Basis.IDENTITY, 0.26)
		StarDestroyer._add_beveled_box(st, Vector3(cx, -8.0, 0.0), Vector3(4.8, 1.6, 5.0), panel, Basis.IDENTITY, 0.26)
		for side in [-1.0, 1.0]:
			StarDestroyer._add_beveled_box(st, Vector3(cx, -9.0, float(side) * 1.75), Vector3(1.5, 1.5, 1.1), grey_mid, Basis.IDENTITY, 0.28)
		StarDestroyer._add_beveled_box(st, Vector3(cx, -8.0, 2.55), Vector3(3.8, 1.2, 0.5), grey_mid, Basis.IDENTITY, 0.28)
		StarDestroyer._add_beveled_box(st, Vector3(cx, -8.0, -2.55), Vector3(3.8, 1.2, 0.5), grey_mid, Basis.IDENTITY, 0.28)

	# --- Zwei kleine Zwillingstürme auf dem Bugrücken ---------------------------------
	for tx in [10.5, 16.0]:
		var ty := 3.5 if tx < 12.0 else 3.15
		HothGeometry.add_cyl(st, Vector3(tx, ty + 0.4, 0.0), 0.95, 1.2, 0.7, 8, panel)
		HothGeometry.add_cyl(st, Vector3(tx, ty + 0.95, 0.0), 0.6, 0.8, 0.55, 8, grey_light)
		for b in [-1.0, 1.0]:
			HothGeometry.add_cyl(st, Vector3(tx + 1.2, ty + 0.95, float(b) * 0.34), 0.11, 0.18, 2.1, 6, dark, axis_x)
	_finish_mesh(st, "Hull", _hull_mat)

	# --- Markierungen: dunkle Streifen und Gefahrenwinkel an den Triebwerken ---------
	var sst := HothGeometry.begin()
	var orange := Color(0.92, 0.46, 0.18)
	var red := Color(0.86, 0.24, 0.10)
	for side in [-1.0, 1.0]:
		var s2: float = float(side)
		HothGeometry.add_box(sst, Vector3(1.0, 1.9, s2 * 8.06), Vector3(7.0, 0.5, 0.16), orange)
		HothGeometry.add_box(sst, Vector3(1.0, -1.0, s2 * 8.06), Vector3(7.0, 0.5, 0.16), red)
		HothGeometry.add_box(sst, Vector3(2.5, 4.9, s2 * 3.4), Vector3(5.0, 0.10, 1.6), orange)
	HothGeometry.add_box(sst, Vector3(19.0, 3.62, 0.0), Vector3(3.6, 0.10, 3.2), red)
	_finish_mesh(sst, "Stripes", _stripe_mat)

	# --- Fenster, Andocklichter und Positionsleuchten ---------------------------------
	var gst := HothGeometry.begin()
	for side in [-1.0, 1.0]:
		var s3: float = float(side)
		HothGeometry.add_box(gst, Vector3(12.5, 2.15, s3 * 5.6), Vector3(2.6, 0.5, 0.35), Color.WHITE)
		HothGeometry.add_box(gst, Vector3(-4.5, -9.85, s3 * 1.75), Vector3(0.4, 0.3, 0.4), Color.WHITE)
		HothGeometry.add_box(gst, Vector3(-23.9, 0.0, s3 * 6.6), Vector3(0.5, 0.5, 0.5), Color.WHITE)
	for k in 4:
		HothGeometry.add_box(gst, Vector3(-5.35 + float(k) * 0.9, 6.55, 0.0), Vector3(0.5, 0.62, 0.2), Color.WHITE)
	HothGeometry.add_box(gst, Vector3(-9.7, 11.9, 0.0), Vector3(0.55, 0.55, 0.55), Color.WHITE)
	_finish_mesh(gst, "Windows", _glow_mat)

	# --- Triebwerke -------------------------------------------------------------------
	var engines := Node3D.new()
	engines.name = "Engines"
	add_child(engines)
	var glow_mesh := HothGeometry.build_icosphere_mesh(1.0, 2)
	for ep2 in eng_pos:
		var ey2: float = ep2[0]
		var ez2: float = ep2[1]
		_add_engine(engines, glow_mesh, Vector3(-24.4, ey2, ez2), Vector3(0.55, 1.55, 1.55), Vector3(0.95, 2.3, 2.3), Vector3(-29.0, ey2, ez2), Vector3(3.2, 0.9, 0.9))


# --- Abfragen -----------------------------------------------------------------

func get_kind() -> String:
	return kind


func get_length() -> float:
	return _length


func get_rear_local() -> Vector3:
	return _rear_local


func get_engine_count() -> int:
	return _engine_count
