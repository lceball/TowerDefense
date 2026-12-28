class_name AhsokaRig
extends RefCounted
## Prozedurales Animations-Rig für Ahsoka Tano (zwei unterschiedlich lange Lichtschwerter).
##
## Aufbau (alle Teile sind feste Kinder von TowerVisual."Head"):
## - Becken, Brustkorb, Kopf, Ober-/Unterschenkel, Füße, Ober-/Unterarme als eigene
##   Meshes (Materialien und Knotennamen wie bisher: HeadSolid, DetailSolid, SkinSolid,
##   HeadGlow, Barrel0/Barrel1 mit Blade/BladeHalo/Muzzle).
## - Beide Arme und beide Beine werden per 2-Knochen-IK aus der Pose gelöst; die
##   Lichtschwerter hängen am Handziel (Griffpunkt) und werden pro Arm getrennt gedreht.
## - Posen sind Keyframes (Becken, Brust, Kopf, Hände, Klingenrichtung als Azimut/Elevation,
##   Fußziele). Klingenwinkel dürfen mehrfach um 2π laufen (Obi-Ani-Drehungen, Figure-8,
##   Drehungen hinter dem Rücken, Doppel-Spezialangriff, Wurf).
## - Übergänge: kurzer Crossfade von der aktuellen Pose in jede neue Bewegung; nach dem
##   Angriff weicher Übergang in die Kampfhaltung (bzw. ruhige Haltung ohne Ziel).
## - Effekte: dynamische Lichtspur entlang der tatsächlichen Klingenbewegung (Ringpuffer,
##   nur bei schneller Bewegung sichtbar) und dezente Funken am Einschlag bei Treffern.

const Geo := preload("res://scripts/world/hoth_geometry.gd")
const Facets := preload("res://scripts/entities/char_models.gd")

# --- Farben (wie im bisherigen Ahsoka-Modell) -----------------------------------
const OUTFIT := Color(0.14, 0.17, 0.24)
const WRAP := Color(0.52, 0.55, 0.60)
const TABARD := Color(0.30, 0.37, 0.50)
const SKIN_COL := Color(0.93, 0.52, 0.26)
const WHITE := Color(0.92, 0.94, 0.97)
const STRIPE := Color(0.16, 0.44, 0.90)
const BOOTS := Color(0.17, 0.19, 0.24)
const GLOVE := Color(0.22, 0.24, 0.29)

# --- Körpermaße (Kopf-Raum, Ursprung am Boden der Figur) ------------------------
const PELVIS_Y := 0.84
const TORSO_OFFSET := Vector3(0.0, 0.06, 0.0)
const NECK_OFFSET := Vector3(0.0, 0.38, 0.0)
const SHOULDER_REST := Vector3(0.185, 0.30, 0.0)
const HIP_REST := Vector3(0.085, -0.02, 0.0)
const ARM_L1 := 0.26
const ARM_L2 := 0.25
const LEG_L1 := 0.32
const LEG_L2 := 0.40
const BLADE_BASE_Y := 0.19
const BLADE_TIP_Y := 0.20

# --- Lichtspuren -----------------------------------------------------------------
const TRAIL_LIFE := 0.115
const TRAIL_MAX_SAMPLES := 8

# --- Kampfhaltung (Standardpose) --------------------------------------------------
const STANCE := {
	"pel": Vector3(0.0, -0.045, 0.0),
	"pel_rot": Vector3(0.02, -0.22, 0.0),
	"torso": Vector3(0.05, -0.16, 0.0),
	"head": Vector3(0.0, 0.30, 0.0),
	"footR": Vector3(0.23, 0.10, 0.18),
	"footL": Vector3(-0.21, 0.10, -0.22),
	"footpR": 0.0,
	"footpL": 0.0,
	"handR": Vector3(0.37, 0.02, 0.06),
	"handL": Vector3(-0.26, 0.12, -0.27),
	"bladeR": Vector2(2.75, -0.85),
	"bladeL": Vector2(-0.32, 0.82),
	"rollR": 0.0,
	"rollL": 0.0,
	"poleR": Vector3(0.85, -0.45, 0.25),
	"poleL": Vector3(-0.85, -0.50, 0.25),
}

const CHANNELS: Array[String] = [
	"pel", "pel_rot", "torso", "head",
	"footR", "footL", "footpR", "footpL",
	"handR", "handL", "bladeR", "bladeL", "rollR", "rollL", "poleR", "poleL",
]

const COMBO_ORDER: Array[String] = [
	"cross_slash", "shoto_riposte", "obi_spin_high", "figure8_dual",
	"cross_slash", "behind_back", "shoto_riposte", "twin_special",
]

var _level: int = 1
var _sabre_color: Color = Color(0.72, 1.0, 0.40)
var _head: Node3D = null
var _trail_parent: Node3D = null
var _clip: Dictionary = {}
var _clips: Dictionary = {}

# Laufzeit
var _sabres: int = 0
var _nodes: Dictionary = {}
var _barrels: Array[Node3D] = []
var _muzzles: Array[Marker3D] = []
var _blade_lengths: Array[float] = []
var _trail_nodes: Array[MeshInstance3D] = []
var _trail_meshes: Array[ArrayMesh] = []
var _samples: Array = [[], []]
var _last_tip: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _has_last: Array[bool] = [false, false]
var _sparks: Array[CPUParticles3D] = []

var _pose: Dictionary = {}
var _from_pose: Dictionary = {}
var _clip_t: float = 0.0
var _blend_t: float = 0.0
var _blend_dur: float = 0.0
var _looping: bool = true
var _speed: float = 1.0
var _attack_period: float = 0.588
var _engaged: bool = false
var _combo_index: int = 0
var _trigger_tip: Vector3 = Vector3.ZERO
var _whirl_time: float = 0.0
const WHIRL_DURATION := 0.62


# =================================================================================
# Aufbau
# =================================================================================

func build(head: Node3D, level: int, cloth_mat: Material, metal_mat: Material, skin_mat: Material, glow_mat: Material, blade_core_mat: Material, blade_halo_mat: Material, sabre_color: Color, trail_parent: Node3D) -> void:
	_head = head
	_level = clampi(level, 1, 3)
	_sabre_color = sabre_color
	_trail_parent = trail_parent
	_nodes.clear()
	_barrels.clear()
	_muzzles.clear()
	_blade_lengths.clear()
	_trail_nodes.clear()
	_trail_meshes.clear()
	_sparks.clear()
	_samples = [[], []]
	_last_tip = [Vector3.ZERO, Vector3.ZERO]
	_has_last = [false, false]
	_combo_index = 0
	_whirl_time = 0.0
	_build_parts(cloth_mat, metal_mat, skin_mat, glow_mat)
	_build_sabres(metal_mat, cloth_mat, blade_core_mat, blade_halo_mat)
	_build_trails()
	_build_sparks()
	_build_clips()
	_pose = STANCE.duplicate()
	_from_pose = STANCE.duplicate()
	_clip = _clips["idle_calm"]
	_clip_t = 0.0
	_blend_t = 0.0
	_blend_dur = 0.0
	_looping = true
	_speed = 1.0
	update(0.0)


func get_barrel_count() -> int:
	return _barrels.size()


func get_barrel(index: int) -> Node3D:
	return _barrels[index] if index >= 0 and index < _barrels.size() else null


func get_muzzle(index: int) -> Marker3D:
	return _muzzles[index] if index >= 0 and index < _muzzles.size() else null


func set_attack_period(period: float) -> void:
	_attack_period = maxf(period, 0.10)


func set_engaged(engaged: bool) -> void:
	if engaged == _engaged:
		return
	_engaged = engaged
	if _clip.get("idle", false):
		_switch_idle(0.28)


## Startet eine Angriffsanimation (oder den Wurf). Gibt nichts zurück; die aktuelle
## Pose wird sofort auf den Kontakt-Key gesetzt, damit Treffer/Funken an der Klinge liegen.
func trigger(is_throw: bool, sabre_index: int) -> void:
	_whirl_time = 0.0
	if not is_throw:
		var move_name: String = COMBO_ORDER[_combo_index % COMBO_ORDER.size()]
		_combo_index += 1
		_begin_clip(_clips[move_name], 0.055)
		var contact := _eval(_clip, 0.0)
		_trigger_tip = _pose_tip_local(contact, sabre_index)
		_emit_sparks(sabre_index, _trigger_tip)
		return
	_begin_clip(_clips["throw_r" if sabre_index == 0 else "throw_l"], 0.06)
	_trigger_tip = _pose_tip_local(_eval(_clip, 0.0), sabre_index)


## Startet den Doppelklingenwirbel (Spezialfähigkeit): eigene Choreografie beider Klingen
## auf einem flachen Ring um den Körper. Die bestehenden Angriffs-Clips (auch der rechte
## Spin "obi_spin_high") bleiben unverändert.
func trigger_whirl() -> void:
	if _clips.is_empty() or not _clips.has("whirl_dual"):
		return
	_begin_clip(_clips["whirl_dual"], 0.06)
	_whirl_time = WHIRL_DURATION
	var contact := _eval(_clip, 0.0)
	_trigger_tip = _pose_tip_local(contact, 0)
	_emit_sparks(0, _trigger_tip)
	_emit_sparks(1, _pose_tip_local(contact, 1))


## Erzeugt aus dieser Vorlage ein eigenständiges Rig für ein dupliziertes Turmmodell:
## Knoten werden im neuen Baum wiedergefunden, Klingenspuren bekommen eigene Meshes.
## Die Klingen-Materialien setzt TowerVisual.clone_from() auf die eigenen der Kopie um.
func duplicate_rebound(new_head: Node3D, new_trail_parent: Node3D) -> AhsokaRig:
	var copy: AhsokaRig = get_script().new()
	copy._head = new_head
	copy._trail_parent = new_trail_parent
	copy._level = _level
	copy._sabre_color = _sabre_color
	copy._attack_period = _attack_period
	copy._engaged = false
	copy._clips = _clips
	copy._sabres = _sabres
	copy._blade_lengths = _blade_lengths.duplicate()
	copy._nodes.clear()
	for node_name in _nodes:
		copy._nodes[node_name] = new_head.get_node_or_null(NodePath(str(node_name)))
	copy._barrels.clear()
	copy._muzzles.clear()
	for holder in _barrels:
		var h := new_head.get_node_or_null(NodePath(holder.name)) as Node3D
		copy._barrels.append(h)
		copy._muzzles.append(h.get_node_or_null("Muzzle") as Marker3D if h != null else null)
	copy._trail_nodes.clear()
	copy._trail_meshes.clear()
	for i in _trail_nodes.size():
		var tn := new_trail_parent.get_node_or_null(NodePath(_trail_nodes[i].name)) as MeshInstance3D
		copy._trail_nodes.append(tn)
		var tm := ArrayMesh.new()
		copy._trail_meshes.append(tm)
		if tn != null:
			tn.mesh = tm
			tn.visible = false
	copy._sparks.clear()
	for i in _sparks.size():
		copy._sparks.append(new_head.get_node_or_null(NodePath(_sparks[i].name)) as CPUParticles3D)
	copy._samples = [[], []]
	copy._last_tip = [Vector3.ZERO, Vector3.ZERO]
	copy._has_last = [false, false]
	copy._pose = STANCE.duplicate()
	copy._from_pose = STANCE.duplicate()
	copy._clip = copy._clips["idle_calm"] if copy._clips.has("idle_calm") else {}
	copy._clip_t = 0.0
	copy._blend_t = 0.0
	copy._blend_dur = 0.0
	copy._looping = true
	copy._speed = 1.0
	copy._combo_index = 0
	copy._trigger_tip = Vector3.ZERO
	copy._whirl_time = 0.0
	return copy


## Bricht laufende Angriffe und den Wirbel ab und blendet sofort in die ruhige Haltung.
## Wird bei der Wiederverwendung eines gepoolten Turmmodells aufgerufen, damit ein
## verkaufter Turm keine Pose an den nächsten Besitzer vererbt.
func cancel_actions() -> void:
	if _clips.is_empty() or _head == null:
		return
	_whirl_time = 0.0
	_combo_index = 0
	_engaged = false
	_pose = STANCE.duplicate()
	_from_pose = STANCE.duplicate()
	_clip = _clips["idle_calm"]
	_clip_t = 0.0
	_blend_t = 0.0
	_blend_dur = 0.0
	_looping = true
	_speed = 1.0
	update(0.0)


## True, solange der Doppelklingenwirbel läuft (für Tests und FX).
func is_whirling() -> bool:
	return _whirl_time > 0.0


## Klingenrichtung des aktuellen Wirbels (Name des aktiven Clips, für Tests).
func get_active_clip_name() -> String:
	if _clips.is_empty():
		return ""
	if _clip == _clips.get("whirl_dual", {}):
		return "whirl_dual"
	for key in _clips:
		if _clips[key] == _clip:
			return str(key)
	return ""


## Weltposition der Klingenspitze beim Kontakt-Key des zuletzt ausgelösten Angriffs
## (Startpunkt für den geworfenen Saber, Trefferpunkt für Funken).
func get_trigger_tip_global(_sabre_index: int) -> Vector3:
	if _head == null:
		return Vector3.ZERO
	if _head.is_inside_tree():
		return _head.global_transform * _trigger_tip
	return _head.transform * _trigger_tip


## Rückkehr eines geworfenen Lichtschwerts: nichts zu tun, die Klinge erscheint wieder
## am Halter und wird von der laufenden Haltung mitgeführt.
func on_sabre_returned(_sabre_index: int) -> void:
	pass


func _begin_clip(clip: Dictionary, blend: float) -> void:
	_from_pose = _pose.duplicate()
	_clip = clip
	_clip_t = 0.0
	_blend_t = 0.0
	_blend_dur = blend
	_looping = bool(clip.get("loop", false))
	if bool(clip.get("timed", true)):
		_speed = clampf(_attack_period / maxf(float(clip["duration"]), 0.05), 0.42, 1.0)
	else:
		_speed = 1.0
	_align_from_to(_eval(_clip, 0.0))


func _switch_idle(blend: float) -> void:
	var idle: Dictionary = _clips["idle_combat"] if _engaged else _clips["idle_calm"]
	_from_pose = _pose.duplicate()
	_clip = idle
	_clip_t = 0.0
	_blend_t = 0.0
	_blend_dur = blend
	_looping = true
	_speed = 1.0
	_align_from_to(_eval(_clip, 0.0))


## Klingenwinkel sind modulo 2π gleich; beim Übergang Vielfache von 2π so wählen,
## dass vom aktuellen Winkel zum neuen Startwinkel der kürzeste Weg entsteht (kein
## Zurückspulen über mehrere Umdrehungen).
func _align_from_to(target: Dictionary) -> void:
	for key in ["bladeR", "bladeL"]:
		var cur: Vector2 = _from_pose.get(key, STANCE[key])
		var to: Vector2 = target.get(key, STANCE[key])
		cur.x += TAU * roundf((to.x - cur.x) / TAU)
		cur.y += TAU * roundf((to.y - cur.y) / TAU)
		_from_pose[key] = cur


## Für Schleifen (Haltung): Ziel-Klingenwinkel so aufschlagen, dass sie nahtlos an der
## aktuellen Umdrehung weiterlaufen (kein Rücksprung am Schleifenende).
func _align_pose_to(target: Dictionary, ref: Dictionary) -> void:
	for key in ["bladeR", "bladeL"]:
		var t: Vector2 = target.get(key, STANCE[key])
		var cur: Vector2 = ref.get(key, STANCE[key])
		t.x += TAU * roundf((cur.x - t.x) / TAU)
		t.y += TAU * roundf((cur.y - t.y) / TAU)
		target[key] = t


# =================================================================================
# Fortschritt und Posen
# =================================================================================

func update(delta: float) -> void:
	if _head == null:
		return
	if delta > 0.0:
		_clip_t += delta * _speed
		var dur: float = maxf(float(_clip["duration"]), 0.001)
		if _clip_t >= dur:
			if _looping:
				_clip_t = fposmod(_clip_t, dur)
			else:
				_switch_idle(0.16)
		var target := _eval(_clip, _clip_t)
		if _looping:
			_align_pose_to(target, _pose)
		if _blend_t < _blend_dur:
			_blend_t = minf(_blend_t + delta, _blend_dur)
			var w: float = _blend_t / maxf(_blend_dur, 0.0001)
			w = w * w * (3.0 - 2.0 * w)
			_pose = _lerp_pose(_from_pose, target, w)
		else:
			_pose = target
	_apply_pose(_pose)
	_update_trails(delta)
	if delta > 0.0:
		_whirl_time = maxf(0.0, _whirl_time - delta)


func _mix(base: Dictionary, over: Dictionary) -> Dictionary:
	var out := base.duplicate()
	for k in over:
		out[k] = over[k]
	return out


func _stance() -> Dictionary:
	return STANCE.duplicate()


func _key(t: float, pose: Dictionary, ease: String = "smooth") -> Dictionary:
	return {"t": t, "ease": ease, "p": pose}


func _eval(clip: Dictionary, t: float) -> Dictionary:
	var keys: Array = clip["keys"]
	var n := keys.size()
	var out := {}
	if n == 1:
		var only: Dictionary = keys[0]["p"]
		for ch in CHANNELS:
			out[ch] = only.get(ch, STANCE[ch])
		return out
	var i := 0
	while i < n - 2 and t > float(keys[i + 1]["t"]):
		i += 1
	var k0: Dictionary = keys[i]
	var k1: Dictionary = keys[i + 1]
	var span: float = maxf(float(k1["t"]) - float(k0["t"]), 0.0001)
	var u: float = clampf((t - float(k0["t"])) / span, 0.0, 1.0)
	var w: float = _ease(u, str(k1.get("ease", "smooth")))
	var p0: Dictionary = k0["p"]
	var p1: Dictionary = k1["p"]
	for ch in CHANNELS:
		var v0: Variant = p0.get(ch, STANCE[ch])
		var v1: Variant = p1.get(ch, STANCE[ch])
		out[ch] = _lerp_val(v0, v1, w)
	if clip.has("left"):
		_eval_left(clip["left"], t, out)
	return out


func _ease(u: float, mode: String) -> float:
	match mode:
		"linear":
			return u
		"in":
			return u * u * u
		"out":
			var v := 1.0 - u
			return 1.0 - v * v * v
		_:
			return u * u * (3.0 - 2.0 * u)


func _lerp_val(a: Variant, b: Variant, w: float) -> Variant:
	if a is Vector3:
		return (a as Vector3).lerp(b as Vector3, w)
	if a is Vector2:
		return (a as Vector2).lerp(b as Vector2, w)
	return lerpf(float(a), float(b), w)


func _lerp_pose(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var out := {}
	for ch in CHANNELS:
		out[ch] = _lerp_val(a.get(ch, STANCE[ch]), b.get(ch, STANCE[ch]), w)
	return out


## Klingenrichtung aus Azimut (0 = vorne -Z, +π/2 = rechts +X, π = hinten +Z)
## und Elevation (+π/2 = oben). Werte über 2π hinaus ergeben volle Umdrehungen.
func _blade_dir(az_el: Vector2) -> Vector3:
	var az := az_el.x
	var el := az_el.y
	return Vector3(cos(el) * sin(az), sin(el), -cos(el) * cos(az))


func _solve_ik(a: Vector3, t: Vector3, l1: float, l2: float, pole_dir: Vector3) -> Vector3:
	var d := t - a
	var dist := d.length()
	if dist < 0.0001:
		return a + Vector3(0.0, -l1, 0.0)
	var u := d / dist
	dist = clampf(dist, absf(l1 - l2) + 0.004, l1 + l2 - 0.004)
	var along := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - along * along, 0.0))
	var p := pole_dir - u * pole_dir.dot(u)
	if p.length_squared() < 0.000001:
		p = u.cross(Vector3.UP)
		if p.length_squared() < 0.000001:
			p = u.cross(Vector3.RIGHT)
	p = p.normalized()
	return a + u * along + p * h


func _basis_y(y_dir: Vector3) -> Basis:
	var y := y_dir.normalized()
	if y.length_squared() < 0.0001:
		return Basis.IDENTITY
	var ref := Vector3(0.0, 0.0, -1.0)
	if absf(y.dot(ref)) > 0.92:
		ref = Vector3(0.0, 1.0, 0.0)
	var x := ref.cross(y)
	if x.length_squared() < 0.000001:
		x = Vector3.RIGHT.cross(y)
	x = x.normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


## Basis, deren lokale -Y-Achse (Knochenrichtung der Gliedmaßen) entlang dir zeigt.
func _basis_down(dir: Vector3) -> Basis:
	return _basis_y(-dir)


func _frame(pose: Dictionary) -> Array:
	var pel_xf := Transform3D(Basis.from_euler(pose["pel_rot"] as Vector3), Vector3(0.0, PELVIS_Y, 0.0) + (pose["pel"] as Vector3))
	var torso_xf := pel_xf * Transform3D(Basis.from_euler(pose["torso"] as Vector3), TORSO_OFFSET)
	var head_xf := torso_xf * Transform3D(Basis.from_euler(pose["head"] as Vector3), NECK_OFFSET)
	return [pel_xf, torso_xf, head_xf]


func _apply_pose(pose: Dictionary) -> void:
	var fr := _frame(pose)
	var pel_xf: Transform3D = fr[0]
	var torso_xf: Transform3D = fr[1]
	var head_xf: Transform3D = fr[2]
	_nodes["PelvisSolid"].transform = pel_xf
	_nodes["PelvisDetail"].transform = pel_xf
	_nodes["HeadSolid"].transform = torso_xf
	_nodes["DetailSolid"].transform = torso_xf
	_nodes["SkinSolid"].transform = head_xf
	_nodes["HeadGlow"].transform = head_xf
	# Beine (2-Knochen-IK auf feste Fußziele)
	for side in [1.0, -1.0]:
		var suf := "R" if side > 0.0 else "L"
		var hip: Vector3 = pel_xf * Vector3(side * HIP_REST.x, HIP_REST.y, 0.0)
		var ankle: Vector3 = pose["foot" + suf]
		var knee := _solve_ik(hip, ankle, LEG_L1, LEG_L2, Vector3(side * 0.10, -0.15, -1.0))
		_nodes["LegUpper" + suf].transform = Transform3D(_basis_down(knee - hip), hip)
		_nodes["LegLower" + suf].transform = Transform3D(_basis_down(ankle - knee), knee)
		var pitch: float = float(pose["footp" + suf])
		_nodes["Foot" + suf].transform = Transform3D(Basis(Vector3.UP, side * 0.14) * Basis(Vector3.RIGHT, pitch), ankle)
	# Arme (2-Knochen-IK auf Handziele) und Lichtschwerter (eigene Klingenrichtung je Arm)
	for side in [1.0, -1.0]:
		var suf := "R" if side > 0.0 else "L"
		var shoulder: Vector3 = torso_xf * Vector3(side * SHOULDER_REST.x, SHOULDER_REST.y, 0.0)
		var target: Vector3 = torso_xf * (pose["hand" + suf] as Vector3)
		var max_reach := ARM_L1 + ARM_L2 - 0.006
		if target.distance_to(shoulder) > max_reach:
			target = shoulder + (target - shoulder).normalized() * max_reach
		var pole: Vector3 = torso_xf.basis * (pose["pole" + suf] as Vector3)
		var elbow := _solve_ik(shoulder, target, ARM_L1, ARM_L2, pole)
		_nodes["ArmUpper" + suf].transform = Transform3D(_basis_down(elbow - shoulder), shoulder)
		_nodes["ArmLower" + suf].transform = Transform3D(_basis_down(target - elbow), elbow)
		var idx := 0 if side > 0.0 else 1
		if idx < _barrels.size():
			var dir: Vector3 = torso_xf.basis * _blade_dir(pose["blade" + suf] as Vector2)
			var hb := _basis_y(dir) * Basis(Vector3.UP, float(pose["roll" + suf]))
			_barrels[idx].transform = Transform3D(hb, target)


## Klingenspitze für eine beliebige Pose in Head-Raum (für Funken am Kontakt-Key).
func _pose_tip_local(pose: Dictionary, idx: int) -> Vector3:
	var fr := _frame(pose)
	var torso_xf: Transform3D = fr[1]
	var suf := "R" if idx == 0 else "L"
	var hand: Vector3 = pose["hand" + suf]
	var dir: Vector3 = torso_xf.basis * _blade_dir(pose["blade" + suf] as Vector2)
	var blade_len: float = _blade_lengths[idx] if idx < _blade_lengths.size() else 0.95
	var shoulder: Vector3 = torso_xf * Vector3((1.0 if idx == 0 else -1.0) * SHOULDER_REST.x, SHOULDER_REST.y, 0.0)
	var target: Vector3 = torso_xf * hand
	var max_reach := ARM_L1 + ARM_L2 - 0.006
	if target.distance_to(shoulder) > max_reach:
		target = shoulder + (target - shoulder).normalized() * max_reach
	return target + dir * (BLADE_TIP_Y + blade_len)


# =================================================================================
# Meshes
# =================================================================================

func _add_rig_mesh(node_name: String, st: SurfaceTool, material: Material, cast_shadow: bool = true) -> MeshInstance3D:
	var mesh := Geo.commit(st, material)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	if not cast_shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head.add_child(mi)
	_nodes[node_name] = mi
	return mi


func _add_mesh_to(parent: Node3D, node_name: String, st: SurfaceTool, material: Material) -> MeshInstance3D:
	var mesh := Geo.commit(st, material)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	parent.add_child(mi)
	return mi


## Facettiertes, verjüngtes Glied zwischen a und b (Sechseck-Loft statt Quader).
func _add_limb(st: SurfaceTool, origin: Vector3, sc: float, a: Vector3, b: Vector3, thickness: float, color: Color, taper: float = 0.86) -> void:
	var pa := origin + a * sc
	var pb := origin + b * sc
	if pa.distance_squared_to(pb) < 0.0000001:
		return
	var half := thickness * 0.5 * sc
	Facets.facet_limb(st, pa, pb, Vector2(half, half * 0.94), Vector2(half * taper, half * taper * 0.94), 6, color, 0.44)


func _build_parts(cloth_mat: Material, metal_mat: Material, skin_mat: Material, glow_mat: Material) -> void:
	var cloth_dk := OUTFIT.darkened(0.14)
	var wrap_dk := WRAP.darkened(0.10)
	var boot_hi := BOOTS.lightened(0.10)
	var skin_sh := SKIN_COL.darkened(0.08)
	var steel := Color(0.62, 0.64, 0.70)

	# --- Becken (Knoten "PelvisSolid", Drehpunkt Hüfte) ------------------------------
	var st := Geo.begin()
	# Facettiertes Becken mit Hüftschwung
	Facets.facet_up(st, [
		[Vector3(0.0, -0.055, 0.0), 0.122, 0.086],
		[Vector3(0.0, 0.000, 0.0), 0.152, 0.102],
		[Vector3(0.0, 0.036, 0.0), 0.148, 0.100],
	], 8, OUTFIT, 0.42)
	# Oberer Bund der Wickelung
	Facets.facet_up(st, [
		[Vector3(0.0, 0.014, 0.0), 0.157, 0.106],
		[Vector3(0.0, 0.040, 0.0), 0.160, 0.108],
		[Vector3(0.0, 0.066, 0.0), 0.150, 0.102],
	], 8, WRAP, 0.42, false)
	# Tabarde: vorn (lang, gebaucht, heller Saum), hinten und seitliche Schöße
	Facets.facet_panel(st, Vector3(0.0, 0.008, -0.106), Vector3(0.0, -0.430, -0.132), Vector2(0.085, 0.020), Vector2(0.090, 0.018), Vector3.RIGHT, Vector3.BACK, TABARD, 0.30, 0.14)
	Facets.facet_plate(st, Vector3(0.0, -0.424, -0.134), Vector3(0.182, 0.036, 0.042), WRAP, Facets.rb(-0.06), 8, 0.30, 0.32)
	Facets.facet_panel(st, Vector3(0.0, 0.008, 0.106), Vector3(0.0, -0.360, 0.134), Vector2(0.098, 0.020), Vector2(0.102, 0.018), Vector3.RIGHT, Vector3.BACK, TABARD, 0.30, 0.14)
	Facets.facet_plate(st, Vector3(0.0, -0.354, 0.136), Vector3(0.210, 0.034, 0.042), WRAP, Facets.rb(0.08), 8, 0.30, 0.32)
	for side in [-1.0, 1.0]:
		Facets.facet_panel(st, Vector3(side * 0.150, 0.014, 0.0), Vector3(side * 0.176, -0.325, 0.0), Vector2(0.090, 0.020), Vector2(0.088, 0.018), Vector3.BACK, Vector3.RIGHT, OUTFIT, 0.30, 0.10)
		Facets.facet_plate(st, Vector3(side * 0.176, -0.318, 0.0), Vector3(0.186, 0.034, 0.040), WRAP, Facets.side_basis(side) * Facets.rb(0.0, 0.0, side * 0.10), 8, 0.30, 0.32)
	_add_rig_mesh("PelvisSolid", st, cloth_mat)
	st = Geo.begin()
	# Gürtel als facettiertes Band mit Sechseck-Schnalle und blauem Stein
	Facets.facet_up(st, [
		[Vector3(0.0, 0.010, 0.0), 0.160, 0.110],
		[Vector3(0.0, 0.033, 0.0), 0.164, 0.113],
		[Vector3(0.0, 0.056, 0.0), 0.157, 0.107],
	], 8, Color(0.30, 0.22, 0.14), 0.42, false)
	Facets.facet_plate(st, Vector3(0.0, 0.033, -0.110), Vector3(0.078, 0.066, 0.030), steel, Basis.IDENTITY, 6, 0.34, 0.32)
	Facets.facet_plate(st, Vector3(0.0, 0.033, -0.128), Vector3(0.038, 0.038, 0.016), Color(0.30, 0.52, 0.72), Facets.rb(0.0, 0.0, PI * 0.25), 4, 0.3, 0.4)
	for side in [-1.0, 1.0]:
		# Gürteltaschen vorn/seitlich mit Klappe und Niete
		Facets.facet_plate(st, Vector3(side * 0.132, 0.004, -0.094), Vector3(0.058, 0.088, 0.054), Color(0.38, 0.30, 0.20), Facets.rb(0.0, side * -0.30, 0.0), 8, 0.34, 0.34)
		Facets.facet_plate(st, Vector3(side * 0.135, 0.044, -0.100), Vector3(0.062, 0.026, 0.058), Color(0.48, 0.39, 0.26), Facets.rb(0.0, side * -0.30, 0.0), 8, 0.30, 0.30)
		Facets.facet_limb(st, Vector3(side * 0.086, 0.030, -0.112), Vector3(side * 0.086, 0.030, -0.128), Vector2(0.017, 0.017), Vector2(0.014, 0.014), 6, Color(0.70, 0.72, 0.78), 0.42)
		# Energiemagazine hinten am Gürtel und Werkzeugzylinder an der Hüfte
		Facets.facet_plate(st, Vector3(side * 0.105, -0.004, 0.110), Vector3(0.046, 0.074, 0.036), Color(0.28, 0.30, 0.36), Facets.rb(0.06), 6, 0.32, 0.30)
		Facets.facet_plate(st, Vector3(side * 0.105, 0.024, 0.124), Vector3(0.050, 0.020, 0.026), steel, Facets.rb(0.06), 6, 0.30, 0.30)
		Facets.facet_limb(st, Vector3(side * 0.158, 0.030, 0.035), Vector3(side * 0.158, 0.086, 0.035), Vector2(0.022, 0.022), Vector2(0.022, 0.022), 6, Color(0.56, 0.58, 0.64), 0.42)
		Facets.facet_limb(st, Vector3(side * 0.158, 0.086, 0.035), Vector3(side * 0.158, 0.110, 0.035), Vector2(0.026, 0.026), Vector2(0.022, 0.022), 6, Color(0.20, 0.22, 0.28), 0.42)
	# Werkzeugtasche an der linken Hüfte (facettierter Lederbeutel)
	Facets.facet_plate(st, Vector3(-0.160, -0.066, -0.012), Vector3(0.108, 0.096, 0.052), Color(0.36, 0.28, 0.18), Facets.side_basis(-1.0) * Facets.rb(0.0, 0.0, -0.10), 8, 0.34, 0.34)
	_add_rig_mesh("PelvisDetail", st, metal_mat)

	# --- Brustkorb (Knoten "HeadSolid", Drehpunkt Taille) ----------------------------
	st = Geo.begin()
	# Facettierter Tunikakörper: Taille → Rippen → Brust → Schulterabsatz
	Facets.facet_up(st, [
		[Vector3(0.0, 0.018, 0.0), 0.142, 0.094],
		[Vector3(0.0, 0.100, 0.0), 0.128, 0.086],
		[Vector3(0.0, 0.200, 0.0), 0.152, 0.098],
		[Vector3(0.0, 0.300, 0.0), 0.170, 0.102],
		[Vector3(0.0, 0.362, 0.0), 0.146, 0.090],
	], 8, OUTFIT, 0.42)
	# Drei schräg gewickelte Stoffbahnen um Taille und Rippen
	Facets.facet_loft(st, Vector3(-0.150, 0.068, 0.0), Vector3(0.150, 0.048, 0.0), [[0.0, Vector2(0.028, 0.098)], [0.5, Vector2(0.033, 0.103)], [1.0, Vector2(0.028, 0.098)]], 8, WRAP, 0.42)
	Facets.facet_loft(st, Vector3(-0.150, 0.114, 0.0), Vector3(0.150, 0.098, 0.0), [[0.0, Vector2(0.026, 0.095)], [0.5, Vector2(0.031, 0.100)], [1.0, Vector2(0.026, 0.095)]], 8, WRAP.darkened(0.06), 0.42)
	Facets.facet_loft(st, Vector3(-0.146, 0.158, 0.0), Vector3(0.146, 0.150, 0.0), [[0.0, Vector2(0.022, 0.095)], [0.5, Vector2(0.027, 0.100)], [1.0, Vector2(0.022, 0.095)]], 8, WRAP, 0.42)
	# Gekreuzte Brustbänder (diagonale Stoffbahnen)
	Facets.facet_panel(st, Vector3(-0.112, 0.338, -0.088), Vector3(0.102, 0.092, -0.094), Vector2(0.040, 0.020), Vector2(0.036, 0.018), Vector3.RIGHT, Vector3.BACK, WRAP.darkened(0.08), 0.30, 0.12)
	Facets.facet_panel(st, Vector3(0.112, 0.338, -0.088), Vector3(-0.094, 0.128, -0.094), Vector2(0.036, 0.018), Vector2(0.032, 0.016), Vector3.RIGHT, Vector3.BACK, WRAP, 0.30, 0.12)
	# Vordere Tabarde mit blauem Wappen
	Facets.facet_panel(st, Vector3(0.0, 0.338, -0.094), Vector3(0.0, 0.018, -0.100), Vector2(0.048, 0.016), Vector2(0.054, 0.015), Vector3.RIGHT, Vector3.BACK, TABARD, 0.30, 0.10)
	Facets.facet_plate(st, Vector3(0.0, 0.238, -0.118), Vector3(0.058, 0.054, 0.022), STRIPE, Facets.rb(0.0, 0.0, PI * 0.25), 4, 0.3, 0.45)
	# Stehkragen (facettiert)
	Facets.facet_up(st, [
		[Vector3(0.0, 0.322, 0.004), 0.100, 0.070],
		[Vector3(0.0, 0.358, 0.006), 0.086, 0.062],
		[Vector3(0.0, 0.386, 0.008), 0.068, 0.054],
	], 8, TABARD, 0.40)
	if _level >= 2:
		for side in [-1.0, 1.0]:
			# Zweiteilige, facettierte Schulterstücke mit Randband
			Facets.facet_up(st, [
				[Vector3(side * 0.200, 0.318, 0.0), 0.048, 0.078],
				[Vector3(side * 0.250, 0.344, 0.0), 0.072, 0.098],
				[Vector3(side * 0.272, 0.376, 0.0), 0.058, 0.086],
				[Vector3(side * 0.262, 0.398, 0.0), 0.026, 0.056],
			], 8, TABARD, 0.42)
			Facets.facet_up(st, [
				[Vector3(side * 0.252, 0.322, 0.0), 0.066, 0.092],
				[Vector3(side * 0.258, 0.336, 0.0), 0.073, 0.099],
			], 8, WRAP, 0.42, false)
			Facets.facet_plate(st, Vector3(side * 0.252, 0.390, 0.0), Vector3(0.050, 0.024, 0.112), TABARD.darkened(0.15), Facets.rb(0.0, 0.0, -side * 0.14), 6, 0.32, 0.34)
	if _level >= 3:
		for side in [-1.0, 1.0]:
			# Schwalbenschwanz-Rockbahnen am Rücken (Meister-Stufe)
			Facets.facet_panel(st, Vector3(side * 0.100, 0.004, 0.104), Vector3(side * 0.106, -0.300, 0.144), Vector2(0.050, 0.018), Vector2(0.056, 0.016), Vector3.RIGHT, Vector3.BACK, TABARD, 0.30, 0.12)
			Facets.facet_plate(st, Vector3(side * 0.106, -0.292, 0.146), Vector3(0.112, 0.036, 0.040), WRAP, Facets.rb(0.10), 8, 0.30, 0.32)
	_add_rig_mesh("HeadSolid", st, cloth_mat)
	st = Geo.begin()
	# Halsring-Kragen (zwei facettierte Bänder)
	Facets.facet_up(st, [
		[Vector3(0.0, 0.312, 0.004), 0.094, 0.072],
		[Vector3(0.0, 0.338, 0.006), 0.082, 0.064],
	], 8, Color(0.15, 0.15, 0.18), 0.42, false)
	Facets.facet_up(st, [
		[Vector3(0.0, 0.338, 0.006), 0.080, 0.063],
		[Vector3(0.0, 0.360, 0.007), 0.070, 0.056],
	], 8, Color(0.24, 0.26, 0.32), 0.42, false)
	Facets.facet_plate(st, Vector3(0.0, 0.300, -0.080), Vector3(0.050, 0.036, 0.026), Color(0.72, 0.60, 0.30), Basis.IDENTITY, 6, 0.34, 0.32)
	if _level >= 2:
		# Umhangverschluss mit blauem Stein (Stufe 2)
		Facets.facet_plate(st, Vector3(0.0, 0.262, -0.094), Vector3(0.088, 0.032, 0.026), steel, Basis.IDENTITY, 6, 0.34, 0.32)
		Facets.facet_plate(st, Vector3(0.0, 0.262, -0.112), Vector3(0.036, 0.036, 0.016), Color(0.28, 0.52, 0.86), Facets.rb(0.0, 0.0, PI * 0.25), 4, 0.3, 0.45)
	if _level >= 3:
		# Ahsokas Akul-Zahn-Kette: helle und blaue Zähne an einer Schnur (Stufe 3)
		for k in 5:
			var tx := (float(k) - 2.0) * 0.048
			var ty := 0.298 - absf(float(k) - 2.0) * 0.012
			var tooth_col := Color(0.93, 0.93, 0.90) if (k % 2) == 0 else Color(0.22, 0.46, 0.80)
			Facets.facet_limb(st, Vector3(tx, ty, -0.102), Vector3(tx, ty - 0.060, -0.106), Vector2(0.015, 0.015), Vector2(0.003, 0.003), 5, tooth_col, 0.42)
	_add_rig_mesh("DetailSolid", st, metal_mat)

	# --- Kopf, Montrals, Lekku (Knoten "SkinSolid", Drehpunkt Hals) ------------------
	st = Geo.begin()
	Facets.facet_limb(st, Vector3(0.0, -0.075, 0.0), Vector3(0.0, 0.048, 0.0), Vector2(0.068, 0.062), Vector2(0.060, 0.056), 8, skin_sh, 0.44)
	# Schädelkalotte (facettiert)
	Facets.facet_ball(st, Vector3(0.0, 0.140, 0.0), 0.113, SKIN_COL, Vector3(0.95, 1.08, 1.0), 10, 7)
	# Kieferpartie als facettierter Körper (Kinn → Kiefer → Wangen)
	Facets.facet_up(st, [
		[Vector3(0.0, 0.040, -0.062), 0.036, 0.038],
		[Vector3(0.0, 0.068, -0.046), 0.060, 0.064],
		[Vector3(0.0, 0.100, -0.020), 0.080, 0.086],
		[Vector3(0.0, 0.136, 0.0), 0.088, 0.092],
	], 8, SKIN_COL, 0.48)
	# Wangenknochen und Nase
	for side in [-1.0, 1.0]:
		Facets.facet_limb(st, Vector3(side * 0.078, 0.136, -0.046), Vector3(side * 0.050, 0.112, -0.092), Vector2(0.020, 0.026), Vector2(0.018, 0.022), 6, SKIN_COL.darkened(0.04), 0.46)
		# Ohren
		Facets.facet_plate(st, Vector3(side * 0.108, 0.140, 0.010), Vector3(0.052, 0.044, 0.026), SKIN_COL.darkened(0.05), Facets.side_basis(side), 6, 0.38, 0.42)
		# Mandelaugen: schmalere Lider, Iris mit Pupille und Lidstrich
		Geo.add_sphere(st, Vector3(side * 0.045, 0.155, -0.098), 0.018, Color(0.95, 0.96, 0.98), 8, 4, Basis.IDENTITY, Vector3(1.05, 0.70, 0.42))
		Geo.add_sphere(st, Vector3(side * 0.045, 0.154, -0.107), 0.0105, Color(0.20, 0.40, 0.66), 6, 4, Basis.IDENTITY, Vector3(1.0, 1.0, 0.45))
		Geo.add_sphere(st, Vector3(side * 0.045, 0.154, -0.112), 0.0052, Color(0.05, 0.06, 0.10), 5, 3, Basis.IDENTITY, Vector3(1.0, 1.0, 0.45))
		Facets.facet_plate(st, Vector3(side * 0.045, 0.166, -0.101), Vector3(0.040, 0.008, 0.022), Color(0.10, 0.09, 0.11), Facets.rb(0.0, 0.0, -side * 0.10), 4, 0.3, 0.4)
		# Brauen: dünner, leicht zusammengezogen
		Facets.facet_plate(st, Vector3(side * 0.047, 0.184, -0.098), Vector3(0.050, 0.012, 0.022), Color(0.13, 0.15, 0.24), Facets.rb(0.0, 0.0, -side * 0.16), 4, 0.3, 0.4)
		# Weiße Togruta-Gesichtsmarkierungen auf den Wangen
		Facets.facet_plate(st, Vector3(side * 0.078, 0.140, -0.068), Vector3(0.022, 0.032, 0.022), Color(0.95, 0.96, 0.98), Facets.rb(0.0, side * 0.42, side * 0.42), 4, 0.3, 0.4)
	Facets.facet_limb(st, Vector3(0.0, 0.150, -0.096), Vector3(0.0, 0.118, -0.120), Vector2(0.014, 0.014), Vector2(0.021, 0.022), 6, SKIN_COL, 0.42)
	Facets.facet_ball(st, Vector3(0.0, 0.111, -0.116), 0.017, SKIN_COL, Vector3(1.05, 0.8, 0.9), 6, 4)
	# Lippen: schmaler, natürlicher Ton
	Facets.facet_plate(st, Vector3(0.0, 0.074, -0.102), Vector3(0.046, 0.013, 0.022), Color(0.56, 0.24, 0.24), Basis.IDENTITY, 6, 0.32, 0.34)
	Facets.facet_plate(st, Vector3(0.0, 0.061, -0.100), Vector3(0.038, 0.013, 0.021), SKIN_COL.darkened(0.12), Basis.IDENTITY, 6, 0.32, 0.34)
	# Halsband mit Perle
	Facets.facet_plate(st, Vector3(0.0, 0.012, -0.074), Vector3(0.064, 0.012, 0.018), Color(0.22, 0.24, 0.30), Basis.IDENTITY, 8, 0.3, 0.35)
	Geo.add_sphere(st, Vector3(0.0, -0.006, -0.084), 0.013, Color(0.86, 0.88, 0.92), 6, 4)
	# Stirnband (facettiertes Band) mit Mittelplatte
	Facets.facet_up(st, [
		[Vector3(0.0, 0.210, 0.0), 0.118, 0.118],
		[Vector3(0.0, 0.225, 0.0), 0.120, 0.120],
		[Vector3(0.0, 0.240, 0.0), 0.115, 0.115],
	], 10, Color(0.20, 0.22, 0.28), 0.38, false)
	Facets.facet_plate(st, Vector3(0.0, 0.225, -0.112), Vector3(0.064, 0.050, 0.026), WRAP, Basis.IDENTITY, 6, 0.34, 0.34)
	for side in [-1.0, 1.0]:
		# Montrals: kürzere, nach außen und leicht nach hinten geneigte Facettenhörner
		# mit Farbringen und Spitze (Togruta-Silhouette statt steiler Hörner).
		var m_base := Vector3(side * 0.070, 0.246, 0.020)
		var m_mid := Vector3(side * 0.118, 0.368 + 0.010 * float(_level - 1), 0.038)
		var m_tip := Vector3(side * 0.164, 0.462 + 0.022 * float(_level - 1), 0.058)
		var d_hi := (m_tip - m_mid).normalized()
		var d_lo := (m_mid - m_base).normalized()
		Facets.facet_limb(st, m_base, m_mid, Vector2(0.050, 0.048), Vector2(0.042, 0.040), 6, WHITE, 0.42)
		Facets.facet_limb(st, m_mid, m_tip, Vector2(0.042, 0.040), Vector2(0.024, 0.023), 6, WHITE, 0.42)
		Facets.facet_limb(st, m_tip, m_tip + d_hi * 0.058, Vector2(0.024, 0.023), Vector2(0.004, 0.004), 5, WHITE, 0.42)
		for rg in [[0.22, 0.050, 0.047, d_lo], [0.46, 0.047, 0.044, d_lo], [0.80, 0.034, 0.032, d_hi]]:
			var rp: Vector3 = m_base.lerp(m_tip, float(rg[0]))
			var rd: Vector3 = rg[3]
			Facets.facet_limb(st, rp - rd * 0.016, rp + rd * 0.016, Vector2(float(rg[1]), float(rg[2])), Vector2(float(rg[1]), float(rg[2])), 6, STRIPE, 0.42)
		# Lekku: drei facettierte Segmente mit Farbringen und Spitzenkegel
		var l0 := Vector3(side * 0.095, 0.170, 0.020)
		var l1 := Vector3(side * 0.150, -0.020, -0.055)
		var l2 := Vector3(side * 0.145, -0.230, -0.100)
		var l3 := Vector3(side * 0.136, -0.305, -0.105)
		var dl1 := (l1 - l0).normalized()
		var dl2 := (l2 - l1).normalized()
		var dl3 := (l3 - l2).normalized()
		Facets.facet_limb(st, l0, l1, Vector2(0.054, 0.050), Vector2(0.046, 0.044), 6, WHITE, 0.42)
		Facets.facet_limb(st, l1, l2, Vector2(0.046, 0.044), Vector2(0.036, 0.034), 6, WHITE, 0.42)
		Facets.facet_limb(st, l2, l3, Vector2(0.036, 0.034), Vector2(0.022, 0.021), 6, WHITE, 0.42)
		Facets.facet_limb(st, l3, l3 + dl3 * 0.072, Vector2(0.022, 0.021), Vector2(0.004, 0.004), 5, WHITE, 0.42)
		for rg2 in [[l0, l1, 0.55, 0.053, 0.049, dl1], [l1, l2, 0.30, 0.044, 0.042, dl2], [l1, l2, 0.74, 0.041, 0.039, dl2], [l2, l3, 0.45, 0.031, 0.030, dl3]]:
			var rp2: Vector3 = (rg2[0] as Vector3).lerp(rg2[1] as Vector3, float(rg2[2]))
			var rd2: Vector3 = rg2[5]
			Facets.facet_limb(st, rp2 - rd2 * 0.016, rp2 + rd2 * 0.016, Vector2(float(rg2[3]), float(rg2[4])), Vector2(float(rg2[3]), float(rg2[4])), 6, STRIPE, 0.42)
	_add_rig_mesh("SkinSolid", st, skin_mat)
	st = Geo.begin()
	Facets.facet_plate(st, Vector3(0.0, 0.225, -0.128), Vector3(0.034, 0.024, 0.016), Color.WHITE, Basis.IDENTITY, 4, 0.3, 0.4)
	_add_rig_mesh("HeadGlow", st, glow_mat, false)

	# --- Beine und Arme (Knoten je Gliedmaße, Drehpunkte an Gelenken) ----------------
	for side in [-1.0, 1.0]:
		var suf := "R" if side > 0.0 else "L"
		# Oberschenkel
		st = Geo.begin()
		Facets.facet_up(st, [
			[Vector3(0.0, 0.020, 0.0), 0.064, 0.070],
			[Vector3(0.0, -0.060, 0.0), 0.076, 0.082],
			[Vector3(0.0, -0.180, 0.0), 0.068, 0.074],
			[Vector3(0.0, -0.330, 0.0), 0.056, 0.062],
		], 8, OUTFIT, 0.42)
		Facets.facet_up(st, [
			[Vector3(0.0, -0.084, 0.0), 0.080, 0.086],
			[Vector3(0.0, -0.116, 0.0), 0.079, 0.085],
		], 8, WRAP.darkened(0.10), 0.42, false)
		Facets.facet_panel(st, Vector3(0.0, -0.070, -0.070), Vector3(0.0, -0.315, -0.062), Vector2(0.048, 0.014), Vector2(0.044, 0.012), Vector3.RIGHT, Vector3.BACK, TABARD, 0.30, 0.12)
		_add_rig_mesh("LegUpper" + suf, st, cloth_mat)
		# Unterschenkel mit Kniescheibe, Schienbeinschutz und Stiefel
		st = Geo.begin()
		Facets.facet_up(st, [
			[Vector3(0.0, 0.020, 0.0), 0.056, 0.060],
			[Vector3(0.0, -0.030, 0.0), 0.064, 0.070],
			[Vector3(0.0, -0.140, 0.0), 0.058, 0.064],
			[Vector3(0.0, -0.300, 0.0), 0.050, 0.055],
		], 8, OUTFIT, 0.42)
		Facets.facet_up(st, [
			[Vector3(0.0, -0.040, 0.0), 0.066, 0.072],
			[Vector3(0.0, -0.075, 0.0), 0.068, 0.074],
		], 8, WRAP, 0.42, false)
		Facets.facet_up(st, [
			[Vector3(0.0, -0.118, 0.0), 0.064, 0.070],
			[Vector3(0.0, -0.150, 0.0), 0.067, 0.073],
			[Vector3(0.0, -0.270, 0.0), 0.058, 0.064],
			[Vector3(0.0, -0.300, 0.0), 0.056, 0.062],
		], 8, WRAP, 0.42, false)
		# Facettierte Knieschale
		Geo.add_sphere(st, Vector3(0.0, -0.014, -0.054), 0.072, Color(0.24, 0.27, 0.34), 8, 5, Basis.IDENTITY, Vector3(1.0, 0.95, 0.70))
		Facets.facet_plate(st, Vector3(0.0, -0.012, -0.096), Vector3(0.084, 0.080, 0.038), TABARD, Facets.rb(0.10), 6, 0.36, 0.42)
		Facets.facet_plate(st, Vector3(0.0, -0.135, -0.064), Vector3(0.086, 0.200, 0.038), Color(0.24, 0.27, 0.34), Facets.rb(-0.02), 8, 0.34, 0.38)
		# Stiefelschaft mit Rand- und Spannriemen
		Facets.facet_up(st, [
			[Vector3(0.0, -0.238, 0.0), 0.075, 0.081],
			[Vector3(0.0, -0.292, 0.0), 0.078, 0.084],
			[Vector3(0.0, -0.390, 0.0), 0.068, 0.074],
			[Vector3(0.0, -0.446, 0.0), 0.060, 0.066],
		], 8, BOOTS, 0.42)
		Facets.facet_up(st, [
			[Vector3(0.0, -0.238, 0.0), 0.079, 0.085],
			[Vector3(0.0, -0.266, 0.0), 0.082, 0.088],
		], 8, wrap_dk, 0.42, false)
		Facets.facet_up(st, [
			[Vector3(0.0, -0.292, 0.0), 0.081, 0.087],
			[Vector3(0.0, -0.314, 0.0), 0.080, 0.086],
		], 8, Color(0.56, 0.59, 0.66), 0.42, false)
		Facets.facet_plate(st, Vector3(0.0, -0.362, -0.074), Vector3(0.058, 0.026, 0.022), Color(0.24, 0.27, 0.34), Basis.IDENTITY, 6, 0.32, 0.34)
		_add_rig_mesh("LegLower" + suf, st, cloth_mat)
		# Fuß (Facettenstiefel mit Sohle und Zehenkappe)
		st = Geo.begin()
		Facets.loft_sections(st, [
			[Vector3(0.0, -0.050, 0.085), 0.058, 0.048],
			[Vector3(0.0, -0.055, 0.020), 0.068, 0.062],
			[Vector3(0.0, -0.062, -0.060), 0.070, 0.054],
			[Vector3(0.0, -0.070, -0.150), 0.060, 0.040],
			[Vector3(0.0, -0.078, -0.200), 0.042, 0.026],
		], Vector3.RIGHT, Vector3.UP, 8, BOOTS, 0.42)
		Facets.facet_plate(st, Vector3(0.0, -0.094, -0.050), Vector3(0.150, 0.290, 0.026), Color(0.085, 0.09, 0.12), Basis(Vector3.RIGHT, -PI * 0.5), 8, 0.25, 0.28)
		Facets.facet_plate(st, Vector3(0.0, -0.072, -0.184), Vector3(0.100, 0.060, 0.046), Color(0.24, 0.27, 0.34), Facets.rb(-0.14), 8, 0.32, 0.38)
		Facets.facet_plate(st, Vector3(0.0, -0.036, -0.092), Vector3(0.084, 0.038, 0.056), boot_hi, Facets.rb(-0.50), 6, 0.32, 0.36)
		_add_rig_mesh("Foot" + suf, st, cloth_mat)
		# Oberarm: facettierter Ärmel, Wickelband, nackter Unterarm
		st = Geo.begin()
		Facets.facet_up(st, [
			[Vector3(0.0, 0.024, 0.0), 0.060, 0.064],
			[Vector3(0.0, -0.045, 0.0), 0.066, 0.070],
			[Vector3(0.0, -0.120, 0.0), 0.058, 0.062],
			[Vector3(0.0, -0.172, 0.0), 0.052, 0.056],
		], 8, OUTFIT, 0.42)
		Facets.facet_up(st, [
			[Vector3(0.0, -0.108, 0.0), 0.064, 0.068],
			[Vector3(0.0, -0.142, 0.0), 0.060, 0.064],
		], 8, WRAP, 0.42, false)
		Facets.facet_limb(st, Vector3(0.0, -0.160, 0.0), Vector3(0.0, -0.276, 0.0), Vector2(0.044, 0.046), Vector2(0.039, 0.041), 6, SKIN_COL, 0.44)
		_add_rig_mesh("ArmUpper" + suf, st, cloth_mat)
		# Unterarm: Facettenstulpe, Panzerplatte, Ringe
		st = Geo.begin()
		Facets.facet_up(st, [
			[Vector3(0.0, 0.010, 0.0), 0.045, 0.049],
			[Vector3(0.0, -0.030, 0.0), 0.052, 0.056],
			[Vector3(0.0, -0.140, 0.0), 0.048, 0.052],
			[Vector3(0.0, -0.252, 0.0), 0.037, 0.041],
		], 8, WRAP, 0.42)
		Facets.facet_plate(st, Vector3(0.0, -0.135, -0.044), Vector3(0.088, 0.135, 0.040), Color(0.24, 0.27, 0.34), Basis.IDENTITY, 8, 0.34, 0.38)
		if _level >= 2:
			Facets.facet_up(st, [
				[Vector3(0.0, -0.172, 0.0), 0.052, 0.056],
				[Vector3(0.0, -0.200, 0.0), 0.051, 0.055],
			], 8, Color(0.68, 0.70, 0.76), 0.42, false)
			Facets.facet_up(st, [
				[Vector3(0.0, -0.078, 0.0), 0.057, 0.061],
				[Vector3(0.0, -0.106, 0.0), 0.055, 0.059],
			], 8, Color(0.68, 0.70, 0.76), 0.42, false)
		if _level >= 3:
			Facets.facet_plate(st, Vector3(0.0, -0.135, -0.068), Vector3(0.068, 0.110, 0.024), TABARD, Basis.IDENTITY, 6, 0.34, 0.36)
		_add_rig_mesh("ArmLower" + suf, st, cloth_mat)

func _build_sabres(metal_mat: Material, cloth_mat: Material, blade_core_mat: Material, blade_halo_mat: Material) -> void:
	var defs := [
		["Barrel0", 0.95 + 0.06 * float(_level - 1), 1.0],
		["Barrel1", 0.62 + 0.04 * float(_level - 1), -1.0],
	]
	for d in defs:
		var holder := Node3D.new()
		holder.name = str(d[0])
		_head.add_child(holder)
		var blade_len: float = d[1]
		var side: float = d[2]
		# Griff: achteckige Facettenkörper mit Rillen, facettiertem Schalter und Klingenwächtern
		var st := Geo.begin()
		Geo.add_cyl(st, Vector3(0.0, 0.02, 0.0), 0.025, 0.031, 0.22, 8, Color(0.66, 0.68, 0.73))
		for i in 3:
			Geo.add_cyl(st, Vector3(0.0, -0.06 + 0.045 * float(i), 0.0), 0.033, 0.033, 0.016, 8, Color(0.12, 0.13, 0.15))
		Geo.add_cyl(st, Vector3(0.0, -0.10, 0.0), 0.030, 0.036, 0.035, 8, Color(0.12, 0.13, 0.15))
		Geo.add_cyl(st, Vector3(0.0, -0.13, 0.0), 0.022, 0.028, 0.022, 8, Color(0.74, 0.76, 0.80))
		# Schaltergehäuse (Sechseck-Platte) mit rotem Aktivierknopf
		Facets.facet_plate(st, Vector3(0.033, 0.055, 0.0), Vector3(0.052, 0.032, 0.026), Color(0.16, 0.17, 0.20), Facets.side_basis(1.0), 6, 0.34, 0.32)
		Facets.facet_plate(st, Vector3(0.048, 0.068, 0.0), Vector3(0.022, 0.014, 0.016), Color(0.74, 0.30, 0.16), Facets.side_basis(1.0), 4, 0.3, 0.4)
		Facets.facet_plate(st, Vector3(-0.035, 0.058, 0.0), Vector3(0.050, 0.028, 0.022), Color(0.72, 0.74, 0.78), Facets.side_basis(-1.0), 6, 0.34, 0.32)
		Facets.facet_plate(st, Vector3(0.0, 0.118, 0.0), Vector3(0.080, 0.050, 0.040), Color(0.72, 0.74, 0.78), Facets.side_basis(1.0), 6, 0.34, 0.34)
		Geo.add_cyl(st, Vector3(0.0, 0.135, 0.0), 0.040, 0.028, 0.055, 8, Color(0.74, 0.76, 0.80))
		Geo.add_cyl(st, Vector3(0.0, 0.172, 0.0), 0.024, 0.030, 0.03, 8, Color(0.14, 0.15, 0.18))
		# Gebogene Klingenwächter (Togruta-Griffe), zweiter Schalter und Abschlussring
		for side_w in [-1.0, 1.0]:
			Facets.facet_plate(st, Vector3(side_w * 0.052, 0.118, 0.0), Vector3(0.088, 0.032, 0.020), Color(0.70, 0.72, 0.78), Basis(Vector3.BACK, side_w * 0.42), 8, 0.34, 0.36)
			Facets.facet_plate(st, Vector3(side_w * 0.068, 0.160, 0.0), Vector3(0.026, 0.022, 0.036), Color(0.16, 0.17, 0.20), Basis.IDENTITY, 6, 0.34, 0.32)
			Facets.facet_plate(st, Vector3(side_w * 0.052, 0.082, 0.0), Vector3(0.040, 0.018, 0.028), Color(0.74, 0.76, 0.80), Basis(Vector3.BACK, side_w * 0.42), 6, 0.34, 0.34)
		Facets.facet_plate(st, Vector3(-0.036, 0.040, 0.0), Vector3(0.040, 0.018, 0.030), Color(0.20, 0.21, 0.25), Facets.side_basis(-1.0), 6, 0.34, 0.32)
		Facets.facet_plate(st, Vector3(-0.047, 0.050, 0.0), Vector3(0.016, 0.012, 0.016), Color(0.28, 0.56, 0.92), Facets.side_basis(-1.0), 4, 0.3, 0.4)
		Geo.add_cyl(st, Vector3(0.0, -0.152, 0.0), 0.030, 0.030, 0.016, 8, Color(0.16, 0.17, 0.20))
		_add_mesh_to(holder, "Hilt", st, metal_mat)
		# Hand: facettierter Handschuh, Fingerrollen um den Griff, Handgelenk und Stulpe
		var hs := Geo.begin()
		Facets.facet_up(hs, [
			[Vector3(0.0, 0.050, 0.002), 0.036, 0.038],
			[Vector3(0.0, 0.018, 0.0), 0.046, 0.046],
			[Vector3(0.0, -0.022, 0.0), 0.045, 0.045],
			[Vector3(0.0, -0.058, 0.0), 0.034, 0.036],
		], 8, GLOVE, 0.42)
		for k in 4:
			var fy := -0.024 + 0.026 * float(k)
			Facets.facet_limb(hs, Vector3(-0.042, fy, -0.050), Vector3(0.042, fy, -0.050), Vector2(0.014, 0.016), Vector2(0.014, 0.016), 6, GLOVE, 0.42)
			Facets.facet_plate(hs, Vector3(0.0, fy, -0.068), Vector3(0.018, 0.018, 0.012), SKIN_COL, Basis.IDENTITY, 4, 0.3, 0.4)
		Facets.facet_limb(hs, Vector3(side * 0.036, 0.042, -0.018), Vector3(side * 0.050, 0.006, -0.044), Vector2(0.020, 0.022), Vector2(0.016, 0.018), 6, GLOVE, 0.42)
		Geo.add_sphere(hs, Vector3(0.0, -0.062, 0.0), 0.046, SKIN_COL, 8, 5)
		Facets.facet_up(hs, [
			[Vector3(0.0, 0.060, 0.0), 0.045, 0.045],
			[Vector3(0.0, 0.082, 0.0), 0.047, 0.047],
			[Vector3(0.0, 0.098, 0.0), 0.040, 0.040],
		], 8, WRAP, 0.42)
		Facets.facet_plate(hs, Vector3(0.0, 0.048, 0.042), Vector3(0.074, 0.058, 0.026), Color(0.24, 0.27, 0.34), Basis.IDENTITY, 6, 0.34, 0.36)
		_add_mesh_to(holder, "Hand", hs, cloth_mat)
		# Klinge: heller Kern + weicher Schein
		var core := MeshInstance3D.new()
		core.name = "Blade"
		core.mesh = HothGeometry.build_cyl_mesh(0.017, 0.022, blade_len, 8)
		core.material_override = blade_core_mat
		core.position = Vector3(0.0, BLADE_BASE_Y + blade_len * 0.5, 0.0)
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(core)
		var halo := MeshInstance3D.new()
		halo.name = "BladeHalo"
		halo.mesh = HothGeometry.build_cyl_mesh(0.058, 0.072, blade_len + 0.04, 8)
		halo.material_override = blade_halo_mat
		halo.position = core.position
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(halo)
		var marker := Marker3D.new()
		marker.name = "Muzzle"
		marker.position = Vector3(0.0, BLADE_TIP_Y + blade_len, 0.0)
		holder.add_child(marker)
		_barrels.append(holder)
		_muzzles.append(marker)
		_blade_lengths.append(blade_len)
	_sabres = _barrels.size()


func _build_trails() -> void:
	if _trail_parent == null:
		return
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.disable_receive_shadows = true
	for i in _sabres:
		var mesh := ArrayMesh.new()
		var mi := MeshInstance3D.new()
		mi.name = "SabreTrail%d" % i
		mi.mesh = mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		_trail_parent.add_child(mi)
		_trail_nodes.append(mi)
		_trail_meshes.append(mesh)


func _build_sparks() -> void:
	var spark_mat := StandardMaterial3D.new()
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spark_mat.vertex_color_use_as_albedo = true
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark_mat.disable_receive_shadows = true
	spark_mat.albedo_color = _sabre_color.lerp(Color(1, 1, 1), 0.45)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.034, 0.034)
	quad.material = spark_mat
	for i in _sabres:
		var p := CPUParticles3D.new()
		p.name = "HitSparks%d" % i
		p.amount = 12
		p.lifetime = 0.34
		p.one_shot = true
		p.emitting = false
		p.explosiveness = 0.95
		p.randomness = 0.65
		p.local_coords = false
		p.direction = Vector3(0.0, 1.0, 0.0)
		p.spread = 80.0
		p.initial_velocity_min = 1.5
		p.initial_velocity_max = 3.6
		p.gravity = Vector3(0.0, -7.0, 0.0)
		p.scale_amount_min = 0.55
		p.scale_amount_max = 1.25
		p.color = _sabre_color.lerp(Color(1, 1, 1), 0.35)
		p.mesh = quad
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_head.add_child(p)
		_sparks.append(p)


func _emit_sparks(idx: int, tip_local: Vector3) -> void:
	if idx < 0 or idx >= _sparks.size():
		return
	var p := _sparks[idx]
	p.position = tip_local
	p.direction = Vector3(0.0, 0.8, -0.6)
	p.restart()
	p.emitting = true


# =================================================================================
# Lichtspuren
# =================================================================================

func _update_trails(delta: float) -> void:
	for i in _sabres:
		if i >= _trail_nodes.size():
			continue
		var holder := _barrels[i]
		var samples: Array = _samples[i]
		var j := samples.size() - 1
		while j >= 0:
			samples[j]["age"] = float(samples[j]["age"]) + delta
			if float(samples[j]["age"]) > TRAIL_LIFE:
				samples.remove_at(j)
			j -= 1
		if holder.visible and _head != null:
			# Punkte im Raum des TowerVisual (nicht im Kopf), damit die Spur auch bei
			# Kopfdrehung der tatsächlichen Bewegungsbahn folgt.
			var xf: Transform3D = _head.transform * holder.transform
			# Nur das äußere Klingenstück (ab ~42 % Länge) bildet die Spur – ein schmaler
			# Sichelstreifen entlang der Flugbahn statt einer großen Fläche.
			var base: Vector3 = xf * Vector3(0.0, BLADE_TIP_Y + _blade_lengths[i] * 0.42, 0.0)
			var tip: Vector3 = xf * Vector3(0.0, BLADE_TIP_Y + _blade_lengths[i], 0.0)
			if delta > 0.0 and _has_last[i]:
				var speed: float = tip.distance_to(_last_tip[i]) / delta
				var intensity: float = clampf((speed - 1.6) / 11.0, 0.0, 1.0)
				if intensity > 0.04:
					samples.append({"b": base, "e": tip, "age": 0.0, "i": intensity})
					while samples.size() > TRAIL_MAX_SAMPLES:
						samples.remove_at(0)
			_last_tip[i] = tip
			_has_last[i] = true
		else:
			samples.clear()
			_has_last[i] = false
		_rebuild_trail_mesh(i, samples)


func _rebuild_trail_mesh(idx: int, samples: Array) -> void:
	var mesh: ArrayMesh = _trail_meshes[idx]
	mesh.clear_surfaces()
	var n := samples.size()
	if n < 2:
		_trail_nodes[idx].visible = false
		return
	var verts := PackedVector3Array()
	verts.resize(n * 2)
	var cols := PackedColorArray()
	cols.resize(n * 2)
	var indices := PackedInt32Array()
	var c_tip: Color = _sabre_color.lerp(Color(1, 1, 1), 0.38)
	var c_base: Color = _sabre_color
	for k in n:
		var s: Dictionary = samples[k]
		var age: float = float(s["age"])
		var fade: float = clampf(1.0 - age / TRAIL_LIFE, 0.0, 1.0) * float(s["i"])
		var b: Vector3 = s["b"]
		var e: Vector3 = s["e"]
		verts[k * 2] = b
		verts[k * 2 + 1] = e
		cols[k * 2] = Color(c_base.r, c_base.g, c_base.b, fade * 0.02)
		cols[k * 2 + 1] = Color(c_tip.r, c_tip.g, c_tip.b, fade * 0.36)
	for k in n - 1:
		var a := k * 2
		var b2 := a + 1
		var c := a + 2
		var d := a + 3
		indices.append(a)
		indices.append(c)
		indices.append(b2)
		indices.append(b2)
		indices.append(c)
		indices.append(d)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_trail_nodes[idx].visible = true


# =================================================================================
# Animationen (Keyframes; Klingenwinkel in Radiant, Vielfache von 2π = volle Drehung)
# =================================================================================

func _build_clips() -> void:
	_clips.clear()
	var S := _stance()
	var TAU2 := TAU * 2.0

	# --- Ruhige Haltung ohne Ziel (Atmung, leichte Gewichtsverlagerung) -----------
	var calm: Array = [
		_key(0.0, S),
		_key(0.7, _mix(S, {
			"pel": Vector3(0.01, -0.055, 0.0), "torso": Vector3(0.06, -0.13, 0.01), "head": Vector3(0.0, 0.27, 0.0),
			"handL": Vector3(-0.26, 0.14, -0.27), "bladeL": Vector2(-0.28, 0.86), "handR": Vector3(0.37, 0.03, 0.06), "bladeR": Vector2(2.75, -0.82),
		})),
		_key(1.4, _mix(S, {
			"pel": Vector3(0.0, -0.042, 0.0), "torso": Vector3(0.04, -0.19, -0.01), "head": Vector3(0.0, 0.33, 0.0),
			"handL": Vector3(-0.27, 0.11, -0.26), "bladeL": Vector2(-0.36, 0.79), "handR": Vector3(0.36, 0.01, 0.07), "bladeR": Vector2(2.78, -0.88),
		})),
		_key(2.1, _mix(S, {
			"pel": Vector3(-0.01, -0.05, 0.0), "torso": Vector3(0.05, -0.15, 0.01), "head": Vector3(0.0, 0.29, 0.0),
			"handL": Vector3(-0.25, 0.13, -0.28), "bladeL": Vector2(-0.30, 0.84), "handR": Vector3(0.37, 0.02, 0.06), "bladeR": Vector2(2.73, -0.86),
		})),
		_key(2.8, S),
	]
	_clips["idle_calm"] = {"duration": 2.8, "loop": true, "timed": false, "idle": true, "keys": calm}

	# --- Kampfhaltung mit Ziel: tänzelnde Gewichtsverlagerung, Shoto kreist leicht ---
	var weave: Array = [
		_key(0.0, S),
		_key(0.3, _mix(S, {
			"pel": Vector3(0.035, -0.075, 0.0), "pel_rot": Vector3(0.03, -0.14, 0.03),
			"torso": Vector3(0.07, -0.06, 0.05), "head": Vector3(0.0, 0.10, 0.0),
			"handL": Vector3(-0.24, 0.16, -0.29), "bladeL": Vector2(-0.06, 0.94),
			"handR": Vector3(0.40, 0.05, 0.03), "bladeR": Vector2(2.70, -0.78),
		})),
		_key(0.6, _mix(S, {
			"pel": Vector3(-0.015, -0.05, 0.0), "pel_rot": Vector3(0.02, -0.28, -0.02),
			"torso": Vector3(0.04, -0.27, -0.04), "head": Vector3(0.0, 0.41, 0.0),
			"handL": Vector3(-0.28, 0.09, -0.25), "bladeL": Vector2(-0.60, 0.74),
			"handR": Vector3(0.35, 0.0, 0.08), "bladeR": Vector2(2.80, -0.90),
		})),
		_key(0.9, _mix(S, {
			"pel": Vector3(0.03, -0.075, 0.0), "pel_rot": Vector3(0.03, -0.14, 0.03),
			"torso": Vector3(0.07, -0.07, 0.05), "head": Vector3(0.0, 0.12, 0.0),
			"handL": Vector3(-0.22, 0.17, -0.30), "bladeL": Vector2(-0.42, 1.02),
			"handR": Vector3(0.39, 0.04, 0.04), "bladeR": Vector2(2.69, -0.77),
		})),
		_key(1.2, _mix(S, {
			"pel": Vector3(-0.01, -0.05, 0.0), "pel_rot": Vector3(0.02, -0.27, -0.02),
			"torso": Vector3(0.04, -0.26, -0.04), "head": Vector3(0.0, 0.40, 0.0),
			"handL": Vector3(-0.27, 0.08, -0.26), "bladeL": Vector2(-0.74, 0.68),
			"handR": Vector3(0.35, 0.0, 0.08), "bladeR": Vector2(2.82, -0.92),
		})),
		_key(1.8, _mix(S, {
			"pel": Vector3(0.0, -0.062, 0.0), "torso": Vector3(0.05, -0.18, 0.0), "head": Vector3(0.0, 0.32, 0.0),
		})),
		_key(2.4, S),
	]
	_clips["idle_combat"] = {"duration": 2.4, "loop": true, "timed": false, "idle": true, "keys": weave}

	# --- 1) Diagonalschlag rechts (Hauptklinge oben rechts -> unten links), Shoto sichert --
	var cross: Array = [
		_key(0.0, _mix(S, {
			"pel": Vector3(0.02, -0.11, -0.09), "pel_rot": Vector3(0.10, 0.18, 0.05),
			"torso": Vector3(0.14, 0.52, 0.10), "head": Vector3(-0.02, -0.38, 0.0),
			"footL": Vector3(-0.21, 0.10, -0.25), "footR": Vector3(0.23, 0.10, 0.18),
			"handR": Vector3(0.06, 0.18, -0.42), "bladeR": Vector2(-0.20, -0.25), "poleR": Vector3(0.9, -0.2, 0.3),
			"handL": Vector3(-0.34, 0.22, -0.12), "bladeL": Vector2(-2.5, 1.25), "poleL": Vector3(-0.7, -0.5, 0.4),
		})),
		_key(0.14, _mix(S, {
			"pel": Vector3(0.04, -0.125, -0.08), "pel_rot": Vector3(0.12, 0.34, 0.07),
			"torso": Vector3(0.12, 0.82, 0.12), "head": Vector3(-0.02, -0.70, 0.0),
			"footL": Vector3(-0.22, 0.20, -0.34), "footR": Vector3(0.24, 0.10, 0.20),
			"handR": Vector3(-0.03, 0.04, -0.33), "bladeR": Vector2(-0.75, -0.85),
			"handL": Vector3(-0.34, 0.22, -0.12), "bladeL": Vector2(-2.45, 1.15),
		})),
		_key(0.30, _mix(S, {
			"pel": Vector3(0.03, -0.10, -0.06), "pel_rot": Vector3(0.08, 0.20, 0.04),
			"torso": Vector3(0.09, 0.45, 0.06), "head": Vector3(0.0, -0.30, 0.0),
			"footL": Vector3(-0.22, 0.10, -0.36), "footR": Vector3(0.23, 0.10, 0.19),
			"handR": Vector3(0.16, 0.02, -0.22), "bladeR": Vector2(1.5, -0.90),
			"handL": Vector3(-0.26, 0.21, -0.18), "bladeL": Vector2(-0.6, 1.05),
		})),
		_key(0.42, _mix(S, {
			"pel": Vector3(0.01, -0.07, -0.03), "pel_rot": Vector3(0.04, 0.0, 0.01),
			"torso": Vector3(0.06, 0.10, 0.01), "head": Vector3(0.0, 0.06, 0.0),
			"footL": Vector3(-0.21, 0.20, -0.30), "footR": Vector3(0.23, 0.10, 0.18),
			"handR": Vector3(0.28, 0.02, -0.10), "bladeR": Vector2(2.2, -0.88),
			"handL": Vector3(-0.20, 0.21, -0.25), "bladeL": Vector2(-0.1, 1.0),
		})),
		_key(0.56, S),
	]
	_clips["cross_slash"] = {"duration": 0.56, "loop": false, "keys": cross}

	# --- 2) Shoto-Riposte links (horizontaler Schnitt vor dem Körper), Hauptklinge hinten --
	var riposte: Array = [
		_key(0.0, _mix(S, {
			"pel": Vector3(-0.02, -0.10, -0.09), "pel_rot": Vector3(0.08, -0.10, -0.04),
			"torso": Vector3(0.08, 0.30, 0.05), "head": Vector3(0.0, -0.20, 0.0),
			"footL": Vector3(-0.21, 0.10, -0.26), "footR": Vector3(0.23, 0.10, 0.18),
			"handL": Vector3(-0.06, 0.23, -0.42), "bladeL": Vector2(-0.85, 0.0), "poleL": Vector3(-0.9, -0.2, 0.2),
			"handR": Vector3(0.40, 0.02, 0.06), "bladeR": Vector2(2.6, -0.95), "poleR": Vector3(0.9, -0.3, 0.3),
		})),
		_key(0.15, _mix(S, {
			"pel": Vector3(0.01, -0.12, -0.08), "pel_rot": Vector3(0.09, 0.14, 0.02),
			"torso": Vector3(0.06, 0.68, 0.08), "head": Vector3(0.0, -0.55, 0.0),
			"footL": Vector3(-0.21, 0.10, -0.27), "footR": Vector3(0.25, 0.20, 0.24),
			"handL": Vector3(-0.30, 0.16, -0.16), "bladeL": Vector2(-1.85, 0.25),
			"handR": Vector3(0.42, 0.06, 0.02), "bladeR": Vector2(2.7, -0.8),
		})),
		_key(0.32, _mix(S, {
			"pel": Vector3(0.0, -0.08, -0.04), "pel_rot": Vector3(0.05, 0.02, 0.0),
			"torso": Vector3(0.05, 0.10, 0.02), "head": Vector3(0.0, 0.04, 0.0),
			"footL": Vector3(-0.21, 0.10, -0.24), "footR": Vector3(0.24, 0.10, 0.21),
			"handL": Vector3(-0.24, 0.18, -0.24), "bladeL": Vector2(-0.9, 0.9),
			"handR": Vector3(0.36, 0.0, 0.03), "bladeR": Vector2(2.75, -0.85),
		})),
		_key(0.42, _mix(S, {
			"pel": Vector3(0.0, -0.06, -0.02), "pel_rot": Vector3(0.03, -0.08, 0.0),
			"torso": Vector3(0.05, -0.06, 0.0), "head": Vector3(0.0, 0.20, 0.0),
			"footR": Vector3(0.235, 0.20, 0.19),
			"handL": Vector3(-0.18, 0.20, -0.29), "bladeL": Vector2(0.4, 1.0),
			"handR": Vector3(0.35, 0.0, 0.03), "bladeR": Vector2(2.75, -0.85),
		})),
		_key(0.56, S),
	]
	_clips["shoto_riposte"] = {"duration": 0.56, "loop": false, "keys": riposte}

	# --- 3) Obi-Ani-Drehung: Hauptklinge kreist zweimal senkrecht vor dem Körper,
	#         Oberkörper dreht mit, Shoto hält die Deckung vorn -------------------------
	var spin: Array = [
		_key(0.0, _mix(S, {
			"pel": Vector3(0.04, -0.10, -0.07), "pel_rot": Vector3(0.06, 0.10, 0.06),
			"torso": Vector3(0.10, 0.38, 0.10), "head": Vector3(0.0, -0.30, 0.0),
			"footL": Vector3(-0.21, 0.10, -0.26), "footR": Vector3(0.24, 0.10, 0.20),
			"handR": Vector3(0.30, 0.10, -0.36), "bladeR": Vector2(-0.25, -0.55), "poleR": Vector3(0.9, -0.3, 0.3),
			"handL": Vector3(-0.16, 0.16, -0.30), "bladeL": Vector2(-0.15, 1.15),
		})),
		_key(0.19, _mix(S, {
			"pel": Vector3(0.0, -0.07, -0.04), "pel_rot": Vector3(0.04, -0.14, 0.0),
			"torso": Vector3(0.06, -0.28, 0.0), "head": Vector3(0.0, 0.35, 0.0),
			"footL": Vector3(-0.21, 0.10, -0.22), "footR": Vector3(0.24, 0.10, 0.19),
			"handR": Vector3(0.40, 0.26, -0.24), "bladeR": Vector2(-0.30, -0.55 - TAU),
			"handL": Vector3(-0.20, 0.20, -0.28), "bladeL": Vector2(-0.05, 1.05),
		})),
		_key(0.38, _mix(S, {
			"pel": Vector3(0.05, -0.10, -0.07), "pel_rot": Vector3(0.06, 0.24, 0.06),
			"torso": Vector3(0.10, 0.46, 0.10), "head": Vector3(0.0, -0.36, 0.0),
			"footL": Vector3(-0.21, 0.10, -0.27), "footR": Vector3(0.24, 0.10, 0.20),
			"handR": Vector3(0.36, 0.08, -0.34), "bladeR": Vector2(-0.20, -0.55 - TAU2),
			"handL": Vector3(-0.14, 0.15, -0.31), "bladeL": Vector2(-0.20, 1.18),
		})),
		_key(0.58, _mix(S, {
			"pel": Vector3(0.01, -0.06, -0.01), "pel_rot": Vector3(0.03, -0.20, 0.0),
			"torso": Vector3(0.05, -0.14, 0.0), "head": Vector3(0.0, 0.28, 0.0),
			"handR": Vector3(0.35, 0.02, 0.03), "bladeR": Vector2(2.75, -0.85 - TAU2),
			"handL": Vector3(-0.16, 0.20, -0.30), "bladeL": Vector2(0.15, 0.98),
		})),
	]
	_clips["obi_spin_high"] = {"duration": 0.58, "loop": false, "keys": spin}

	# --- 4) Figure-8 mit beiden Klingen vor dem Oberkörper (versetzt, nicht gespiegelt) ---
	var fig: Array = []
	var steps := 8
	for i in steps + 1:
		var u := float(i) / float(steps)
		var phi := u * TAU
		var s2 := sin(2.0 * phi)
		var s1 := sin(phi)
		var c1 := cos(phi)
		var az_r := 0.85 * s2
		var el_r := 0.15 + 0.50 * s1
		var az_l := -0.80 * sin(2.0 * phi + PI * 0.5)
		var el_l := 0.45 + 0.45 * c1
		var pose := _mix(S, {
			"pel": Vector3(0.04 * s2, -0.075, -0.05), "pel_rot": Vector3(0.04, 0.10 * s2, 0.03 * s2),
			"torso": Vector3(0.06, 0.05 + 0.28 * s2, 0.06 * s2), "head": Vector3(0.0, 0.18 - 0.10 * s2, 0.0),
			"footL": Vector3(-0.21, 0.10, -0.23), "footR": Vector3(0.23, 0.10, 0.18),
			"handR": Vector3(0.24 + 0.10 * s2, 0.16 + 0.06 * s1, -0.36), "bladeR": Vector2(az_r, el_r),
			"handL": Vector3(-0.22 + 0.09 * sin(2.0 * phi + PI * 0.5), 0.22 + 0.05 * c1, -0.34), "bladeL": Vector2(az_l, el_l),
		})
		fig.append(_key(u * 0.56, pose))
	_clips["figure8_dual"] = {"duration": 0.56, "loop": false, "keys": fig}

	# --- 5) Aufsteigender Hieb nach Drehung hinter dem Rücken ---------------------------
	var behind: Array = [
		_key(0.0, _mix(S, {
			"pel": Vector3(0.02, -0.09, -0.07), "pel_rot": Vector3(0.08, -0.16, -0.04),
			"torso": Vector3(0.08, -0.42, -0.08), "head": Vector3(0.0, 0.42, 0.0),
			"footL": Vector3(-0.21, 0.10, -0.24), "footR": Vector3(0.23, 0.10, 0.18),
			"handR": Vector3(0.18, 0.28, -0.28), "bladeR": Vector2(0.35, 0.75), "poleR": Vector3(0.9, -0.2, 0.2),
			"handL": Vector3(-0.18, 0.12, -0.30), "bladeL": Vector2(-0.30, 0.60),
		})),
		_key(0.16, _mix(S, {
			"pel": Vector3(0.04, -0.10, -0.05), "pel_rot": Vector3(0.06, -0.30, -0.02),
			"torso": Vector3(0.06, -0.55, -0.06), "head": Vector3(0.0, 0.50, 0.0),
			"footL": Vector3(-0.21, 0.10, -0.24), "footR": Vector3(0.23, 0.10, 0.18),
			"handR": Vector3(0.42, 0.02, -0.12), "bladeR": Vector2(0.10, -0.55),
			"handL": Vector3(-0.16, 0.14, -0.32), "bladeL": Vector2(-0.20, 0.70),
		})),
		_key(0.34, _mix(S, {
			"pel": Vector3(0.0, -0.115, -0.02), "pel_rot": Vector3(0.02, -0.36, 0.04),
			"torso": Vector3(0.02, -0.70, 0.06), "head": Vector3(0.0, 0.55, 0.0),
			"footL": Vector3(-0.21, 0.10, -0.23), "footR": Vector3(0.23, 0.10, 0.18),
			"handR": Vector3(0.16, 0.02, 0.14), "bladeR": Vector2(2.6, -1.25), "poleR": Vector3(0.9, -0.2, 0.3),
			"handL": Vector3(-0.12, 0.22, -0.36), "bladeL": Vector2(-0.10, 1.0),
		})),
		_key(0.46, _mix(S, {
			"pel": Vector3(0.02, -0.075, -0.02), "pel_rot": Vector3(0.04, -0.26, 0.02),
			"torso": Vector3(0.05, -0.25, 0.02), "head": Vector3(0.0, 0.34, 0.0),
			"footL": Vector3(-0.21, 0.10, -0.22), "footR": Vector3(0.23, 0.10, 0.18),
			"handR": Vector3(0.40, 0.02, -0.04), "bladeR": Vector2(2.7, -0.95),
			"handL": Vector3(-0.15, 0.21, -0.31), "bladeL": Vector2(0.05, 0.95),
		})),
		_key(0.58, S),
	]
	_clips["behind_back"] = {"duration": 0.58, "loop": false, "keys": behind}

	# --- 6) Spezialangriff: beide Klingen wirbeln zeitversetzt, Körper tief in der Drehung --
	var twin: Array = [
		_key(0.0, _mix(S, {
			"pel": Vector3(0.02, -0.12, -0.10), "pel_rot": Vector3(0.10, 0.10, 0.06),
			"torso": Vector3(0.14, 0.34, 0.08), "head": Vector3(0.0, -0.26, 0.0),
			"footL": Vector3(-0.22, 0.10, -0.27), "footR": Vector3(0.24, 0.10, 0.20),
			"handR": Vector3(0.26, 0.10, -0.38), "bladeR": Vector2(-0.20, 0.10),
			"handL": Vector3(-0.22, 0.12, -0.34), "bladeL": Vector2(-0.45, -0.15),
		})),
		_key(0.18, _mix(S, {
			"pel": Vector3(0.05, -0.14, -0.09), "pel_rot": Vector3(0.10, 0.26, 0.08),
			"torso": Vector3(0.10, 0.62, 0.10), "head": Vector3(0.0, -0.52, 0.0),
			"footL": Vector3(-0.22, 0.10, -0.27), "footR": Vector3(0.24, 0.10, 0.20),
			"handR": Vector3(0.38, 0.24, -0.26), "bladeR": Vector2(-0.25, -0.10 - TAU),
			"handL": Vector3(-0.30, 0.16, -0.26), "bladeL": Vector2(-0.85, 0.35),
		})),
		_key(0.36, _mix(S, {
			"pel": Vector3(0.0, -0.13, -0.08), "pel_rot": Vector3(0.08, -0.10, -0.04),
			"torso": Vector3(0.08, -0.28, -0.06), "head": Vector3(0.0, 0.36, 0.0),
			"footL": Vector3(-0.22, 0.10, -0.26), "footR": Vector3(0.24, 0.10, 0.19),
			"handR": Vector3(0.32, 0.06, -0.36), "bladeR": Vector2(-0.10, -0.10 - TAU2),
			"handL": Vector3(-0.36, 0.22, -0.24), "bladeL": Vector2(-0.40, 0.35 - TAU),
		})),
		_key(0.54, _mix(S, {
			"pel": Vector3(0.03, -0.11, -0.08), "pel_rot": Vector3(0.08, 0.16, 0.04),
			"torso": Vector3(0.08, 0.22, 0.06), "head": Vector3(0.0, -0.20, 0.0),
			"footL": Vector3(-0.22, 0.10, -0.25), "footR": Vector3(0.24, 0.10, 0.19),
			"handR": Vector3(0.38, 0.05, -0.20), "bladeR": Vector2(1.6, -0.55 - TAU2),
			"handL": Vector3(-0.32, 0.10, -0.30), "bladeL": Vector2(-0.35, 0.35 - TAU2),
		})),
		_key(0.80, _mix(S, {
			"bladeR": Vector2(2.75, -0.85 - TAU2), "bladeL": Vector2(0.20, 0.95 - TAU2),
		})),
	]
	_clips["twin_special"] = {"duration": 0.80, "loop": false, "keys": twin}

	# --- Wurf rechts: Arm stößt vor, linke Shoto dreht zur Deckung weiter ----------------
	var throw_r: Array = [
		_key(0.0, _mix(S, {
			"pel": Vector3(0.03, -0.10, -0.09), "pel_rot": Vector3(0.10, 0.12, 0.04),
			"torso": Vector3(0.10, 0.42, 0.08), "head": Vector3(0.0, -0.30, 0.0),
			"footL": Vector3(-0.21, 0.10, -0.26), "footR": Vector3(0.24, 0.10, 0.20),
			"handR": Vector3(0.08, 0.22, -0.44), "bladeR": Vector2(0.05, 0.05), "poleR": Vector3(0.9, -0.2, 0.3),
			"handL": Vector3(-0.30, 0.18, -0.10), "bladeL": Vector2(-2.2, 1.1), "poleL": Vector3(-0.8, -0.4, 0.4),
		})),
		_key(0.18, _mix(S, {
			"pel": Vector3(0.03, -0.11, -0.07), "pel_rot": Vector3(0.08, 0.22, 0.04),
			"torso": Vector3(0.08, 0.62, 0.06), "head": Vector3(0.0, -0.46, 0.0),
			"footL": Vector3(-0.21, 0.10, -0.26), "footR": Vector3(0.24, 0.10, 0.20),
			"handR": Vector3(0.0, 0.12, -0.36), "bladeR": Vector2(0.05, 0.05),
			"handL": Vector3(-0.30, 0.26, -0.22), "bladeL": Vector2(0.20, 0.95 - TAU),
		})),
		_key(0.42, _mix(S, {
			"pel": Vector3(0.0, -0.06, -0.03), "pel_rot": Vector3(0.04, -0.10, 0.0),
			"torso": Vector3(0.06, -0.10, 0.0), "head": Vector3(0.0, 0.20, 0.0),
			"footL": Vector3(-0.21, 0.10, -0.22), "footR": Vector3(0.23, 0.10, 0.18),
			"handR": Vector3(0.28, 0.0, -0.10), "bladeR": Vector2(2.0, -0.8),
			"handL": Vector3(-0.26, 0.10, -0.30), "bladeL": Vector2(0.15, 0.95 - TAU2),
		})),
		_key(0.70, _mix(S, {
			"bladeL": Vector2(0.20, 0.95 - TAU2),
		})),
	]
	_clips["throw_r"] = {"duration": 0.70, "loop": false, "keys": throw_r}

	# --- Wurf links: Shoto stößt vor, Hauptklinge dreht zur Deckung weiter ----------------
	var throw_l: Array = [
		_key(0.0, _mix(S, {
			"pel": Vector3(-0.02, -0.10, -0.09), "pel_rot": Vector3(0.10, -0.10, -0.04),
			"torso": Vector3(0.10, -0.32, -0.06), "head": Vector3(0.0, 0.24, 0.0),
			"footL": Vector3(-0.21, 0.10, -0.26), "footR": Vector3(0.24, 0.10, 0.20),
			"handL": Vector3(-0.06, 0.22, -0.44), "bladeL": Vector2(-0.05, 0.10), "poleL": Vector3(-0.9, -0.3, 0.3),
			"handR": Vector3(0.38, 0.08, 0.06), "bladeR": Vector2(2.7, -0.85), "poleR": Vector3(0.9, -0.4, 0.3),
		})),
		_key(0.18, _mix(S, {
			"pel": Vector3(-0.02, -0.11, -0.07), "pel_rot": Vector3(0.08, -0.20, -0.04),
			"torso": Vector3(0.08, -0.52, -0.05), "head": Vector3(0.0, 0.42, 0.0),
			"footL": Vector3(-0.21, 0.10, -0.26), "footR": Vector3(0.24, 0.10, 0.20),
			"handL": Vector3(0.02, 0.12, -0.36), "bladeL": Vector2(-0.05, 0.10),
			"handR": Vector3(0.38, 0.26, -0.20), "bladeR": Vector2(-0.20, 0.95 - TAU),
		})),
		_key(0.42, _mix(S, {
			"pel": Vector3(0.0, -0.06, -0.03), "pel_rot": Vector3(0.04, -0.08, 0.0),
			"torso": Vector3(0.06, 0.05, 0.0), "head": Vector3(0.0, 0.16, 0.0),
			"footL": Vector3(-0.21, 0.10, -0.22), "footR": Vector3(0.23, 0.10, 0.18),
			"handL": Vector3(-0.24, 0.06, -0.16), "bladeL": Vector2(0.2, 0.8),
			"handR": Vector3(0.32, 0.08, -0.34), "bladeR": Vector2(-0.10, 0.95 - TAU2),
		})),
		_key(0.70, _mix(S, {
			"bladeR": Vector2(2.75, -0.85 - TAU2),
		})),
	]
	_clips["throw_l"] = {"duration": 0.70, "loop": false, "keys": throw_l}

	# --- 6) Doppelklingenwirbel (Spezialfähigkeit): beide Klingen kreisen versetzt (180°
	#         auseinander) auf einem flachen Ring um den Körper; Oberkörper, Hüfte und
	#         Standbein folgen der Drehung, der Kopf bleibt am Ziel. ----------------------
	var whirl: Array = []
	var whirl_steps := 16
	for i in whirl_steps + 1:
		var u := float(i) / float(whirl_steps)
		var phi := u * TAU
		var a := phi - 0.35
		var pose := _mix(S, {
			"pel": Vector3(0.02 * cos(phi), -0.10 + 0.025 * sin(2.0 * phi), -0.05),
			"pel_rot": Vector3(0.05, 0.16 * sin(phi + 0.4), 0.03 * cos(phi)),
			"torso": Vector3(0.10, 0.32 * sin(phi + 0.4), 0.06 * cos(phi)),
			"head": Vector3(0.0, -0.26 * sin(phi + 0.4), 0.0),
			"footL": Vector3(-0.23, 0.10, -0.22), "footR": Vector3(0.24, 0.11, 0.22),
			"handR": Vector3(0.10 + 0.31 * cos(a), 0.22 + 0.04 * sin(2.0 * phi), -0.25 + 0.22 * sin(a)),
			"bladeR": Vector2(1.05 + phi, 0.08),
			"poleR": Vector3(0.8, -0.5, 0.3),
		})
		whirl.append(_key(u * WHIRL_DURATION, pose, "linear"))
	_clips["whirl_dual"] = {"duration": WHIRL_DURATION, "loop": false, "keys": whirl}
	# Die linke Hand (Shoto) hat eine eigene Zeitleiste pro Bewegung: eigene Key-Zeiten,
	# eigenes Easing (schnelle "out"-Hiebe, "in"-Ausholen, weiches Nachführen) und eigene
	# Figuren (Reverse-Grip-Flinten, Iaido-Ziehen, Deckungstreppe, Bodenfeger, Fechter-
	# Stiche). Rechte Hand und Körper bleiben unverändert.
	_left_timelines()


func _lk(t: float, hand: Vector3, blade: Vector2, ease: String = "smooth", roll: float = 0.0) -> Dictionary:
	return {"t": t, "ease": ease, "h": hand, "b": blade, "r": roll}


## Wertet die linke Zeitleiste eines Clips aus und überschreibt Handziel, Klingenrichtung,
## Handrollung und Ellenbogen-Hinweis der linken Hand.
func _eval_left(keys: Array, t: float, out: Dictionary) -> void:
	var n := keys.size()
	if n == 0:
		return
	var k0: Dictionary = keys[0]
	var k1: Dictionary = keys[0]
	var w := 0.0
	if t >= float(keys[n - 1]["t"]):
		k0 = keys[n - 1]
		k1 = k0
	else:
		var i := 0
		while i < n - 2 and t > float(keys[i + 1]["t"]):
			i += 1
		k0 = keys[i]
		k1 = keys[i + 1]
		var span: float = maxf(float(k1["t"]) - float(k0["t"]), 0.0001)
		var u: float = clampf((t - float(k0["t"])) / span, 0.0, 1.0)
		w = _ease(u, str(k1.get("ease", "smooth")))
	var h0: Vector3 = k0.get("h", STANCE["handL"])
	var h1: Vector3 = k1.get("h", STANCE["handL"])
	var b0: Vector2 = k0.get("b", STANCE["bladeL"])
	var b1: Vector2 = k1.get("b", STANCE["bladeL"])
	out["handL"] = h0.lerp(h1, w)
	out["bladeL"] = b0.lerp(b1, w)
	out["rollL"] = lerpf(float(k0.get("r", 0.0)), float(k1.get("r", 0.0)), w)
	out["poleL"] = STANCE["poleL"]


## Neue linke Choreografie (Shoto). Jede Bewegung erzählt etwas anderes:
## - ruhig: Reverse-Grip tief an der linken Hüfte, Klinge zeigt nach hinten unten
## - Kampf: schnelle Reverse-Grip-Flinten nach vorn und zurück in den Griffwechsel
## - Diagonalschlag: Iaido-Ziehen aus dem Reverse-Grip in einen aufsteigenden Schnitt
## - Riposte: weiter Schnitt, Reverse-Grip-Fang an der Hüfte, Peitschen-Backhand
## - Obi-Ani: Deckungstreppe tief -> hoch -> Wirbel -> tief -> Haltung
## - Figure-8: flache liegende Acht vor der linken Hüfte, dann Flick nach oben
## - Hinter dem Rücken: Barriere-Deckung vorn, dann zwei scharfe Diagonalflicks
## - Spezial: Bodenfeger, zwei schnelle Seitenwirbel, Finisher nach vorn
## - Wurf rechts: hohe Deckung, weiter Räum-Schnitt, Reverse-Grip-Fang, Haltung
## - Wurf links: Stoß nach vorn, offener Ausschwung, locker zurück
func _left_timelines() -> void:
	var g_hand := Vector3(-0.26, 0.12, -0.27)
	var g_blade := Vector2(-0.32, 0.82)
	var TAU2 := TAU * 2.0

	_clips["idle_calm"]["left"] = [
		_lk(0.0, Vector3(-0.28, 0.08, -0.22), Vector2(-2.55, -0.95)),
		_lk(0.9, Vector3(-0.30, 0.10, -0.24), Vector2(-2.35, -0.85), "smooth", 0.35),
		_lk(1.7, Vector3(-0.27, 0.06, -0.21), Vector2(-2.70, -1.02)),
		_lk(2.8, Vector3(-0.28, 0.08, -0.22), Vector2(-2.55, -0.95)),
	]
	_clips["idle_combat"]["left"] = [
		_lk(0.0, Vector3(-0.28, 0.10, -0.24), Vector2(-2.45, -0.90)),
		_lk(0.22, Vector3(-0.24, 0.14, -0.32), Vector2(-0.85, 0.35), "out"),
		_lk(0.46, Vector3(-0.30, 0.06, -0.26), Vector2(-1.75, -1.05), "in"),
		_lk(0.78, Vector3(-0.34, 0.16, -0.28), Vector2(-1.15, 0.55), "out", 0.3),
		_lk(1.05, Vector3(-0.30, 0.08, -0.30), Vector2(-0.95, -0.35)),
		_lk(1.45, Vector3(-0.28, 0.08, -0.22), Vector2(-2.55, -0.95)),
		_lk(2.40, Vector3(-0.28, 0.10, -0.24), Vector2(-2.45, -0.90)),
	]
	_clips["cross_slash"]["left"] = [
		_lk(0.0, Vector3(-0.34, 0.04, 0.00), Vector2(-2.60, 0.65)),
		_lk(0.20, Vector3(-0.26, 0.22, -0.36), Vector2(-0.65, 0.85), "out"),
		_lk(0.36, Vector3(-0.20, 0.26, -0.28), Vector2(-0.35, 1.45)),
		_lk(0.56, g_hand, g_blade),
	]
	_clips["shoto_riposte"]["left"] = [
		_lk(0.0, Vector3(-0.04, 0.24, -0.43), Vector2(-0.70, 0.02)),
		_lk(0.13, Vector3(-0.36, 0.20, -0.12), Vector2(-2.35, 0.50), "out"),
		_lk(0.30, Vector3(-0.30, 0.05, -0.20), Vector2(-2.50, -0.95), "in"),
		_lk(0.44, Vector3(-0.24, 0.22, -0.38), Vector2(-0.62, 0.52), "out"),
		_lk(0.56, g_hand, g_blade),
	]
	_clips["obi_spin_high"]["left"] = [
		_lk(0.0, Vector3(-0.28, 0.02, -0.34), Vector2(-0.50, -0.35)),
		_lk(0.18, Vector3(-0.40, 0.26, -0.22), Vector2(0.15, 1.15), "out"),
		_lk(0.36, Vector3(-0.40, 0.24, -0.24), Vector2(0.15, 1.15 - TAU), "smooth", 0.5),
		_lk(0.48, Vector3(-0.30, 0.06, -0.34), Vector2(-0.60, -0.25 - TAU), "out"),
		_lk(0.58, g_hand, Vector2(-0.32, 0.82 - TAU)),
	]
	var fig: Array = []
	for i in 8:
		var phi := float(i) / 8.0 * TAU
		fig.append(_lk(float(i) * 0.07,
			Vector3(-0.30 + 0.08 * sin(phi), 0.12 + 0.07 * sin(2.0 * phi), -0.31 - 0.03 * cos(2.0 * phi)),
			Vector2(-0.55 + 0.85 * sin(phi), -0.25 + 0.45 * sin(2.0 * phi)),
			"linear", sin(phi) * 0.8))
	fig.append(_lk(0.56, g_hand, g_blade, "out"))
	_clips["figure8_dual"]["left"] = fig
	_clips["behind_back"]["left"] = [
		_lk(0.0, Vector3(-0.24, 0.10, -0.36), Vector2(-0.40, -0.10)),
		_lk(0.14, Vector3(-0.26, 0.24, -0.34), Vector2(-0.15, 1.15), "out"),
		_lk(0.30, Vector3(-0.14, 0.10, -0.38), Vector2(0.35, -0.55), "out"),
		_lk(0.44, Vector3(-0.20, 0.24, -0.32), Vector2(-0.95, 0.75), "out"),
		_lk(0.58, g_hand, g_blade),
	]
	_clips["twin_special"]["left"] = [
		_lk(0.0, Vector3(-0.20, 0.06, -0.40), Vector2(-0.45, -0.25)),
		_lk(0.16, Vector3(-0.10, 0.04, -0.40), Vector2(0.75, -0.55), "out"),
		_lk(0.34, Vector3(-0.40, 0.24, -0.22), Vector2(0.15, 0.90), "in"),
		_lk(0.50, Vector3(-0.40, 0.24, -0.24), Vector2(0.15, 0.90 - TAU)),
		_lk(0.66, Vector3(-0.40, 0.16, -0.26), Vector2(0.10, 0.90 - TAU2)),
		_lk(0.80, Vector3(-0.24, 0.20, -0.34), Vector2(-0.50, 0.82 - TAU2), "out"),
	]
	_clips["throw_r"]["left"] = [
		_lk(0.0, Vector3(-0.34, 0.24, -0.20), Vector2(-1.75, 1.15)),
		_lk(0.16, Vector3(-0.30, 0.30, -0.24), Vector2(-1.15, 1.45), "out"),
		_lk(0.38, Vector3(-0.16, 0.16, -0.36), Vector2(0.20, 0.25), "out"),
		_lk(0.56, Vector3(-0.32, 0.06, -0.14), Vector2(-2.45, -0.85), "in"),
		_lk(0.70, g_hand, g_blade),
	]
	var whirl_l: Array = []
	for i in 17:
		var phi := float(i) / 16.0 * TAU
		var aL := phi + PI + 0.35
		whirl_l.append(_lk(float(i) / 16.0 * WHIRL_DURATION,
			Vector3(-0.10 + 0.31 * cos(aL), 0.24 + 0.04 * sin(2.0 * phi), -0.25 + 0.22 * sin(aL)),
			Vector2(-1.05 + phi, 0.10), "linear"))
	_clips["whirl_dual"]["left"] = whirl_l
	_clips["throw_l"]["left"] = [
		_lk(0.0, Vector3(-0.06, 0.24, -0.44), Vector2(-0.08, 0.12)),
		_lk(0.16, Vector3(-0.16, 0.10, -0.36), Vector2(-0.30, 0.00), "out"),
		_lk(0.36, Vector3(-0.38, 0.18, -0.14), Vector2(-1.45, 0.30)),
		_lk(0.70, g_hand, g_blade),
	]
