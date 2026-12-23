class_name TowerVisual
extends Node3D
const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
const AhsokaRigScript := preload("res://scripts/entities/ahsoka_rig.gd")
## Prozedurale 3D-Modelle der vier Türme: zwei Klonkrieger (Klon-Soldat, Klon-Schwerer)
## mit Blastergewehr und zwei Jedi (Ahsoka Tano, Anakin Skywalker) mit Lichtschwert.
## Jede Figur steht auf einer schneebedeckten runden Plattform mit leuchtendem Akzentring
## und Stufen-Marken. Upgrades verändern das Modell sichtbar:
## - Klon-Soldat: 1 / 2 / 3 Klone in der Gruppe (ein Lauf je Klon).
## - Klon-Schwerer: Rucksack + Schulterstück (Stufe 2), Kama + Antenne + Zweitlauf (Stufe 3).
## - Ahsoka: Schulterstücke + Armreifen (Stufe 2), längere Klingen und Montrals (Stufe 3).
## - Anakin: Umhang + Kapuze (Stufe 2), Schulterpanzer + lange Tabarde (Stufe 3).
## Die Figur ("Head") dreht sich zum Ziel; Lichtschwerter schwingen im Nahkampf und
## werden beim Wurf ausgeblendet, Blaster bekommen Rückstoß und Mündungsfeuer.

const BASE_TOP := 0.18
## So lange bleibt ein geworfenes Lichtschwert in der Hand ausgeblendet.
const SABRE_HIDE_TIME := 0.62

# --- Farben (Vertexfarben, sRGB) -----------------------------------------------
const ARMOR_WHITE := Color(0.80, 0.83, 0.87)
const SUIT_DARK := Color(0.09, 0.10, 0.13)
const MARK_BLUE := Color(0.14, 0.34, 0.80)
const MARK_ORANGE := Color(0.90, 0.44, 0.10)
const GUNMETAL := Color(0.15, 0.16, 0.19)
const GUNMETAL_LIGHT := Color(0.30, 0.32, 0.36)

const SABRE_AHSOKA := Color(0.72, 1.0, 0.40)
const SABRE_ANAKIN := Color(0.28, 0.62, 1.0)

var tower_type: String = ""
var level: int = 1

var _accent: Color = Color(0.96, 0.82, 0.26)
var _glow_color: Color = Color(1.0, 0.88, 0.6)
var _flash_color: Color = Color(1.0, 0.86, 0.45)
var _flash_size: float = 0.24
var _flash_duration: float = 0.10
var _glow_base_energy: float = 1.7
var _phase: float = 0.0

# Materialien
var _base_mat: ShaderMaterial = null
var _armor_mat: ShaderMaterial = null
var _cloth_mat: ShaderMaterial = null
var _skin_mat: ShaderMaterial = null
var _metal_mat: ShaderMaterial = null
var _glow_mat: StandardMaterial3D = null
var _flash_mat: StandardMaterial3D = null
var _flash_mesh: ArrayMesh = null
var _blade_core_mat: StandardMaterial3D = null
var _blade_halo_mat: StandardMaterial3D = null

# Knoten
var _head: Node3D = null
var _head_rest_y: float = BASE_TOP
var _barrels: Array[Node3D] = []
var _muzzles: Array[Marker3D] = []
var _flash_nodes: Array[MeshInstance3D] = []
var _barrel_rest: Array[Vector3] = []
var _barrel_rest_rot: Array[Vector3] = []
var _recoil: Array[float] = []
var _next_muzzle: int = 0
var _active_flash: int = -1

# Animation
var _time: float = 0.0
var _flash_time: float = 0.0
var _kick: float = 0.0
var _upgrade_timer: float = 0.0
var _slash_timer: float = 0.0
var _slash_saber: int = 0
var _slash_duration: float = 0.30
var _throw_timer: float = 0.0
var _throw_saber: int = 0
var _throw_duration: float = 0.36
var _hide_timers: Array[float] = []
# Ahsoka: prozedurales Rig mit Körper-, Arm- und Beinanimation (nur für tower_type "ahsoka").
var _ahsoka_rig = null
var _attack_period: float = 0.588


func build(type: String, lvl: int) -> void:
	tower_type = type if GameData.is_tower_type(type) else "clone_trooper"
	level = clampi(lvl, 1, 3)
	for child in get_children():
		remove_child(child)
		child.free()
	_reset_state()
	_accent = GameData.tower_color(tower_type)
	_phase = float(hash(tower_type) % 17) * 0.37
	_apply_tuning()
	_create_materials()
	_build_platform()
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, BASE_TOP, 0.0)
	add_child(_head)
	_head_rest_y = BASE_TOP
	match tower_type:
		"clone_trooper":
			_build_clone_trooper()
		"clone_heavy":
			_build_clone_heavy()
		"ahsoka":
			_build_ahsoka()
		_:
			_build_anakin()
	_create_flashes()
	advance(0.0)


func _reset_state() -> void:
	_barrels.clear()
	_muzzles.clear()
	_flash_nodes.clear()
	_barrel_rest.clear()
	_barrel_rest_rot.clear()
	_recoil.clear()
	_next_muzzle = 0
	_active_flash = -1
	_head = null
	_flash_mesh = null
	_base_mat = null
	_armor_mat = null
	_cloth_mat = null
	_skin_mat = null
	_metal_mat = null
	_glow_mat = null
	_flash_mat = null
	_blade_core_mat = null
	_blade_halo_mat = null
	_time = 0.0
	_flash_time = 0.0
	_kick = 0.0
	_upgrade_timer = 0.0
	_slash_timer = 0.0
	_slash_saber = 0
	_throw_timer = 0.0
	_throw_saber = 0
	_hide_timers.clear()
	_ahsoka_rig = null


func _is_jedi() -> bool:
	return tower_type == "ahsoka" or tower_type == "anakin"


func _is_clone() -> bool:
	return tower_type == "clone_trooper" or tower_type == "clone_heavy"


func _sabre_color() -> Color:
	return SABRE_AHSOKA if tower_type == "ahsoka" else SABRE_ANAKIN


func _apply_tuning() -> void:
	if _is_jedi():
		_glow_color = _sabre_color()
		_flash_color = _glow_color
		_flash_size = 0.0
		_flash_duration = 0.10
		_glow_base_energy = 1.8
	elif tower_type == "clone_heavy":
		_glow_color = Color(0.35, 0.78, 1.0)
		_flash_color = Color(0.35, 0.78, 1.0)
		_flash_size = 0.34
		_flash_duration = 0.14
		_glow_base_energy = 1.6
	else:
		_glow_color = _accent.lightened(0.18)
		_flash_color = Color(1.0, 0.84, 0.40)
		_flash_size = 0.24
		_flash_duration = 0.10
		_glow_base_energy = 1.7


func _create_materials() -> void:
	_base_mat = SurfaceLibrary.create("tower", {"panel_seed": _phase * 0.7, "snow_amount": 0.8})
	if _is_jedi():
		_cloth_mat = SurfaceLibrary.create("jedi_cloth", {"panel_seed": _phase * 0.4})
	else:
		_armor_mat = SurfaceLibrary.create("clone_armor", {"panel_seed": _phase * 0.6 + 2.1})
	_skin_mat = SurfaceLibrary.create("jedi_skin", {"panel_seed": 1.7})
	_metal_mat = SurfaceLibrary.create("trooper", {"panel_seed": _phase * 0.5 + 3.3, "snow_amount": 0.2})
	_glow_mat = StandardMaterial3D.new()
	_glow_mat.vertex_color_use_as_albedo = true
	_glow_mat.vertex_color_is_srgb = true
	_glow_mat.emission_enabled = true
	_glow_mat.emission = _glow_color
	_glow_mat.emission_energy_multiplier = _glow_base_energy
	_glow_mat.roughness = 0.35
	_flash_mat = StandardMaterial3D.new()
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_flash_mat.disable_receive_shadows = true
	_flash_mat.albedo_color = Color(_flash_color.r, _flash_color.g, _flash_color.b, 0.0)
	_blade_core_mat = StandardMaterial3D.new()
	_blade_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_blade_core_mat.albedo_color = _sabre_color().lerp(Color(1.0, 1.0, 1.0), 0.18)
	_blade_core_mat.emission_enabled = true
	_blade_core_mat.emission = _sabre_color()
	_blade_core_mat.emission_energy_multiplier = 2.4
	_blade_core_mat.disable_receive_shadows = true
	_blade_halo_mat = StandardMaterial3D.new()
	_blade_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_blade_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_blade_halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_blade_halo_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_blade_halo_mat.disable_receive_shadows = true
	_blade_halo_mat.albedo_color = Color(_sabre_color().r, _sabre_color().g, _sabre_color().b, 0.55)


func _add_mesh(parent: Node3D, node_name: String, st: SurfaceTool, material: Material, cast_shadow: bool = true) -> MeshInstance3D:
	var mesh := HothGeometry.commit(st, material)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	if not cast_shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _pt(origin: Vector3, sc: float, p: Vector3) -> Vector3:
	return origin + p * sc


func _basis_along(dir: Vector3) -> Basis:
	var y := dir.normalized()
	if y.length_squared() < 0.001:
		return Basis.IDENTITY
	var x := y.cross(Vector3.FORWARD)
	if x.length_squared() < 0.001:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


## Fügt einen rechteckigen Gliedmaßen-Abschnitt zwischen zwei Punkten ein.
func _add_limb(st: SurfaceTool, origin: Vector3, sc: float, a: Vector3, b: Vector3, thickness: float, color: Color) -> void:
	var pa := origin + a * sc
	var pb := origin + b * sc
	var mid := (pa + pb) * 0.5
	var dir := pb - pa
	var length := dir.length()
	if length < 0.0001:
		return
	HothGeometry.add_box_basis(st, mid, Vector3(thickness * sc, length * 1.06, thickness * 0.94 * sc), color, _basis_along(dir))


# --- Plattform -------------------------------------------------------------------

func _build_platform() -> void:
	var st := HothGeometry.begin()
	var glow := HothGeometry.begin()
	# Schneebedeckte runde Stellung mit zwei Stufen.
	HothGeometry.add_cyl(st, Vector3(0.0, 0.055, 0.0), 0.60, 0.66, 0.11, 14, Color(0.40, 0.45, 0.53))
	HothGeometry.add_cyl(st, Vector3(0.0, 0.135, 0.0), 0.52, 0.58, 0.06, 14, Color(0.50, 0.55, 0.63))
	HothGeometry.add_cyl(st, Vector3(0.0, 0.172, 0.0), 0.46, 0.48, 0.018, 14, Color(0.88, 0.93, 0.99))
	# Stützbolzen rundherum.
	for i in 8:
		var a := TAU * float(i) / 8.0
		var dir := Vector3(cos(a), 0.0, sin(a))
		HothGeometry.add_box_basis(st, dir * 0.575 + Vector3(0.0, 0.085, 0.0), Vector3(0.075, 0.085, 0.095), Color(0.28, 0.32, 0.38), Basis(Vector3.UP, -a))
	# Leuchtender Akzentring aus 16 Segmenten.
	for i in 16:
		var a := TAU * (float(i) + 0.5) / 16.0
		var dir := Vector3(cos(a), 0.0, sin(a))
		HothGeometry.add_box_basis(glow, dir * 0.56 + Vector3(0.0, 0.098, 0.0), Vector3(0.15, 0.022, 0.042), Color.WHITE, Basis(Vector3.UP, -a))
	# Stufen-Marken auf der Vorderseite (-Z).
	for i in level:
		var x := (float(i) - float(level - 1) * 0.5) * 0.11
		HothGeometry.add_box(glow, Vector3(x, 0.196, -0.39), Vector3(0.075, 0.024, 0.09), Color.WHITE)
	_add_mesh(self, "BaseSolid", st, _base_mat)
	_add_mesh(self, "BaseGlow", glow, _glow_mat, false)


# --- Klone -----------------------------------------------------------------------

func _build_clone_trooper() -> void:
	var body := HothGeometry.begin()
	var detail := HothGeometry.begin()
	var glow := HothGeometry.begin()
	# Versetzte Formation, damit sich die Klone nicht in Schultern, Armen und
	# Gewehren durchdringen: Stufe 2 zwei versetzt nebeneinander, Stufe 3 ein
	# Anführer vorn und zwei Flügelmänner dahinter.
	var offsets: Array[Vector3] = [Vector3.ZERO]
	var scales: Array[float] = [1.0, 0.80, 0.64]
	var sc: float = scales[clampi(level - 1, 0, 2)]
	if level == 2:
		offsets = [Vector3(-0.25, 0.0, -0.11), Vector3(0.25, 0.0, 0.11)]
	elif level >= 3:
		offsets = [
			Vector3(0.0, 0.0, -0.17),
			Vector3(-0.33, 0.0, 0.15),
			Vector3(0.33, 0.0, 0.15),
		]
	for i in offsets.size():
		_add_trooper(body, detail, glow, offsets[i], sc, MARK_BLUE, false, i)
	_add_mesh(_head, "HeadSolid", body, _armor_mat)
	_add_mesh(_head, "DetailSolid", detail, _metal_mat)
	_add_mesh(_head, "HeadGlow", glow, _glow_mat, false)
	for i in offsets.size():
		var hand := offsets[i] + Vector3(0.17, 0.98, -0.18) * sc
		_spawn_rifle(hand, sc, false)


func _build_clone_heavy() -> void:
	var body := HothGeometry.begin()
	var detail := HothGeometry.begin()
	var glow := HothGeometry.begin()
	_add_trooper(body, detail, glow, Vector3.ZERO, 1.04, MARK_ORANGE, true, 0)
	_add_mesh(_head, "HeadSolid", body, _armor_mat)
	_add_mesh(_head, "DetailSolid", detail, _metal_mat)
	_add_mesh(_head, "HeadGlow", glow, _glow_mat, false)
	_spawn_rifle(Vector3(0.17, 0.98, -0.18) * 1.04, 1.04, true)


## Baut einen Klonkrieger in Klonrüstung. body = Rüstung, detail = Anzug/Gerät,
## glow = kleine Statuslichter, mark = Truppfarbe (501st blau / 212th orange).
func _add_trooper(body: SurfaceTool, detail: SurfaceTool, glow: SurfaceTool, origin: Vector3, sc: float, mark: Color, heavy: bool, variant: int) -> void:
	var white := ARMOR_WHITE
	var suit := SUIT_DARK
	# Beine, Kniepolster, Stiefel
	for side in [-1.0, 1.0]:
		var x: float = side * 0.105
		_add_limb(body, origin, sc, Vector3(x, 0.80, 0.0), Vector3(x, 0.46, 0.0), 0.155, white)
		_add_limb(body, origin, sc, Vector3(x, 0.46, 0.0), Vector3(x, 0.16, 0.0), 0.135, white)
		HothGeometry.add_sphere(body, _pt(origin, sc, Vector3(x, 0.46, -0.045)), 0.075 * sc, white, 8, 5, Basis.IDENTITY, Vector3(1.0, 1.0, 0.7))
		HothGeometry.add_box(body, _pt(origin, sc, Vector3(x, 0.085, -0.025)), Vector3(0.15, 0.17, 0.25) * sc, suit)
		HothGeometry.add_box(body, _pt(origin, sc, Vector3(x, 0.165, 0.0)), Vector3(0.155, 0.05, 0.17) * sc, white)
		HothGeometry.add_box(body, _pt(origin, sc, Vector3(x, 0.31, -0.073)), Vector3(0.055, 0.14, 0.016) * sc, mark)
	# Hüfte, Gürtel, Taschen
	HothGeometry.add_box(detail, origin + Vector3(0.0, 0.83, 0.0) * sc, Vector3(0.36, 0.10, 0.23) * sc, suit)
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(detail, _pt(origin, sc, Vector3(side * 0.17, 0.82, -0.08)), Vector3(0.075, 0.10, 0.075) * sc, white)
	HothGeometry.add_box(detail, _pt(origin, sc, Vector3(0.0, 0.83, -0.122)), Vector3(0.09, 0.075, 0.025) * sc, Color(0.35, 0.38, 0.42))
	# Bauch & Brustpanzer
	HothGeometry.add_box(detail, _pt(origin, sc, Vector3(0.0, 0.95, 0.0)), Vector3(0.35, 0.16, 0.22) * sc, suit)
	HothGeometry.add_box(body, _pt(origin, sc, Vector3(0.0, 1.12, 0.0)), Vector3(0.46, 0.30, 0.27) * sc, white)
	HothGeometry.add_box(body, _pt(origin, sc, Vector3(0.0, 1.15, -0.145)), Vector3(0.34, 0.16, 0.05) * sc, white.lightened(0.06))
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(body, _pt(origin, sc, Vector3(side * 0.105, 1.17, -0.163)), Vector3(0.085, 0.22, 0.022) * sc, mark)
	HothGeometry.add_box(body, _pt(origin, sc, Vector3(0.0, 0.96, -0.115)), Vector3(0.26, 0.11, 0.035) * sc, white.lightened(0.04))
	# Hals & Helm
	HothGeometry.add_cyl(detail, _pt(origin, sc, Vector3(0.0, 1.30, 0.0)), 0.075, 0.09, 0.10 * sc, 8, suit)
	HothGeometry.add_sphere(body, _pt(origin, sc, Vector3(0.0, 1.43, 0.0)), 0.155 * sc, white, 12, 7, Basis.IDENTITY, Vector3(1.0, 1.05, 1.04))
	var dark := Color(0.035, 0.04, 0.045)
	HothGeometry.add_box(detail, _pt(origin, sc, Vector3(0.0, 1.465, -0.142)), Vector3(0.20, 0.045, 0.045) * sc, dark)
	HothGeometry.add_box(detail, _pt(origin, sc, Vector3(0.0, 1.395, -0.150)), Vector3(0.045, 0.13, 0.035) * sc, dark)
	HothGeometry.add_box(detail, _pt(origin, sc, Vector3(0.0, 1.335, -0.140)), Vector3(0.085, 0.045, 0.04) * sc, Color(0.20, 0.22, 0.25))
	HothGeometry.add_box(body, _pt(origin, sc, Vector3(0.0, 1.565, -0.005)), Vector3(0.034, 0.06, 0.19) * sc, mark)
	for side in [-1.0, 1.0]:
		HothGeometry.add_cyl(body, _pt(origin, sc, Vector3(side * 0.155, 1.44, 0.0)), 0.052, 0.058, 0.05 * sc, 8, white, Basis(Vector3.BACK, PI * 0.5))
		HothGeometry.add_box(body, _pt(origin, sc, Vector3(side * 0.148, 1.42, -0.05)), Vector3(0.016, 0.11, 0.09) * sc, mark)
	# Schulterplatten
	for side in [-1.0, 1.0]:
		HothGeometry.add_sphere(body, _pt(origin, sc, Vector3(side * 0.27, 1.23, 0.0)), 0.115 * sc, white, 10, 6, Basis.IDENTITY, Vector3(1.05, 0.95, 1.05))
	# Arme: rechte Hand am Griff, linke am Vorderschaft
	var hand_r := Vector3(0.17, 0.98, -0.18)
	var hand_l := Vector3(0.02, 0.99, -0.34)
	var shoulder_r := Vector3(0.27, 1.20, 0.0)
	var shoulder_l := Vector3(-0.27, 1.20, 0.0)
	var elbow_r := Vector3(0.30, 1.04, -0.05)
	var elbow_l := Vector3(-0.16, 1.04, -0.19)
	_add_limb(body, origin, sc, shoulder_r, elbow_r, 0.125, white)
	_add_limb(body, origin, sc, elbow_r, hand_r, 0.105, white)
	_add_limb(body, origin, sc, shoulder_l, elbow_l, 0.125, white)
	_add_limb(body, origin, sc, elbow_l, hand_l, 0.105, white)
	HothGeometry.add_sphere(detail, _pt(origin, sc, hand_r), 0.058 * sc, suit, 8, 5)
	HothGeometry.add_sphere(detail, _pt(origin, sc, hand_l), 0.058 * sc, suit, 8, 5)
	# Statuslicht am Brustpanzer
	HothGeometry.add_box(glow, _pt(origin, sc, Vector3(-0.14, 1.20, -0.170)), Vector3(0.035, 0.022, 0.02) * sc, Color.WHITE)
	if variant > 0:
		HothGeometry.add_sphere(body, _pt(origin, sc, Vector3(0.27, 1.25, 0.0)), 0.125 * sc, mark, 10, 5, Basis.IDENTITY, Vector3(1.05, 0.85, 1.05))
	if heavy:
		# 212th-Schwerer: oranges Schulterstück, Rucksack ab Stufe 2, Kama + Antenne ab Stufe 3
		HothGeometry.add_box(body, _pt(origin, sc, Vector3(0.30, 1.26, -0.02)), Vector3(0.17, 0.10, 0.22) * sc, mark)
		if level >= 2:
			HothGeometry.add_box(body, _pt(origin, sc, Vector3(0.0, 1.10, 0.19)), Vector3(0.32, 0.36, 0.14) * sc, white)
			for side in [-1.0, 1.0]:
				HothGeometry.add_cyl(detail, _pt(origin, sc, Vector3(side * 0.10, 1.14, 0.28)), 0.05, 0.05, 0.30 * sc, 8, Color(0.28, 0.30, 0.34))
			HothGeometry.add_box(detail, _pt(origin, sc, Vector3(0.0, 1.24, 0.265)), Vector3(0.10, 0.10, 0.03) * sc, mark)
		if level >= 3:
			HothGeometry.add_box_basis(body, _pt(origin, sc, Vector3(0.0, 0.66, -0.14)), Vector3(0.30, 0.36, 0.03) * sc, mark, Basis(Vector3.RIGHT, -0.12))
			for side in [-1.0, 1.0]:
				HothGeometry.add_box_basis(body, _pt(origin, sc, Vector3(side * 0.19, 0.68, 0.0)), Vector3(0.03, 0.34, 0.22) * sc, mark, Basis(Vector3.BACK, side * 0.10))
			HothGeometry.add_cyl(detail, _pt(origin, sc, Vector3(0.20, 1.45, 0.20)), 0.012, 0.016, 0.46 * sc, 6, Color(0.20, 0.22, 0.25))
			HothGeometry.add_sphere(glow, _pt(origin, sc, Vector3(0.20, 1.69, 0.20)), 0.03 * sc, Color.WHITE, 6, 4)


## Erzeugt einen Lauf (Blastergewehr oder schwerer Ionenblaster) an der Handposition.
func _spawn_rifle(pos: Vector3, sc: float, heavy: bool) -> void:
	var holder := Node3D.new()
	holder.name = "Barrel%d" % _barrels.size()
	holder.position = pos
	holder.scale = Vector3.ONE * sc
	_head.add_child(holder)
	var st := HothGeometry.begin()
	var glow := HothGeometry.begin()
	var muzzle_z := -0.62
	if heavy:
		_build_heavy_blaster(st, glow)
		muzzle_z = -0.76
	else:
		_build_blaster_rifle(st, glow)
	_add_mesh(holder, "Rifle", st, _metal_mat)
	_add_mesh(holder, "RifleGlow", glow, _glow_mat, false)
	var marker := Marker3D.new()
	marker.name = "Muzzle"
	marker.position = Vector3(0.0, 0.012, muzzle_z)
	holder.add_child(marker)
	_barrels.append(holder)
	_muzzles.append(marker)
	_barrel_rest.append(pos)
	_barrel_rest_rot.append(Vector3.ZERO)
	_recoil.append(0.0)


## E-11-artiges Blastergewehr (läuft entlang -Z).
func _build_blaster_rifle(st: SurfaceTool, glow: SurfaceTool) -> void:
	HothGeometry.add_box(st, Vector3(0.0, 0.0, -0.14), Vector3(0.055, 0.085, 0.38), GUNMETAL)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.015, -0.44), 0.020, 0.024, 0.34, 8, GUNMETAL_LIGHT, Basis(Vector3.RIGHT, PI * 0.5))
	HothGeometry.add_cyl(st, Vector3(0.0, 0.015, -0.58), 0.028, 0.028, 0.04, 8, GUNMETAL, Basis(Vector3.RIGHT, PI * 0.5))
	HothGeometry.add_cyl(st, Vector3(0.0, 0.078, -0.12), 0.022, 0.022, 0.24, 8, GUNMETAL_LIGHT, Basis(Vector3.RIGHT, PI * 0.5))
	HothGeometry.add_box(st, Vector3(0.0, 0.055, -0.04), Vector3(0.03, 0.03, 0.04), GUNMETAL)
	HothGeometry.add_box(st, Vector3(0.0, -0.015, 0.11), Vector3(0.048, 0.075, 0.16), GUNMETAL)
	HothGeometry.add_box(st, Vector3(0.0, -0.085, -0.10), Vector3(0.036, 0.11, 0.055), GUNMETAL_LIGHT)
	HothGeometry.add_box_basis(st, Vector3(0.0, -0.075, -0.02), Vector3(0.036, 0.08, 0.05), GUNMETAL, Basis(Vector3.RIGHT, 0.25))
	HothGeometry.add_box(st, Vector3(0.0, 0.028, -0.28), Vector3(0.062, 0.022, 0.14), _accent.darkened(0.15))
	HothGeometry.add_box(glow, Vector3(0.0, 0.105, -0.255), Vector3(0.018, 0.016, 0.06), Color.WHITE)


## Schwerer Ionenblaster des Klon-Schweren (dicker Emitter mit Leuchtspulen).
func _build_heavy_blaster(st: SurfaceTool, glow: SurfaceTool) -> void:
	HothGeometry.add_box(st, Vector3(0.0, 0.0, -0.18), Vector3(0.085, 0.12, 0.46), GUNMETAL)
	HothGeometry.add_box(st, Vector3(0.0, 0.085, -0.20), Vector3(0.06, 0.05, 0.34), GUNMETAL_LIGHT)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.01, -0.52), 0.055, 0.064, 0.26, 10, GUNMETAL_LIGHT, Basis(Vector3.RIGHT, PI * 0.5))
	HothGeometry.add_cyl(st, Vector3(0.0, 0.01, -0.66), 0.045, 0.052, 0.06, 10, GUNMETAL, Basis(Vector3.RIGHT, PI * 0.5))
	HothGeometry.add_cyl(st, Vector3(0.0, 0.01, -0.72), 0.026, 0.028, 0.12, 8, GUNMETAL_LIGHT, Basis(Vector3.RIGHT, PI * 0.5))
	for i in 2:
		HothGeometry.add_cyl(glow, Vector3(0.0, 0.01, -0.46 - float(i) * 0.085), 0.068, 0.068, 0.022, 12, Color.WHITE, Basis(Vector3.RIGHT, PI * 0.5), false, false)
	HothGeometry.add_box(st, Vector3(0.0, -0.02, 0.12), Vector3(0.065, 0.095, 0.16), GUNMETAL)
	HothGeometry.add_box(st, Vector3(0.0, -0.115, -0.12), Vector3(0.05, 0.13, 0.08), GUNMETAL_LIGHT)
	HothGeometry.add_box(st, Vector3(0.0, 0.04, -0.26), Vector3(0.092, 0.035, 0.16), MARK_ORANGE.darkened(0.1))
	HothGeometry.add_box_basis(st, Vector3(0.0, -0.085, 0.0), Vector3(0.04, 0.09, 0.055), GUNMETAL, Basis(Vector3.RIGHT, 0.25))
	HothGeometry.add_box(glow, Vector3(0.0, 0.125, -0.10), Vector3(0.03, 0.016, 0.10), Color.WHITE)
	if level >= 3:
		HothGeometry.add_cyl(st, Vector3(0.0, -0.085, -0.52), 0.020, 0.024, 0.36, 8, GUNMETAL_LIGHT, Basis(Vector3.RIGHT, PI * 0.5))
		HothGeometry.add_cyl(glow, Vector3(0.0, -0.085, -0.62), 0.032, 0.032, 0.02, 10, Color.WHITE, Basis(Vector3.RIGHT, PI * 0.5), false, false)


# --- Jedi ------------------------------------------------------------------------

## Ahsoka: vollständig animiertes Rig (getrennte Körperteile, zwei unabhängige Arme,
## Obi-Ani-Drehungen, Figure-8, Schwerter hinter dem Rücken, Spezialangriff, Wurf,
## Lichtspuren und Funken). Siehe scripts/entities/ahsoka_rig.gd.
func _build_ahsoka() -> void:
	var rig = AhsokaRigScript.new()
	rig.build(_head, level, _cloth_mat, _metal_mat, _skin_mat, _glow_mat, _blade_core_mat, _blade_halo_mat, _sabre_color(), self)
	_ahsoka_rig = rig
	for i in rig.get_barrel_count():
		_barrels.append(rig.get_barrel(i))
		_muzzles.append(rig.get_muzzle(i))
		_barrel_rest.append(Vector3.ZERO)
		_barrel_rest_rot.append(Vector3.ZERO)
		_recoil.append(0.0)
		_hide_timers.append(0.0)
	rig.set_attack_period(_attack_period)


## Übergibt die Angriffsdauer (1 / Feuerrate) an das Rig: höhere Stufen spielen die
## Kombinationen schneller, ohne die Choreografie zu wechseln.
func set_attack_period(period: float) -> void:
	_attack_period = maxf(period, 0.08)
	if _ahsoka_rig != null:
		_ahsoka_rig.set_attack_period(_attack_period)


## Ziel erfasst/verloren: Ahsoka wechselt zwischen Kampfhaltung und ruhiger Haltung.
func set_engaged(engaged: bool) -> void:
	if _ahsoka_rig != null:
		_ahsoka_rig.set_engaged(engaged)


func _build_anakin() -> void:
	var body := HothGeometry.begin()
	var detail := HothGeometry.begin()
	var skin := HothGeometry.begin()
	var glow := HothGeometry.begin()
	var robe := Color(0.14, 0.11, 0.09)
	var tunic := Color(0.20, 0.17, 0.14)
	var tabard := Color(0.25, 0.20, 0.15)
	var pants := Color(0.10, 0.095, 0.095)
	var leather := Color(0.24, 0.16, 0.10)
	var boots := Color(0.08, 0.07, 0.07)
	var skin_col := Color(0.88, 0.66, 0.52)
	var hair := Color(0.23, 0.15, 0.09)
	var g := Vector3.ZERO
	# Beine, hohe Stiefel
	for side in [-1.0, 1.0]:
		var x: float = side * 0.10
		_add_limb(body, g, 1.0, Vector3(x, 0.86, 0.0), Vector3(x, 0.52, 0.01), 0.16, pants)
		_add_limb(body, g, 1.0, Vector3(x, 0.52, 0.01), Vector3(x, 0.24, 0.0), 0.135, boots)
		HothGeometry.add_box(body, Vector3(x, 0.16, 0.0), Vector3(0.155, 0.12, 0.18), boots)
		HothGeometry.add_box(body, Vector3(x, 0.055, -0.055), Vector3(0.165, 0.11, 0.29), boots)
		HothGeometry.add_box(detail, Vector3(x, 0.505, -0.06), Vector3(0.17, 0.04, 0.03), leather)
	# Hüfte, Gürtel, Tabarde
	HothGeometry.add_box(body, Vector3(0.0, 0.90, 0.0), Vector3(0.33, 0.14, 0.21), pants)
	HothGeometry.add_box(detail, Vector3(0.0, 0.935, 0.0), Vector3(0.36, 0.065, 0.24), leather)
	HothGeometry.add_box(detail, Vector3(0.0, 0.935, -0.125), Vector3(0.085, 0.08, 0.025), Color(0.72, 0.66, 0.52))
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(detail, Vector3(side * 0.155, 0.915, -0.10), Vector3(0.07, 0.095, 0.05), leather)
	HothGeometry.add_box_basis(body, Vector3(0.0, 0.65, -0.125), Vector3(0.19, 0.50, 0.035), tabard, Basis(Vector3.RIGHT, -0.05))
	HothGeometry.add_box_basis(body, Vector3(0.0, 0.67, 0.125), Vector3(0.22, 0.46, 0.035), tabard, Basis(Vector3.RIGHT, 0.06))
	for side in [-1.0, 1.0]:
		HothGeometry.add_box_basis(body, Vector3(side * 0.175, 0.70, 0.0), Vector3(0.035, 0.40, 0.18), tabard, Basis(Vector3.BACK, side * 0.08))
	# Tunika
	HothGeometry.add_box(body, Vector3(0.0, 1.16, 0.0), Vector3(0.38, 0.40, 0.22), tunic)
	HothGeometry.add_box(body, Vector3(0.0, 1.19, -0.115), Vector3(0.13, 0.26, 0.025), tabard)
	HothGeometry.add_box(body, Vector3(0.0, 1.33, -0.108), Vector3(0.20, 0.035, 0.03), tunic.lightened(0.10))
	# Robe: Schulterlage und Umhang hinten
	HothGeometry.add_box(body, Vector3(0.0, 1.35, 0.03), Vector3(0.52, 0.10, 0.27), robe)
	HothGeometry.add_box_basis(body, Vector3(0.0, 0.98, 0.155), Vector3(0.48, 0.74, 0.045), robe, Basis(Vector3.RIGHT, 0.05))
	if level >= 2:
		for side in [-1.0, 1.0]:
			HothGeometry.add_box_basis(body, Vector3(side * 0.255, 1.28, 0.05), Vector3(0.16, 0.42, 0.24), robe, Basis(Vector3.BACK, -side * 0.10))
		HothGeometry.add_box(body, Vector3(0.0, 1.44, 0.05), Vector3(0.30, 0.14, 0.26), robe)
		HothGeometry.add_box_basis(body, Vector3(0.0, 0.62, 0.175), Vector3(0.50, 0.60, 0.04), robe, Basis(Vector3.RIGHT, 0.08))
	if level >= 3:
		for side in [-1.0, 1.0]:
			HothGeometry.add_sphere(detail, Vector3(side * 0.285, 1.36, 0.0), 0.115, Color(0.55, 0.56, 0.58), 8, 5, Basis.IDENTITY, Vector3(1.0, 0.7, 1.0))
		HothGeometry.add_box(detail, Vector3(0.0, 1.37, -0.12), Vector3(0.11, 0.09, 0.035), Color(0.62, 0.62, 0.64))
	# Hals & Kopf
	_add_limb(skin, g, 1.0, Vector3(0.0, 1.36, 0.0), Vector3(0.0, 1.47, 0.0), 0.085, skin_col)
	HothGeometry.add_sphere(skin, Vector3(0.0, 1.58, 0.0), 0.125, skin_col, 12, 7, Basis.IDENTITY, Vector3(1.0, 1.08, 1.0))
	# Haare: Kappe oben, kurzer Pony über der Stirn, schmale Koteletten
	HothGeometry.add_sphere(skin, Vector3(0.0, 1.645, 0.022), 0.128, hair, 12, 6, Basis.IDENTITY, Vector3(1.02, 0.82, 1.0))
	HothGeometry.add_box_basis(skin, Vector3(0.0, 1.655, -0.098), Vector3(0.19, 0.055, 0.045), hair, Basis(Vector3.RIGHT, 0.30))
	for side in [-1.0, 1.0]:
		HothGeometry.add_box(skin, Vector3(side * 0.115, 1.59, 0.04), Vector3(0.03, 0.075, 0.07), hair)
	# Augen & Brauen
	for side in [-1.0, 1.0]:
		HothGeometry.add_sphere(skin, Vector3(side * 0.048, 1.585, -0.112), 0.021, Color(0.95, 0.96, 0.98), 6, 4, Basis.IDENTITY, Vector3(1.0, 0.85, 0.4))
		HothGeometry.add_sphere(skin, Vector3(side * 0.048, 1.585, -0.122), 0.011, Color(0.24, 0.34, 0.50), 6, 4, Basis.IDENTITY, Vector3(1.0, 1.0, 0.4))
		HothGeometry.add_box(skin, Vector3(side * 0.048, 1.625, -0.113), Vector3(0.06, 0.016, 0.02), hair.darkened(0.1))
	HothGeometry.add_box(skin, Vector3(0.0, 1.495, -0.12), Vector3(0.055, 0.014, 0.02), Color(0.60, 0.30, 0.26))
	# Arme mit weiten Robenärmeln und Lederstulpen
	var arm_r := [Vector3(0.30, 1.32, 0.0), Vector3(0.33, 1.12, -0.04), Vector3(0.32, 0.98, -0.14)]
	var arm_l := [Vector3(-0.30, 1.32, 0.0), Vector3(-0.36, 1.12, -0.04), Vector3(-0.33, 0.97, -0.12)]
	for arm in [arm_r, arm_l]:
		var shoulder: Vector3 = arm[0]
		var elbow: Vector3 = arm[1]
		var hand: Vector3 = arm[2]
		_add_limb(body, g, 1.0, shoulder, elbow, 0.145, robe)
		_add_limb(body, g, 1.0, elbow, elbow.lerp(hand, 0.55), 0.135, robe)
		_add_limb(skin, g, 1.0, elbow.lerp(hand, 0.50), hand, 0.095, skin_col)
		HothGeometry.add_cyl(detail, elbow.lerp(hand, 0.62), 0.072, 0.075, 0.10, 8, leather, _basis_along(hand - elbow))
		HothGeometry.add_sphere(skin, hand, 0.058, skin_col, 8, 5)
	# Statuslicht am Gürtel
	HothGeometry.add_box(glow, Vector3(0.09, 0.935, -0.126), Vector3(0.032, 0.028, 0.02), Color.WHITE)
	_add_mesh(_head, "HeadSolid", body, _cloth_mat)
	_add_mesh(_head, "DetailSolid", detail, _metal_mat)
	_add_mesh(_head, "SkinSolid", skin, _skin_mat)
	_add_mesh(_head, "HeadGlow", glow, _glow_mat, false)
	_spawn_sabre(Vector3(0.32, 0.98, -0.14), 1.0 + 0.08 * float(level - 1), Vector3(-0.26, 0.0, -0.40))


## Baut ein Lichtschwert an der Handposition: Griff, heller Klingenkern, farbiger Schein.
func _spawn_sabre(pos: Vector3, blade_len: float, rest_rot: Vector3) -> void:
	var holder := Node3D.new()
	holder.name = "Barrel%d" % _barrels.size()
	holder.position = pos
	holder.rotation = rest_rot
	_head.add_child(holder)
	var st := HothGeometry.begin()
	HothGeometry.add_cyl(st, Vector3(0.0, 0.02, 0.0), 0.026, 0.030, 0.22, 8, Color(0.66, 0.68, 0.73))
	for i in 3:
		HothGeometry.add_cyl(st, Vector3(0.0, -0.06 + 0.045 * float(i), 0.0), 0.031, 0.031, 0.018, 8, Color(0.12, 0.13, 0.15))
	HothGeometry.add_cyl(st, Vector3(0.0, 0.135, 0.0), 0.038, 0.028, 0.055, 8, Color(0.74, 0.76, 0.80))
	HothGeometry.add_cyl(st, Vector3(0.0, 0.172, 0.0), 0.024, 0.030, 0.03, 8, Color(0.14, 0.15, 0.18))
	_add_mesh(holder, "Hilt", st, _metal_mat)
	# Klinge: heller Kern
	var core_mesh := CylinderMesh.new()
	core_mesh.top_radius = 0.018
	core_mesh.bottom_radius = 0.024
	core_mesh.height = blade_len
	core_mesh.radial_segments = 8
	core_mesh.rings = 1
	var core := MeshInstance3D.new()
	core.name = "Blade"
	core.mesh = core_mesh
	core.material_override = _blade_core_mat
	core.position = Vector3(0.0, 0.19 + blade_len * 0.5, 0.0)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(core)
	# Farbiger Schein um die Klinge
	var halo_mesh := CylinderMesh.new()
	halo_mesh.top_radius = 0.066
	halo_mesh.bottom_radius = 0.078
	halo_mesh.height = blade_len + 0.04
	halo_mesh.radial_segments = 8
	halo_mesh.rings = 1
	var halo := MeshInstance3D.new()
	halo.name = "BladeHalo"
	halo.mesh = halo_mesh
	halo.material_override = _blade_halo_mat
	halo.position = core.position
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(halo)
	var marker := Marker3D.new()
	marker.name = "Muzzle"
	marker.position = Vector3(0.0, 0.20 + blade_len, 0.0)
	holder.add_child(marker)
	_barrels.append(holder)
	_muzzles.append(marker)
	_barrel_rest.append(pos)
	_barrel_rest_rot.append(rest_rot)
	_recoil.append(0.0)
	_hide_timers.append(0.0)


# --- Mündungsfeuer ---------------------------------------------------------------

func _create_flashes() -> void:
	if _is_jedi():
		return
	var st := HothGeometry.begin()
	HothGeometry.add_sphere(st, Vector3.ZERO, 1.0, Color.WHITE, 8, 5)
	_flash_mesh = HothGeometry.commit(st)
	for i in _muzzles.size():
		var flash := MeshInstance3D.new()
		flash.name = "MuzzleFlash"
		flash.mesh = _flash_mesh
		flash.material_override = _flash_mat
		flash.visible = false
		flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_muzzles[i].add_child(flash)
		_flash_nodes.append(flash)


# --- Animation -------------------------------------------------------------------

## Löst einen Schuss aus. Klone: Rückstoß + Mündungsfeuer am nächsten Lauf.
## Jedi: Klingenhieb (is_throw = false) oder Wurf (is_throw = true, Klinge verschwindet kurz).
## Gibt die Weltposition der benutzten Mündung/Klingenspitze zurück.
func play_fire(is_throw: bool = false) -> Vector3:
	if _barrels.is_empty():
		return get_next_muzzle_global()
	if _is_jedi():
		var sabre_index := _next_muzzle % _barrels.size()
		_next_muzzle = (sabre_index + 1) % _barrels.size()
		if sabre_index < _hide_timers.size() and _hide_timers[sabre_index] > 0.0:
			_hide_timers[sabre_index] = 0.0
			_barrels[sabre_index].visible = true
			if _ahsoka_rig != null:
				_ahsoka_rig.on_sabre_returned(sabre_index)
		var throwing := is_throw and level >= 2
		if throwing:
			_throw_timer = _throw_duration
			_throw_saber = sabre_index
			if sabre_index < _hide_timers.size():
				_hide_timers[sabre_index] = SABRE_HIDE_TIME
			_barrels[sabre_index].visible = false
		else:
			_slash_timer = _slash_duration
			_slash_saber = sabre_index
		if _ahsoka_rig != null:
			_ahsoka_rig.trigger(throwing, sabre_index)
			return _ahsoka_rig.get_trigger_tip_global(sabre_index)
		return _muzzles[sabre_index].global_position
	var idx := _next_muzzle % _barrels.size()
	_next_muzzle = (idx + 1) % _barrels.size()
	_recoil[idx] = 1.0
	_kick = 0.65
	_flash_time = _flash_duration
	_active_flash = idx
	if idx < _flash_nodes.size():
		var flash := _flash_nodes[idx]
		flash.visible = true
		flash.scale = Vector3.ONE * _flash_size
	return _muzzles[idx].global_position


## Kurzes Aufleuchten nach einem Upgrade.
func play_upgrade() -> void:
	_upgrade_timer = 1.0
	_kick = 1.0


## Weltposition der Mündung, die als Nächstes feuert.
func get_next_muzzle_global() -> Vector3:
	if _muzzles.is_empty():
		return global_position + Vector3(0.0, 1.4, 0.0)
	return _muzzles[_next_muzzle % _muzzles.size()].global_position


## Bewegt Glühen, Rückstoß, Klingenbewegung und Mündungsfeuer weiter.
func advance(delta: float) -> void:
	_time += delta
	_flash_time = maxf(0.0, _flash_time - delta)
	_upgrade_timer = maxf(0.0, _upgrade_timer - delta)
	_kick = move_toward(_kick, 0.0, delta * 5.0)
	if _flash_time <= 0.0:
		for f in _flash_nodes:
			if f.visible:
				f.visible = false
	if _is_jedi():
		for i in _hide_timers.size():
			if _hide_timers[i] > 0.0:
				_hide_timers[i] = maxf(0.0, _hide_timers[i] - delta)
				if _hide_timers[i] <= 0.0 and i < _barrels.size():
					_barrels[i].visible = true
		_slash_timer = maxf(0.0, _slash_timer - delta)
		_throw_timer = maxf(0.0, _throw_timer - delta)
		if _ahsoka_rig != null:
			# Ahsoka: komplettes Rig (Körper, beide Arme, Beine, Lichtspuren).
			_ahsoka_rig.update(delta)
		else:
			# Anakin: einfacher Klingenhieb/Wurfstoß am festen Modell.
			var slash_s := 1.0 - _slash_timer / _slash_duration if _slash_timer > 0.0 else 0.0
			var throw_s := 1.0 - _throw_timer / _throw_duration if _throw_timer > 0.0 else 0.0
			for i in _barrels.size():
				var rest: Vector3 = _barrel_rest_rot[i]
				var rot := rest
				if _slash_timer > 0.0 and i == _slash_saber:
					var sweep := clampf(slash_s, 0.0, 1.0)
					rot.z = rest.z + lerpf(-1.05, 1.05, sweep)
					rot.x = rest.x - 0.45 * sin(sweep * PI)
				elif _throw_timer > 0.0 and i == _throw_saber:
					var thrust := sin(clampf(throw_s, 0.0, 1.0) * PI)
					rot.x = rest.x - 0.55 * thrust
					rot.z = rest.z - 0.25 * thrust
				_barrels[i].rotation = rot
	else:
		for i in _barrels.size():
			_recoil[i] = move_toward(_recoil[i], 0.0, delta * 5.5)
			var r: float = _recoil[i]
			_barrels[i].position = _barrel_rest[i] + Vector3(0.0, 0.0, 0.075 * r)
			_barrels[i].rotation.x = 0.16 * r
	if _head != null:
		_head.position.y = _head_rest_y + _kick * 0.012
	if _glow_mat != null:
		var pulse := 0.5 + 0.5 * sin(_time * 3.2 + _phase)
		_glow_mat.emission_energy_multiplier = _glow_base_energy + pulse * 0.4 + _kick * 1.4 + _upgrade_timer * 2.4
	if _blade_core_mat != null:
		var bpulse := 0.5 + 0.5 * sin(_time * 3.2 + _phase)
		var core_base := 2.6 if _ahsoka_rig != null else 2.2
		_blade_core_mat.emission_energy_multiplier = core_base + bpulse * 0.6 + _kick * 1.5 + _upgrade_timer * 2.2
		_blade_halo_mat.albedo_color = Color(_sabre_color().r, _sabre_color().g, _sabre_color().b, 0.50 + 0.10 * bpulse + _upgrade_timer * 0.22)
	if _flash_time > 0.0:
		var t := clampf(_flash_time / maxf(_flash_duration, 0.001), 0.0, 1.0)
		if _active_flash >= 0 and _active_flash < _flash_nodes.size():
			var flash := _flash_nodes[_active_flash]
			flash.visible = true
			flash.scale = Vector3.ONE * _flash_size * (0.55 + 0.85 * t)
		_flash_mat.albedo_color = Color(_flash_color.r, _flash_color.g, _flash_color.b, clampf(t * 1.35, 0.0, 1.0))


# --- Abfragen (auch für Tests) ---------------------------------------------------

func get_head() -> Node3D:
	return _head


func get_barrels() -> Array[Node3D]:
	return _barrels.duplicate()


func get_muzzles() -> Array[Marker3D]:
	return _muzzles.duplicate()


func get_model_height() -> float:
	match tower_type:
		"ahsoka":
			return BASE_TOP + 1.86 + 0.025 * float(level - 1)
		"anakin":
			return BASE_TOP + 1.78
		"clone_heavy":
			return BASE_TOP + 1.66 + (0.10 if level >= 3 else 0.0)
		_:
			return BASE_TOP + 1.70


func get_glow_energy() -> float:
	return _glow_mat.emission_energy_multiplier if _glow_mat != null else 0.0


func is_flash_visible() -> bool:
	if _flash_time > 0.0 and _active_flash >= 0 and _active_flash < _flash_nodes.size():
		return _flash_nodes[_active_flash].visible
	return false
