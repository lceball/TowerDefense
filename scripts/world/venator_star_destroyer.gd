extends Node3D
const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
## Venator-Klasse Sternenzerstörer (Republik) als prozedurale 3D-Silhouette für den
## Weltraum-Hauptbildschirm: langer Keilrumpf mit geteiltem Bug und offenem Flugdeck,
## zwei Brückentürmen, roten Markierungen, Fensterbändern, sechs Triebwerken mit
## Leuchthof und kleinen geparkten Jägern auf dem Deck.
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


func _build() -> void:
	# Rumpf und Markierungen mit Plattenraster, Grübchen und Abnutzung; ohne Dunst.
	_hull_mat = SurfaceLibrary.create("hull_venator", {}, true)
	_stripe_mat = SurfaceLibrary.create("hull_stripe", {}, true)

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

	_build_hull()
	_build_superstructure()
	_build_deck_detail()
	_build_stripes()
	_build_windows()
	_build_engines()


func _build_hull() -> void:
	var st := HothGeometry.begin()
	var top_light := Color(0.62, 0.65, 0.70)
	var top_mid := Color(0.53, 0.56, 0.62)
	var top_dark := Color(0.45, 0.48, 0.55)
	var side_col := Color(0.36, 0.40, 0.48)
	var belt_col := Color(0.29, 0.33, 0.41)
	var bottom_col := Color(0.21, 0.25, 0.33)
	var bottom_dark := Color(0.15, 0.19, 0.26)
	var deck_col := Color(0.12, 0.15, 0.22)
	var wall_col := Color(0.32, 0.36, 0.44)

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

	var mesh := HothGeometry.commit(st, _hull_mat)
	var mi := MeshInstance3D.new()
	mi.name = "Hull"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_superstructure() -> void:
	var st := HothGeometry.begin()
	var c1 := Color(0.64, 0.67, 0.72)
	var c2 := Color(0.52, 0.55, 0.61)
	var c3 := Color(0.70, 0.73, 0.77)
	var dark := Color(0.18, 0.22, 0.29)
	# Gestufter Aufbau hinter der Schiffsmitte.
	HothGeometry.add_box(st, Vector3(-62.0, 3.0, 0.0), Vector3(64.0, 6.0, 36.0), c2)
	HothGeometry.add_box(st, Vector3(-68.0, 7.0, 0.0), Vector3(48.0, 3.4, 27.0), c1)
	HothGeometry.add_box(st, Vector3(-76.0, 10.6, 0.0), Vector3(26.0, 3.4, 20.0), c2)
	HothGeometry.add_box(st, Vector3(-80.0, 13.6, 0.0), Vector3(14.0, 3.2, 26.0), c3)
	# Seitliche Terrassen und Rippen.
	for side in [-1.0, 1.0]:
		var s: float = float(side)
		HothGeometry.add_box(st, Vector3(-56.0, 4.4, s * 17.5), Vector3(34.0, 2.0, 4.0), c3)
		HothGeometry.add_box(st, Vector3(-40.0, 2.4, s * 15.0), Vector3(22.0, 1.6, 3.0), c1)
	# Zwei Brückentürme.
	for side in [-1.0, 1.0]:
		var s2: float = float(side)
		HothGeometry.add_box(st, Vector3(-72.0, 15.6, s2 * 11.0), Vector3(16.0, 11.0, 9.0), c3)
		HothGeometry.add_box(st, Vector3(-72.0, 22.2, s2 * 11.0), Vector3(21.0, 3.2, 12.0), c1)
		HothGeometry.add_box(st, Vector3(-63.6, 16.4, s2 * 11.0), Vector3(0.7, 1.8, 7.6), dark)
		HothGeometry.add_box(st, Vector3(-72.0, 24.4, s2 * 11.0), Vector3(12.0, 1.2, 7.0), c2)
		# Antennenstab auf jedem Turm.
		HothGeometry.add_box(st, Vector3(-76.0, 27.0, s2 * 11.0), Vector3(0.6, 4.6, 0.6), c1)
	# Kommandoturm und Mast.
	HothGeometry.add_box(st, Vector3(-80.0, 24.0, 0.0), Vector3(2.4, 5.5, 2.4), c1)
	HothGeometry.add_box(st, Vector3(-80.0, 27.4, 0.0), Vector3(5.4, 1.0, 5.4), c3)
	HothGeometry.add_box(st, Vector3(-80.0, 30.6, 0.0), Vector3(0.5, 5.0, 0.5), c2)
	# Dunkle Triebwerksdüsen am Heck.
	var nozzles: Array = [[-2.5, -37.0, 5.6], [-2.5, -14.0, 6.8], [-2.5, 14.0, 6.8], [-2.5, 37.0, 5.6], [2.5, -26.0, 3.4], [2.5, 26.0, 3.4]]
	for def in nozzles:
		var ny: float = def[0]
		var nz: float = def[1]
		var nr: float = def[2]
		HothGeometry.add_box(st, Vector3(-108.5, ny, nz), Vector3(6.0, nr * 2.15, nr * 2.15), Color(0.20, 0.24, 0.32))
		HothGeometry.add_box(st, Vector3(-111.4, ny, nz), Vector3(1.4, nr * 1.7, nr * 1.7), Color(0.10, 0.12, 0.17))
	# Untere Hangarbucht.
	HothGeometry.add_box(st, Vector3(-36.0, -11.5, 0.0), Vector3(74.0, 1.8, 6.0), dark)
	var mesh := HothGeometry.commit(st, _hull_mat)
	var mi := MeshInstance3D.new()
	mi.name = "Superstructure"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Geparkte Jäger und Leitlinien auf dem offenen Flugdeck (kleine Silhouetten).
func _build_deck_detail() -> void:
	var st := HothGeometry.begin()
	var hull_dark := Color(0.28, 0.31, 0.38)
	var hull_light := Color(0.64, 0.67, 0.72)
	var red := Color(0.82, 0.24, 0.10)
	for x in [44.0, 54.0, 64.0, 74.0, 84.0]:
		var g := _notch_half_at(x)
		for side in [-1.0, 1.0]:
			var z: float = float(side) * minf(g * 0.62, 3.2)
			var y := DECK_FLOOR + 0.55
			# Rumpf, Flügel und Cockpit eines kleinen Jägers
			HothGeometry.add_box(st, Vector3(x, y, z), Vector3(2.6, 0.55, 1.2), hull_light if side > 0.0 else hull_dark)
			HothGeometry.add_box(st, Vector3(x, y + 0.25, z), Vector3(0.9, 0.5, 0.8), Color(0.12, 0.2, 0.34))
			HothGeometry.add_box(st, Vector3(x - 0.3, y, z + 0.62 * float(side)), Vector3(1.0, 0.25, 1.0), red)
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
	var xs: Array[float] = [36.0, 52.0, 76.0, 96.0, 110.0]
	for i in xs.size() - 1:
		var xa: float = xs[i]
		var xb: float = xs[i + 1]
		var wa := _half_width_at(xa)
		var wb := _half_width_at(xb)
		for side in [-1.0, 1.0]:
			var s: float = float(side)
			HothGeometry.add_quad(st,
				Vector3(xa, 0.09, s * wa * 0.60), Vector3(xb, 0.09, s * wb * 0.60),
				Vector3(xb, 0.09, s * wb * 0.84), Vector3(xa, 0.09, s * wa * 0.84),
				red, HothGeometry.UP)
	# Streifen an den Flanken des Aufbaus und an den Brückentürmen.
	for side in [-1.0, 1.0]:
		var s2: float = float(side)
		HothGeometry.add_box(st, Vector3(-56.0, 4.05, s2 * 19.65), Vector3(34.0, 0.9, 0.3), orange)
		HothGeometry.add_box(st, Vector3(-63.45, 21.0, s2 * 11.0), Vector3(0.45, 1.1, 10.6), red)
		HothGeometry.add_box(st, Vector3(-50.0, 4.9, s2 * 19.65), Vector3(12.0, 0.6, 0.3), red)
	# Rote Markierungen auf dem Flugdeck-Boden.
	for x in [40.0, 56.0, 72.0, 88.0]:
		var g := _notch_half_at(x)
		HothGeometry.add_box(st, Vector3(x, DECK_FLOOR + 0.05, 0.0), Vector3(9.0, 0.08, maxf(g * 0.26, 0.8)), red)
	# Rote Bugnase auf den schmalen Flügelspitzen.
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(st, Vector3(107.0, 0.06, float(side) * 6.8), Vector3(5.0, 0.12, 2.2), red)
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
			HothGeometry.add_box(st, Vector3(-63.15, 16.1, s * 11.0 + (float(k) - 1.5) * 1.8), Vector3(0.25, 0.6, 0.9), Color.WHITE)
		for k in 6:
			HothGeometry.add_box(st, Vector3(-92.0 + float(k) * 8.0, 4.6, s * 18.05), Vector3(2.2, 0.6, 0.3), Color.WHITE)
	# Kleine Positionsleuchten an der Flugdeckkante.
	for x in [34.0, 46.0, 58.0, 70.0, 82.0, 94.0]:
		var g := _notch_half_at(x)
		for side in [-1.0, 1.0]:
			HothGeometry.add_box(st, Vector3(x, -0.30, float(side) * g * 0.94), Vector3(1.2, 0.22, 0.25), Color.WHITE)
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
	var glow_mesh := SphereMesh.new()
	glow_mesh.radius = 1.0
	glow_mesh.height = 2.0
	glow_mesh.radial_segments = 18
	glow_mesh.rings = 9
	var defs: Array = [[-2.5, -37.0, 5.6], [-2.5, -14.0, 6.8], [-2.5, 14.0, 6.8], [-2.5, 37.0, 5.6], [2.5, -26.0, 3.4], [2.5, 26.0, 3.4]]
	for i in defs.size():
		var y: float = defs[i][0]
		var z: float = defs[i][1]
		var r: float = defs[i][2]
		var glow := MeshInstance3D.new()
		glow.name = "EngineGlow%d" % i
		glow.mesh = glow_mesh
		glow.material_override = _engine_mat
		glow.position = Vector3(-111.5, y, z)
		glow.scale = Vector3(0.55, r, r)
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		engine_root.add_child(glow)
		var halo := MeshInstance3D.new()
		halo.name = "EngineHalo%d" % i
		halo.mesh = glow_mesh
		halo.material_override = _engine_halo_mat
		halo.position = Vector3(-112.6, y, z)
		halo.scale = Vector3(1.0, r * 1.55, r * 1.55)
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		engine_root.add_child(halo)


func get_engine_count() -> int:
	var engines := get_node_or_null("Engines")
	return engines.get_child_count() if engines != null else 0
