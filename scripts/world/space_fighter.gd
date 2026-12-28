extends Node3D
const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
## Kleiner Raumjäger im Low-Poly-Stil für den animierten Weltraum-Hauptbildschirm.
## "tie" = imperialer TIE-Jäger (facettierte Kugelkabine mit Achteck-Fensterrahmen,
## Ausrüstungskästen, Streben, zwei hexagonale Solarflügel mit Rahmen, Speichen und
## dunklen Paneele, zwei blaue Triebwerke).
## "xwing" = Rebellen-X-Flügler (facettierter Rumpf mit spitzer Nase, Kanzel,
## Astromech, vier X-förmigen Flügeln mit roten Streifen und facettierten Kanonen,
## vier rot-orange Triebwerken).
## Die Nase zeigt in -Z-Richtung (Godot-Standard für Basis.looking_at).

var kind: String = "tie"
var _built: bool = false
var _engine_mat: StandardMaterial3D = null
var _trail_mat: StandardMaterial3D = null
var _engine_base_energy: float = 3.0
var _engine_nodes: Array[MeshInstance3D] = []
var _engine_base_scales: Array[Vector3] = []
var _trail_nodes: Array[MeshInstance3D] = []
var _trail_base_alpha: float = 0.5


func _ready() -> void:
	if not _built:
		setup(kind)


func setup(fighter_kind: String) -> void:
	if _built:
		return
	kind = "xwing" if fighter_kind == "xwing" else "tie"
	if kind == "xwing":
		_build_xwing()
	else:
		_build_tie()
	_built = true


func _hull_material() -> ShaderMaterial:
	# Low-Poly-Malstil wie bei den Figuren: klare Farbflächen, Facettentöne, harte
	# Kanten und einzelne Lackabplatzer statt feiner Körnung.
	# Matte Anstrichwerte (kaum Metall, hohe Rauheit): verhindert weiße Glanzlichter,
	# wenn die Flügel im Sonnenlicht zur Kamera zeigen.
	if kind == "xwing":
		return SurfaceLibrary.create("fighter_lp", {
			"grime": 0.12, "roughness_base": 0.68,
			"facet_tint": 0.20, "facet_edge": 0.30, "facet_chip": 0.10,
			"facet_chip_color": Color(0.44, 0.48, 0.56),
		}, true)
	return SurfaceLibrary.create("fighter_lp", {
		"grime": 0.10, "frost": 0.0, "roughness_base": 0.74,
		"facet_tint": 0.22, "facet_edge": 0.32, "facet_chip": 0.12,
		"facet_chip_color": Color(0.40, 0.44, 0.52),
	}, true)


func _make_engine_material(tint: Color, emission: Color, energy: float) -> StandardMaterial3D:
	_engine_base_energy = energy
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tint
	mat.emission_enabled = true
	mat.emission = emission
	mat.emission_energy_multiplier = energy
	mat.disable_fog = true
	_engine_mat = mat
	return mat


func _make_trail_material(tint: Color) -> StandardMaterial3D:
	_trail_base_alpha = tint.a
	_trail_mat = StandardMaterial3D.new()
	_trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trail_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail_mat.albedo_color = tint
	_trail_mat.disable_fog = true
	return _trail_mat


func _add_body_mesh(mesh: ArrayMesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Body"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _add_engine_glow(pos: Vector3, scale: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "EngineGlow%d" % _engine_nodes.size()
	mi.mesh = HothGeometry.build_icosphere_mesh(1.0, 1)
	mi.material_override = _engine_mat
	mi.position = pos
	mi.scale = scale
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_engine_nodes.append(mi)
	_engine_base_scales.append(scale)


func _add_trail(pos: Vector3, scale: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Trail%d" % _trail_nodes.size()
	mi.mesh = HothGeometry.build_icosphere_mesh(1.0, 0)
	mi.material_override = _trail_mat
	mi.position = pos
	mi.scale = scale
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_trail_nodes.append(mi)


## Rumpfabschnitt zwischen zwei Rechteck-Querschnitten in der XY-Ebene (Low-Poly-Loft).
static func _loft(st: SurfaceTool, z0: float, y0: float, wx0: float, wy0: float, z1: float, y1: float, wx1: float, wy1: float, col_top: Color, col_side: Color, col_bottom: Color, cap_front: bool = false, cap_back: bool = false) -> void:
	HothGeometry.add_quad(st, Vector3(-wx0, y0 + wy0, z0), Vector3(wx0, y0 + wy0, z0), Vector3(wx1, y1 + wy1, z1), Vector3(-wx1, y1 + wy1, z1), col_top, Vector3(0.0, 1.0, 0.0))
	HothGeometry.add_quad(st, Vector3(-wx0, y0 - wy0, z0), Vector3(-wx1, y1 - wy1, z1), Vector3(wx1, y1 - wy1, z1), Vector3(wx0, y0 - wy0, z0), col_bottom, Vector3(0.0, -1.0, 0.0))
	HothGeometry.add_quad(st, Vector3(-wx0, y0 - wy0, z0), Vector3(-wx0, y0 + wy0, z0), Vector3(-wx1, y1 + wy1, z1), Vector3(-wx1, y1 - wy1, z1), col_side, Vector3(-1.0, 0.0, 0.0))
	HothGeometry.add_quad(st, Vector3(wx0, y0 - wy0, z0), Vector3(wx1, y1 - wy1, z1), Vector3(wx1, y1 + wy1, z1), Vector3(wx0, y0 + wy0, z0), col_side, Vector3(1.0, 0.0, 0.0))
	if cap_front:
		HothGeometry.add_quad(st, Vector3(-wx0, y0 - wy0, z0), Vector3(wx0, y0 - wy0, z0), Vector3(wx0, y0 + wy0, z0), Vector3(-wx0, y0 + wy0, z0), col_side, Vector3(0.0, 0.0, -1.0))
	if cap_back:
		HothGeometry.add_quad(st, Vector3(-wx1, y1 - wy1, z1), Vector3(-wx1, y1 + wy1, z1), Vector3(wx1, y1 + wy1, z1), Vector3(wx1, y1 - wy1, z1), col_side, Vector3(0.0, 0.0, 1.0))


func _build_tie() -> void:
	var hull := _hull_material()
	var st := HothGeometry.begin()
	# Dunkle, kräftige Werte: im hellen Weltraumlicht wirken sie sonst verwaschen.
	var shell := Color(0.22, 0.25, 0.30)
	var shell_light := Color(0.30, 0.33, 0.39)
	var frame := Color(0.11, 0.13, 0.18)
	var frame_dark := Color(0.045, 0.055, 0.085)
	var panel := Color(0.012, 0.022, 0.050)
	var panel_edge := Color(0.028, 0.048, 0.105)
	var glass := Color(0.008, 0.015, 0.032)
	var axis_z := Basis(Vector3(1.0, 0.0, 0.0), PI * 0.5)
	var axis_x := Basis(Vector3(0.0, 0.0, 1.0), PI * 0.5)

	# Facettierte Kugelkabine (Geodät-Ikosaeder mit gleichmäßigen Dreiecksfacetten
	# statt Breitengrad-Ringen – klare Low-Poly-Silhouette).
	HothGeometry.add_icosphere(st, Vector3.ZERO, 0.95, shell, 2)
	# Frontfenster: dunkles Achteck mit Rahmenring, Zwischenring, Speichen und Nabe.
	HothGeometry.add_cyl(st, Vector3(0.0, 0.0, -0.60), 0.74, 0.74, 0.16, 8, frame, axis_z)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.0, -0.68), 0.62, 0.66, 0.08, 8, shell_light, axis_z)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.0, -0.58), 0.56, 0.56, 0.10, 8, glass, axis_z)
	for k in 4:
		var spoke_basis := Basis(Vector3(0.0, 0.0, 1.0), float(k) * PI / 4.0)
		HothGeometry.add_box_basis(st, Vector3(0.0, 0.0, -0.72), Vector3(1.22, 0.085, 0.07), frame, spoke_basis)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.0, -0.74), 0.15, 0.17, 0.08, 8, frame_dark, axis_z)
	# Dachluke, Bodenluke und Ausrüstungskästen rund um die Kabine.
	HothGeometry.add_cyl(st, Vector3(0.0, 0.92, 0.0), 0.30, 0.36, 0.12, 8, frame_dark)
	HothGeometry.add_cyl(st, Vector3(0.0, 1.00, 0.0), 0.16, 0.20, 0.06, 6, frame)
	HothGeometry.add_box(st, Vector3(0.0, -0.90, 0.0), Vector3(0.56, 0.13, 0.56), frame_dark)
	HothGeometry.add_box(st, Vector3(0.0, -0.98, 0.0), Vector3(0.34, 0.06, 0.34), frame)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			HothGeometry.add_box_basis(st, Vector3(float(sx) * 0.44, float(sy) * 0.44, 0.44), Vector3(0.30, 0.24, 0.42), frame_dark, Basis(Vector3(0.0, 0.0, 1.0), float(sx) * PI * 0.25))

	# Halterungen, Streben und Flügelnaben.
	for sx in [-1.0, 1.0]:
		var s: float = float(sx)
		# Facettierter Holm zwischen Kabine und Flügelnabe (Sechskant).
		HothGeometry.add_cyl(st, Vector3(s * 1.04, 0.0, 0.0), 0.19, 0.19, 1.05, 6, frame, axis_x)
		for b in [-1.0, 1.0]:
			HothGeometry.add_box_basis(st, Vector3(s * 0.92, 0.0, 0.0), Vector3(0.46, 0.12, 0.86), frame_dark, Basis(Vector3(1.0, 0.0, 0.0), float(b) * 0.62))
		HothGeometry.add_cyl(st, Vector3(s * 1.76, 0.0, 0.0), 0.44, 0.56, 0.56, 8, frame_dark, axis_x)
		HothGeometry.add_cyl(st, Vector3(s * 1.98, 0.0, 0.0), 0.20, 0.34, 0.34, 8, frame, axis_x)

	# Zwei hexagonale Solarflügel: Rahmen, Paneele beidseitig, Speichen, Nabe, Felgen.
	var wing_basis := Basis(Vector3(0.0, 0.0, 1.0), PI * 0.5)
	for sx in [-1.0, 1.0]:
		var s2: float = float(sx)
		var wing_center := Vector3(s2 * 2.02, 0.0, 0.0)
		HothGeometry.add_cyl(st, wing_center, 2.70, 2.70, 0.20, 6, frame_dark, wing_basis)
		# Paneele und Speichen liegen bewusst mit Abstand vor dem Rahmen, damit nichts flackert.
		HothGeometry.add_cyl(st, wing_center + Vector3(-0.155 * s2, 0.0, 0.0), 2.38, 2.38, 0.06, 6, panel, wing_basis)
		HothGeometry.add_cyl(st, wing_center + Vector3(0.155 * s2, 0.0, 0.0), 2.38, 2.38, 0.06, 6, panel, wing_basis)
		# Innere Akzent-Paneele (helle Kante um die Nabe).
		HothGeometry.add_cyl(st, wing_center + Vector3(-0.20 * s2, 0.0, 0.0), 1.08, 1.08, 0.045, 6, panel_edge, wing_basis)
		HothGeometry.add_cyl(st, wing_center + Vector3(0.20 * s2, 0.0, 0.0), 1.08, 1.08, 0.045, 6, panel_edge, wing_basis)
		for k in 4:
			var spoke := Basis(Vector3(1.0, 0.0, 0.0), float(k) * PI / 4.0)
			HothGeometry.add_box_basis(st, wing_center, Vector3(0.42, 4.86, 0.17), frame, spoke)
		HothGeometry.add_cyl(st, wing_center, 0.52, 0.52, 0.46, 8, frame, wing_basis)
		HothGeometry.add_cyl(st, wing_center + Vector3(s2 * 0.24, 0.0, 0.0), 0.24, 0.30, 0.14, 8, frame_dark, wing_basis)
		# Sechs Eck-Bolzen auf dem Rahmen.
		for k in 6:
			var a := TAU * float(k) / 6.0 + PI / 6.0
			HothGeometry.add_box(st, wing_center + Vector3(0.0, cos(a) * 2.48, sin(a) * 2.48), Vector3(0.30, 0.34, 0.34), frame_dark)

	# Zwei facettierte Ionentriebwerke mit Düsenring am Heck.
	for sx in [-1.0, 1.0]:
		var ex: float = float(sx) * 0.26
		HothGeometry.add_cyl(st, Vector3(ex, 0.0, 0.98), 0.15, 0.25, 0.34, 8, frame_dark, axis_z)
		HothGeometry.add_cyl(st, Vector3(ex, 0.0, 1.14), 0.11, 0.17, 0.10, 8, glass, axis_z)
	_add_body_mesh(HothGeometry.commit(st, hull))

	# Zwei Ionentriebwerke mit kurzen Leuchtspuren.
	_make_engine_material(Color(0.62, 0.84, 1.0), Color(0.50, 0.78, 1.0), 3.2)
	_add_engine_glow(Vector3(-0.26, 0.0, 1.06), Vector3(0.22, 0.22, 0.30))
	_add_engine_glow(Vector3(0.26, 0.0, 1.06), Vector3(0.22, 0.22, 0.30))
	_make_trail_material(Color(0.45, 0.72, 1.0, 0.50))
	_add_trail(Vector3(-0.26, 0.0, 2.9), Vector3(0.085, 0.085, 2.5))
	_add_trail(Vector3(0.26, 0.0, 2.9), Vector3(0.085, 0.085, 2.5))


func _build_xwing() -> void:
	var hull := _hull_material()
	var st := HothGeometry.begin()
	var white := Color(0.62, 0.65, 0.72)
	var top_light := Color(0.70, 0.73, 0.78)
	var side_gray := Color(0.46, 0.50, 0.58)
	var belly := Color(0.28, 0.32, 0.40)
	var dark := Color(0.12, 0.15, 0.21)
	var metal := Color(0.28, 0.32, 0.40)
	var red := Color(0.62, 0.10, 0.06)
	var glass_top := Color(0.11, 0.23, 0.42)
	var glass_side := Color(0.06, 0.13, 0.26)
	var axis_z := Basis(Vector3(1.0, 0.0, 0.0), PI * 0.5)

	# --- Rumpf: spitz zulaufende Nase, breite Mitte, verjüngtes Heck -----------------
	_loft(st, -3.25, -0.04, 0.05, 0.05, -2.50, -0.04, 0.17, 0.14, top_light, white, belly, true, false)
	_loft(st, -2.50, -0.04, 0.17, 0.14, -1.62, -0.03, 0.30, 0.25, top_light, white, belly)
	# Rotes Lackband um die Nase (leicht erhaben).
	_loft(st, -1.62, -0.03, 0.315, 0.262, -1.34, -0.03, 0.332, 0.282, red, red, red)
	_loft(st, -1.34, -0.03, 0.33, 0.28, -1.02, -0.02, 0.36, 0.30, top_light, white, belly)
	_loft(st, -1.02, -0.02, 0.36, 0.30, 0.90, 0.02, 0.43, 0.36, top_light, white, belly)
	_loft(st, 0.90, 0.02, 0.43, 0.36, 1.50, 0.03, 0.40, 0.33, side_gray, white, belly)
	_loft(st, 1.50, 0.03, 0.40, 0.33, 1.86, 0.03, 0.30, 0.26, dark, dark, dark, false, true)
	# Sensorzapfen an der Nase und Unterrumpf-Details.
	HothGeometry.add_cyl(st, Vector3(0.0, -0.04, -3.42), 0.012, 0.05, 0.42, 6, dark, axis_z)
	HothGeometry.add_box(st, Vector3(0.0, -0.30, -1.20), Vector3(0.36, 0.10, 0.95), metal)
	for sx in [-1.0, 1.0]:
		HothGeometry.add_box(st, Vector3(float(sx) * 0.33, -0.20, -0.50), Vector3(0.14, 0.16, 0.52), side_gray)

	# --- Cockpitkanzel (facettiert) mit Rahmenstreben --------------------------------
	_loft(st, -0.95, 0.315, 0.16, 0.015, -0.35, 0.385, 0.205, 0.12, glass_top, glass_side, glass_side)
	_loft(st, -0.35, 0.385, 0.205, 0.12, 0.30, 0.36, 0.20, 0.04, glass_top, glass_side, glass_side)
	_loft(st, 0.30, 0.36, 0.20, 0.04, 0.44, 0.36, 0.17, 0.012, glass_top, glass_side, glass_side)
	for sx in [-1.0, 1.0]:
		HothGeometry.add_box_basis(st, Vector3(float(sx) * 0.205, 0.42, -0.27), Vector3(0.045, 0.05, 1.22), white, Basis(Vector3(1.0, 0.0, 0.0), 0.0))
	HothGeometry.add_box(st, Vector3(0.0, 0.46, -0.66), Vector3(0.36, 0.05, 0.07), white)
	HothGeometry.add_box(st, Vector3(0.0, 0.535, -0.22), Vector3(0.44, 0.05, 0.07), white)
	HothGeometry.add_box(st, Vector3(0.0, 0.445, 0.36), Vector3(0.40, 0.05, 0.07), white)

	# --- Astromech: facettierte Kuppel im Sockel (Geodät-Kuppel statt Kugelraster) ----
	HothGeometry.add_cyl(st, Vector3(0.0, 0.375, 0.72), 0.24, 0.26, 0.10, 8, white)
	HothGeometry.add_icosphere(st, Vector3(0.0, 0.48, 0.72), 0.215, Color(0.30, 0.52, 0.84), 1, Basis.from_scale(Vector3(1.0, 0.86, 1.0)))
	HothGeometry.add_cyl(st, Vector3(0.0, 0.40, 0.72), 0.25, 0.27, 0.07, 8, side_gray)

	# --- Heckplatte und vier Triebwerksgehäuse ---------------------------------------
	HothGeometry.add_box(st, Vector3(0.0, 0.14, 1.56), Vector3(0.66, 0.40, 0.36), dark)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var ex: float = float(sx) * 0.36
			var ey: float = float(sy) * 0.27
			HothGeometry.add_cyl(st, Vector3(ex, ey, 0.86), 0.21, 0.24, 0.95, 8, metal, axis_z)
			HothGeometry.add_cyl(st, Vector3(ex, ey, 0.46), 0.27, 0.27, 0.12, 8, dark, axis_z)
			HothGeometry.add_cyl(st, Vector3(ex, ey, 1.40), 0.15, 0.22, 0.24, 8, dark, axis_z)
			HothGeometry.add_cyl(st, Vector3(ex, ey, 1.54), 0.11, 0.15, 0.08, 8, Color(0.10, 0.12, 0.17), axis_z)
			# Strebe vom Rumpf zum Triebwerk.
			HothGeometry.add_box_basis(st, Vector3(ex * 0.55, ey * 0.55, 0.98), Vector3(0.50, 0.08, 0.12), metal, Basis(Vector3(0.0, 0.0, 1.0), atan2(ey, ex)))

	# --- Vier X-förmig gestellte Flügel mit roten Streifen und Kanonen ---------------
	var wing_color := Color(0.64, 0.67, 0.73)
	var wing_dark := Color(0.36, 0.40, 0.48)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var sxf: float = float(sx)
			var syf: float = float(sy)
			var wb := Basis(Vector3(0.0, 0.0, 1.0), sxf * syf * 0.38)
			var center := Vector3(0.0, syf * 0.16, 0.22) + wb * Vector3(sxf * 0.99, 0.0, 0.0)
			var w := func(lx: float, ly: float, lz: float) -> Vector3:
				return center + wb * Vector3(sxf * lx, ly, lz)
			# Trapezförmige, zur Spitze verjüngte Flügelfläche aus klaren Facetten
			# (Wurzel breit, Spitze schmal und dünner) statt eines Quaders.
			var n_top: Vector3 = wb * Vector3.UP
			var n_bot: Vector3 = -n_top
			var root_le: Vector3 = w.call(0.0, 0.046, -0.86)
			var root_te: Vector3 = w.call(0.0, 0.046, 0.78)
			var tip_le: Vector3 = w.call(2.0, 0.027, -0.52)
			var tip_te: Vector3 = w.call(2.0, 0.027, 0.56)
			var root_le_b: Vector3 = w.call(0.0, -0.046, -0.86)
			var root_te_b: Vector3 = w.call(0.0, -0.046, 0.78)
			var tip_le_b: Vector3 = w.call(2.0, -0.027, -0.52)
			var tip_te_b: Vector3 = w.call(2.0, -0.027, 0.56)
			HothGeometry.add_quad(st, root_le, tip_le, tip_te, root_te, wing_color, n_top)
			HothGeometry.add_quad(st, root_le_b, root_te_b, tip_te_b, tip_le_b, wing_dark, n_bot)
			HothGeometry.add_quad(st, root_le_b, tip_le_b, tip_le, root_le, wing_dark, wb * Vector3(0.0, 0.0, -1.0))
			HothGeometry.add_quad(st, root_te_b, root_te, tip_te, tip_te_b, wing_dark, wb * Vector3(0.0, 0.0, 1.0))
			HothGeometry.add_quad(st, tip_le_b, tip_te_b, tip_te, tip_le, wing_color, wb * Vector3(sxf, 0.0, 0.0))
			HothGeometry.add_quad(st, root_le_b, root_le, root_te, root_te_b, wing_dark, wb * Vector3(-sxf, 0.0, 0.0))
			# Wurzelverkleidung: facettierter Keil zwischen Rumpf und Flügelwurzel.
			var p_in_le_t: Vector3 = w.call(-0.90, 0.10, -0.22)
			var p_in_te_t: Vector3 = w.call(-0.90, 0.10, 0.42)
			var p_out_le_t: Vector3 = w.call(-0.36, 0.12, -0.22)
			var p_out_te_t: Vector3 = w.call(-0.36, 0.12, 0.74)
			var p_in_le_b: Vector3 = w.call(-0.90, -0.10, -0.22)
			var p_in_te_b: Vector3 = w.call(-0.90, -0.10, 0.42)
			var p_out_le_b: Vector3 = w.call(-0.36, -0.12, -0.22)
			var p_out_te_b: Vector3 = w.call(-0.36, -0.12, 0.74)
			HothGeometry.add_quad(st, p_in_le_t, p_out_le_t, p_out_te_t, p_in_te_t, wing_dark, n_top)
			HothGeometry.add_quad(st, p_in_le_b, p_in_te_b, p_out_te_b, p_out_le_b, wing_dark, n_bot)
			HothGeometry.add_quad(st, p_in_le_b, p_out_le_b, p_out_le_t, p_in_le_t, wing_dark, wb * Vector3(0.0, 0.0, -1.0))
			HothGeometry.add_quad(st, p_in_te_b, p_in_te_t, p_out_te_t, p_out_te_b, wing_dark, wb * Vector3(0.0, 0.0, 1.0))
			HothGeometry.add_quad(st, p_in_le_b, p_in_le_t, p_in_te_t, p_in_te_b, wing_dark, wb * Vector3(-sxf, 0.0, 0.0))
			HothGeometry.add_quad(st, p_out_le_b, p_out_te_b, p_out_te_t, p_out_le_t, wing_dark, wb * Vector3(sxf, 0.0, 0.0))

			# Zwei rote Streifen auf der Flügeloberseite (folgen der Fläche).
			for stripe in [[0.19, 0.49], [0.66, 0.78]]:
				var lx0: float = stripe[0]
				var lx1: float = stripe[1]
				var y0: float = lerpf(0.046, 0.027, lx0 / 2.0) + 0.010
				var y1: float = lerpf(0.046, 0.027, lx1 / 2.0) + 0.010
				HothGeometry.add_quad(st, w.call(lx0, y0, -0.62), w.call(lx1, y1, -0.62), w.call(lx1, y1, 0.66), w.call(lx0, y0, 0.66), red, n_top)
			# Facettierte Kanone am Flügelende: Gehäuse, Lauf, Kühlringe, Mündung.
			HothGeometry.add_box_basis(st, w.call(1.0, 0.0, -0.48), Vector3(0.18, 0.17, 0.66), wing_dark, wb)
			HothGeometry.add_cyl(st, w.call(1.0, 0.0, -1.12), 0.035, 0.055, 2.06, 6, dark, axis_z)
			for k in 3:
				HothGeometry.add_cyl(st, w.call(1.0, 0.0, -1.20 - float(k) * 0.20), 0.075, 0.075, 0.07, 6, metal, axis_z)
			HothGeometry.add_cyl(st, w.call(1.0, 0.0, -2.12), 0.055, 0.07, 0.16, 6, red, axis_z)
			HothGeometry.add_box_basis(st, w.call(1.0, 0.0, 0.58), Vector3(0.13, 0.11, 0.38), red, wb)
	_add_body_mesh(HothGeometry.commit(st, hull))

	_make_engine_material(Color(1.0, 0.72, 0.45), Color(1.0, 0.60, 0.34), 2.3)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var p := Vector3(float(sx) * 0.36, float(sy) * 0.27, 1.42)
			_add_engine_glow(p, Vector3(0.14, 0.14, 0.26))
	_make_trail_material(Color(1.0, 0.66, 0.42, 0.40))
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var tp := Vector3(float(sx) * 0.36, float(sy) * 0.27, 2.95)
			_add_trail(tp, Vector3(0.058, 0.058, 2.0))


## Flackern der Triebwerke und der Schweife (vom SpaceBackdrop je Frame gerufen).
func pulse_engines(time: float, phase: float) -> void:
	if _engine_mat != null:
		_engine_mat.emission_energy_multiplier = _engine_base_energy * (0.86 + 0.20 * sin(time * 7.0 + phase) + 0.08 * sin(time * 16.0 + phase * 1.7))
	for i in _engine_nodes.size():
		var node := _engine_nodes[i]
		var base := _engine_base_scales[i]
		var f := 0.82 + 0.28 * (0.5 + 0.5 * sin(time * 6.2 + phase + float(i) * 1.1))
		node.scale = Vector3(base.x, base.y, base.z * f)
	if _trail_mat != null:
		_trail_mat.albedo_color.a = _trail_base_alpha * (0.80 + 0.20 * sin(time * 5.3 + phase * 0.7))


func get_kind() -> String:
	return kind


func get_engine_count() -> int:
	return _engine_nodes.size()
