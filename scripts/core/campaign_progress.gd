class_name CampaignProgress
extends RefCounted
## Kampagnenfortschritt über Planeten und Level hinweg (abgeschlossene Level,
## Bestwerte) und Speichern/Laden als JSON.
##
## Ein Level ist frei, wenn es das erste seines Planeten ist oder das vorherige Level
## desselben Planeten abgeschlossen wurde. Nur in CampaignData registrierte Planeten und
## Level werden akzeptiert.
##
## Einheiten-Fortschritt (Erfahrung, Stufe, Skillpunkte, freigeschaltete Fähigkeiten)
## liegt seit dem Skill-Tree-Overhaul individuell pro platzierter Einheit in
## `TowerProgress`. Seit dem Kampagnen-Speichersystem (Phase 2) speichert der `SaveManager`
## diese Einheiten zusätzlich in sicheren Checkpoints zwischen zwei Wellen; alte Felder
## ("skills", "skill_points") werden beim Laden weiterhin ignoriert.
##
## Erweitert um dauerhafte Missionsrekorde (Siege, Niederlagen, Bestzeit, Medaillenstufe
## Bronze/Silber/Gold). Das äußere Format bleibt Version 3 mit den drei Schlüsseln
## "version", "levels" und "unlocked"; neue Felder liegen innerhalb der Level-Einträge.
##
## Speicherort: `EB_PROGRESS_PATH` (Tests/QA) oder `user://campaign_progress.json`.
## In Headless-Tests wird nur mit gesetztem `EB_PROGRESS_PATH` geschrieben.
## Im Normalbetrieb ist `user://saves/slot_1..3.json` (SaveManager) die Hauptquelle;
## diese Datei dient dort nur noch als Migrationsquelle und Kompatibilitätsspiegel.

const SAVE_VERSION := 3
const RATINGS: Array[String] = ["S", "A", "B", "C"]
const MEDAL_TIERS: Array[String] = ["bronze", "silver", "gold"]
const DEFAULT_STORAGE_PATH := "user://campaign_progress.json"

var _levels: Dictionary = {}
## Explizit freigeschaltete Level ("planet/level") zusätzlich zur Abschlussregel.
## Version 3 speichert den Freischaltstatus dauerhaft; ältere Spielstände werden aus den
## abgeschlossenen Leveln migriert (Level 1 bleibt frei, Folgelevel nach Abschluss).
var _unlocked: Dictionary = {}


func _stats_key(planet_id: String, level_id: String) -> String:
	return CampaignData.level_key(planet_id, level_id)


func is_known_level(planet_id: String, level_id: String) -> bool:
	return not CampaignData.get_level(planet_id, level_id).is_empty()


## True, wenn das Level betreten werden darf.
func is_unlocked(planet_id: String, level_id: String) -> bool:
	if not is_known_level(planet_id, level_id):
		return false
	var key := _stats_key(planet_id, level_id)
	if bool(_unlocked.get(key, false)):
		return true
	var ids := CampaignData.level_ids_for(planet_id)
	for i in ids.size():
		if ids[i] != level_id:
			continue
		if i == 0:
			return true
		return is_completed(planet_id, ids[i - 1])
	return false


## Schaltet das nächste Level eines Planeten frei (nach Abschluss des aktuellen).
func _unlock_next_after(planet_id: String, level_id: String) -> void:
	var ids := CampaignData.level_ids_for(planet_id)
	var index := ids.find(level_id)
	if index < 0 or index + 1 >= ids.size():
		return
	var next_key := _stats_key(planet_id, ids[index + 1])
	_unlocked[next_key] = true


func is_completed(planet_id: String, level_id: String) -> bool:
	var key := _stats_key(planet_id, level_id)
	return _levels.has(key) and bool(_levels[key].get("completed", false))


## Vermerkt einen Levelabschluss mit optionalen Kennzahlen (z. B. lives_left, best_wave).
## Phase 2: optionale Missionsziele werden innerhalb des Level-Eintrags gespeichert
## ("objectives": {ziel_id: true} für erreichte Ziele, "medals": beste Medaillenzahl,
## "rating": beste Abschlusswertung, "rating_score": Vergleichswert). Bestwerte werden
## nie verschlechtert; Format/Version des Speichers bleiben unverändert.
func complete(planet_id: String, level_id: String, stats: Dictionary = {}) -> bool:
	if not is_known_level(planet_id, level_id):
		return false
	var key := _stats_key(planet_id, level_id)
	var entry: Dictionary = _levels.get(key, {})
	entry["completed"] = true
	var best_wave := int(stats.get("best_wave", entry.get("best_wave", 0)))
	entry["best_wave"] = maxi(best_wave, int(entry.get("best_wave", 0)))
	if stats.has("lives_left"):
		var lives := int(stats["lives_left"])
		entry["lives_left"] = maxi(lives, int(entry.get("lives_left", 0)))
	if stats.get("objectives") is Dictionary:
		var objectives: Dictionary = entry.get("objectives", {}) if entry.get("objectives") is Dictionary else {}
		for objective_id in (stats["objectives"] as Dictionary):
			if bool((stats["objectives"] as Dictionary)[objective_id]) and MissionObjectives.is_known_objective(str(objective_id)):
				objectives[str(objective_id)] = true
		entry["objectives"] = objectives
	if stats.has("medals"):
		entry["medals"] = maxi(int(stats.get("medals", 0)), int(entry.get("medals", 0)))
	if stats.has("rating"):
		var new_rating := str(stats["rating"])
		var new_score := int(stats.get("rating_score", 0))
		# Bestwertung behalten: nur eine höhere Wertpunktzahl ersetzt die alte.
		if not entry.has("rating") or new_score > int(entry.get("rating_score", -1)):
			entry["rating"] = new_rating
			entry["rating_score"] = new_score
	# Dauerhafte Rekorde: Bestzeit (nur schneller), Medaillenstufe (nur höher), Siegzähler.
	if stats.has("best_time_seconds"):
		var clear_time := float(stats["best_time_seconds"])
		if clear_time > 0.0 and (not entry.has("best_time_seconds") or clear_time < float(entry.get("best_time_seconds", INF))):
			entry["best_time_seconds"] = clear_time
	if stats.has("medal_tier"):
		var tier := str(stats["medal_tier"])
		if medal_rank(tier) > medal_rank(str(entry.get("medal_tier", ""))):
			entry["medal_tier"] = tier
	entry["successes"] = int(entry.get("successes", 0)) + 1
	entry["last_played_at"] = Time.get_datetime_string_from_system(false, true)
	_levels[key] = entry
	_unlocked[key] = true
	_unlock_next_after(planet_id, level_id)
	return true


## Vermerkt eine gescheiterte Mission (Niederlage). Ein laufender oder früherer
## Abschluss bleibt unberührt; Freischaltungen ändern sich nicht.
func record_failure(planet_id: String, level_id: String) -> bool:
	if not is_known_level(planet_id, level_id):
		return false
	var key := _stats_key(planet_id, level_id)
	var entry: Dictionary = _levels.get(key, {})
	entry["failures"] = int(entry.get("failures", 0)) + 1
	entry["last_played_at"] = Time.get_datetime_string_from_system(false, true)
	_levels[key] = entry
	return true


## Speichert die Note eines Versuchs als Bestwert (nur höhere Stufe gewinnt).
func record_medal_tier(planet_id: String, level_id: String, tier: String) -> bool:
	if not is_known_level(planet_id, level_id) or medal_rank(tier) <= 0:
		return false
	var key := _stats_key(planet_id, level_id)
	var entry: Dictionary = _levels.get(key, {})
	if medal_rank(tier) > medal_rank(str(entry.get("medal_tier", ""))):
		entry["medal_tier"] = tier
	_levels[key] = entry
	return true


## Stufe einer Levelbewertung: 0 = keine, 1 = Bronze, 2 = Silber, 3 = Gold.
static func medal_rank(tier: String) -> int:
	match tier:
		"gold": return 3
		"silver": return 2
		"bronze": return 1
	return 0


static func medal_display_name(tier: String) -> String:
	match tier:
		"gold": return "Gold"
		"silver": return "Silber"
		"bronze": return "Bronze"
	return "–"


## Klare, nachvollziehbare Bewertung nach einem Sieg:
##   Bronze: Mission erfolgreich abgeschlossen.
##   Silber: Sieg mit mindestens 60 % Basisleben und mindestens 30 % der optionalen Ziele.
##   Gold:   Sieg mit Boss besiegt, mindestens 85 % Basisleben und mindestens 60 % der
##           optionalen Ziele (mindestens 2, sofern Ziele vorhanden).
## Ohne optionale Ziele gelten nur Basisleben und Boss; eine Niederlage ergibt "".
static func medal_tier_for(victory: bool, lives: int, max_lives: int, objectives_done: int, objectives_total: int, boss_defeated: bool = true) -> String:
	if not victory:
		return ""
	var ratio := clampf(float(maxi(0, lives)) / float(maxi(1, max_lives)), 0.0, 1.0)
	var total := maxi(0, objectives_total)
	var done := clampi(objectives_done, 0, total)
	var silver_goals := 0 if total == 0 else maxi(1, int(ceil(float(total) * 0.3)))
	var gold_goals := 0 if total == 0 else maxi(2, int(ceil(float(total) * 0.6)))
	if boss_defeated and ratio >= 0.85 and done >= gold_goals:
		return "gold"
	if ratio >= 0.6 and done >= silver_goals:
		return "silver"
	return "bronze"


func best_lives(planet_id: String, level_id: String) -> int:
	var key := _stats_key(planet_id, level_id)
	return int(_levels.get(key, {}).get("lives_left", 0)) if _levels.has(key) else 0


## Beste Abschlusszeit in Sekunden (0.0 = noch kein Sieg).
func best_time_seconds(planet_id: String, level_id: String) -> float:
	var key := _stats_key(planet_id, level_id)
	return float(_levels.get(key, {}).get("best_time_seconds", 0.0)) if _levels.has(key) else 0.0


func success_count(planet_id: String, level_id: String) -> int:
	var key := _stats_key(planet_id, level_id)
	return int(_levels.get(key, {}).get("successes", 0)) if _levels.has(key) else 0


func failure_count(planet_id: String, level_id: String) -> int:
	var key := _stats_key(planet_id, level_id)
	return int(_levels.get(key, {}).get("failures", 0)) if _levels.has(key) else 0


func attempt_count(planet_id: String, level_id: String) -> int:
	return success_count(planet_id, level_id) + failure_count(planet_id, level_id)


## Beste Medaillenstufe eines Levels ("gold", "silver", "bronze" oder "").
func best_medal_tier(planet_id: String, level_id: String) -> String:
	var key := _stats_key(planet_id, level_id)
	return str(_levels.get(key, {}).get("medal_tier", "")) if _levels.has(key) else ""


func best_medal_rank(planet_id: String, level_id: String) -> int:
	return medal_rank(best_medal_tier(planet_id, level_id))


## Höchste Medaillenstufe über alle Level eines Planeten (für die Speicherplatz-Übersicht).
func highest_medal_tier(planet_id: String) -> String:
	var best := ""
	for level_id in CampaignData.level_ids_for(planet_id):
		var tier := best_medal_tier(planet_id, level_id)
		if medal_rank(tier) > medal_rank(best):
			best = tier
	return best


## Alle Missionsrekorde je Level als reine Daten (für das Feld "mission_records" im Spielstand).
func mission_records() -> Dictionary:
	var out := {}
	for key in _levels:
		var lid := str(key).get_slice("/", 1)
		var pid := str(key).get_slice("/", 0)
		if not is_known_level(pid, lid):
			continue
		var entry: Dictionary = _levels[key]
		out[str(key)] = {
			"completed": bool(entry.get("completed", false)),
			"lives_left": int(entry.get("lives_left", 0)),
			"best_wave": int(entry.get("best_wave", 0)),
			"medals": int(entry.get("medals", 0)),
			"rating": str(entry.get("rating", "")),
			"rating_score": int(entry.get("rating_score", 0)),
			"objectives": (entry.get("objectives", {}) as Dictionary).duplicate(true) if entry.get("objectives") is Dictionary else {},
			"successes": int(entry.get("successes", 0)),
			"failures": int(entry.get("failures", 0)),
			"best_time_seconds": float(entry.get("best_time_seconds", 0.0)),
			"medal_tier": str(entry.get("medal_tier", "")),
			"last_played_at": str(entry.get("last_played_at", "")),
		}
	return out


## Übernimmt Rekordfelder aus einem Spielstand-Records-Block, ohne Bestwerte zu senken.
func apply_mission_records(records: Dictionary) -> void:
	for key in records:
		var pid := str(key).get_slice("/", 0)
		var lid := str(key).get_slice("/", 1)
		if not is_known_level(pid, lid) or not (records[key] is Dictionary):
			continue
		var rec: Dictionary = records[key]
		var entry: Dictionary = _levels.get(str(key), {})
		if int(rec.get("successes", 0)) > int(entry.get("successes", 0)):
			entry["successes"] = maxi(0, int(rec["successes"]))
		if int(rec.get("failures", 0)) > int(entry.get("failures", 0)):
			entry["failures"] = maxi(0, int(rec["failures"]))
		var t := float(rec.get("best_time_seconds", 0.0))
		if t > 0.0 and (not entry.has("best_time_seconds") or t < float(entry.get("best_time_seconds", INF))):
			entry["best_time_seconds"] = t
		var tier := str(rec.get("medal_tier", ""))
		if medal_rank(tier) > medal_rank(str(entry.get("medal_tier", ""))):
			entry["medal_tier"] = tier
		if not entry.is_empty():
			_levels[str(key)] = entry


## Erreichte optionale Missionsziele eines Levels (IDs mit true).
func completed_objectives(planet_id: String, level_id: String) -> Array[String]:
	var out: Array[String] = []
	var key := _stats_key(planet_id, level_id)
	if not _levels.has(key):
		return out
	var raw: Variant = _levels[key].get("objectives", {})
	if raw is Dictionary:
		for objective_id in (raw as Dictionary):
			if bool((raw as Dictionary)[objective_id]):
				out.append(str(objective_id))
	return out


func best_medals(planet_id: String, level_id: String) -> int:
	var key := _stats_key(planet_id, level_id)
	return int(_levels.get(key, {}).get("medals", 0)) if _levels.has(key) else 0


func best_rating(planet_id: String, level_id: String) -> String:
	var key := _stats_key(planet_id, level_id)
	return str(_levels.get(key, {}).get("rating", "")) if _levels.has(key) else ""


func best_wave(planet_id: String, level_id: String) -> int:
	var key := _stats_key(planet_id, level_id)
	return int(_levels.get(key, {}).get("best_wave", 0)) if _levels.has(key) else 0


## Alle freigeschalteten Level eines Planeten (in Registrierungsreihenfolge).
func unlocked_levels(planet_id: String) -> Array[String]:
	var out: Array[String] = []
	for level_id in CampaignData.level_ids_for(planet_id):
		if is_unlocked(planet_id, level_id):
			out.append(level_id)
	return out


## Planeten mit mindestens einem freigeschalteten Level.
func unlocked_planets() -> Array[String]:
	var out: Array[String] = []
	for planet_id in CampaignData.planet_ids():
		if not unlocked_levels(planet_id).is_empty():
			out.append(planet_id)
	return out


# --- Serialisierung -----------------------------------------------------------------------

func to_dict() -> Dictionary:
	var unlocked_list: Array[String] = []
	for key in _unlocked:
		if bool(_unlocked[key]):
			unlocked_list.append(str(key))
	unlocked_list.sort()
	return {
		"version": SAVE_VERSION,
		"levels": _levels.duplicate(true),
		"unlocked": unlocked_list,
	}


func from_dict(data: Dictionary) -> void:
	_levels.clear()
	_unlocked.clear()
	var raw: Variant = data.get("levels", {})
	if raw is Dictionary:
		for key in (raw as Dictionary):
			var planet_id := str(key).get_slice("/", 0)
			var level_id := str(key).get_slice("/", 1)
			if is_known_level(planet_id, level_id):
				var entry: Variant = (raw as Dictionary)[key]
				if entry is Dictionary:
					var clean: Dictionary = (entry as Dictionary).duplicate(true)
					if clean.get("objectives") is Dictionary:
						var objectives := {}
						for objective_id in (clean["objectives"] as Dictionary):
							if bool((clean["objectives"] as Dictionary)[objective_id]) and MissionObjectives.is_known_objective(str(objective_id)):
								objectives[str(objective_id)] = true
						clean["objectives"] = objectives
					else:
						clean.erase("objectives")
					# Neue Rekordfelder tolerieren und in sichere Wertebereiche bringen.
					if clean.has("medal_tier") and medal_rank(str(clean["medal_tier"])) <= 0:
						clean.erase("medal_tier")
					for int_field in ["successes", "failures"]:
						if clean.has(int_field):
							clean[int_field] = maxi(0, int(clean[int_field]))
					if clean.has("best_time_seconds"):
						var bt := float(clean["best_time_seconds"])
						if bt > 0.0 and is_finite(bt):
							clean["best_time_seconds"] = bt
						else:
							clean.erase("best_time_seconds")
					if clean.has("lives_left"):
						clean["lives_left"] = clampi(int(clean["lives_left"]), 0, 10000)
					_levels[str(key)] = clean
				else:
					_levels[str(key)] = {}
	# Version 3: explizite Freischaltungen laden (nur bekannte Level).
	var raw_unlocked: Variant = data.get("unlocked", [])
	if raw_unlocked is Array:
		for key_raw in (raw_unlocked as Array):
			var ukey := str(key_raw)
			if is_known_level(ukey.get_slice("/", 0), ukey.get_slice("/", 1)):
				_unlocked[ukey] = true
	# Migration v1/v2 (und Sicherheitsnetz): Abschluss eines Levels schaltet das Folgelevel frei.
	for key in _levels:
		if bool((_levels[key] as Dictionary).get("completed", false)):
			_unlocked[str(key)] = true
			var pid := str(key).get_slice("/", 0)
			var lid := str(key).get_slice("/", 1)
			_unlock_next_after(pid, lid)


## Speicherpfad: `EB_PROGRESS_PATH`, sonst `user://campaign_progress.json`.
static func storage_path() -> String:
	var override := OS.get_environment("EB_PROGRESS_PATH")
	if not override.is_empty():
		return override
	return DEFAULT_STORAGE_PATH


## True, wenn in den Standard-Speicher geschrieben werden darf (nicht headless ohne Override).
static func default_storage_allowed() -> bool:
	if not OS.get_environment("EB_PROGRESS_PATH").is_empty():
		return true
	return DisplayServer.get_name() != "headless"


func save_to_file(path: String = "") -> bool:
	var target := path if not path.is_empty() else storage_path()
	var file := FileAccess.open(target, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.close()
	return true


static func load_from_file(path: String) -> CampaignProgress:
	var progress := CampaignProgress.new()
	if path.is_empty():
		return progress
	if not FileAccess.file_exists(path):
		return progress
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return progress
	var text := file.get_as_text()
	file.close()
	# JSON.new().parse liefert nur einen Fehlercode (keine Engine-Fehlermeldung bei kaputter Datei).
	var json := JSON.new()
	if json.parse(text) == OK and json.data is Dictionary:
		progress.from_dict(json.data as Dictionary)
	return progress


func save_default() -> bool:
	if not default_storage_allowed():
		return false
	return save_to_file(storage_path())


static func load_default() -> CampaignProgress:
	if not default_storage_allowed():
		return CampaignProgress.new()
	return load_from_file(storage_path())
