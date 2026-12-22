class_name TowerVisual
extends Node3D
## Prozedurale 3D-Modelle der drei Turmtypen (Blaster, Ionenkanone, Artillerie) mit
## sichtbaren Upgrade-Stufen 1–3, Schussanimation (Lauf-Rückstoß, Mündungsfeuer),
## pulsierenden Leuchtteilen und schwenkbarem Kopf. Alle Teile entstehen ohne externe
## Dateien aus HothGeometry; Festkörper und Leuchtteile sind je zu einem Mesh gebündelt.

const SOLID_DARK := Color(0.08, 0.12, 0.18)
const SOLID_SLATE := Color(0.15, 0.22, 0.32)
const SOLID_MID := Color(0.24, 0.33, 0.45)
const SOLID_STEEL := Color(0.40, 0.50, 0.64)
const SOLID_LIGHT := Color(0.60, 0.69, 0.81)
const SNOW := Color(0.86, 0.91, 0.98)

const BLASTER_BODY := Color(0.46, 0.33, 0.12)
const BLASTER_LIGHT := Color(0.63, 0.48, 0.20)
const BLASTER_DARK := Color(0.23, 0.16, 0.06)
const ION_BODY := Color(0.10, 0.23, 0.39)
const ION_LIGHT := Color(0.26, 0.42, 0.62)
const ION_DARK := Color(0.04, 0.11, 0.21)
const ART_BODY := Color(0.38, 0.23, 0.11)
const ART_LIGHT := Color(0.56, 0.37, 0.19)
const ART_DARK := Color(0.15, 0.09, 0.05)

var tower_type: String = "blaster"
var level: int = 1

var _accent: Color = Color(0.96, 0.82, 0.26)
var _glow_tint: Color = Color(1.0, 0.88, 0.6)
var _flash_color: Color = Color(1.0, 0.86, 0.45)
var _flash_size: float = 0.30
var _flash_duration: float = 0.08
var _glow_base_energy: float = 2.2
var _pulse_speed: float = 2.6

var _solid_mat: StandardMaterial3D = null
var _glow_mat: StandardMaterial3D = null
var _flash_mat: StandardMaterial3D = null

var _head: Node3D = null
var _head_rest_y: float = 1.0
var _flash: MeshInstance3D = null

var _barrels: Array[Node3D] = []
var _muzzles: Array[Marker3D] = []
var _barrel_rest: Array[Vector3] = []
var _barrel_rest_rot: Array[float] = []
var _recoil: Array[float] = []
var _recoil_dist: Array[float] = []
var _pitch_kick: Array[float] = []
var _next_muzzle: int = 0

var _time: float = 0.0
var _flash_time: float = 0.0
var _kick: float = 0.0
var _phase: float = 0.0


## Baut das Modell für Typ und Stufe neu auf (Stufe 1–3).
func build(type: String, lvl: int) -> void:
	tower_type = type if GameData.is_tower_type(type) else "blaster"
	level = clampi(lvl, 1, 3)
	for child in get_children():
		remove_child(child)
		child.free()
	_barrels.clear()
	_muzzles.clear()
	_barrel_rest.clear()
	_barrel_rest_rot.clear()
	_recoil.clear()
	_recoil_dist.clear()
	_pitch_kick.clear()
	_next_muzzle = 0
	_flash = null
	_head = null
	_accent = GameData.tower_color(tower_type)
	_glow_tint = _accent.lightened(0.18)
	_phase = float(hash(tower_type) % 17) * 0.37
	_apply_type_tuning()
	_create_materials()

	var base_top := 1.0 + 0.07 * float(level - 1)
	var base_solid := HothGeometry.begin()
	var base_glow := HothGeometry.begin()
	_build_base(base_solid, base_glow, base_top)

	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, base_top, 0.0)
	add_child(_head)
	_head_rest_y = base_top

	var head_solid := HothGeometry.begin()
	var head_glow := HothGeometry.begin()
	match tower_type:
		"ion":
			_build_ion_head(head_solid, head_glow)
		"artillery":
			_build_artillery_head(head_solid, head_glow)
		_:
			_build_blaster_head(head_solid, head_glow)

	_add_mesh(self, "BaseSolid", base_solid, _solid_mat)
	_add_mesh(self, "BaseGlow", base_glow, _glow_mat)
	_add_mesh(_head, "HeadSolid", head_solid, _solid_mat)
	_add_mesh(_head, "HeadGlow", head_glow, _glow_mat)
	_create_flash()


func _apply_type_tuning() -> void:
	match tower_type:
		"ion":
			_flash_color = Color(0.35, 0.78, 1.0)
			_flash_size = 0.40
			_flash_duration = 0.14
			_glow_base_energy = 1.45
			_pulse_speed = 4.2
		"artillery":
			_flash_color = Color(1.0, 0.55, 0.25)
			_flash_size = 0.56
			_flash_duration = 0.14
			_glow_base_energy = 1.35
			_pulse_speed = 3.0
		_:
			_flash_color = Color(1.0, 0.84, 0.40)
			_flash_size = 0.36
			_flash_duration = 0.10
			_glow_base_energy = 1.5
			_pulse_speed = 2.6


func _create_materials() -> void:
	_solid_mat = StandardMaterial3D.new()
	_solid_mat.vertex_color_use_as_albedo = true
	_solid_mat.vertex_color_is_srgb = true
	_solid_mat.metallic = 0.34
	_solid_mat.roughness = 0.6
	_solid_mat.metallic_specular = 0.5
	_solid_mat.rim_enabled = true
	_solid_mat.rim = 0.16
	_solid_mat.rim_tint = 0.3
	_glow_mat = StandardMaterial3D.new()
	_glow_mat.vertex_color_use_as_albedo = true
	_glow_mat.vertex_color_is_srgb = true
	_glow_mat.emission_enabled = true
	_glow_mat.emission = _accent.lightened(0.06)
	_glow_mat.emission_energy_multiplier = _glow_base_energy
	_glow_mat.roughness = 0.35
	_flash_mat = StandardMaterial3D.new()
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	_flash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_flash_mat.no_depth_test = false
	_flash_mat.disable_receive_shadows = true
	_flash_mat.albedo_color = Color(_flash_color.r, _flash_color.g, _flash_color.b, 0.0)


func _add_mesh(parent: Node3D, node_name: String, st: SurfaceTool, material: Material) -> MeshInstance3D:
	var mesh := HothGeometry.commit(st, material)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	if material == _glow_mat:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _create_flash() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 12
	sphere.rings = 6
	sphere.material = _flash_mat
	_flash = MeshInstance3D.new()
	_flash.name = "MuzzleFlash"
	_flash.mesh = sphere
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash.visible = false
	_head.add_child(_flash)


# --- Sockel (gemeinsam für alle Typen) ----------------------------------------

func _build_base(st: SurfaceTool, glow: SurfaceTool, base_top: float) -> void:
	var y0 := 0.10
	var r8 := Basis(Vector3.UP, PI / 8.0)
	# Drei Sockelstufen: Achteck, Achteck, Zwölfeck.
	HothGeometry.add_cyl(st, Vector3(0, y0 + 0.07, 0), 0.80, 0.90, 0.14, 8, SOLID_DARK, r8)
	HothGeometry.add_cyl(st, Vector3(0, y0 + 0.19, 0), 0.71, 0.79, 0.12, 8, SOLID_SLATE, r8)
	HothGeometry.add_cyl(st, Vector3(0, y0 + 0.31, 0), 0.61, 0.69, 0.12, 12, SOLID_MID)
	HothGeometry.add_cyl(st, Vector3(0, y0 + 0.375, 0), 0.635, 0.655, 0.03, 12, SOLID_STEEL)
	# Stufenringe: ein Akzentring je Stufe, außen um die drei Sockelstufen.
	var ring_r: Array[float] = [0.925, 0.80, 0.715]
	var ring_y: Array[float] = [y0 + 0.135, y0 + 0.255, y0 + 0.365]
	var ring_sides: Array[int] = [8, 8, 12]
	var accent_solid := _accent.darkened(0.12)
	for i in level:
		var basis := r8 if i < 2 else Basis.IDENTITY
		HothGeometry.add_cyl(st, Vector3(0, ring_y[i], 0), ring_r[i], ring_r[i] + 0.012, 0.055, ring_sides[i], accent_solid, basis)
	# Leuchtendes Band an der höchsten Sockelstufe.
	HothGeometry.add_cyl(glow, Vector3(0, y0 + 0.402, 0), 0.672, 0.684, 0.026, 12, _glow_tint, Basis.IDENTITY, false, false)
	# Vier Panzerplatten mit Bolzen an den Diagonalen.
	for i in 4:
		var angle := PI * 0.25 + float(i) * PI * 0.5
		var radial := Vector3(cos(angle), 0.0, sin(angle))
		var b := Basis(Vector3.UP, PI * 0.5 - angle)
		HothGeometry.add_box_basis(st, radial * 0.745 + Vector3(0, y0 + 0.20, 0), Vector3(0.34, 0.19, 0.10), SOLID_MID, b)
		HothGeometry.add_box_basis(st, radial * 0.795 + Vector3(0, y0 + 0.20, 0), Vector3(0.21, 0.11, 0.05), SOLID_STEEL, b)
		HothGeometry.add_box_basis(st, radial * 0.825 + Vector3(0, y0 + 0.20, 0), Vector3(0.055, 0.055, 0.035), SOLID_LIGHT, b)
		HothGeometry.add_box_basis(st, radial * 0.735 + Vector3(0, y0 + 0.31, 0), Vector3(0.24, 0.03, 0.07), accent_solid, b)
	# Lüftungsschlitze an den Kardinalseiten.
	for i in 4:
		var angle := float(i) * PI * 0.5
		var radial := Vector3(cos(angle), 0.0, sin(angle))
		var b := Basis(Vector3.UP, PI * 0.5 - angle)
		for k in 2:
			HothGeometry.add_box_basis(st, radial * 0.70 + Vector3(0, y0 + 0.115 + 0.075 * float(k), 0), Vector3(0.20, 0.04, 0.06), SOLID_DARK, b)
	# Turmdrum mit Akzentband und Stahlkragen.
	var drum_bottom := 0.50
	var drum_h := base_top - drum_bottom
	var drum_r_top := 0.50 - 0.02 * float(level - 1)
	HothGeometry.add_cyl(st, Vector3(0, drum_bottom + drum_h * 0.5, 0), drum_r_top, 0.57, drum_h, 12, SOLID_SLATE)
	HothGeometry.add_cyl(st, Vector3(0, drum_bottom + drum_h * 0.40, 0), drum_r_top + 0.035, 0.565, 0.07, 12, accent_solid)
	HothGeometry.add_cyl(st, Vector3(0, base_top - 0.05, 0), 0.535, 0.55, 0.09, 12, SOLID_STEEL)
	HothGeometry.add_cyl(glow, Vector3(0, base_top - 0.105, 0), drum_r_top + 0.048, drum_r_top + 0.052, 0.022, 12, _glow_tint, Basis.IDENTITY, false, false)
	# Stützen ab Stufe 2, zusätzliche Streben ab Stufe 3.
	if level >= 2:
		for i in 4:
			var angle := float(i) * PI * 0.5
			var radial := Vector3(cos(angle), 0.0, sin(angle))
			var b := Basis(Vector3.UP, PI * 0.5 - angle)
			HothGeometry.add_box_basis(st, radial * 0.585 + Vector3(0, drum_bottom + drum_h * 0.42, 0), Vector3(0.17, 0.26, 0.11), SOLID_STEEL, b)
			HothGeometry.add_box_basis(st, radial * 0.625 + Vector3(0, drum_bottom + drum_h * 0.30, 0), Vector3(0.10, 0.09, 0.07), accent_solid, b)
	if level >= 3:
		for i in 4:
			var angle := PI * 0.25 + float(i) * PI * 0.5
			var radial := Vector3(cos(angle), 0.0, sin(angle))
			var b := Basis(Vector3.UP, PI * 0.5 - angle)
			HothGeometry.add_box_basis(st, radial * 0.60 + Vector3(0, drum_bottom + drum_h * 0.34, 0), Vector3(0.15, 0.22, 0.10), SOLID_MID, b)
			HothGeometry.add_box_basis(st, radial * 0.655 + Vector3(0, drum_bottom + drum_h * 0.34, 0), Vector3(0.06, 0.15, 0.05), accent_solid, b)
	# Schneeklumpen am Fundamentrand.
	var snow_angles: Array[float] = [0.42, 1.78, 3.55, 4.64, 5.72]
	for i in snow_angles.size():
		var a: float = snow_angles[i]
		var r: float = 0.845 + 0.02 * float(i % 2)
		HothGeometry.add_sphere(st, Vector3(cos(a) * r, y0 + 0.005, sin(a) * r), 0.19 - 0.015 * float(i % 3), SNOW, 10, 5, Basis.IDENTITY, Vector3(1.0, 0.36, 1.0))


# --- Blaster ------------------------------------------------------------------

func _build_blaster_head(st: SurfaceTool, glow: SurfaceTool) -> void:
	var k := float(level - 1)
	# Drehplattform mit zwei Ringen.
	HothGeometry.add_cyl(st, Vector3(0, 0.05, 0), 0.49, 0.53, 0.10, 12, SOLID_SLATE)
	HothGeometry.add_cyl(st, Vector3(0, 0.14, 0), 0.42, 0.46, 0.08, 12, SOLID_STEEL)
	# Seitliche Panzerplatten der Wanne.
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(st, Vector3(0.37 * side, 0.34, 0.0), Vector3(0.07, 0.30, 0.70), BLASTER_DARK)
		HothGeometry.add_box(st, Vector3(0.405 * side, 0.46, -0.10), Vector3(0.05, 0.06, 0.42), BLASTER_LIGHT)
		HothGeometry.add_box(st, Vector3(0.405 * side, 0.25, 0.16), Vector3(0.04, 0.05, 0.20), SOLID_STEEL)
		HothGeometry.add_box(st, Vector3(0.36 * side, 0.33, 0.30), Vector3(0.05, 0.12, 0.06), SOLID_STEEL)
	# Gehäuse, Dachpanzer, schräge Frontplatte und Frontblende.
	HothGeometry.add_box(st, Vector3(0, 0.36, 0.02), Vector3(0.68 + 0.04 * k, 0.40, 0.86 + 0.05 * k), BLASTER_BODY)
	HothGeometry.add_box(st, Vector3(0, 0.585, 0.0), Vector3(0.54 + 0.04 * k, 0.055, 0.70 + 0.04 * k), BLASTER_LIGHT)
	HothGeometry.add_box_basis(st, Vector3(0, 0.545, -0.345), Vector3(0.60 + 0.04 * k, 0.055, 0.24), BLASTER_LIGHT, Basis(Vector3.RIGHT, -0.5))
	HothGeometry.add_box(st, Vector3(0, 0.42, -0.44 - 0.02 * k), Vector3(0.58, 0.25, 0.08), BLASTER_DARK)
	HothGeometry.add_box(st, Vector3(0, 0.255, -0.425 - 0.02 * k), Vector3(0.50, 0.05, 0.06), SOLID_STEEL)
	HothGeometry.add_box(st, Vector3(0, 0.185, -0.44 - 0.02 * k), Vector3(0.66, 0.10, 0.14), BLASTER_DARK)
	for side: float in [-1.0, 1.0]:
		HothGeometry.add_box(st, Vector3(0.30 * side, 0.185, -0.47 - 0.02 * k), Vector3(0.06, 0.12, 0.16), SOLID_SLATE)
		HothGeometry.add_box(st, Vector3(0.345 * side, 0.40, 0.12), Vector3(0.04, 0.16, 0.44), BLASTER_LIGHT)
	# Farbstreifen auf dem Dach.
	HothGeometry.add_box(st, Vector3(0, 0.62, -0.06), Vector3(0.16, 0.028, 0.42), _accent.darkened(0.05))
	HothGeometry.add_box(st, Vector3(0, 0.622, 0.28), Vector3(0.34, 0.024, 0.08), SOLID_STEEL)
	# Kühlrippen am Heck.
	for i in 4:
		var x := -0.18 + float(i) * 0.12
		HothGeometry.add_box(st, Vector3(x, 0.35, 0.51), Vector3(0.045, 0.27, 0.15), SOLID_STEEL if i % 2 == 0 else SOLID_SLATE)
	HothGeometry.add_box(st, Vector3(0, 0.28, 0.50), Vector3(0.46, 0.24, 0.16), BLASTER_DARK)
	HothGeometry.add_box(st, Vector3(0, 0.415, 0.51), Vector3(0.20, 0.035, 0.12), _accent)
	# Energiekern auf dem Dach (glüht und pulsiert).
	HothGeometry.add_cyl(st, Vector3(0, 0.645, 0.20), 0.085, 0.10, 0.055, 10, SOLID_DARK)
	HothGeometry.add_sphere(glow, Vector3(0, 0.70, 0.20), 0.078, _glow_tint, 10, 6)
	HothGeometry.add_cyl(glow, Vector3(0, 0.686, 0.20), 0.10, 0.10, 0.014, 14, _glow_tint, Basis.IDENTITY, false, false)
	# Sensorauge vorn.
	HothGeometry.add_box(st, Vector3(0, 0.50, -0.465), Vector3(0.17, 0.10, 0.06), SOLID_DARK)
	HothGeometry.add_box(glow, Vector3(0, 0.50, -0.499), Vector3(0.09, 0.045, 0.012), _glow_tint)
	# Antenne mit Warnlicht.
	HothGeometry.add_cyl(st, Vector3(-0.27, 0.76, 0.32), 0.018, 0.024, 0.60, 6, SOLID_STEEL)
	HothGeometry.add_box(st, Vector3(-0.27, 0.60, 0.32), Vector3(0.06, 0.05, 0.06), SOLID_SLATE)
	HothGeometry.add_sphere(glow, Vector3(-0.27, 1.075, 0.32), 0.042, _glow_tint, 8, 5)
	# Verstärkungen ab Stufe 2.
	if level >= 2:
		for side in [-1.0, 1.0]:
			HothGeometry.add_box(st, Vector3(0.37 * side, 0.44, 0.16), Vector3(0.11, 0.17, 0.36), BLASTER_DARK)
			HothGeometry.add_box(st, Vector3(0.415 * side, 0.505, 0.02), Vector3(0.04, 0.05, 0.30), _accent)
			HothGeometry.add_box(st, Vector3(0.40 * side, 0.30, -0.22), Vector3(0.05, 0.08, 0.22), SOLID_STEEL)
	# Schwere Panzerblende und Dachluke ab Stufe 3.
	if level >= 3:
		HothGeometry.add_box(st, Vector3(0, 0.65, -0.22), Vector3(0.40, 0.05, 0.22), SOLID_SLATE)
		HothGeometry.add_box(st, Vector3(0, 0.678, -0.22), Vector3(0.12, 0.02, 0.16), _accent)
		HothGeometry.add_box(st, Vector3(0, 0.38, -0.51), Vector3(0.74, 0.34, 0.10), SOLID_SLATE)
		for side in [-1.0, 1.0]:
			HothGeometry.add_box(st, Vector3(0.42 * side, 0.38, -0.53), Vector3(0.05, 0.28, 0.12), _accent)
	# Läufe: 1 / 2 / 3 Stück, je nach Stufe.
	var offsets: Array[float] = [0.0]
	if level == 2:
		offsets = [-0.17, 0.17]
	elif level >= 3:
		offsets = [-0.22, 0.0, 0.22]
	for off in offsets:
		var bs := HothGeometry.begin()
		var bg := HothGeometry.begin()
		var rz := Basis(Vector3.RIGHT, PI * 0.5)
		HothGeometry.add_box(bs, Vector3(0, 0, 0.05), Vector3(0.19, 0.21, 0.30), SOLID_SLATE)
		HothGeometry.add_box(bs, Vector3(0, 0.115, 0.02), Vector3(0.12, 0.03, 0.18), BLASTER_LIGHT)
		HothGeometry.add_cyl(bs, Vector3(0, 0, -0.15), 0.085, 0.10, 0.24, 10, SOLID_STEEL, rz)
		HothGeometry.add_cyl(bs, Vector3(0, 0, -0.32), 0.055, 0.075, 0.34 + 0.06 * k, 10, SOLID_DARK, rz)
		HothGeometry.add_cyl(bs, Vector3(0, 0, -0.50 - 0.06 * k), 0.082, 0.088, 0.08, 10, SOLID_LIGHT, rz)
		HothGeometry.add_cyl(bs, Vector3(0, 0, -0.57 - 0.06 * k), 0.060, 0.072, 0.06, 10, SOLID_DARK, rz)
		HothGeometry.add_box(bg, Vector3(0, 0.077, -0.20), Vector3(0.036, 0.022, 0.30), _glow_tint)
		HothGeometry.add_cyl(bg, Vector3(0, 0, -0.552 - 0.06 * k), 0.064, 0.064, 0.018, 10, _glow_tint, rz, false, false)
		_spawn_barrel(Vector3(off, 0.385, -0.36), 0.0, bs, bg, Vector3(0, 0, -0.62 - 0.06 * k), 0.16, 0.0)


# --- Ionenkanone --------------------------------------------------------------

func _build_ion_head(st: SurfaceTool, glow: SurfaceTool) -> void:
	var k := float(level - 1)
	var rz := Basis(Vector3.RIGHT, PI * 0.5)
	# Drehplattform.
	HothGeometry.add_cyl(st, Vector3(0, 0.05, 0), 0.50, 0.55, 0.10, 12, ION_DARK)
	HothGeometry.add_cyl(st, Vector3(0, 0.14, 0), 0.44, 0.48, 0.08, 12, ION_LIGHT)
	HothGeometry.add_cyl(glow, Vector3(0, 0.184, 0), 0.462, 0.462, 0.02, 16, _glow_tint, Basis.IDENTITY, false, false)
	# Kühlblock hinten mit Rippen.
	HothGeometry.add_box(st, Vector3(0, 0.40, 0.34), Vector3(0.60, 0.46, 0.34), ION_BODY)
	HothGeometry.add_box(st, Vector3(0, 0.64, 0.34), Vector3(0.50, 0.05, 0.26), ION_LIGHT)
	for i in 5:
		var x := -0.24 + float(i) * 0.12
		HothGeometry.add_box(st, Vector3(x, 0.36, 0.54), Vector3(0.045, 0.38, 0.10), SOLID_STEEL if i % 2 == 0 else ION_LIGHT)
	HothGeometry.add_box(st, Vector3(0, 0.20, 0.50), Vector3(0.50, 0.12, 0.14), ION_DARK)
	# Zwei Kondensatorsäulen links und rechts.
	for side: float in [-1.0, 1.0]:
		var cx: float = 0.36 * side
		HothGeometry.add_box(st, Vector3(cx, 0.17, 0.08), Vector3(0.26, 0.16, 0.30), ION_LIGHT)
		HothGeometry.add_box(st, Vector3(cx, 0.27, 0.08), Vector3(0.20, 0.05, 0.24), ION_DARK)
		HothGeometry.add_cyl(st, Vector3(cx, 0.56, 0.08), 0.10, 0.115, 0.58, 10, ION_BODY)
		HothGeometry.add_cyl(glow, Vector3(cx, 0.40, 0.08), 0.121, 0.121, 0.05, 12, _glow_tint, Basis.IDENTITY, false, false)
		HothGeometry.add_cyl(glow, Vector3(cx, 0.64, 0.08), 0.121, 0.121, 0.05, 12, _glow_tint, Basis.IDENTITY, false, false)
		HothGeometry.add_cyl(st, Vector3(cx, 0.80, 0.08), 0.125, 0.11, 0.06, 12, SOLID_STEEL)
		HothGeometry.add_sphere(st, Vector3(cx, 0.86, 0.08), 0.088, ION_LIGHT, 10, 6)
		HothGeometry.add_sphere(glow, Vector3(cx, 0.925, 0.08), 0.052, _glow_tint, 8, 5)
	# Spulenstapel in der Mitte: dunkle Kerne mit leuchtenden Ringen.
	var coils := 2 + level
	var coil_base := 0.22
	var coil_h := 0.62
	for i in coils:
		var y := coil_base + coil_h * (float(i) + 0.5) / float(coils)
		var r := 0.33 - 0.045 * float(i)
		HothGeometry.add_cyl(st, Vector3(0, y, -0.02), r, r + 0.015, coil_h / float(coils) * 0.62, 14, ION_BODY)
		HothGeometry.add_cyl(glow, Vector3(0, y + coil_h / float(coils) * 0.36, -0.02), r + 0.022, r + 0.022, 0.03, 16, _glow_tint, Basis.IDENTITY, false, false)
	HothGeometry.add_cyl(st, Vector3(0, 0.21, -0.02), 0.36, 0.40, 0.10, 14, SOLID_SLATE)
	# Emitterkugel oben mit schrägem Leuchtring.
	var orb_y := 0.98 + 0.04 * k
	var orb_r := 0.155 + 0.025 * k
	HothGeometry.add_cyl(st, Vector3(0, orb_y - orb_r - 0.045, -0.02), 0.20, 0.24, 0.10, 12, SOLID_STEEL)
	var orb_col := _glow_tint.darkened(0.32)
	HothGeometry.add_sphere(glow, Vector3(0, orb_y, -0.02), orb_r, orb_col, 14, 8)
	HothGeometry.add_cyl(glow, Vector3(0, orb_y, -0.02), orb_r + 0.075, orb_r + 0.075, 0.022, 20, orb_col, Basis(Vector3(1.0, 0.0, 0.35).normalized(), 0.5), false, false)
	# Sensorantenne am Heck.
	HothGeometry.add_cyl(st, Vector3(-0.30, 0.86, 0.34), 0.016, 0.022, 0.44, 6, SOLID_STEEL)
	HothGeometry.add_sphere(glow, Vector3(-0.30, 1.10, 0.34), 0.036, _glow_tint, 8, 5)
	# Verstärkerrippen ab Stufe 2, Dachpanzer und Strahlerpaar ab Stufe 3.
	if level >= 2:
		for side in [-1.0, 1.0]:
			HothGeometry.add_box(st, Vector3(0.32 * side, 0.44, 0.34), Vector3(0.07, 0.34, 0.24), SOLID_STEEL)
			HothGeometry.add_box(st, Vector3(0.32 * side, 0.52, 0.34), Vector3(0.075, 0.06, 0.26), _accent.darkened(0.1))
	if level >= 3:
		HothGeometry.add_box(st, Vector3(0, 0.672, 0.34), Vector3(0.56, 0.035, 0.30), ION_DARK)
		for side in [-1.0, 1.0]:
			HothGeometry.add_box(st, Vector3(0.30 * side, 0.30, -0.30), Vector3(0.10, 0.18, 0.26), ION_LIGHT)
			HothGeometry.add_box(glow, Vector3(0.30 * side, 0.395, -0.30), Vector3(0.05, 0.014, 0.18), _glow_tint)
	# Lauf: Beschleunigerblock, Rohr mit Kühlringen, Mündungsgabel.
	var bs := HothGeometry.begin()
	var bg := HothGeometry.begin()
	HothGeometry.add_box(bs, Vector3(0, 0, 0.10), Vector3(0.34 + 0.04 * k, 0.28, 0.34), ION_LIGHT)
	HothGeometry.add_box(bs, Vector3(0, 0.15, 0.06), Vector3(0.22, 0.03, 0.24), ION_DARK)
	HothGeometry.add_cyl(bs, Vector3(0, 0, -0.28), 0.095, 0.115, 0.46, 12, ION_BODY, rz)
	HothGeometry.add_cyl(bs, Vector3(0, 0, -0.24), 0.135, 0.135, 0.055, 12, SOLID_STEEL, rz)
	HothGeometry.add_cyl(bs, Vector3(0, 0, -0.42), 0.135, 0.135, 0.055, 12, SOLID_STEEL, rz)
	HothGeometry.add_cyl(bs, Vector3(0, 0, -0.64), 0.06, 0.075, 0.34, 12, ION_DARK, rz)
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(bs, Vector3(0.09 * side, 0, -0.86), Vector3(0.05, 0.10, 0.24 + 0.04 * k), SOLID_STEEL)
		HothGeometry.add_box(bs, Vector3(0.09 * side, 0.075, -0.86), Vector3(0.03, 0.025, 0.18), _accent.darkened(0.1))
	if level >= 3:
		for side in [-1.0, 1.0]:
			HothGeometry.add_box(bs, Vector3(0.165 * side, 0, -0.44), Vector3(0.05, 0.075, 0.50), ION_BODY)
			HothGeometry.add_box(bg, Vector3(0.19 * side, 0.0, -0.44), Vector3(0.016, 0.035, 0.40), _glow_tint)
	HothGeometry.add_cyl(bg, Vector3(0, 0, -0.81), 0.085, 0.085, 0.05, 12, _glow_tint, rz, false, false)
	HothGeometry.add_box(bg, Vector3(0, 0.10, -0.30), Vector3(0.05, 0.014, 0.28), _glow_tint)
	_spawn_barrel(Vector3(0, 0.38, -0.22), 0.0, bs, bg, Vector3(0, 0, -1.0), 0.07, 0.0)


# --- Artillerie ---------------------------------------------------------------

func _build_artillery_head(st: SurfaceTool, glow: SurfaceTool) -> void:
	var k := float(level - 1)
	var rz := Basis(Vector3.RIGHT, PI * 0.5)
	var rx := Basis(Vector3.BACK, PI * 0.5)
	# Schwere Drehplattform.
	HothGeometry.add_cyl(st, Vector3(0, 0.06, 0), 0.56, 0.61, 0.12, 12, ART_DARK)
	HothGeometry.add_cyl(st, Vector3(0, 0.16, 0), 0.48, 0.53, 0.08, 12, ART_LIGHT)
	HothGeometry.add_cyl(st, Vector3(0, 0.21, 0), 0.34, 0.38, 0.06, 10, SOLID_SLATE)
	HothGeometry.add_cyl(glow, Vector3(0, 0.204, 0), 0.505, 0.505, 0.018, 16, _glow_tint, Basis.IDENTITY, false, false)
	# Unterwanne und Lafette.
	HothGeometry.add_box(st, Vector3(0, 0.29, 0.02), Vector3(0.86, 0.18, 1.02), ART_DARK)
	HothGeometry.add_box(st, Vector3(0, 0.42, 0.04), Vector3(0.74 + 0.04 * k, 0.34, 0.90), ART_BODY)
	HothGeometry.add_box(st, Vector3(0, 0.605, 0.02), Vector3(0.62 + 0.04 * k, 0.045, 0.74), ART_LIGHT)
	# Seitenpanzerung mit Bolzen.
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(st, Vector3(0.40 * side, 0.42, 0.04), Vector3(0.075, 0.30, 0.70), ART_LIGHT)
		HothGeometry.add_box(st, Vector3(0.445 * side, 0.51, -0.16), Vector3(0.035, 0.07, 0.30), SOLID_SLATE)
		for zb in [-0.20, 0.22]:
			HothGeometry.add_box(st, Vector3(0.442 * side, 0.33, zb), Vector3(0.05, 0.05, 0.05), SOLID_STEEL)
	# Farbstreifen auf dem Dach.
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(st, Vector3(0.20 * side, 0.635, -0.02), Vector3(0.085, 0.026, 0.50), _accent.darkened(0.08))
	# Heckkiste, Lüftung und Warnlicht.
	HothGeometry.add_box(st, Vector3(0.25, 0.34, 0.52), Vector3(0.26, 0.20, 0.16), SOLID_SLATE)
	HothGeometry.add_box(st, Vector3(0.25, 0.45, 0.52), Vector3(0.18, 0.03, 0.10), _accent)
	for i in 3:
		HothGeometry.add_box(st, Vector3(-0.26, 0.31 + 0.08 * float(i), 0.52), Vector3(0.26, 0.045, 0.10), SOLID_STEEL if i % 2 == 0 else SOLID_SLATE)
	HothGeometry.add_box(st, Vector3(-0.24, 0.635, 0.40), Vector3(0.10, 0.08, 0.10), SOLID_DARK)
	HothGeometry.add_sphere(glow, Vector3(-0.24, 0.70, 0.40), 0.045, _glow_tint, 8, 5)
	# Munitionstrommeln: eine ab Stufe 1, zwei ab Stufe 2, größer ab Stufe 3.
	var drums: Array[float] = [-1.0]
	if level >= 2:
		drums = [-1.0, 1.0]
	var drum_r := 0.225 + 0.022 * k
	for side: float in drums:
		var dx: float = 0.50 * side
		HothGeometry.add_box(st, Vector3(0.36 * side, 0.25, 0.10), Vector3(0.20, 0.14, 0.30), ART_DARK)
		HothGeometry.add_cyl(st, Vector3(dx, 0.42, 0.10), drum_r, drum_r, 0.22, 14, SOLID_SLATE, rx)
		HothGeometry.add_cyl(st, Vector3(dx, 0.42, 0.10), drum_r + 0.012, drum_r + 0.012, 0.06, 14, _accent.darkened(0.12), rx, false, false)
		HothGeometry.add_cyl(st, Vector3(dx + 0.13 * side, 0.42, 0.10), 0.075, 0.075, 0.05, 10, SOLID_STEEL, rx)
		for zi in 3:
			HothGeometry.add_box(st, Vector3(dx + 0.03 * side, 0.42 + (float(zi) - 1.0) * 0.09, 0.10 + (float(zi) - 1.0) * 0.11), Vector3(0.224, 0.03, 0.05), ART_DARK)
	# Stabilisierungsstreben ab Stufe 2, Dachpanzer ab Stufe 3.
	if level >= 2:
		for side in [-1.0, 1.0]:
			var sb := Basis(Vector3.BACK, 0.55 * side)
			HothGeometry.add_box_basis(st, Vector3(0.34 * side, 0.60, 0.34), Vector3(0.06, 0.26, 0.10), SOLID_STEEL, sb)
	if level >= 3:
		HothGeometry.add_box(st, Vector3(0, 0.655, -0.12), Vector3(0.50, 0.04, 0.36), SOLID_SLATE)
		HothGeometry.add_box(st, Vector3(0, 0.68, -0.12), Vector3(0.16, 0.02, 0.24), _accent)
	# Rohr mit Verstärkungsbändern, Rückstoßdämpfern und Mündungsbremse.
	var len_main := 1.12 + 0.10 * k
	var bs := HothGeometry.begin()
	var bg := HothGeometry.begin()
	HothGeometry.add_box(bs, Vector3(0, 0, 0.10), Vector3(0.46, 0.34, 0.40), ART_DARK)
	HothGeometry.add_box(bs, Vector3(0, 0.185, 0.06), Vector3(0.30, 0.035, 0.26), ART_LIGHT)
	HothGeometry.add_cyl(bs, Vector3(0, 0, -0.16), 0.13, 0.155, 0.28, 12, SOLID_SLATE, rz)
	HothGeometry.add_cyl(bs, Vector3(0, 0, -0.30 - len_main * 0.5), 0.125, 0.155, len_main, 14, SOLID_DARK, rz)
	var bands: Array[float] = [-0.46, -0.72, -0.96]
	if level >= 2:
		bands.append(-0.32)
	if level >= 3:
		bands.append(-1.14)
	for bz in bands:
		HothGeometry.add_cyl(bs, Vector3(0, 0, bz), 0.178, 0.178, 0.068, 14, SOLID_STEEL, rz)
	for side in [-1.0, 1.0]:
		HothGeometry.add_cyl(bs, Vector3(0.205 * side, 0.10, -0.42), 0.046, 0.046, 0.60, 8, SOLID_LIGHT, rz)
		HothGeometry.add_cyl(bs, Vector3(0.205 * side, 0.10, -0.80), 0.028, 0.028, 0.26, 8, SOLID_DARK, rz)
	var brake_z := -(0.30 + len_main + 0.14)
	HothGeometry.add_box(bs, Vector3(0, 0, brake_z), Vector3(0.46 + 0.05 * k, 0.32 + 0.035 * k, 0.30), SOLID_STEEL)
	HothGeometry.add_box(bs, Vector3(0, 0, brake_z + 0.07), Vector3(0.47 + 0.05 * k, 0.11, 0.055), SOLID_DARK)
	HothGeometry.add_box(bs, Vector3(0, 0, brake_z - 0.07), Vector3(0.47 + 0.05 * k, 0.11, 0.055), SOLID_DARK)
	HothGeometry.add_cyl(bs, Vector3(0, 0, brake_z - 0.20), 0.17 + 0.01 * k, 0.17 + 0.01 * k, 0.09, 12, ART_LIGHT, rz)
	HothGeometry.add_cyl(bg, Vector3(0, 0, -0.58), 0.164, 0.164, 0.032, 14, _glow_tint, rz, false, false)
	HothGeometry.add_box(bg, Vector3(0, 0, brake_z - 0.245), Vector3(0.16, 0.09, 0.02), _glow_tint)
	_spawn_barrel(Vector3(0, 0.47, -0.18), 0.24 + 0.02 * k, bs, bg, Vector3(0, 0, brake_z - 0.28), 0.26, 0.10)


# --- Läufe (bewegliche Teile) -------------------------------------------------

func _spawn_barrel(pos: Vector3, rot_x: float, bs: SurfaceTool, bg: SurfaceTool, muzzle_local: Vector3, recoil_distance: float, pitch_kick: float) -> void:
	var holder := Node3D.new()
	holder.name = "Barrel%d" % _barrels.size()
	holder.position = pos
	holder.rotation.x = rot_x
	_head.add_child(holder)
	var ms := MeshInstance3D.new()
	ms.name = "Solid"
	ms.mesh = HothGeometry.commit(bs, _solid_mat)
	holder.add_child(ms)
	var mg := MeshInstance3D.new()
	mg.name = "Glow"
	mg.mesh = HothGeometry.commit(bg, _glow_mat)
	mg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mg)
	var marker := Marker3D.new()
	marker.name = "Muzzle"
	marker.position = muzzle_local
	holder.add_child(marker)
	_barrels.append(holder)
	_muzzles.append(marker)
	_barrel_rest.append(pos)
	_barrel_rest_rot.append(rot_x)
	_recoil.append(0.0)
	_recoil_dist.append(recoil_distance)
	_pitch_kick.append(pitch_kick)


# --- Animation ----------------------------------------------------------------

## Löst einen Schuss aus: Lauf-Rückstoß, kurzer Kick und Mündungsfeuer.
## Gibt die Weltposition der abgefeuerten Mündung zurück.
func play_fire() -> Vector3:
	if _barrels.is_empty():
		return get_next_muzzle_global()
	var idx := _next_muzzle % _barrels.size()
	_next_muzzle = (idx + 1) % _barrels.size()
	_recoil[idx] = 1.0
	_kick = 1.0
	_flash_time = _flash_duration
	if _flash != null:
		_flash.position = _barrels[idx].transform * _muzzles[idx].position
		_flash.scale = Vector3.ONE * _flash_size
		_flash.visible = true
	return _muzzles[idx].global_position


## Kurzes Aufleuchten (z. B. nach einem Upgrade).
func play_upgrade() -> void:
	_flash_time = maxf(_flash_time, 0.26)
	_kick = 1.0


## Weltposition der Mündung, die als Nächstes feuert.
func get_next_muzzle_global() -> Vector3:
	if _muzzles.is_empty():
		return global_position + Vector3(0.0, 1.4, 0.0)
	return _muzzles[_next_muzzle % _muzzles.size()].global_position


## Bewegt Leuchtteile, Rückstoß und Mündungsfeuer weiter. Wird von Tower.advance gerufen.
func advance(delta: float) -> void:
	_time += delta
	_flash_time = maxf(0.0, _flash_time - delta)
	_kick = move_toward(_kick, 0.0, delta * 6.5)
	var recoil_rate := 5.0 if tower_type != "artillery" else 3.6
	for i in _barrels.size():
		_recoil[i] = move_toward(_recoil[i], 0.0, delta * recoil_rate)
		var r: float = _recoil[i]
		_barrels[i].position = _barrel_rest[i] + Vector3(0.0, 0.0, r * _recoil_dist[i])
		_barrels[i].rotation.x = _barrel_rest_rot[i] + r * _pitch_kick[i]
	if _head != null:
		_head.position.y = _head_rest_y + _kick * 0.018
		_head.rotation.x = _kick * 0.016
	if _glow_mat != null:
		var pulse := 0.5 + 0.5 * sin(_time * _pulse_speed + _phase)
		var flash_t := _flash_time / maxf(_flash_duration, 0.001)
		_glow_mat.emission_energy_multiplier = _glow_base_energy + pulse * 0.35 + flash_t * 3.0
	if _flash != null:
		if _flash_time > 0.0:
			var t := clampf(_flash_time / maxf(_flash_duration, 0.001), 0.0, 1.0)
			_flash.visible = true
			_flash.scale = Vector3.ONE * _flash_size * (0.55 + 0.85 * t)
			_flash_mat.albedo_color = Color(_flash_color.r, _flash_color.g, _flash_color.b, clampf(t * 1.35, 0.0, 1.0))
		elif _flash.visible:
			_flash.visible = false


# --- Abfragen (auch für Tests) ------------------------------------------------

func get_head() -> Node3D:
	return _head


func get_barrels() -> Array[Node3D]:
	return _barrels.duplicate()


func get_muzzles() -> Array[Marker3D]:
	return _muzzles.duplicate()


func get_model_height() -> float:
	var top := 1.0 + 0.07 * float(level - 1)
	match tower_type:
		"ion":
			top += 1.15 + 0.04 * float(level - 1)
		"artillery":
			top += 1.15
		_:
			top += 1.12
	return top


func get_glow_energy() -> float:
	return _glow_mat.emission_energy_multiplier if _glow_mat != null else 0.0


func is_flash_visible() -> bool:
	return _flash != null and _flash.visible
