extends TestCase
## Phase 2: Kampagnen-Speichersystem.
## Prüft SaveManager (Slots, Validierung, Backups, Migration, Versionen), Kampagnenrekorde
## und Medaillen, individuelle Einheitenfortschritte (zwei Ahsokas), Checkpoints und
## Autosaves im echten Spiel sowie Speichern/Laden über komplett neue Game-Instanzen
## (echte Dateien in einem temporären Speicherordner, kein Legacy-Modus).

const MAIN_SCENE := preload("res://scenes/main.tscn")
const SAVE_TEST_DIR := "user://test_save_system_slots"
const LEGACY_FILE := "user://test_save_system_slots/legacy_source.json"
const BLOCKED_FILE := "user://test_save_system_blocked"
const TEST_SETTINGS_PATH := "user://test_save_system_settings.cfg"
const NO_LEGACY_FILE := "user://test_save_system_slots/no_legacy.json"

var _game: Game = null
var _orig_save_dir := ""
var _orig_progress := ""
var _orig_settings := ""


func before_each() -> void:
	_orig_save_dir = OS.get_environment("EB_SAVE_DIR")
	_orig_progress = OS.get_environment("EB_PROGRESS_PATH")
	_orig_settings = OS.get_environment("EB_SETTINGS_PATH")
	_remove_file(LEGACY_FILE + ".pre_save_system.bak")
	_remove_file(BLOCKED_FILE)
	_remove_file(TEST_SETTINGS_PATH)
	_remove_file(NO_LEGACY_FILE)
	_remove_file(LEGACY_FILE)
	_wipe_dir(SAVE_TEST_DIR)
	DirAccess.make_dir_recursive_absolute(SAVE_TEST_DIR)
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
	OS.set_environment("EB_SAVE_DIR", SAVE_TEST_DIR)
	# Wichtig: keinen echten user://-Fortschritt des Nutzers als Legacy-Quelle verwenden.
	OS.set_environment("EB_PROGRESS_PATH", NO_LEGACY_FILE)
	_game = null


func after_each() -> void:
	if _game != null:
		root.remove_child(_game)
		_game.free()
		_game = null
	GameSettings.release_actions()
	Engine.time_scale = 1.0
	_wipe_dir(SAVE_TEST_DIR)
	_remove_file(LEGACY_FILE + ".pre_save_system.bak")
	_remove_file(BLOCKED_FILE)
	_remove_file(TEST_SETTINGS_PATH)
	_remove_file(NO_LEGACY_FILE)
	_remove_file(LEGACY_FILE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_TEST_DIR))
	OS.set_environment("EB_SAVE_DIR", _orig_save_dir)
	OS.set_environment("EB_PROGRESS_PATH", _orig_progress)
	OS.set_environment("EB_SETTINGS_PATH", _orig_settings)


# --- Helfer ---------------------------------------------------------------------------

func _remove_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _wipe_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while not name.is_empty():
		if not dir.current_is_dir():
			dir.remove(name)
		name = dir.get_next()
	dir.list_dir_end()


func _write_raw(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()


func _read_raw(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	return f.get_as_text()


func _make_game() -> Game:
	var g := MAIN_SCENE.instantiate() as Game
	root.add_child(g)
	g.settings.data["graphics"]["display_mode"] = "window"
	return g


func _dispose_game(g: Game) -> void:
	if g == null:
		return
	if g.get_parent() != null:
		g.get_parent().remove_child(g)
	g.free()
	GameSettings.release_actions()
	if _game == g:
		_game = null


func _child_with_requires(type_id: String, required: String) -> String:
	for nid in SkillTrees.node_ids(type_id):
		if str(SkillTrees.node(type_id, nid).get("requires", "")) == required:
			return nid
	return ""


func _kill_wave(game: Game) -> void:
	for enemy in game.get_active_enemies():
		enemy.take_damage(1000000000.0)
	for route_id in RouteData.ORDER:
		var route_path := game.map.get_route_path(route_id)
		if route_path == null:
			continue
		for child in route_path.get_children():
			var e := child as Enemy
			if e != null and e.is_dying():
				e.advance(10.0)


func _run_wave_to_completion(game: Game) -> void:
	check(game.start_wave(), "Welle startet")
	game.wave_manager.advance(1000.0)
	check(game.get_active_enemy_count() > 0, "Gegner der Welle wurden erzeugt")
	_kill_wave(game)


func _tower_snapshots(game: Game) -> Array:
	var out: Array = []
	for child in game.towers_root.get_children():
		var tower := child as Tower
		if tower == null:
			continue
		var p: TowerProgress = tower.get_progress()
		out.append({
			"uid": p.uid, "type": tower.get_type(),
			"pos": [tower.global_position.x, tower.global_position.z],
			"rotation_y": tower.rotation.y,
			"level": p.level, "xp": p.xp, "points": p.available_points(),
			"unlocked": p.unlocked.duplicate(), "mods": p.mods().duplicate(true),
			"stats": tower.stats.duplicate(true),
		})
	return out


func _fresh_progress_with_echo() -> CampaignProgress:
	var p := CampaignProgress.new()
	p.complete("hoth", "echo_base", {"best_wave": 10, "lives_left": 15, "medals": 4, "rating": "A", "rating_score": 480, "objectives": {"base_defender": true}})
	return p


# --- 1. SaveManager: Slots, Überschreiben, Löschen ------------------------------------

func test_save_manager_slots_create_save_load_delete_overwrite() -> void:
	var sm := SaveManager.new()
	check(not SaveManager.legacy_compat_mode(), "Normalmodus mit EB_SAVE_DIR")
	check(sm.storage_allowed())
	# Neue Kampagne in Slot 1; belegter Platz wird ohne Bestätigung abgelehnt.
	var r1 := sm.create_new_campaign(1)
	check(bool(r1.get("ok", false)), "Neue Kampagne Slot 1")
	check(str(r1.get("status", "")) == "created")
	check(FileAccess.file_exists(sm.slot_path(1)))
	var blocked := sm.create_new_campaign(1)
	check(not bool(blocked.get("ok", false)), "Belegter Slot wird nicht ohne overwrite überschrieben")
	check(str(blocked.get("error", "")) == "occupied")
	# Frische Kampagne: Level 1 frei, Level 2 gesperrt, keine Abschlüsse.
	var fresh := sm.load_slot(1)
	check(bool(fresh.get("ok", false)))
	var fresh_progress := CampaignProgress.new()
	fresh_progress.from_dict((fresh["data"] as Dictionary)["campaign_data"])
	check(fresh_progress.is_unlocked("hoth", "echo_base"))
	check(not fresh_progress.is_unlocked("hoth", "whiteout_canyon"))
	check_eq(fresh_progress.unlocked_levels("hoth").size(), 1)
	# Slot 2 mit eigenem Fortschritt; Slots beeinflussen sich nicht.
	check(bool(sm.create_new_campaign(2).get("ok", false)))
	var p1 := CampaignProgress.new()
	p1.complete("hoth", "echo_base", {"best_wave": 10, "lives_left": 18, "medals": 3, "rating": "B", "rating_score": 390, "best_time_seconds": 420.0, "medal_tier": "bronze"})
	var p2 := _fresh_progress_with_echo()
	p2.complete("hoth", "whiteout_canyon", {"best_wave": 10, "lives_left": 12, "medals": 2, "rating": "C", "rating_score": 260, "best_time_seconds": 610.0, "medal_tier": "bronze"})
	var saved1 := sm.save_slot(1, p1, {"last_planet_id": "hoth", "last_level_id": "echo_base", "playtime_seconds": 120.5}, {})
	check(bool(saved1.get("ok", false)), "Slot 1 gespeichert")
	var saved2 := sm.save_slot(2, p2, {"last_planet_id": "hoth", "last_level_id": "whiteout_canyon", "playtime_seconds": 400.0}, {})
	check(bool(saved2.get("ok", false)), "Slot 2 gespeichert")
	check(not FileAccess.file_exists(sm.tmp_path(1)), "Keine temporäre Datei bleibt zurück")
	# Dateiformat auf der Platte prüfen (echte Datei, kein internes Objekt).
	var disk_r1: Dictionary = JSON.parse_string(_read_raw(sm.slot_path(1)))
	check_eq(int(disk_r1["save_version"]), SaveManager.SAVE_VERSION)
	check_eq(int(disk_r1["slot_id"]), 1)
	check(not str(disk_r1["created_at"]).is_empty() and not str(disk_r1["last_saved_at"]).is_empty())
	for key in ["save_version", "slot_id", "created_at", "last_saved_at", "campaign_data", "level_progress", "active_checkpoint", "mission_records"]:
		check(disk_r1.has(key), "Envelope-Schlüssel %s vorhanden" % key)
	check_eq((disk_r1["campaign_data"] as Dictionary).keys().size(), 3, "CampaignProgress bleibt Version-3-Format mit 3 Schlüsseln")
	check_eq(int((disk_r1["campaign_data"] as Dictionary)["version"]), CampaignProgress.SAVE_VERSION)
	check((disk_r1["mission_records"] as Dictionary).has("hoth/echo_base"), "mission_records enthält den Levelrekord")
	var l1 := sm.load_slot(1)
	var l2 := sm.load_slot(2)
	check(bool(l1.get("ok", false)) and bool(l2.get("ok", false)))
	var lp1 := CampaignProgress.new()
	lp1.from_dict((l1["data"] as Dictionary)["campaign_data"])
	var lp2 := CampaignProgress.new()
	lp2.from_dict((l2["data"] as Dictionary)["campaign_data"])
	check(lp1.is_completed("hoth", "echo_base") and not lp1.is_completed("hoth", "whiteout_canyon"), "Slot 1 unabhängig")
	check(lp2.is_completed("hoth", "echo_base") and lp2.is_completed("hoth", "whiteout_canyon"), "Slot 2 unabhängig")
	check_almost_eq(float(((l1["data"] as Dictionary)["level_progress"] as Dictionary)["playtime_seconds"]), 120.5, 0.001)
	check_almost_eq(float(((l2["data"] as Dictionary)["level_progress"] as Dictionary)["playtime_seconds"]), 400.0, 0.001)
	check(str(((l1["data"] as Dictionary)["level_progress"] as Dictionary)["last_level_id"]) == "echo_base")
	check(((l1["data"] as Dictionary)["active_checkpoint"] as Dictionary).is_empty())
	# Slot-Infos für die UI.
	var info1 := sm.slot_info(1)
	check(bool(info1.get("occupied", false)) and not bool(info1.get("empty", false)))
	check_eq(int(info1.get("completed_levels", 0)), 1)
	check_eq(int(info1.get("total_levels", 0)), 6)
	check_eq(int(info1.get("progress_pct", 0)), 17)
	check_eq(str(info1.get("planet_name", "")), "Hoth")
	check_eq(str(info1.get("last_level_id", "")), "echo_base")
	check_eq(str(info1.get("campaign_status", "")), "Aktiv · 1 / 6 Missionen")
	check_eq(str(info1.get("best_medal_tier", "")), "bronze")
	check_almost_eq(float(info1.get("playtime_seconds", 0.0)), 120.5, 0.001)
	check_eq(str(sm.slot_info(3).get("status", "")), "empty")
	check(bool(sm.slot_info(3).get("empty", false)))
	# Letzter Slot / Fortsetzen.
	check_eq(sm.last_slot(), 2)
	check_eq(sm.continue_slot(), 2)
	check(sm.set_last_slot(1))
	check_eq(sm.continue_slot(), 1)
	# Überschreiben: bisheriger Stand wird gesichert, created_at bleibt erhalten.
	var original_created := str(disk_r1["created_at"])
	var p1b := CampaignProgress.new()
	p1b.from_dict(p1.to_dict())
	p1b.complete("hoth", "whiteout_canyon", {"best_wave": 10, "lives_left": 10, "medals": 1, "rating": "C", "rating_score": 200, "best_time_seconds": 300.0, "medal_tier": "bronze"})
	var saved1b := sm.save_slot(1, p1b, {"last_level_id": "whiteout_canyon", "playtime_seconds": 200.0}, {})
	check(bool(saved1b.get("ok", false)))
	check(bool(saved1b.get("backup_available", false)), "Sicherung des vorherigen Stands vorhanden")
	check(FileAccess.file_exists(sm.backup_path(1)))
	check(str((saved1b["data"] as Dictionary)["created_at"]) == original_created, "created_at bleibt erhalten")
	var bak_raw: Variant = JSON.parse_string(_read_raw(sm.backup_path(1)))
	check(bak_raw is Dictionary, "Sicherungsdatei ist lesbares JSON")
	var bak_progress := CampaignProgress.new()
	bak_progress.from_dict((bak_raw as Dictionary)["campaign_data"])
	check(bak_progress.is_completed("hoth", "echo_base") and not bak_progress.is_completed("hoth", "whiteout_canyon"), "Sicherung enthält den vorherigen Stand")
	var now_progress := CampaignProgress.new()
	now_progress.from_dict(((saved1b["data"] as Dictionary)["campaign_data"] as Dictionary))
	check(now_progress.is_completed("hoth", "whiteout_canyon"))
	# Überschreiben einer belegten Kampagne über create_new_campaign nur mit overwrite.
	var blocked_overwrite := sm.create_new_campaign(1)
	check(not bool(blocked_overwrite.get("ok", false)))
	check(bool(sm.create_new_campaign(1, true).get("ok", false)), "Overwrite nach Bestätigung")
	check(not FileAccess.file_exists(sm.backup_path(1)), "Gelöschter Slot hinterlässt keine alte Sicherung")
	var reset_progress := CampaignProgress.new()
	reset_progress.from_dict((((sm.load_slot(1)["data"] as Dictionary)["campaign_data"]) as Dictionary))
	check(not reset_progress.is_completed("hoth", "echo_base"), "Neue Kampagne beginnt frisch")
	# Löschen.
	check(sm.set_last_slot(2))
	var del := sm.delete_slot(2)
	check(bool(del.get("ok", false)))
	check_eq(int(sm.slot_info(2).get("completed_levels", 0)), 0)
	check(bool(sm.slot_info(2).get("empty", false)))
	check(not FileAccess.file_exists(sm.slot_path(2)))
	check_eq(sm.last_slot(), 0, "Gelöschter letzter Slot wird zurückgesetzt")
	check_eq(sm.continue_slot(), 0)
	check(not bool(sm.load_slot(9).get("ok", false)), "Ungültige Slot-ID wird abgelehnt")
	check(not bool(sm.save_slot(0, p1).get("ok", false)))


# --- 2. Beschädigte Dateien, Sicherung, Validierung, fehlgeschlagenes Speichern --------

func test_save_manager_corrupt_backup_validation_and_write_failure() -> void:
	var sm := SaveManager.new()
	check(bool(sm.create_new_campaign(1).get("ok", false)))
	var p_v1 := _fresh_progress_with_echo()
	check(bool(sm.save_slot(1, p_v1, {"last_level_id": "echo_base"}, {}).get("ok", false)))
	var main_text := _read_raw(sm.slot_path(1))
	# Zweiter Stand (mit whiteout) -> Sicherung enthält v1.
	var p_v2 := CampaignProgress.new()
	p_v2.from_dict(p_v1.to_dict())
	p_v2.complete("hoth", "whiteout_canyon", {"best_wave": 10, "lives_left": 11, "medals": 2, "rating": "B", "rating_score": 320, "medal_tier": "bronze"})
	check(bool(sm.save_slot(1, p_v2, {"last_level_id": "whiteout_canyon"}, {}).get("ok", false)))
	check(_read_raw(sm.backup_path(1)).contains("echo_base"), "Sicherung enthält Stand v1")
	# Hauptdatei beschädigen: kein Absturz, verständliche Meldung, Sicherung angeboten.
	_write_raw(sm.slot_path(1), "{ das ist kein JSON")
	var broken := sm.load_slot(1)
	check(not bool(broken.get("ok", false)))
	check_eq(str(broken.get("status", "")), "corrupt")
	check(bool(broken.get("backup_available", false)))
	check(str(broken.get("message", "")).length() > 5, "Verständliche Fehlermeldung")
	var info := sm.slot_info(1)
	check(bool(info.get("corrupt", false)))
	check(not bool(info.get("empty", false)))
	check(bool(info.get("backup_available", false)))
	check_eq(str(info.get("campaign_status", "")), "Beschädigt")
	check_eq(sm.continue_slot(), 0, "Beschädigter letzter Slot blockiert Fortsetzen")
	# Sicherung wiederherstellen: v1 kommt zurück, beschädigte Datei wird beiseitegelegt.
	var restored := sm.restore_backup(1)
	check(bool(restored.get("ok", false)), "Sicherung wiederhergestellt")
	check_eq(str(restored.get("status", "")), "recovered")
	check(FileAccess.file_exists(sm.corrupt_path(1)), "Beschädigte Datei archiviert")
	var after := sm.load_slot(1)
	check(bool(after.get("ok", false)))
	var after_progress := CampaignProgress.new()
	after_progress.from_dict((after["data"] as Dictionary)["campaign_data"])
	check(after_progress.is_completed("hoth", "echo_base") and not after_progress.is_completed("hoth", "whiteout_canyon"), "Wiederhergestellter Stand entspricht v1")
	# Ungültige / manipulierte Daten werden abgelehnt (keine unkontrollierten Werte).
	var base := sm.build_envelope(1, p_v2, {"last_level_id": "whiteout_canyon"}, {})
	check(sm.validate_envelope(base, 1).is_empty(), "Gültiger Envelope besteht Validierung")
	check_eq(base.keys().size(), 8)
	var missing := base.duplicate(true)
	missing.erase("campaign_data")
	missing.erase("slot_id")
	check(not sm.validate_envelope(missing, 1).is_empty(), "Fehlende Pflichtfelder werden erkannt")
	check(not sm.validate_envelope(base, 2).is_empty(), "Falsche Slot-ID in der Datei wird erkannt")
	var bad_campaign := base.duplicate(true)
	bad_campaign["campaign_data"] = "kaputt"
	check(not sm.validate_envelope(bad_campaign, 1).is_empty(), "Falscher Datentyp campaign_data")
	var bad_level := base.duplicate(true)
	((bad_level["level_progress"] as Dictionary))["last_level_id"] = "gibt_es_nicht"
	check(not sm.validate_envelope(bad_level, 1).is_empty(), "Unbekannte Level-ID wird abgelehnt")
	var bad_credit := base.duplicate(true)
	bad_credit["active_checkpoint"] = {
		"planet_id": "hoth", "level_id": "echo_base", "completed_waves": 2, "next_wave": 3,
		"credits": -500, "lives": 99999, "max_lives": 20, "towers": [{"uid": 1, "type": "unbekannt", "xp": 5, "level": 1, "unlocked": [], "pos": [0, 0]}],
	}
	check(not sm.validate_envelope(bad_credit, 1).is_empty(), "Ungültige Werte im Checkpoint werden abgelehnt")
	# Manipulierte Datei auf der Platte: Laden schlägt sauber fehl.
	check(bool(sm.save_slot(2, p_v1, {}, {}).get("ok", false)))
	var disk2: Dictionary = JSON.parse_string(_read_raw(sm.slot_path(2)))
	(disk2["active_checkpoint"] as Dictionary)["towers"] = [{"uid": 1, "type": "ahsoka", "pos": [0.0, 0.0], "level": 9, "xp": 999999999, "unlocked": ["garbage"]}]
	(disk2["level_progress"] as Dictionary)["last_level_id"] = "nicht_vorhanden"
	_write_raw(sm.slot_path(2), JSON.stringify(disk2))
	var bad2 := sm.load_slot(2)
	check(not bool(bad2.get("ok", false)) and str(bad2.get("status", "")) == "corrupt")
	# Unbekannte zusätzliche Felder werden ignoriert; kaputte Einzelwerte bereinigt.
	var future := base.duplicate(true)
	future["zukunftsfeld"] = {"x": 1}
	check(sm.validate_envelope(future, 1).is_empty(), "Unbekanntes Zusatzfeld ist zulässig")
	check(not sm.sanitize_envelope(future).has("zukunftsfeld"), "Unbekanntes Feld wird entfernt")
	# Direkte Bereinigung manipulierter Checkpoint-Daten (Schutz vor unkontrollierten Werten).
	var dirty_data := base.duplicate(true)
	dirty_data["active_checkpoint"] = {
		"planet_id": "hoth", "level_id": "echo_base", "completed_waves": 3, "credits": 250, "lives": 18, "max_lives": 20,
		"towers": [
			{"uid": 7, "type": "ahsoka", "pos": [-15.0, 2.0], "xp": 999999, "unlocked": ["unbekannter_knoten", "ahsoka_a1", "ahsoka_a1"], "extra": true},
			{"uid": 7, "type": "clone_trooper", "pos": [-12.0, 2.0], "xp": 10, "unlocked": []},
			{"uid": 8, "type": "unbekannt", "pos": [0.0, 0.0], "xp": 10, "unlocked": []},
		],
		"objectives": {"states": {"gibt_es_nicht": {"status": "completed"}, "base_defender": {"status": "quatsch", "progress": 99999999}}},
	}
	var clean := sm.sanitize_envelope(dirty_data)
	check_eq(clean.keys().size(), 8)
	var cp: Dictionary = clean["active_checkpoint"]
	check_eq((cp["towers"] as Array).size(), 1, "Doppelte uid und unbekannter Einheitentyp werden verworfen")
	var t0: Dictionary = (cp["towers"] as Array)[0]
	check_eq(int(t0["uid"]), 7)
	check_eq(int(t0["xp"]), SkillTrees.max_xp(), "XP wird auf gültigen Höchstwert begrenzt")
	check_eq(int(t0["level"]), SkillTrees.level_for_xp(SkillTrees.max_xp()), "Level wird aus XP neu berechnet")
	var unlocked: Array = t0["unlocked"]
	check(not unlocked.has("unbekannter_knoten"), "Unbekannter Skill-Knoten wird verworfen")
	check_eq(unlocked.count("ahsoka_a1"), 1, "Doppelter Skill-Knoten wird verworfen")
	check_eq(cp["completed_waves"], 3)
	check_eq(cp["next_wave"], 4)
	var states: Dictionary = (cp["objectives"] as Dictionary)["states"]
	check(not states.has("gibt_es_nicht"))
	check_eq(str((states["base_defender"] as Dictionary)["status"]), MissionObjectives.STATUS_PENDING, "Ungültiger Zielstatus wird bereinigt")
	# Schreibfehler: Zielordner ist eine Datei -> Speichern schlägt fehl, nichts wird beschädigt.
	var before_main := _read_raw(sm.slot_path(1))
	_write_raw(BLOCKED_FILE, "wichtig")
	OS.set_environment("EB_SAVE_DIR", BLOCKED_FILE)
	var fail := sm.save_slot(1, p_v1, {}, {})
	check(not bool(fail.get("ok", false)), "Speichern in nicht beschreibbaren Ordner schlägt fehl")
	check(not str(fail.get("message", "")).is_empty(), "Fehlermeldung vorhanden")
	var fail_error := str(fail.get("error", ""))
	check(fail_error == "dir_failed" or fail_error == "write_failed", "Fehlercode nennt den Schreibfehler: %s" % fail_error)
	OS.set_environment("EB_SAVE_DIR", SAVE_TEST_DIR)
	check_eq(_read_raw(BLOCKED_FILE), "wichtig", "Blockierende Datei bleibt unverändert")
	check_eq(_read_raw(sm.slot_path(1)), before_main, "Bestehender Spielstand bleibt unbeschädigt")
	check(bool(sm.load_slot(1).get("ok", false)))


# --- 3. Migration der bisherigen CampaignProgress-Datei -------------------------------

func test_legacy_migration_is_backed_up_preserved_and_idempotent() -> void:
	var legacy := CampaignProgress.new()
	legacy.complete("hoth", "echo_base", {"best_wave": 10, "lives_left": 14, "medals": 3, "rating": "B", "rating_score": 350, "objectives": {"base_defender": true, "efficient_defense": true}})
	legacy.complete("hoth", "whiteout_canyon", {"best_wave": 10, "lives_left": 7, "medals": 2, "rating": "C", "rating_score": 240, "objectives": {"base_defender": true}})
	check(legacy.save_to_file(LEGACY_FILE), "Bisherige Fortschrittsdatei geschrieben")
	var legacy_text := _read_raw(LEGACY_FILE)
	OS.set_environment("EB_PROGRESS_PATH", LEGACY_FILE)
	var sm := SaveManager.new()
	check(not SaveManager.legacy_compat_mode(), "Mit EB_SAVE_DIR kein Legacy-Kompatibilitätsmodus")
	check(sm.last_slot() == 0)
	var migrated := sm.migrate_legacy_if_needed()
	check(bool(migrated.get("migrated", false)), "Migration ausgeführt")
	check_eq(int(migrated.get("slot_id", 0)), 1)
	# Sicherung VOR der Migration existiert und ist identisch; Original bleibt erhalten.
	var backup_path := sm.save_dir().path_join(SaveManager.LEGACY_BACKUP_FILE)
	check(FileAccess.file_exists(backup_path), "Sicherung der alten Datei vorhanden")
	check_eq(_read_raw(backup_path), legacy_text, "Sicherung ist byte-identisch")
	check(FileAccess.file_exists(LEGACY_FILE + ".pre_save_system.bak"), "Zweite Sicherung neben dem Original")
	check_eq(_read_raw(LEGACY_FILE), legacy_text, "Originaldatei bleibt unangetastet")
	# Alle Freischaltungen, Abschlüsse, Ziele und Wertungen übernommen.
	var loaded := sm.load_slot(1)
	check(bool(loaded.get("ok", false)))
	var p := CampaignProgress.new()
	p.from_dict((loaded["data"] as Dictionary)["campaign_data"])
	check(p.is_completed("hoth", "echo_base") and p.is_completed("hoth", "whiteout_canyon"))
	check(p.is_unlocked("hoth", "frozen_lake"), "Nächstes Level bleibt freigeschaltet")
	check_eq(p.best_medals("hoth", "echo_base"), 3)
	check_eq(p.best_rating("hoth", "echo_base"), "B")
	check_eq(p.best_rating("hoth", "whiteout_canyon"), "C")
	check(p.completed_objectives("hoth", "echo_base").has("efficient_defense"))
	check_eq(sm.last_slot(), 1)
	check_eq(str(sm.slot_info(1).get("last_level_id", "")), "frozen_lake", "Vorgeschlagenes Level ist das nächste offene")
	check_eq(str(sm.slot_info(1).get("campaign_status", "")), "Aktiv · 2 / 6 Missionen")
	var loaded_lp: Dictionary = (loaded["data"] as Dictionary)["level_progress"]
	check(str(loaded_lp.get("migrated_from", "")).begins_with("campaign_progress_v"))
	# Idempotent: zweiter Aufruf ändert nichts.
	var second := sm.migrate_legacy_if_needed()
	check(not bool(second.get("migrated", false)))
	check_eq(str(second.get("reason", "")), "slots_exist")
	check_eq(_read_raw(backup_path), legacy_text)
	var again := sm.load_slot(1)
	check(bool(again.get("ok", false)))
	var p2 := CampaignProgress.new()
	p2.from_dict((again["data"] as Dictionary)["campaign_data"])
	check_eq(p2.best_medals("hoth", "echo_base"), 3)
	check_eq(p2.unlocked_levels("hoth").size(), 3)
	# Fällt Migration bei kaputter Altdatei sauber zurück? (kein Absturz, kein Slot angelegt)
	OS.set_environment("EB_SAVE_DIR", SAVE_TEST_DIR.path_join("kaputt"))
	_write_raw(LEGACY_FILE, "kein json")
	var sm_bad := SaveManager.new()
	var bad := sm_bad.migrate_legacy_if_needed()
	check(not bool(bad.get("migrated", false)))
	check_eq(str(bad.get("reason", "")), "legacy_invalid")
	check_eq(sm_bad.last_slot(), 0)


# --- 4. Versionierte Migration künftiger/älterer Formate --------------------------------

func test_versioned_migration_v0_and_future_version() -> void:
	var sm := SaveManager.new()
	var legacy := CampaignProgress.new()
	legacy.complete("hoth", "echo_base", {"best_wave": 10, "lives_left": 16, "medals": 2, "rating": "B", "rating_score": 300, "objectives": {"base_defender": true}})
	# Version 0: reine CampaignProgress-Datei (Version 3, 3 Schlüssel) direkt als slot_2.json.
	_write_raw(sm.slot_path(2), JSON.stringify(legacy.to_dict()))
	var res := sm.load_slot(2)
	check(bool(res.get("ok", false)), "Version-0-Datei wird migriert und geladen")
	var p := CampaignProgress.new()
	p.from_dict((res["data"] as Dictionary)["campaign_data"])
	check(p.is_completed("hoth", "echo_base") and p.is_unlocked("hoth", "whiteout_canyon"))
	# Einmalige Speicherung im neuen Format mit Sicherung der alten Datei.
	var disk: Dictionary = JSON.parse_string(_read_raw(sm.slot_path(2)))
	check_eq(int(disk["save_version"]), SaveManager.SAVE_VERSION)
	check_eq(int(disk["slot_id"]), 2)
	check(FileAccess.file_exists(sm.backup_path(2)), "Alte Datei wurde als Sicherung erhalten")
	# Fehlende optionale Felder werden ergänzt.
	var v0_partial: Dictionary = legacy.to_dict()
	v0_partial.erase("unlocked")
	var migrated_partial := sm._migrate_envelope(v0_partial, 3)
	check(bool(migrated_partial.get("ok", false)))
	var clean_partial := sm.sanitize_envelope(migrated_partial["data"] as Dictionary)
	check(sm.validate_envelope(clean_partial, 3).is_empty())
	check_eq(int(clean_partial["save_version"]), 1)
	# Version 0 als Envelope ohne save_version.
	var no_version := sm.build_envelope(3, legacy, {}, {})
	no_version.erase("save_version")
	no_version.erase("active_checkpoint")
	no_version.erase("mission_records")
	no_version.erase("created_at")
	_write_raw(sm.slot_path(3), JSON.stringify(no_version))
	var res3 := sm.load_slot(3)
	check(bool(res3.get("ok", false)), "Envelope ohne optionale Felder wird ergänzt")
	check_eq(int(res3["data"]["save_version"]), 1)
	# Neuere Spielversion: kontrolliert ablehnen, Datei nicht überschreiben.
	var future := sm.build_envelope(1, legacy, {}, {})
	future["save_version"] = 99
	_write_raw(sm.slot_path(1), JSON.stringify(future))
	var future_text := _read_raw(sm.slot_path(1))
	var res_future := sm.load_slot(1)
	check(not bool(res_future.get("ok", false)))
	check_eq(str(res_future.get("status", "")), "corrupt")
	check(str(res_future.get("message", "")).to_lower().contains("neueren"))
	check_eq(_read_raw(sm.slot_path(1)), future_text, "Zukünftige Datei bleibt unangetastet")


# --- 5. Kampagnenfortschritt, Rekorde, Medaillen, drei unabhängige Slots ----------------

func test_campaign_records_medals_all_levels_and_three_independent_slots() -> void:
	# Bewertungskriterien: klar und nachvollziehbar.
	check_eq(CampaignProgress.medal_tier_for(false, 20, 20, 7, 7, true), "", "Niederlage ergibt keine Stufe")
	check_eq(CampaignProgress.medal_tier_for(true, 5, 20, 0, 7, false), "bronze")
	check_eq(CampaignProgress.medal_tier_for(true, 12, 20, 0, 7, false), "bronze", "Silber braucht optionale Ziele")
	check_eq(CampaignProgress.medal_tier_for(true, 13, 20, 3, 7, false), "silver", "Silber: 65 % Leben + 3 Ziele")
	check_eq(CampaignProgress.medal_tier_for(true, 17, 20, 5, 7, false), "silver", "Ohne Boss kein Gold")
	check_eq(CampaignProgress.medal_tier_for(true, 17, 20, 5, 7, true), "gold", "Gold: Boss, 85 % Leben, 5 Ziele")
	check_eq(CampaignProgress.medal_tier_for(true, 16, 20, 5, 7, true), "silver", "Unter 85 % Leben kein Gold")
	check_eq(CampaignProgress.medal_tier_for(true, 20, 20, 1, 7, true), "bronze", "1 von 7 Zielen reicht nicht für Silber")
	check_eq(CampaignProgress.medal_tier_for(true, 20, 20, 2, 3, true), "gold", "2 von 3 Zielen reichen für Gold")
	check_eq(CampaignProgress.medal_tier_for(true, 20, 20, 1, 3, true), "silver", "Silber: 1 von 3 Zielen")
	check_eq(CampaignProgress.medal_display_name("gold"), "Gold")
	check_eq(CampaignProgress.medal_display_name("silver"), "Silber")
	check_eq(CampaignProgress.medal_display_name("bronze"), "Bronze")
	# Rekorde: besserer Versuch aktualisiert, schlechterer überschreibt nicht.
	var p := CampaignProgress.new()
	check(not p.is_completed("hoth", "echo_base"))
	check(p.is_unlocked("hoth", "echo_base"))
	check(not p.is_unlocked("hoth", "whiteout_canyon"))
	check(p.complete("hoth", "echo_base", {"best_wave": 10, "lives_left": 15, "medals": 3, "rating": "B", "rating_score": 350, "best_time_seconds": 420.0, "medal_tier": "silver", "objectives": {"base_defender": true, "heavy_threat": true}}))
	check(p.is_unlocked("hoth", "whiteout_canyon"), "Sieg schaltet Level 2 frei")
	check_eq(p.success_count("hoth", "echo_base"), 1)
	check_eq(p.attempt_count("hoth", "echo_base"), 1)
	check_eq(p.best_lives("hoth", "echo_base"), 15)
	check_almost_eq(p.best_time_seconds("hoth", "echo_base"), 420.0, 0.001)
	check_eq(p.best_medal_tier("hoth", "echo_base"), "silver")
	check(p.record_failure("hoth", "echo_base"), "Niederlage wird vermerkt")
	check_eq(p.success_count("hoth", "echo_base"), 1)
	check_eq(p.failure_count("hoth", "echo_base"), 1)
	check_eq(p.attempt_count("hoth", "echo_base"), 2)
	check(p.is_completed("hoth", "echo_base"), "Niederlage setzt Abschluss nicht zurück")
	# Schlechterer Sieg: langsamere Zeit, weniger Leben, weniger Medaillen, Bronze, 1 Ziel.
	p.complete("hoth", "echo_base", {"best_wave": 10, "lives_left": 6, "medals": 1, "rating": "C", "rating_score": 120, "best_time_seconds": 700.0, "medal_tier": "bronze", "objectives": {"efficient_defense": true}})
	check_eq(p.best_lives("hoth", "echo_base"), 15, "Schlechterer Versuch überschreibt Leben nicht")
	check_almost_eq(p.best_time_seconds("hoth", "echo_base"), 420.0, 0.001, "Langsamere Zeit überschreibt Bestzeit nicht")
	check_eq(p.best_rating("hoth", "echo_base"), "B")
	check_eq(p.best_medals("hoth", "echo_base"), 3)
	check_eq(p.best_medal_tier("hoth", "echo_base"), "silver", "Bronze überschreibt Silber nicht")
	check(p.completed_objectives("hoth", "echo_base").has("heavy_threat"), "Frühere Ziele bleiben erhalten")
	check(p.completed_objectives("hoth", "echo_base").has("efficient_defense"), "Neue Ziele kommen hinzu")
	check_eq(p.success_count("hoth", "echo_base"), 2)
	check_eq(p.attempt_count("hoth", "echo_base"), 3)
	# Besserer Sieg: Gold + Bestzeit + Bestwert Leben.
	p.complete("hoth", "echo_base", {"best_wave": 10, "lives_left": 19, "medals": 6, "rating": "S", "rating_score": 600, "best_time_seconds": 300.0, "medal_tier": "gold", "objectives": {"tactical_specialist": true}})
	check_eq(p.best_lives("hoth", "echo_base"), 19)
	check_almost_eq(p.best_time_seconds("hoth", "echo_base"), 300.0, 0.001)
	check_eq(p.best_medal_tier("hoth", "echo_base"), "gold")
	check_eq(p.best_rating("hoth", "echo_base"), "S")
	check_eq(p.best_medals("hoth", "echo_base"), 6)
	check_eq(p.success_count("hoth", "echo_base"), 3)
	check_eq(p.highest_medal_tier("hoth"), "gold")
	# Erneut spielen setzt nichts zurück, alle sechs Level in Reihenfolge.
	var ids := CampaignData.level_ids_for("hoth")
	check_eq(ids.size(), 6, "Sechs Hoth-Level")
	var expected_unlocked := ["echo_base"]
	for level_id in ids:
		check(p.is_unlocked("hoth", level_id), "%s ist freigeschaltet" % level_id)
		check(p.complete("hoth", level_id, {"best_wave": 10, "lives_left": 17, "medals": 5, "rating": "A", "rating_score": 520, "best_time_seconds": 420.0 + float(expected_unlocked.size()) * 10.0, "medal_tier": "silver", "objectives": {"base_defender": true}}), "%s abgeschlossen" % level_id)
		if expected_unlocked.size() < ids.size():
			expected_unlocked.append(ids[expected_unlocked.size()])
		check(p.is_completed("hoth", level_id))
		var next_index := ids.find(level_id) + 1
		if next_index < ids.size():
			check(p.is_unlocked("hoth", ids[next_index]), "%s schaltet %s frei" % [level_id, ids[next_index]])
	check_eq(p.unlocked_levels("hoth").size(), 6)
	# Drei Speicherplätze mit unterschiedlichem Fortschritt, echte Dateien.
	var sm := SaveManager.new()
	check(bool(sm.create_new_campaign(1).get("ok", false)))
	check(bool(sm.create_new_campaign(2).get("ok", false)))
	check(bool(sm.create_new_campaign(3).get("ok", false)))
	var slot1_progress := CampaignProgress.new()
	slot1_progress.from_dict(p.to_dict())
	var slot2_progress := _fresh_progress_with_echo()
	# Slot 3 bleibt frisch.
	check(bool(sm.save_slot(1, slot1_progress, {"last_level_id": "echo_base", "playtime_seconds": 1500.0}, {}).get("ok", false)))
	check(bool(sm.save_slot(2, slot2_progress, {"last_level_id": "echo_base", "playtime_seconds": 90.0}, {}).get("ok", false)))
	# Neu laden über frische SaveManager-Instanz (nur Dateien).
	var sm2 := SaveManager.new()
	var info1 := sm2.slot_info(1)
	var info2 := sm2.slot_info(2)
	var info3 := sm2.slot_info(3)
	check_eq(int(info1.get("completed_levels", 0)), 6)
	check_eq(str(info1.get("campaign_status", "")), "Kampagne abgeschlossen")
	check_eq(int(info1.get("progress_pct", 0)), 100)
	check_eq(str(info1.get("best_medal_tier", "")), "gold")
	check_eq(int(info1.get("medals_total", 0)), 6 + 5 * 5, "Beste Medaillen je Level summiert")
	check_eq(int(info2.get("completed_levels", 0)), 1)
	check_eq(str(info2.get("campaign_status", "")), "Aktiv · 1 / 6 Missionen")
	check_eq(int(info3.get("completed_levels", 0)), 0)
	check_eq(str(info3.get("campaign_status", "")), "Neue Kampagne · Mission 01 bereit")
	check(bool(info3.get("occupied", false)), "Frische Kampagne ist belegt, nicht leer")
	var l1 := sm2.load_slot(1)
	var l2 := sm2.load_slot(2)
	var rp1 := CampaignProgress.new()
	rp1.from_dict((l1["data"] as Dictionary)["campaign_data"])
	rp1.apply_mission_records((l1["data"] as Dictionary)["mission_records"] as Dictionary)
	var rp2 := CampaignProgress.new()
	rp2.from_dict((l2["data"] as Dictionary)["campaign_data"])
	check_eq(rp1.best_lives("hoth", "echo_base"), 19)
	check_eq(rp1.best_medal_tier("hoth", "echo_base"), "gold")
	check_almost_eq(rp1.best_time_seconds("hoth", "echo_base"), 300.0, 0.001)
	check_eq(rp1.success_count("hoth", "echo_base"), 4, "3 Siege + erneuter Durchlauf")
	check_eq(rp1.failure_count("hoth", "echo_base"), 1)
	check_eq(rp1.best_rating("hoth", "echo_base"), "S")
	check_eq(rp1.attempt_count("hoth", "frozen_lake"), 1)
	check(rp2.is_completed("hoth", "echo_base") and not rp2.is_completed("hoth", "whiteout_canyon"))
	check_eq(rp2.best_medal_tier("hoth", "echo_base"), "")
	check_eq(rp2.attempt_count("hoth", "echo_base"), 1)
	check_eq(rp2.unlocked_levels("hoth").size(), 2, "Slot 2 hat nur Level 1+2 freigeschaltet")
	# Galaxie-Detailtext zeigt Medaillenstufe, Bestwert und Bestzeit.
	var details := GalaxyPlanetData.mission_details("hoth", "echo_base", rp1)
	check(str(details.get("record_text", "")).contains("Stufe Gold"))
	check(str(details.get("record_text", "")).contains("Bestwert 19 Leben"))
	check(str(details.get("record_text", "")).contains("Bestzeit 05:00"))
	check_eq(int(details.get("attempts", 0)), 5)


# --- 6. Individuelle Einheitenfortschritte (zwei Ahsokas) --------------------------------

func test_tower_progress_two_ahsokas_individual_and_single_application() -> void:
	TowerProgress.reset_uid_counter()
	var a := TowerProgress.new("ahsoka")
	var b := TowerProgress.new("ahsoka")
	var xp_a := float(SkillTrees.xp_for_level(5)) + 25.0
	var xp_b := float(SkillTrees.xp_for_level(3)) + 10.0
	a.add_xp(xp_a)
	b.add_xp(xp_b)
	check_eq(a.level, 5, "Ahsoka 1 erreicht Stufe 5")
	check_eq(b.level, 3, "Ahsoka 2 erreicht Stufe 3")
	var a_child := _child_with_requires("ahsoka", "ahsoka_a1")
	check(not a_child.is_empty(), "Kindknoten von ahsoka_a1 vorhanden")
	check(a.unlock("ahsoka_a1"), "Ahsoka 1 lernt a1")
	check(a.unlock(a_child), "Ahsoka 1 lernt %s" % a_child)
	check(b.unlock("ahsoka_b1"), "Ahsoka 2 lernt b1")
	check(a.uid != b.uid, "Unterschiedliche Instanz-IDs")
	check(a.unlocked != b.unlocked, "Unterschiedliche Skill Trees")
	check(not b.has_skill("ahsoka_a1"), "Keine Übertragung zwischen Einheiten")
	check_eq(a.available_points(), 4 - a.spent_points())
	# Speichern (reine Daten) und in frische Instanzen laden – Level aus XP neu berechnet.
	var data_a := a.to_save_dict()
	var data_b := b.to_save_dict()
	check(data_a.has("uid") and data_a.has("type") and data_a.has("xp") and data_a.has("unlocked") and data_a.has("level"))
	check(not data_a.has("_mods"), "Keine gecachten Modifikatoren in den Speicherdaten")
	var a_restored := TowerProgress.new("ahsoka")
	var b_restored := TowerProgress.new("ahsoka")
	# Manipuliertes Level wird ignoriert: nur XP zählt.
	data_a["level"] = 2
	a_restored.restore_from_save(data_a)
	b_restored.restore_from_save(data_b)
	check_eq(a_restored.uid, a.uid)
	check_eq(b_restored.uid, b.uid)
	check_eq(a_restored.xp, a.xp)
	check_eq(a_restored.level, a.level, "Stufe wird aus XP berechnet, nicht aus gespeichertem Level")
	check_eq(b_restored.xp, b.xp)
	check_eq(b_restored.level, b.level)
	check_eq(a_restored.available_points(), a.available_points())
	check_eq(b_restored.available_points(), b.available_points())
	check_eq(a_restored.unlocked, a.unlocked)
	check_eq(b_restored.unlocked, b.unlocked)
	# Modifikatoren werden nicht doppelt angewendet: identisch zur frisch berechneten Referenz.
	var reference_a := TowerProgress.new("ahsoka")
	reference_a.add_xp(xp_a)
	reference_a.unlock("ahsoka_a1")
	reference_a.unlock(a_child)
	reference_a.restore_from_save(a_restored.to_save_dict())
	check_eq(a_restored.mods(), reference_a.mods(), "Modifikatoren nach erneutem Laden identisch (nicht doppelt)")
	check(TowerProgress._next_uid > a.uid and TowerProgress._next_uid > b.uid, "UID-Zähler bleibt über gespeicherten IDs")
	# Verkauf/Entfernung: Ahsoka 2 verschwindet, Ahsoka 1 bleibt unberührt; Neubau startet frisch.
	b_restored = null
	var fresh := TowerProgress.new("ahsoka")
	check_eq(fresh.xp, 0)
	check_eq(fresh.level, 1)
	check(fresh.unlocked.is_empty(), "Neue Einheit erbt keine Fähigkeiten")
	check(a_restored.has_skill("ahsoka_a1"), "Andere Einheit behält ihren Fortschritt")
	check(fresh.uid != a_restored.uid)
	# Bereinigung ungültiger Knoten: unbekannt, zu teuer, ohne Voraussetzung, doppelt.
	var dirty := {"uid": 500, "type": "ahsoka", "xp": SkillTrees.xp_for_level(2) + 1.0, "unlocked": ["quatsch", "ahsoka_a2", "ahsoka_a1", "ahsoka_a1", "ahsoka_b1", 7]}
	var s := TowerProgress.new("ahsoka")
	s.restore_from_save(dirty)
	check_eq(s.level, 2)
	check(not s.has_skill("quatsch"))
	check(not s.has_skill("ahsoka_a2"), "Knoten ohne Voraussetzung wird verworfen")
	check_eq(s.unlocked.count("ahsoka_a1"), 1)
	check_eq(s.unlocked.size(), 1, "Nur ein bezahlbarer gültiger Knoten bei einem Skillpunkt")
	check_eq(s.uid, 500)
	# Falscher Einheitentyp wird ignoriert.
	var wrong := TowerProgress.new("clone_trooper")
	wrong.restore_from_save(data_a)
	check_eq(wrong.xp, 0, "Fremddaten werden nicht übernommen")
	check_eq(wrong.level, 1)
	check(wrong.unlocked.is_empty())


# --- 7. Checkpoint im echten Spiel, Neustart über neue Game-Instanz ---------------------

func test_checkpoint_autosave_manual_pending_and_restart_continue() -> void:
	_game = _make_game()
	var sm := _game.get_save_manager()
	check_not_null(sm)
	# Fortsetzen im Hauptmenü ist ohne Spielstand deaktiviert.
	check(_game.main_menu.get_button("continue").disabled, "Fortsetzen ohne Spielstand deaktiviert")
	check(_game.main_menu.get_button("slots") != null, "Button Kampagne laden vorhanden")
	# Neue Kampagne in Slot 1 und Level 1 starten.
	var created := sm.create_new_campaign(1)
	check(bool(created.get("ok", false)))
	_game._apply_save_data(created["data"] as Dictionary, 1, false)
	check_eq(_game.get_active_slot(), 1)
	_game.start_new_game("echo_base")
	check_eq(_game.mode, Game.Mode.PLAYING)
	_game.economy.earn(3000)
	# Drei Einheiten platzieren: zwei Ahsokas mit getrenntem Fortschritt, ein Klon (wird verkauft).
	check(_game.place_tower_at(Vector2(-15.0, 2.0), "ahsoka"), "Ahsoka 1 platziert")
	check(_game.place_tower_at(Vector2(-12.0, 2.0), "ahsoka"), "Ahsoka 2 platziert")
	check(_game.place_tower_at(Vector2(-9.0, 2.0), "clone_trooper"), "Klon platziert")
	var ahsoka_a := _game.towers_root.get_child(0) as Tower
	var ahsoka_b := _game.towers_root.get_child(1) as Tower
	var clone_sold := _game.towers_root.get_child(2) as Tower
	var a_child := _child_with_requires("ahsoka", "ahsoka_a1")
	# Fortschritt über die echten Turm-Schnittstellen (Werte/Modifikatoren werden aktualisiert).
	ahsoka_a.add_xp(float(SkillTrees.xp_for_level(5)) + 25.0)
	ahsoka_b.add_xp(float(SkillTrees.xp_for_level(3)) + 10.0)
	check(ahsoka_a.unlock_skill("ahsoka_a1"), "Ahsoka 1 lernt a1")
	check(ahsoka_a.unlock_skill(a_child), "Ahsoka 1 lernt %s" % a_child)
	check(ahsoka_b.unlock_skill("ahsoka_b1"), "Ahsoka 2 lernt b1")
	var pa := ahsoka_a.get_progress()
	var pb := ahsoka_b.get_progress()
	check_eq(pa.level, 5)
	check_eq(pb.level, 3)
	# Klon verkaufen: Fortschritt verschwindet mit der Einheit, Neubau startet bei Null.
	clone_sold.add_xp(400.0)
	check(clone_sold.get_level() > 1)
	_game.set_selected_tower(clone_sold)
	_game.hud.sell_pressed.emit()
	check_eq(_game.towers_root.get_child_count(), 2, "Verkaufte Einheit entfernt")
	var credits_after_sell := _game.economy.resources
	check(_game.place_tower_at(Vector2(-9.0, 2.0), "clone_trooper"), "Neuer Klon platziert")
	var clone_new := _game.towers_root.get_child(2) as Tower
	check_eq(clone_new.get_level(), 1, "Neue Einheit erbt kein Level")
	check_eq(clone_new.get_progress().xp, 0, "Neue Einheit erbt keine XP")
	check(clone_new.get_progress().unlocked.is_empty(), "Neue Einheit erbt keine Fähigkeiten")
	_game.set_selected_tower(null)
	# --- Welle 1: während der Welle manuell speichern -> nur vorgemerkt ---
	check(_game.start_wave(), "Welle 1 startet")
	check(_game.wave_manager.is_wave_active())
	_game.open_pause_menu()
	check(_game.pause_menu.is_open())
	_game.pause_menu.get_button("save").pressed.emit()
	check(_game._manual_save_pending, "Speicherung für Wellenende vorgemerkt")
	check(_game.pause_menu.get_save_status_text().contains("vorgemerkt"), "Pausenmenü sagt die Wahrheit")
	check(not _game.pause_menu.get_save_status_text().contains("gespeichert."), "Kein falsches Speicherversprechen")
	var during_wave := sm.load_slot(1)
	check(bool(during_wave.get("ok", false)))
	check(((during_wave["data"] as Dictionary)["active_checkpoint"] as Dictionary).is_empty(), "Während der Welle entsteht kein Checkpoint")
	check_eq(_game.hud.get_save_indicator_text(), "SPEICHERUNG VORGEMERKT")
	_game.pause_menu.get_button("resume").pressed.emit()
	check(not _game.pause_menu.is_open())
	check(not _game._paused_for_menu, "Spiel läuft nach Fortsetzen weiter")
	# Welle abschließen -> vorgemerkte Speicherung wird am sicheren Punkt ausgeführt.
	_game.wave_manager.advance(1000.0)
	check(_game.get_active_enemy_count() > 0)
	_kill_wave(_game)
	check(not _game.wave_manager.is_wave_active(), "Welle 1 abgeschlossen")
	check(_game._prep_active and _game.hud.is_prep_window_visible(), "Vorbereitungsfenster nach Welle 1")
	check(not _game._manual_save_pending, "Vorgemerkte Speicherung wurde ausgeführt")
	check(_game.hud.get_save_indicator_text().to_upper().contains("SPIELSTAND GESPEICHERT"), "Autosave-Indikator sichtbar")
	check(_game.hud.get_save_indicator_text().to_upper().contains("WELLE 1"), "Indikator nennt die abgeschlossene Welle: %s" % _game.hud.get_save_indicator_text())
	check(_game.hud.is_save_indicator_visible(), "Indikator ist sichtbar")
	var disk1 := sm.load_slot(1)
	check(bool(disk1.get("ok", false)))
	var cp1: Dictionary = (disk1["data"] as Dictionary)["active_checkpoint"]
	check_eq(int(cp1.get("completed_waves", 0)), 1)
	check_eq(int(cp1.get("next_wave", 0)), 2)
	check_eq(str(cp1.get("level_id", "")), "echo_base")
	check_eq((cp1.get("towers", []) as Array).size(), 3, "Alle drei platzierten Einheiten im Checkpoint")
	var disk1_lp: Dictionary = (disk1["data"] as Dictionary)["level_progress"]
	check_eq(str(disk1_lp.get("last_level_id", "")), "echo_base")
	check_almost_eq(float(disk1_lp.get("playtime_seconds", 0.0)), float(_game._playtime_base), 0.001)
	# --- Manuelles Speichern im Vorbereitungsfenster ---
	var manual_before := str((disk1["data"] as Dictionary)["last_saved_at"])
	_game.economy.earn(111)
	_game.open_pause_menu()
	_game.pause_menu.get_button("save").pressed.emit()
	check(_game._last_save_ok, "Manuelles Speichern im Vorbereitungsfenster erfolgreich")
	check(_game.pause_menu.get_save_status_text().contains("Welle 1 abgeschlossen"), "Status nennt den gespeicherten Checkpoint")
	check(not _game._manual_save_pending)
	_game.pause_menu.get_button("resume").pressed.emit()
	var disk_manual := sm.load_slot(1)
	var cp_manual: Dictionary = (disk_manual["data"] as Dictionary)["active_checkpoint"]
	check_eq(int(cp_manual.get("completed_waves", 0)), 1)
	check_eq(int(cp_manual.get("credits", 0)), _game.economy.resources, "Aktuelle Credits im manuellen Checkpoint")
	check(str((disk_manual["data"] as Dictionary)["last_saved_at"]) >= manual_before)
	# --- Welle 2 starten, währenddessen erneut vormerken, abschließen ---
	check(_game.start_wave(), "Welle 2 startet")
	check_eq(_game.wave_manager.current_wave, 2)
	_game._on_save_pressed()
	check(_game._manual_save_pending)
	_game.wave_manager.advance(1000.0)
	_kill_wave(_game)
	check(not _game.wave_manager.is_wave_active(), "Welle 2 abgeschlossen")
	check(_game._prep_active, "Vorbereitungsfenster nach Welle 2")
	check(_game.hud.get_save_indicator_text().to_upper().contains("WELLE 2"), "Indikator nennt Welle 2")
	check(not _game._manual_save_pending)
	var disk2 := sm.load_slot(1)
	var cp2: Dictionary = (disk2["data"] as Dictionary)["active_checkpoint"]
	check_eq(int(cp2.get("completed_waves", 0)), 2)
	check_eq(int(cp2.get("next_wave", 0)), 3)
	# Erwartete Werte für den Neustart festhalten.
	var expected_towers := _tower_snapshots(_game)
	var expected_credits: int = _game.economy.resources
	var expected_lives: int = _game.economy.lives
	var expected_playtime: float = _game._playtime_base
	var expected_completed_objectives: int = _game.objectives.completed_count()
	var expected_objective_states: Dictionary = {}
	for state in _game.objectives.get_all_states():
		var sd := state as Dictionary
		expected_objective_states[str(sd["id"])] = {"status": str(sd.get("status", "")), "progress": int(sd.get("progress", 0))}
	check_eq(expected_towers.size(), 3)
	check_eq(_game.get_active_enemy_count(), 0)
	# --- Spiel vollständig schließen: Instanz freigeben, dann komplett neu starten ---
	_dispose_game(_game)
	_game = _make_game()
	check_eq(_game.get_active_slot(), 1, "Letzter Speicherplatz wurde beim Start geladen")
	var loaded_progress: CampaignProgress = _game._progress
	check(loaded_progress.is_unlocked("hoth", "echo_base"))
	check_eq(_game.mode, Game.Mode.MENU)
	check(not _game.main_menu.get_button("continue").disabled, "Fortsetzen nach Neustart aktiv")
	check(_game.main_menu.is_continue_available())
	check(has_text(_game.main_menu, "Platz 1"), "Hauptmenü zeigt den letzten Speicherplatz")
	# Fortsetzen -> zuerst ins Hauptquartier, von dort in den sicheren Checkpoint.
	_game.main_menu.get_button("continue").pressed.emit()
	check_eq(_game.mode, Game.Mode.MENU, "Fortsetzen öffnet zuerst das Hauptquartier")
	check(_game.is_headquarters_open(), "Hauptquartier nach Fortsetzen geöffnet")
	check(not _game.is_playing(), "Kein Kampf automatisch gestartet")
	check_eq(_game.current_level_id, "echo_base")
	check_eq(_game.get_active_slot(), 1)
	var hq_continue: Headquarters = _game.headquarters
	check(hq_continue.is_checkpoint_chip_visible(), "Hauptquartier meldet den unterbrochenen Einsatz")
	hq_continue.activate_station("briefing")
	check_eq(hq_continue.get_selected_mission_id(), "echo_base", "Besprechung zeigt die Checkpoint-Mission")
	var resume_btn := hq_continue.get_resume_checkpoint_button()
	check_not_null(resume_btn, "Einsatz fortsetzen in der Besprechung verfügbar")
	resume_btn.pressed.emit()
	check_eq(_game.mode, Game.Mode.PLAYING, "Einsatz fortsetzen startet die Schlacht")
	check(not _game.is_headquarters_open(), "Hauptquartier nach Missionsstart geschlossen")
	check_eq(_game.current_level_id, "echo_base")
	check_eq(_game.get_active_slot(), 1)
	check_eq(_game.wave_manager.current_wave, 2, "Abgeschlossene Wellen wiederhergestellt")
	check(not _game.wave_manager.is_wave_active(), "Keine Welle läuft beim Laden")
	check(not _game._autostart, "Kein Autostart nach Checkpoint-Laden")
	check(_game._prep_active and _game.hud.is_prep_window_visible(), "Vorbereitungsfenster zwischen den Wellen")
	check(has_text(_game.hud, "Checkpoint geladen"), "Hinweis: Checkpoint geladen")
	check(has_text(_game.hud, "Welle 2") and has_text(_game.hud, "abgeschlossen"), "Vorbereitungsfenster nennt die abgeschlossene Welle")
	check_eq(_game.get_active_enemy_count(), 0, "Keine aktiven Gegner")
	check_eq(_game.economy.resources, expected_credits, "Credits wiederhergestellt")
	check_eq(_game.economy.lives, expected_lives, "Basisleben wiederhergestellt")
	check_almost_eq(_game._battle_time, float(cp2.get("battle_time", 0.0)), 0.01, "Schlachtzeit wiederhergestellt")
	check_almost_eq(_game._playtime_base, expected_playtime, 0.01, "Spielzeit übernommen")
	# Alle platzierten Einheiten: Position, Typ, Level, XP, Skillpunkte, Knoten, Modifikatoren.
	var restored_towers := _tower_snapshots(_game)
	check_eq(restored_towers.size(), 3, "Alle drei Einheiten wiederhergestellt")
	for i in expected_towers.size():
		var exp: Dictionary = expected_towers[i]
		var act: Dictionary = restored_towers[i]
		check_eq(act["uid"], exp["uid"], "Instanz-ID erhalten")
		check_eq(act["type"], exp["type"])
		check_almost_eq(float((act["pos"] as Array)[0]), float((exp["pos"] as Array)[0]), 0.01, "Position x")
		check_almost_eq(float((act["pos"] as Array)[1]), float((exp["pos"] as Array)[1]), 0.01, "Position z")
		check_almost_eq(float(act["rotation_y"]), float(exp["rotation_y"]), 0.001, "Orientierung")
		check_eq(act["level"], exp["level"], "Level erhalten")
		check_eq(act["xp"], exp["xp"], "XP erhalten")
		check_eq(act["points"], exp["points"], "Skillpunkte erhalten")
		check_eq(act["unlocked"], exp["unlocked"], "Freigeschaltete Fähigkeiten erhalten")
		check_eq(act["mods"], exp["mods"], "Modifikatoren nicht doppelt angewendet")
		check_eq(act["stats"], exp["stats"], "Werte aus Basis + Skills neu berechnet")
	var ra := _game.towers_root.get_child(0) as Tower
	var rb := _game.towers_root.get_child(1) as Tower
	check_eq(ra.get_level(), 5)
	check_eq(rb.get_level(), 3)
	check(ra.get_progress().has_skill("ahsoka_a1") and ra.get_progress().has_skill(a_child))
	check(rb.get_progress().has_skill("ahsoka_b1") and not rb.get_progress().has_skill("ahsoka_a1"))
	var rc := _game.towers_root.get_child(2) as Tower
	check_eq(rc.get_level(), 1, "Verkaufter Klon kam nicht zurück; neuer Klon bleibt Stufe 1")
	# Ziele wiederhergestellt.
	check_eq(_game.objectives.completed_count(), expected_completed_objectives)
	var restored_snap: Dictionary = _game.objectives.snapshot()
	var restored_states: Dictionary = restored_snap.get("states", {})
	for oid in expected_objective_states:
		var exp_state: Dictionary = expected_objective_states[oid]
		var act_state: Dictionary = restored_states.get(oid, {})
		check_eq(str(act_state.get("status", "")), str(exp_state["status"]), "Zielstatus %s" % oid)
		check_eq(int(act_state.get("progress", 0)), int(exp_state["progress"]), "Zielfortschritt %s" % oid)
	# Nächste Welle startet nur auf Befehl und ohne doppelte Welle.
	check(_game.start_wave(), "Nächste Welle startet auf Befehl")
	check_eq(_game.wave_manager.current_wave, 3, "Welle 3 folgt auf Welle 2 (keine doppelte Welle)")
	check(_game.wave_manager.is_wave_active())
	check(not _game._prep_active)


# --- 8. Gesamtspiel: Start, Abschluss, Rekorde, Neustart, Fortsetzen, alle sechs Level ---

func test_full_restart_campaign_flow_medals_records_and_all_six_levels() -> void:
	_game = _make_game()
	check(_game.get_active_slot() == 0)
	check(_game.main_menu.get_button("continue").disabled)
	# „Spiel starten" legt automatisch eine neue Kampagne in Slot 1 an und öffnet das Hauptquartier.
	_game.main_menu.get_button("start").pressed.emit()
	check_eq(_game.get_active_slot(), 1, "Erster freier Speicherplatz wird automatisch belegt")
	check(_game.is_headquarters_open(), "Hauptquartier öffnet sich nach neuer Kampagne")
	check_eq(_game.headquarters.get_progress_text(), "0 / 6 MISSIONEN · 0 %", "Besprechung zeigt den frischen Kampagnenstand")
	check(FileAccess.file_exists(_game.get_save_manager().slot_path(1)), "Spielstanddatei angelegt")
	# Strategietisch öffnet die bestehende Planetenauswahl; Mission 1 (Echo Base) über die Auswahl starten.
	_game.headquarters.activate_station("strategy_table")
	check(_game.galaxy_selection.is_open(), "Strategietisch öffnet die bestehende Planetenauswahl")
	_game._on_campaign_mission_started("hoth", "echo_base")
	check_eq(_game.mode, Game.Mode.PLAYING)
	check_eq(_game.current_level_id, "echo_base")
	# Sieg mit Rekord: Welle 10 abgeschlossen.
	_game._battle_time = 123.0
	_game.wave_manager.current_wave = 10
	_game._finish_battle(true)
	check(_game.is_game_over() and _game.is_victory(), "Sieg erkannt")
	check(_game.hud.is_end_overlay_visible(), "Ergebnisbildschirm sichtbar")
	var chips := _game.hud.get_end_stats_texts()
	check(chips.has("Medaillenstufe Bronze"), "Endbildschirm zeigt die Medaillenstufe")
	check(chips.has("Neuer Rekord gespeichert"), "Endbildschirm meldet den neuen Rekord")
	check(_game._last_save_ok, "Sieg wurde gespeichert")
	# Echte Datei prüfen.
	var sm := SaveManager.new()
	var disk := sm.load_slot(1)
	check(bool(disk.get("ok", false)))
	var p := CampaignProgress.new()
	p.from_dict((disk["data"] as Dictionary)["campaign_data"])
	check(p.is_completed("hoth", "echo_base"))
	check(p.is_unlocked("hoth", "whiteout_canyon"), "Level 2 nach Abschluss von Level 1 freigeschaltet")
	check_eq(p.best_medal_tier("hoth", "echo_base"), "bronze")
	check_almost_eq(p.best_time_seconds("hoth", "echo_base"), 123.0, 0.01)
	check_eq(p.success_count("hoth", "echo_base"), 1)
	var cp_after_victory: Variant = (disk["data"] as Dictionary).get("active_checkpoint", {})
	check(cp_after_victory is Dictionary and (cp_after_victory as Dictionary).is_empty(), "Checkpoint nach Sieg geleert")
	check_eq(str(((disk["data"] as Dictionary)["level_progress"] as Dictionary)["last_level_id"]), "echo_base")
	# Zurück ins Hauptmenü: Fortsetzen aktiv.
	_game._return_to_menu()
	check(_game.mode == Game.Mode.MENU, "Zurück im Menüzustand")
	check(not _game.main_menu.get_button("continue").disabled, "Fortsetzen jetzt aktiv")
	check(has_text(_game.main_menu, "Platz 1"))
	# --- Neustart: neue Game-Instanz ---
	_dispose_game(_game)
	_game = _make_game()
	check_eq(_game.get_active_slot(), 1)
	check(_game._progress.is_completed("hoth", "echo_base"), "Echo Base nach Neustart abgeschlossen")
	check(_game._progress.is_unlocked("hoth", "whiteout_canyon"), "Whiteout Canyon nach Neustart frei")
	check(not _game.main_menu.get_button("continue").disabled)
	_game.main_menu.get_button("continue").pressed.emit()
	check(_game.is_headquarters_open(), "Ohne Checkpoint öffnet Fortsetzen das Hauptquartier")
	check_eq(_game.mode, Game.Mode.MENU)
	check(not _game.is_playing(), "Kein Kampf automatisch gestartet")
	check_eq(_game.headquarters.get_progress_text(), "1 / 6 MISSIONEN · 17 %", "Hauptquartier zeigt den gespeicherten Fortschritt")
	_game.headquarters.activate_station("strategy_table")
	check(_game.galaxy_selection.is_open(), "Strategietisch öffnet die Planetenauswahl")
	check(_game.is_galaxy_from_hq(), "Auswahl kennt den Rückweg ins Hauptquartier")
	check_eq(_game.galaxy_selection.get_selected_planet(), "")
	_game.galaxy_selection.complete_transition_now()
	_game.galaxy_selection.get_hoth_button().pressed.emit()
	_game.galaxy_selection.complete_transition_now()
	check_eq(_game.galaxy_selection.get_state_name(), "ZOOMED", "Hoth über den Strategietisch ausgewählt")
	check_eq(_game.galaxy_selection.get_selected_planet(), "hoth")
	check_eq(str(_game.galaxy_selection.get_marker_meta("echo_base").get("status", "")), "completed", "Fortschritt in der Auswahl")
	check_eq(str(_game.galaxy_selection.get_marker_meta("whiteout_canyon").get("status", "")), "available")
	check_eq(str(_game.galaxy_selection.get_marker_meta("frozen_lake").get("status", "")), "locked")
	_game._on_campaign_back()
	check(_game.is_headquarters_open() and not _game.galaxy_selection.is_open(), "Zurück aus der Auswahl kehrt ins Hauptquartier zurück")
	var done_details := GalaxyPlanetData.mission_details("hoth", "echo_base", _game._progress)
	check_eq(str(done_details.get("status", "")), "completed")
	check(str(done_details.get("record_text", "")).contains("Stufe Bronze"))
	check(str(done_details.get("record_text", "")).contains("Bestzeit 02:03"))
	check_eq(str(GalaxyPlanetData.mission_details("hoth", "whiteout_canyon", _game._progress).get("status", "")), "available")
	check_eq(str(GalaxyPlanetData.mission_details("hoth", "frozen_lake", _game._progress).get("status", "")), "locked")
	# Alle sechs Hoth-Level nacheinander im echten Spiel abschließen.
	var ids := CampaignData.level_ids_for("hoth")
	check_eq(ids.size(), 6)
	var prev_level := ""
	for i in ids.size():
		var level_id := ids[i]
		var status_before := str(GalaxyPlanetData.mission_details("hoth", level_id, _game._progress).get("status", ""))
		check(status_before == "available" or status_before == "completed", "%s ist vor dem Start freigeschaltet (%s)" % [level_id, status_before])
		_game.start_new_game(level_id)
		check_eq(_game.current_level_id, level_id)
		_game._battle_time = 100.0 + float(i) * 20.0
		_game.wave_manager.current_wave = 10
		_game._finish_battle(true)
		check(_game.is_victory(), "%s gewonnen" % level_id)
		check(_game._progress.is_completed("hoth", level_id), "%s dauerhaft abgeschlossen" % level_id)
		check(_game._last_save_ok, "%s gespeichert" % level_id)
		if i + 1 < ids.size():
			check(_game._progress.is_unlocked("hoth", ids[i + 1]), "%s schaltet %s frei" % [level_id, ids[i + 1]])
		var disk_after := SaveManager.new().load_slot(1)
		check(bool(disk_after.get("ok", false)), "%s: Datei nach Sieg lesbar" % level_id)
		var p_after := CampaignProgress.new()
		p_after.from_dict((disk_after["data"] as Dictionary)["campaign_data"])
		check(p_after.is_completed("hoth", level_id), "%s in der Datei abgeschlossen" % level_id)
		check_almost_eq(p_after.best_time_seconds("hoth", level_id), 100.0 + float(i) * 20.0, 0.01)
		prev_level = level_id
	check_eq(_game._progress.unlocked_levels("hoth").size(), 6)
	check_eq(str(_game.get_save_manager().slot_info(1).get("campaign_status", "")), "Kampagne abgeschlossen")
	check_eq(int(_game.get_save_manager().slot_info(1).get("completed_levels", 0)), 6)
	check(prev_level == ids[5])
	# Erneutes Spielen eines abgeschlossenen Levels mit schlechterem Ergebnis setzt nichts zurück.
	_game.start_new_game("echo_base")
	_game._battle_time = 900.0
	_game.wave_manager.current_wave = 10
	_game._finish_battle(true)
	var chips_second := _game.hud.get_end_stats_texts()
	check(not chips_second.has("Neuer Rekord gespeichert"), "Schlechterer Versuch meldet keinen neuen Rekord")
	check_eq(_game._progress.best_medal_tier("hoth", "echo_base"), "bronze", "Beste Stufe bleibt erhalten")
	check_almost_eq(_game._progress.best_time_seconds("hoth", "echo_base"), 100.0, 0.01, "Bestzeit bleibt erhalten")
	check_eq(_game._progress.success_count("hoth", "echo_base"), 3, "Versuche werden gezählt (Erststart + Durchlauf + schlechterer Versuch)")
	# --- Dritter Start: alles aus echten Dateien geladen ---
	_dispose_game(_game)
	_game = _make_game()
	check_eq(_game._progress.unlocked_levels("hoth").size(), 6)
	for level_id in ids:
		check(_game._progress.is_completed("hoth", level_id), "%s nach drittem Start abgeschlossen" % level_id)
		var details := GalaxyPlanetData.mission_details("hoth", level_id, _game._progress)
		check_eq(str(details.get("status", "")), "completed")
		check_eq(int(details.get("attempts", 0)) >= 1, true)
	check(_game.main_menu.is_continue_available())
	# Niederlage: zählt als Fehlversuch, Abschluss bleibt, Auswahl bleibt vollständig.
	_game.main_menu.get_button("continue").pressed.emit()
	check(_game.is_headquarters_open(), "Fortsetzen öffnet das Hauptquartier")
	_game.headquarters.activate_station("strategy_table")
	check(_game.galaxy_selection.is_open(), "Strategietisch öffnet die Planetenauswahl")
	_game._on_campaign_mission_started("hoth", "echo_base")
	check_eq(_game.mode, Game.Mode.PLAYING)
	_game.wave_manager.current_wave = 3
	_game._finish_battle(false)
	check(_game.is_game_over() and not _game.is_victory())
	check(_game.hud.is_end_overlay_visible())
	check(_game._progress.is_completed("hoth", "echo_base"), "Niederlage löscht Abschluss nicht")
	check_eq(_game._progress.failure_count("hoth", "echo_base"), 1)
	check_eq(_game._progress.attempt_count("hoth", "echo_base"), 4, "3 Siege + 1 Niederlage")
	check_eq(_game._progress.unlocked_levels("hoth").size(), 6, "Alle Freischaltungen bleiben")
	check(not _game.hud.get_end_stats_texts().has("Neuer Rekord gespeichert"))
	var disk_defeat := SaveManager.new().load_slot(1)
	check(bool(disk_defeat.get("ok", false)))
	var p_def := CampaignProgress.new()
	p_def.from_dict((disk_defeat["data"] as Dictionary)["campaign_data"])
	check_eq(p_def.failure_count("hoth", "echo_base"), 1, "Niederlage dauerhaft gespeichert")
	check(p_def.is_completed("hoth", "echo_base") and p_def.is_completed("hoth", "frozen_lake"))


# --- 9. Speicherplatzmenü, Sicherheitsabfragen, Sicherung, Fehlerfall im Spiel ----------

func test_save_slots_panel_confirms_backup_restore_and_failed_save_recovery() -> void:
	_game = _make_game()
	var sm := _game.get_save_manager()
	var panel := _game.get_save_slots_panel()
	check_not_null(panel)
	check(not panel.is_open())
	# Speicherplatz-Auswahl aus dem Hauptmenü öffnen: drei leere Karten.
	_game.main_menu.get_button("slots").pressed.emit()
	check(panel.is_open(), "Speicherplatz-Auswahl geöffnet")
	check(_game.main_menu.is_open(), "Hauptmenü bleibt als Brückenkulisse sichtbar")
	for sid in range(1, 4):
		var card := panel.get_card(sid)
		check_not_null(card, "Karte für Slot %d vorhanden" % sid)
		var card_text := " ".join(collect_texts(card))
		check(card_text.contains("Nicht belegt") or card_text.contains("LEER"), "Leerer Platz %d klar gekennzeichnet" % sid)
		# Erst „Neue Kampagne" auf leerem Platz startet direkt (ohne Sicherheitsabfrage).
		var new_btn := panel.get_slot_button(sid, "new")
		check_not_null(new_btn, "Neue-Kampagne-Button für Slot %d" % sid)
		check(panel.get_slot_button(sid, "continue") == null, "Kein Fortsetzen-Button auf leerem Platz")
		check(panel.get_slot_button(sid, "delete") == null, "Kein Löschen-Button auf leerem Platz")
	# Neue Kampagne auf Slot 2 antippen -> wird angelegt, das Hauptquartier öffnet sich.
	var new2 := panel.get_slot_button(2, "new")
	new2.pressed.emit()
	check(not panel.is_open(), "Auswahl schließt nach Neustart der Kampagne")
	check(_game.get_active_slot() == 2, "Slot 2 ist aktiv")
	check(_game.is_headquarters_open(), "Hauptquartier nach neuer Kampagne")
	check_eq(_game.headquarters.get_progress_text(), "0 / 6 MISSIONEN · 0 %")
	check(FileAccess.file_exists(sm.slot_path(2)))
	# Zurück ins Hauptmenü und Auswahl erneut öffnen: Slot 2 belegt, andere leer.
	_game._return_to_menu()
	_game.main_menu.get_button("slots").pressed.emit()
	check(panel.is_open())
	var card2_text := " ".join(collect_texts(panel.get_card(2)))
	check(card2_text.contains("NEUE KAMPAGNE") or card2_text.contains("Neue Kampagne") or card2_text.contains("HOTH"), "Belegter Platz zeigt Kampagneninfos")
	check_not_null(panel.get_slot_button(2, "continue"))
	check(not panel.get_slot_button(2, "continue").disabled)
	# Überschreiben eines belegten Platzes verlangt eine Sicherheitsabfrage.
	panel.get_slot_button(2, "new").pressed.emit()
	var confirm := panel.get_confirm()
	check_not_null(confirm)
	check(confirm.is_open(), "Sicherheitsabfrage vor dem Überschreiben")
	confirm.press_cancel()
	check(not confirm.is_open())
	check(bool(sm.slot_info(2).get("occupied", false)), "Nach Abbruch bleibt der Spielstand erhalten")
	# Löschen verlangt ebenfalls eine Sicherheitsabfrage.
	panel.get_slot_button(2, "delete").pressed.emit()
	check(confirm.is_open(), "Sicherheitsabfrage vor dem Löschen")
	confirm.press_cancel()
	check(bool(sm.slot_info(2).get("occupied", false)), "Nach Abbruch nicht gelöscht")
	panel.get_slot_button(2, "delete").pressed.emit()
	check(confirm.is_open())
	confirm.press_ok()
	check(not confirm.is_open())
	check(bool(sm.slot_info(2).get("empty", false)), "Nach Bestätigung gelöscht")
	check(panel.get_banner_text().contains("gelöscht"), "Banner meldet das Löschen")
	var card2_after := " ".join(collect_texts(panel.get_card(2)))
	check(card2_after.contains("Nicht belegt") or card2_after.contains("LEER"))
	# Zurück: Der gelöschte aktive Platz wird verworfen, „Spiel starten" beginnt frisch in Slot 1.
	panel.get_back_button().pressed.emit()
	check(not panel.is_open())
	check(_game.main_menu.is_open(), "Zurück im Hauptmenü")
	check_eq(_game.get_active_slot(), 0, "Gelöschter aktiver Slot wird nicht weiterverwendet")
	check(_game.main_menu.get_button("continue").disabled, "Ohne Spielstand ist Fortsetzen deaktiviert")
	# Beschädigter Stand: Panel bietet die Sicherung an; Wiederherstellen funktioniert.
	var p_v1 := _fresh_progress_with_echo()
	check(bool(sm.create_new_campaign(1).get("ok", false)))
	check(bool(sm.save_slot(1, p_v1, {"last_level_id": "echo_base"}, {}).get("ok", false)))
	var p_v2 := CampaignProgress.new()
	p_v2.from_dict(p_v1.to_dict())
	p_v2.complete("hoth", "whiteout_canyon", {"best_wave": 10, "lives_left": 9, "medals": 1, "rating": "C", "rating_score": 180, "medal_tier": "bronze"})
	check(bool(sm.save_slot(1, p_v2, {"last_level_id": "whiteout_canyon"}, {}).get("ok", false)))
	_write_raw(sm.slot_path(1), "kaputt!")
	_game.main_menu.get_button("slots").pressed.emit()
	check(panel.is_open())
	var card1_text := " ".join(collect_texts(panel.get_card(1)))
	check(card1_text.contains("Beschädigt") or card1_text.contains("BESCHÄDIGT"), "Beschädigter Platz ist gekennzeichnet")
	var restore_btn := panel.get_slot_button(1, "restore")
	check_not_null(restore_btn, "Sicherung-wiederherstellen-Button angeboten")
	check(not restore_btn.disabled)
	restore_btn.pressed.emit()
	check(panel.get_banner_text().contains("Sicherung wiederhergestellt"), "Banner meldet Wiederherstellung")
	var loaded := sm.load_slot(1)
	check(bool(loaded.get("ok", false)), "Slot 1 nach Wiederherstellung wieder ladbar")
	var loaded_p := CampaignProgress.new()
	loaded_p.from_dict((loaded["data"] as Dictionary)["campaign_data"])
	check(loaded_p.is_completed("hoth", "echo_base") and not loaded_p.is_completed("hoth", "whiteout_canyon"), "Sicherung entspricht dem vorherigen Stand")
	check_not_null(panel.get_slot_button(1, "continue"), "Wiederhergestellter Platz ist fortsetzbar")
	panel.get_back_button().pressed.emit()
	# Beschädigter letzter Platz: Fortsetzen stürzt nicht ab, sondern öffnet die Auswahl mit Meldung.
	check(bool(sm.set_last_slot(1)))
	_write_raw(sm.slot_path(1), "noch kaputter")
	# Neue Game-Instanz: Laden beim Start darf nicht abstürzen.
	_dispose_game(_game)
	_game = _make_game()
	check(_game.mode == Game.Mode.MENU)
	check(_game.main_menu.get_button("continue").disabled, "Beschädigter Stand aktiviert Fortsetzen nicht")
	_game._on_continue_pressed()
	check(_game.get_save_slots_panel().is_open(), "Auswahl öffnet sich mit Fehlermeldung")
	check(_game.get_save_slots_panel().get_banner_text().length() > 5, "Verständliche Fehlermeldung bei beschädigtem Stand")
	check(_game.get_save_slots_panel().is_banner_visible())
	# Sicherung über das Panel wiederherstellen und Kampagne fortsetzen.
	var restore_btn2 := _game.get_save_slots_panel().get_slot_button(1, "restore")
	check_not_null(restore_btn2)
	restore_btn2.pressed.emit()
	check(_game.get_save_slots_panel().get_banner_text().contains("wiederhergestellt"))
	var cont_btn := _game.get_save_slots_panel().get_slot_button(1, "continue")
	check_not_null(cont_btn)
	cont_btn.pressed.emit()
	check(not _game.get_save_slots_panel().is_open())
	check(_game.is_headquarters_open(), "Fortsetzen öffnet das Hauptquartier mit wiederhergestelltem Fortschritt")
	check(_game._progress.is_completed("hoth", "echo_base"))
	check_eq(_game.headquarters.get_progress_text(), "1 / 6 MISSIONEN · 17 %")
	_game.headquarters.activate_station("strategy_table")
	check(_game.galaxy_selection.is_open(), "Strategietisch öffnet die bestehende Planetenauswahl")
	_game.galaxy_selection.complete_transition_now()
	_game.galaxy_selection.get_hoth_button().pressed.emit()
	_game.galaxy_selection.complete_transition_now()
	check_eq(str(_game.galaxy_selection.get_marker_meta("echo_base").get("status", "")), "completed", "Wiederhergestellter Fortschritt in der Auswahl")
	check_eq(str(_game.galaxy_selection.get_marker_meta("whiteout_canyon").get("status", "")), "available")
	check_eq(str(_game.galaxy_selection.get_marker_meta("frozen_lake").get("status", "")), "locked")
	# Fehlerfall im Spiel: Speichern schlägt fehl -> verständliche Meldung, kein Datenverlust, erneut möglich.
	_game.start_new_game("echo_base")
	_game.economy.earn(500)
	check(_game.place_tower_at(Vector2(-15.0, 2.0), "clone_trooper"))
	var good_dir := SAVE_TEST_DIR
	var good_before := _read_raw(sm.slot_path(1))
	_write_raw(BLOCKED_FILE, "blockiert")
	OS.set_environment("EB_SAVE_DIR", BLOCKED_FILE)
	_game.open_pause_menu()
	_game.pause_menu.get_button("save").pressed.emit()
	check(not _game._last_save_ok, "Fehlgeschlagenes Speichern wird erkannt")
	check(_game.pause_menu.get_save_status_text().contains("fehlgeschlagen"), "Pausenmenü zeigt den Fehler")
	check(_game.pause_menu.get_save_status_text().contains("erneut versuchen"))
	check(_game.hud.get_save_indicator_text().to_upper().contains("FEHLGESCHLAGEN"), "HUD zeigt Speichern fehlgeschlagen")
	OS.set_environment("EB_SAVE_DIR", good_dir)
	check_eq(_read_raw(sm.slot_path(1)), good_before, "Bestehender Spielstand bleibt beim Fehler unverändert")
	# Erneuter Versuch mit funktionierendem Ordner klappt sofort.
	_game.pause_menu.get_button("save").pressed.emit()
	check(_game._last_save_ok, "Erneutes Speichern erfolgreich")
	check(_game.pause_menu.get_save_status_text().contains("gespeichert"), "Erfolgsmeldung nach erneutem Speichern")
	var saved_now := sm.load_slot(1)
	check(bool(saved_now.get("ok", false)))
	check_eq((((saved_now["data"] as Dictionary)["active_checkpoint"] as Dictionary)["towers"] as Array).size(), 1, "Checkpoint mit Einheit gespeichert")
	_game.pause_menu.get_button("resume").pressed.emit()
