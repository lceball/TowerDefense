extends TestCase
## Tests des mehrphasigen AT-AT-Bosskampfs (Kampfsystem-Overhaul):
## Phasen 1 Vormarsch, 2 Verteidigungssystem, 3 kritischer Zustand, 4 Zerstörung,
## Schwellen (66 % / 33 % / 0 %), einmalige Auslösung, Boss-UI und Boss-Schildmechanik.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_boss_phases_settings.cfg"

var _game: Game = null


func before_each() -> void:
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
	OS.set_environment("EB_PROGRESS_PATH", "")
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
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
	Engine.time_scale = 1.0
	GameSettings.release_actions()
	OS.set_environment("EB_SETTINGS_PATH", "")
	OS.set_environment("EB_PROGRESS_PATH", "")
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))


func _spawn_boss() -> Enemy:
	var boss := _game.spawn_enemy("atAt", 10, 1.0, 1.0, 0)
	boss.set_physics_process(false)
	return boss


func _record_phases(boss: Enemy) -> Array[int]:
	var phases: Array[int] = []
	boss.boss_phase_changed.connect(func(_e: Enemy, phase: int) -> void: phases.append(phase))
	return phases


func test_boss_starts_in_phase_one_with_hud_name_health_and_phase() -> void:
	var boss := _spawn_boss()
	check(boss.is_boss())
	check_almost_eq(boss.max_health, 3600.0, 0.001)
	check_eq(boss.get_boss_phase(), 1, "Boss startet in Phase 1")
	check_eq(boss.get_visual().get_boss_phase(), 1)
	check(not boss.is_boss_shield_active(), "in Phase 1 kein Verteidigungsschild")
	check_almost_eq(boss.get_current_speed(), boss.move_speed, 0.001, "Phase 1: normales Bewegungstempo")
	# Boss-UI: Name, LP und Phase.
	check(_game.hud.is_boss_bar_visible(), "Boss-Leiste sichtbar")
	check_eq(_game.hud.get_boss_title_text(), "AT-AT  ·  3600 / 3600", "Bossname und Leben")
	check_almost_eq(_game.hud.get_boss_ratio(), 1.0, 0.001)
	check_eq(_game.hud.get_boss_phase(), 1)
	check_eq(_game.hud.get_boss_phase_text(), "Phase 1 · Vormarsch")
	check_eq(_game.hud.get_boss_threshold_ratios(), [GameData.BOSS_PHASE2_RATIO, GameData.BOSS_PHASE3_RATIO] as Array[float], "Marken bei 66 % und 33 %")
	check_almost_eq(GameData.BOSS_PHASE2_RATIO, 0.66, 0.0001)
	check_almost_eq(GameData.BOSS_PHASE3_RATIO, 0.33, 0.0001)


func test_all_phases_trigger_once_at_their_thresholds_with_hud_feedback() -> void:
	var boss := _spawn_boss()
	var phases := _record_phases(boss)
	_game.hud.clear_toast_queue()
	# --- Schwellen knapp oberhalb 66 %: noch Phase 1 ---
	var applied := _game._apply_damage(boss, 1180.0, "blaster", null)
	check_almost_eq(applied, 1174.0, 0.001, "Panzerung 6 wird flach abgezogen")
	check_almost_eq(boss.health, 2426.0, 0.001)
	check(boss.health / boss.max_health > 0.66)
	check_eq(boss.get_boss_phase(), 1, "über 66 % bleibt Phase 1")
	check(phases.is_empty())
	check_eq(_game.hud.get_boss_title_text(), "AT-AT  ·  2426 / 3600")
	# --- Schwellenwechsel 1 -> 2 ---
	_game._apply_damage(boss, 60.0, "blaster", null)
	check_almost_eq(boss.health, 2372.0, 0.001)
	check_eq(boss.get_boss_phase(), 2, "unter 66 %: Phase 2")
	check_eq(phases, [2] as Array[int], "Phasenwechsel 2 genau einmal")
	check_eq(_game.hud.get_boss_phase(), 2)
	check_eq(_game.hud.get_boss_phase_text(), "Phase 2 · Verteidigungssystem")
	check_eq(boss.get_visual().get_boss_phase(), 2)
	check(boss.is_boss_shield_active(), "Verteidigungsschild aktiv")
	check_almost_eq(boss.get_boss_shield_pool(), GameData.BOSS_SHIELD_POOL, 0.001)
	check(_game.hud.get_toast_queue_size() >= 1, "Phasenwechsel wird als Hinweis gemeldet")
	check_almost_eq(_game.hud.get_boss_ratio(), 2372.0 / 3600.0, 0.002, "Boss-Leiste folgt den LP")
	# --- Phase 2: Schild reduziert Schaden, Pool sinkt ---
	var hp_before := boss.health
	var phase2_hit := _game._apply_damage(boss, 100.0, "blaster", null)
	check_almost_eq(phase2_hit, 51.7, 0.001, "100 - 6 Panzerung = 94, davon 45 % absorbiert")
	check_almost_eq(boss.health, hp_before - 51.7, 0.001)
	check_almost_eq(boss.get_boss_shield_pool(), 300.0 - 94.0 * 0.85, 0.01)
	# --- Weiterer Schaden unter 33 %: Phase 3, Schild bricht unter der Ionenwucht ---
	var hp_before_big := boss.health
	var big_hit := _game._apply_damage(boss, 2000.0, "ion", null, {"ion_bonus": 2.0})
	# 2000 * 2 - 6 = 3994; 45 % absorbiert -> 2196,7 durch; Pool wird geleert -> Schild bricht.
	check_almost_eq(big_hit, 3994.0 * 0.55, 0.01)
	check_almost_eq(boss.health, hp_before_big - 3994.0 * 0.55, 0.01)
	check(not boss.is_boss_shield_active(), "Schild unter Ionenwucht zusammengebrochen")
	check_eq(boss.get_boss_phase(), 3, "unter 33 %: Phase 3")
	check_eq(phases, [2, 3] as Array[int], "jede Phase genau einmal, keine Wiederholung")
	check_eq(_game.hud.get_boss_phase(), 3)
	check_eq(_game.hud.get_boss_phase_text(), "Phase 3 · Kritischer Zustand")
	check_eq(boss.get_visual().get_boss_phase(), 3)
	check_almost_eq(boss.get_current_speed(), boss.move_speed * 0.82, 0.001, "kritischer Zustand: angepasstes Tempo")
	check(_game.hud.get_toast_queue_size() >= 3, "Schildbruch und Phasenwechsel 3 gemeldet")
	check(boss.is_alive())
	# --- Weitere Treffer lösen die Phasen nicht erneut aus ---
	_game._apply_damage(boss, 10.0, "blaster", null)
	check_eq(phases, [2, 3] as Array[int], "keine doppelte Auslösung bei weiteren Treffern")
	check_eq(_game.hud.get_boss_phase(), 3)
	# --- Phase 4: Zerstörung ---
	var lethal := _game._apply_damage(boss, 500.0, "blaster", null)
	check(lethal > 0.0)
	check_eq(boss.get_boss_phase(), 4, "Tod: Phase 4")
	check_eq(phases, [2, 3, 4] as Array[int], "Phasen 2, 3 und 4 je genau einmal")
	check(not boss.is_alive())
	check(boss.is_dying(), "Zerstörungsanimation läuft")
	check_eq(boss.get_visual().get_boss_phase(), 4)
	check(not _game.hud.is_boss_bar_visible(), "Boss-Leiste verschwindet mit dem Tod")
	check_eq(_game.hud.get_boss_phase(), 4)
	check_eq(_game.hud.get_boss_phase_text(), "Phase 4 · Zerstörung")
	# Ein sterbender Boss nimmt keinen Schaden und sendet keine Phasensignale mehr.
	boss.take_damage(100.0)
	check_eq(phases, [2, 3, 4] as Array[int])


func test_phase_two_shield_pool_drains_faster_under_ion_fire() -> void:
	var boss := _spawn_boss()
	boss.take_damage(3600.0 * 0.35)
	check_eq(boss.get_boss_phase(), 2, "Phase 2 bei 65 %")
	check(boss.is_boss_shield_active())
	check_almost_eq(boss.get_boss_shield_max(), GameData.BOSS_SHIELD_POOL, 0.001)
	boss.advance(0.05)
	var vis := boss.get_visual()
	check(vis.is_boss_resistance_active(), "Visual zeigt aktiven Widerstand")
	check(vis.is_boss_shield_visible(), "sichtbarer Schild-Effekt in Phase 2")
	# Normaler Blastertreffer: 20 - 6 = 14 durch, 55 % davon an LP, Pool -14 * 0,85.
	var hp0 := boss.health
	var pool0 := boss.get_boss_shield_pool()
	var normal_hit := _game._apply_damage(boss, 20.0, "blaster", null)
	check_almost_eq(normal_hit, 14.0 * 0.55, 0.001)
	check_almost_eq(boss.health, hp0 - 14.0 * 0.55, 0.001)
	var pool_after_normal := boss.get_boss_shield_pool()
	check_almost_eq(pool_after_normal, pool0 - 14.0 * 0.85, 0.001)
	# Ionentreffer (20 Basisschaden, ×2): 40 - 6 = 34 durch, Pool -34 * 1,6 * 0,85.
	var hp1 := boss.health
	var ion_hit := _game._apply_damage(boss, 20.0, "ion", null, {"ion_bonus": 2.0})
	check_almost_eq(ion_hit, 34.0 * 0.55, 0.001)
	check_almost_eq(boss.health, hp1 - 34.0 * 0.55, 0.001)
	var pool_after_ion := boss.get_boss_shield_pool()
	check_almost_eq(pool_after_ion, pool_after_normal - 34.0 * 1.6 * 0.85, 0.001, "Ionen entziehen dem Boss-Schild deutlich mehr Energie")
	check((pool_after_normal - pool_after_ion) > (pool0 - pool_after_normal) * 3.0)
	check(boss.is_ion_weak(), "Ionentrffer schwächt auch den Boss")
	check(boss.is_boss_shield_active(), "Schild hält dem einzelnen Ionentreffer noch stand")
	check_eq(boss.get_boss_phase(), 2)


func test_broken_boss_shield_opens_damage_window_and_recharges() -> void:
	var boss := _spawn_boss()
	boss.take_damage(3600.0 * 0.40)
	check_eq(boss.get_boss_phase(), 2)
	_game.hud.clear_toast_queue()
	# Again: Ionenbeschuss bricht das Schild (Pool 300, pro Treffer 114 * 1,6 * 0,85 = 155,04).
	var breaks := 0
	for i in 6:
		if not boss.is_boss_shield_active():
			break
		_game._apply_damage(boss, 60.0, "ion", null, {"ion_bonus": 2.0})
		breaks += 1
	check(breaks <= 3, "Schild bricht nach wenigen Ionentreffern (nicht unbesiegbar)")
	check(not boss.is_boss_shield_active(), "Schild gebrochen")
	check_almost_eq(boss.get_boss_shield_down_left(), GameData.BOSS_SHIELD_DOWN_TIME, 0.05, "Angriffsfenster 7,5 s")
	check(_game.hud.get_toast_queue_size() >= 1, "Schildbruch wird gemeldet")
	check(boss.is_alive())
	# Während das Schild unten ist: voller Schaden (nur Panzerung).
	boss.advance(0.05)
	check(not boss.get_visual().is_boss_resistance_active())
	check(not boss.get_visual().is_boss_shield_visible())
	var hp0 := boss.health
	var full_hit := _game._apply_damage(boss, 100.0, "blaster", null)
	check_almost_eq(full_hit, 94.0, 0.001, "kein Schildabzug im Angriffsfenster")
	check_almost_eq(boss.health, hp0 - 94.0, 0.001)
	# Pool lädt sich während des Angriffsfensters auf, Schild bleibt bis zum Ablauf unten.
	boss.advance(1.0)
	check(not boss.is_boss_shield_active(), "Schild noch unten")
	check_almost_eq(boss.get_boss_shield_pool(), GameData.BOSS_SHIELD_RECHARGE_POOL * (1.05 / GameData.BOSS_SHIELD_DOWN_TIME), 0.05, "Pool lädt sich allmählich auf")
	boss.advance(6.0)
	check(not boss.is_boss_shield_active(), "kurz vor Ablauf noch unten")
	boss.advance(0.7)
	check(boss.is_boss_shield_active(), "Schild kehrt nach 7,5 s zurück")
	check_almost_eq(boss.get_boss_shield_pool(), GameData.BOSS_SHIELD_RECHARGE_POOL, 0.01, "kehrt mit aufgeladenem Pool zurück")
	check(boss.get_boss_shield_pool() < boss.get_boss_shield_max(), "aufgeladener Pool ist kleiner als der Startpool")
	# Schild schützt wieder – und bleibt erneut knackbar.
	var hp1 := boss.health
	var shielded := _game._apply_damage(boss, 100.0, "blaster", null)
	check_almost_eq(shielded, 94.0 * 0.55, 0.001, "Schild reduziert wieder")
	check_almost_eq(boss.health, hp1 - 94.0 * 0.55, 0.001)
	check_eq(boss.get_boss_phase(), 2, "Boss bleibt in Phase 2")
	for i in 4:
		if not boss.is_boss_shield_active():
			break
		_game._apply_damage(boss, 60.0, "ion", null, {"ion_bonus": 2.0})
	check(not boss.is_boss_shield_active(), "auch das aufgeladene Schild ist wieder knackbar")
	check(boss.is_alive())


func test_critical_phase_three_is_reached_stepwise_and_changes_behaviour() -> void:
	var boss := _spawn_boss()
	var phases := _record_phases(boss)
	# Ein sehr großer Treffer überspringt keine Phase: erst Phase 2.
	boss.take_damage(3600.0 * 0.68)
	check_eq(boss.get_boss_phase(), 2, "höchstens ein Phasenwechsel je Treffer")
	check_eq(phases, [2] as Array[int])
	check(boss.is_boss_shield_active())
	# Nächster Treffer unterschreitet 33 %: kritischer Zustand.
	boss.take_damage(1.0)
	check_eq(boss.get_boss_phase(), 3)
	check_eq(phases, [2, 3] as Array[int], "Phase 3 genau einmal")
	check(not boss.is_boss_shield_active(), "in Phase 3 kein Boss-Schild")
	check_almost_eq(boss.get_boss_shield_pool(), 0.0, 0.001)
	check_almost_eq(boss.get_boss_shield_down_left(), 0.0, 0.001)
	check_eq(boss.get_visual().get_boss_phase(), 3)
	check(not boss.get_visual().is_boss_resistance_active())
	boss.advance(0.05)
	check(not boss.get_visual().is_boss_shield_visible())
	check_almost_eq(boss.get_current_speed(), boss.move_speed * GameData.BOSS_CRITICAL_SPEED_FACTOR, 0.001, "Phase 3: verändertes Bewegungstempo")
	check(boss.get_current_speed() < boss.move_speed)
	check_eq(_game.hud.get_boss_phase_text(), "Phase 3 · Kritischer Zustand")
	# Kein Schildabzug mehr: voller Schaden abzüglich Panzerung.
	var hp0 := boss.health
	var applied := _game._apply_damage(boss, 100.0, "blaster", null)
	check_almost_eq(applied, 94.0, 0.001)
	check_almost_eq(boss.health, hp0 - 94.0, 0.001)
	check(boss.is_alive())


func test_boss_destruction_animation_runs_out_before_pool_release() -> void:
	var boss := _spawn_boss()
	var phases := _record_phases(boss)
	boss.take_damage(99999.0)
	check_eq(boss.get_boss_phase(), 4)
	check_eq(phases, [4] as Array[int], "tödlicher Treffer löst Phase 4 genau einmal aus")
	check(boss.is_dying())
	check_eq(boss.get_visual().get_animation_state(), "death")
	check_almost_eq(boss.get_death_duration(), EnemyVisual.BOSS_DEATH_DURATION, 0.001, "eigene, längere Zerstörungsanimation (2,2 s)")
	check(boss.get_death_duration() > 2.0)
	check(not _game.hud.is_boss_bar_visible(), "Boss-Leiste aus")
	check_eq(_game.hud.get_boss_phase(), 4)
	check_eq(_game.hud.get_boss_phase_text(), "Phase 4 · Zerstörung")
	# Der Boss bleibt bis zum Ende der Animation aktiv und geht danach sauber in den Pool zurück.
	check_eq(_game.get_enemy_pool_active_count(), 1, "sterbender Boss bleibt im Pool")
	check_eq(_game.get_active_enemy_count(), 0, "sterbender Boss ist nicht mehr anvisierbar")
	boss.advance(1.1)
	check(boss.is_dying(), "Animation läuft noch")
	check_eq(_game.get_enemy_pool_active_count(), 1, "Boss nicht vor Animationsende freigegeben")
	var progress_before := boss.progress
	boss.advance(0.05)
	check_almost_eq(boss.progress, progress_before, 0.001, "sterbender Boss bewegt sich nicht weiter")
	boss.advance(1.2)
	check(not boss.is_dying(), "Zerstörungsanimation abgeschlossen")
	check_eq(_game.get_active_enemy_count(), 0, "Boss zurück im Pool")
	check_eq(_game.get_enemy_pool_active_count(), 0)
	check(not boss.visible)
	check_eq(boss.get_boss_phase(), 4, "Phase bleibt bis zur Wiederverwendung gesetzt")
	boss.advance(2.0)
	check_eq(phases, [4] as Array[int], "kein weiteres Phasensignal nach dem Tod")
