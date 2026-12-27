extends TestCase
## Phase 2: Zusammenspiel aller neuen Systeme im echten Spielablauf.
## Routen + dynamische Ereignisse + Vorbereitungsfenster + Missionsziele in einer Partie,
## Belohnungen genau einmal, Endbildschirm mit Zielen/Wertung/Medaillen, Speicherung,
## Niederlagen-/Siegfall ohne Blockade, Boss-Welle ohne Ereignisse und ohne Vorbereitungsfenster.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_phase2_integration_settings.cfg"
const TEST_PROGRESS_PATH := "user://test_phase2_integration_progress.json"

var _game: Game = null


func before_each() -> void:
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
	OS.set_environment("EB_PROGRESS_PATH", TEST_PROGRESS_PATH)
	for path in [TEST_SETTINGS_PATH, TEST_PROGRESS_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)
	_game.settings.data["graphics"]["display_mode"] = "window"
	_game.start_new_game()
	_game.main_menu.close_instant()
	_game.camera.complete_transition()


func after_each() -> void:
	if _game != null:
		root.remove_child(_game)
		_game.free()
		_game = null
		GameSettings.release_actions()
		OS.set_environment("EB_SETTINGS_PATH", "")
		OS.set_environment("EB_PROGRESS_PATH", "")
		for path in [TEST_SETTINGS_PATH, TEST_PROGRESS_PATH]:
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	Engine.time_scale = 1.0


func _pool_enemies() -> Array[Enemy]:
	var result: Array[Enemy] = []
	for route_id in RouteData.ORDER:
		var route_path := _game.map.get_route_path(route_id)
		if route_path == null:
			continue
		for child in route_path.get_children():
			var enemy := child as Enemy
			if enemy != null:
				result.append(enemy)
	return result


func _finish_dying() -> void:
	for enemy in _pool_enemies():
		if enemy.is_dying():
			enemy.advance(10.0)


func _kill_current_wave() -> void:
	for enemy in _game.get_active_enemies():
		enemy.take_damage(1000000000.0)
	_finish_dying()


func _progress_on_route(route_id: String, x: float, z: float) -> float:
	var curve := _game.map.get_route_path(route_id).curve
	var length := curve.get_baked_length()
	var best_t := 0.0
	var best_d := INF
	for i in 241:
		var t := float(i) / 240.0
		var p := curve.sample_baked(t * length)
		var d := Vector2(p.x - x, p.z - z).length_squared()
		if d < best_d:
			best_d = d
			best_t = t
	return best_t * length


# --- Ziele, Belohnungen, Abschluss ---------------------------------------------------

func test_objective_rewards_once_end_screen_chips_saving_and_restart() -> void:
	var obj := _game.get_objectives()
	var hud := _game.hud
	check_eq(hud.get_situation_objectives_count_text(), "0 / 7")
	check_eq(_game.economy.resources, 200)
	# Vier Einheiten -> drei aktive Synergien -> Synergieexperte (+50 Credits, einmalig).
	_game.economy.earn(430)
	var types := ["clone_trooper", "clone_heavy", "ahsoka", "anakin"]
	var points: Array[Vector2] = [Vector2(-15.0, 2.0), Vector2(-12.0, 2.0), Vector2(-9.0, 2.0), Vector2(-4.0, 0.0)]
	for i in 4:
		check(_game.place_tower_at(points[i], types[i]), "%s wird platziert" % types[i])
	check_eq(_game.towers_root.get_child_count(), 4)
	check(_game.is_synergy_active("jedi_bond"))
	check_eq(obj.get_state("synergy_expert"), MissionObjectives.STATUS_COMPLETED)
	check_eq(obj.completed_count(), 1)
	check_eq(obj.credits_rewarded_total(), 50)
	check_eq(_game.economy.resources, 630 - 60 - 110 - 120 - 130 + 50, "Platzierungskosten + einmaliger Zielbonus")
	check_eq(hud.get_situation_objectives_count_text(), "1 / 7")
	var synergy_text := hud.get_situation_objective_text("synergy_expert")
	check(synergy_text.begins_with("✓") and synergy_text.contains("3 / 3 Synergien"), "Einsatzlage zeigt erfülltes Ziel: %s" % synergy_text)
	# Verkaufen und erneut platzieren: Ziel bleibt erfüllt, keine zweite Belohnung.
	_game.set_selected_tower(_game.towers_root.get_child(2) as Tower)
	var credits_before_sell := _game.economy.resources
	var refund := (_game.towers_root.get_child(2) as Tower).get_sell_value()
	hud.sell_pressed.emit()
	check_eq(_game.towers_root.get_child_count(), 3)
	check_eq(_game.economy.resources, credits_before_sell + refund)
	var credits_before_rebuild := _game.economy.resources
	check(_game.place_tower_at(Vector2(-9.0, 2.0), "ahsoka"), "Ahsoka wird neu platziert")
	check_eq(_game.economy.resources, credits_before_rebuild - 120, "nur Platzierungskosten, kein zweiter Zielbonus")
	check_eq(obj.completed_count(), 1, "Synergieexperte wird nicht doppelt abgeschlossen")
	check_eq(obj.credits_rewarded_total(), 50)
	# Taktischer Spezialist: drei verschiedene Fähigkeiten über das echte Turmsignal.
	var clone := _game.towers_root.get_child(0) as Tower
	clone.ability_started.emit(clone, "precision_salvo")
	clone.ability_started.emit(clone, "ion_emp")
	check_eq(obj.get_state("tactical_specialist"), MissionObjectives.STATUS_PENDING)
	check(hud.get_situation_objective_text("tactical_specialist").contains("2 / 3 Fähigkeiten"))
	clone.ability_started.emit(clone, "sabre_whirl")
	check_eq(obj.get_state("tactical_specialist"), MissionObjectives.STATUS_COMPLETED)
	check_eq(obj.credits_rewarded_total(), 110)
	check(hud.get_situation_objective_text("tactical_specialist").begins_with("✓"))
	var credits_after_tactical := _game.economy.resources
	clone.ability_started.emit(clone, "force_push")
	check_eq(_game.economy.resources, credits_after_tactical, "weitere Fähigkeit zahlt nicht noch einmal")
	# Einheitenmeister: Skill-Tree-Stufe 5.
	var credits_before_master := _game.economy.resources
	clone.add_xp(2000.0)
	check(clone.get_level() >= 5, "Einheit erreicht Stufe 5")
	check_eq(obj.get_state("unit_master"), MissionObjectives.STATUS_COMPLETED)
	check_eq(_game.economy.resources, credits_before_master + 40, "Einheitenmeister zahlt einmalig +40")
	check_eq(obj.credits_rewarded_total(), 150)
	clone.add_xp(2000.0)
	check_eq(obj.credits_rewarded_total(), 150, "weitere Stufen bringen keine zweite Prämie")
	check(hud.get_situation_objective_text("unit_master").begins_with("✓"))
	# Schwere Bedrohung: 12 mechanische Gegner besiegen.
	var credits_before_heavy := _game.economy.resources
	for i in 12:
		var enemy := _game.spawn_enemy("atSt", 1, 1.0, 1.0, 0, "main")
		enemy.take_damage(1000000000.0)
	check_eq(obj.get_state("heavy_threat"), MissionObjectives.STATUS_COMPLETED)
	check_eq(_game.economy.resources, credits_before_heavy + 12 * 35 + 50, "12× Kopfgeld + einmalig +50 Zielbonus")
	check_eq(obj.credits_rewarded_total(), 200)
	_game._credit_kill(clone, 12)
	_finish_dying()
	check_eq(_game.get_enemy_pool_active_count(), 0)
	check_eq(obj.completed_count(), 4)
	check_eq(hud.get_situation_objectives_count_text(), "4 / 7")
	check_eq(_game.is_synergy_active("jedi_bond"), true)

	# Abschluss der Schlacht (Welle 10 erreicht): siegabhängige Ziele + Medaillen + Wertung + Speicherung.
	_game.wave_manager.current_wave = 10
	_game._finish_battle(true)
	check(_game.is_game_over() and _game.is_victory())
	check_eq(obj.completed_count(), 6, "Basisverteidiger und Effiziente Verteidigung kommen hinzu")
	check_eq(obj.get_state("base_defender"), MissionObjectives.STATUS_COMPLETED)
	check_eq(obj.get_state("efficient_defense"), MissionObjectives.STATUS_COMPLETED)
	check_eq(obj.get_state("elite_hunter"), MissionObjectives.STATUS_FAILED, "ohne Boss-Sieg kein Elitejäger")
	check_eq(obj.medals(), 6)
	check_eq(obj.get_rating(), "S")
	check(hud.is_end_overlay_visible())
	check(not hud.is_prep_window_visible(), "kein Vorbereitungsfenster am Schlachtende")
	var chips := hud.get_end_stats_texts()
	check(chips.has("Ziele 6 / 7"), "Endbildschirm zeigt Ziele 6 / 7")
	check(chips.has("Wertung S"), "Endbildschirm zeigt Wertung S")
	check(chips.has("Medaillen 6"), "Endbildschirm zeigt Medaillen 6")
	check(chips.has("Wellen 10 / 10") and chips.has("Leben übrig 20") and chips.has("Abschüsse 12"))
	check(chips.has("Erhaltene Credits +%d" % _game._battle_credits_earned), "tatsächlich erhaltene Credits inkl. Zielboni")
	var lines := hud.get_end_objective_lines()
	check_eq(lines.size(), 7, "alle sieben Ziele im Abschluss aufgeführt")
	check(lines[0].begins_with("✓") and lines[1].begins_with("✓"), "erfüllte Basisziele mit Haken")
	check(lines[2].begins_with("✓") and lines[3].begins_with("✓"), "Taktik und schwere Bedrohung erfüllt")
	check(lines[4].begins_with("✗"), "Elitejäger verfehlt")
	check(lines[5].begins_with("✓") and lines[6].begins_with("✓"))
	# Speicherung im Kampagnenfortschritt (nur mit EB_PROGRESS_PATH).
	check(FileAccess.file_exists(TEST_PROGRESS_PATH), "Fortschritt wurde gespeichert")
	check(_game._progress.is_completed("hoth", "echo_base"))
	check_eq(_game._progress.best_medals("hoth", "echo_base"), 6)
	check_eq(_game._progress.best_rating("hoth", "echo_base"), "S")
	var goals := _game._progress.completed_objectives("hoth", "echo_base")
	goals.sort()
	check_eq(goals, ["base_defender", "efficient_defense", "heavy_threat", "synergy_expert", "tactical_specialist", "unit_master"], "sechs Ziele gespeichert, Elitejäger fehlt")
	check_eq(_game._progress.best_wave("hoth", "echo_base"), 10)
	var reloaded := CampaignProgress.load_from_file(TEST_PROGRESS_PATH)
	check_eq(reloaded.best_medals("hoth", "echo_base"), 6)
	check_eq(reloaded.best_rating("hoth", "echo_base"), "S")
	check_eq(reloaded.best_wave("hoth", "echo_base"), 10)
	check(reloaded.completed_objectives("hoth", "echo_base").has("synergy_expert"))
	# Neustart über den Endbildschirm setzt alles zurück.
	hud.get_end_primary_button().pressed.emit()
	check(_game.is_playing() and not _game.is_game_over())
	check_eq(_game.economy.resources, 200)
	check_eq(_game.economy.lives, 20)
	check_eq(_game.get_objectives().completed_count(), 0)
	check_eq(_game.get_objectives().failed_count(), 0)
	check_eq(_game.get_objectives().credits_rewarded_total(), 0)
	check_eq(hud.get_situation_objectives_count_text(), "0 / 7")
	check(not hud.is_end_overlay_visible() and not hud.is_prep_window_visible())
	check_eq(_game.get_dynamic_events().get_phase(), DynamicEventManager.PHASE_IDLE)
	for def_raw in _game.get_dynamic_events().get_all_defs():
		check_eq(_game.get_dynamic_events().get_used_count(str((def_raw as Dictionary)["id"])), 0)
	check(not _game.map.is_blizzard() and not _game.map.is_ice_zone_active() and not _game.map.is_supply_ship_active())
	check_eq(_game.hud.get_wave_routes_text(), "Routen: Hauptweg 10 (mittel)", "Routenvorschau wieder auf Welle 1")
	check_eq(_game.hud.get_situation_route_text("main"), "Hauptweg · 10 · mittel")
	check_eq(_game.hud.get_situation_route_text("north"), "", "Level 1 führt keine Nordroute")


func test_failed_optional_objectives_never_block_victory() -> void:
	var obj := _game.get_objectives()
	# Fünf Durchbrüche: Basisverteidiger (unter 16 Leben) und Effiziente Verteidigung (>2) scheitern.
	var breach_damage := 1
	for i in 5:
		var enemy := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0, 0, "main")
		breach_damage = enemy.damage_to_base
		enemy.advance(1000.0)
	check(_game.economy.lives > 0, "Basis steht noch (Leben %d)" % _game.economy.lives)
	check(_game.economy.lives < 16, "Leben unter 16")
	check_eq(obj.get_state("base_defender"), MissionObjectives.STATUS_FAILED)
	check_eq(obj.get_state("efficient_defense"), MissionObjectives.STATUS_FAILED)
	check(_game.hud.get_situation_objective_text("base_defender").begins_with("✗"), "verfehltes Ziel wird in der Einsatzlage markiert")
	check(_game.hud.get_situation_objective_text("efficient_defense").begins_with("✗"))
	check_eq(_game.get_enemy_pool_active_count(), 0, "Durchbrecher sind zurück im Pool")
	check(_game.is_playing() and not _game.is_game_over(), "Mission läuft trotz verfehlter Optionalziele weiter")
	# Späterer Sieg bleibt möglich; optionale Ziele blockieren ihn nicht.
	_game._finish_battle(true)
	check(_game.is_victory(), "Sieg trotz verfehlter Optionalziele")
	check(_game.hud.is_end_overlay_visible())
	check_eq(_game.hud.get_end_title(), "Echo Base hält!")
	var lines := _game.hud.get_end_objective_lines()
	check_eq(lines.size(), 7)
	check(lines[0].begins_with("✗") and lines[1].begins_with("✗"), "verfehlte Ziele mit Kreuz dargestellt")
	check_eq(obj.completed_count(), 0)
	check_eq(obj.failed_count(), 7)
	check_eq(obj.medals(), 0)
	check_eq(obj.get_rating(), "C")
	var chips := _game.hud.get_end_stats_texts()
	check(chips.has("Ziele 0 / 7"))
	check(chips.has("Wertung C"))
	check(chips.has("Medaillen 0"))
	check(chips.has("Leben übrig %d" % _game.economy.lives))
	check(breach_damage >= 1)
	# Hauptmenü-Rückkehr: kein Absturz, Fortschritt bleibt gespeichert (Sieg).
	check(_game._progress.is_completed("hoth", "echo_base"))


func test_wave_ten_boss_victory_skips_prep_blocks_events_and_saves_elite_hunter() -> void:
	var obj := _game.get_objectives()
	var hud := _game.hud
	var events := _game.get_dynamic_events()
	_game.wave_manager.current_wave = 9
	check(_game.start_wave(), "Welle 10 startet")
	check_eq(_game.wave_manager.current_wave, 10)
	check_almost_eq(0.0, _game.get_battle_time(), 0.001)
	check(_game.place_tower_at(Vector2(-15.0, 2.0), "clone_trooper"), "Turm für die Abschussstatistik platziert")
	_game.wave_manager.advance(1000.0)
	check_eq(_game.get_active_enemy_count(), 34, "Welle 10: 34 Gegner inklusive AT-AT")
	check(hud.is_boss_bar_visible())
	# In der Boss-Welle startet über lange Spielzeit kein dynamisches Ereignis.
	_game._update_dynamic_events(180.0)
	check_eq(events.get_phase(), DynamicEventManager.PHASE_IDLE, "keine Ereignisse in der Boss-Welle")
	for def_raw in events.get_all_defs():
		var id := str((def_raw as Dictionary)["id"])
		check_eq(events.get_used_count(id), 0, "%s bleibt in Welle 10 gesperrt" % id)
	check(not hud.is_event_banner_visible())
	# Boss innerhalb von 80 s besiegen (Schlachtzeit 0 s) -> Elitejäger.
	var boss: Enemy = null
	for enemy in _game.get_active_enemies():
		if enemy.is_boss():
			boss = enemy
	check_not_null(boss)
	_game._credit_kill(_game.towers_root.get_child(0) as Tower, 34)
	_kill_current_wave()
	check_eq(obj.get_state("elite_hunter"), MissionObjectives.STATUS_COMPLETED, "Boss sofort besiegt = Elitejäger")
	check_eq(obj.get_boss_spawn_time(), 0.0)
	check(not _game.wave_manager.is_wave_active(), "Welle 10 abgeschlossen")
	check(_game.is_game_over() and _game.is_victory(), "Sieg nach Welle 10")
	check(not _game.is_prep_active(), "kein Vorbereitungsfenster nach der letzten Welle")
	check(not hud.is_prep_window_visible(), "Vorbereitungsfenster bleibt aus")
	check(not hud.is_event_banner_visible())
	check(not hud.is_boss_bar_visible())
	check_eq(_game.get_autostart_timer(), 0.0)
	check_eq(_game.get_enemy_pool_active_count(), 0, "alle 34 Gegner inklusive Boss im Pool")
	check_eq(hud.get_wave_button().text, "Alle Wellen beendet")
	check_eq(obj.completed_count(), 3, "Basisverteidiger, Effiziente Verteidigung, Elitejäger")
	check_eq(obj.failed_count(), 4)
	check_eq(obj.medals(), 3)
	check_eq(obj.get_rating(), "B")
	var chips := hud.get_end_stats_texts()
	check(chips.has("Ziele 3 / 7"))
	check(chips.has("Wertung B"))
	check(chips.has("Medaillen 3"))
	check(chips.has("Wellen 10 / 10"))
	check(chips.has("Abschüsse 34"))
	check(chips.has("Leben übrig 20"))
	var lines := hud.get_end_objective_lines()
	check_eq(lines.size(), 7)
	check(lines[0].begins_with("✓") and lines[1].begins_with("✓"))
	check(lines[2].begins_with("✗") and lines[3].begins_with("✗"))
	check(lines[4].begins_with("✓"), "Elitejäger erfüllt")
	check(lines[5].begins_with("✗") and lines[6].begins_with("✗"))
	# Fortschritt: Ziele, Medaillen, Wertung, beste Welle gespeichert.
	check(_game._progress.is_completed("hoth", "echo_base"))
	var goals := _game._progress.completed_objectives("hoth", "echo_base")
	goals.sort()
	check_eq(goals, ["base_defender", "efficient_defense", "elite_hunter"])
	check_eq(_game._progress.best_medals("hoth", "echo_base"), 3)
	check_eq(_game._progress.best_rating("hoth", "echo_base"), "B")
	check_eq(_game._progress.best_wave("hoth", "echo_base"), 10)
	check(FileAccess.file_exists(TEST_PROGRESS_PATH))


func test_combined_routes_events_prep_and_objectives_progress_in_one_battle() -> void:
	var obj := _game.get_objectives()
	var hud := _game.hud
	check(_game.place_tower_at(Vector2(-15.0, 2.0), "clone_trooper"))
	var tower := _game.towers_root.get_child(0) as Tower
	var base_range := float(tower.stats["range"])
	# Welle 2 direkt starten: 16 Gegner über den einzigen Hauptweg von Level 1.
	_game.wave_manager.current_wave = 1
	check(_game.start_wave())
	check_eq(_game.wave_manager.current_wave, 2)
	check(hud.get_wave_routes_text().contains("Hauptweg 16"), "Routenvorschau zeigt die laufende Welle")
	_game.wave_manager.advance(1000.0)
	check_eq(_game.get_active_enemy_count(), 16)
	var per_route := {"main": 0}
	for enemy in _game.get_active_enemies():
		per_route[enemy.get_route_id()] = int(per_route.get(enemy.get_route_id(), 0)) + 1
	check_eq(per_route, {"main": 16}, "alle Gegner laufen über den Hauptweg")
	check(_game.map.route_visuals.is_alert_visible("main"))
	check(not _game.map.route_visuals.is_alert_visible("north") and not _game.map.route_visuals.is_alert_visible("south"))
	var events := _game.get_dynamic_events()
	# 1) Schneesturm: Warnung -> Wirkung -> Ende.
	check(events.force_trigger("blizzard"))
	_game._update_dynamic_events(2.0)
	check(hud.is_event_banner_visible() and hud.get_event_banner_title().contains("Warnung"))
	check(hud.get_situation_event_text().contains("Warnung: Schwerer Schneesturm"))
	_game._update_dynamic_events(2.0)
	check(_game.map.is_blizzard())
	check_almost_eq(float(tower.stats["range"]), base_range * 0.8, 0.01, "Sturm reduziert die Turmreichweite")
	check(hud.get_event_banner_title() == "Schwerer Schneesturm")
	_check_wave_situation_running()
	_game._update_dynamic_events(18.0)
	check(not _game.map.is_blizzard())
	check_almost_eq(float(tower.stats["range"]), base_range, 0.01)
	# 2) Eisfeld: erstes Feld auf dem Hauptweg verlangsamt nur Gegner im Bereich.
	# Ein echter Welle-2-Späher läuft über den Hauptweg bis zur Basis (Durchbruch).
	var scout: Enemy = null
	for enemy in _game.get_active_enemies():
		if enemy.get_type() == "scout":
			scout = enemy
			break
	check_not_null(scout)
	if scout != null:
		scout.set_physics_process(false)
		scout.advance(1000.0)
		check(not scout.is_alive(), "Späher hat die Basis erreicht (Durchbruch gezählt)")
	check_eq(obj.get_progress("efficient_defense"), 1, "Durchbruch wird ereignisbasiert gezählt")
	check_eq(obj.get_progress("base_defender"), _game.economy.lives, "Leben werden im Ziel fortgeschrieben")
	check(events.force_trigger("ice_instability"))
	_game._update_dynamic_events(3.5)
	check(_game.map.is_ice_zone_active(), "Eisfeld aktiv nach Vorwarnung")
	check_almost_eq(_game.map.get_ice_zone_center().distance_to(Vector2(-0.1, -3.4)), 0.0, 0.05)
	var victim: Enemy = null
	for enemy in _game.get_active_enemies():
		if enemy.get_type() == "stormtrooper":
			victim = enemy
			break
	check_not_null(victim)
	if victim != null:
		victim.set_physics_process(false)
		victim.progress = _progress_on_route("main", -2.6, -3.4)
		victim.advance(0.0)
		_game._update_dynamic_events(0.25)
		check(victim.is_slowed(), "Gegner im Eisfeld wird verlangsamt")
		check_almost_eq(victim.get_slow_factor(), 0.65, 0.001)
	_game._update_dynamic_events(10.0)
	check(not _game.map.is_ice_zone_active(), "Eisfeld nach 10 s beendet")
	# 3) Versorgungsschiff: +75 Credits genau einmal.
	var credits_before_supply := _game.economy.resources
	check(events.force_trigger("supply_drop"))
	_game._update_dynamic_events(3.0)
	check(_game.map.is_supply_ship_active(), "Versorgungsschiff im Anflug")
	_game._update_dynamic_events(2.7)
	check_eq(_game.economy.resources, credits_before_supply + 75, "Versorgung schreibt +75 Credits gut")
	_game._update_dynamic_events(4.0)
	check_eq(_game.map.event_visuals.get_supply_state(), "out", "Versorgungsschiff befindet sich im Abflug")
	_game.map.event_visuals._update_supply(10.0)
	check(not _game.map.is_supply_ship_active(), "Versorgungsschiff nach dem Abflug inaktiv")
	check_eq(_game.economy.resources, credits_before_supply + 75)
	check_eq(events.get_phase(), DynamicEventManager.PHASE_IDLE)
	# Welle 2 abschließen -> Vorbereitungsfenster für Welle 3.
	_kill_current_wave()
	check(not _game.wave_manager.is_wave_active(), "Welle 2 nach Tod und Durchbruch abgeschlossen")
	check(_game.is_prep_active() and hud.is_prep_window_visible(), "Vorbereitungsfenster nach Welle 2")
	check(hud.get_prep_title().contains("Welle 2") and hud.get_prep_title().contains("Vorstoß"), "Vorbereitungsfenster nennt Welle 2")
	check(hud.get_prep_summary_text().contains("Besiegte Gegner gesamt 15"), "15 besiegte Gegner (ein Späher brach durch), ist: %s" % hud.get_prep_summary_text())
	check(hud.get_prep_summary_text().contains("Basis %d / 20 Leben" % _game.economy.lives), "Basiszustand im Fenster: %s" % hud.get_prep_summary_text())
	check(hud.get_prep_routes_text().contains("Hauptweg 17"), "Wellenvorschau zeigt die Route der nächsten Welle: %s" % hud.get_prep_routes_text())
	check(not hud.get_prep_routes_text().contains("Nordrinne") and not hud.get_prep_routes_text().contains("Südschneise"), "Level 1 nutzt nur den Hauptweg")
	check(hud.get_prep_specials_text().contains("AT-ST"), "nächste Welle kündigt besondere Gegner an")
	check(hud.get_prep_start_button().text == "Welle 3 starten", "Startknopf nennt Welle 3: %s" % hud.get_prep_start_button().text)
	check(not hud.is_event_banner_visible(), "Ereignisbanner ist im Vorbereitungsfenster geschlossen")
	# 4) Verstärkung in Welle 3: 7 zusätzliche Gegner über die Nordrinne.
	check_eq(obj.get_progress("heavy_threat"), 0, "Welle 2 enthält noch keine mechanischen Gegner")
	check(hud.get_situation_objective_text("heavy_threat").contains("0 / 12 schwere Gegner"), "Einsatzlage zeigt Schwere Bedrohung 0/12: %s" % hud.get_situation_objective_text("heavy_threat"))
	check(hud.get_situation_event_text() == "Kein aktives Ereignis.", "Einsatzlage ohne aktives Ereignis: %s" % hud.get_situation_event_text())
	hud.get_prep_start_button().pressed.emit()
	check(_game.wave_manager.is_wave_active(), "Welle 3 nach Knopfdruck aktiv")
	check_eq(_game.wave_manager.current_wave, 3)
	check_eq(_game.wave_manager.get_total_to_spawn(), 17)
	var wm := _game.wave_manager
	check(events.force_trigger("enemy_reinforcement"), "Verstärkung wird angekündigt")
	_game._update_dynamic_events(2.0)
	check(hud.is_event_banner_visible() and hud.get_event_banner_title().contains("Warnung"), "Warnbanner sichtbar: %s" % hud.get_event_banner_title())
	check(hud.get_event_banner_desc().contains("Hauptweg"), "Banner nennt den Hauptweg: %s" % hud.get_event_banner_desc())
	check(hud.get_event_banner_desc().contains("Zusätzliche Gruppe"), "Banner kündigt die Verstärkung an")
	_game._update_dynamic_events(3.0)
	check_eq(wm.get_total_to_spawn(), 24, "17 Wellengegner + 7 Verstärkung")
	check(not hud.is_event_banner_visible(), "Banner nach Verstärkungsauftrag geschlossen")
	var main_count := [0]
	var route_listener := func(_wave: int, _type: String) -> void:
		if wm.get_last_spawn_route() == "main":
			main_count[0] += 1
	wm.enemy_type_spawn_requested.connect(route_listener)
	wm.advance(1000.0)
	wm.enemy_type_spawn_requested.disconnect(route_listener)
	check_eq(main_count[0], 24, "17 reguläre + 7 Verstärkungsgegner über den Hauptweg")
	check_eq(_game.get_active_enemy_count(), 24)
	_kill_current_wave()
	check(not wm.is_wave_active(), "Welle 3 mit Verstärkung abgeschlossen")
	check(_game.is_prep_active() and hud.is_prep_window_visible(), "Vorbereitungsfenster nach Welle 3")
	check(hud.get_prep_summary_text().contains("Besiegte Gegner gesamt 39"), "15 + 24 besiegte Gegner gesamt (ist: %s)" % hud.get_prep_summary_text())
	check_eq(obj.get_progress("heavy_threat"), 1, "Schwere Bedrohung: der AT-ST aus Welle 3")
	check(hud.get_situation_objective_text("heavy_threat").contains("1 / 12 schwere Gegner"), "Einsatzlage zeigt Schwere Bedrohung 1/12: %s" % hud.get_situation_objective_text("heavy_threat"))
	check_eq(_game.get_enemy_pool_active_count(), 0, "Pool vollständig freigegeben")
	var credits_before_restart := _game.economy.resources
	check(credits_before_restart > 0)
	# Neustart mitten in der Vorbereitung setzt Fenster, Ereignisse und Ziele zurück.
	_game.start_new_game()
	_game.main_menu.close_instant()
	check(not _game.is_prep_active() and not hud.is_prep_window_visible())
	check_eq(_game.get_dynamic_events().get_phase(), DynamicEventManager.PHASE_IDLE)
	check_eq(_game.get_objectives().completed_count() + _game.get_objectives().failed_count(), 0)
	check(not _game.map.is_ice_zone_active() and not _game.map.is_supply_ship_active() and not _game.map.is_blizzard())


func _check_wave_situation_running() -> void:
	var hud := _game.hud
	check(hud.get_situation_primary_text().contains("Primär: 2/10 Wellen"), "Einsatzlage zeigt die laufende Wellennummer")
	check(hud.get_situation_route_text("main").begins_with("Hauptweg · 16"), "Einsatzlage zeigt die aktuelle Routenlast")
	check(hud.get_situation_event_text().begins_with("Schwerer Schneesturm aktiv"), "Einsatzlage zeigt das aktive Ereignis")