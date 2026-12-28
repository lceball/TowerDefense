extends "res://tools/qa/qa_base.gd"
## Phase 2 QA (1920x1080, echtes Fenster): Kampagnen-Speichersystem.
## Leere/belegte Speicherplätze, neue Kampagne, Einheiten mit individuellem Fortschritt,
## Autosave nach Welle 1, manuelles Speichern im Vorbereitungsfenster, vorgemerkte
## Speicherung während Welle 2, kompletter Neustart mit Fortsetzen (Checkpoint geladen),
## Missionsabschluss mit Medaille/Rekord, Sicherheitsabfragen, beschädigter Stand +
## Sicherung wiederherstellen, Planetenauswahl mit Rekordanzeige.
## Arbeitet ausschließlich in EB_SAVE_DIR (temporärer Ordner aus run_qa.ps1).

var _ahsoka_child := ""
var _victory_tier := ""


func run_scenario() -> void:
	expect(not SaveManager.legacy_compat_mode(), "QA läuft im echten Speichermodus (EB_SAVE_DIR)")
	expect(game.get_save_manager() != null and game.get_save_manager().storage_allowed(), "SaveManager aktiv")
	expect(game.get_active_slot() == 0, "Frischer Start ohne Spielstand")
	await _phase_menu_and_empty_slots()
	await _phase_new_campaign_and_battle()
	await _phase_wave1_and_manual_save()
	await _phase_wave2_pending()
	await _phase_restart_and_continue()
	await _phase_victory_and_records()
	await _phase_slots_confirms_and_backup()
	await _phase_galaxy_records()


func _collect_texts(node: Node) -> Array[String]:
	var texts: Array[String] = []
	if node == null:
		return texts
	if node is Label:
		texts.append((node as Label).text)
	elif node is RichTextLabel:
		texts.append((node as RichTextLabel).text)
	elif node is Button:
		texts.append((node as Button).text)
	for child in node.get_children():
		texts.append_array(_collect_texts(child))
	return texts


## Wartet in Echtzeit – auch wenn das Spiel pausiert ist (Engine.time_scale == 0).
func _wait_real(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func _has_text(node: Node, needle: String) -> bool:
	for text in _collect_texts(node):
		if text.contains(needle):
			return true
	return false


func _refresh_window_settings() -> void:
	game.settings.data["graphics"]["display_mode"] = "window"
	game.settings.data["graphics"]["resolution"] = "1920x1080"
	game.settings.data["graphics"]["vsync"] = false
	game.settings.apply(game.settings.data, false)
	DisplayServer.window_set_size(Vector2i(1920, 1080))


func _new_game_instance() -> void:
	if game != null and is_instance_valid(game):
		game.queue_free()
	await process_frame
	await process_frame
	GameSettings.release_actions()
	game = MAIN_SCENE.instantiate() as Game
	root.add_child(game)
	await wait_frames(8)
	_refresh_window_settings()
	await wait_frames(4)


func _kill_current_wave() -> void:
	for enemy in game.get_active_enemies():
		enemy.take_damage(1000000000.0)
	for route_id in RouteData.ORDER:
		var route_path := game.map.get_route_path(route_id)
		if route_path == null:
			continue
		for child in route_path.get_children():
			var e := child as Enemy
			if e != null and e.is_dying():
				e.advance(20.0)


func _phase_menu_and_empty_slots() -> void:
	await _wait_real(1.0)
	expect(game.main_menu.get_button("continue").disabled, "Hauptmenü: Fortsetzen ohne Spielstand deaktiviert")
	expect(game.main_menu.get_button("slots") != null, "Hauptmenü: Button Kampagne laden vorhanden")
	await capture("01_main_menu_empty.png")
	game.main_menu.get_button("slots").pressed.emit()
	await _wait_real(1.35)
	var panel := game.get_save_slots_panel()
	expect(panel.is_open(), "Speicherplatz-Auswahl geöffnet")
	for sid in range(1, 4):
		var card := panel.get_card(sid)
		expect(card != null and " ".join(_collect_texts(card)).contains("Nicht belegt"), "Slot %d klar als leer gekennzeichnet" % sid)
	await capture("02_slots_empty.png")


func _phase_new_campaign_and_battle() -> void:
	var panel := game.get_save_slots_panel()
	panel.get_slot_button(1, "new").pressed.emit()
	await _wait_real(1.2)
	expect(game.get_active_slot() == 1, "Neue Kampagne in Speicherplatz 1 gestartet")
	expect(game.is_headquarters_open(), "Hauptquartier nach neuer Kampagne sichtbar")
	expect(not game.galaxy_selection.is_open(), "Planetenauswahl noch nicht geöffnet")
	await capture("03a_hq_new_campaign.png")
	game.headquarters.activate_station("strategy_table")
	await _wait_real(1.2)
	expect(game.galaxy_selection.is_open(), "Strategietisch öffnet die Planetenauswahl")
	await capture("03_galaxy_new_campaign.png")
	game._on_campaign_mission_started("hoth", "echo_base")
	await _wait_real(1.6)
	expect(game.mode == Game.Mode.PLAYING and game.current_level_id == "echo_base", "Echo Base gestartet")
	game.economy.earn(3000.0)
	expect(game.place_tower_at(Vector2(-15.0, 2.0), "ahsoka"), "Ahsoka 1 platziert")
	expect(game.place_tower_at(Vector2(-12.0, 2.0), "ahsoka"), "Ahsoka 2 platziert")
	expect(game.place_tower_at(Vector2(-9.0, 2.0), "clone_trooper"), "Klon platziert")
	var a := game.towers_root.get_child(0) as Tower
	var b := game.towers_root.get_child(1) as Tower
	var clone := game.towers_root.get_child(2) as Tower
	a.add_xp(float(SkillTrees.xp_for_level(5)) + 25.0)
	b.add_xp(float(SkillTrees.xp_for_level(3)) + 10.0)
	expect(a.unlock_skill("ahsoka_a1"), "Ahsoka 1 lernt a1")
	for nid in SkillTrees.node_ids("ahsoka"):
		if str(SkillTrees.node("ahsoka", nid).get("requires", "")) == "ahsoka_a1":
			_ahsoka_child = nid
			break
	expect(not _ahsoka_child.is_empty() and a.unlock_skill(_ahsoka_child), "Ahsoka 1 lernt Folgenknoten")
	expect(b.unlock_skill("ahsoka_b1"), "Ahsoka 2 lernt b1")
	# Klon mit XP verkaufen und frisch neu bauen: kein Fortschritt wandert mit.
	clone.add_xp(400.0)
	game.set_selected_tower(clone)
	game.hud.sell_pressed.emit()
	await wait_frames(2)
	expect(game.place_tower_at(Vector2(-9.0, 2.0), "clone_trooper"), "Klon neu platziert")
	var sold_level := (game.towers_root.get_child(2) as Tower).get_level()
	expect(sold_level == 1, "Neu gebauter Klon beginnt auf Stufe 1")
	game.set_selected_tower(a)
	await _wait_real(0.5)
	await capture("04_battle_units_ready.png")
	game.set_selected_tower(null)
	await wait_frames(2)


func _phase_wave1_and_manual_save() -> void:
	expect(game.start_wave(), "Welle 1 startet")
	game.wave_manager.advance(1000.0)
	await wait_frames(2)
	game.open_pause_menu()
	await _wait_real(0.45)
	game.pause_menu.get_button("save").pressed.emit()
	await _wait_real(0.35)
	expect(game._manual_save_pending, "Speicherung während Welle 1 vorgemerkt")
	expect(game.pause_menu.get_save_status_text().contains("vorgemerkt"), "Pausenmenü meldet Vormerkung")
	await capture("05_pause_save_pending_wave1.png")
	_kill_current_wave()
	await wait_frames(3)
	game.pause_menu.get_button("resume").pressed.emit()
	await wait_frames(4)
	await _wait_real(0.25)
	expect(not game.wave_manager.is_wave_active(), "Welle 1 abgeschlossen")
	expect(game._prep_active and game.hud.is_prep_window_visible(), "Vorbereitungsfenster nach Welle 1 sichtbar")
	expect(not game._manual_save_pending, "Vorgemerkte Speicherung nach Welle 1 ausgeführt")
	expect(game.hud.is_save_indicator_visible() and game.hud.get_save_indicator_text().to_upper().contains("WELLE 1"), "Autosave-Indikator nennt Welle 1")
	await capture("06_prep_wave1_autosaved.png")
	var disk := game.get_save_manager().load_slot(1)
	expect(bool(disk.get("ok", false)) and int(((disk["data"] as Dictionary)["active_checkpoint"] as Dictionary).get("completed_waves", -1)) == 1, "Checkpoint Welle 1 in echter Datei")
	# Manuell im Vorbereitungsfenster speichern.
	game.open_pause_menu()
	await _wait_real(0.45)
	game.pause_menu.get_button("save").pressed.emit()
	await _wait_real(0.35)
	expect(game._last_save_ok and game.pause_menu.get_save_status_text().contains("Welle 1 abgeschlossen"), "Manuelles Speichern im Vorbereitungsfenster bestätigt")
	await capture("07_pause_save_prep.png")
	game.pause_menu.get_button("resume").pressed.emit()
	await wait_frames(6)
	await _wait_real(0.2)


func _phase_wave2_pending() -> void:
	expect(game.start_wave(), "Welle 2 startet")
	game.wave_manager.advance(1000.0)
	await wait_frames(3)
	expect(game.wave_manager.current_wave == 2, "Welle 2 läuft")
	game.open_pause_menu()
	await _wait_real(0.45)
	game.pause_menu.get_button("save").pressed.emit()
	await _wait_real(0.35)
	expect(game._manual_save_pending, "Speicherung während Welle 2 vorgemerkt")
	expect(game.pause_menu.get_save_status_text().contains("Welle 1"), "Pausenmenü nennt den letzten echten Speicherpunkt")
	await capture("08_pause_save_pending_wave2.png")
	game.pause_menu.get_button("resume").pressed.emit()
	await wait_frames(4)
	_kill_current_wave()
	await wait_frames(4)
	await _wait_real(0.3)
	expect(not game._manual_save_pending and game.hud.is_prep_window_visible(), "Welle 2 abgeschlossen, Checkpoint gespeichert")
	expect(game.hud.get_save_indicator_text().to_upper().contains("WELLE 2"), "Indikator nennt Welle 2")
	await capture("09_prep_wave2_saved.png")
	var cp: Dictionary = (game.get_save_manager().load_slot(1)["data"] as Dictionary)["active_checkpoint"]
	expect(int(cp.get("completed_waves", 0)) == 2 and int(cp.get("next_wave", 0)) == 3, "Checkpoint: 2 Wellen abgeschlossen, nächste Welle 3")
	expect((cp.get("towers", []) as Array).size() == 3, "Checkpoint enthält alle 3 platzierten Einheiten")


func _phase_restart_and_continue() -> void:
	# Spiel vollständig schließen und neu starten.
	await _new_game_instance()
	await _wait_real(1.4)
	expect(game.get_active_slot() == 1, "Letzter Speicherplatz nach Neustart geladen")
	expect(not game.main_menu.get_button("continue").disabled, "Fortsetzen nach Neustart aktiv")
	expect(_has_text(game.main_menu, "Platz 1"), "Hauptmenü zeigt Speicherplatz 1")
	await capture("10_main_menu_continue.png")
	game.main_menu.get_button("continue").pressed.emit()
	await _wait_real(1.6)
	expect(game.mode == Game.Mode.MENU and game.is_headquarters_open(), "Fortsetzen öffnet das Hauptquartier")
	expect(game.headquarters.is_checkpoint_chip_visible(), "Hauptquartier meldet den unterbrochenen Einsatz")
	game.headquarters.activate_station("briefing")
	await _wait_real(0.5)
	var resume_btn := game.headquarters.get_resume_checkpoint_button()
	expect(resume_btn != null, "Besprechung bietet Einsatz fortsetzen an")
	await capture("10b_hq_checkpoint_briefing.png")
	if resume_btn != null:
		resume_btn.pressed.emit()
	await _wait_real(1.8)
	expect(game.mode == Game.Mode.PLAYING and game.current_level_id == "echo_base", "Einsatz fortsetzen lädt die Schlacht")
	expect(not game.is_headquarters_open(), "Hauptquartier nach Missionsstart geschlossen")
	expect(game.wave_manager.current_wave == 2 and not game.wave_manager.is_wave_active(), "Welle 2 abgeschlossen, keine Welle läuft")
	expect(game._prep_active and game.hud.is_prep_window_visible(), "Vorbereitungsfenster zwischen Welle 2 und 3")
	expect(not game._autostart, "Keine Welle startet automatisch")
	expect(game.get_active_enemy_count() == 0, "Keine aktiven Gegner")
	expect(_has_text(game.hud, "Checkpoint geladen"), "Hinweis Checkpoint geladen sichtbar")
	expect(game.towers_root.get_child_count() == 3, "Alle drei Einheiten wiederhergestellt")
	var a := game.towers_root.get_child(0) as Tower
	var b := game.towers_root.get_child(1) as Tower
	expect(a.get_level() == 5 and b.get_level() == 3, "Individuelle Level wiederhergestellt (5 und 3)")
	expect(a.get_progress().has_skill("ahsoka_a1") and a.get_progress().has_skill(_ahsoka_child), "Ahsoka 1 Skills wiederhergestellt")
	expect(b.get_progress().has_skill("ahsoka_b1") and not b.get_progress().has_skill("ahsoka_a1"), "Ahsoka 2 eigener Skill-Tree")
	expect((game.towers_root.get_child(2) as Tower).get_level() == 1, "Verkaufter Klon nicht zurückgekehrt")
	game.set_selected_tower(a)
	await _wait_real(0.5)
	await capture("11_checkpoint_loaded_units.png")
	game.set_selected_tower(null)
	await wait_frames(2)


func _phase_victory_and_records() -> void:
	game._battle_time = 154.0
	game.wave_manager.current_wave = 10
	game._finish_battle(true)
	await _wait_real(1.1)
	expect(game.is_game_over() and game.is_victory(), "Echo Base gewonnen")
	_victory_tier = game._progress.best_medal_tier("hoth", "echo_base")
	expect(_victory_tier == "silver" or _victory_tier == "bronze", "Medaillenstufe berechnet: %s" % _victory_tier)
	var chips := game.hud.get_end_stats_texts()
	expect(chips.has("Medaillenstufe %s" % CampaignProgress.medal_display_name(_victory_tier)), "Endbildschirm: Medaillenstufe %s" % CampaignProgress.medal_display_name(_victory_tier))
	expect(chips.has("Neuer Rekord gespeichert"), "Endbildschirm: Neuer Rekord gespeichert")
	await capture("12_victory_medal_record.png")
	var disk := game.get_save_manager().load_slot(1)
	expect(bool(disk.get("ok", false)), "Sieg in Datei gespeichert")
	var p := CampaignProgress.new()
	p.from_dict((disk["data"] as Dictionary)["campaign_data"])
	expect(p.is_completed("hoth", "echo_base") and p.is_unlocked("hoth", "whiteout_canyon"), "Level 2 dauerhaft freigeschaltet")
	expect(p.best_medal_tier("hoth", "echo_base") == _victory_tier, "Medaillenstufe dauerhaft gespeichert")
	expect(absf(p.best_time_seconds("hoth", "echo_base") - 154.0) < 0.01, "Bestzeit dauerhaft gespeichert")
	var cp: Dictionary = (disk["data"] as Dictionary)["active_checkpoint"]
	expect(cp.is_empty(), "Checkpoint nach Sieg geleert")
	game._return_to_menu()
	await _wait_real(1.0)


func _phase_slots_confirms_and_backup() -> void:
	var sm := game.get_save_manager()
	# Speicherplatz 2 mit eigenem, weiterem Fortschritt belegen (und Sicherung erzeugen).
	expect(bool(sm.create_new_campaign(2).get("ok", false)), "Speicherplatz 2 angelegt")
	var p_first := CampaignProgress.new()
	p_first.complete("hoth", "echo_base", {"best_wave": 10, "lives_left": 18, "medals": 5, "rating": "A", "rating_score": 500, "best_time_seconds": 210.0, "medal_tier": "gold", "objectives": {"base_defender": true, "heavy_threat": true, "tactical_specialist": true, "efficient_defense": true, "synergy_expert": true}})
	p_first.complete("hoth", "whiteout_canyon", {"best_wave": 10, "lives_left": 14, "medals": 4, "rating": "A", "rating_score": 460, "best_time_seconds": 330.0, "medal_tier": "silver", "objectives": {"base_defender": true}})
	expect(bool(sm.save_slot(2, p_first, {"last_planet_id": "hoth", "last_level_id": "whiteout_canyon", "playtime_seconds": 2725.0}, {}).get("ok", false)), "Slot 2 gespeichert")
	var p_second := CampaignProgress.new()
	p_second.from_dict(p_first.to_dict())
	p_second.complete("hoth", "frozen_lake", {"best_wave": 10, "lives_left": 11, "medals": 3, "rating": "B", "rating_score": 380, "best_time_seconds": 400.0, "medal_tier": "silver"})
	expect(bool(sm.save_slot(2, p_second, {"last_planet_id": "hoth", "last_level_id": "frozen_lake", "playtime_seconds": 3100.0}, {}).get("ok", false)), "Slot 2 überschrieben (Sicherung entsteht)")
	expect(bool(sm.set_last_slot(1)), "Letzter Speicherplatz bleibt 1")
	# Auswahl öffnen: Slot 1 aktiv, Slot 2 belegt, Slot 3 leer.
	game.main_menu.get_button("slots").pressed.emit()
	await _wait_real(1.35)
	var panel := game.get_save_slots_panel()
	expect(panel.is_open(), "Speicherplatz-Auswahl mit belegten Plätzen geöffnet")
	var card1 := " ".join(_collect_texts(panel.get_card(1)))
	var card2 := " ".join(_collect_texts(panel.get_card(2)))
	var card3 := " ".join(_collect_texts(panel.get_card(3)))
	expect(card1.contains("Hoth") or card1.contains("HOTH"), "Slot 1 zeigt Planet und Fortschritt")
	expect(card2.contains("Aktiv") or card2.contains("AKTIV"), "Slot 2 zeigt Kampagnenstatus")
	expect(card3.contains("Nicht belegt"), "Slot 3 bleibt leer")
	await capture("13_slots_occupied.png")
	# Sicherheitsabfrage Überschreiben.
	panel.get_slot_button(1, "new").pressed.emit()
	await _wait_real(0.5)
	expect(panel.get_confirm().is_open(), "Sicherheitsabfrage vor Überschreiben")
	await capture("14_confirm_overwrite.png")
	panel.get_confirm().press_cancel()
	await _wait_real(0.3)
	expect(bool(sm.slot_info(1).get("occupied", false)), "Abbruch: Slot 1 unverändert")
	# Sicherheitsabfrage Löschen.
	panel.get_slot_button(2, "delete").pressed.emit()
	await _wait_real(0.5)
	expect(panel.get_confirm().is_open(), "Sicherheitsabfrage vor Löschen")
	await capture("15_confirm_delete.png")
	panel.get_confirm().press_cancel()
	await _wait_real(0.3)
	expect(bool(sm.slot_info(2).get("occupied", false)), "Abbruch: Slot 2 nicht gelöscht")
	# Slot 2 beschädigen: Panel zeigt Fehler + Sicherung wiederherstellen.
	var f := FileAccess.open(sm.slot_path(2), FileAccess.WRITE)
	if f != null:
		f.store_string("{ beschädigt")
		f.close()
	panel.refresh()
	await _wait_real(0.6)
	var card2_broken := " ".join(_collect_texts(panel.get_card(2)))
	expect(card2_broken.contains("Beschädigt") or card2_broken.contains("BESCHÄDIGT"), "Beschädigter Slot 2 gekennzeichnet")
	expect(panel.get_slot_button(2, "restore") != null and not panel.get_slot_button(2, "restore").disabled, "Sicherung wiederherstellen wird angeboten")
	var panel_rect := panel._panel.get_global_rect()
	expect(panel_rect.position.y >= 0.0 and panel_rect.end.y <= 1080.0, "Speicherplatz-Panel mit beschädigtem Platz bleibt vollständig im 1920x1080-Bild (%s)" % str(panel_rect))
	await capture("16_slot_corrupt_backup.png")
	panel.get_slot_button(2, "restore").pressed.emit()
	await _wait_real(0.8)
	expect(panel.get_banner_text().contains("Sicherung wiederhergestellt"), "Banner: Sicherung wiederhergestellt")
	var loaded := sm.load_slot(2)
	var restored_p := CampaignProgress.new()
	restored_p.from_dict((loaded["data"] as Dictionary)["campaign_data"])
	expect(bool(loaded.get("ok", false)) and restored_p.is_completed("hoth", "echo_base") and restored_p.is_completed("hoth", "whiteout_canyon") and not restored_p.is_completed("hoth", "frozen_lake"), "Sicherung enthält den vorherigen Stand (2 Level, ohne das dritte)")
	await capture("17_backup_restored.png")


func _phase_galaxy_records() -> void:
	var panel := game.get_save_slots_panel()
	var cont := panel.get_slot_button(1, "continue")
	expect(cont != null and not cont.disabled, "Slot 1 fortsetzbar")
	cont.pressed.emit()
	await _wait_real(1.4)
	expect(game.is_headquarters_open(), "Fortsetzen öffnet das Hauptquartier (kein aktiver Checkpoint)")
	expect(not game.galaxy_selection.is_open(), "Planetenauswahl noch geschlossen")
	expect(not panel.is_open(), "Speicherplatz-Auswahl geschlossen")
	expect(game.headquarters.get_progress_text() == "1 / 6 MISSIONEN · 17 %", "Hauptquartier zeigt wiederhergestellten Fortschritt (1/6)")
	game.headquarters.activate_station("briefing")
	await _wait_real(0.5)
	# Die Besprechung schlaegt die naechste offene Mission vor; fuer die Rekordpruefung Echo Base waehlen.
	game.headquarters.select_mission("echo_base")
	await _wait_real(0.4)
	var hq_text := game.headquarters.get_panel_text()
	var mission_details := GalaxyPlanetData.mission_details("hoth", "echo_base", game._progress)
	var mission_record := str(mission_details.get("record_text", ""))
	expect(hq_text.contains("Stufe %s" % CampaignProgress.medal_display_name(_victory_tier)) and hq_text.contains("Bestzeit 02:34") and hq_text.contains("Bestwert"), "Besprechung zeigt Medaille, Bestzeit und Bestwert")
	await capture("18a_hq_briefing_records.png")
	game.headquarters.activate_station("strategy_table")
	await _wait_real(1.0)
	expect(game.galaxy_selection.is_open(), "Strategietisch öffnet die Planetenauswahl mit Rekorden")
	game.galaxy_selection.complete_transition_now()
	game.galaxy_selection._on_overview_action_pressed()
	game.galaxy_selection.complete_transition_now()
	await _wait_real(0.6)
	game.galaxy_selection.select_mission("echo_base")
	await _wait_real(1.2)
	var details := GalaxyPlanetData.mission_details("hoth", "echo_base", game._progress)
	var record := str(details.get("record_text", ""))
	expect(record.contains("Stufe %s" % CampaignProgress.medal_display_name(_victory_tier)) and record.contains("Bestzeit 02:34") and record.contains("Bestwert"), "Rekordanzeige: Stufe, Bestzeit, Bestwert (%s)" % record)
	var whiteout_status := str(GalaxyPlanetData.mission_details("hoth", "whiteout_canyon", game._progress).get("status", ""))
	expect(whiteout_status == "available", "Level 2 nach Neustart freigeschaltet")
	await capture("18_galaxy_records.png")
