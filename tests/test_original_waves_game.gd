extends TestCase
## Tests der Originalwellen im Spiel (Teilschritt 4.3): datengetriebener Ablauf aller zehn
## Wellen aus config.js, Wellenboni, Autostart, Spielgeschwindigkeit, Niederlage mit
## Neustart, Boss-Durchbruch und Pooling.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_original_waves_settings.cfg"

var _game: Game = null


func before_each() -> void:
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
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
		GameSettings.release_actions()
		OS.set_environment("EB_SETTINGS_PATH", "")
		if FileAccess.file_exists(TEST_SETTINGS_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	Engine.time_scale = 1.0


func _pool_enemies() -> Array[Enemy]:
	# Phase 2: Gegner hängen an ihrer jeweiligen Route (main, north, south).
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


## Schließt eine laufende Welle ab: alle Gegner töten und die Todesanimationen zu Ende fahren
## (dabei werden die Gegner in den Pool zurückgegeben).
func _kill_everything_and_finish_animations() -> Array[Enemy]:
	var killed: Array[Enemy] = []
	for enemy in _game.get_active_enemies():
		killed.append(enemy)
	for enemy in killed:
		enemy.take_damage(1000000.0)
	for enemy in _pool_enemies():
		if enemy.is_dying():
			# 3 s deckt auch die verlängerte Boss-Zerstörung (2,2 s) sicher ab.
			enemy.advance(3.0)
	return killed


func _spawn_wave_enemies(spawned_types: Array[String]) -> void:
	var listener := func(_wave: int, type: String) -> void:
		spawned_types.append(type)
	_game.wave_manager.enemy_type_spawn_requested.connect(listener)
	_game.wave_manager.advance(1000.0)
	_game.wave_manager.enemy_type_spawn_requested.disconnect(listener)


func _type_counts(enemies: Array[Enemy]) -> Dictionary:
	var counts := {}
	for enemy in enemies:
		var type := enemy.get_type()
		counts[type] = int(counts.get(type, 0)) + 1
	return counts


# --- Daten und HUD --------------------------------------------------------------

func test_game_uses_original_wave_definitions_and_hud_texts() -> void:
	check(_game.wave_manager.uses_definitions(), "Wellen kommen aus den Originaldaten")
	check_eq(GameData.total_waves(), 10)
	check_eq(_game.hud.get_wave_value(), "0 / 10")
	check_eq(_game.hud.get_wave_info_text(), "Nächste: Aufklärung · Startbonus 10 Credits")
	check_eq(_game.hud.get_phase_badge_text(), "Bereit · Nächste Welle 1: Aufklärung")
	check_eq(_game.wave_manager.get_wave_label(1), "Aufklärung")
	check_eq(_game.wave_manager.get_wave_label(10), "AT-AT")
	var labels: Array[String] = []
	for wave in range(1, 11):
		labels.append(_game.wave_manager.get_wave_label(wave))
	check_eq(labels, ["Aufklärung", "Vorstoß", "Scout-Fahrzeuge", "Sturmangriff", "Läuferangriff", "Zermürbung", "Schwere Kolonne", "Blitzvorstoß", "Letzte Welle vor dem Boss", "AT-AT"], "alle zehn Original-Wellennamen")


func test_all_ten_original_waves_composition_order_bonuses_and_victory() -> void:
	# Zusammensetzung je Welle (Kampfsystem-Overhaul):
	# [Sturmtruppler, Schneespäher, Schildträger, Feldtechniker, AT-ST, AT-AT].
	var expected_counts := [
		[10, 0, 0, 0, 0, 0], [12, 4, 0, 0, 0, 0], [10, 6, 0, 0, 1, 0], [12, 5, 2, 0, 2, 0], [12, 5, 2, 1, 3, 0],
		[14, 6, 3, 2, 3, 0], [16, 6, 4, 2, 4, 0], [18, 10, 4, 3, 5, 0], [22, 10, 5, 4, 6, 0], [18, 6, 2, 3, 4, 1],
	]
	var type_order: Array[String] = ["stormtrooper", "scout", "shield_bearer", "technician", "atSt", "atAt"]
	var rewards := {"stormtrooper": 12, "scout": 11, "shield_bearer": 24, "technician": 22, "atSt": 35, "atAt": 300}
	var total_bonus := 0
	var total_rewards := 0
	var total_start_bonus := 0
	var total_enemies := 0
	var expected_resources := 200
	# Phase 2: Schwelle „Schwere Bedrohung“ (12 mechanische Kills) wird in Welle 7 erreicht
	# und vergibt einmalig +50 Credits.
	var mechanical_kills := 0
	var objective_rewards := 0
	check_eq(_game.economy.resources, 200)
	check_eq(_game.economy.lives, 20)

	for wave in range(1, 11):
		var label := _game.wave_manager.get_wave_label(wave)
		var start_bonus := GameData.wave_start_bonus(wave)
		var clear_bonus := GameData.wave_clear_bonus(wave)
		check(_game.start_wave(), "Welle %d ist startbar" % wave)
		check(_game.wave_manager.is_wave_active())
		check_eq(_game.wave_manager.current_wave, wave)
		expected_resources += start_bonus
		total_start_bonus += start_bonus
		check_eq(_game.economy.resources, expected_resources, "Welle %d: Startbonus +%d sofort" % [wave, start_bonus])
		check_eq(_game.hud.get_wave_value(), "%d / 10" % wave)
		check_eq(_game.hud.get_wave_button().text, "Welle %d läuft" % wave)
		check(_game.hud.get_wave_button().disabled)
		var total := 0
		for c in expected_counts[wave - 1]:
			total += int(c)
		total_enemies += total
		check_eq(_game.hud.get_wave_info_text(), "Gegner erscheinen: 0 / %d · %s" % [total, label])

		var spawned_types: Array[String] = []
		_spawn_wave_enemies(spawned_types)
		var active := _game.get_active_enemies()
		check_eq(active.size(), total, "Welle %d: vollständige Gegnerzahl" % wave)
		check_eq(spawned_types.size(), total)
		var counts := _type_counts(active)
		for i in type_order.size():
			check_eq(int(counts.get(type_order[i], 0)), int(expected_counts[wave - 1][i]), "Welle %d: %s" % [wave, type_order[i]])

		# Spawn-Reihenfolge: unabhängige Referenz aus den Gruppendaten (Zeitpunkt delay + i*interval,
		# bei Gleichstand bleibt die Gruppenreihenfolge erhalten).
		var expected_groups: Array = GameData.wave(wave)["spawn"]
		var schedule: Array = []
		for g in expected_groups.size():
			var group: Dictionary = expected_groups[g]
			var group_delay := float(group.get("delay", 0.0))
			var group_interval := float(group.get("interval", 1.0))
			for n in int(group["count"]):
				schedule.append([group_delay + float(n) * group_interval, g, str(group["type"])])
		schedule.sort_custom(func(a: Array, b: Array) -> bool:
			if not is_equal_approx(float(a[0]), float(b[0])):
				return float(a[0]) < float(b[0])
			return int(a[1]) < int(b[1]))
		var expected_order: Array[String] = []
		for entry in schedule:
			expected_order.append(str(entry[2]))
		check_eq(spawned_types, expected_order, "Welle %d: Spawn-Reihenfolge laut Gruppendaten" % wave)

		# Rollen der Wellen: W1 nur Sturmtruppler, W2 führt Späher ein, W5 den Techniker, W10 beginnt mit dem Boss.
		if wave == 1:
			check(not spawned_types.has("atSt") and not spawned_types.has("atAt") and not spawned_types.has("scout"), "Welle 1: nur Sturmtruppler")
			check_eq(spawned_types[0], "stormtrooper")
		elif wave == 2:
			check_eq(spawned_types[0], "stormtrooper")
			check_eq(spawned_types[12], "scout", "Welle 2: erster Späher nach 5,0 s")
		elif wave == 5:
			check(spawned_types.has("technician") and not spawned_types.has("atAt"), "Welle 5: erster Feldtechniker")
		elif wave == 10:
			check_eq(spawned_types[0], "atAt", "Welle 10 beginnt mit dem AT-AT")

		# Lebensskalierung (Boss nicht skaliert).
		var hp_scale := GameData.enemy_health_multiplier(wave, false)
		for enemy in active:
			var base_hp := float(GameData.enemy(enemy.get_type())["hp"])
			var expected_hp := base_hp if enemy.is_boss() else base_hp * hp_scale
			check_almost_eq(enemy.max_health, expected_hp, 0.01, "Welle %d: %s-LP skaliert" % [wave, enemy.get_type()])
		if wave == 10:
			check_eq(_game.hud.get_boss_title_text(), "AT-AT  ·  3600 / 3600", "Boss mit unskalierten 3600 LP")
			check(_game.hud.is_boss_bar_visible())
			var boss: Enemy = null
			for enemy in active:
				if enemy.is_boss():
					boss = enemy
			check_not_null(boss)
			check_almost_eq(boss.max_health, 3600.0, 0.001)
		else:
			check(not _game.hud.is_boss_bar_visible())

		# Abschluss: alle Gegner töten (Todesanimationen laufen zu Ende).
		var credits_before_kills := _game.economy.resources
		var rewards_this_wave := 0
		for i in type_order.size():
			rewards_this_wave += int(expected_counts[wave - 1][i]) * int(rewards[type_order[i]])
		var mechanical_before := mechanical_kills
		mechanical_kills += int(expected_counts[wave - 1][4]) + int(expected_counts[wave - 1][5])
		var objective_gain := 0
		if mechanical_before < 12 and mechanical_kills >= 12:
			objective_gain = 50
			objective_rewards += 50
		var killed := _kill_everything_and_finish_animations()
		check_eq(killed.size(), total)
		total_rewards += rewards_this_wave
		total_bonus += clear_bonus
		expected_resources += rewards_this_wave + clear_bonus + objective_gain
		check_eq(_game.economy.resources, credits_before_kills + rewards_this_wave + clear_bonus + objective_gain, "Welle %d: Belohnungen + Abschlussbonus +%d + Zielbonus +%d" % [wave, clear_bonus, objective_gain])
		check_eq(_game.get_active_enemy_count(), 0)
		check_eq(_game.get_enemy_pool_active_count(), 0, "Welle %d: alle Gegner zurück im Pool" % wave)
		check(not _game.wave_manager.is_wave_active())
		check(not _game.hud.is_boss_bar_visible(), "Boss-Leiste nach dem Sieg über den AT-AT aus")

		if wave < 10:
			check(not _game.is_game_over())
			check(not _game.hud.get_wave_button().disabled)
			check_eq(_game.hud.get_wave_button().text, "Welle %d starten" % (wave + 1))
			var next_label := _game.wave_manager.get_wave_label(wave + 1)
			check_eq(_game.hud.get_wave_info_text(), "Nächste: %s · Startbonus %d Credits" % [next_label, GameData.wave_start_bonus(wave + 1)])
			check(_game.hud.is_phase_badge_visible())
			check_eq(_game.hud.get_phase_badge_text(), "Bereit · Nächste Welle %d: %s" % [wave + 1, next_label])
			check_eq(_game.hud.get_enemies_value(), "0")
			check_almost_eq(_game.hud.get_wave_progress(), 0.0, 0.001)
		else:
			check(_game.is_game_over(), "Nach Welle 10 ist die Schlacht gewonnen")
			check(_game.is_victory())
			check(_game.economy.lives > 0)
			check(_game.hud.is_end_overlay_visible())
			check_eq(_game.hud.get_end_title(), "Echo Base hält!")
			check(_game.hud.get_wave_button().disabled)
			check_eq(_game.hud.get_wave_button().text, "Alle Wellen beendet")
			check_eq(_game.hud.get_wave_value(), "10 / 10")
			check(_game.hud.get_end_text().contains("10 von 10 Wellen"), "Siegestext nennt alle zehn Wellen")
			check_eq(_game.get_active_enemy_count(), 0)

	# Gesamtsummen aus den Overhaul-Wellendaten.
	check_eq(total_enemies, 268, "268 Gegner über alle zehn Wellen")
	check_eq(total_start_bonus, 190, "Startboni: 10 + 12 + ... + 28")
	check_eq(total_bonus, 25 * 10 + 5 * 55, "Abschlussboni: 25 + 5 * Welle")
	check_eq(total_rewards, 4504, "Belohnungen aller 268 Gegner")
	check_eq(objective_rewards, 50, "nur die Schwere-Bedrohung-Belohnung wird in diesem Lauf vergeben")
	check_eq(_game.economy.resources, 200 + 190 + total_rewards + 525 + 50)
	check_eq(expected_resources, _game.economy.resources)


# --- Autostart ------------------------------------------------------------------

func test_autostart_starts_waves_and_stops_after_toggle() -> void:
	var auto_button := _game.hud.get_autostart_button()
	auto_button.pressed.emit()
	check(_game.is_autostart())
	check_almost_eq(_game.get_autostart_timer(), 2.5, 0.001)
	check_eq(_game.hud.get_phase_badge_text(), "Autostart · Welle 1 („Aufklärung“) beginnt in 2.5 s")
	_game._process(1.0)
	check_eq(_game.hud.get_phase_badge_text(), "Autostart · Welle 1 („Aufklärung“) beginnt in 1.5 s")
	_game._process(1.6)
	check(_game.wave_manager.is_wave_active(), "Autostart hat Welle 1 gestartet")
	check_eq(_game.wave_manager.current_wave, 1)
	check_eq(_game.economy.resources, 210, "Startbonus auch beim Autostart")
	check_almost_eq(_game.get_autostart_timer(), 0.0, 0.001)
	check(not _game.hud.is_phase_badge_visible())

	# Welle 1 abschließen: Autostart plant Welle 2 mit Originalnamen und der
	# Vorbereitungszeit aus den Gameplay-Einstellungen (Standard 10 s, Phase 2).
	_game.wave_manager.advance(1000.0)
	_kill_everything_and_finish_animations()
	check(not _game.wave_manager.is_wave_active())
	check(_game.is_autostart())
	check_almost_eq(_game.get_autostart_timer(), 10.0, 0.001)
	check_eq(_game.get_autostart_timer(), _game.prep_duration())
	check(_game.hud.is_prep_window_visible(), "Vorbereitungsfenster erscheint nach Wellenabschluss")
	check(_game.hud.is_phase_badge_visible())
	check_eq(_game.hud.get_phase_badge_text(), "Autostart · Welle 2 („Vorstoß“) beginnt in 10.0 s")
	check_eq(_game.hud.get_wave_info_text(), "Autostart: Welle 2 („Vorstoß“) beginnt in 10.0 s")
	_game._process(10.1)
	check(_game.wave_manager.is_wave_active())
	check_eq(_game.wave_manager.current_wave, 2)
	check(not _game.hud.is_prep_window_visible(), "Vorbereitungsfenster schließt beim Wellenstart")
	check_eq(_game.economy.resources, 200 + 10 + 120 + 30 + 12)

	# Während Welle 2 Autostart abschalten: nach dem Abschluss kein Timer, keine Phase.
	auto_button.pressed.emit()
	check(not _game.is_autostart())
	_game.wave_manager.advance(1000.0)
	_kill_everything_and_finish_animations()
	check_almost_eq(_game.get_autostart_timer(), 0.0, 0.001)
	check(_game.hud.is_phase_badge_visible())
	check_eq(_game.hud.get_phase_badge_text(), "Bereit · Nächste Welle 3: Scout-Fahrzeuge")
	check_eq(_game.hud.get_wave_info_text(), "Nächste: Scout-Fahrzeuge · Startbonus 14 Credits")
	_game._process(5.0)
	check(not _game.wave_manager.is_wave_active(), "ohne Autostart startet keine Welle von selbst")
	check_eq(_game.wave_manager.current_wave, 2)


# --- Spielgeschwindigkeit -------------------------------------------------------

func test_speed_buttons_scale_time_from_1x_to_4x() -> void:
	check_eq(_game.get_speed(), 1)
	check_almost_eq(Engine.time_scale, 1.0, 0.0001)
	_game.start_wave()
	for speed in [2, 3, 4]:
		_game.hud.get_speed_button(speed).pressed.emit()
		check_eq(_game.get_speed(), speed)
		check_eq(_game.hud.get_speed(), speed)
		check_almost_eq(Engine.time_scale, float(speed), 0.0001, "Tempo %d× beschleunigt die Spielzeit" % speed)
		check(_game.wave_manager.is_wave_active(), "Tempowechsel bricht die Welle nicht ab")
		check_eq(_game.wave_manager.current_wave, 1)

	# Effekte und Projektile laufen in Spielzeit: 4× verkürzt ihre Dauer entsprechend.
	var fx := _game.get_combat_fx()
	fx.play_hit(Vector3.ZERO, true)
	check_eq(fx.active_hit_count(), 1)
	_game.hud.get_speed_button(1).pressed.emit()
	check_eq(_game.get_speed(), 1)
	check_almost_eq(Engine.time_scale, 1.0, 0.0001)
	check_eq(_game.hud.get_speed(), 1)


# --- Niederlage, Neustart, Pooling ----------------------------------------------

func test_boss_breakthrough_defeat_restart_and_enemy_pool_reuse() -> void:
	_game.hud.get_speed_button(4).pressed.emit()
	check(_game.start_wave())
	check_eq(_game.economy.resources, 210)
	# Statt des normalen Welleninhalts einen AT-AT auf das Feld lassen (Boss-Leiste + Durchbruch).
	_game.wave_manager.enemy_type_spawn_requested.emit(10, "atAt")
	var enemies := _game.get_active_enemies()
	check_eq(enemies.size(), 1)
	var boss := enemies[0]
	check(boss.is_boss())
	check(_game.hud.is_boss_bar_visible())
	boss.advance(1000.0)
	check_eq(_game.economy.lives, 0, "AT-AT-Durchbruch kostet alle 20 Leben")
	check(_game.is_game_over())
	check(not _game.is_victory())
	check_eq(_game.hud.get_end_title(), "Echo Base gefallen")
	check(not _game.wave_manager.is_wave_active())
	check_eq(_game.get_active_enemy_count(), 0)
	check(not _game.hud.is_boss_bar_visible())
	check_almost_eq(Engine.time_scale, 1.0, 0.0001, "Niederlage stoppt die beschleunigte Spielzeit")

	# Neustart über den Neustart-Knopf der Niederlage-Überblendung.
	_game.hud.new_game_pressed.emit()
	check(_game.is_playing())
	check_eq(_game.get_speed(), 1, "Neustart beginnt wieder mit 1× Tempo")
	check_almost_eq(Engine.time_scale, 1.0, 0.0001)
	check(not _game.is_game_over())
	check_eq(_game.economy.resources, 200)
	check_eq(_game.economy.lives, 20)
	check_eq(_game.wave_manager.current_wave, 0)
	check(_game.wave_manager.uses_definitions(), "Originalwellen bleiben nach Neustart aktiv")
	check_eq(_game.hud.get_wave_value(), "0 / 10")
	check_eq(_game.hud.get_wave_info_text(), "Nächste: Aufklärung · Startbonus 10 Credits")
	check_eq(_game.hud.get_wave_button().text, "Welle 1 starten")
	check_eq(_game.get_enemy_pool_active_count(), 0)
	check_eq(_game.projectile_pool.active_count(), 0)
	check(not _game.get_combat_fx().has_active_effects())
	check(not _game.hud.is_end_overlay_visible())

	# Pooling: Welle 1 (10 Truppler) braucht keine neuen Gegnerknoten.
	var created_before := _game.get_enemy_pool_created_count()
	check(_game.start_wave())
	_game.wave_manager.advance(1000.0)
	check_eq(_game.get_active_enemy_count(), 10)
	check_eq(_game.get_enemy_pool_created_count(), created_before, "Gegner kommen aus dem bestehenden Pool")
	var first := _game.get_active_enemies()[0]
	check_eq(first.get_type(), "stormtrooper")
	check_almost_eq(first.max_health, 34.0, 0.001, "Welle 1 ohne Lebensskalierung")
	check_almost_eq(first.move_speed, 1.725, 0.001)
	check_eq(_game.hud.get_wave_info_text(), "Gegner erscheinen: 10 / 10 · Aufklärung")
	check_eq(_game.get_enemy_pool_active_count(), 10)
	check_eq(_game.get_enemy_pool_available_count(), created_before - 10)


func test_restart_during_boss_wave_clears_boss_and_effects() -> void:
	check(_game.start_wave())
	_game.wave_manager.enemy_type_spawn_requested.emit(10, "atAt")
	_game.wave_manager.enemy_type_spawn_requested.emit(1, "stormtrooper")
	check_eq(_game.get_active_enemy_count(), 2)
	var boss: Enemy = null
	var trooper: Enemy = null
	for enemy in _game.get_active_enemies():
		if enemy.is_boss():
			boss = enemy
		else:
			trooper = enemy
	check_not_null(boss)
	check_not_null(trooper)
	boss.take_damage(1000.0)
	check(_game.hud.is_boss_bar_visible(), "Boss-Leiste zeigt den Schaden")
	check(_game.hud.get_boss_ratio() < 1.0)
	trooper.take_damage(1000.0)
	check(_game.get_combat_fx().has_active_effects())
	check_eq(_game.get_combat_fx().active_explosion_count(), 1, "Truppler-Todeseffekt läuft")
	check_eq(_game.get_combat_fx().active_text_count(), 1, "Belohnungstext läuft")
	check(_game.hud.is_boss_bar_visible())

	_game.start_new_game()
	_game.main_menu.close_instant()
	check(_game.is_playing())
	check(not _game.hud.is_boss_bar_visible(), "Neustart blendet die Boss-Leiste aus")
	check(not _game.get_combat_fx().has_active_effects(), "Neustart leert alle Effekte")
	check_eq(_game.get_active_enemy_count(), 0)
	check_eq(_game.get_enemy_pool_active_count(), 0)
	check_eq(_game.wave_manager.current_wave, 0)
	check_eq(_game.hud.get_wave_info_text(), "Nächste: Aufklärung · Startbonus 10 Credits")
	check(_game.start_wave())
	_game.wave_manager.advance(0.0)
	check(_game.hud.get_enemies_value() == "1", "Neustart: Welle 1 beginnt wieder mit einem Gegner")
	check_eq(_game.get_active_enemies()[0].get_type(), "stormtrooper")
