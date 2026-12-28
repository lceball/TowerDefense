class_name TowerProgress
extends RefCounted
## Individueller Fortschritt genau einer platzierten Einheit: Erfahrung, Stufe,
## Skillpunkte, freigeschaltete Fähigkeiten und die daraus berechneten Modifikatoren.
##
## Kein globaler Zustand: Jede Tower-Instanz legt in configure() ein eigenes
## TowerProgress an, und mit dem Turm (Verkauf, Welt-Reset) wird es verworfen.
## Nur der monotone Instanzzähler ist statisch, damit jede Platzierung eine
## eindeutige Instanz-ID erhält (kein Fortschritt kann auf einen neuen Turm wandern).

static var _next_uid: int = 1

var uid: int = 0
var tower_type: String = ""
var level: int = 1
var xp: int = 0
var _xp_carry: float = 0.0
var unlocked: Array[String] = []
var _mods: Dictionary = {}
var _mods_dirty: bool = true
var _revision: int = 0


func _init(type_id: String = "") -> void:
	uid = _next_uid
	_next_uid += 1
	tower_type = type_id


## Setzt den Zähler zurück (nur für Tests/neue Partien gedacht; laufende Einheiten
## behalten ihre bereits vergebene uid).
static func reset_uid_counter() -> void:
	_next_uid = 1


func revision() -> int:
	return _revision


func spent_points() -> int:
	var total := 0
	for id in unlocked:
		total += SkillTrees.node_cost(tower_type, id)
	return total


func earned_points() -> int:
	return maxi(0, level - 1)


func available_points() -> int:
	return maxi(0, earned_points() - spent_points())


func has_skill(node_id: String) -> bool:
	return unlocked.has(node_id)


func is_max_level() -> bool:
	return level >= SkillTrees.MAX_CHARACTER_LEVEL


## Kumulierte XP-Schwelle der aktuellen Stufe.
func level_floor_xp() -> int:
	return SkillTrees.xp_for_level(level)


## Kumulierte XP-Schwelle der nächsten Stufe (auf Maximalstufe: aktuelle Schwelle).
func next_level_xp() -> int:
	if is_max_level():
		return SkillTrees.xp_for_level(level)
	return SkillTrees.xp_for_level(level + 1)


func xp_into_level() -> int:
	return maxi(0, xp - level_floor_xp())


func xp_needed_for_level() -> int:
	return maxi(1, next_level_xp() - level_floor_xp())


## Fortschritt innerhalb der aktuellen Stufe (0.0..1.0; auf Maximalstufe 1.0).
func level_ratio() -> float:
	if is_max_level():
		return 1.0
	return clampf(float(xp_into_level()) / float(xp_needed_for_level()), 0.0, 1.0)


## Fügt Erfahrung hinzu (Bruchanteile aus Schadens-XP werden übertragen).
## Gibt zurück, wie viele Stufen aufgestiegen wurden (0, wenn keine).
## Auf Maximalstufe wird XP nicht weitergezählt: kein grenzenloses Farmen.
func add_xp(amount: float) -> int:
	if amount <= 0.0 or tower_type == "":
		return 0
	if is_max_level():
		xp = SkillTrees.max_xp()
		_xp_carry = 0.0
		return 0
	var total := _xp_carry + amount
	var whole := int(floor(total + 0.0001))
	_xp_carry = maxf(0.0, total - float(whole))
	if whole <= 0:
		return 0
	var cap_total := SkillTrees.max_xp()
	var new_xp := mini(cap_total, xp + whole)
	if new_xp == xp:
		return 0
	xp = new_xp
	if level >= SkillTrees.MAX_CHARACTER_LEVEL:
		_xp_carry = 0.0
		return 0
	var new_level := SkillTrees.level_for_xp(xp)
	if new_level <= level:
		return 0
	var gained := new_level - level
	level = new_level
	_revision += 1
	if is_max_level():
		_xp_carry = 0.0
	return gained


## Prüft, ob ein Knoten freigeschaltet werden kann.
## Rückgabe: "ok", "unknown" (Knoten existiert nicht), "owned" (schon aktiv),
## "prereq" (Voraussetzung fehlt), "exclusive" (der andere Abzweig der Gabelung
## wurde bereits gewählt) oder "points" (zu wenig Skillpunkte).
func unlock_block_reason(node_id: String) -> String:
	var info := SkillTrees.node(tower_type, node_id)
	if info.is_empty():
		return "unknown"
	if unlocked.has(node_id):
		return "owned"
	var req := str(info.get("requires", ""))
	if not req.is_empty() and not unlocked.has(req):
		return "prereq"
	if SkillTrees.exclusive_sibling_owned(tower_type, node_id, unlocked):
		return "exclusive"
	if available_points() < int(info["cost"]):
		return "points"
	return "ok"


## Schaltet einen Knoten frei, wenn die Regeln es erlauben. Nie negative Punkte,
## nie doppelt. Die Modifikatoren werden sofort neu berechnet.
func unlock(node_id: String) -> bool:
	if unlock_block_reason(node_id) != "ok":
		return false
	unlocked.append(node_id)
	_mods_dirty = true
	_revision += 1
	return true


## Setzt alle Fähigkeiten zurück und gibt die ausgegebenen Punkte zurück.
## Rückgabe: Anzahl der zurückgegebenen Skillpunkte.
func reset_skills() -> int:
	var refunded := spent_points()
	if unlocked.is_empty():
		return 0
	unlocked.clear()
	_mods_dirty = true
	_revision += 1
	return refunded


## Aktuelle Laufzeitmodifikatoren (gecacht, bis sich die Fähigkeiten ändern).
func mods() -> Dictionary:
	if _mods_dirty:
		_mods = SkillTrees.modifiers_for(tower_type, unlocked)
		_mods_dirty = false
	return _mods


func get_mod(key: String, default_value: float = 0.0) -> float:
	return float(mods().get(key, default_value))


## Zweig-ID der aktiven Spezialisierung ("" ohne freigeschaltete Fähigkeiten).
func specialization() -> String:
	return SkillTrees.specialization_for(tower_type, unlocked)


func specialization_name() -> String:
	return SkillTrees.branch_display_name(tower_type, specialization())


# --- Spielstand (Checkpoint) ------------------------------------------------------------

## Reine Gameplay-Daten dieser Einheit für den SaveManager. Keine Node-Pfade, keine
## Mesh- oder Animationszustände; die stabile Instanz-ID ist uid.
func to_save_dict() -> Dictionary:
	return {
		"uid": uid,
		"type": tower_type,
		"level": level,
		"xp": xp,
		"xp_carry": _xp_carry,
		"unlocked": unlocked.duplicate(),
	}


## Prüft eine gespeicherte Knotenliste: unbekannte IDs, doppelte Einträge, fehlende
## Voraussetzungen, Gabelungskonflikte und zu teure Knoten werden verworfen. Ergebnis
## ist eine in sich gültige, nach Voraussetzungen aufbaubare Liste.
static func sanitize_unlocked(type_id: String, raw: Variant, for_level: int) -> Array[String]:
	var out: Array[String] = []
	if not (raw is Array) or not SkillTrees.has_tree(type_id):
		return out
	var candidates: Array[String] = []
	for raw_id in (raw as Array):
		if not (raw_id is String):
			continue
		var id := str(raw_id)
		if candidates.has(id) or SkillTrees.node(type_id, id).is_empty():
			continue
		candidates.append(id)
	var budget := maxi(0, clampi(for_level, 1, SkillTrees.MAX_CHARACTER_LEVEL) - 1)
	var spent := 0
	var progressed := true
	while progressed:
		progressed = false
		for id in candidates:
			if out.has(id):
				continue
			var info := SkillTrees.node(type_id, id)
			if info.is_empty():
				continue
			var req := str(info.get("requires", ""))
			if not req.is_empty() and not out.has(req):
				continue
			if SkillTrees.exclusive_sibling_owned(type_id, id, out):
				continue
			var cost := maxi(0, int(info.get("cost", 1)))
			if spent + cost > budget:
				continue
			out.append(id)
			spent += cost
			progressed = true
	return out


## Stellt XP, Stufe, Skillpunkte-Basis und Fähigkeiten aus einem Checkpoint wieder her.
## Die Stufe wird immer aus den XP neu berechnet; Modifikatoren werden nicht gespeichert,
## sondern anschließend über mods() frisch aus den Basisdaten + Knoten ermittelt.
func restore_from_save(data: Dictionary) -> void:
	if str(data.get("type", "")) != tower_type or tower_type.is_empty():
		return
	var saved_uid := int(data.get("uid", 0))
	if saved_uid > 0:
		uid = saved_uid
		_next_uid = maxi(_next_uid, saved_uid + 1)
	xp = clampi(int(data.get("xp", 0)), 0, SkillTrees.max_xp())
	level = SkillTrees.level_for_xp(xp)
	if level >= SkillTrees.MAX_CHARACTER_LEVEL:
		xp = SkillTrees.max_xp()
		_xp_carry = 0.0
	else:
		_xp_carry = clampf(float(data.get("xp_carry", 0.0)), 0.0, 0.999)
	unlocked = sanitize_unlocked(tower_type, data.get("unlocked", []), level)
	_mods_dirty = true
	_revision += 1


## Kurzzeile für das Einheitenpanel, z. B. "Level 4 · 320 / 450 XP · 3 Skillpunkte".
func summary_line() -> String:
	var line := "Level %d/%d · %d / %d XP · %d Skillpunkt%s" % [
		level, SkillTrees.MAX_CHARACTER_LEVEL, xp_into_level(), xp_needed_for_level(),
		available_points(), "" if available_points() == 1 else "e",
	]
	if is_max_level():
		line = "Level %d/%d · Maximalstufe · %d Skillpunkt%s" % [
			level, SkillTrees.MAX_CHARACTER_LEVEL, available_points(), "" if available_points() == 1 else "e",
		]
	var spec := specialization_name()
	if not spec.is_empty():
		line += " · Spezialisierung: %s" % spec
	return line
