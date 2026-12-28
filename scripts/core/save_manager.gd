class_name SaveManager
extends RefCounted
## Eigenständige Dateiverwaltung für drei unabhängige Kampagnen-Spielstände.
##
## Der SaveManager verwaltet nur Dateien, Validierung, Migration, Backups und
## Speicherplatz-Metadaten. Kampagnenfortschritt bleibt in `CampaignProgress`,
## Einheitenfortschritt in `TowerProgress` (je platziertem Turm) und Ziele in
## `MissionObjectives` (Checkpoint-Snapshot).
##
## Ablage (Godot `user://`, niemals `res://`):
##   user://saves/slot_1.json        aktueller Spielstand Speicherplatz 1..3
##   user://saves/slot_1.bak.json    Sicherung des vorherigen Spielstands
##   user://saves/slot_1.tmp.json    temporäre Datei während des Schreibens
##   user://saves/slot_1.corrupt.json beiseitegelegte beschädigte Datei bei Wiederherstellung
##   user://saves/save_index.json    zuletzt verwendeter Speicherplatz
##   user://saves/legacy_campaign_progress.backup.json  Sicherung vor der Migration
##
## Umgebungsvariablen:
##   EB_SAVE_DIR       eigener Speicherordner (Tests/QA); schaltet den Normalmodus ein.
##   EB_PROGRESS_PATH  nur gesetzt (ohne EB_SAVE_DIR): Legacy-Kompatibilitätsmodus für
##                     bestehende Tests/QA – Speicherplatz 1 spiegelt dann die alte
##                     CampaignProgress-Datei (Format Version 3) und schreibt keine Saves.
##   Headless ohne beide Variablen: Speichern ist aus (storage_allowed() == false).
##
## Schreibstrategie: Daten validieren -> temporäre Datei schreiben -> zurücklesen und
## prüfen -> bisherigen Stand als Back-up sichern -> aktuelle Datei ersetzen ->
## Ergebnis prüfen (bei Fehler Back-up zurückspielen). Die settings.cfg wird nie berührt.

const SAVE_VERSION := 1
const SLOT_COUNT := 3
const SAVE_DIR := "user://saves"
const INDEX_FILE := "save_index.json"
const LEGACY_BACKUP_FILE := "legacy_campaign_progress.backup.json"
const MAX_FILE_BYTES := 2 * 1024 * 1024
const MAX_TOWERS := 64
const MAX_CREDITS := 1000000
const MAX_LIVES := 10000
const MAX_PLAYTIME := 100000000.0
const MAX_COUNTER := 1000000
const MAX_CHECKPOINT_WAVES := 9
const RATINGS: Array[String] = ["S", "A", "B", "C"]
const MEDAL_TIERS: Array[String] = ["bronze", "silver", "gold"]
const OBJECTIVE_STATUSES: Array[String] = ["pending", "completed", "failed"]


# --- Pfade und Umgebung ---------------------------------------------------------------

static func save_dir() -> String:
	var override := OS.get_environment("EB_SAVE_DIR")
	if not override.is_empty():
		return override
	return SAVE_DIR


## True im Legacy-Kompatibilitätsmodus (nur EB_PROGRESS_PATH gesetzt, kein EB_SAVE_DIR).
static func legacy_compat_mode() -> bool:
	return OS.get_environment("EB_SAVE_DIR").is_empty() and not OS.get_environment("EB_PROGRESS_PATH").is_empty()


static func storage_allowed() -> bool:
	if not OS.get_environment("EB_SAVE_DIR").is_empty():
		return true
	if not OS.get_environment("EB_PROGRESS_PATH").is_empty():
		return true
	return DisplayServer.get_name() != "headless"


func slot_path(slot_id: int) -> String:
	return save_dir().path_join("slot_%d.json" % slot_id)


func backup_path(slot_id: int) -> String:
	return save_dir().path_join("slot_%d.bak.json" % slot_id)


func tmp_path(slot_id: int) -> String:
	return save_dir().path_join("slot_%d.tmp.json" % slot_id)


func corrupt_path(slot_id: int) -> String:
	return save_dir().path_join("slot_%d.corrupt.json" % slot_id)


func index_path() -> String:
	return save_dir().path_join(INDEX_FILE)


func _now() -> String:
	return Time.get_datetime_string_from_system(false, true)


func _ensure_dir() -> bool:
	if DirAccess.dir_exists_absolute(save_dir()):
		return true
	return DirAccess.make_dir_recursive_absolute(save_dir()) == OK


# --- Öffentliche Speicherplatz-API ----------------------------------------------------

## Speichert Kampagnenfortschritt + Metadaten + Checkpoint in einen Speicherplatz.
## Rückgabe: {ok, status, error, message, data, path}.
func save_slot(slot_id: int, progress: CampaignProgress, meta: Dictionary = {}, checkpoint: Dictionary = {}) -> Dictionary:
	if slot_id < 1 or slot_id > SLOT_COUNT or progress == null:
		return _fail("invalid_slot", "Ungültiger Speicherplatz.")
	if not storage_allowed():
		return _fail("storage_unavailable", "Speichern ist in diesem Modus nicht verfügbar.")
	if legacy_compat_mode():
		return _save_legacy_compat(progress)
	if not _ensure_dir():
		return _fail("dir_failed", "Speicherordner konnte nicht angelegt werden.")
	var created_at := ""
	var existing := _read_json_file(slot_path(slot_id))
	if bool(existing.get("ok", false)) and (existing.get("data") is Dictionary):
		created_at = str((existing["data"] as Dictionary).get("created_at", ""))
	var envelope := build_envelope(slot_id, progress, meta, checkpoint, created_at)
	var errors := validate_envelope(envelope, slot_id)
	if not errors.is_empty():
		return _fail("invalid_data", "Spielstanddaten sind ungültig: %s" % errors[0], {"errors": errors})
	var text := JSON.stringify(envelope, "\t")
	var tmp := tmp_path(slot_id)
	if not _write_text(tmp, text):
		return _fail("write_failed", "Temporäre Speicherdatei konnte nicht geschrieben werden.")
	# Schritt 3: Schreibvorgang kontrollieren (zurücklesen und erneut validieren).
	var check := _read_json_file(tmp)
	if not bool(check.get("ok", false)) or not (check.get("data") is Dictionary) or not validate_envelope(check["data"] as Dictionary, slot_id).is_empty():
		_remove_if_exists(tmp)
		return _fail("verify_failed", "Geschriebener Spielstand konnte nicht geprüft werden.")
	# Schritt 4: Sicherung des vorherigen Spielstands erhalten.
	var main := slot_path(slot_id)
	var backup := backup_path(slot_id)
	var had_main := FileAccess.file_exists(main)
	if had_main and not _copy_file(main, backup):
		_remove_if_exists(tmp)
		return _fail("backup_failed", "Sicherung des bisherigen Spielstands ist fehlgeschlagen.")
	# Schritt 5: Neue Datei erst nach erfolgreicher Prüfung übernehmen.
	if had_main:
		DirAccess.remove_absolute(main)
	var rename_err := DirAccess.rename_absolute(tmp, main)
	if rename_err != OK:
		_remove_if_exists(tmp)
		if had_main and FileAccess.file_exists(backup):
			_copy_file(backup, main)
		return _fail("rename_failed", "Spielstand konnte nicht übernommen werden.")
	var final_check := _read_json_file(main)
	if not bool(final_check.get("ok", false)) or not (final_check.get("data") is Dictionary) or not validate_envelope(final_check["data"] as Dictionary, slot_id).is_empty():
		if had_main and FileAccess.file_exists(backup):
			_copy_file(backup, main)
		return _fail("verify_failed", "Übernommener Spielstand ist beschädigt; vorheriger Stand wiederhergestellt.")
	set_last_slot(slot_id)
	return {
		"ok": true, "status": "saved", "error": "", "message": "Spielstand gespeichert.",
		"data": final_check["data"], "path": main, "backup_available": had_main,
	}


## Lädt einen Speicherplatz. Rückgabe: {ok, status, error, message, data, backup_available}.
## status: "ok" | "empty" | "corrupt" | "recovered". Wirft nie Engine-Fehler.
func load_slot(slot_id: int) -> Dictionary:
	if slot_id < 1 or slot_id > SLOT_COUNT:
		return _fail("invalid_slot", "Ungültiger Speicherplatz.")
	if not storage_allowed():
		return _fail("storage_unavailable", "Speicher ist in diesem Modus nicht verfügbar.")
	if legacy_compat_mode():
		return _load_legacy_compat()
	var main := slot_path(slot_id)
	var backup := backup_path(slot_id)
	var backup_ok := _backup_valid(slot_id)
	if not FileAccess.file_exists(main):
		return {
			"ok": false, "status": "empty", "error": "empty", "message": "Speicherplatz ist leer.",
			"data": {}, "backup_available": backup_ok and not FileAccess.file_exists(main),
		}
	var read := _read_json_file(main)
	if not bool(read.get("ok", false)):
		_log("Spielstand %d beschädigt: %s" % [slot_id, str(read.get("error", ""))])
		return _corrupt_result("Spielstand konnte nicht gelesen werden.", backup_ok)
	if not (read.get("data") is Dictionary):
		return _corrupt_result("Spielstand hat ein ungültiges Format.", backup_ok)
	var migrated := _migrate_envelope(read["data"] as Dictionary, slot_id)
	if not bool(migrated.get("ok", false)):
		_log("Spielstand %d: %s" % [slot_id, str(migrated.get("error", ""))])
		return _corrupt_result(str(migrated.get("message", "Spielstand ist beschädigt.")), backup_ok)
	var data: Dictionary = migrated["data"]
	var errors := validate_envelope(data, slot_id)
	if not errors.is_empty():
		_log("Spielstand %d ungültig: %s" % [slot_id, ", ".join(errors.slice(0, 4))])
		return _corrupt_result("Spielstand ist beschädigt: %s" % errors[0], backup_ok, errors)
	var clean := sanitize_envelope(data)
	if int(migrated.get("migrated_from", -1)) >= 0 and int(migrated.get("migrated_from", -1)) < SAVE_VERSION:
		# Kontrollierte Migration: einmalig im neuen Format sichern (Back-up entsteht dabei).
		var resave := save_slot(slot_id, _progress_from_envelope(clean), _meta_from_envelope(clean), clean.get("active_checkpoint", {}))
		if bool(resave.get("ok", false)):
			clean = resave["data"]
	return {
		"ok": true, "status": "ok", "error": "", "message": "Spielstand geladen.",
		"data": clean, "backup_available": backup_ok or FileAccess.file_exists(backup),
	}


## Stellt den Spielstand aus der Sicherungsdatei wieder her. Die beschädigte aktuelle
## Datei wird als slot_X.corrupt.json beiseitegelegt, die Sicherung bleibt erhalten.
func restore_backup(slot_id: int) -> Dictionary:
	if slot_id < 1 or slot_id > SLOT_COUNT:
		return _fail("invalid_slot", "Ungültiger Speicherplatz.")
	if not storage_allowed() or legacy_compat_mode():
		return _fail("storage_unavailable", "Keine Sicherung verfügbar.")
	var backup := backup_path(slot_id)
	var read := _read_json_file(backup)
	if not bool(read.get("ok", false)) or not (read.get("data") is Dictionary):
		return _fail("backup_invalid", "Sicherung konnte nicht gelesen werden.")
	var migrated := _migrate_envelope(read["data"] as Dictionary, slot_id)
	if not bool(migrated.get("ok", false)):
		return _fail("backup_invalid", "Sicherung hat ein ungültiges Format.")
	var data: Dictionary = migrated["data"]
	var errors := validate_envelope(data, slot_id)
	if not errors.is_empty():
		return _fail("backup_invalid", "Sicherung ist beschädigt: %s" % errors[0])
	var clean := sanitize_envelope(data)
	var main := slot_path(slot_id)
	if FileAccess.file_exists(main):
		_copy_file(main, corrupt_path(slot_id))
	if not _write_text(main, JSON.stringify(clean, "\t")):
		return _fail("restore_failed", "Sicherung konnte nicht übernommen werden.")
	var verify := _read_json_file(main)
	if not bool(verify.get("ok", false)) or not (verify.get("data") is Dictionary) or not validate_envelope(verify["data"] as Dictionary, slot_id).is_empty():
		return _fail("restore_failed", "Wiederhergestellter Spielstand konnte nicht geprüft werden.")
	_log("Sicherung von Speicherplatz %d wiederhergestellt." % slot_id)
	return {
		"ok": true, "status": "recovered", "error": "", "message": "Sicherung wiederhergestellt.",
		"data": clean, "backup_available": true,
	}


## Löscht einen Speicherplatz samt Sicherung. Die UI muss vorher bestätigen lassen.
func delete_slot(slot_id: int) -> Dictionary:
	if slot_id < 1 or slot_id > SLOT_COUNT:
		return _fail("invalid_slot", "Ungültiger Speicherplatz.")
	if not storage_allowed():
		return _fail("storage_unavailable", "Speichern ist in diesem Modus nicht verfügbar.")
	if legacy_compat_mode():
		var legacy_path := CampaignProgress.storage_path()
		if FileAccess.file_exists(legacy_path):
			DirAccess.remove_absolute(legacy_path)
		return {"ok": true, "status": "deleted", "error": "", "message": "Spielstand gelöscht.", "data": {}}
	var index_read := _read_json_file(index_path())
	var was_last := false
	if bool(index_read.get("ok", false)) and index_read.get("data") is Dictionary:
		was_last = _int_of((index_read["data"] as Dictionary).get("last_slot", 0), 0) == slot_id
	for path in [slot_path(slot_id), backup_path(slot_id), tmp_path(slot_id), corrupt_path(slot_id)]:
		_remove_if_exists(path)
	if was_last:
		set_last_slot(0)
	return {"ok": true, "status": "deleted", "error": "", "message": "Spielstand gelöscht.", "data": {}}


## Startet eine frische Kampagne in einem Speicherplatz. Ein belegter Platz wird nur mit
## overwrite == true überschrieben (Sicherheitsabfrage in der UI).
func create_new_campaign(slot_id: int, overwrite: bool = false) -> Dictionary:
	if slot_id < 1 or slot_id > SLOT_COUNT:
		return _fail("invalid_slot", "Ungültiger Speicherplatz.")
	if not storage_allowed():
		return _fail("storage_unavailable", "Speichern ist in diesem Modus nicht verfügbar.")
	var info := slot_info(slot_id)
	if (bool(info.get("occupied", false)) or bool(info.get("corrupt", false))) and not overwrite:
		return _fail("occupied", "Dieser Speicherplatz ist bereits belegt.")
	if overwrite or bool(info.get("corrupt", false)):
		delete_slot(slot_id)
	var progress := CampaignProgress.new()
	var res := save_slot(slot_id, progress, {"last_planet_id": "hoth", "last_level_id": "", "playtime_seconds": 0.0}, {})
	if not bool(res.get("ok", false)):
		return res
	set_last_slot(slot_id)
	res["status"] = "created"
	res["message"] = "Neue Kampagne auf Speicherplatz %d gestartet." % slot_id
	return res


## Übersicht eines Speicherplatzes für Auswahlmenü und Hauptmenü.
func slot_info(slot_id: int) -> Dictionary:
	var info := {
		"slot_id": slot_id, "occupied": false, "corrupt": false, "empty": true,
		"backup_available": false, "status": "empty", "error": "", "message": "",
		"campaign_status": "Nicht belegt", "planet_id": "hoth", "planet_name": "Hoth",
		"last_level_id": "", "last_level_name": "", "next_level_id": "", "next_level_name": "",
		"completed_levels": 0, "total_levels": CampaignData.level_ids_for("hoth").size(),
		"progress_pct": 0, "playtime_seconds": 0.0, "last_saved_at": "", "created_at": "",
		"has_checkpoint": false, "checkpoint_level_id": "", "checkpoint_level_name": "",
		"checkpoint_wave": 0, "best_medal_tier": "", "medals_total": 0, "save_version": 0,
	}
	if slot_id < 1 or slot_id > SLOT_COUNT:
		return info
	var res := load_slot(slot_id)
	info["status"] = str(res.get("status", "empty"))
	info["error"] = str(res.get("error", ""))
	info["message"] = str(res.get("message", ""))
	info["backup_available"] = bool(res.get("backup_available", false))
	if str(res.get("status", "")) == "empty":
		info["empty"] = true
		if bool(info["backup_available"]):
			info["campaign_status"] = "Sicherung verfügbar"
		return info
	if not bool(res.get("ok", false)):
		info["corrupt"] = true
		info["empty"] = false
		info["campaign_status"] = "Beschädigt"
		return info
	var data: Dictionary = res["data"]
	var progress := _progress_from_envelope(data)
	var planet_id := "hoth"
	var total := CampaignData.level_ids_for(planet_id).size()
	var completed := 0
	var medals_total := 0
	var best_tier := ""
	for level_id in CampaignData.level_ids_for(planet_id):
		if progress.is_completed(planet_id, level_id):
			completed += 1
		medals_total += progress.best_medals(planet_id, level_id)
		if progress.best_medal_rank(planet_id, level_id) > CampaignProgress.medal_rank(best_tier):
			best_tier = progress.best_medal_tier(planet_id, level_id)
	var lp: Dictionary = data.get("level_progress", {}) if data.get("level_progress") is Dictionary else {}
	var last_level := str(lp.get("last_level_id", ""))
	if last_level.is_empty() or CampaignData.get_level(planet_id, last_level).is_empty():
		last_level = _suggest_level(progress, planet_id)
	var next_level := _suggest_level(progress, planet_id)
	var checkpoint: Dictionary = data.get("active_checkpoint", {}) if data.get("active_checkpoint") is Dictionary else {}
	info["occupied"] = true
	info["empty"] = false
	info["planet_id"] = planet_id
	info["planet_name"] = str(CampaignData.get_planet(planet_id).get("name", "Hoth"))
	info["last_level_id"] = last_level
	info["last_level_name"] = str(CampaignData.get_level(planet_id, last_level).get("name", last_level))
	info["next_level_id"] = next_level
	info["next_level_name"] = str(CampaignData.get_level(planet_id, next_level).get("name", next_level))
	info["completed_levels"] = completed
	info["total_levels"] = total
	info["progress_pct"] = int(round(100.0 * float(completed) / float(maxi(1, total))))
	info["playtime_seconds"] = clampf(float(lp.get("playtime_seconds", 0.0)), 0.0, MAX_PLAYTIME)
	info["last_saved_at"] = str(data.get("last_saved_at", ""))
	info["created_at"] = str(data.get("created_at", ""))
	info["best_medal_tier"] = best_tier
	info["medals_total"] = medals_total
	info["save_version"] = int(data.get("save_version", SAVE_VERSION))
	if not checkpoint.is_empty():
		var cp_level := str(checkpoint.get("level_id", last_level))
		info["has_checkpoint"] = true
		info["checkpoint_level_id"] = cp_level
		info["checkpoint_level_name"] = str(CampaignData.get_level(planet_id, cp_level).get("name", cp_level))
		info["checkpoint_wave"] = int(checkpoint.get("completed_waves", 0))
	if completed >= total and total > 0:
		info["campaign_status"] = "Kampagne abgeschlossen"
	elif completed == 0:
		info["campaign_status"] = "Neue Kampagne · Mission 01 bereit"
	else:
		info["campaign_status"] = "Aktiv · %d / %d Missionen" % [completed, total]
	return info


func list_slots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for slot_id in range(1, SLOT_COUNT + 1):
		out.append(slot_info(slot_id))
	return out


## Zuletzt verwendeter Speicherplatz (0 = keiner). Prüft, ob die Datei existiert.
func last_slot() -> int:
	# Im Legacy-Kompatibilitätsmodus (nur EB_PROGRESS_PATH, Tests/QA) gibt es keine
	# echten Speicherplätze: „Fortsetzen" bleibt aus, gespeichert wird nur die alte Datei.
	if legacy_compat_mode():
		return 0
	if not storage_allowed():
		return 0
	var read := _read_json_file(index_path())
	if bool(read.get("ok", false)) and read.get("data") is Dictionary:
		var stored := _int_of((read["data"] as Dictionary).get("last_slot", 0), 0)
		if stored == 0:
			return 0
		if stored >= 1 and stored <= SLOT_COUNT and FileAccess.file_exists(slot_path(stored)):
			return stored
	for slot_id in range(1, SLOT_COUNT + 1):
		if FileAccess.file_exists(slot_path(slot_id)):
			return slot_id
	return 0


func set_last_slot(slot_id: int) -> bool:
	if legacy_compat_mode() or not storage_allowed():
		return false
	if slot_id < 0 or slot_id > SLOT_COUNT:
		return false
	if not _ensure_dir():
		return false
	return _write_text(index_path(), JSON.stringify({"version": SAVE_VERSION, "last_slot": slot_id}, "\t"))


## Liefert den letzten gültigen Speicherplatz für „Fortsetzen" oder 0.
## Bei beschädigtem letzten Platz wird 0 geliefert; die UI bietet dann die Sicherung an.
func continue_slot() -> int:
	var slot_id := last_slot()
	if slot_id <= 0:
		return 0
	var res := load_slot(slot_id)
	if bool(res.get("ok", false)):
		return slot_id
	return 0


# --- Migration ------------------------------------------------------------------------

## Migriert die bisherige CampaignProgress-Datei einmalig nach Speicherplatz 1.
## Vorher wird der Originalinhalt gesichert; die Originaldatei bleibt unangetastet.
## Läuft nur, wenn noch kein Spielstand existiert und kein Legacy-Kompatibilitätsmodus aktiv ist.
func migrate_legacy_if_needed() -> Dictionary:
	if legacy_compat_mode():
		return {"migrated": false, "reason": "legacy_mode"}
	if not storage_allowed():
		return {"migrated": false, "reason": "storage_unavailable"}
	for slot_id in range(1, SLOT_COUNT + 1):
		if FileAccess.file_exists(slot_path(slot_id)) or FileAccess.file_exists(backup_path(slot_id)):
			return {"migrated": false, "reason": "slots_exist"}
	var legacy_path := CampaignProgress.DEFAULT_STORAGE_PATH
	var override := OS.get_environment("EB_PROGRESS_PATH")
	if not override.is_empty():
		legacy_path = override
	if not FileAccess.file_exists(legacy_path):
		return {"migrated": false, "reason": "no_legacy"}
	var read := _read_json_file(legacy_path)
	if not bool(read.get("ok", false)) or not (read.get("data") is Dictionary):
		_log("Migration übersprungen: bisherige Fortschrittsdatei ist nicht lesbar.")
		return {"migrated": false, "reason": "legacy_invalid"}
	var raw: Dictionary = read["data"]
	if not (raw.get("levels") is Dictionary):
		return {"migrated": false, "reason": "legacy_invalid"}
	if not _ensure_dir():
		return {"migrated": false, "reason": "dir_failed"}
	# Sicherung VOR der Migration; Inhalt muss exakt übereinstimmen.
	var backup_path_full := save_dir().path_join(LEGACY_BACKUP_FILE)
	if not _copy_file(legacy_path, backup_path_full) or not _copy_file(legacy_path, legacy_path + ".pre_save_system.bak"):
		_log("Migration abgebrochen: Sicherung der bisherigen Fortschrittsdatei fehlgeschlagen.")
		return {"migrated": false, "reason": "backup_failed"}
	var progress := CampaignProgress.new()
	progress.from_dict(raw)
	var suggested := _suggest_level(progress, "hoth")
	var meta := {
		"last_planet_id": "hoth", "last_level_id": suggested, "playtime_seconds": 0.0,
		"migrated_from": "campaign_progress_v%d" % _int_of(raw.get("version", 0), 0),
	}
	var res := save_slot(1, progress, meta, {})
	if not bool(res.get("ok", false)):
		_log("Migration fehlgeschlagen: %s" % str(res.get("message", "")))
		return {"migrated": false, "reason": str(res.get("error", "save_failed"))}
	set_last_slot(1)
	_log("Bisheriger Kampagnenfortschritt nach Speicherplatz 1 migriert; Sicherung: %s" % backup_path_full)
	return {
		"migrated": true, "slot_id": 1, "backup_path": backup_path_full,
		"completed": progress.unlocked_levels("hoth").size(), "unlocked": progress.is_unlocked("hoth", suggested),
	}


# --- Datenformat ----------------------------------------------------------------------

func build_envelope(slot_id: int, progress: CampaignProgress, meta: Dictionary = {}, checkpoint: Dictionary = {}, created_at: String = "") -> Dictionary:
	var now := _now()
	var progress_dict := progress.to_dict()
	var planet_id := str(meta.get("last_planet_id", "hoth"))
	if not CampaignData.has_planet(planet_id):
		planet_id = "hoth"
	var last_level := str(meta.get("last_level_id", ""))
	if not last_level.is_empty() and CampaignData.get_level(planet_id, last_level).is_empty():
		last_level = ""
	return {
		"save_version": SAVE_VERSION,
		"slot_id": slot_id,
		"created_at": created_at if not created_at.is_empty() else now,
		"last_saved_at": now,
		"campaign_data": progress_dict,
		"level_progress": {
			"last_planet_id": planet_id,
			"last_level_id": last_level,
			"playtime_seconds": clampf(float(meta.get("playtime_seconds", 0.0)), 0.0, MAX_PLAYTIME),
			"migrated_from": str(meta.get("migrated_from", "")),
			"last_played_at": str(meta.get("last_played_at", "")),
		},
		"active_checkpoint": checkpoint.duplicate(true) if not checkpoint.is_empty() else {},
		"mission_records": progress.mission_records(),
	}


## Prüft die Struktur eines Spielstands. Leere Liste = gültig.
func validate_envelope(data: Dictionary, expected_slot: int = 0) -> Array[String]:
	var errors: Array[String] = []
	if not _is_intlike(data.get("save_version", null)):
		errors.append("save_version fehlt")
	elif _int_of(data.get("save_version", 0), 0) != SAVE_VERSION:
		errors.append("save_version wird nicht unterstützt")
	if not _is_intlike(data.get("slot_id", null)):
		errors.append("slot_id fehlt")
	elif expected_slot > 0 and _int_of(data.get("slot_id", 0), 0) != expected_slot:
		errors.append("slot_id passt nicht zur Datei")
	if not (data.get("campaign_data") is Dictionary):
		errors.append("campaign_data fehlt")
	else:
		_validate_campaign_data(data["campaign_data"] as Dictionary, errors)
	if not (data.get("level_progress") is Dictionary):
		errors.append("level_progress fehlt")
	else:
		var lp: Dictionary = data["level_progress"]
		if lp.has("playtime_seconds") and (not _is_number(lp["playtime_seconds"]) or float(lp["playtime_seconds"]) < 0.0 or float(lp["playtime_seconds"]) > MAX_PLAYTIME):
			errors.append("level_progress.playtime_seconds ungültig")
		if lp.has("last_planet_id") and not str(lp["last_planet_id"]).is_empty() and not CampaignData.has_planet(str(lp["last_planet_id"])):
			errors.append("level_progress.last_planet_id unbekannt")
		if lp.has("last_level_id") and not str(lp["last_level_id"]).is_empty() and CampaignData.get_level("hoth", str(lp["last_level_id"])).is_empty():
			errors.append("level_progress.last_level_id unbekannt")
	if not (data.get("active_checkpoint") is Dictionary):
		errors.append("active_checkpoint fehlt")
	elif not (data["active_checkpoint"] as Dictionary).is_empty():
		_validate_checkpoint(data["active_checkpoint"] as Dictionary, errors)
	if not (data.get("mission_records") is Dictionary):
		errors.append("mission_records fehlt")
	elif data.get("mission_records") is Dictionary:
		var records: Dictionary = data["mission_records"]
		for key in records:
			var pid := str(key).get_slice("/", 0)
			var lid := str(key).get_slice("/", 1)
			if CampaignData.get_level(pid, lid).is_empty():
				errors.append("mission_records enthält unbekanntes Level")
				break
			if not (records[key] is Dictionary):
				errors.append("mission_records-Eintrag ist kein Objekt")
				break
	return errors


func _validate_campaign_data(campaign: Dictionary, errors: Array[String]) -> void:
	var levels: Variant = campaign.get("levels", null)
	if not (levels is Dictionary):
		errors.append("campaign_data.levels fehlt")
		return
	for key in (levels as Dictionary):
		var pid := str(key).get_slice("/", 0)
		var lid := str(key).get_slice("/", 1)
		if CampaignData.get_level(pid, lid).is_empty():
			continue
		var entry: Variant = (levels as Dictionary)[key]
		if not (entry is Dictionary):
			errors.append("Level-Eintrag %s ist kein Objekt" % str(key))
			continue
		var e: Dictionary = entry
		if e.has("completed") and not (e["completed"] is bool):
			errors.append("%s: completed ist kein Wahrheitswert" % str(key))
		if e.has("lives_left") and (not _is_intlike(e["lives_left"]) or _int_of(e["lives_left"], -1) < 0 or _int_of(e["lives_left"], 0) > MAX_LIVES):
			errors.append("%s: lives_left ungültig" % str(key))
		if e.has("best_wave") and (not _is_intlike(e["best_wave"]) or _int_of(e["best_wave"], -1) < 0 or _int_of(e["best_wave"], 0) > 10):
			errors.append("%s: best_wave ungültig" % str(key))
		if e.has("medals") and (not _is_intlike(e["medals"]) or _int_of(e["medals"], -1) < 0 or _int_of(e["medals"], 0) > 50):
			errors.append("%s: medals ungültig" % str(key))
		if e.has("rating") and not RATINGS.has(str(e["rating"])) and not str(e["rating"]).is_empty():
			errors.append("%s: rating ungültig" % str(key))
		if e.has("medal_tier") and not str(e["medal_tier"]).is_empty() and not MEDAL_TIERS.has(str(e["medal_tier"])):
			errors.append("%s: medal_tier ungültig" % str(key))
		for field in ["successes", "failures"]:
			if e.has(field) and (not _is_intlike(e[field]) or _int_of(e[field], -1) < 0 or _int_of(e[field], 0) > MAX_COUNTER):
				errors.append("%s: %s ungültig" % [str(key), field])
		if e.has("best_time_seconds") and (not _is_number(e["best_time_seconds"]) or float(e["best_time_seconds"]) < 0.0 or not is_finite(float(e["best_time_seconds"]))):
			errors.append("%s: best_time_seconds ungültig" % str(key))
	var unlocked: Variant = campaign.get("unlocked", [])
	if not (unlocked is Array):
		errors.append("campaign_data.unlocked fehlt")


func _validate_checkpoint(cp: Dictionary, errors: Array[String]) -> void:
	var level_id := str(cp.get("level_id", ""))
	if str(cp.get("planet_id", "")) != "hoth" or CampaignData.get_level("hoth", level_id).is_empty():
		errors.append("Checkpoint: unbekanntes Level")
	if not _is_intlike(cp.get("completed_waves", null)) or _int_of(cp.get("completed_waves", -1), -1) < 0 or _int_of(cp.get("completed_waves", 99), 99) > MAX_CHECKPOINT_WAVES:
		errors.append("Checkpoint: completed_waves ungültig")
	if cp.has("next_wave"):
		if not _is_intlike(cp["next_wave"]) or _int_of(cp["next_wave"], -1) != _int_of(cp.get("completed_waves", 0), 0) + 1:
			errors.append("Checkpoint: next_wave passt nicht zu completed_waves")
	if not _is_intlike(cp.get("credits", null)) or _int_of(cp.get("credits", -1), -1) < 0 or _int_of(cp.get("credits", 0), 0) > MAX_CREDITS:
		errors.append("Checkpoint: credits ungültig")
	if not _is_intlike(cp.get("lives", null)) or _int_of(cp.get("lives", -1), -1) < 0 or _int_of(cp.get("lives", 0), 0) > MAX_LIVES:
		errors.append("Checkpoint: lives ungültig")
	if not _is_intlike(cp.get("max_lives", null)) or _int_of(cp.get("max_lives", 0), 0) < 1 or _int_of(cp.get("max_lives", 0), 0) > MAX_LIVES:
		errors.append("Checkpoint: max_lives ungültig")
	elif _is_intlike(cp.get("lives", 0)) and _int_of(cp.get("lives", 0), 0) > _int_of(cp.get("max_lives", 0), 0):
		errors.append("Checkpoint: lives größer als max_lives")
	if cp.has("battle_time") and (not _is_number(cp["battle_time"]) or float(cp["battle_time"]) < 0.0 or not is_finite(float(cp["battle_time"]))):
		errors.append("Checkpoint: battle_time ungültig")
	var towers: Variant = cp.get("towers", null)
	if not (towers is Array):
		errors.append("Checkpoint: towers fehlt")
		return
	if (towers as Array).size() > MAX_TOWERS:
		errors.append("Checkpoint: zu viele Einheiten")
		return
	var seen_uids := {}
	for raw in (towers as Array):
		if not (raw is Dictionary):
			errors.append("Checkpoint: Einheit ist kein Objekt")
			continue
		var t: Dictionary = raw
		var ttype := str(t.get("type", ""))
		if not GameData.is_tower_type(ttype):
			errors.append("Checkpoint: unbekannter Einheitentyp %s" % ttype)
			continue
		if not _is_intlike(t.get("uid", null)) or _int_of(t.get("uid", 0), 0) <= 0:
			errors.append("Checkpoint: Einheiten-uid ungültig")
		else:
			var uid_value := _int_of(t.get("uid", 0), 0)
			if seen_uids.has(uid_value):
				errors.append("Checkpoint: doppelte Einheiten-uid")
			seen_uids[uid_value] = true
		var pos: Variant = t.get("pos", null)
		if not (pos is Array) or (pos as Array).size() != 2 or not _is_number((pos as Array)[0]) or not _is_number((pos as Array)[1]):
			errors.append("Checkpoint: Position ungültig")
		else:
			var limit := maxf(GameData.BOARD_HALF.x, GameData.BOARD_HALF.y) + 2.0
			var px := _to_float((pos as Array)[0])
			var pz := _to_float((pos as Array)[1])
			if not is_finite(px) or not is_finite(pz) or absf(px) > limit or absf(pz) > limit:
				errors.append("Checkpoint: Position außerhalb des Spielfelds")
		if t.has("rotation_y") and (not _is_number(t["rotation_y"]) or not is_finite(float(t["rotation_y"]))):
			errors.append("Checkpoint: Orientierung ungültig")
		if not _is_intlike(t.get("level", null)) or _int_of(t.get("level", 0), 0) < 1 or _int_of(t.get("level", 0), 0) > SkillTrees.MAX_CHARACTER_LEVEL:
			errors.append("Checkpoint: Einheiten-Level ungültig")
		if not _is_intlike(t.get("xp", null)) or _int_of(t.get("xp", -1), -1) < 0 or _int_of(t.get("xp", 0), 0) > SkillTrees.max_xp():
			errors.append("Checkpoint: Einheiten-XP ungültig")
		if not (t.get("unlocked", null) is Array):
			errors.append("Checkpoint: Skill-Liste ungültig")
	if cp.has("objectives") and not (cp["objectives"] is Dictionary):
		errors.append("Checkpoint: objectives ungültig")
	elif cp.get("objectives") is Dictionary:
		var obj: Dictionary = cp["objectives"]
		var states: Variant = obj.get("states", {})
		if not (states is Dictionary):
			errors.append("Checkpoint: Zielzustände ungültig")
		else:
			for id in (states as Dictionary):
				if not MissionObjectives.is_known_objective(str(id)) or not ((states as Dictionary)[id] is Dictionary):
					errors.append("Checkpoint: unbekanntes Ziel")
					break
				var st: Dictionary = (states as Dictionary)[id]
				if not OBJECTIVE_STATUSES.has(str(st.get("status", ""))):
					errors.append("Checkpoint: Zielstatus ungültig")
					break
		for field in ["breaches", "heavy_kills", "unit_level_max"]:
			if obj.has(field) and (not _is_intlike(obj[field]) or _int_of(obj[field], -1) < 0 or _int_of(obj[field], 0) > MAX_COUNTER):
				errors.append("Checkpoint: objectives.%s ungültig" % field)
	if cp.has("battle_stats") and not (cp["battle_stats"] is Dictionary):
		errors.append("Checkpoint: battle_stats ungültig")
	if cp.has("saved_at") and not (cp["saved_at"] is String):
		errors.append("Checkpoint: saved_at ungültig")


## Entfernt unbekannte Felder, setzt fehlende optionale Felder und repariert Einzelwerte,
## die die Validierung zulässt (z. B. XP/Level-Abweichung, ungültige Skill-Knoten).
func sanitize_envelope(data: Dictionary) -> Dictionary:
	var progress := CampaignProgress.new()
	if data.get("campaign_data") is Dictionary:
		progress.from_dict(data["campaign_data"] as Dictionary)
		if data.get("mission_records") is Dictionary:
			progress.apply_mission_records(data["mission_records"] as Dictionary)
	var lp_raw: Dictionary = data.get("level_progress", {}) if data.get("level_progress") is Dictionary else {}
	var checkpoint := {}
	if data.get("active_checkpoint") is Dictionary and not (data["active_checkpoint"] as Dictionary).is_empty():
		checkpoint = sanitize_checkpoint(data["active_checkpoint"] as Dictionary)
	var raw_last := str(lp_raw.get("last_level_id", ""))
	var last_level_clean := raw_last if raw_last.is_empty() or not CampaignData.get_level("hoth", raw_last).is_empty() else ""
	var raw_planet := str(lp_raw.get("last_planet_id", "hoth"))
	var planet_clean := raw_planet if CampaignData.has_planet(raw_planet) else "hoth"
	var clean := {
		"save_version": SAVE_VERSION,
		"slot_id": _int_of(data.get("slot_id", 1), 1),
		"created_at": str(data.get("created_at", "")),
		"last_saved_at": str(data.get("last_saved_at", "")),
		"campaign_data": progress.to_dict(),
		"level_progress": {
			"last_planet_id": planet_clean,
			"last_level_id": last_level_clean,
			"playtime_seconds": clampf(float(lp_raw.get("playtime_seconds", 0.0)), 0.0, MAX_PLAYTIME),
			"migrated_from": str(lp_raw.get("migrated_from", "")),
			"last_played_at": str(lp_raw.get("last_played_at", "")),
		},
		"active_checkpoint": checkpoint,
		"mission_records": progress.mission_records(),
	}
	return clean


func sanitize_checkpoint(cp: Dictionary) -> Dictionary:
	var level_id := str(cp.get("level_id", "echo_base"))
	if CampaignData.get_level("hoth", level_id).is_empty():
		level_id = "echo_base"
	var completed_waves := clampi(_int_of(cp.get("completed_waves", 0), 0), 0, MAX_CHECKPOINT_WAVES)
	var cp_level: Dictionary = HothLevels.get_level(level_id)
	var default_lives := int(cp_level.get("lives", GameData.START_LIVES))
	var max_lives := clampi(_int_of(cp.get("max_lives", default_lives), default_lives), 1, MAX_LIVES)
	var lives := clampi(_int_of(cp.get("lives", max_lives), max_lives), 0, max_lives)
	var towers: Array = []
	var seen_uids := {}
	var raw_towers: Variant = cp.get("towers", [])
	if raw_towers is Array:
		for raw in (raw_towers as Array):
			if towers.size() >= MAX_TOWERS:
				break
			if not (raw is Dictionary):
				continue
			var t: Dictionary = raw
			var ttype := str(t.get("type", ""))
			if not GameData.is_tower_type(ttype):
				continue
			var uid_value := _int_of(t.get("uid", 0), 0)
			if uid_value <= 0 or seen_uids.has(uid_value):
				continue
			var pos: Variant = t.get("pos", null)
			if not (pos is Array) or (pos as Array).size() != 2:
				continue
			var px := _to_float((pos as Array)[0])
			var pz := _to_float((pos as Array)[1])
			var limit := maxf(GameData.BOARD_HALF.x, GameData.BOARD_HALF.y) + 2.0
			if not is_finite(px) or not is_finite(pz) or absf(px) > limit or absf(pz) > limit:
				continue
			var xp_value := clampi(_int_of(t.get("xp", 0), 0), 0, SkillTrees.max_xp())
			var lvl := SkillTrees.level_for_xp(xp_value)
			var unlocked := TowerProgress.sanitize_unlocked(ttype, t.get("unlocked", []), lvl)
			seen_uids[uid_value] = true
			towers.append({
				"uid": uid_value, "type": ttype, "pos": [px, pz],
				"rotation_y": float(t.get("rotation_y", 0.0)) if _is_number(t.get("rotation_y", 0.0)) and is_finite(float(t.get("rotation_y", 0.0))) else 0.0,
				"level": lvl, "xp": xp_value,
				"xp_carry": clampf(float(t.get("xp_carry", 0.0)), 0.0, 0.999) if _is_number(t.get("xp_carry", 0.0)) else 0.0,
				"unlocked": unlocked,
			})
	# Ziele: nur bekannte IDs, gültige Status, geclampte Werte.
	var objectives := {}
	if cp.get("objectives") is Dictionary:
		var raw_obj: Dictionary = cp["objectives"]
		var states := {}
		var raw_states: Variant = raw_obj.get("states", {})
		if raw_states is Dictionary:
			for id in (raw_states as Dictionary):
				var key := str(id)
				if not MissionObjectives.is_known_objective(key) or not ((raw_states as Dictionary)[id] is Dictionary):
					continue
				var st: Dictionary = (raw_states as Dictionary)[id]
				var status := str(st.get("status", MissionObjectives.STATUS_PENDING))
				if not OBJECTIVE_STATUSES.has(status):
					status = MissionObjectives.STATUS_PENDING
				states[key] = {
					"status": status,
					"progress": clampi(_int_of(st.get("progress", 0), 0), 0, MAX_COUNTER),
					"progress_max": clampi(_int_of(st.get("progress_max", 1), 1), 1, MAX_COUNTER),
				}
		objectives["states"] = states
		var abilities: Array[String] = []
		if raw_obj.get("abilities_used") is Array:
			for raw_id in (raw_obj["abilities_used"] as Array):
				if raw_id is String and not str(raw_id).is_empty() and not abilities.has(str(raw_id)):
					abilities.append(str(raw_id))
		objectives["abilities_used"] = abilities
		var synergies: Array[String] = []
		if raw_obj.get("synergies_seen") is Array:
			for raw_id in (raw_obj["synergies_seen"] as Array):
				if raw_id is String and not str(raw_id).is_empty() and not synergies.has(str(raw_id)):
					synergies.append(str(raw_id))
		objectives["synergies_seen"] = synergies
		objectives["lives"] = clampi(_int_of(raw_obj.get("lives", lives), lives), 0, max_lives)
		objectives["breaches"] = maxi(0, _int_of(raw_obj.get("breaches", 0), 0))
		objectives["heavy_kills"] = maxi(0, _int_of(raw_obj.get("heavy_kills", 0), 0))
		var boss_time := float(raw_obj.get("boss_spawn_time", -1.0)) if _is_number(raw_obj.get("boss_spawn_time", -1.0)) else -1.0
		objectives["boss_spawn_time"] = boss_time if is_finite(boss_time) and boss_time >= -1.0 else -1.0
		objectives["boss_dead"] = bool(raw_obj.get("boss_dead", false))
		objectives["unit_level_max"] = clampi(_int_of(raw_obj.get("unit_level_max", 0), 0), 0, SkillTrees.MAX_CHARACTER_LEVEL)
	var raw_stats: Dictionary = cp.get("battle_stats", {}) if cp.get("battle_stats") is Dictionary else {}
	var battle_stats := {
		"credits_earned": clampi(_int_of(raw_stats.get("credits_earned", 0), 0), 0, MAX_COUNTER),
		"kills": clampi(_int_of(raw_stats.get("kills", 0), 0), 0, MAX_COUNTER),
		"enemy_deaths": clampi(_int_of(raw_stats.get("enemy_deaths", 0), 0), 0, MAX_COUNTER),
		"towers_built": clampi(_int_of(raw_stats.get("towers_built", 0), 0), 0, MAX_COUNTER),
	}
	return {
		"planet_id": "hoth", "level_id": level_id,
		"completed_waves": completed_waves, "next_wave": completed_waves + 1,
		"credits": clampi(_int_of(cp.get("credits", 0), 0), 0, MAX_CREDITS),
		"lives": lives, "max_lives": max_lives,
		"battle_time": maxf(0.0, float(cp.get("battle_time", 0.0))) if _is_number(cp.get("battle_time", 0.0)) else 0.0,
		"towers": towers, "objectives": objectives, "battle_stats": battle_stats,
		"saved_at": str(cp.get("saved_at", "")),
		"manual": bool(cp.get("manual", false)),
	}


# --- Interne Helfer -------------------------------------------------------------------

func _save_legacy_compat(progress: CampaignProgress) -> Dictionary:
	var target := CampaignProgress.storage_path()
	var text := JSON.stringify(progress.to_dict(), "\t")
	var tmp := target + ".tmp"
	if not _write_text(tmp, text):
		return _fail("write_failed", "Fortschritt konnte nicht geschrieben werden.")
	if FileAccess.file_exists(target):
		DirAccess.remove_absolute(target)
	if DirAccess.rename_absolute(tmp, target) != OK:
		_remove_if_exists(tmp)
		return _fail("rename_failed", "Fortschritt konnte nicht übernommen werden.")
	return {"ok": true, "status": "saved", "error": "", "message": "Spielstand gespeichert.", "data": progress.to_dict(), "path": target, "backup_available": false}


func _load_legacy_compat() -> Dictionary:
	var path := CampaignProgress.storage_path()
	if not FileAccess.file_exists(path):
		return {"ok": false, "status": "empty", "error": "empty", "message": "Speicherplatz ist leer.", "data": {}, "backup_available": false}
	var read := _read_json_file(path)
	if not bool(read.get("ok", false)) or not (read.get("data") is Dictionary):
		return _fail("corrupt", "Spielstand konnte nicht gelesen werden.")
	var progress := CampaignProgress.new()
	progress.from_dict(read["data"] as Dictionary)
	var now := _now()
	var data := {
		"save_version": SAVE_VERSION, "slot_id": 1, "created_at": "", "last_saved_at": now,
		"campaign_data": progress.to_dict(),
		"level_progress": {"last_planet_id": "hoth", "last_level_id": _suggest_level(progress, "hoth"), "playtime_seconds": 0.0, "migrated_from": "", "last_played_at": ""},
		"active_checkpoint": {}, "mission_records": progress.mission_records(),
	}
	return {"ok": true, "status": "ok", "error": "", "message": "Spielstand geladen.", "data": data, "backup_available": false}


func _corrupt_result(message: String, backup_available: bool, errors: Array[String] = []) -> Dictionary:
	return {
		"ok": false, "status": "corrupt", "error": "corrupt", "message": message,
		"data": {}, "backup_available": backup_available, "errors": errors,
	}


func _fail(error: String, message: String, extra: Dictionary = {}) -> Dictionary:
	var res := {"ok": false, "status": error, "error": error, "message": message, "data": {}, "backup_available": false}
	for key in extra:
		res[key] = extra[key]
	return res


## Kontrollierte Migration zwischen Datenversionen. Aktuell existiert Version 1;
## Version 0 steht für ein älteres/rohes Format (z. B. reine CampaignProgress-Daten).
func _migrate_envelope(data: Dictionary, expected_slot: int) -> Dictionary:
	var out: Dictionary = data.duplicate(true)
	var original_version := _int_of(out.get("save_version", 0), 0)
	var version := original_version
	if version > SAVE_VERSION:
		return {"ok": false, "error": "newer_version", "message": "Spielstand stammt aus einer neueren Spielversion."}
	while version < SAVE_VERSION:
		match version:
			0:
				if not out.has("campaign_data") and out.get("levels") is Dictionary:
					out = {
						"save_version": 1, "slot_id": expected_slot, "created_at": "", "last_saved_at": "",
						"campaign_data": {
							"version": _int_of(out.get("version", 1), 1),
							"levels": out.get("levels", {}),
							"unlocked": out.get("unlocked", []),
						},
						"level_progress": {}, "active_checkpoint": {}, "mission_records": {},
					}
				else:
					out["save_version"] = 1
					if not out.has("slot_id"):
						out["slot_id"] = expected_slot
				version = 1
			_:
				return {"ok": false, "error": "unsupported_version", "message": "Spielstandversion %d kann nicht migriert werden." % version}
	# Fehlende optionale Felder mit Standardwerten ergänzen (Vorwärtskompatibilität).
	if not out.has("created_at"):
		out["created_at"] = ""
	if not out.has("last_saved_at"):
		out["last_saved_at"] = ""
	if not out.has("level_progress"):
		out["level_progress"] = {}
	if not out.has("active_checkpoint"):
		out["active_checkpoint"] = {}
	if not out.has("mission_records"):
		out["mission_records"] = {}
	if not out.has("slot_id"):
		out["slot_id"] = expected_slot
	# Unbekannte Felder werden ignoriert (sanitize_envelope baut nur bekannte Schlüssel).
	return {"ok": true, "data": out, "migrated_from": original_version if original_version < SAVE_VERSION else -1}


func _progress_from_envelope(data: Dictionary) -> CampaignProgress:
	var progress := CampaignProgress.new()
	if data.get("campaign_data") is Dictionary:
		progress.from_dict(data["campaign_data"] as Dictionary)
	if data.get("mission_records") is Dictionary:
		progress.apply_mission_records(data["mission_records"] as Dictionary)
	return progress


func _meta_from_envelope(data: Dictionary) -> Dictionary:
	var lp: Dictionary = data.get("level_progress", {}) if data.get("level_progress") is Dictionary else {}
	return {
		"last_planet_id": str(lp.get("last_planet_id", "hoth")),
		"last_level_id": str(lp.get("last_level_id", "")),
		"playtime_seconds": float(lp.get("playtime_seconds", 0.0)),
		"migrated_from": str(lp.get("migrated_from", "")),
		"last_played_at": str(lp.get("last_played_at", "")),
	}


## Nächstes spielbares Level: erstes freigeschaltetes, noch nicht abgeschlossenes Level,
## sonst das letzte freigeschaltete Level (für erneutes Spielen).
func _suggest_level(progress: CampaignProgress, planet_id: String) -> String:
	var ids := CampaignData.level_ids_for(planet_id)
	var last_unlocked := ""
	for level_id in ids:
		if not progress.is_unlocked(planet_id, level_id):
			continue
		last_unlocked = level_id
		if not progress.is_completed(planet_id, level_id):
			return level_id
	if not last_unlocked.is_empty():
		return last_unlocked
	return ids[0] if not ids.is_empty() else ""


func _backup_valid(slot_id: int) -> bool:
	var backup := backup_path(slot_id)
	if not FileAccess.file_exists(backup):
		return false
	var read := _read_json_file(backup)
	if not bool(read.get("ok", false)) or not (read.get("data") is Dictionary):
		return false
	var migrated := _migrate_envelope(read["data"] as Dictionary, slot_id)
	if not bool(migrated.get("ok", false)):
		return false
	return validate_envelope(migrated["data"] as Dictionary, slot_id).is_empty()


func _read_json_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "missing"}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "error": "open_failed"}
	var length := file.get_length()
	if length <= 0 or length > MAX_FILE_BYTES:
		file.close()
		return {"ok": false, "error": "size_invalid"}
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	var err := json.parse(text)
	if err != OK or not (json.data is Dictionary):
		return {"ok": false, "error": "parse_failed"}
	return {"ok": true, "data": json.data}


func _write_text(path: String, text: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.flush()
	file.close()
	return FileAccess.file_exists(path)


func _copy_file(src: String, dst: String) -> bool:
	if not FileAccess.file_exists(src):
		return false
	var input := FileAccess.open(src, FileAccess.READ)
	if input == null:
		return false
	var bytes := input.get_buffer(input.get_length())
	input.close()
	var output := FileAccess.open(dst, FileAccess.WRITE)
	if output == null:
		return false
	output.store_buffer(bytes)
	output.flush()
	output.close()
	if not FileAccess.file_exists(dst):
		return false
	var verify := FileAccess.open(dst, FileAccess.READ)
	if verify == null:
		return false
	var ok := verify.get_length() == bytes.size()
	verify.close()
	return ok


func _remove_if_exists(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func _is_number(value: Variant) -> bool:
	return value is int or value is float


static func _is_intlike(value: Variant) -> bool:
	if value is int:
		return true
	if value is float:
		return is_finite(value) and absf(value - roundf(value)) < 0.0001
	return false


static func _to_float(value: Variant) -> float:
	if value is float:
		return value
	if value is int:
		return float(value)
	return NAN


static func _int_of(value: Variant, fallback: int = 0) -> int:
	if value is int:
		return value
	if value is float and is_finite(value):
		return int(value)
	if value is bool:
		return 1 if value else 0
	return fallback


## Protokolliert technische Details ins Log/auf die Konsole. Bewusst print statt
## push_warning: push_warning hat im fenstrierten QA-Betrieb mit umgeleitetem
## Windows-Konsolenhandle den Prozess beendet; print ist dort stabil.
func _log(message: String) -> void:
	print("SaveManager: " + message)
