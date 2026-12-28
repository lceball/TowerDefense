class_name MissionObjectives
extends RefCounted
## Datengetriebene optionale Missionsziele für Echo Base (Phase 2).
##
## Das primäre Missionsziel bleibt unverändert: alle zehn Wellen überleben und den
## AT-AT-Boss besiegen. Optionale Ziele sind reine Zusatzziele – sie blockieren den Sieg
## niemals, werden ereignisbasiert aktualisiert (keine Frame-Auswertung) und vergeben
## ihre Belohnung genau einmal (Statuswechsel pending -> completed/failed).
##
## Belohnungen: Credits innerhalb der Partie (nur einmal, über Game -> Economy) und
## Missionsmedaillen für die Abschlusswertung. Skillpunkte werden nie vergeben.
## Speicherung: CampaignProgress speichert je Level die einmal erreichten Ziele, die
## beste Medaillenzahl und die beste Wertung (innerhalb des Level-Eintrags).

signal changed
signal completed(id: String, def: Dictionary, credits: int)
signal failed(id: String, def: Dictionary)

const STATUS_PENDING := "pending"
const STATUS_COMPLETED := "completed"
const STATUS_FAILED := "failed"

const OBJ_BASE_DEFENDER := "base_defender"
const OBJ_EFFICIENT_DEFENSE := "efficient_defense"
const OBJ_TACTICAL_SPECIALIST := "tactical_specialist"
const OBJ_HEAVY_THREAT := "heavy_threat"
const OBJ_ELITE_HUNTER := "elite_hunter"
const OBJ_SYNERGY_EXPERT := "synergy_expert"
const OBJ_UNIT_MASTER := "unit_master"

## Zieldefinitionen in Anzeigereihenfolge.
## kind: victory_lives | victory_breaches | abilities | heavy_kills | boss_time |
##       synergies | unit_level
const DEFS := [
	{
		"id": OBJ_BASE_DEFENDER, "name": "Basisverteidiger",
		"desc": "Mission mit mindestens 80 % Basisleben (16 von 20) abschließen",
		"kind": "victory_lives", "target": 16, "reward_credits": 0, "medal": true, "mid_battle": false,
	},
	{
		"id": OBJ_EFFICIENT_DEFENSE, "name": "Effiziente Verteidigung",
		"desc": "Sieg mit höchstens 2 Basisdurchbrüchen",
		"kind": "victory_breaches", "target": 2, "reward_credits": 0, "medal": true, "mid_battle": false,
	},
	{
		"id": OBJ_TACTICAL_SPECIALIST, "name": "Taktischer Spezialist",
		"desc": "3 verschiedene aktive Spezialfähigkeiten einsetzen",
		"kind": "abilities", "target": 3, "reward_credits": 60, "medal": true, "mid_battle": true,
	},
	{
		"id": OBJ_HEAVY_THREAT, "name": "Schwere Bedrohung",
		"desc": "12 schwere Gegner (AT-ST oder AT-AT) besiegen",
		"kind": "heavy_kills", "target": 12, "reward_credits": 50, "medal": true, "mid_battle": true,
	},
	{
		"id": OBJ_ELITE_HUNTER, "name": "Elitejäger",
		"desc": "AT-AT innerhalb von 80 Sekunden nach seinem Erscheinen besiegen",
		"kind": "boss_time", "target": 80, "reward_credits": 0, "medal": true, "mid_battle": false,
	},
	{
		"id": OBJ_SYNERGY_EXPERT, "name": "Synergieexperte",
		"desc": "3 verschiedene Einheiten-Synergien aktivieren",
		"kind": "synergies", "target": 3, "reward_credits": 50, "medal": true, "mid_battle": true,
	},
	{
		"id": OBJ_UNIT_MASTER, "name": "Einheitenmeister",
		"desc": "Eine Einheit auf Skill-Tree-Stufe 5 bringen",
		"kind": "unit_level", "target": 5, "reward_credits": 40, "medal": true, "mid_battle": true,
	},
]

const RATING_THRESHOLDS := [
	{"min": 6, "rating": "S", "rank": 4},
	{"min": 5, "rating": "A", "rank": 3},
	{"min": 3, "rating": "B", "rank": 2},
	{"min": 0, "rating": "C", "rank": 1},
]

var _defs_by_id: Dictionary = {}
var _base_defs_by_id: Dictionary = {}
var _order: Array[String] = []
var _start_lives: int = GameData.START_LIVES
var _states: Dictionary = {}
var _abilities_used: Dictionary = {}
var _synergies_seen: Dictionary = {}
var _lives: int = GameData.START_LIVES
var _breaches: int = 0
var _heavy_kills: int = 0
var _boss_spawn_time: float = -1.0
var _boss_dead: bool = false
var _unit_level_max: int = 0
var _finalized: bool = false
var _victory: bool = false


func _init() -> void:
	for def in DEFS:
		_base_defs_by_id[str(def["id"])] = def.duplicate(true)
	configure_level({})


## Wendet die Zielkonfiguration eines Levels an: lives (Startleben), exclude (Ziel-IDs
## auslassen) und overrides ({ziel_id: {name, desc, target, reward_credits, ...}}).
## Ohne Aufruf gelten alle sieben Standardziele unverändert (Level 1).
func configure_level(cfg: Dictionary) -> void:
	_defs_by_id.clear()
	_order.clear()
	var excluded: Array = cfg.get("exclude", [])
	var overrides: Variant = cfg.get("overrides", {})
	for base_def in DEFS:
		var id := str((base_def as Dictionary)["id"])
		if excluded.has(id):
			continue
		var def: Dictionary = (base_def as Dictionary).duplicate(true)
		if overrides is Dictionary and (overrides as Dictionary).has(id) and (overrides as Dictionary)[id] is Dictionary:
			var patch: Dictionary = (overrides as Dictionary)[id]
			for field in patch:
				def[field] = patch[field]
		def["id"] = id
		_defs_by_id[id] = def
		_order.append(id)
	_start_lives = maxi(1, int(cfg.get("lives", GameData.START_LIVES)))
	reset()


## Setzt alle Ziele und Zähler für eine neue Schlacht zurück.
func reset() -> void:
	_states.clear()
	_abilities_used.clear()
	_synergies_seen.clear()
	_lives = _start_lives
	_breaches = 0
	_heavy_kills = 0
	_boss_spawn_time = -1.0
	_boss_dead = false
	_unit_level_max = 0
	_finalized = false
	_victory = false
	for id in _order:
		var def: Dictionary = _defs_by_id[id]
		_states[id] = {
			"status": STATUS_PENDING,
			"progress": 0,
			"progress_max": int(def.get("target", 1)),
		}
	changed.emit()


## True, wenn eine Ziel-ID zu den bekannten Missionszielen gehört (für die Speicherbereinigung).
static func is_known_objective(id: String) -> bool:
	for def in DEFS:
		if str(def["id"]) == id:
			return true
	return false


func get_def(id: String) -> Dictionary:
	return (_defs_by_id.get(id, {}) as Dictionary).duplicate(true)


func has_objective(id: String) -> bool:
	return _defs_by_id.has(id)


func get_state(id: String) -> String:
	return str((_states.get(id, {}) as Dictionary).get("status", ""))


func is_completed(id: String) -> bool:
	return get_state(id) == STATUS_COMPLETED


func get_progress(id: String) -> int:
	return int((_states.get(id, {}) as Dictionary).get("progress", 0))


func get_progress_max(id: String) -> int:
	return int((_states.get(id, {}) as Dictionary).get("progress_max", 1))


func completed_count() -> int:
	var count := 0
	for id in _states:
		if str((_states[id] as Dictionary)["status"]) == STATUS_COMPLETED:
			count += 1
	return count


func failed_count() -> int:
	var count := 0
	for id in _states:
		if str((_states[id] as Dictionary)["status"]) == STATUS_FAILED:
			count += 1
	return count


func total_count() -> int:
	return _states.size()


func is_finalized() -> bool:
	return _finalized


func medals() -> int:
	var count := 0
	for id in _order:
		var def: Dictionary = _defs_by_id[id]
		if bool(def.get("medal", false)) and get_state(id) == STATUS_COMPLETED:
			count += 1
	return count


## Anzahl der Credits, die durch bereits abgeschlossene Ziele vergeben wurden.
func credits_rewarded_total() -> int:
	var total := 0
	for id in _order:
		if get_state(id) == STATUS_COMPLETED:
			total += int((_defs_by_id[id] as Dictionary).get("reward_credits", 0))
	return total


func get_rating() -> String:
	var medals_now := medals()
	for entry in RATING_THRESHOLDS:
		if medals_now >= int(entry["min"]):
			return str(entry["rating"])
	return "C"


func get_rating_rank() -> int:
	var rating := get_rating()
	for entry in RATING_THRESHOLDS:
		if str(entry["rating"]) == rating:
			return int(entry["rank"])
	return 1


## Vergleichswert für die beste Wertung (Medaillen zählen, Leben als Feinwertung).
func rating_score() -> int:
	return medals() * 100 + maxi(0, _lives) * 5


## Fortschrittstext eines Ziels für HUD und Vorschau (z. B. "7 / 12 schwere Gegner").
func progress_text(id: String) -> String:
	var def: Dictionary = _defs_by_id.get(id, {})
	if def.is_empty():
		return ""
	var target := int(def.get("target", 1))
	var progress := get_progress(id)
	match str(def.get("kind", "")):
		"victory_lives":
			return "%d / %d Leben" % [progress, target]
		"victory_breaches":
			return "%d / %d Durchbrüche" % [progress, target]
		"abilities":
			return "%d / %d Fähigkeiten" % [progress, target]
		"heavy_kills":
			return "%d / %d schwere Gegner" % [progress, target]
		"boss_time":
			if get_state(id) == STATUS_FAILED and _boss_dead:
				return "zu langsam"
			if progress > 0:
				return "Boss in %d s" % progress
			return "Boss ≤ %d s" % target
		"synergies":
			return "%d / %d Synergien" % [progress, target]
		"unit_level":
			return "Level %d / %d" % [progress, target]
	return "%d / %d" % [progress, target]


## Alle Zustände in Anzeigereihenfolge für das HUD.
func get_all_states() -> Array:
	var out: Array = []
	for id in _order:
		var def: Dictionary = _defs_by_id[id]
		var state: Dictionary = _states.get(id, {})
		out.append({
			"id": id,
			"name": str(def.get("name", "")),
			"desc": str(def.get("desc", "")),
			"status": str(state.get("status", STATUS_PENDING)),
			"progress": int(state.get("progress", 0)),
			"progress_max": int(state.get("progress_max", 1)),
			"progress_text": progress_text(id),
			"reward_credits": int(def.get("reward_credits", 0)),
			"mid_battle": bool(def.get("mid_battle", false)),
		})
	return out


## Abschlusszeilen für das End-Overlay ("✓ Basisverteidiger", "✗ Elitejäger", "○ ...").
func objective_lines() -> Array[String]:
	var lines: Array[String] = []
	for id in _order:
		var def: Dictionary = _defs_by_id[id]
		var mark := "○"
		match get_state(id):
			STATUS_COMPLETED:
				mark = "✓"
			STATUS_FAILED:
				mark = "✗"
		lines.append("%s %s" % [mark, str(def.get("name", ""))])
	return lines


# --- Ereignisbasierte Aktualisierungen ------------------------------------------------

func on_lives_changed(lives: int) -> void:
	_lives = maxi(0, lives)
	var id := OBJ_BASE_DEFENDER
	if get_state(id) == STATUS_PENDING:
		var def := get_def(id)
		_set_progress(id, _lives)
		if _lives < int(def.get("target", 16)):
			_fail(id)
		changed.emit()


func on_breach() -> void:
	_breaches += 1
	var id := OBJ_EFFICIENT_DEFENSE
	if get_state(id) == STATUS_PENDING:
		var def := get_def(id)
		_set_progress(id, _breaches)
		if _breaches > int(def.get("target", 2)):
			_fail(id)
		changed.emit()


func on_enemy_killed(enemy_type: String, boss: bool, boss_elapsed: float) -> void:
	if boss:
		_boss_dead = true
		var boss_id := OBJ_ELITE_HUNTER
		if get_state(boss_id) == STATUS_PENDING:
			var def := get_def(boss_id)
			var elapsed_ok := boss_elapsed >= 0.0 and boss_elapsed <= float(def.get("target", 80))
			_set_progress(boss_id, int(ceil(maxf(0.0, boss_elapsed))) if elapsed_ok else int(def.get("target", 80)) + 1)
			if elapsed_ok:
				_complete(boss_id)
			else:
				_fail(boss_id)
			changed.emit()
	if GameData.is_mechanical(enemy_type):
		_heavy_kills += 1
		var heavy_id := OBJ_HEAVY_THREAT
		if get_state(heavy_id) == STATUS_PENDING:
			var def2 := get_def(heavy_id)
			_set_progress(heavy_id, _heavy_kills)
			if _heavy_kills >= int(def2.get("target", 12)):
				_complete(heavy_id)
			changed.emit()


func on_ability_used(ability_type: String) -> void:
	if ability_type.is_empty() or _abilities_used.has(ability_type):
		return
	_abilities_used[ability_type] = true
	var id := OBJ_TACTICAL_SPECIALIST
	if get_state(id) == STATUS_PENDING:
		var def := get_def(id)
		_set_progress(id, _abilities_used.size())
		if _abilities_used.size() >= int(def.get("target", 3)):
			_complete(id)
		changed.emit()


func on_synergy_activated(synergy_id: String) -> void:
	if synergy_id.is_empty() or _synergies_seen.has(synergy_id):
		return
	_synergies_seen[synergy_id] = true
	var id := OBJ_SYNERGY_EXPERT
	if get_state(id) == STATUS_PENDING:
		var def := get_def(id)
		_set_progress(id, _synergies_seen.size())
		if _synergies_seen.size() >= int(def.get("target", 3)):
			_complete(id)
		changed.emit()


func on_unit_level(level: int) -> void:
	if level <= _unit_level_max:
		return
	_unit_level_max = level
	var id := OBJ_UNIT_MASTER
	if get_state(id) == STATUS_PENDING:
		var def := get_def(id)
		_set_progress(id, _unit_level_max)
		if _unit_level_max >= int(def.get("target", 5)):
			_complete(id)
		changed.emit()


func on_boss_spawned(battle_time: float) -> void:
	if _boss_spawn_time < 0.0:
		_boss_spawn_time = battle_time


func get_boss_spawn_time() -> float:
	return _boss_spawn_time


func on_boss_breached() -> void:
	_boss_dead = true
	var id := OBJ_ELITE_HUNTER
	if get_state(id) == STATUS_PENDING:
		_fail(id)
		changed.emit()


## Schließt die Partie ab: siegabhängige Ziele werden geprüft, offene Ziele verfehlt.
func finalize(victory: bool) -> void:
	if _finalized:
		return
	_finalized = true
	_victory = victory
	if victory:
		var base_id := OBJ_BASE_DEFENDER
		if get_state(base_id) == STATUS_PENDING:
			var base_def := get_def(base_id)
			_set_progress(base_id, _lives)
			if _lives >= int(base_def.get("target", 16)):
				_complete(base_id)
			else:
				_fail(base_id)
		var eff_id := OBJ_EFFICIENT_DEFENSE
		if get_state(eff_id) == STATUS_PENDING:
			var eff_def := get_def(eff_id)
			_set_progress(eff_id, _breaches)
			if _breaches <= int(eff_def.get("target", 2)):
				_complete(eff_id)
			else:
				_fail(eff_id)
	for id in _order:
		if get_state(id) == STATUS_PENDING:
			_fail(id)
	changed.emit()


func _set_progress(id: String, value: int) -> void:
	if not _states.has(id):
		return
	(_states[id] as Dictionary)["progress"] = value


func _complete(id: String) -> void:
	if not _states.has(id) or get_state(id) != STATUS_PENDING:
		return
	(_states[id] as Dictionary)["status"] = STATUS_COMPLETED
	var def := get_def(id)
	completed.emit(id, def, int(def.get("reward_credits", 0)))
	changed.emit()


func _fail(id: String) -> void:
	if not _states.has(id) or get_state(id) != STATUS_PENDING:
		return
	(_states[id] as Dictionary)["status"] = STATUS_FAILED
	failed.emit(id, get_def(id))
	changed.emit()


# --- Spielstand (Checkpoint) ------------------------------------------------------------

## Wahr, wenn der AT-AT-Boss besiegt wurde (nicht nur die Basis erreicht hat).
func was_boss_defeated() -> bool:
	return _boss_dead and get_state(OBJ_ELITE_HUNTER) == STATUS_COMPLETED


## Reiner Datenstand aller Ziele und Zähler für einen sicheren Checkpoint zwischen Wellen.
func snapshot() -> Dictionary:
	var states := {}
	for id in _order:
		var state: Dictionary = _states.get(id, {})
		states[id] = {
			"status": str(state.get("status", STATUS_PENDING)),
			"progress": int(state.get("progress", 0)),
			"progress_max": int(state.get("progress_max", 1)),
		}
	var abilities: Array[String] = []
	for id in _abilities_used:
		abilities.append(str(id))
	abilities.sort()
	var synergies: Array[String] = []
	for id in _synergies_seen:
		synergies.append(str(id))
	synergies.sort()
	return {
		"states": states,
		"abilities_used": abilities,
		"synergies_seen": synergies,
		"lives": _lives,
		"breaches": _breaches,
		"heavy_kills": _heavy_kills,
		"boss_spawn_time": _boss_spawn_time,
		"boss_dead": _boss_dead,
		"unit_level_max": _unit_level_max,
	}


## Stellt den Zielstand aus einem Checkpoint her (nur bekannte Ziele und gültige Werte).
func restore_snapshot(data: Dictionary) -> void:
	reset()
	var raw_states: Variant = data.get("states", {})
	if raw_states is Dictionary:
		for id in (raw_states as Dictionary):
			var key := str(id)
			if not _states.has(key) or not ((raw_states as Dictionary)[id] is Dictionary):
				continue
			var raw: Dictionary = (raw_states as Dictionary)[id]
			var status := str(raw.get("status", STATUS_PENDING))
			if status != STATUS_PENDING and status != STATUS_COMPLETED and status != STATUS_FAILED:
				status = STATUS_PENDING
			var max_value := maxi(1, int((_states[key] as Dictionary).get("progress_max", 1)))
			(_states[key] as Dictionary)["status"] = status
			(_states[key] as Dictionary)["progress"] = clampi(int(raw.get("progress", 0)), 0, maxi(max_value, 1000000))
	var raw_abilities: Variant = data.get("abilities_used", [])
	if raw_abilities is Array:
		for ability in (raw_abilities as Array):
			if ability is String and not str(ability).is_empty():
				_abilities_used[str(ability)] = true
	var raw_synergies: Variant = data.get("synergies_seen", [])
	if raw_synergies is Array:
		for synergy in (raw_synergies as Array):
			if synergy is String and not str(synergy).is_empty():
				_synergies_seen[str(synergy)] = true
	_lives = clampi(int(data.get("lives", _start_lives)), 0, 1000000)
	_breaches = maxi(0, int(data.get("breaches", 0)))
	_heavy_kills = maxi(0, int(data.get("heavy_kills", 0)))
	_boss_spawn_time = float(data.get("boss_spawn_time", -1.0))
	_boss_dead = bool(data.get("boss_dead", false))
	_unit_level_max = clampi(int(data.get("unit_level_max", 0)), 0, SkillTrees.MAX_CHARACTER_LEVEL)
	_finalized = false
	_victory = false
	changed.emit()
