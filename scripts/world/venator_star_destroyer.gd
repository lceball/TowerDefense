extends Node3D
const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
## Venator-Klasse Sternenzerstörer (Republik) als prozedurale Low-Poly-3D-Silhouette für
## den Weltraum-Hauptbildschirm: langer Keilrumpf mit geteiltem Bug, Bug-Gabel und
## offenem Flugdeck, abgeschrägten Terrassen, zwei facettierten Brückentürmen mit
## Antennen, roten Markierungen, Panzerplatten, Flanken-Pods, Fensterbändern, sechs
## facettierten Triebwerken mit Leuchthof und kleinen geparkten Jägern auf dem Deck.
## Lokale Achsen: Nase +X, Breite entlang Z, Oben +Y.

const LENGTH := 220.0
const HALF_WIDTH := 54.0
const BOW_MIN_WIDTH := 8.0
const BELT_DEPTH := 7.0
const KEEL_DEPTH := 16.0
const DECK_FLOOR := -4.2
const NOTCH_START := 28.0
const NOTCH_MAX_HALF := 5.6

var _hull_mat: ShaderMaterial
var _glow_mat: StandardMaterial3D
var _engine_mat: StandardMaterial3D
var _engine_halo_mat: StandardMaterial3D
var _engine_plume_mat: StandardMaterial3D
var _stripe_mat: ShaderMaterial


func _ready() -> void:
	_build()


func _half_width_at(x: float) -> float:
	return maxf(HALF_WIDTH * clampf((LENGTH * 0.5 - x) / LENGTH, 0.0, 1.0), BOW_MIN_WIDTH)


func _notch_half_at(x: float) -> float:
	if x <= NOTCH_START:
		return 0.0
	return clampf((x - NOTCH_START) / (LENGTH * 0.5 - NOTCH_START), 0.0, 1.0) * NOTCH_MAX_HALF


func _keel_at(x: float) -> float:
	return -KEEL_DEPTH * clampf((LENGTH * 0.5 - x) / LENGTH, 0.0, 1.0)


## Keilförmiger Körper entlang X (Wurzel bei x0, Spitze bei x1) mit rechteckigem
## Querschnitt, der sich zur Spitze verjüngt – für Bug-Gabeln und Klingen statt Quadern.
static func _add_wedge_x(st: SurfaceTool, x0: float, x1: float, y0: float, z0: float, hw0: float, hh0: float, y1: float, z1: float, hw1: float, hh1: float, col_top: Color, col_side: Color, col_bot: Color) -> void:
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
	HothGeometry.add_quad(st, t_lo_l, t_hi_l, t_hi_r, t_lo_r, col_side, Vector3(1.0, 0.0, 0.0))
	HothGeometry.add_quad(st, r_lo_l, r_lo_r, r_hi_r, r_hi_l, col_side, Vector3(-1.0, 0.0, 0.0))


func _build() -> void:
	# Rumpf und Markierungen mit Panzerplatten-Raster; ohne Dunst.
	_hull_mat = SurfaceLibrary.create("hull_venator_lp", {}, true)
	_stripe_mat = SurfaceLibrary.create("hull_stripe_lp", {}, true)

	_glow_mat = StandardMaterial3D.new()
	_glow_mat.albedo_color = Color(1.0, 0.86, 0.66)
	_glow_mat.emission_enabled = true
	_glow_mat.emission = Color(1.0, 0.82, 0.58)
	_glow_mat.emission_energy_multiplier = 1.35
	_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_mat.disable_fog = true

	_engine_mat = StandardMaterial3D.new()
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
	_engine_halo_mat.albedo_color = Color(0.48, 0.70, 1.0, 0.32)
	_engine_halo_mat.emission_enabled = true
	_engine_halo_mat.emission = Color(0.40, 0.62, 1.0)
	_engine_halo_mat.emission_energy_multiplier = 1.4
	_engine_halo_mat.disable_fog = true

	# Längere, weiche Triebwerksfahne hinter den Düsen (additiv).
	_engine_plume_mat = StandardMaterial3D.new()
	_engine_plume_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_engine_plume_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_engine_plume_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_engine_plume_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_engine_plume_mat.albedo_color = Color(0.40, 0.66, 1.0, 0.40)
	_engine_plume_mat.emission_enabled = true
	_engine_plume_mat.emission = Color(0.34, 0.58, 1.0)
	_engine_plume_mat.emission_energy_multiplier = 1.7
	_engine_plume_mat.disable_fog = true

	_build_hull()
	_build_superstructure()
	_build_deck_detail()
	_build_stripes()
	_build_windows()
	_build_engines()


func _build_hull() -> void:
	var st := HothGeometry.begin()
	var top_light := Color(0.74, 0.77, 0.82)
	var top_mid := Color(0.64, 0.67, 0.73)
	var top_dark := Color(0.54, 0.58, 0.65)
	var side_col := Color(0.44, 0.48, 0.56)
	var belt_col := Color(0.34, 0.38, 0.47)
	var bottom_col := Color(0.25, 0.29, 0.38)
	var bottom_dark := Color(0.18, 0.22, 0.30)
	var deck_col := Color(0.12, 0.15, 0.22)
	var wall_col := Color(0.38, 0.42, 0.50)

	var sections: Array[float] = [-110.0, -84.0, -58.0, -32.0, -4.0, 28.0, 52.0, 76.0, 96.0, 110.0]
	for i in sections.size() - 1:
		var xa: float = sections[i]
		var xb: float = sections[i + 1]
		var wa := _half_width_at(xa)
		var wb := _half_width_at(xb)
		var ga := _notch_half_at(xa)
		var gb := _notch_half_at(xb)
		var col := top_light.lerp(top_mid, float(i) / float(sections.size() - 1))
		if i % 2 == 1:
			col = col.lerp(top_dark, 0.35)
		if ga <= 0.001 and gb <= 0.001:
			HothGeometry.add_quad(st, Vector3(xa, 0.0, -wa), Vector3(xb, 0.0, -wb), Vector3(xb, 0.0, wb), Vector3(xa, 0.0, wa), col, Vector3(-0.05, 1.0, 0.0))
		else:
			# Zwei Flügel links und rechts des offenen Flugdecks.
			HothGeometry.add_quad(st, Vector3(xa, 0.0, -wa), Vector3(xb, 0.0, -wb), Vector3(xb, 0.0, -gb), Vector3(xa, 0.0, -ga), col, Vector3(-0.05, 1.0, -0.10))
			HothGeometry.add_quad(st, Vector3(xa, 0.0, ga), Vector3(xb, 0.0, gb), Vector3(xb, 0.0, wb), Vector3(xa, 0.0, wa), col.lerp(top_light, 0.20), Vector3(-0.05, 1.0, 0.10))
			# Flugdeck-Boden und Innenwände der Bucht.
			HothGeometry.add_quad(st, Vector3(xa, DECK_FLOOR, -ga), Vector3(xb, DECK_FLOOR, -gb), Vector3(xb, DECK_FLOOR, gb), Vector3(xa, DECK_FLOOR, ga), deck_col, HothGeometry.UP)
			for side in [-1.0, 1.0]:
				HothGeometry.add_quad(st,
					Vector3(xa, DECK_FLOOR, float(side) * ga), Vector3(xb, DECK_FLOOR, float(side) * gb),
					Vector3(xb, 0.0, float(side) * gb), Vector3(xa, 0.0, float(side) * ga),
					wall_col, Vector3(0.0, 0.2, -float(side)))
		# Seitengürtel und unterer Rumpf.
		for side in [-1.0, 1.0]:
			var za: float = float(side) * wa
			var zb: float = float(side) * wb
			var la: float = float(side) * wa * 1.04
			var lb: float = float(side) * wb * 1.04
			HothGeometry.add_quad(st,
				Vector3(xa, 0.0, za), Vector3(xa, -BELT_DEPTH, la),
				Vector3(xb, -BELT_DEPTH, lb), Vector3(xb, 0.0, zb),
				side_col, Vector3(0.0, 0.25, float(side)))
			HothGeometry.add_quad(st,
				Vector3(xa, -BELT_DEPTH, la), Vector3(xa, _keel_at(xa), 0.0),
				Vector3(xb, _keel_at(xb), 0.0), Vector3(xb, -BELT_DEPTH, lb),
				bottom_col if i % 2 == 0 else bottom_dark, Vector3(0.0, -1.0, float(side) * 0.2))

	# Heckwand.
	var wback := HALF_WIDTH
	var keel_back := _keel_at(-110.0)
	var top_l := Vector3(-110.0, 0.0, -wback)
	var top_r := Vector3(-110.0, 0.0, wback)
	var belt_l := Vector3(-110.0, -BELT_DEPTH, -wback * 1.04)
	var belt_r := Vector3(-110.0, -BELT_DEPTH, wback * 1.04)
	var keel := Vector3(-110.0, keel_back, 0.0)
	HothGeometry.add_tri(st, top_l, top_r, keel, belt_col, Vector3(-1.0, 0.0, 0.0))
	HothGeometry.add_tri(st, top_l, keel, belt_l, bottom_col, Vector3(-1.0, 0.0, 0.0))
	HothGeometry.add_tri(st, top_r, belt_r, keel, bottom_col, Vector3(-1.0, 0.0, 0.0))

	# --- Erhabene Panzerplatten auf den Flügeln (helle/dunkle Facetten) ------------
	var plate_specs: Array = [[-96.0, -70.0], [-64.0, -38.0], [-30.0, -6.0], [4.0, 26.0], [34.0, 52.0], [58.0, 74.0], [76.0, 88.0]]
	for side in [-1.0, 1.0]:
		var s: float = float(side)
		for i in plate_specs.size():
			var xa2: float = plate_specs[i][0]
			var xb2: float = plate_specs[i][1]
			var wa2 := _half_width_at(xa2)
			var wb2 := _half_width_at(xb2)
			var ia := s * maxf(wa2 * 0.46, _notch_half_at(xa2) + 1.4)
			var ib := s * maxf(wb2 * 0.46, _notch_half_at(xb2) + 1.4)
			var oa := s * wa2 * 0.76
			var ob := s * wb2 * 0.76
			var lift := 0.5
			var pc := top_light if i % 2 == 0 else top_mid
			var a_i := Vector3(xa2, lift, ia)
			var a_o := Vector3(xa2, lift, oa)
			var b_i := Vector3(xb2, lift, ib)
			var b_o := Vector3(xb2, lift, ob)
			HothGeometry.add_quad(st, a_i, b_i, b_o, a_o, pc, Vector3(0.0, 1.0, 0.0))
			var drop := Vector3(0.0, lift, 0.0)
			HothGeometry.add_quad(st, a_o, b_o, b_o - drop, a_o - drop, top_dark, Vector3(0.0, 0.15, s))
			HothGeometry.add_quad(st, a_i, b_i, b_i - drop, a_i - drop, top_dark, Vector3(0.0, 0.15, -s))
			HothGeometry.add_quad(st, a_i, a_o, a_o - drop, a_i - drop, top_dark, Vector3(-1.0, 0.15, 0.0))
			HothGeometry.add_quad(st, b_i, b_o, b_o - drop, b_i - drop, top_dark, Vector3(1.0, 0.15, 0.0))

	# --- Bug-Gabel: zwei schlanke, zur Spitze verjüngte Klingen (Facettenkeile) ------
	for side in [-1.0, 1.0]:
		var s2: float = float(side)
		_add_wedge_x(st, 106.0, 122.2, 0.0, s2 * 4.42, 1.0, 0.36, -0.02, s2 * 4.92, 0.30, 0.12, top_light, top_mid, side_col)
		_add_wedge_x(st, 107.5, 119.8, -0.38, s2 * 4.46, 0.66, 0.24, -0.30, s2 * 4.80, 0.20, 0.09, side_col, belt_col, bottom_col)

	# --- Facettierte Flanken-Pods am Gürtel ----------------------------------------
	var pod_axis := Basis(Vector3(0.0, 0.0, 1.0), -PI * 0.5)
	var pod_xs: Array[float] = [-90.0, -66.0, -30.0, 8.0, 52.0, 80.0]
	for i in pod_xs.size():
		var px: float = pod_xs[i]
		var pw := _half_width_at(px)
		for side in [-1.0, 1.0]:
			var s3: float = float(side)
			var pz := s3 * (pw * 1.04 + 1.2)
			var pod_col := top_mid if i % 2 == 0 else side_col
			HothGeometry.add_cyl(st, Vector3(px, -3.4, pz), 1.7, 2.1, 16.0, 6, pod_col, pod_axis)
			HothGeometry.add_cyl(st, Vector3(px, -3.4, pz + s3 * 1.3), 0.8, 1.2, 5.0, 6, belt_col, pod_axis)

	# --- Kiel-Finnen unter dem Heck -------------------------------------------------
	for i in 3:
		var xa3 := -106.0 + float(i) * 12.0
		var xb3 := xa3 + 12.0
		var ka := _keel_at(xa3) + 0.2
		var kb := _keel_at(xb3) + 0.2
		var depth := 4.6 - float(i) * 0.9
		var fin_z := 3.0 - float(i) * 0.4
		var fin_col := bottom_col if i % 2 == 0 else belt_col
		HothGeometry.add_quad(st, Vector3(xa3, ka, 0.0), Vector3(xb3, kb, 0.0), Vector3(xb3, kb - depth, fin_z), Vector3(xa3, ka - depth, fin_z), fin_col, Vector3(0.15, -0.6, 1.0))
		HothGeometry.add_quad(st, Vector3(xa3, ka - depth, -fin_z), Vector3(xb3, kb - depth, -fin_z), Vector3(xb3, kb, 0.0), Vector3(xa3, ka, 0.0), fin_col, Vector3(0.15, -0.6, -1.0))

	# --- Längsgräben auf den Flügeln ------------------------------------------------
	for side in [-1.0, 1.0]:
		var s4: float = float(side)
		HothGeometry.add_box(st, Vector3(-34.0, 0.22, s4 * 11.5), Vector3(112.0, 0.36, 1.4), top_dark)

	var mesh := HothGeometry.commit(st, _hull_mat)
	var mi := MeshInstance3D.new()
	mi.name = "Hull"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_superstructure() -> void:
	var st := HothGeometry.begin()
	var c1 := Color(0.74, 0.77, 0.81)
	var c2 := Color(0.62, 0.65, 0.71)
	var c3 := Color(0.80, 0.82, 0.86)
	var c4 := Color(0.50, 0.54, 0.62)
	var dark := Color(0.18, 0.22, 0.29)
	# Gestufter Aufbau hinter der Schiffsmitte (abgeschrägte Facettenstümpfe).
	StarDestroyer._add_frustum(st, -62.0, -0.2, 0.0, 66.0, 38.0, 60.0, 31.0, 6.2, c2, c1)
	StarDestroyer._add_frustum(st, -68.0, 5.6, 0.0, 48.0, 27.0, 42.0, 23.0, 3.6, c1, c3)
	StarDestroyer._add_frustum(st, -74.0, 8.9, 0.0, 34.0, 21.0, 28.0, 17.0, 3.2, c2, c1)
	# Dunkle Zierleiste über der ersten Terrasse.
	StarDestroyer._add_frustum(st, -62.0, 5.8, 0.0, 54.0, 29.0, 54.4, 29.4, 0.45, dark, dark)
	# Seitliche Terrassenflügel und Strebepfeiler.
	for side in [-1.0, 1.0]:
		var s: float = float(side)
		StarDestroyer._add_beveled_box(st, Vector3(-56.0, 4.4, s * 16.6), Vector3(30.0, 2.0, 4.0), c3)
		StarDestroyer._add_beveled_box(st, Vector3(-40.0, 2.6, s * 15.4), Vector3(20.0, 1.6, 3.2), c1)
		for k in 3:
			var bx := -84.0 + float(k) * 12.0
			StarDestroyer._add_beveled_box(st, Vector3(bx, 4.6, s * 15.4), Vector3(2.2, 6.0, 4.0), c2, Basis(Vector3(1.0, 0.0, 0.0), -s * 0.42))
		HothGeometry.add_icosphere(st, Vector3(-52.0, 6.9, s * 13.0), 1.6, c3, 1)
	# Zwei facettierte Brückentürme mit Dachplatte und Antennenmast.
	for side in [-1.0, 1.0]:
		var s2: float = float(side)
		StarDestroyer._add_frustum(st, -72.0, 12.0, s2 * 11.0, 16.0, 10.0, 20.0, 13.0, 10.6, c3, c1)
		StarDestroyer._add_frustum(st, -72.0, 22.4, s2 * 11.0, 21.5, 14.0, 19.5, 12.5, 1.4, c1, c2)
		# Dunkles Fensterband an der Front jedes Turms.
		HothGeometry.add_box(st, Vector3(-62.85, 17.3, s2 * 11.0), Vector3(0.6, 1.9, 8.2), dark)
		# Facettierter Antennenstab.
		HothGeometry.add_cyl(st, Vector3(-76.0, 26.4, s2 * 11.0), 0.10, 0.36, 4.8, 6, c1)
		HothGeometry.add_box(st, Vector3(-76.0, 27.6, s2 * 11.0), Vector3(2.2, 0.18, 0.18), c1)
	# Kommandoturm zwischen den Türmen mit Mast und Querstäben.
	StarDestroyer._add_frustum(st, -82.0, 23.4, 0.0, 8.0, 12.0, 5.6, 8.4, 2.6, c2, c3)
	StarDestroyer._add_frustum(st, -82.0, 26.0, 0.0, 5.6, 8.4, 3.6, 6.0, 1.6, c3, c1)
	HothGeometry.add_cyl(st, Vector3(-82.0, 30.8, 0.0), 0.10, 0.40, 6.4, 6, c2)
	HothGeometry.add_box(st, Vector3(-82.0, 30.0, 0.0), Vector3(3.2, 0.18, 0.18), c2)
	HothGeometry.add_box(st, Vector3(-82.0, 31.4, 0.0), Vector3(2.2, 0.16, 0.16), c2)

	# Untere Hangarbucht mit Querrippen.
	HothGeometry.add_box(st, Vector3(-36.0, -11.5, 0.0), Vector3(74.0, 1.8, 6.0), Color(0.10, 0.12, 0.18))
	for k in 4:
		HothGeometry.add_box(st, Vector3(-66.0 + float(k) * 20.0, -11.4, 0.0), Vector3(2.2, 2.2, 8.2), c4)
	var mesh := HothGeometry.commit(st, _hull_mat)
	var mi := MeshInstance3D.new()
	mi.name = "Superstructure"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# Dunkle Triebwerksdüsen am Heck (facettierte Achteck-Kränze statt Quader).
	var noz_st := HothGeometry.begin()
	var axis_x := Basis(Vector3(0.0, 0.0, 1.0), -PI * 0.5)
	var noz_xs: Array = [[-2.5, -37.0, 5.6], [-2.5, -14.0, 6.8], [-2.5, 14.0, 6.8], [-2.5, 37.0, 5.6], [2.5, -26.0, 3.4], [2.5, 26.0, 3.4]]
	for def in noz_xs:
		var ny: float = def[0]
		var nz: float = def[1]
		var nr: float = def[2]
		HothGeometry.add_cyl(noz_st, Vector3(-108.2, ny, nz), nr * 1.06, nr * 1.16, 6.6, 8, Color(0.22, 0.26, 0.35), axis_x)
		HothGeometry.add_cyl(noz_st, Vector3(-111.0, ny, nz), nr * 0.90, nr * 0.98, 1.2, 8, Color(0.10, 0.12, 0.17), axis_x)
	var noz_mi := MeshInstance3D.new()
	noz_mi.name = "Nozzles"
	noz_mi.mesh = HothGeometry.commit(noz_st, _hull_mat)
	noz_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(noz_mi)


## Geparkte Jäger und Leitlinien auf dem offenen Flugdeck (kleine Low-Poly-Silhouetten).
func _build_deck_detail() -> void:
	var st := HothGeometry.begin()
	var hull_dark := Color(0.28, 0.31, 0.38)
	var hull_light := Color(0.76, 0.78, 0.82)
	var red := Color(0.86, 0.26, 0.10)
	var glass := Color(0.12, 0.20, 0.34)
	var axis_x := Basis(Vector3(0.0, 0.0, 1.0), -PI * 0.5)
	var wing_axis := Basis(Vector3(1.0, 0.0, 0.0), PI * 0.5)
	for x in [44.0, 54.0, 64.0, 74.0, 84.0]:
		var g := _notch_half_at(x)
		for side in [-1.0, 1.0]:
			var s: float = float(side)
			var z: float = s * minf(g * 0.62, 3.2)
			var y := DECK_FLOOR + 0.62
			if (int(x) / 10) % 2 == 0:
				# Kleiner X-Flügler: Rumpf, Nase, Kanzel, vier Flügel mit roten Streifen.
				HothGeometry.add_box(st, Vector3(x, y, z), Vector3(2.4, 0.46, 0.7), hull_light)
				HothGeometry.add_cyl(st, Vector3(x + 1.5, y, z), 0.09, 0.32, 0.8, 6, hull_dark, axis_x)
				HothGeometry.add_icosphere(st, Vector3(x - 0.05, y + 0.30, z), 0.28, glass, 1, Basis.from_scale(Vector3(1.0, 0.82, 1.0)))
				for w in [-1.0, 1.0]:
					var wb := Basis(Vector3(1.0, 0.0, 0.0), float(w) * 0.34)
					HothGeometry.add_box_basis(st, Vector3(x - 0.35, y, z + float(w) * 1.0), Vector3(1.3, 0.10, 1.4), hull_light, wb)
					HothGeometry.add_box_basis(st, Vector3(x - 0.35, y + float(w) * 0.16, z + float(w) * 1.12), Vector3(0.5, 0.06, 1.1), red, wb)
			else:
				# Kleiner TIE-Jäger: geodätische Facettenkabine mit zwei hexagonalen Solarflügeln.
				HothGeometry.add_icosphere(st, Vector3(x, y + 0.2, z), 0.48, hull_dark, 1)
				HothGeometry.add_box(st, Vector3(x, y + 0.2, z), Vector3(0.5, 0.3, 0.5), glass)
				for w in [-1.0, 1.0]:
					var wz: float = z + float(w) * 0.74
					HothGeometry.add_cyl(st, Vector3(x, y + 0.2, wz), 0.86, 0.86, 0.10, 6, hull_dark, wing_axis)
					HothGeometry.add_cyl(st, Vector3(x, y + 0.2, wz + float(w) * 0.06), 0.66, 0.66, 0.06, 6, glass, wing_axis)
					HothGeometry.add_box(st, Vector3(x, y + 0.2, z + float(w) * 0.42), Vector3(0.35, 0.22, 0.3), hull_dark)
	# Leitlinien und Deckfahrzeuge an den Buchtkanten.
	for x in [38.0, 50.0, 62.0, 74.0, 86.0]:
		var g2 := _notch_half_at(x)
		for side in [-1.0, 1.0]:
			HothGeometry.add_box(st, Vector3(x, DECK_FLOOR + 0.35, float(side) * g2 * 0.86), Vector3(2.8, 0.7, 0.8), hull_dark)
	# Kleine Leitstand-Kanzeln am hinteren Buchtende.
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(st, Vector3(31.0, DECK_FLOOR + 0.9, float(side) * 2.6), Vector3(3.4, 1.8, 2.2), hull_light)
		HothGeometry.add_box(st, Vector3(29.6, DECK_FLOOR + 1.2, float(side) * 2.6), Vector3(0.3, 0.7, 1.6), glass)
	# Flankentürme auf den Flügeln (achteckiger Sockel, Kopf, Zwillingrohre).
	var turret_xs: Array[float] = [-88.0, -70.0, -52.0, -24.0, 2.0, 20.0, 42.0, 60.0]
	for i in turret_xs.size():
		var tx: float = turret_xs[i]
		var tw := _half_width_at(tx)
		for side in [-1.0, 1.0]:
			var ts: float = float(side)
			var tz: float = ts * tw * (0.84 if i % 2 == 0 else 0.90)
			HothGeometry.add_cyl(st, Vector3(tx, 0.45, tz), 1.2, 1.6, 1.0, 8, hull_dark)
			HothGeometry.add_cyl(st, Vector3(tx, 1.15, tz), 0.7, 0.95, 0.7, 8, hull_light)
			for b in [-1.0, 1.0]:
				HothGeometry.add_cyl(st, Vector3(tx + 1.5, 1.15, tz + float(b) * 0.42), 0.13, 0.2, 2.4, 6, hull_dark, axis_x)
	var mesh := HothGeometry.commit(st, _hull_mat)
	var mi := MeshInstance3D.new()
	mi.name = "DeckCraft"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_stripes() -> void:
	var st := HothGeometry.begin()
	var red := Color(0.86, 0.24, 0.10)
	var orange := Color(0.92, 0.46, 0.18)
	# Rote Streifen auf den Flügeln entlang der Bordkante.
	var xs: Array[float] = [36.0, 52.0, 76.0, 88.0, 96.0, 110.0]
	for i in xs.size() - 1:
		var xa: float = xs[i]
		var xb: float = xs[i + 1]
		var wa := _half_width_at(xa)
		var wb := _half_width_at(xb)
		# Innenkante endet spätestens an der Bucht des offenen Flugdecks, damit der
		# Streifen am Bug nicht über die Lücke hinausragt.
		var ia := maxf(wa * 0.60, _notch_half_at(xa))
		var ib := maxf(wb * 0.60, _notch_half_at(xb))
		# Über den Panzerplatten liegt der Streifen höher, auf der nackten Flügelspitze flach auf.
		var ya := 0.56 if xa < 88.0 else 0.06
		var yb := 0.56 if xb <= 88.0 else 0.06
		for side in [-1.0, 1.0]:
			var s: float = float(side)
			HothGeometry.add_quad(st,
				Vector3(xa, ya, s * ia), Vector3(xb, yb, s * ib),
				Vector3(xb, yb, s * wb * 0.84), Vector3(xa, ya, s * wa * 0.84),
				red, HothGeometry.UP)
	# Streifen auf den Terrassenflügeln und an den Brückentürmen.
	for side in [-1.0, 1.0]:
		var s2: float = float(side)
		HothGeometry.add_box(st, Vector3(-56.0, 5.46, s2 * 16.6), Vector3(30.0, 0.12, 1.5), orange)
		HothGeometry.add_box(st, Vector3(-62.1, 21.0, s2 * 11.0), Vector3(0.55, 1.1, 9.0), red)
		HothGeometry.add_box(st, Vector3(-44.0, 5.46, s2 * 16.6), Vector3(10.0, 0.12, 1.5), red)
		# Rote Spitzen an der Bug-Gabel.
		var yaw := Basis(Vector3(0.0, 1.0, 0.0), -s2 * 0.035)
		HothGeometry.add_box_basis(st, Vector3(120.0, 0.0, s2 * 4.84), Vector3(1.8, 0.74, 1.96), red, yaw)
	# Rote Markierungen auf dem Flugdeck-Boden.
	for x in [40.0, 56.0, 72.0, 88.0]:
		var g := _notch_half_at(x)
		HothGeometry.add_box(st, Vector3(x, DECK_FLOOR + 0.05, 0.0), Vector3(9.0, 0.08, maxf(g * 0.26, 0.8)), red)
	# Rote Bugnase auf den schmalen Flügelspitzen.
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(st, Vector3(107.0, 0.10, float(side) * 6.8), Vector3(5.0, 0.12, 2.2), red)
	var mesh := HothGeometry.commit(st, _stripe_mat)
	var mi := MeshInstance3D.new()
	mi.name = "Stripes"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_windows() -> void:
	var st := HothGeometry.begin()
	# Fensterbänder im Seitengürtel.
	for side in [-1.0, 1.0]:
		var s: float = float(side)
		var x := -100.0
		while x < 94.0:
			var seg := 3.8
			var za := _half_width_at(x) * 1.02 + 0.10
			var zb := _half_width_at(x + seg) * 1.02 + 0.10
			HothGeometry.add_quad(st,
				Vector3(x, -2.5, s * za), Vector3(x + seg, -2.5, s * zb),
				Vector3(x + seg, -3.3, s * zb), Vector3(x, -3.3, s * za),
				Color.WHITE, Vector3(0.0, 0.15, s))
			x += 6.4
		# Fenster an den Brückentürmen und Terrassen.
		for k in 4:
			HothGeometry.add_box(st, Vector3(-62.4, 17.1, s * 11.0 + (float(k) - 1.5) * 1.8), Vector3(0.25, 0.6, 0.9), Color.WHITE)
		for k in 6:
			HothGeometry.add_box(st, Vector3(-86.0 + float(k) * 8.0, 4.6, s * 16.55), Vector3(2.2, 0.6, 0.3), Color.WHITE)
	# Kleine Positionsleuchten an der Flugdeckkante.
	for x in [34.0, 46.0, 58.0, 70.0, 82.0, 94.0]:
		var g := _notch_half_at(x)
		for side in [-1.0, 1.0]:
			HothGeometry.add_box(st, Vector3(x, -0.30, float(side) * g * 0.94), Vector3(1.2, 0.22, 0.25), Color.WHITE)
	# Hangarbucht-Leuchtstreifen an der Unterseite (im Menü von unten sichtbar).
	HothGeometry.add_box(st, Vector3(-36.0, -12.52, 0.0), Vector3(56.0, 0.18, 1.5), Color.WHITE)
	HothGeometry.add_box(st, Vector3(-38.0, -12.52, -2.2), Vector3(38.0, 0.18, 0.5), Color.WHITE)
	HothGeometry.add_box(st, Vector3(-38.0, -12.52, 2.2), Vector3(38.0, 0.18, 0.5), Color.WHITE)
	# Lichterkette entlang der Kielkante.
	for k in 7:
		var kx := 4.0 + float(k) * 14.0
		HothGeometry.add_box(st, Vector3(kx, _keel_at(kx) - 0.28, 0.0), Vector3(2.6, 0.5, 0.9), Color.WHITE)
	var mesh := HothGeometry.commit(st, _glow_mat)
	var mi := MeshInstance3D.new()
	mi.name = "Windows"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_engines() -> void:
	var engine_root := Node3D.new()
	engine_root.name = "Engines"
	add_child(engine_root)
	var glow_mesh := HothGeometry.build_icosphere_mesh(1.0, 2)
	var defs: Array = [[-2.5, -37.0, 5.6], [-2.5, -14.0, 6.8], [-2.5, 14.0, 6.8], [-2.5, 37.0, 5.6], [2.5, -26.0, 3.4], [2.5, 26.0, 3.4]]
	for i in defs.size():
		var y: float = defs[i][0]
		var z: float = defs[i][1]
		var r: float = defs[i][2]
		var glow := MeshInstance3D.new()
		glow.name = "EngineGlow%d" % i
		glow.mesh = glow_mesh
		glow.material_override = _engine_mat
		glow.position = Vector3(-113.0, y, z)
		glow.scale = Vector3(0.55, r, r)
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		engine_root.add_child(glow)
		var halo := MeshInstance3D.new()
		halo.name = "EngineHalo%d" % i
		halo.mesh = glow_mesh
		halo.material_override = _engine_halo_mat
		halo.position = Vector3(-114.2, y, z)
		halo.scale = Vector3(1.0, r * 1.55, r * 1.55)
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		engine_root.add_child(halo)
		var plume := MeshInstance3D.new()
		plume.name = "EnginePlume%d" % i
		plume.mesh = glow_mesh
		plume.material_override = _engine_plume_mat
		plume.position = Vector3(-124.6, y, z)
		plume.scale = Vector3(5.2, r * 0.74, r * 0.74)
		plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		engine_root.add_child(plume)


func get_engine_count() -> int:
	var engines := get_node_or_null("Engines")
	return engines.get_child_count() if engines != null else 0
