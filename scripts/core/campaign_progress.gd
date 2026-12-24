class_name CampaignProgress
extends RefCounted
## Kampagnenfortschritt über Planeten und Level hinweg (Datenmodell, noch ohne
## Speicherdatei). Ein Level ist frei, wenn es das erste seines Planeten ist oder das
## vorherige Level desselben Planeten abgeschlossen wurde. Nur in CampaignData
## registrierte Planeten und Level werden akzeptiert.

var _levels: Dictionary = {}


func _stats_key(planet_id: String, level_id: String) -> String:
	return CampaignData.level_key(planet_id, level_id)


func is_known_level(planet_id: String, level_id: String) -> bool:
	return not CampaignData.get_level(planet_id, level_id).is_empty()


## True, wenn das Level betreten werden darf.
func is_unlocked(planet_id: String, level_id: String) -> bool:
	if not is_known_level(planet_id, level_id):
		return false
	var ids := CampaignData.level_ids_for(planet_id)
	for i in ids.size():
		if ids[i] != level_id:
			continue
		if i == 0:
			return true
		return is_completed(planet_id, ids[i - 1])
	return false


func is_completed(planet_id: String, level_id: String) -> bool:
	var key := _stats_key(planet_id, level_id)
	return _levels.has(key) and bool(_levels[key].get("completed", false))


## Vermerkt einen Levelabschluss mit optionalen Kennzahlen (z. B. lives_left, best_wave).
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
	_levels[key] = entry
	return true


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


func to_dict() -> Dictionary:
	return {"levels": _levels.duplicate(true)}


func from_dict(data: Dictionary) -> void:
	_levels.clear()
	var raw: Variant = data.get("levels", {})
	if not (raw is Dictionary):
		return
	for key in (raw as Dictionary):
		var planet_id := str(key).get_slice("/", 0)
		var level_id := str(key).get_slice("/", 1)
		if is_known_level(planet_id, level_id):
			var entry: Variant = (raw as Dictionary)[key]
			_levels[str(key)] = (entry as Dictionary).duplicate(true) if entry is Dictionary else {}
