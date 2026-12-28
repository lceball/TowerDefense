class_name HologramProjector
extends Node3D
## Vollstaendig neu gestalteter holografischer Projektionschip.
##
## Physisch anmutende Kommando-Konsole: gestufter Metall-Dais mit mehreren Ringen,
## 12 Leiterkanaelen (MultiMesh), 24 Deck-Klammern, 6 Emitter-Pylonen mit Linsen,
## 4 Stabilisierungspods, zentralem Energie-Kern mit Linse, vier konzentrischen
## Leuchtringen, drei rotierenden Gantry-Ringen, Status-LED-Kranz, Projektionskegel
## (Kern + Mantel + Halo), Partikel-MultiMesh und Kernlicht. Die Aktivierung ist
## gestaffelt: LEDs -> Kern -> Ringe -> Strahl. Keine externen Assets.

const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
const LED_COUNT := 12
const BEAM_HEIGHT := 4.55
const MOTE_COUNT := 26

const CYAN := Color(0.36, 0.84, 1.0)
const DEEP_BLUE := Color(0.18, 0.50, 0.98)
const WARM := Color(1.0, 0.68, 0.28)
const ICE_WHITE := Color(0.66, 0.94, 1.0)

var activation := 0.0
var beam_energy := 1.0
var beam_span := 2.74
var zoom_boost := 0.0
var reduce_motion := false
var built := false

var _time := 0.0
var _core_mat: StandardMaterial3D
var _core_lens_mat: StandardMaterial3D
var _ring_mats: Array[StandardMaterial3D] = []
var _trace_mat: StandardMaterial3D
var _led_mats: Array[StandardMaterial3D] = []
var _led_states: Array[float] = []
var _pylon_mat: ShaderMaterial
var _pylon_tip_mat: StandardMaterial3D
var _gantry_mats: Array[StandardMaterial3D] = []
var _beam_mat: ShaderMaterial
var _core_beam_mat: ShaderMaterial
var _halo_beam_mat: ShaderMaterial
var _beam: MeshInstance3D
var _core_beam: MeshInstance3D
var _halo_beam: MeshInstance3D
var _gantry_nodes: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _mote_mesh: MultiMesh
var _motes: Array[Dictionary] = []
var _metal_dark: ShaderMaterial
var _metal_mid: ShaderMaterial
var _metal_light: ShaderMaterial
var _metal_black: ShaderMaterial
var _mesh_cache: Dictionary = {}
var _glow_power := 0.0
var _beam_build := 0.0
var _core_power := 0.0
var _ring_power := 0.0
var _was_active := false


func _ready() -> void:
	if not built:
		_build()


## Facettiertes Hologramm-Metall aus der zentralen Materialbibliothek: matte bis
## seidige Flächen, kräftige Facettentöne und harte Kanten statt glatter PBR-Optik.
func _make_metal(color: Color, metallic := 0.55, roughness := 0.40) -> ShaderMaterial:
	return SurfaceLibrary.colored("holo_metal_lp", color, {
		"metallic_base": clampf(metallic, 0.0, 0.80), "roughness_base": clampf(roughness, 0.24, 0.92),
		"facet_tint": 0.32, "facet_edge": 0.58,
	})


func _make_emitter(base: Color, additive := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = base
	mat.disable_receive_shadows = true
	if additive:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(base.r, base.g, base.b, 0.0)
	mat.set_meta("base_color", base)
	return mat


func _set_glow(mat: StandardMaterial3D, power: float, alpha := 1.0) -> void:
	var base: Color = mat.get_meta("base_color", CYAN)
	var k := clampf(power, 0.0, 2.4)
	if mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
		mat.albedo_color = Color(base.r * k, base.g * k, base.b * k, clampf(alpha, 0.0, 1.0))
	else:
		mat.albedo_color = Color(clampf(base.r * k, 0.0, 1.6), clampf(base.g * k, 0.0, 1.6), clampf(base.b * k, 0.0, 1.6), 1.0)


## Abgeschrägte Trommel (Low-Poly-Zylinder): Der Mantel läuft oben und unten in
## eine schmale Fase aus, sodass der Rand eine eigene Lichtfacette bekommt.
func _beveled_cyl_mesh(r_top: float, r_bottom: float, height: float, sides: int, bevel: float) -> ArrayMesh:
	var key := "bcyl|%.3f|%.3f|%.3f|%d|%.3f" % [r_top, r_bottom, height, sides, bevel]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := HothGeometry.begin()
	var hh := height * 0.5
	var bev := clampf(bevel, 0.0, minf(height * 0.3, minf(r_top, r_bottom) * 0.35))
	# Ringe von unten nach oben: (y, Radius).
	var ys: Array[float] = [-hh, -hh + bev, hh - bev, hh]
	var rs: Array[float] = [maxf(r_bottom - bev, 0.001), r_bottom, r_top, maxf(r_top - bev, 0.001)]
	for k in 3:
		for s in sides:
			var a0 := TAU * float(s) / float(sides)
			var a1 := TAU * float(s + 1) / float(sides)
			var am := (a0 + a1) * 0.5
			var out := Vector3(cos(am), (0.35 if k == 0 else (-0.35 if k == 2 else 0.0)), sin(am))
			var p00 := Vector3(cos(a0) * float(rs[k]), float(ys[k]), sin(a0) * float(rs[k]))
			var p01 := Vector3(cos(a1) * float(rs[k]), float(ys[k]), sin(a1) * float(rs[k]))
			var p10 := Vector3(cos(a0) * float(rs[k + 1]), float(ys[k + 1]), sin(a0) * float(rs[k + 1]))
			var p11 := Vector3(cos(a1) * float(rs[k + 1]), float(ys[k + 1]), sin(a1) * float(rs[k + 1]))
			HothGeometry.add_quad(st, p00, p01, p11, p10, Color.WHITE, out)
	# Deckel oben und unten als Facettenfächer.
	for s in sides:
		var a0 := TAU * float(s) / float(sides)
		var a1 := TAU * float(s + 1) / float(sides)
		HothGeometry.add_tri(st, Vector3(0.0, hh, 0.0), Vector3(cos(a0) * float(rs[3]), hh, sin(a0) * float(rs[3])), Vector3(cos(a1) * float(rs[3]), hh, sin(a1) * float(rs[3])), Color.WHITE, Vector3.UP)
		HothGeometry.add_tri(st, Vector3(0.0, -hh, 0.0), Vector3(cos(a0) * float(rs[0]), -hh, sin(a0) * float(rs[0])), Vector3(cos(a1) * float(rs[0]), -hh, sin(a1) * float(rs[0])), Color.WHITE, Vector3.DOWN)
	var mesh := HothGeometry.commit(st)
	_mesh_cache[key] = mesh
	return mesh


func _add_cyl(parent: Node3D, node_name: String, r_top: float, r_bottom: float, height: float, y: float, mat: Material, segments := 12) -> MeshInstance3D:
	# Bewusst wenige, klar sichtbare Facetten (8–12 Seiten) mit abgeschrägtem Rand.
	var sides := clampi(segments, 8, 12)
	var mesh := _beveled_cyl_mesh(r_top, r_bottom, height, sides, minf(0.045, height * 0.22))
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = Vector3(0.0, y, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Abgeschrägter Quader als facettiertes Mesh (44 Dreiecke) mit Cache.
func _chamfer_mesh(box_size: Vector3, bevel := -1.0) -> ArrayMesh:
	var key := "cham|%.3f|%.3f|%.3f|%.3f" % [box_size.x, box_size.y, box_size.z, bevel]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := HothGeometry.begin()
	HothGeometry.add_chamfer_box_basis(st, Vector3.ZERO, box_size, Color.WHITE, Basis.IDENTITY, bevel)
	var mesh := HothGeometry.commit(st)
	_mesh_cache[key] = mesh
	return mesh


## Verjüngter Prismenkörper (Sockel breit, Kopf schmal und leicht versetzt) für
## Emitter-Pylonen und Stabilisierungspods: klare Kristallform statt Quader.
func _tapered_mesh(box_size: Vector3, top_scale := 0.55, top_shift_z := 0.0) -> ArrayMesh:
	var key := "taper|%.3f|%.3f|%.3f|%.3f|%.3f" % [box_size.x, box_size.y, box_size.z, top_scale, top_shift_z]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := HothGeometry.begin()
	var hx := box_size.x * 0.5
	var hy := box_size.y * 0.5
	var hz := box_size.z * 0.5
	var tx := hx * top_scale
	var tz := hz * top_scale
	var b0 := Vector3(-hx, -hy, -hz)
	var b1 := Vector3(hx, -hy, -hz)
	var b2 := Vector3(hx, -hy, hz)
	var b3 := Vector3(-hx, -hy, hz)
	var t0 := Vector3(-tx, hy, -tz + top_shift_z)
	var t1 := Vector3(tx, hy, -tz + top_shift_z)
	var t2 := Vector3(tx, hy, tz + top_shift_z)
	var t3 := Vector3(-tx, hy, tz + top_shift_z)
	HothGeometry.add_quad(st, t0, t1, t2, t3, Color.WHITE, Vector3.UP)
	HothGeometry.add_quad(st, b3, b2, b1, b0, Color.WHITE, Vector3.DOWN)
	HothGeometry.add_quad(st, b3, b2, t2, t3, Color.WHITE, Vector3.BACK)
	HothGeometry.add_quad(st, b1, b0, t0, t1, Color.WHITE, Vector3.FORWARD)
	HothGeometry.add_quad(st, b0, b3, t3, t0, Color.WHITE, Vector3.LEFT)
	HothGeometry.add_quad(st, b2, b1, t1, t2, Color.WHITE, Vector3.RIGHT)
	var mesh := HothGeometry.commit(st)
	_mesh_cache[key] = mesh
	return mesh


func _add_box(parent: Node3D, node_name: String, box_size: Vector3, pos: Vector3, mat: Material, rot_y := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = _chamfer_mesh(box_size)
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = rot_y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_tapered(parent: Node3D, node_name: String, box_size: Vector3, pos: Vector3, mat: Material, rot_y: float, top_scale: float, top_shift_z: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = _tapered_mesh(box_size, top_scale, top_shift_z)
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = rot_y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_torus(parent: Node3D, node_name: String, inner: float, outer: float, y: float, mat: Material, rings := 20, ring_segs := 4) -> MeshInstance3D:
	var mesh := HothGeometry.build_torus_mesh(inner, outer, rings, ring_segs)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = Vector3(0.0, y, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_multimesh(parent: Node3D, node_name: String, mesh: Mesh, transforms: Array[Transform3D], mat: Material, aabb: AABB) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = transforms.size()
	mm.mesh = mesh
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = aabb
	parent.add_child(mmi)
	return mmi


func _build() -> void:
	if built:
		return
	built = true
	# Seidige Low-Poly-Metalle mit klaren Facetten (Metallic 0,40–0,58, Rauheit 0,36–0,54).
	_metal_dark = _make_metal(Color(0.070, 0.145, 0.225), 0.58, 0.42)
	_metal_mid = _make_metal(Color(0.125, 0.245, 0.355), 0.56, 0.38)
	_metal_light = _make_metal(Color(0.220, 0.380, 0.490), 0.52, 0.36)
	_metal_black = _make_metal(Color(0.040, 0.080, 0.135), 0.40, 0.54)

	# --- Gestufter Sockel / Kommandotisch ---------------------------------
	_add_cyl(self, "OuterDais", 2.72, 2.82, 0.12, -0.20, _metal_black, 12)
	_add_torus(self, "DaisTrim", 2.58, 2.68, -0.125, _metal_light, 28, 4)
	_add_cyl(self, "BaseRing", 2.36, 2.44, 0.16, -0.09, _metal_dark, 12)
	_add_cyl(self, "StepPlate", 1.98, 2.06, 0.13, 0.005, _metal_mid, 12)
	_add_cyl(self, "InnerDeck", 1.46, 1.52, 0.11, 0.085, _metal_dark, 12)
	_add_cyl(self, "EmitterWell", 0.88, 0.94, 0.09, 0.135, _metal_black, 12)

	# --- Energiezentrum ----------------------------------------------------
	_core_mat = _make_emitter(CYAN)
	_core_lens_mat = _make_emitter(ICE_WHITE)
	_add_cyl(self, "CoreChamber", 0.58, 0.64, 0.075, 0.165, _core_mat, 10)
	var lens := HothGeometry.build_icosphere_mesh(0.52, 2)
	var lens_mi := MeshInstance3D.new()
	lens_mi.name = "CoreLens"
	lens_mi.mesh = lens
	lens_mi.material_override = _core_lens_mat
	lens_mi.position = Vector3(0.0, 0.195, 0.0)
	lens_mi.scale = Vector3(1.0, 0.16, 1.0)
	lens_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lens_mi)

	# --- Konzentrische Leuchtringe -----------------------------------------
	var ring_specs := [
		[0.70, 0.742, 0.208, 0.95],
		[1.03, 1.070, 0.162, 0.82],
		[1.42, 1.458, 0.128, 0.62],
		[1.84, 1.872, 0.032, 0.42],
	]
	for i in ring_specs.size():
		var spec: Array = ring_specs[i]
		var col: Color = CYAN.lerp(DEEP_BLUE, float(i) / 4.5)
		var mat := _make_emitter(col)
		_ring_mats.append(mat)
		mat.set_meta("power", 0.0)
		mat.set_meta("factor", float(spec[3]))
		_add_torus(self, "EnergyRing%d" % i, float(spec[0]), float(spec[1]), float(spec[2]), mat, 24, 4)

	# Fokussierlinsenkranz um den Kern.
	var lens_ring_mat := _make_emitter(CYAN.lerp(ICE_WHITE, 0.45))
	_ring_mats.append(lens_ring_mat)
	lens_ring_mat.set_meta("power", 0.0)
	lens_ring_mat.set_meta("factor", 0.55)
	_add_torus(self, "LensArray", 0.46, 0.515, 0.235, lens_ring_mat, 20, 4)

	# --- 12 Leiterkanaele + Kontaktpads als MultiMesh ----------------------
	_trace_mat = _make_emitter(Color(0.22, 0.58, 0.94))
	var channel_mesh := _chamfer_mesh(Vector3(0.036, 0.014, 0.86), 0.006)
	var traces: Array[Transform3D] = []
	var pads: Array[Transform3D] = []
	var pad_mesh := _chamfer_mesh(Vector3(0.10, 0.030, 0.075), 0.010)
	for i in 12:
		var ang := TAU * float(i) / 12.0 + 0.12
		var rot := Basis(Vector3.UP, ang)
		traces.append(Transform3D(rot, Vector3(sin(ang) * 1.20, 0.142, cos(ang) * 1.20)))
		pads.append(Transform3D(rot, Vector3(sin(ang) * 0.96, 0.148, cos(ang) * 0.96)))
		pads.append(Transform3D(rot, Vector3(sin(ang) * 1.52, 0.148, cos(ang) * 1.52)))
	_add_multimesh(self, "RadialChannels", channel_mesh, traces, _trace_mat, AABB(Vector3(-2.2, 0.10, -2.2), Vector3(4.4, 0.10, 4.4)))
	_add_multimesh(self, "ContactPads", pad_mesh, pads, _trace_mat, AABB(Vector3(-2.2, 0.10, -2.2), Vector3(4.4, 0.10, 4.4)))

	# --- 24 Deck-Klammern (MultiMesh, Metall) ------------------------------
	var stud_mesh := _chamfer_mesh(Vector3(0.15, 0.050, 0.075), 0.014)
	var studs: Array[Transform3D] = []
	for i in 24:
		var ang := TAU * float(i) / 24.0
		studs.append(Transform3D(Basis(Vector3.UP, ang), Vector3(sin(ang) * 1.76, 0.093, cos(ang) * 1.76)))
	_add_multimesh(self, "DeckStuds", stud_mesh, studs, _metal_light, AABB(Vector3(-2.0, 0.04, -2.0), Vector3(4.0, 0.10, 4.0)))

	# --- 48 Rand-Ticks (MultiMesh, helles Metall) --------------------------
	var tick_mesh := _chamfer_mesh(Vector3(0.028, 0.020, 0.15), 0.007)
	var ticks: Array[Transform3D] = []
	for i in 48:
		var ang := TAU * float(i) / 48.0
		var long_tick := i % 4 == 0
		var sc := 1.55 if long_tick else 0.85
		ticks.append(Transform3D(Basis(Vector3.UP, ang).scaled(Vector3(1.0, 1.0, sc)), Vector3(sin(ang) * 2.14, 0.075, cos(ang) * 2.14)))
	_add_multimesh(self, "RimTicks", tick_mesh, ticks, _metal_light, AABB(Vector3(-2.4, 0.03, -2.4), Vector3(4.8, 0.10, 4.8)))

	# --- Gepanzerte Sockelrippen und Nietenkranz (MultiMesh, Metall) --------
	var rib_mesh := _chamfer_mesh(Vector3(0.26, 0.085, 0.40), 0.035)
	var ribs: Array[Transform3D] = []
	for i in 12:
		var ang := TAU * float(i) / 12.0 + 0.13
		ribs.append(Transform3D(Basis(Vector3.UP, ang), Vector3(sin(ang) * 2.62, -0.135, cos(ang) * 2.62)))
	_add_multimesh(self, "DaisArmor", rib_mesh, ribs, _metal_light, AABB(Vector3(-2.95, -0.20, -2.95), Vector3(5.9, 0.16, 5.9)))
	var bolt_mesh := _chamfer_mesh(Vector3(0.11, 0.05, 0.11), 0.022)
	var bolts: Array[Transform3D] = []
	for i in 24:
		var ang := TAU * float(i) / 24.0 + 0.07
		bolts.append(Transform3D(Basis(Vector3.UP, ang + PI * 0.25), Vector3(sin(ang) * 2.02, 0.078, cos(ang) * 2.02)))
	_add_multimesh(self, "DaisBolts", bolt_mesh, bolts, _metal_dark, AABB(Vector3(-2.2, 0.03, -2.2), Vector3(4.4, 0.09, 4.4)))

	# --- 6 Emitter-Pylonen mit Linsenspitzen (verjüngte Facettenprismen) ---
	_pylon_mat = _metal_mid
	_pylon_tip_mat = _make_emitter(CYAN.lerp(ICE_WHITE, 0.25))
	for i in 6:
		var ang := TAU * float(i) / 6.0 + TAU / 12.0
		var r := 1.12
		var pylon := _add_tapered(self, "EmitterPylon%d" % i, Vector3(0.20, 0.34, 0.26), Vector3(sin(ang) * r, 0.255, cos(ang) * r), _pylon_mat, ang, 0.52, -0.035)
		pylon.rotation.x = deg_to_rad(-16.0)
		var tip := _add_box(self, "EmitterTip%d" % i, Vector3(0.085, 0.095, 0.115), Vector3(sin(ang) * (r - 0.09), 0.43, cos(ang) * (r - 0.09)), _pylon_tip_mat, ang)
		tip.rotation.x = deg_to_rad(-28.0)

	# --- 4 Stabilisierungspods an den Diagonalen (Facettenkörper) ----------
	for i in 4:
		var ang := TAU * (float(i) + 0.5) / 4.0
		var r := 2.16
		_add_tapered(self, "Pod%d" % i, Vector3(0.50, 0.18, 0.66), Vector3(sin(ang) * r, 0.005, cos(ang) * r), _metal_mid, ang, 0.80, 0.0)
		_add_tapered(self, "Cap%d" % i, Vector3(0.34, 0.07, 0.46), Vector3(sin(ang) * r, 0.125, cos(ang) * r), _metal_dark, ang, 0.66, 0.0)
		_add_box(self, "Strip%d" % i, Vector3(0.05, 0.035, 0.50), Vector3(sin(ang) * (r - 0.10), 0.166, cos(ang) * (r - 0.10)), _trace_mat if i % 2 == 0 else _make_emitter(WARM), ang)

	# --- Status-LEDs (nacheinander aktiviert) ------------------------------
	for i in LED_COUNT:
		var ang := TAU * float(i) / float(LED_COUNT)
		var color := CYAN.lerp(DEEP_BLUE, 0.22)
		if i == 2 or i == 8:
			color = WARM
		var mat := _make_emitter(color)
		_led_mats.append(mat)
		_led_states.append(0.0)
		_add_box(self, "StatusLED%02d" % i, Vector3(0.18, 0.040, 0.26), Vector3(sin(ang) * 2.26, 0.020, cos(ang) * 2.26), mat, ang)

	# --- Rotierende Gantry-Ringe -------------------------------------------
	for i in 4:
		var mat := _make_emitter(CYAN.lerp(ICE_WHITE, 0.2 + 0.1 * float(i)))
		_gantry_mats.append(mat)
		var mi := MeshInstance3D.new()
		mi.name = "GantryRing%d" % i
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_override = mat
		match i:
			0:
				mi.mesh = HothGeometry.build_ring_mesh(1.54, 1.60, 36, 0.0, 3)
				mi.position = Vector3(0.0, 0.34, 0.0)
			1:
				mi.mesh = HothGeometry.build_ring_mesh(1.90, 1.95, 40, 0.0, 5)
				mi.position = Vector3(0.0, 0.055, 0.0)
			2:
				mi.mesh = HothGeometry.build_ring_mesh(0.94, 0.985, 28, 0.0, 4)
				mi.position = Vector3(0.0, 0.285, 0.0)
			_:
				mi.mesh = HothGeometry.build_ring_mesh(2.48, 2.535, 44, 0.0, 4)
				mi.position = Vector3(0.0, -0.065, 0.0)
		add_child(mi)
		_gantry_nodes.append(mi)

	# --- Projektionsstrahl (Kern, Mantel, Halo) ----------------------------
	_beam_mat = ShaderMaterial.new()
	_beam_mat.shader = preload("res://shaders/galaxy_projector_beam.gdshader")
	_beam_mat.set_shader_parameter("color", CYAN)
	_beam_mat.set_shader_parameter("energy", 0.0)
	_beam_mat.set_shader_parameter("boost", 0.80)
	_beam_mat.set_shader_parameter("beam_height", BEAM_HEIGHT)
	_beam = _build_beam("ProjectionBeam", 0.22, 0.72, _beam_mat)

	_core_beam_mat = ShaderMaterial.new()
	_core_beam_mat.shader = preload("res://shaders/galaxy_projector_beam.gdshader")
	_core_beam_mat.set_shader_parameter("color", ICE_WHITE)
	_core_beam_mat.set_shader_parameter("energy", 0.0)
	_core_beam_mat.set_shader_parameter("boost", 1.18)
	_core_beam_mat.set_shader_parameter("beam_height", BEAM_HEIGHT)
	_core_beam = _build_beam("ProjectionCore", 0.035, 0.16, _core_beam_mat)

	_halo_beam_mat = ShaderMaterial.new()
	_halo_beam_mat.shader = preload("res://shaders/galaxy_projector_beam.gdshader")
	_halo_beam_mat.set_shader_parameter("color", CYAN.lerp(DEEP_BLUE, 0.35))
	_halo_beam_mat.set_shader_parameter("energy", 0.0)
	_halo_beam_mat.set_shader_parameter("boost", 0.46)
	_halo_beam_mat.set_shader_parameter("beam_height", BEAM_HEIGHT)
	_halo_beam = _build_beam("ProjectionHalo", 0.42, 1.02, _halo_beam_mat)

	# --- Aufsteigende Energiepartikel (ein MultiMesh-Draw-Call) ------------
	_mote_mesh = MultiMesh.new()
	_mote_mesh.transform_format = MultiMesh.TRANSFORM_3D
	_mote_mesh.instance_count = MOTE_COUNT
	_mote_mesh.mesh = HothGeometry.build_icosphere_mesh(0.028, 0)
	var mmat := _make_emitter(Color(0.60, 0.92, 1.0), true)
	mmat.albedo_color = Color(0.55, 0.90, 1.0, 0.75)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "EnergyMotes"
	mmi.multimesh = _mote_mesh
	mmi.material_override = mmat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-3.0, 0.0, -3.0), Vector3(6.0, 5.6, 6.0))
	add_child(mmi)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in MOTE_COUNT:
		_motes.append({
			"angle": rng.randf_range(0.0, TAU),
			"radius": rng.randf_range(0.22, 1.15),
			"phase": rng.randf_range(0.0, 1.0),
			"speed": rng.randf_range(0.05, 0.10),
			"size": rng.randf_range(0.45, 1.05),
			"spin": rng.randf_range(-1.0, 1.0),
		})

	_light = OmniLight3D.new()
	_light.name = "CoreLight"
	_light.light_color = CYAN
	_light.light_energy = 0.0
	_light.omni_range = 8.5
	_light.omni_attenuation = 1.35
	_light.position = Vector3(0.0, 0.62, 0.0)
	add_child(_light)

	_apply_activation()


func _build_beam(node_name: String, base_radius: float, top_radius: float, mat: ShaderMaterial) -> MeshInstance3D:
	var mesh := HothGeometry.build_cyl_mesh(top_radius, base_radius, BEAM_HEIGHT, 16, false, false)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = Vector3(0.0, 0.22 + BEAM_HEIGHT * 0.5, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


# --- Steuerung -------------------------------------------------------------

func set_activation(value: float) -> void:
	activation = clampf(value, 0.0, 1.0)
	if built:
		_apply_activation()


func set_beam_energy(value: float) -> void:
	beam_energy = clampf(value, 0.0, 2.0)


func set_zoom_boost(value: float) -> void:
	zoom_boost = clampf(value, 0.0, 1.5)


## Sichtbare Strahlhoehe ab Chip-Oberflaeche bis zum Planetenmittelpunkt (Welt-Einheiten).
func set_beam_span(span: float) -> void:
	beam_span = clampf(span, 0.4, 7.5)


func set_reduce_motion(enabled: bool) -> void:
	reduce_motion = enabled


func reset_state() -> void:
	activation = 0.0
	beam_energy = 1.0
	zoom_boost = 0.0
	_time = 0.0
	_was_active = false
	for g in _gantry_nodes:
		if g != null:
			g.rotation.y = 0.0
	if built:
		_apply_activation()


## Aktivierungszustand einer Status-LED (0 = aus, 1 = an) fuer Tests und UI.
func led_activation_state(index: int) -> float:
	if index < 0 or index >= _led_states.size():
		return 0.0
	return _led_states[index]


func core_energy() -> float:
	return _core_power


func beam_visual_energy() -> float:
	return _beam_build


func chip_glow() -> float:
	return _glow_power


func _apply_activation() -> void:
	if not built:
		return
	_glow_power = smoothstep(0.0, 0.22, activation)
	_core_power = smoothstep(0.24, 0.60, activation)
	_ring_power = smoothstep(0.10, 0.50, activation)
	_beam_build = smoothstep(0.48, 0.88, activation)

	for i in LED_COUNT:
		# Status-LEDs zünden nacheinander (LED 0 ab 0.07, LED 11 ab 0.62), bevor der Strahl aufbaut.
		var start := 0.070 + float(i) * 0.050
		_led_states[i] = smoothstep(start, start + 0.120, activation)

	_set_glow(_trace_mat, _glow_power * 0.95)
	_set_glow(_pylon_tip_mat, 0.05 + 1.3 * _core_power)
	for i in _ring_mats.size():
		var mat := _ring_mats[i]
		var factor := float(mat.get_meta("factor", 0.6))
		mat.set_meta("power", _ring_power * factor)
		_set_glow(mat, _ring_power * factor)
	for i in LED_COUNT:
		_set_glow(_led_mats[i], 0.08 + 1.35 * _led_states[i] * (1.0 + 0.12 * zoom_boost))
	for i in _gantry_mats.size():
		_set_glow(_gantry_mats[i], 0.06 + _ring_power * (0.62 - 0.09 * float(i)))
	_update_dynamic_visuals(0.0)


func _process(delta: float) -> void:
	if not built:
		return
	if activation <= 0.001:
		if _was_active:
			_was_active = false
			_update_dynamic_visuals(delta)
		return
	_was_active = true
	_time += delta
	if not reduce_motion:
		var spins := [0.10, -0.075, 0.16, -0.05]
		for i in _gantry_nodes.size():
			var g := _gantry_nodes[i]
			if g != null:
				g.rotate_y(delta * (float(spins[i]) * (0.45 + 0.75 * _ring_power)))
	_update_dynamic_visuals(delta)


func _update_dynamic_visuals(_delta: float) -> void:
	var pulse := 0.5 + 0.5 * sin(_time * 2.4)
	var slow := 0.5 + 0.5 * sin(_time * 1.05 + 0.6)
	var active_boost := 1.0 + 0.24 * zoom_boost

	var cp := _core_power * (0.78 + 0.22 * pulse) * active_boost
	_set_glow(_core_mat, cp * 1.30)
	_set_glow(_core_lens_mat, (0.12 + cp * 1.70) * (0.85 + 0.15 * slow))
	_ring_mats[0].set_meta("power", _ring_power * 0.95 * (0.82 + 0.18 * slow) * active_boost)
	_set_glow(_ring_mats[0], _ring_power * 0.95 * (0.82 + 0.18 * slow) * active_boost)

	for i in LED_COUNT:
		var s := _led_states[i]
		if s <= 0.0:
			continue
		var flick := 1.0 + 0.06 * sin(_time * 3.0 + float(i) * 1.7)
		_set_glow(_led_mats[i], 0.08 + 1.35 * s * flick * active_boost)

	var build := _beam_build
	var beam_total := build * beam_energy * (1.0 + 0.18 * zoom_boost)
	var beam_visible := build > 0.01 and beam_energy > 0.01
	_beam.visible = beam_visible
	_core_beam.visible = beam_visible
	_halo_beam.visible = beam_visible
	if beam_visible:
		var span_scale := clampf(beam_span, 0.4, 7.5) / BEAM_HEIGHT
		var height_scale := span_scale * lerpf(0.06, 1.0, build)
		var widen := 1.0 + 0.04 * zoom_boost
		_beam.scale = Vector3(widen, height_scale, widen)
		_core_beam.scale = Vector3(1.0, height_scale, 1.0)
		_halo_beam.scale = Vector3(widen * 1.04, height_scale, widen * 1.04)
		_beam.position = Vector3(0.0, 0.22 + BEAM_HEIGHT * height_scale * 0.5, 0.0)
		_core_beam.position = _beam.position
		_halo_beam.position = _beam.position
		_beam_mat.set_shader_parameter("energy", clampf(beam_total * (0.78 + 0.12 * pulse), 0.0, 1.3))
		_core_beam_mat.set_shader_parameter("energy", clampf(beam_total * (0.66 + 0.16 * slow), 0.0, 1.4))
		_halo_beam_mat.set_shader_parameter("energy", clampf(beam_total * (0.64 + 0.20 * slow), 0.0, 1.0))
	_light.light_energy = (0.18 * _glow_power + 1.45 * _core_power + 0.45 * zoom_boost) * (0.90 + 0.10 * pulse)
	_update_motes()


func _update_motes() -> void:
	if _mote_mesh == null:
		return
	var mote_alpha := smoothstep(0.50, 0.82, activation)
	var mote_boost := 1.0 + 0.45 * zoom_boost
	for i in _motes.size():
		var m: Dictionary = _motes[i]
		if mote_alpha <= 0.005:
			_mote_mesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0.0, -50.0, 0.0)))
			continue
		var t := fposmod(float(m["phase"]) + _time * float(m["speed"]) * (0.7 if reduce_motion else 1.0), 1.0)
		var ang := float(m["angle"]) + t * 2.2 * float(m["spin"]) + _time * 0.10
		var rad := float(m["radius"]) * (0.55 + t * 0.70)
		var y := 0.26 + t * minf(beam_span, 3.4)
		var pos := Vector3(sin(ang) * rad, y, cos(ang) * rad)
		var fade := sin(t * PI)
		var s := float(m["size"]) * mote_alpha * fade * (0.85 + 0.30 * mote_boost)
		_mote_mesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(s, s, s)), pos))
	var mmi := get_node_or_null("EnergyMotes") as MultiMeshInstance3D
	if mmi != null and mmi.material_override is StandardMaterial3D:
		var p := (0.55 + 0.35 * sin(_time * 1.7)) * mote_boost
		(mmi.material_override as StandardMaterial3D).albedo_color = Color(0.50 * p, 0.86 * p, 1.0 * p, 0.72)
