class_name CharacterAnim
extends RefCounted
## Prozedurale Animationen für die CharacterRig-Figuren (Klone, Anakin).
## Posen sind als Wörterbuch Knochen → lokale Euler-Winkel beschrieben und werden
## über _commit() ins Rig geschrieben. Dadurch lassen sich Haltungen weich mischen
## und Angriffe als Kette aus Windup, Schlag und Nachschwung abspielen.
##
## Achsen im Modellraum (Figur schaut -Z, oben +Y, rechts +X):
##   +X schwingt ein hängendes Glied nach vorn (Ellbogen beugt positiv),
##   +Z hebt den rechten Arm nach außen ( links: senkt/öffnet nach außen).

## Lichtschwertgriff im Handknochen-Raum: Klinge (+Y im Holder) zeigt entlang der
## Unterarm-Verlängerung (Hand -Y), leicht nach vorn versetzt.
const SABRE_GRIP := Transform3D(Basis(Vector3(1.0, 0.0, 0.0), PI), Vector3(0.0, -0.085, -0.025))


static func _commit(rig: CharacterRig, pose: Dictionary) -> void:
	for i in rig.count:
		rig.rots[i] = Vector3.ZERO
	for key in pose:
		var idx: int = int(rig.bone_ids.get(key, -1))
		if idx >= 0:
			rig.rots[idx] = pose[key]


static func _blend(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var out := a.duplicate()
	if w <= 0.0:
		return out
	if w >= 1.0:
		return b.duplicate()
	for k in b:
		var va: Vector3 = a.get(k, Vector3.ZERO)
		out[k] = va.lerp(b[k], w)
	return out


static func _mix(a: Dictionary, b: Dictionary, c: Dictionary, w_ab: float, w_bc: float) -> Dictionary:
	# Kette a → b → c: erst a→b mit w_ab, dann weiter Richtung c mit w_bc.
	var out := _blend(a, b, w_ab)
	if w_bc > 0.0:
		for k in c:
			var vb: Vector3 = b.get(k, Vector3.ZERO)
			var vo: Vector3 = out.get(k, vb)
			out[k] = vo.lerp(c[k], w_bc)
	return out


static func _v(rx: float, ry: float = 0.0, rz: float = 0.0) -> Vector3:
	return Vector3(rx, ry, rz)


# =====================================================================================
#  KLONKRIEGER – Zielhaltung (Waffe im Anschlag), Kopfscan, Stützhand, Rückstoß
# =====================================================================================

## Schneller Pfad ohne Wörterbuch-Neubau: schreibt die Klon-Pose direkt über gecachte
## Knochen-Indizes in das Rig. Ergebnis identisch zur Wörterbuch-Fassung.
static func _clone_ids(rig: CharacterRig) -> PackedInt32Array:
	var cached: Variant = rig.pose_cache.get("clone")
	if cached != null:
		return cached as PackedInt32Array
	var names: Array[String] = ["pelvis", "spine", "chest", "neck", "head", "clav_r", "clav_l", "thigh_l", "shin_l", "foot_l", "thigh_r", "shin_r", "foot_r", "uarm_r", "farm_r", "hand_r", "uarm_l", "farm_l", "hand_l"]
	var ids := PackedInt32Array()
	ids.resize(names.size())
	for i in names.size():
		ids[i] = int(rig.bone_ids.get(names[i], -1))
	rig.pose_cache["clone"] = ids
	return ids


static func clone_pose(rig: CharacterRig, heavy: bool, t: float, engaged: bool, blend: float, recoil: float, variant: int) -> void:
	# Waffenarm bleibt exakt in der Anschlaghaltung (der Blaster sitzt fest im Anschlag;
	# so bleibt die Mündung ruhig und der Rückstoß exakt reproduzierbar).
	var ids := _clone_ids(rig)
	var count := rig.count
	var rots := rig.rots
	for i in count:
		rots[i] = Vector3.ZERO
	var spine: Vector3
	var chest: Vector3
	var neck := Vector3(-0.05, 0.04, 0.0)
	var head := Vector3(0.03, 0.10, 0.0)
	var clav_r := Vector3(0.0, 0.0, 0.06)
	var clav_l := Vector3(0.0, 0.0, -0.04)
	var thigh_l: Vector3
	var shin_l: Vector3
	var foot_l: Vector3
	var thigh_r: Vector3
	var shin_r: Vector3
	var foot_r: Vector3
	var uarm_r: Vector3
	var farm_r: Vector3
	var hand_r: Vector3
	var uarm_l: Vector3
	var farm_l: Vector3
	var hand_l: Vector3
	if heavy:
		# Schwerer Werfer: breitere, tiefere Standfläche und gedrehter Oberkörper (Waffe rechts)
		spine = Vector3(0.07, 0.10, 0.0)
		chest = Vector3(0.05, -0.16, 0.0)
		thigh_l = Vector3(0.24, 0.0, -0.14)
		shin_l = Vector3(-0.30, 0.0, 0.0)
		foot_l = Vector3(0.06, 0.0, 0.14)
		thigh_r = Vector3(-0.16, 0.0, 0.16)
		shin_r = Vector3(-0.14, 0.0, 0.0)
		foot_r = Vector3(0.0, 0.0, -0.14)
		# Rechter Arm am Abzug, linke Hand stützt das schwere Rohr von unten
		uarm_r = Vector3(0.62, 0.0, 0.30)
		farm_r = Vector3(1.72, 0.0, -0.42)
		hand_r = Vector3(0.10, 0.0, -0.10)
		uarm_l = Vector3(0.86, 0.0, 0.30)
		farm_l = Vector3(0.78, 0.0, 0.62)
		hand_l = Vector3(-0.20, 0.0, 0.25)
	else:
		# Standard-Blaster: Schulterblatt an der Schulter, linke Hand am Vorderschaft
		spine = Vector3(0.04, 0.0, 0.0)
		chest = Vector3(0.03, -0.10, 0.0)
		thigh_l = Vector3(0.14, 0.0, -0.06)
		shin_l = Vector3(-0.16, 0.0, 0.0)
		foot_l = Vector3(0.02, 0.0, 0.06)
		thigh_r = Vector3(-0.10, 0.0, 0.10)
		shin_r = Vector3(-0.08, 0.0, 0.0)
		foot_r = Vector3(-0.05, 0.0, -0.08)
		uarm_r = Vector3(0.38, 0.0, 0.20)
		farm_r = Vector3(2.00, 0.0, -0.42)
		hand_r = Vector3(0.15, 0.0, -0.05)
		uarm_l = Vector3(1.15, 0.0, 0.30)
		farm_l = Vector3(0.37, 0.0, 0.47)
		hand_l = Vector3(-0.10, 0.0, 0.20)
	# Rückstoß: Schulter/Unterarm federn minimal mit (die Waffe selbst führt TowerVisual)
	if recoil > 0.0:
		var b := 1.0 if heavy else 0.62
		uarm_r += Vector3(-0.055 * recoil * b, 0.0, 0.02 * recoil * b)
		farm_r += Vector3(0.09 * recoil * b, 0.0, 0.0)
		spine += Vector3(-0.035 * recoil * b, 0.0, 0.0)
		head += Vector3(-0.03 * recoil * b, 0.0, 0.0)
	# Aufmerksamkeitswechsel: Kopf scannt in Bereitschaft, ruhig bei Zielerfassung
	var scan := sin(t * 0.85 + float(variant) * 1.7) * 0.16 + sin(t * 0.37 + 0.6) * 0.06
	head += Vector3(0.03 * sin(t * 0.6) * (1.0 - blend), scan * (1.0 - blend), 0.0)
	# Stützhand: kleiner Griff-/Atemimpuls, wenn kein Ziel anvisiert ist
	uarm_l += Vector3(0.012 * sin(t * 1.4) * (1.0 - blend), 0.0, 0.0)
	if ids[0] >= 0:
		rots[ids[0]] = Vector3.ZERO
	if ids[1] >= 0:
		rots[ids[1]] = spine
	if ids[2] >= 0:
		rots[ids[2]] = chest
	if ids[3] >= 0:
		rots[ids[3]] = neck
	if ids[4] >= 0:
		rots[ids[4]] = head
	if ids[5] >= 0:
		rots[ids[5]] = clav_r
	if ids[6] >= 0:
		rots[ids[6]] = clav_l
	if ids[7] >= 0:
		rots[ids[7]] = thigh_l
	if ids[8] >= 0:
		rots[ids[8]] = shin_l
	if ids[9] >= 0:
		rots[ids[9]] = foot_l
	if ids[10] >= 0:
		rots[ids[10]] = thigh_r
	if ids[11] >= 0:
		rots[ids[11]] = shin_r
	if ids[12] >= 0:
		rots[ids[12]] = foot_r
	if ids[13] >= 0:
		rots[ids[13]] = uarm_r
	if ids[14] >= 0:
		rots[ids[14]] = farm_r
	if ids[15] >= 0:
		rots[ids[15]] = hand_r
	if ids[16] >= 0:
		rots[ids[16]] = uarm_l
	if ids[17] >= 0:
		rots[ids[17]] = farm_l
	if ids[18] >= 0:
		rots[ids[18]] = hand_l
	if ids[0] >= 0:
		rig.offsets[ids[0]] = Vector3(0.0, 0.006 * sin(t * 1.3) * (0.3 + 0.7 * blend), 0.0)


# =====================================================================================
#  ANAKIN – Haltung, Angriffe, Wurf, Trefferfeedback
# =====================================================================================

const ANAKIN_RELAXED := {
	"pelvis": Vector3.ZERO,
	"spine": Vector3(0.03, -0.12, 0.0),
	"chest": Vector3(0.02, -0.10, 0.0),
	"neck": Vector3(0.0, 0.14, 0.0),
	"head": Vector3(0.02, 0.16, 0.0),
	"clav_r": Vector3(0.0, 0.0, 0.04),
	"clav_l": Vector3(0.0, 0.0, -0.04),
	"thigh_l": Vector3(0.10, 0.0, -0.08),
	"shin_l": Vector3(-0.14, 0.0, 0.0),
	"foot_l": Vector3(0.04, 0.0, 0.08),
	"thigh_r": Vector3(-0.06, 0.0, 0.12),
	"shin_r": Vector3(-0.10, 0.0, 0.0),
	"foot_r": Vector3(0.04, 0.0, -0.10),
	# Rechter Arm hält das Lichtschwert schräg nach vorn (Klinge zeigt nach vorn unten,
	# ohne den Boden zu berühren), linke Hand locker
	"uarm_r": Vector3(0.30, 0.0, 0.30),
	"farm_r": Vector3(1.16, 0.0, -0.20),
	"hand_r": Vector3(-0.16, 0.0, 0.10),
	"uarm_l": Vector3(0.12, 0.0, -0.12),
	"farm_l": Vector3(0.34, 0.0, -0.06),
	"hand_l": Vector3(0.0, 0.0, 0.0),
	"cape_l": Vector3(0.02, 0.0, 0.0),
	"cape_r": Vector3(0.02, 0.0, 0.0),
}

## Kampfhaltung (Ziel erfasst): Lichtschwert schräg vor dem Körper, linke Hand offen vor.
const ANAKIN_GUARD := {
	"pelvis": Vector3.ZERO,
	"spine": Vector3(0.10, -0.24, 0.0),
	"chest": Vector3(0.06, -0.18, 0.0),
	"neck": Vector3(-0.04, 0.22, 0.0),
	"head": Vector3(0.0, 0.22, 0.0),
	"clav_r": Vector3(0.0, 0.0, 0.10),
	"clav_l": Vector3(0.0, 0.0, -0.08),
	"thigh_l": Vector3(0.26, 0.0, -0.10),
	"shin_l": Vector3(-0.34, 0.0, 0.0),
	"foot_l": Vector3(0.06, 0.0, 0.10),
	"thigh_r": Vector3(-0.18, 0.0, 0.16),
	"shin_r": Vector3(-0.20, 0.0, 0.0),
	"foot_r": Vector3(0.10, 0.0, -0.14),
	# Schwertarm erhoben: Klinge zeigt schräg nach oben vorn
	"uarm_r": Vector3(0.72, 0.10, 0.42),
	"farm_r": Vector3(1.38, 0.0, -0.34),
	"hand_r": Vector3(-0.42, 0.0, 0.08),
	# Linke Hand hält Balance / zielt auf den Gegner
	"uarm_l": Vector3(0.62, -0.15, -0.34),
	"farm_l": Vector3(0.80, 0.0, -0.22),
	"hand_l": Vector3(-0.30, 0.0, -0.20),
	"cape_l": Vector3(0.03, 0.0, 0.0),
	"cape_r": Vector3(0.03, 0.0, 0.0),
}

### Hieb 1: Diagonaler Überkopfschlag von rechts oben nach links unten.
const ANAKIN_HIT1_WINDUP := {
	"spine": Vector3(-0.06, -0.46, 0.0),
	"chest": Vector3(-0.08, -0.30, 0.0),
	"neck": Vector3(0.04, 0.40, 0.0),
	"head": Vector3(0.06, 0.42, 0.0),
	"thigh_l": Vector3(0.20, 0.0, -0.10),
	"shin_l": Vector3(-0.24, 0.0, 0.0),
	"thigh_r": Vector3(-0.12, 0.0, 0.16),
	"shin_r": Vector3(-0.16, 0.0, 0.0),
	"uarm_r": Vector3(-1.95, 0.10, 0.60),
	"farm_r": Vector3(1.25, 0.0, -0.25),
	"hand_r": Vector3(0.15, 0.0, 0.0),
	"uarm_l": Vector3(0.90, -0.20, -0.45),
	"farm_l": Vector3(0.70, 0.0, -0.20),
	"hand_l": Vector3(-0.2, 0.0, -0.2),
	"cape_l": Vector3(0.10, 0.0, -0.04),
	"cape_r": Vector3(0.08, 0.0, 0.0),
}
const ANAKIN_HIT1_STRIKE := {
	"spine": Vector3(0.24, 0.26, 0.0),
	"chest": Vector3(0.18, 0.24, 0.0),
	"neck": Vector3(-0.10, -0.28, 0.0),
	"head": Vector3(-0.14, -0.24, 0.0),
	"thigh_l": Vector3(0.42, 0.0, -0.10),
	"shin_l": Vector3(-0.55, 0.0, 0.0),
	"foot_l": Vector3(0.11, 0.0, 0.10),
	"thigh_r": Vector3(-0.26, 0.0, 0.16),
	"shin_r": Vector3(-0.16, 0.0, 0.0),
	"foot_r": Vector3(0.12, 0.0, -0.14),
	"uarm_r": Vector3(1.28, 0.30, -0.36),
	"farm_r": Vector3(0.62, 0.0, -0.12),
	"hand_r": Vector3(-0.52, 0.0, -0.08),
	"uarm_l": Vector3(-0.30, 0.0, -0.42),
	"farm_l": Vector3(0.55, 0.0, -0.20),
	"hand_l": Vector3(0.0, 0.0, 0.0),
	"cape_l": Vector3(0.22, 0.0, -0.06),
	"cape_r": Vector3(0.20, 0.0, 0.04),
}
const ANAKIN_HIT1_FOLLOW := {
	"spine": Vector3(0.18, 0.34, 0.0),
	"chest": Vector3(0.14, 0.26, 0.0),
	"neck": Vector3(-0.06, -0.32, 0.0),
	"head": Vector3(-0.08, -0.28, 0.0),
	"thigh_l": Vector3(0.34, 0.0, -0.10),
	"shin_l": Vector3(-0.42, 0.0, 0.0),
	"foot_l": Vector3(0.08, 0.0, 0.10),
	"thigh_r": Vector3(-0.20, 0.0, 0.16),
	"shin_r": Vector3(-0.16, 0.0, 0.0),
	"foot_r": Vector3(0.08, 0.0, -0.14),
	"uarm_r": Vector3(0.92, 0.42, -0.62),
	"farm_r": Vector3(0.82, 0.0, -0.08),
	"hand_r": Vector3(-0.40, 0.0, -0.10),
	"uarm_l": Vector3(-0.10, 0.0, -0.46),
	"farm_l": Vector3(0.48, 0.0, -0.20),
	"hand_l": Vector3(0.0, 0.0, 0.0),
	"cape_l": Vector3(0.12, 0.0, -0.04),
	"cape_r": Vector3(0.10, 0.0, 0.02),
}

### Hieb 2: Waagerechter Rückhandhieb von links nach rechts mit Oberkörperdrehung.
const ANAKIN_HIT2_WINDUP := {
	"spine": Vector3(0.10, 0.44, 0.0),
	"chest": Vector3(0.08, 0.36, 0.0),
	"neck": Vector3(-0.02, -0.42, 0.0),
	"head": Vector3(-0.02, -0.40, 0.0),
	"thigh_l": Vector3(0.28, 0.0, -0.10),
	"shin_l": Vector3(-0.36, 0.0, 0.0),
	"thigh_r": Vector3(-0.18, 0.0, 0.16),
	"shin_r": Vector3(-0.18, 0.0, 0.0),
	"uarm_r": Vector3(0.88, 0.30, -0.72),
	"farm_r": Vector3(1.58, 0.0, -0.10),
	"hand_r": Vector3(-0.55, 0.0, -0.25),
	"uarm_l": Vector3(0.20, 0.0, -0.50),
	"farm_l": Vector3(0.95, 0.0, -0.25),
	"hand_l": Vector3(-0.1, 0.0, -0.1),
	"cape_l": Vector3(0.10, 0.0, -0.04),
	"cape_r": Vector3(0.08, 0.0, 0.0),
}
const ANAKIN_HIT2_STRIKE := {
	"spine": Vector3(0.12, -0.50, 0.0),
	"chest": Vector3(0.10, -0.36, 0.0),
	"neck": Vector3(-0.02, 0.46, 0.0),
	"head": Vector3(-0.02, 0.44, 0.0),
	"thigh_l": Vector3(0.30, 0.0, -0.10),
	"shin_l": Vector3(-0.38, 0.0, 0.0),
	"thigh_r": Vector3(-0.20, 0.0, 0.16),
	"shin_r": Vector3(-0.18, 0.0, 0.0),
	"uarm_r": Vector3(1.02, -0.25, 0.62),
	"farm_r": Vector3(0.95, 0.0, -0.20),
	"hand_r": Vector3(-0.25, 0.0, 0.30),
	"uarm_l": Vector3(-0.42, 0.0, -0.55),
	"farm_l": Vector3(0.60, 0.0, -0.25),
	"hand_l": Vector3(0.0, 0.0, 0.0),
	"cape_l": Vector3(0.20, 0.0, -0.10),
	"cape_r": Vector3(0.18, 0.0, 0.08),
}
const ANAKIN_HIT2_FOLLOW := {
	"spine": Vector3(0.10, -0.56, 0.0),
	"chest": Vector3(0.08, -0.38, 0.0),
	"neck": Vector3(0.0, 0.50, 0.0),
	"head": Vector3(0.0, 0.46, 0.0),
	"thigh_l": Vector3(0.26, 0.0, -0.10),
	"shin_l": Vector3(-0.34, 0.0, 0.0),
	"thigh_r": Vector3(-0.18, 0.0, 0.16),
	"shin_r": Vector3(-0.18, 0.0, 0.0),
	"uarm_r": Vector3(0.92, -0.35, 0.78),
	"farm_r": Vector3(0.72, 0.0, -0.20),
	"hand_r": Vector3(-0.15, 0.0, 0.32),
	"uarm_l": Vector3(-0.25, 0.0, -0.50),
	"farm_l": Vector3(0.52, 0.0, -0.25),
	"hand_l": Vector3(0.0, 0.0, 0.0),
	"cape_l": Vector3(0.10, 0.0, -0.06),
	"cape_r": Vector3(0.08, 0.0, 0.04),
}

### Hieb 3: Ausfallschritt mit geradem Stich nach vorn.
const ANAKIN_HIT3_WINDUP := {
	"spine": Vector3(0.12, -0.34, 0.0),
	"chest": Vector3(0.08, -0.28, 0.0),
	"neck": Vector3(-0.02, 0.34, 0.0),
	"head": Vector3(0.0, 0.32, 0.0),
	"thigh_l": Vector3(0.16, 0.0, -0.10),
	"shin_l": Vector3(-0.36, 0.0, 0.0),
	"foot_l": Vector3(0.14, 0.0, 0.10),
	"thigh_r": Vector3(-0.10, 0.0, 0.16),
	"shin_r": Vector3(-0.24, 0.0, 0.0),
	"foot_r": Vector3(0.10, 0.0, -0.14),
	"uarm_r": Vector3(0.40, 0.10, 0.36),
	"farm_r": Vector3(1.95, 0.0, -0.30),
	"hand_r": Vector3(-0.05, 0.0, -0.10),
	"uarm_l": Vector3(0.95, -0.20, -0.40),
	"farm_l": Vector3(0.85, 0.0, -0.25),
	"hand_l": Vector3(-0.3, 0.0, -0.15),
	"cape_l": Vector3(0.06, 0.0, 0.0),
	"cape_r": Vector3(0.06, 0.0, 0.0),
}
const ANAKIN_HIT3_STRIKE := {
	"spine": Vector3(0.34, 0.26, 0.0),
	"chest": Vector3(0.22, 0.22, 0.0),
	"neck": Vector3(-0.14, -0.28, 0.0),
	"head": Vector3(-0.16, -0.24, 0.0),
	"thigh_l": Vector3(0.66, 0.0, -0.10),
	"shin_l": Vector3(-0.82, 0.0, 0.0),
	"foot_l": Vector3(0.18, 0.0, 0.10),
	"thigh_r": Vector3(-0.34, 0.0, 0.16),
	"shin_r": Vector3(-0.10, 0.0, 0.0),
	"foot_r": Vector3(0.22, 0.0, -0.14),
	"uarm_r": Vector3(1.48, 0.10, 0.10),
	"farm_r": Vector3(0.12, 0.0, -0.06),
	"hand_r": Vector3(-0.10, 0.0, 0.0),
	"uarm_l": Vector3(-0.55, 0.0, -0.55),
	"farm_l": Vector3(0.70, 0.0, -0.25),
	"hand_l": Vector3(0.0, 0.0, 0.0),
	"cape_l": Vector3(0.30, 0.0, -0.05),
	"cape_r": Vector3(0.28, 0.0, 0.05),
}
const ANAKIN_HIT3_FOLLOW := {
	"spine": Vector3(0.28, 0.22, 0.0),
	"chest": Vector3(0.18, 0.18, 0.0),
	"neck": Vector3(-0.10, -0.22, 0.0),
	"head": Vector3(-0.12, -0.20, 0.0),
	"thigh_l": Vector3(0.56, 0.0, -0.10),
	"shin_l": Vector3(-0.70, 0.0, 0.0),
	"foot_l": Vector3(0.14, 0.0, 0.10),
	"thigh_r": Vector3(-0.28, 0.0, 0.16),
	"shin_r": Vector3(-0.12, 0.0, 0.0),
	"foot_r": Vector3(0.18, 0.0, -0.14),
	"uarm_r": Vector3(1.25, 0.10, 0.16),
	"farm_r": Vector3(0.38, 0.0, -0.10),
	"hand_r": Vector3(-0.12, 0.0, 0.0),
	"uarm_l": Vector3(-0.35, 0.0, -0.52),
	"farm_l": Vector3(0.55, 0.0, -0.25),
	"hand_l": Vector3(0.0, 0.0, 0.0),
	"cape_l": Vector3(0.18, 0.0, -0.04),
	"cape_r": Vector3(0.16, 0.0, 0.04),
}

### Wurf (ab Stufe 2): Arm holt aus und stößt nach vorn, linke Hand stützt (Machtstoß).
const ANAKIN_THROW_WINDUP := {
	"spine": Vector3(-0.08, -0.44, 0.0),
	"chest": Vector3(-0.06, -0.30, 0.0),
	"neck": Vector3(0.04, 0.38, 0.0),
	"head": Vector3(0.04, 0.36, 0.0),
	"thigh_l": Vector3(0.20, 0.0, -0.10),
	"shin_l": Vector3(-0.26, 0.0, 0.0),
	"thigh_r": Vector3(-0.12, 0.0, 0.16),
	"shin_r": Vector3(-0.18, 0.0, 0.0),
	"uarm_r": Vector3(-0.85, 0.10, 0.58),
	"farm_r": Vector3(1.55, 0.0, -0.20),
	"hand_r": Vector3(0.10, 0.0, 0.0),
	"uarm_l": Vector3(0.45, -0.20, -0.55),
	"farm_l": Vector3(0.65, 0.0, -0.20),
	"hand_l": Vector3(-0.2, 0.0, -0.2),
	"cape_l": Vector3(0.10, 0.0, -0.04),
	"cape_r": Vector3(0.08, 0.0, 0.0),
}
const ANAKIN_THROW_STRIKE := {
	"spine": Vector3(0.24, 0.30, 0.0),
	"chest": Vector3(0.16, 0.26, 0.0),
	"neck": Vector3(-0.10, -0.30, 0.0),
	"head": Vector3(-0.12, -0.26, 0.0),
	"thigh_l": Vector3(0.46, 0.0, -0.10),
	"shin_l": Vector3(-0.58, 0.0, 0.0),
	"foot_l": Vector3(0.12, 0.0, 0.10),
	"thigh_r": Vector3(-0.26, 0.0, 0.16),
	"shin_r": Vector3(-0.12, 0.0, 0.0),
	"foot_r": Vector3(0.16, 0.0, -0.14),
	"uarm_r": Vector3(1.52, 0.20, 0.06),
	"farm_r": Vector3(0.10, 0.0, 0.0),
	"hand_r": Vector3(-0.05, 0.0, 0.0),
	"uarm_l": Vector3(0.95, -0.10, -0.60),
	"farm_l": Vector3(0.22, 0.0, -0.15),
	"hand_l": Vector3(-0.45, 0.0, -0.15),
	"cape_l": Vector3(0.26, 0.0, -0.05),
	"cape_r": Vector3(0.24, 0.0, 0.05),
}
const ANAKIN_THROW_FOLLOW := {
	"spine": Vector3(0.18, 0.24, 0.0),
	"chest": Vector3(0.12, 0.20, 0.0),
	"neck": Vector3(-0.06, -0.24, 0.0),
	"head": Vector3(-0.08, -0.20, 0.0),
	"thigh_l": Vector3(0.36, 0.0, -0.10),
	"shin_l": Vector3(-0.46, 0.0, 0.0),
	"foot_l": Vector3(0.10, 0.0, 0.10),
	"thigh_r": Vector3(-0.20, 0.0, 0.16),
	"shin_r": Vector3(-0.14, 0.0, 0.0),
	"foot_r": Vector3(0.12, 0.0, -0.14),
	"uarm_r": Vector3(1.30, 0.15, 0.12),
	"farm_r": Vector3(0.32, 0.0, -0.06),
	"hand_r": Vector3(-0.10, 0.0, 0.0),
	"uarm_l": Vector3(0.78, -0.10, -0.52),
	"farm_l": Vector3(0.40, 0.0, -0.18),
	"hand_l": Vector3(-0.3, 0.0, -0.15),
	"cape_l": Vector3(0.14, 0.0, -0.04),
	"cape_r": Vector3(0.12, 0.0, 0.04),
}


### Machtstoß (Spezialfähigkeit): linke Hand zieht an der Schulter zurück, dann stößt
### die offene Hand nach vorn, während der Körper in eine breite Angriffsstellung federt.
const ANAKIN_PUSH_WINDUP := {
	"spine": Vector3(-0.10, 0.34, 0.0),
	"chest": Vector3(-0.08, 0.26, 0.0),
	"neck": Vector3(0.04, -0.30, 0.0),
	"head": Vector3(0.02, -0.26, 0.0),
	"thigh_l": Vector3(0.18, 0.0, -0.12),
	"shin_l": Vector3(-0.30, 0.0, 0.0),
	"thigh_r": Vector3(-0.18, 0.0, 0.18),
	"shin_r": Vector3(-0.22, 0.0, 0.0),
	"uarm_r": Vector3(0.35, 0.10, 0.22),
	"farm_r": Vector3(0.95, 0.0, -0.22),
	"uarm_l": Vector3(-0.42, -0.20, -0.62),
	"farm_l": Vector3(1.45, 0.0, -0.30),
	"hand_l": Vector3(-0.25, 0.0, 0.0),
	"cape_l": Vector3(0.10, 0.0, -0.04),
	"cape_r": Vector3(0.08, 0.0, 0.04),
}
const ANAKIN_PUSH_STRIKE := {
	"spine": Vector3(0.26, -0.18, 0.0),
	"chest": Vector3(0.14, -0.14, 0.0),
	"neck": Vector3(-0.08, 0.12, 0.0),
	"head": Vector3(-0.06, 0.10, 0.0),
	"thigh_l": Vector3(0.48, 0.0, -0.10),
	"shin_l": Vector3(-0.60, 0.0, 0.0),
	"foot_l": Vector3(0.12, 0.0, 0.10),
	"thigh_r": Vector3(-0.26, 0.0, 0.16),
	"shin_r": Vector3(-0.12, 0.0, 0.0),
	"foot_r": Vector3(0.16, 0.0, -0.14),
	"uarm_r": Vector3(-0.38, 0.10, 0.34),
	"farm_r": Vector3(1.05, 0.0, -0.20),
	"hand_r": Vector3(0.10, 0.0, 0.0),
	"uarm_l": Vector3(1.52, -0.16, -0.14),
	"farm_l": Vector3(0.08, 0.0, 0.0),
	"hand_l": Vector3(-0.52, 0.0, 0.0),
	"cape_l": Vector3(0.32, 0.0, -0.06),
	"cape_r": Vector3(0.28, 0.0, 0.06),
}
const ANAKIN_PUSH_FOLLOW := {
	"spine": Vector3(0.18, -0.12, 0.0),
	"chest": Vector3(0.10, -0.10, 0.0),
	"neck": Vector3(-0.05, 0.08, 0.0),
	"head": Vector3(-0.04, 0.06, 0.0),
	"thigh_l": Vector3(0.38, 0.0, -0.10),
	"shin_l": Vector3(-0.48, 0.0, 0.0),
	"thigh_r": Vector3(-0.22, 0.0, 0.16),
	"shin_r": Vector3(-0.14, 0.0, 0.0),
	"uarm_r": Vector3(-0.10, 0.10, 0.26),
	"farm_r": Vector3(0.85, 0.0, -0.20),
	"uarm_l": Vector3(1.34, -0.14, -0.16),
	"farm_l": Vector3(0.22, 0.0, 0.0),
	"hand_l": Vector3(-0.44, 0.0, 0.0),
	"cape_l": Vector3(0.20, 0.0, -0.05),
	"cape_r": Vector3(0.18, 0.0, 0.05),
}

## Setzt Anakins Pose. attack: "" | "slash" | "throw" | "push"; p = Fortschritt 0..1 im Angriff.
static func anakin_pose(rig: CharacterRig, t: float, engaged: bool, aim: float, combo: int, attack: String, p: float, kick: float) -> void:
	var base := _blend(ANAKIN_RELAXED, ANAKIN_GUARD, aim)
	var pose := base
	if attack == "push":
		if p < 0.32:
			pose = _blend(base, ANAKIN_PUSH_WINDUP, _ease_out(p / 0.32))
		elif p < 0.48:
			pose = _blend(ANAKIN_PUSH_WINDUP, ANAKIN_PUSH_STRIKE, _ease_in((p - 0.32) / 0.16))
		elif p < 0.68:
			pose = _blend(ANAKIN_PUSH_STRIKE, ANAKIN_PUSH_FOLLOW, _ease_out((p - 0.48) / 0.20))
		else:
			pose = _blend(ANAKIN_PUSH_FOLLOW, base, _ease_io((p - 0.68) / 0.32))
	elif attack == "slash":
		var wind: Dictionary = ANAKIN_HIT1_WINDUP
		var strike: Dictionary = ANAKIN_HIT1_STRIKE
		var follow: Dictionary = ANAKIN_HIT1_FOLLOW
		if combo % 3 == 2:
			wind = ANAKIN_HIT2_WINDUP
			strike = ANAKIN_HIT2_STRIKE
			follow = ANAKIN_HIT2_FOLLOW
		elif combo % 3 == 0:
			wind = ANAKIN_HIT3_WINDUP
			strike = ANAKIN_HIT3_STRIKE
			follow = ANAKIN_HIT3_FOLLOW
		if p < 0.26:
			# Ausholen (weich, ease-out)
			var w := _ease_out(p / 0.26)
			pose = _blend(base, wind, w)
		elif p < 0.50:
			# Schlag (schnell, ease-in)
			var w2 := _ease_in((p - 0.26) / 0.24)
			pose = _blend(wind, strike, w2)
		elif p < 0.70:
			# Nachschwung
			var w3 := _ease_out((p - 0.50) / 0.20)
			pose = _blend(strike, follow, w3)
		else:
			# Rückkehr in die Kampfhaltung
			var w4 := _ease_io((p - 0.70) / 0.30)
			pose = _blend(follow, base, w4)
	elif attack == "throw":
		if p < 0.24:
			pose = _blend(base, ANAKIN_THROW_WINDUP, _ease_out(p / 0.24))
		elif p < 0.46:
			pose = _blend(ANAKIN_THROW_WINDUP, ANAKIN_THROW_STRIKE, _ease_in((p - 0.24) / 0.22))
		elif p < 0.66:
			pose = _blend(ANAKIN_THROW_STRIKE, ANAKIN_THROW_FOLLOW, _ease_out((p - 0.46) / 0.20))
		else:
			pose = _blend(ANAKIN_THROW_FOLLOW, base, _ease_io((p - 0.66) / 0.34))
	# Atmung / Gewichtsverlagerung in der Grundhaltung (nur ohne Angriff)
	if attack.is_empty():
		var br := sin(t * 1.6)
		var sp: Vector3 = pose["spine"]
		pose["spine"] = sp + _v(0.012 * br, 0.018 * sin(t * 0.7), 0.0)
		var ch: Vector3 = pose["chest"]
		pose["chest"] = ch + _v(0.014 * br, 0.0, 0.0)
		var hd: Vector3 = pose["head"]
		pose["head"] = hd + _v(0.0, 0.05 * sin(t * 0.45) * (1.0 - 0.8 * aim), 0.0)
		var ur: Vector3 = pose["uarm_r"]
		pose["uarm_r"] = ur + _v(0.02 * br, 0.0, 0.0)
		# Umhang weht leicht
		var cl: Vector3 = pose["cape_l"]
		var cr: Vector3 = pose["cape_r"]
		var wave := 0.045 + 0.035 * sin(t * 1.9)
		pose["cape_l"] = cl + _v(wave, 0.0, -0.02 * sin(t * 1.3))
		pose["cape_r"] = cr + _v(wave * 0.9, 0.0, 0.02 * sin(t * 1.3 + 0.6))
	if kick > 0.0:
		# Treffer-/Kraftimpuls: Schultern und Knie federn kurz
		var sp2: Vector3 = pose["spine"]
		pose["spine"] = sp2 + _v(-0.05 * kick, 0.0, 0.0)
		var tl: Vector3 = pose.get("thigh_l", Vector3.ZERO)
		pose["thigh_l"] = tl + _v(0.06 * kick, 0.0, 0.0)
		var sl: Vector3 = pose.get("shin_l", Vector3.ZERO)
		pose["shin_l"] = sl + _v(-0.08 * kick, 0.0, 0.0)
	rig.offsets[int(rig.bone_ids["pelvis"])] = Vector3(0.0, -0.045 * kick + 0.006 * sin(t * 1.6), 0.0)
	_commit(rig, pose)


static func _ease_in(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return c * c


static func _ease_out(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return 1.0 - (1.0 - c) * (1.0 - c)


static func _ease_io(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)
