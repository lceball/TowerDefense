class_name CharacterRig
extends Node3D
## Skelettbasiertes Rig für die prozeduralen Low-Poly-Charaktere (Klonkrieger, Anakin,
## Sturmtruppler). Ein echtes Skeleton3D mit starrer Segment-Skinning-Technik: jedes
## Körperteil wird in Modell-Ruhepose gebaut und mit Gewicht 1 an genau einen Knochen
## gehängt. Dadurch bleibt jede Figur nur aus 3–4 MeshInstance3D (ein Draw Call je
## Material) bestehen, obwohl sie voll gegliedert ist (Hüfte, Knie, Schulter, Ellbogen,
## Hand, Wirbelsäule, Hals, Kopf und Charakter-Extras wie Umhang- oder Tentakel-Knochen).
##
## Posen werden prozedural als lokale Euler-Winkel je Knochen gesetzt (rots) und mit
## apply() ins Skelett geschrieben. Ruhelage aller Knochen ist die Identitätsdrehung;
## dadurch entsprechen die Winkel direkt den Achsen des Modells (Figur schaut nach -Z,
## oben = +Y, links/rechts = ±X): positive X-Drehung schwenkt ein hängendes Glied nach
## vorn, negative beugt das Knie, positive Z hebt den rechten Arm nach außen.

## Standard-Humanoid: [Name, Elternknochen, lokale Ruheposition]. Gesamthöhe ~1,86 m.
const BONE_DEFS: Array = [
	["root", "", Vector3(0.0, 0.0, 0.0)],
	["pelvis", "root", Vector3(0.0, 0.98, 0.0)],
	["spine", "pelvis", Vector3(0.0, 0.14, 0.0)],
	["chest", "spine", Vector3(0.0, 0.16, 0.0)],
	["neck", "chest", Vector3(0.0, 0.26, 0.0)],
	["head", "neck", Vector3(0.0, 0.09, 0.0)],
	["clav_l", "chest", Vector3(-0.07, 0.20, 0.0)],
	["uarm_l", "clav_l", Vector3(-0.15, -0.03, 0.0)],
	["farm_l", "uarm_l", Vector3(0.0, -0.29, 0.0)],
	["hand_l", "farm_l", Vector3(0.0, -0.27, 0.0)],
	["clav_r", "chest", Vector3(0.07, 0.20, 0.0)],
	["uarm_r", "clav_r", Vector3(0.15, -0.03, 0.0)],
	["farm_r", "uarm_r", Vector3(0.0, -0.29, 0.0)],
	["hand_r", "farm_r", Vector3(0.0, -0.27, 0.0)],
	["thigh_l", "pelvis", Vector3(-0.10, -0.05, 0.0)],
	["shin_l", "thigh_l", Vector3(0.0, -0.45, 0.0)],
	["foot_l", "shin_l", Vector3(0.0, -0.40, 0.0)],
	["thigh_r", "pelvis", Vector3(0.10, -0.05, 0.0)],
	["shin_r", "thigh_r", Vector3(0.0, -0.45, 0.0)],
	["foot_r", "shin_r", Vector3(0.0, -0.40, 0.0)],
]

var skeleton: Skeleton3D = null
var skin: Skin = null
var bone_ids: Dictionary = {}
var bone_names: Array[String] = []
var rots: Array[Vector3] = []
var offsets: Array[Vector3] = []
var rest: Array[Vector3] = []
var count: int = 0

var _pos_dirty: PackedByteArray = PackedByteArray()
## Zuletzt ins Skelett geschriebene Winkel je Knochen: unveränderte Knochen werden in
## apply() übersprungen (die meisten Knochen einer Pose bleiben pro Tick konstant).
var _last_rots: Array[Vector3] = []
## Cache für Animations-Indizes (z. B. Klon-Pose), wird pro Rig einmal gefüllt.
var pose_cache: Dictionary = {}
const _ROT_UNSET := Vector3(INF, INF, INF)


## Baut das Skelett. extra_bones: zusätzliche Knochen [[Name, Elternname, lokale Ruheposition], ...].
func setup(extra_bones: Array = []) -> void:
	for child in get_children():
		remove_child(child)
		child.free()
	bone_ids.clear()
	bone_names.clear()
	rots.clear()
	offsets.clear()
	rest.clear()
	var defs: Array = BONE_DEFS.duplicate()
	for e in extra_bones:
		defs.append(e)
	skeleton = Skeleton3D.new()
	skeleton.name = "Skeleton"
	add_child(skeleton)
	for i in defs.size():
		var d: Array = defs[i]
		var bone_name := str(d[0])
		var parent_name := str(d[1])
		var local_pos: Vector3 = d[2]
		skeleton.add_bone(bone_name)
		bone_ids[bone_name] = i
		bone_names.append(bone_name)
		if not parent_name.is_empty():
			skeleton.set_bone_parent(i, int(bone_ids[parent_name]))
		rest.append(local_pos)
		skeleton.set_bone_rest(i, Transform3D(Basis.IDENTITY, local_pos))
		rots.append(Vector3.ZERO)
		offsets.append(Vector3.ZERO)
	count = defs.size()
	skeleton.reset_bone_poses()
	# Skin mit Bind-Posen: inverse globale Ruhelage je Knochen (starres Segment-Skinning).
	skin = Skin.new()
	for i in count:
		var global_rest := Transform3D(Basis.IDENTITY, _global_rest(i))
		skin.add_bind(i, global_rest.affine_inverse())
	_pos_dirty.resize(count)
	_pos_dirty.fill(0)
	_last_rots.clear()
	for i in count:
		_last_rots.append(_ROT_UNSET)
	pose_cache.clear()


func _global_rest(index: int) -> Vector3:
	var p := rest[index]
	var parent := skeleton.get_bone_parent(index)
	while parent >= 0:
		p += rest[parent]
		parent = skeleton.get_bone_parent(parent)
	return p


## Hängt ein fertig gebackenes Mesh (gemeinsam nutzbar) als geskinnte Instanz an
## parent (Standard: das Rig selbst) und verweist auf dessen Skeleton3D.
func attach_mesh(node_name: String, mesh: Mesh, parent: Node = null) -> MeshInstance3D:
	var host: Node = parent if parent != null else self
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.skin = skin
	host.add_child(mi)
	mi.skeleton = mi.get_path_to(skeleton)
	return mi


## Hängt ein geskinntes Mesh an das Rig (Material liegt auf der Oberfläche).
func commit_skinned(node_name: String, st: SurfaceTool, material: Material, cast_shadow: bool = true) -> MeshInstance3D:
	var mesh := HothGeometry.commit(st, material)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.skin = skin
	mi.skeleton = NodePath("../Skeleton")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func reset_pose() -> void:
	for i in count:
		rots[i] = Vector3.ZERO
		offsets[i] = Vector3.ZERO
	apply()


## Schreibt die aktuellen Winkel/Versätze ins Skelett (ein Durchlauf über alle Knochen).
func apply() -> void:
	if skeleton == null:
		return
	for i in count:
		var r: Vector3 = rots[i]
		if r != _last_rots[i]:
			_last_rots[i] = r
			skeleton.set_bone_pose_rotation(i, Quaternion.from_euler(r))
		var o: Vector3 = offsets[i]
		if o != Vector3.ZERO:
			skeleton.set_bone_pose_position(i, rest[i] + o)
			_pos_dirty[i] = 1
		elif _pos_dirty[i] == 1:
			skeleton.set_bone_pose_position(i, rest[i])
			_pos_dirty[i] = 0


# --- Bequeme Setter / Abfragen ------------------------------------------------------

func set_bone(bone_name: String, euler: Vector3) -> void:
	rots[int(bone_ids[bone_name])] = euler


func add_bone_rot(bone_name: String, euler: Vector3) -> void:
	rots[int(bone_ids[bone_name])] += euler


func get_bone_rot(bone_name: String) -> Vector3:
	return rots[int(bone_ids[bone_name])]


func offset_bone(bone_name: String, delta: Vector3) -> void:
	offsets[int(bone_ids[bone_name])] = delta


## Aktuelle Pose eines Knochens im Raum des Rigs (nach apply()).
func bone_transform(bone_name: String) -> Transform3D:
	return skeleton.get_bone_global_pose(int(bone_ids[bone_name]))


func bone_position(bone_name: String) -> Vector3:
	return skeleton.get_bone_global_pose(int(bone_ids[bone_name])).origin
