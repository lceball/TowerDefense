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
## Zusatz-Knochen für Anakins Umhang (wehen bei Bewegung und Angriffen mit).
const ANAKIN_CAPE_BONES: Array = [
	["cape_l", "chest", Vector3(-0.10, 0.26, 0.12)],
	["cape_r", "chest", Vector3(0.10, 0.26, 0.12)],
]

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
## Skill-Tree-Energie: 0 = keine Skills (Darstellung wie bisher), bis 1 = Capstone.
## Erhöht Leuchten und Klingenschein leicht, ohne die Lesbarkeit zu stören.
var _skill_energy: float = 0.0
var _skill_color: Color = Color.WHITE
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
var _push_timer: float = 0.0
var _push_duration: float = 0.72
var _ability_glow: float = 0.0
var _hide_timers: Array[float] = []
# Ahsoka: prozedurales Rig mit Körper-, Arm- und Beinanimation (nur für tower_type "ahsoka").
var _ahsoka_rig = null
# Skelett-Rigs der Klon-Gruppe bzw. Anakins (CharacterRig) und ihr Animationszustand.
var _clone_rigs: Array[CharacterRig] = []
var _clone_heavy: bool = false
var _anakin_rig: CharacterRig = null
var _engaged: bool = false
var _aim_blend: float = 0.0
var _combo: int = 0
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
	_push_timer = 0.0
	_ability_glow = 0.0
	_hide_timers.clear()
	_ahsoka_rig = null
	_clone_rigs.clear()
	_clone_heavy = false
	_anakin_rig = null
	_engaged = false
	_aim_blend = 0.0
	_combo = 0


## Erzeugt aus einer fertig gebauten Vorlage eine eigene Kopie für einen Turm. Knoten,
## Meshes und statische Materialien werden geteilt; nur die animierten Materialien,
## Skelette und das Ahsoka-Rig sind eigen. Das ist deutlich schneller als build() und
## wird vom TowerVisualPool für jedes Platzieren genutzt.
func clone_from(template: TowerVisual) -> void:
	if template == null or template._head == null:
		build(template.tower_type if template != null else "clone_trooper", template.level if template != null else 1)
		return
	for child in get_children():
		remove_child(child)
		child.free()
	tower_type = template.tower_type
	level = template.level
	_accent = template._accent
	_phase = template._phase
	_glow_color = template._glow_color
	_flash_color = template._flash_color
	_flash_size = template._flash_size
	_flash_duration = template._flash_duration
	_glow_base_energy = template._glow_base_energy
	_attack_period = template._attack_period
	_slash_duration = template._slash_duration
	_throw_duration = template._throw_duration
	_push_duration = template._push_duration
	_skill_energy = 0.0
	_skill_color = Color.WHITE
	# Statische Materialien und Effekt-Mesh teilen.
	_base_mat = template._base_mat
	_armor_mat = template._armor_mat
	_cloth_mat = template._cloth_mat
	_skin_mat = template._skin_mat
	_metal_mat = template._metal_mat
	_flash_mesh = template._flash_mesh
	# Animierte Materialien braucht jede Instanz für sich.
	_glow_mat = template._glow_mat.duplicate() as StandardMaterial3D if template._glow_mat != null else null
	_flash_mat = template._flash_mat.duplicate() as StandardMaterial3D if template._flash_mat != null else null
	_blade_core_mat = template._blade_core_mat.duplicate() as StandardMaterial3D if template._blade_core_mat != null else null
	_blade_halo_mat = template._blade_halo_mat.duplicate() as StandardMaterial3D if template._blade_halo_mat != null else null
	# Knotenbaum kopieren (Ressourcen bleiben geteilt) und animierte Materialien umsetzen.
	for child in template.get_children():
		add_child(child.duplicate())
	_head = get_node_or_null("Head") as Node3D
	if _head != null:
		for node in _head.find_children("*", "MeshInstance3D", true, false):
			_rebind_mesh_materials(node as MeshInstance3D, template)
	for child in get_children():
		if child is MeshInstance3D and child != _head:
			_rebind_mesh_materials(child as MeshInstance3D, template)
	# Läufe, Mündungen und Mündungsfeuer im neuen Baum wiederfinden.
	_barrels.clear()
	_muzzles.clear()
	_flash_nodes.clear()
	_barrel_rest.clear()
	_barrel_rest_rot.clear()
	_recoil.clear()
	_hide_timers.clear()
	var barrel_count := template._barrels.size()
	for i in barrel_count:
		var barrel := _head.get_node_or_null("Barrel%d" % i) as Node3D if _head != null else null
		var muzzle := barrel.get_node_or_null("Muzzle") as Marker3D if barrel != null else null
		_barrels.append(barrel)
		_muzzles.append(muzzle)
		var flash := muzzle.get_node_or_null("MuzzleFlash") as MeshInstance3D if muzzle != null else null
		if flash != null:
			_flash_nodes.append(flash)
		_barrel_rest.append(template._barrel_rest[i] if i < template._barrel_rest.size() else Vector3.ZERO)
		_barrel_rest_rot.append(template._barrel_rest_rot[i] if i < template._barrel_rest_rot.size() else Vector3.ZERO)
		_recoil.append(0.0)
		_hide_timers.append(0.0)
	_head_rest_y = template._head_rest_y
	_next_muzzle = 0
	_active_flash = -1
	_clone_heavy = template._clone_heavy
	_clone_rigs.clear()
	_anakin_rig = null
	_ahsoka_rig = null
	if tower_type == "anakin":
		_anakin_rig = _head.get_node_or_null("Rig") as CharacterRig if _head != null else null
		if _anakin_rig != null:
			# Duplizierte Rigs starten leer: Skelett und Skin frisch aufbauen (gleiche Knochen).
			_anakin_rig.setup(ANAKIN_CAPE_BONES)
	elif tower_type == "ahsoka":
		if template._ahsoka_rig != null and _head != null and template._ahsoka_rig.has_method("duplicate_rebound"):
			_ahsoka_rig = template._ahsoka_rig.duplicate_rebound(_head, self)
	else:
		for i in barrel_count:
			var rig := _head.get_node_or_null("Rig%d" % i) as CharacterRig if _head != null else null
			if rig != null:
				rig.setup([])
				_clone_rigs.append(rig)
	reset_for_reuse()


## Setzt für eine Kopie die animierten Materialien (Leuchten, Mündungsfeuer, Klingen) ein.
func _rebind_mesh_materials(mi: MeshInstance3D, template: TowerVisual) -> void:
	if mi == null:
		return
	var override := mi.material_override
	if override != null:
		if _glow_mat != null and override == template._glow_mat:
			mi.material_override = _glow_mat
		elif _flash_mat != null and override == template._flash_mat:
			mi.material_override = _flash_mat
		elif _blade_core_mat != null and override == template._blade_core_mat:
			mi.material_override = _blade_core_mat
		elif _blade_halo_mat != null and override == template._blade_halo_mat:
			mi.material_override = _blade_halo_mat
		return
	if _glow_mat != null and template._glow_mat != null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
		if mi.mesh.surface_get_material(0) == template._glow_mat:
			mi.material_override = _glow_mat


## Versetzt das Modell in den Ausgangszustand, bevor es aus dem Vorrat an einen
## anderen Turm übergeben wird: Rückstoß, Mündungsfeuer, Klingen, Fähigkeitsglühen
## und Kampfhaltung werden zurückgesetzt. Das Modell selbst bleibt unverändert.
func reset_for_reuse() -> void:
	_time = 0.0
	_flash_time = 0.0
	_kick = 0.0
	_upgrade_timer = 0.0
	_slash_timer = 0.0
	_throw_timer = 0.0
	_push_timer = 0.0
	_ability_glow = 0.0
	_next_muzzle = 0
	_active_flash = -1
	_engaged = false
	_aim_blend = 0.0
	_combo = 0
	_skill_energy = 0.0
	_skill_color = Color.WHITE
	for i in _recoil.size():
		_recoil[i] = 0.0
		if i < _barrels.size() and _barrels[i] != null:
			_barrels[i].visible = true
			if i < _barrel_rest.size():
				_barrels[i].position = _barrel_rest[i]
			if i < _barrel_rest_rot.size():
				_barrels[i].rotation = _barrel_rest_rot[i]
	for i in _hide_timers.size():
		_hide_timers[i] = 0.0
	for f in _flash_nodes:
		if f != null:
			f.visible = false
	if _flash_mat != null:
		_flash_mat.albedo_color = Color(_flash_color.r, _flash_color.g, _flash_color.b, 0.0)
	if _head != null:
		_head.position = Vector3(0.0, _head_rest_y, 0.0)
	if _ahsoka_rig != null:
		_ahsoka_rig.cancel_actions()
	if _anakin_rig != null:
		_update_anakin_pose(0.0)
	if not _clone_rigs.is_empty():
		for i in _clone_rigs.size():
			CharacterAnim.clone_pose(_clone_rigs[i], _clone_heavy, float(i) * 0.37, false, 0.0, 0.0, i)
			_clone_rigs[i].apply()
	advance(0.0)


func _is_jedi() -> bool:
	return tower_type == "ahsoka" or tower_type == "anakin"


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
		_flash_size = 0.28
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
	# Low-Poly-Figurenmaterialien: klare Farbflächen, Facettentöne und harte Kanten.
	if _is_jedi():
		# Gewandfarben sind als sichtbare Farbtöne angelegt: direkt (linear) verwenden.
		_cloth_mat = SurfaceLibrary.create("jedi_cloth_lp", {"panel_seed": _phase * 0.4, "vertex_color_srgb": false})
	else:
		_armor_mat = SurfaceLibrary.create("clone_armor_lp", {"panel_seed": _phase * 0.6 + 2.1})
	_skin_mat = SurfaceLibrary.create("jedi_skin_lp", {"panel_seed": 1.7})
	_metal_mat = SurfaceLibrary.create("fig_metal_lp", {"panel_seed": _phase * 0.5 + 3.3})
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
	var steel_dark := Color(0.30, 0.35, 0.43)
	var steel := Color(0.46, 0.52, 0.62)
	var steel_light := Color(0.58, 0.64, 0.74)
	var snow := Color(0.90, 0.95, 1.0)
	var paint := _accent.darkened(0.08)
	# Achteckiger, zweistufiger Sockel (Low-Poly-Facetten) mit Schnee-Deckplatte.
	HothGeometry.add_cyl(st, Vector3(0.0, 0.05, 0.0), 0.62, 0.70, 0.10, 8, steel_dark)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.13, 0.0), 0.52, 0.58, 0.075, 8, steel)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.172, 0.0), 0.47, 0.485, 0.022, 8, snow)
	# Eck-Strebepfeiler mit Schneekappen.
	for i in 8:
		var a := TAU * float(i) / 8.0 + PI / 8.0
		var dir := Vector3(cos(a), 0.0, sin(a))
		var basis := Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, -0.30)
		HothGeometry.add_box_basis(st, dir * 0.655 + Vector3(0.0, 0.050, 0.0), Vector3(0.13, 0.085, 0.16), steel_dark, basis)
		HothGeometry.add_box_basis(st, dir * 0.685 + Vector3(0.0, 0.096, 0.0), Vector3(0.105, 0.028, 0.12), snow, basis)
	# Sechskant-Bolzen auf der Mittelstufe.
	for i in 8:
		var a := TAU * (float(i) + 0.5) / 8.0
		var dir := Vector3(cos(a), 0.0, sin(a))
		HothGeometry.add_cyl(st, dir * 0.505 + Vector3(0.0, 0.176, 0.0), 0.034, 0.04, 0.026, 6, steel_light)
	# Teamfarbene Warnstreifen vorn links und rechts auf der unteren Stufe.
	for side in [-1.0, 1.0]:
		var aa: float = side * 0.60
		var d := Vector3(sin(aa), 0.0, -cos(aa))
		HothGeometry.add_box_basis(st, d * 0.625 + Vector3(0.0, 0.052, 0.0), Vector3(0.17, 0.044, 0.03), paint, Basis(Vector3.UP, -aa + PI * 0.5))
	# Energiebox hinten mit Lüftungsschlitzen und Antennenmast.
	HothGeometry.add_box(st, Vector3(0.0, 0.215, 0.44), Vector3(0.25, 0.11, 0.13), steel_dark)
	HothGeometry.add_box(st, Vector3(0.0, 0.258, 0.44), Vector3(0.28, 0.03, 0.16), snow)
	for i in 3:
		HothGeometry.add_box(st, Vector3(0.0, 0.185 + 0.026 * float(i), 0.372), Vector3(0.15, 0.015, 0.022), steel_light)
	HothGeometry.add_box(st, Vector3(-0.15, 0.255, 0.44), Vector3(0.05, 0.07, 0.05), steel_light)
	HothGeometry.add_cyl(st, Vector3(-0.15, 0.46, 0.44), 0.011, 0.017, 0.40, 6, steel_dark)
	HothGeometry.add_box_basis(st, Vector3(-0.15, 0.60, 0.44), Vector3(0.10, 0.017, 0.017), steel_light, Basis(Vector3.UP, 0.7))
	HothGeometry.add_box_basis(st, Vector3(-0.15, 0.545, 0.44), Vector3(0.07, 0.015, 0.015), steel_light, Basis(Vector3.UP, -0.5))
	HothGeometry.add_box(glow, Vector3(-0.15, 0.688, 0.44), Vector3(0.036, 0.04, 0.036), Color.WHITE)
	HothGeometry.add_cyl(st, Vector3(0.155, 0.41, 0.445), 0.008, 0.013, 0.30, 6, steel_dark)
	HothGeometry.add_box(glow, Vector3(0.155, 0.572, 0.445), Vector3(0.024, 0.026, 0.024), Color.WHITE)
	# Schneewehen auf der Deckplatte (hinten und seitlich) als facettierte Kuppen.
	var drifts := [[0.50, 0.365, 0.20, 0.14], [1.22, 0.375, 0.17, 0.12], [1.95, 0.36, 0.19, 0.13], [2.55, 0.35, 0.16, 0.11], [-0.62, 0.37, 0.18, 0.12], [-0.12, 0.385, 0.15, 0.10]]
	for d in drifts:
		var ang: float = d[0]
		var drift_rad: float = maxf(float(d[2]), float(d[3])) * 0.5
		var squash := Vector3(float(d[2]) / (2.0 * drift_rad), 0.22, float(d[3]) / (2.0 * drift_rad))
		HothGeometry.add_sphere(st, Vector3(cos(ang) * float(d[1]), 0.188, sin(ang) * float(d[1])), drift_rad, snow, 6, 3, Basis(Vector3.UP, -ang), squash)
	# Leuchtender Akzentring auf der Schräge der Mittelstufe (16 Segmente).
	for i in 16:
		var a := TAU * (float(i) + 0.5) / 16.0
		var dir := Vector3(cos(a), 0.0, sin(a))
		var ring_basis := Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -0.52)
		HothGeometry.add_box_basis(glow, dir * 0.548 + Vector3(0.0, 0.132, 0.0), Vector3(0.052, 0.026, 0.125), Color.WHITE, ring_basis)
	# Stufen-Marken auf der Vorderseite (-Z).
	for i in level:
		var x := (float(i) - float(level - 1) * 0.5) * 0.11
		HothGeometry.add_box(glow, Vector3(x, 0.194, -0.40), Vector3(0.075, 0.024, 0.09), Color.WHITE)
	_add_mesh(self, "BaseSolid", st, _base_mat)
	_add_mesh(self, "BaseGlow", glow, _glow_mat, false)


# --- Klone -----------------------------------------------------------------------

func _build_clone_trooper() -> void:
	_build_clone_family(false)


func _build_clone_heavy() -> void:
	_build_clone_family(true)


## Baut Klon-Soldaten (1 / 2 / 3 Klone je nach Stufe, 501st) oder den Klon-Schweren
## (212th) auf dem CharacterRig. Jeder Klon ist eine voll gegliederte Figur aus 3
## geskinnten Meshes (Rüstung, Details, Leuchten) mit eigenem Blaster.
func _build_clone_family(heavy: bool) -> void:
	var count := 1
	var offsets: Array[Vector3] = [Vector3(0.0, 0.0, 0.0)]
	if not heavy:
		if level == 2:
			count = 2
			offsets = [Vector3(-0.235, 0.0, 0.04), Vector3(0.235, 0.0, 0.04)]
		elif level >= 3:
			count = 3
			offsets = [Vector3(-0.275, 0.0, 0.10), Vector3(0.275, 0.0, 0.10), Vector3(0.0, 0.0, -0.21)]
	elif level >= 3:
		# Veteranen-Werfer: Schulterstütze/ Zielfernrohr-Aufsatz erhöht die Silhouette
		pass
	_clone_rigs.clear()
	var body := HothGeometry.begin()
	var detail := HothGeometry.begin()
	var glow := HothGeometry.begin()
	for i in count:
		var rig: CharacterRig = CharacterRig.new()
		rig.name = "Rig%d" % i
		rig.position = offsets[i]
		_head.add_child(rig)
		rig.setup([])
		CharModels.build_clone(rig, body, detail, glow, heavy, i, level)
		_clone_rigs.append(rig)
	# Ein Mesh je Material, das alle Klone gemeinsam nutzen (nur eigene Skin-Instanzen).
	var armor_mesh := HothGeometry.commit(body, _armor_mat)
	var detail_mesh := HothGeometry.commit(detail, _metal_mat)
	var glow_mesh := HothGeometry.commit(glow, _glow_mat)
	for i in _clone_rigs.size():
		var suffix := "" if i == 0 else str(i)
		var rig3: CharacterRig = _clone_rigs[i]
		rig3.attach_mesh("HeadSolid" + suffix, armor_mesh, _head)
		rig3.attach_mesh("DetailSolid" + suffix, detail_mesh, _head)
		var glow_mi := rig3.attach_mesh("HeadGlow" + suffix, glow_mesh, _head)
		glow_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_clone_heavy = heavy
	# Blaster: im Anschlag der festen Waffenpose verankert (Mündung bleibt ruhig).
	for i in count:
		var rig2: CharacterRig = _clone_rigs[i]
		CharacterAnim.clone_pose(rig2, heavy, 0.0, false, 0.0, 0.0, i)
		rig2.apply()
		var hand: Transform3D = rig2.bone_transform("hand_r")
		var grip := offsets[i] + hand.origin + Vector3(-0.015, -0.045, -0.02)
		_spawn_rig_rifle(grip, heavy, i)


## Hängt einen Blaster (fest im Anschlag) mit Lauf, Mündung und Leuchtteilen an.
func _spawn_rig_rifle(pos: Vector3, heavy: bool, _variant: int) -> void:
	var holder := Node3D.new()
	holder.name = "Barrel%d" % _barrels.size()
	holder.position = pos
	_head.add_child(holder)
	var st := HothGeometry.begin()
	var glow := HothGeometry.begin()
	if heavy:
		_build_heavy_blaster(st, glow)
	else:
		_build_blaster_rifle(st, glow)
	_add_mesh(holder, "Rifle", st, _metal_mat)
	_add_mesh(holder, "RifleGlow", glow, _glow_mat, false)
	var marker := Marker3D.new()
	marker.name = "Muzzle"
	marker.position = Vector3(0.0, 0.08, -0.84) if heavy else Vector3(0.0, 0.085, -0.815)
	holder.add_child(marker)
	_barrels.append(holder)
	_muzzles.append(marker)
	_barrel_rest.append(pos)
	_barrel_rest_rot.append(Vector3.ZERO)
	_recoil.append(0.0)
	_hide_timers.append(0.0)


## Baut den DC-15A-Blaster des Klon-Soldaten: Schaft, facettiertes Gehäuse mit Kühlrippen,
## Zielfernrohr, Lauf mit Mündungsbremse, Abzug und Truppmarkierung. Schussrichtung -Z, Griff um den Ursprung.
func _build_blaster_rifle(st: SurfaceTool, glow: SurfaceTool) -> void:
	var gun := CharModels.GUN
	var gun_hi := CharModels.GUN_HI
	var steel := CharModels.STEEL
	var steel_hi := CharModels.STEEL_HI
	var dark := CharModels.BLACK
	var fwd := Basis(Vector3.RIGHT, -PI / 2)
	# Facettiertes Gehäuse mit Rail, Seitenplatte und blauer Truppmarkierung
	CharModels.facet_plate(st, Vector3(0.0, 0.085, -0.05), Vector3(0.058, 0.092, 0.31), gun, Basis.IDENTITY, 6, 0.34, 0.34)
	CharModels.facet_plate(st, Vector3(0.0, 0.135, -0.06), Vector3(0.038, 0.020, 0.27), gun_hi, Basis.IDENTITY, 4, 0.32, 0.30)
	CharModels.facet_plate(st, Vector3(0.031, 0.085, -0.06), Vector3(0.013, 0.052, 0.19), steel, CharModels.side_basis(1.0), 4, 0.34, 0.30)
	CharModels.facet_plate(st, Vector3(-0.031, 0.085, -0.04), Vector3(0.013, 0.042, 0.12), CharModels.BLUE, CharModels.side_basis(-1.0), 4, 0.34, 0.30)
	CharModels.facet_plate(st, Vector3(0.0, 0.042, -0.05), Vector3(0.048, 0.024, 0.21), gun_hi, Basis.IDENTITY, 4, 0.32, 0.32)
	# Pistolengriff, Abzugsbügel, Abzug
	CharModels.facet_plate(st, Vector3(0.0, 0.012, 0.055), Vector3(0.044, 0.115, 0.054), CharModels.SUIT_HI, Basis(Vector3.RIGHT, 0.30), 8, 0.34, 0.36)
	CharModels.facet_plate(st, Vector3(0.0, 0.012, 0.055), Vector3(0.048, 0.021, 0.060), steel, Basis(Vector3.RIGHT, 0.30), 6, 0.32, 0.30)
	CharModels.facet_plate(st, Vector3(0.0, 0.040, 0.012), Vector3(0.018, 0.016, 0.076), gun_hi, Basis.IDENTITY, 4, 0.32, 0.34)
	CharModels.facet_plate(st, Vector3(0.0, 0.022, 0.004), Vector3(0.012, 0.042, 0.012), steel_hi, Basis(Vector3.RIGHT, -0.25), 4, 0.32, 0.34)
	# Schulterstütze (facettiert) mit Kappe und Wangenauflage
	CharModels.facet_plate(st, Vector3(0.0, 0.076, 0.17), Vector3(0.050, 0.092, 0.21), gun_hi, Basis.IDENTITY, 6, 0.36, 0.34)
	CharModels.facet_plate(st, Vector3(0.0, 0.066, 0.280), Vector3(0.058, 0.108, 0.032), dark, Basis.IDENTITY, 4, 0.34, 0.32)
	CharModels.facet_plate(st, Vector3(0.0, 0.127, 0.165), Vector3(0.044, 0.032, 0.13), CharModels.SUIT_HI, Basis.IDENTITY, 4, 0.32, 0.30)
	CharModels.facet_plate(st, Vector3(0.0, 0.100, 0.24), Vector3(0.032, 0.030, 0.06), gun, Basis.IDENTITY, 4, 0.32, 0.30)
	# Vorderschaft mit Kühlschlitzen und Gasrohr
	CharModels.facet_plate(st, Vector3(0.0, 0.085, -0.31), Vector3(0.056, 0.072, 0.24), gun_hi, Basis.IDENTITY, 6, 0.36, 0.34)
	for k in 3:
		CharModels.facet_plate(st, Vector3(0.029, 0.085, -0.24 - 0.06 * float(k)), Vector3(0.012, 0.034, 0.036), dark, CharModels.side_basis(1.0), 4, 0.32, 0.34)
		CharModels.facet_plate(st, Vector3(-0.029, 0.085, -0.24 - 0.06 * float(k)), Vector3(0.012, 0.034, 0.036), dark, CharModels.side_basis(-1.0), 4, 0.32, 0.34)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.048, -0.52), 0.011, 0.011, 0.22, 6, gun, fwd)
	CharModels.facet_plate(st, Vector3(0.0, 0.048, -0.65), Vector3(0.022, 0.032, 0.036), steel, Basis.IDENTITY, 4, 0.32, 0.30)
	# Zielfernrohr mit Linsen, facettierten Halterungen und Leuchtlinse
	HothGeometry.add_cyl(st, Vector3(0.0, 0.172, -0.08), 0.02, 0.02, 0.25, 8, steel, fwd)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.172, -0.222), 0.028, 0.022, 0.055, 8, gun, fwd)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.172, 0.06), 0.025, 0.02, 0.04, 8, gun, fwd)
	CharModels.facet_plate(st, Vector3(0.0, 0.154, -0.14), Vector3(0.038, 0.032, 0.032), dark, Basis.IDENTITY, 4, 0.32, 0.30)
	CharModels.facet_plate(st, Vector3(0.0, 0.154, -0.02), Vector3(0.038, 0.032, 0.032), dark, Basis.IDENTITY, 4, 0.32, 0.30)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.172, -0.253), 0.019, 0.019, 0.008, 8, CharModels.GLASS, fwd)
	CharModels.facet_plate(glow, Vector3(0.012, 0.172, -0.25), Vector3(0.014, 0.014, 0.014), Color.WHITE, Basis.IDENTITY, 4, 0.3, 0.4)
	# Lauf mit Kühlrippen, Mündungsbremse und Bohrung
	HothGeometry.add_cyl(st, Vector3(0.0, 0.085, -0.57), 0.013, 0.017, 0.36, 8, steel, fwd)
	for k in 3:
		HothGeometry.add_cyl(st, Vector3(0.0, 0.085, -0.47 - 0.045 * float(k)), 0.024, 0.024, 0.018, 8, gun_hi, fwd)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.085, -0.765), 0.026, 0.018, 0.07, 8, steel_hi, fwd)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.085, -0.805), 0.024, 0.026, 0.016, 8, gun, fwd)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.085, -0.814), 0.013, 0.013, 0.004, 8, CharModels.GLASS, fwd)
	CharModels.facet_plate(st, Vector3(0.0, 0.06, -0.33), Vector3(0.032, 0.026, 0.12), gun, Basis.IDENTITY, 4, 0.32, 0.30)


## Baut den schweren Repetier-Blaster des Klon-Schweren (212th): massives Gehäuse mit
## Tragegriff, Sechslauf-Bündel im Kühlmantel, Munitionskasten, Kraftkabel und Visier.
func _build_heavy_blaster(st: SurfaceTool, glow: SurfaceTool) -> void:
	var gun := CharModels.GUN
	var gun_hi := CharModels.GUN_HI
	var steel := CharModels.STEEL
	var steel_hi := CharModels.STEEL_HI
	var dark := CharModels.BLACK
	var orange := CharModels.ORANGE
	var orange_dk := CharModels.ORANGE_DK
	var fwd := Basis(Vector3.RIGHT, -PI / 2)
	# Facettiertes Hauptgehäuse mit Deckel, Rail und orangefarbenen Truppstreifen
	CharModels.facet_plate(st, Vector3(0.0, 0.078, -0.08), Vector3(0.140, 0.170, 0.36), gun, Basis.IDENTITY, 6, 0.32, 0.34)
	CharModels.facet_plate(st, Vector3(0.0, 0.172, -0.08), Vector3(0.104, 0.032, 0.30), gun_hi, Basis.IDENTITY, 4, 0.32, 0.30)
	CharModels.facet_plate(st, Vector3(0.0, 0.078, -0.08), Vector3(0.147, 0.048, 0.25), orange, Basis.IDENTITY, 6, 0.30, 0.34)
	CharModels.facet_plate(st, Vector3(0.0, 0.078, -0.216), Vector3(0.146, 0.062, 0.034), orange_dk, Basis.IDENTITY, 4, 0.34, 0.32)
	CharModels.facet_plate(st, Vector3(0.070, 0.10, -0.10), Vector3(0.012, 0.08, 0.20), gun_hi, CharModels.side_basis(1.0), 4, 0.34, 0.30)
	CharModels.facet_plate(st, Vector3(-0.070, 0.10, -0.10), Vector3(0.012, 0.08, 0.20), gun_hi, CharModels.side_basis(-1.0), 4, 0.34, 0.30)
	# Tragegriff oben
	for z in [-0.02, -0.20]:
		CharModels.facet_plate(st, Vector3(0.0, 0.225, z), Vector3(0.036, 0.088, 0.036), steel, Basis.IDENTITY, 4, 0.34, 0.32)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.272, -0.11), 0.018, 0.018, 0.22, 8, dark, fwd)
	# Rückstoßdämpfer und Schaft
	HothGeometry.add_cyl(st, Vector3(0.0, 0.078, 0.17), 0.05, 0.058, 0.18, 10, steel, fwd)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.078, 0.205), 0.064, 0.064, 0.03, 10, orange, fwd)
	CharModels.facet_plate(st, Vector3(0.0, 0.072, 0.285), Vector3(0.080, 0.134, 0.058), gun_hi, Basis.IDENTITY, 6, 0.34, 0.34)
	CharModels.facet_plate(st, Vector3(0.0, 0.062, 0.318), Vector3(0.086, 0.144, 0.026), dark, Basis.IDENTITY, 4, 0.34, 0.32)
	# Pistolengriff mit Abzugsbügel
	CharModels.facet_plate(st, Vector3(0.0, -0.008, 0.06), Vector3(0.048, 0.12, 0.058), CharModels.SUIT_HI, Basis(Vector3.RIGHT, 0.30), 8, 0.34, 0.36)
	CharModels.facet_plate(st, Vector3(0.0, -0.008, 0.06), Vector3(0.052, 0.023, 0.064), steel, Basis(Vector3.RIGHT, 0.30), 6, 0.32, 0.30)
	CharModels.facet_plate(st, Vector3(0.0, 0.028, 0.012), Vector3(0.020, 0.018, 0.086), gun_hi, Basis.IDENTITY, 4, 0.32, 0.34)
	CharModels.facet_plate(st, Vector3(0.0, 0.006, 0.002), Vector3(0.014, 0.048, 0.014), steel_hi, Basis(Vector3.RIGHT, -0.25), 4, 0.32, 0.34)
	# Kühlmantel mit Ringen und vorderer Blende
	HothGeometry.add_cyl(st, Vector3(0.0, 0.082, -0.44), 0.068, 0.074, 0.38, 12, gun_hi, fwd)
	for k in 4:
		HothGeometry.add_cyl(st, Vector3(0.0, 0.082, -0.30 - 0.075 * float(k)), 0.082, 0.082, 0.026, 12, gun, fwd)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.082, -0.235), 0.088, 0.088, 0.04, 12, orange_dk, fwd)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.082, -0.635), 0.076, 0.072, 0.035, 12, steel, fwd)
	# Sechslauf-Bündel + Zentrallauf mit Mündungsring
	for k in 6:
		var a := TAU * float(k) / 6.0
		HothGeometry.add_cyl(st, Vector3(cos(a) * 0.04, 0.082 + sin(a) * 0.04, -0.755), 0.015, 0.017, 0.22, 6, steel_hi, fwd)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.082, -0.77), 0.02, 0.024, 0.24, 8, steel, fwd)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.082, -0.895), 0.058, 0.062, 0.035, 12, gun, fwd)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.082, -0.912), 0.026, 0.026, 0.006, 8, dark, fwd)
	HothGeometry.add_box(glow, Vector3(0.0, 0.082, -0.856), Vector3(0.085, 0.085, 0.012), Color.WHITE)
	# Munitionskasten links unter dem Gehäuse mit Zuführung und Gurten (facettiert)
	CharModels.facet_plate(st, Vector3(-0.092, -0.03, -0.06), Vector3(0.110, 0.172, 0.24), gun_hi, Basis.IDENTITY, 6, 0.34, 0.34)
	CharModels.facet_plate(st, Vector3(-0.092, -0.03, -0.06), Vector3(0.116, 0.052, 0.20), orange, Basis.IDENTITY, 4, 0.32, 0.32)
	CharModels.facet_plate(st, Vector3(-0.150, -0.03, -0.06), Vector3(0.012, 0.11, 0.16), dark, CharModels.side_basis(-1.0), 4, 0.32, 0.34)
	CharModels.facet_plate(st, Vector3(-0.092, 0.068, -0.13), Vector3(0.072, 0.048, 0.074), gun, Basis.IDENTITY, 4, 0.34, 0.32)
	for k in 3:
		CharModels.facet_plate(st, Vector3(-0.154, -0.06 + 0.03 * float(k), -0.10 + 0.025 * float(k)), Vector3(0.022, 0.022, 0.052), CharModels.BRASS, CharModels.side_basis(-1.0), 4, 0.34, 0.34)
	# Kraftkabel vom Heck zur Rucksackseite (hängt in zwei Bögen)
	HothGeometry.add_cyl(st, Vector3(0.045, 0.03, 0.26), 0.02, 0.02, 0.14, 6, CharModels.SUIT_HI, Basis(Vector3.RIGHT, 0.9))
	HothGeometry.add_cyl(st, Vector3(0.085, -0.035, 0.335), 0.018, 0.02, 0.14, 6, CharModels.SUIT_HI, Basis(Vector3.RIGHT, 1.9) * Basis(Vector3.BACK, 0.4))
	HothGeometry.add_cyl(st, Vector3(0.12, -0.075, 0.41), 0.016, 0.018, 0.15, 6, CharModels.SUIT_HI, Basis(Vector3.RIGHT, 2.5) * Basis(Vector3.BACK, 0.3))
	# Zieloptik auf dem Deckel (facettiert)
	CharModels.facet_plate(st, Vector3(0.0, 0.215, -0.14), Vector3(0.054, 0.054, 0.15), gun, Basis.IDENTITY, 4, 0.34, 0.32)
	CharModels.facet_plate(st, Vector3(0.0, 0.215, -0.07), Vector3(0.042, 0.042, 0.06), steel, Basis.IDENTITY, 4, 0.34, 0.32)
	CharModels.facet_plate(glow, Vector3(0.0, 0.215, -0.218), Vector3(0.026, 0.026, 0.012), Color.WHITE, Basis.IDENTITY, 4, 0.3, 0.4)
	# Vordergriff und Zweibein (angeklappt)
	CharModels.facet_plate(st, Vector3(0.0, -0.035, -0.36), Vector3(0.050, 0.10, 0.062), CharModels.SUIT_HI, Basis(Vector3.RIGHT, -0.2), 8, 0.34, 0.36)
	HothGeometry.add_cyl(st, Vector3(0.055, 0.03, -0.72), 0.012, 0.012, 0.26, 6, steel, Basis(Vector3.RIGHT, -PI / 2) * Basis(Vector3.BACK, 0.12))
	HothGeometry.add_cyl(st, Vector3(-0.055, 0.03, -0.72), 0.012, 0.012, 0.26, 6, steel, Basis(Vector3.RIGHT, -PI / 2) * Basis(Vector3.BACK, -0.12))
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
## Setzt die sichtbare Skill-Energie (0..1) und die Farbe des aktiven Zweigs.
## Wird nach jedem build() erneut aufgerufen, weil build() die Materialien neu anlegt.
func set_skill_energy(strength: float, color: Color = Color.WHITE) -> void:
	_skill_energy = clampf(strength, 0.0, 1.0)
	if color != Color.WHITE:
		_skill_color = color
	if _skill_energy <= 0.0:
		_skill_color = Color.WHITE


func get_skill_energy() -> float:
	return _skill_energy


func set_attack_period(period: float) -> void:
	_attack_period = maxf(period, 0.08)
	if _ahsoka_rig != null:
		_ahsoka_rig.set_attack_period(_attack_period)
	if tower_type == "anakin":
		# Anakins Angriffsabläufe füllen den Großteil der Angriffszeit.
		_slash_duration = clampf(_attack_period * 0.94, 0.34, 0.70)
		_throw_duration = clampf(_attack_period, 0.42, 0.78)


## Ziel erfasst/verloren: Jedi wechseln zwischen Kampfhaltung und ruhiger Haltung,
## Klone gehen aus der Bereitschaft in die ruhige Zielhaltung.
func set_engaged(engaged: bool) -> void:
	_engaged = engaged
	if _ahsoka_rig != null:
		_ahsoka_rig.set_engaged(engaged)


func _build_anakin() -> void:
	var body := HothGeometry.begin()
	var detail := HothGeometry.begin()
	var skin := HothGeometry.begin()
	var glow := HothGeometry.begin()
	_anakin_rig = CharacterRig.new()
	_anakin_rig.name = "Rig"
	_head.add_child(_anakin_rig)
	# Zusatz-Knochen für den Umhang (wehen bei Bewegung und Angriffen mit)
	_anakin_rig.setup(ANAKIN_CAPE_BONES)
	CharModels.build_anakin(_anakin_rig, body, detail, skin, glow, level)
	_anakin_rig.attach_mesh("HeadSolid", HothGeometry.commit(body, _cloth_mat), _head)
	_anakin_rig.attach_mesh("DetailSolid", HothGeometry.commit(detail, _metal_mat), _head)
	_anakin_rig.attach_mesh("SkinSolid", HothGeometry.commit(skin, _skin_mat), _head)
	var anakin_glow := _anakin_rig.attach_mesh("HeadGlow", HothGeometry.commit(glow, _glow_mat), _head)
	anakin_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	CharacterAnim.anakin_pose(_anakin_rig, 0.0, false, 0.0, 0, "", 0.0, 0.0)
	_anakin_rig.apply()
	_spawn_anakin_sabre(1.02 + 0.06 * float(level - 1))


## Baut Anakins Lichtschwert (Griff + Klinge + Schein + Mündungspunkt) und hängt es an
## den rechten Handknochen des Rigs (Holder bleibt Kind von Head: Head/Barrel0/...).
func _spawn_anakin_sabre(blade_len: float) -> void:
	var holder := Node3D.new()
	holder.name = "Barrel%d" % _barrels.size()
	_head.add_child(holder)
	var rest_xf: Transform3D = _anakin_rig.bone_transform("hand_r") * CharacterAnim.SABRE_GRIP
	holder.transform = rest_xf
	var st := HothGeometry.begin()
	var glow := HothGeometry.begin()
	CharModels.build_sabre_hilt(st, glow, blade_len)
	_add_mesh(holder, "Hilt", st, _metal_mat)
	_add_mesh(holder, "HiltGlow", glow, _glow_mat, false)
	# Klinge: heller Kern
	var core := MeshInstance3D.new()
	core.name = "Blade"
	core.mesh = HothGeometry.build_cyl_mesh(0.018, 0.025, blade_len, 8)
	core.material_override = _blade_core_mat
	core.position = Vector3(0.0, 0.205 + blade_len * 0.5, 0.0)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(core)
	# Farbiger Schein um die Klinge
	var halo := MeshInstance3D.new()
	halo.name = "BladeHalo"
	halo.mesh = HothGeometry.build_cyl_mesh(0.066, 0.082, blade_len + 0.04, 8)
	halo.material_override = _blade_halo_mat
	halo.position = core.position
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(halo)
	var marker := Marker3D.new()
	marker.name = "Muzzle"
	marker.position = Vector3(0.0, 0.21 + blade_len, 0.0)
	holder.add_child(marker)
	_barrels.append(holder)
	_muzzles.append(marker)
	_barrel_rest.append(rest_xf.origin)
	_barrel_rest_rot.append(rest_xf.basis.get_euler())
	_recoil.append(0.0)
	_hide_timers.append(0.0)


## Aktualisiert Anakins Pose (Haltung, Angriffe, Wurf, Rückkopplung) und führt das
## Lichtschwert am rechten Handknochen mit.
func _update_anakin_pose(delta: float) -> void:
	if _anakin_rig == null:
		return
	var target := 1.0 if _engaged else 0.0
	if delta > 0.0:
		_aim_blend = lerpf(_aim_blend, target, 1.0 - exp(-7.5 * delta))
	else:
		_aim_blend = target
	var attack := ""
	var p := 0.0
	if _push_timer > 0.0:
		attack = "push"
		p = clampf(1.0 - _push_timer / maxf(_push_duration, 0.001), 0.0, 1.0)
	elif _throw_timer > 0.0 and _throw_saber == 0 and _barrels.size() > 0:
		attack = "throw"
		p = clampf(1.0 - _throw_timer / maxf(_throw_duration, 0.001), 0.0, 1.0)
	elif _slash_timer > 0.0:
		attack = "slash"
		p = clampf(1.0 - _slash_timer / maxf(_slash_duration, 0.001), 0.0, 1.0)
	CharacterAnim.anakin_pose(_anakin_rig, _time, _engaged, _aim_blend, _combo, attack, p, _kick)
	_anakin_rig.apply()
	# Klinge folgt der rechten Hand (auch beim Wurf: unsichtbar, bis sie zurückkehrt)
	for i in _barrels.size():
		if i < _hide_timers.size() and _hide_timers[i] > 0.0:
			continue
		var hand: Transform3D = _anakin_rig.bone_transform("hand_r")
		_barrels[i].transform = hand * CharacterAnim.SABRE_GRIP

# --- Mündungsfeuer ---------------------------------------------------------------

func _create_flashes() -> void:
	if _is_jedi():
		return
	# Sternförmiges Mündungsfeuer: heller Kern, langer Blitz entlang der Schussachse (-Z)
	# und vier kurze Querstrahlen (vorher eine schlichte Kugel).
	var st := HothGeometry.begin()
	HothGeometry.add_icosphere(st, Vector3.ZERO, 0.20, Color.WHITE, 1)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.0, -0.44), 0.0, 0.17, 1.02, 6, Color.WHITE, Basis(Vector3.RIGHT, -PI / 2), false, true)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.0, -0.06), 0.0, 0.07, 0.52, 5, Color.WHITE, Basis(Vector3.BACK, PI / 2), false, true)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.0, -0.06), 0.0, 0.07, 0.52, 5, Color.WHITE, Basis(Vector3.BACK, -PI / 2), false, true)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.0, -0.06), 0.0, 0.07, 0.50, 5, Color.WHITE, Basis.IDENTITY, false, true)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.0, -0.06), 0.0, 0.07, 0.50, 5, Color.WHITE, Basis(Vector3.RIGHT, PI), false, true)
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
		var throwing := is_throw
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
		# Anakin: eigene Hiebfolge (3 Varianten im Wechsel) oder Wurf
		if not throwing:
			_combo += 1
		_update_anakin_pose(0.0)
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


## Startet die Darstellung der aktiven Spezialfähigkeit (Körperanimation).
## Die flächigen Effekte (Ring, Welle, Funken) setzt das Spiel über CombatFX.
func play_ability(type: String) -> void:
	match type:
		"ahsoka":
			_kick = 1.0
			_slash_timer = _slash_duration
			if _ahsoka_rig != null:
				_ahsoka_rig.trigger_whirl()
		"anakin":
			_kick = 1.2
			_push_timer = _push_duration
			_update_anakin_pose(0.0)
		"clone_heavy":
			_kick = 1.3
			_ability_glow = 1.0
		_:
			_kick = 0.7


## True, solange die Fähigkeitsanimation einer Einheit läuft (für Tests).
func is_ability_animating() -> bool:
	if _push_timer > 0.0 or _ability_glow > 0.0:
		return true
	if _ahsoka_rig != null and _ahsoka_rig.is_whirling():
		return true
	return false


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
	# Fähigkeits-Glühen läuft für alle Turmtypen ab (auch Klone, nicht nur Jedi).
	_ability_glow = maxf(0.0, _ability_glow - delta * 1.6)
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
		_push_timer = maxf(0.0, _push_timer - delta)
		if _ahsoka_rig != null:
			# Ahsoka: komplettes Rig (Körper, beide Arme, Beine, Lichtspuren).
			_ahsoka_rig.update(delta)
		else:
			# Anakin: vollständiges Rig – Haltung, Hiebe, Wurf, Umhang
			_update_anakin_pose(delta)
	else:
		# Klone: Blaster-Rückstoß, Zielhaltung und ruhige Bereitschaft am Rig
		var max_recoil := 0.0
		var kick_back := 0.095 if _clone_heavy else 0.075
		var kick_rot := 0.20 if _clone_heavy else 0.16
		for i in _barrels.size():
			_recoil[i] = move_toward(_recoil[i], 0.0, delta * 5.5)
			var r: float = _recoil[i]
			max_recoil = maxf(max_recoil, r)
			_barrels[i].position = _barrel_rest[i] + Vector3(0.0, 0.0, kick_back * r)
			_barrels[i].rotation.x = _barrel_rest_rot[i].x + kick_rot * r
		for i in _clone_rigs.size():
			CharacterAnim.clone_pose(_clone_rigs[i], _clone_heavy, _time + float(i) * 0.37, _engaged, _aim_blend, max_recoil, i)
			_clone_rigs[i].apply()
		if delta > 0.0:
			_aim_blend = lerpf(_aim_blend, 1.0 if _engaged else 0.0, 1.0 - exp(-6.0 * delta))
	if _head != null:
		_head.position.y = _head_rest_y + _kick * 0.012
	if _glow_mat != null:
		var pulse := 0.5 + 0.5 * sin(_time * 3.2 + _phase)
		_glow_mat.emission_energy_multiplier = _glow_base_energy + _skill_energy * 0.5 + pulse * 0.4 + _kick * 1.4 + _upgrade_timer * 2.4 + _ability_glow * 3.2
	if _blade_core_mat != null:
		var bpulse := 0.5 + 0.5 * sin(_time * 3.2 + _phase)
		var core_base := (2.6 if _ahsoka_rig != null else 2.2) + _skill_energy * 0.9
		_blade_core_mat.emission_energy_multiplier = core_base + bpulse * 0.6 + _kick * 1.5 + _upgrade_timer * 2.2
		var halo_col := _sabre_color().lerp(_skill_color, 0.30 * _skill_energy) if _skill_energy > 0.0 else _sabre_color()
		_blade_halo_mat.albedo_color = Color(halo_col.r, halo_col.g, halo_col.b, 0.50 + 0.10 * bpulse + _skill_energy * 0.10 + _upgrade_timer * 0.22)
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
