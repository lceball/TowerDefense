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
## `TowerProgress` und ist Teil der laufenden Schlacht, nicht des Kampagnenspeichers.
## Es gibt kein Speichersystem für laufende Schlachten; alte Felder ("skills",
## "skill_points") werden beim Laden ignoriert.
##
## Speicherort: `EB_PROGRESS_PATH` (Tests/QA) oder `user://campaign_progress.json`.
## In Headless-Tests wird nur mit gesetztem `EB_PROGRESS_PATH` geschrieben.

const SAVE_VERSION := 3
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
	_levels[key] = entry
	_unlocked[key] = true
	_unlock_next_after(planet_id, level_id)
	return true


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
