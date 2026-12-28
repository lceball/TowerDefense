extends TestCase
## Integrationstests der Hauptszene: Hauptmenü, HUD, Bausystem, Wellen, Einstellungen,
## Pause, Fokusverlust, End-Overlay, Neustart und Rückkehr ins Hauptmenü.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_game_scene_settings.cfg"

var _game: Game


func before_each() -> void:
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
	_remove_test_settings()
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)


func after_each() -> void:
	root.remove_child(_game)
	_game.free()
	Engine.time_scale = 1.0
	Engine.max_fps = 0
	GameSettings.release_actions()
	_remove_test_settings()
	OS.set_environment("EB_SETTINGS_PATH", "")


func _remove_test_settings() -> void:
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))


func _begin_battle() -> void:
	_game.start_new_game()
	_game.main_menu.close_instant()


func _press_key(keycode: int) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode as Key
	event.pressed = true
	_game._unhandled_input(event)


func _key_event(keycode: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode as Key
	event.pressed = true
	return event


## Freie Schneeflächen (x, z) mit genügend Abstand zueinander, zur Straße und zum Rand.
const FREE_POINTS: Array[Vector2] = [
	Vector2(-15.0, 2.0), Vector2(-12.0, 2.0), Vector2(-9.0, 2.0),
	Vector2(-4.0, 0.0), Vector2(3.0, 1.0), Vector2(-3.0, 5.5),
]


func _nearest_free_to_spawn() -> Vector2:
	# Freie Fläche nördlich des geraden L1-Weststücks (z = −8,2), 3,6 m von der Straße.
	return Vector2(-15.0, -4.6)


func _wait_until_visible_gone(menu: MainMenu, max_ms: int = 900) -> void:
	var deadline := Time.get_ticks_msec() + max_ms
	while Time.get_ticks_msec() < deadline and menu.visible:
		await tree.process_frame


# --- Hauptmenü und Start ------------------------------------------------------

func test_starts_in_main_menu_with_hidden_hud_and_original_values() -> void:
	check(_game.is_in_menu())
	check(_game.main_menu.is_open())
	check(not _game.hud.visible, "HUD ist im Hauptmenü ausgeblendet")
	check_eq(_game.economy.resources, 200, "Original-Startcredits")
	check_eq(_game.economy.lives, 20, "Original-Leben")
	check_eq(_game.wave_manager.current_wave, 0)
	check_eq(Engine.time_scale, 1.0)
	check_eq(_game.snow.get_flake_count(), 130, "Schneefall Normal = 130 Flocken")
	check(not _game.snow.visible, "Im Weltraum-Hauptmenü fällt kein Schnee")
	var texts := _game.main_menu.get_title_texts()
	check_eq(texts["star"], "STAR")
	check_eq(texts["fight"], "FIGHT")
	check_eq(texts["sub"], "KAMPF UM DIE GALAXIS")
	check(_game.main_menu.get_button("continue").disabled)
	check_not_null(_game.main_menu.get_button("start"))
	check_not_null(_game.main_menu.get_button("settings"))
	check_not_null(_game.main_menu.get_button("quit"))
	check_not_null(_game.settings)
	check_eq(_game.settings.data["graphics"]["resolution"], "1360x860")
	check_eq(_game.camera.sensitivity, 100.0)
	check(_game.camera.inertia_enabled)


func test_menu_scene_has_required_nodes_and_valid_path() -> void:
	check_not_null(_game.map)
	check_not_null(_game.map.path)
	check(_game.map.path.curve.get_baked_length() > 40.0, "Gegnerpfad braucht nutzbare Länge")
	check(not _game.map.has_node("Spots"), "Karte hat keine festen Bauplätze mehr")
	check(not ("build_spots" in _game.map), "Karte verwaltet keine Bauplätze mehr")
	check_not_null(_game.camera)
	check(_game.camera.current, "Kamera muss aktiv sein")
	check(_game.camera.global_position.y > 800.0, "Menü-Kamera steht im Weltraum")
	var forward := -_game.camera.global_transform.basis.z
	var to_space := (CameraRig.MENU_FOCUS - _game.camera.global_position).normalized()
	check(forward.dot(to_space) > 0.9, "Kamera blickt im Menü auf die Raumschiffe")
	check(_game.camera.is_menu_pose(), "Im Hauptmenü steht die Weltraum-Pose")
	check(_game.get_space_backdrop() != null and _game.get_space_backdrop().visible, "Weltraum-Kulisse ist sichtbar")
	check_not_null(_game.map.get_echo_base())
	check_not_null(_game.map.get_star_destroyer())
	check_not_null(_game.map.get_terrain())
	check_not_null(_game.hud)
	check_not_null(_game.wave_manager)
	check_not_null(_game.projectile_pool)
	check_not_null(_game.main_menu)
	check_not_null(_game.settings_panel)


func test_start_button_switches_to_gameplay_with_full_hud() -> void:
	_game.main_menu.get_button("start").pressed.emit()
	check(_game.is_in_menu(), "Start öffnet zuerst das Hauptquartier")
	check(_game.is_headquarters_open(), "Hauptquartier geöffnet")
	check(not _game.galaxy_selection.is_open(), "Planetenauswahl noch geschlossen")
	_game.headquarters.activate_station("strategy_table")
	check(_game.galaxy_selection.is_open(), "Strategietisch öffnet die Planetenauswahl")
	_game.galaxy_selection.complete_transition_now()
	_game.galaxy_selection.get_hoth_button().pressed.emit()
	_game.galaxy_selection.complete_transition_now()
	_game.galaxy_selection.select_mission("echo_base")
	check(_game.galaxy_selection.get_card().is_showing())
	_game.galaxy_selection.get_card().get_start_button().pressed.emit()
	check(_game.is_playing())
	check(_game.hud.visible)
	check(not _game.main_menu.visible, "Hauptmenü ist ausgeblendet")
	check_eq(_game.hud.get_credits_value(), "200")
	check_eq(_game.hud.get_lives_value(), "20")
	check_eq(_game.hud.get_wave_value(), "0 / 10")
	check_eq(_game.hud.get_enemies_value(), "0")
	check_eq(_game.hud.get_towers_value(), "0")
	var wave_button := _game.hud.get_wave_button()
	check(not wave_button.disabled)
	check_eq(wave_button.text, "Welle 1 starten")
	check_eq(_game.hud.get_wave_info_text(), "Nächste: Aufklärung · Startbonus 10 Credits")
	check_eq(_game.hud.get_phase_badge_text(), "Bereit · Nächste Welle 1: Aufklärung")
	check(_game.hud.is_phase_badge_visible())
	check_eq(_game.hud.get_tower_info_text(), HUD.TOWER_IDLE_TEXT)
	check_eq(Engine.time_scale, 1.0)
	check(not _game.main_menu.visible, "Hauptmenü bleibt während der Schlacht ausgeblendet")
	check(not _game.main_menu.is_open())
	check(_game.hud.visible, "HUD bleibt sichtbar")


# --- Bau-Dock und Bauen -------------------------------------------------------

func test_build_cards_match_original_and_select_all_tower_types() -> void:
	_begin_battle()
	for type in ["clone_trooper", "clone_heavy", "ahsoka", "anakin"]:
		var card := _game.hud.get_card(type)
		var def := GameData.tower(type)
		check_not_null(card)
		check(has_text(card, str(def["name"])))
		check(has_text(card, "%d Credits" % int(def["cost"])))
		check(has_text(card, str(def["desc"])))
		check(has_text(card, "Bereit"))
	check(has_text(_game.hud.get_card("clone_trooper"), "1"))
	check(has_text(_game.hud.get_card("clone_heavy"), "2"))
	check(has_text(_game.hud.get_card("ahsoka"), "3"))
	check(has_text(_game.hud.get_card("anakin"), "4"))

	_game.hud.get_card("clone_trooper").pressed.emit()
	check_eq(_game.get_build_type(), "clone_trooper")
	check(_game.hud.is_card_selected("clone_trooper"))
	_game.hud.get_card("clone_trooper").pressed.emit()
	check_eq(_game.get_build_type(), "", "zweiter Klick hebt die Auswahl auf")
	check(not _game.hud.is_card_selected("clone_trooper"))

	_game.hud.get_card("clone_heavy").pressed.emit()
	check_eq(_game.get_build_type(), "clone_heavy", "Klon-Schwerer ist baubar")
	check(_game.hud.is_card_selected("clone_heavy"))
	_game.hud.get_card("ahsoka").pressed.emit()
	check_eq(_game.get_build_type(), "ahsoka", "Ahsoka ist baubar")
	check(_game.hud.is_card_selected("ahsoka"))
	_game.hud.get_card("anakin").pressed.emit()
	check_eq(_game.get_build_type(), "anakin", "Anakin ist baubar")
	check(_game.hud.is_card_selected("anakin"))

	_press_key(KEY_1)
	check_eq(_game.get_build_type(), "clone_trooper", "Taste 1 wählt den Klon-Soldaten")
	_press_key(KEY_4)
	check_eq(_game.get_build_type(), "anakin", "Taste 4 wählt Anakin")
	_press_key(KEY_3)
	check_eq(_game.get_build_type(), "ahsoka", "Taste 3 wählt Ahsoka")
	_press_key(KEY_2)
	check_eq(_game.get_build_type(), "clone_heavy", "Taste 2 wählt den Klon-Schweren")
	_press_key(KEY_ESCAPE)
	check_eq(_game.get_build_type(), "", "Esc hebt die Bauauswahl auf")


func test_new_tower_types_build_with_their_costs_and_jedi_dock() -> void:
	_begin_battle()
	_game.economy.earn(430)
	var types := ["clone_trooper", "clone_heavy", "ahsoka", "anakin"]
	var points: Array[Vector2] = [FREE_POINTS[0], FREE_POINTS[1], FREE_POINTS[2], FREE_POINTS[3]]
	var towers: Array[Tower] = []
	for i in types.size():
		_game.hud.get_card(types[i]).pressed.emit()
		check(_game.place_tower_at(points[i], types[i]), "%s muss an freier Fläche baubar sein" % types[i])
		var tower := _game.towers_root.get_child(_game.towers_root.get_child_count() - 1) as Tower
		towers.append(tower)
		check_eq(tower.get_type(), types[i])
	# Phase 2: Mit der vierten Einheit sind drei unterschiedliche Synergien aktiv –
	# das optionale Ziel „Synergieexperte“ schaltet einmalig +50 Credits frei.
	check(_game.get_objectives().is_completed("synergy_expert"), "Synergieexperte nach drei aktiven Synergien erfüllt")
	check_eq(_game.economy.resources, 630 - 60 - 110 - 120 - 130 + 50, "Kosten 60 / 110 / 120 / 130 + 50 Zielbonus")
	check_eq(_game.hud.get_towers_value(), "4")

	var ahsoka := towers[2]
	check_eq(str(ahsoka.stats["weapon_kind"]), "melee", "Ahsoka kämpft ohne Skills nur im Nahkampf")
	check(not bool(ahsoka.stats["sabre_throw"]))
	_game.set_selected_tower(ahsoka)
	var info := _game.hud.get_tower_info_text()
	check(info.contains("Ahsoka Tano"))
	check(info.contains("Nur Nahkampf mit Lichtschwert"))
	# Ahsoka (-9, 2) und Anakin (-4, 0) stehen im Jedi-Kampfverbund: +15 % Schaden, +8 % Feuerrate.
	check(_game.is_synergy_active("jedi_bond"), "Jedi-Kampfverbund ist aktiv")
	check_almost_eq(float(ahsoka.stats["damage"]), 26.0 * 1.15, 0.01, "Ahsoka-Schaden mit Jedi-Kampfverbund")
	check(info.contains("Schaden: %s · RW: 78" % _fmt_stat(float(ahsoka.stats["damage"]))))
	check(info.contains("Verkauf: +72"))
	# Der Skill Tree ist der einzige Weg: erst XP sammeln (Level 2 = 60 XP = 1 Punkt), dann freischalten.
	check(not _game.hud.has_method("get_upgrade_button"), "kein Credit-Upgrade mehr im Trupp-Panel")
	check_eq(_game.hud.get_skill_button().text, "SKILL TREE", "ohne Punkte kein Zähler")
	check(not _game.hud.get_skill_button().disabled)
	_game.hud.get_skill_button().pressed.emit()
	check(_game.is_skill_tree_open(), "Skill-Button öffnet den Skill Tree der ausgewählten Einheit")
	check_eq(_game.get_skill_tree_panel().get_tower(), ahsoka)
	check_eq(_game.get_skill_tree_panel().node_state("ahsoka_b1"), "ready", "ohne Punkte nicht freischaltbar")
	_game.close_skill_tree()
	check(not _game.is_skill_tree_open())
	ahsoka.add_xp(60.0)
	check_eq(ahsoka.get_level(), 2, "60 XP bringen Charakterstufe 2")
	check_eq(_game.hud.get_toast_text(), "Ahsoka Tano erreicht Level 2 – +1 Skillpunkt!")
	check_eq(_game.hud.get_skill_button().text, "SKILL TREE · 1")
	_game.hud.get_skill_button().pressed.emit()
	check(_game.is_skill_tree_open())
	check_eq(_game.get_skill_tree_panel().node_state("ahsoka_b1"), "available")
	_game._on_skill_unlock_requested("ahsoka_b1")
	check_eq(str(ahsoka.stats["weapon_kind"]), "sabre", "Lichtschwertwurf per Skill-Tree-Knoten freigeschaltet")
	check(bool(ahsoka.stats["sabre_throw"]))
	check_eq(ahsoka.get_progress().available_points(), 0)
	_game.close_skill_tree()
	info = _game.hud.get_tower_info_text()
	check(info.contains("Lichtschwertwurf freigeschaltet"))
	check_almost_eq(float(ahsoka.stats["damage"]), 26.0 * 1.15, 0.01, "Lichtschwertwurf ändert den Basisschaden nicht")
	check(info.contains("Schaden: %s · RW: 165" % _fmt_stat(float(ahsoka.stats["damage"]))))
	check(info.contains("Fläche: 42"))
	check(info.contains("Verkauf: +72"), "Skillpunkte kosten keine Credits")
	check_eq(_game.economy.resources, 630 - 60 - 110 - 120 - 130 + 50, "Skill-Tree kostet keine Credits (+50 einmalige Zielprämie Synergieexperte)")


func test_building_clone_trooper_costs_sixty_credits_and_respects_credits() -> void:
	_begin_battle()
	check(not _game.place_tower_at(FREE_POINTS[0], ""), "ohne gewählten Turmtyp wird nicht gebaut")
	check_eq(_game.towers_root.get_child_count(), 0)

	_game.hud.get_card("clone_trooper").pressed.emit()
	check(_game.place_tower_at(FREE_POINTS[0], "clone_trooper"), "Klon-Soldat muss auf freier Schneefläche baubar sein")
	check_eq(_game.towers_root.get_child_count(), 1)
	check_eq(_game.economy.resources, 140, "Klon-Soldat kostet 60 Credits")
	check_eq(_game.hud.get_credits_value(), "140")
	check_eq(_game.hud.get_towers_value(), "1")
	check_eq(_game.get_build_type(), "clone_trooper", "bei genug Credits bleibt der Turmtyp gewählt")

	check(_game.place_tower_at(FREE_POINTS[1], "clone_trooper"))
	check(_game.place_tower_at(FREE_POINTS[2], "clone_trooper"))
	check_eq(_game.economy.resources, 20)
	check_eq(_game.hud.get_credits_value(), "20")
	check_eq(_game.hud.get_towers_value(), "3")
	check_eq(_game.get_build_type(), "", "unter 60 Credits wird die Auswahl wie im Original aufgehoben")
	var trooper_card := _game.hud.get_card("clone_trooper")
	check(not trooper_card.disabled, "Karte bleibt für die Rückmeldung anklickbar")
	check_eq(_game.hud.get_card_affordability_text("clone_trooper"), "Fehlt 40")
	check_eq(_game.hud.get_card_affordability_text("clone_heavy"), "Fehlt 90")
	check_eq(_game.hud.get_card_affordability_text("ahsoka"), "Fehlt 100")
	check_eq(_game.hud.get_card_affordability_text("anakin"), "Fehlt 110")
	check_almost_eq(trooper_card.modulate.a, 1.0, 0.001, "Karte bleibt lesbar, Zustand kommt über Text und Rahmen")

	trooper_card.pressed.emit()
	check_eq(_game.get_build_type(), "clone_trooper", "Klick auf die Karte wählt trotz Warnung")
	check_eq(_game.hud.get_toast_text(), "Nicht genug Credits für Klon-Soldat.")
	check(not _game.place_tower_at(FREE_POINTS[3], "clone_trooper"), "Bau muss an fehlenden Credits scheitern")
	check_eq(_game.towers_root.get_child_count(), 3)
	check_eq(_game.economy.resources, 20)
	check_eq(_game.hud.get_toast_text(), "Nicht genug Credits für Klon-Soldat.")


func test_building_on_occupied_or_invalid_place_shows_original_toast() -> void:
	_begin_battle()
	_game.hud.get_card("clone_trooper").pressed.emit()
	check(_game.place_tower_at(FREE_POINTS[3], "clone_trooper"))
	check_eq(_game.economy.resources, 140)

	# Zweiter Bauversuch auf demselben Platz.
	check(not _game.place_tower_at(FREE_POINTS[3], "clone_trooper"))
	check_eq(_game.hud.get_toast_text(), "Dort ist kein Platz zum Bauen.")
	check_eq(_game.economy.resources, 140)

	# Auf der Straße, außerhalb des Spielfelds und in Echo Base ist kein Bau erlaubt.
	var road_sample: Vector2 = _game.map.route_centerline_2d("main")[_game.map.route_centerline_2d("main").size() / 2]
	var base_sample := Vector2(14.5, 3.5)
	check(not _game.can_place_at(road_sample), "Straße ist gesperrt")
	check(_game.placement_reason(road_sample) == PlacementRules.REASON_PATH)
	check(not _game.can_place_at(Vector2(25.0, 0.0)), "Hintergrund ist gesperrt")
	check(not _game.can_place_at(base_sample), "Echo Base ist gesperrt")
	check(not _game.place_tower_at(road_sample, "clone_trooper"))
	check_eq(_game.hud.get_toast_text(), "Dort ist kein Platz zum Bauen.")
	var road_near := road_sample + Vector2(0.2, 0.0)
	check(not _game.place_tower_at(road_near, "clone_trooper"), "zu nah an der Straße")
	check(not _game.place_tower_at(Vector2(-17.3, 2.0), "clone_trooper"), "zu nah am Spielfeldrand")
	check(not _game.place_tower_at(FREE_POINTS[3] + Vector2(0.6, 0.0), "clone_trooper"), "zu nah an einem anderen Turm")
	check_eq(_game.economy.resources, 140)

	# Klick ins Leere (Himmel) mit gewähltem Turmtyp.
	_game.hud.toast("")
	_game._handle_world_click(Vector2(6.0, 6.0))
	check_eq(_game.hud.get_toast_text(), "Dort ist kein Platz zum Bauen.")
	check_eq(_game.economy.resources, 140)


func test_clicking_world_with_selected_type_builds_and_right_click_clears() -> void:
	_begin_battle()
	_game.camera.complete_transition()
	await tree.physics_frame
	await tree.physics_frame
	_game.hud.get_card("clone_trooper").pressed.emit()
	var screen_position := _game.camera.unproject_position(Vector3(FREE_POINTS[0].x, 0.0, FREE_POINTS[0].y))
	_game._handle_world_click(screen_position)
	check_eq(_game.towers_root.get_child_count(), 1, "Klick auf freie Schneefläche baut den gewählten Turm")
	var built := _game.towers_root.get_child(0) as Tower
	check_not_null(built)
	check_almost_eq(built.position.x, FREE_POINTS[0].x, 0.05)
	check_almost_eq(built.position.z, FREE_POINTS[0].y, 0.05)
	check_eq(_game.economy.resources, 140)

	# Klick ohne Turmtyp wählt den gebauten Turm aus.
	_game.hud.get_card("clone_trooper").pressed.emit()
	check_eq(_game.get_build_type(), "")
	await tree.physics_frame
	await tree.physics_frame
	var tower_screen := _game.camera.unproject_position(built.global_position + Vector3(0.0, 1.4, 0.0))
	_game._handle_world_click(tower_screen)
	check_eq(_game.get_selected_tower(), built, "Klick auf den Turm wählt ihn aus")
	check(built.is_selected())

	_game.hud.get_card("clone_trooper").pressed.emit()
	check_eq(_game.get_build_type(), "clone_trooper")
	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	right_click.pressed = true
	_game._unhandled_input(right_click)
	check_eq(_game.get_build_type(), "", "Rechtsklick hebt die Bauauswahl auf")
	check_null(_game.get_selected_tower(), "Rechtsklick hebt die Turmauswahl auf")

	# Klick auf leere Schneefläche wählt nichts aus.
	_game._handle_world_click(_game.camera.unproject_position(Vector3(FREE_POINTS[1].x, 0.0, FREE_POINTS[1].y)))
	check_null(_game.get_selected_tower())
	check_eq(_game.towers_root.get_child_count(), 1)


# --- Wellen-Dock und Kampf ----------------------------------------------------

func test_wave_dock_flow_progress_and_enemies_counter() -> void:
	_begin_battle()
	_game.hud.start_wave_pressed.emit()
	check(_game.wave_manager.is_wave_active())
	check_eq(_game.wave_manager.current_wave, 1)
	var wave_button := _game.hud.get_wave_button()
	check(wave_button.disabled)
	check_eq(wave_button.text, "Welle 1 läuft")
	check_eq(_game.hud.get_wave_value(), "1 / 10")
	check_eq(_game.hud.get_wave_info_text(), "Gegner erscheinen: 0 / 10 · Aufklärung")
	check(not _game.hud.is_phase_badge_visible(), "während der Welle ist das Phasen-Badge ausgeblendet")
	check_eq(_game.economy.resources, 210, "Startbonus Welle 1: +10 Credits")

	_game.wave_manager.advance(0.0)
	check_eq(_game.hud.get_enemies_value(), "1")
	check_eq(_game.hud.get_wave_info_text(), "Gegner erscheinen: 1 / 10 · Aufklärung")
	var enemies := _game.get_active_enemies()
	check_eq(enemies.size(), 1)
	check_eq(enemies[0].get_type(), "stormtrooper", "Welle 1 besteht aus Sturmtrupplern")
	enemies[0].take_damage(1000.0)
	check_eq(_game.hud.get_enemies_value(), "0")
	check_almost_eq(_game.hud.get_wave_progress(), 1.0 / 10.0, 0.01)
	check_eq(_game.hud.get_wave_info_text(), "Gegner erscheinen: 1 / 10 · Aufklärung")
	check_eq(_game.economy.resources, 222, "Erster Gegner gibt 12 Credits")

	_game.wave_manager.advance(1000.0)
	check_eq(_game.hud.get_enemies_value(), "9", "ein Gegner wurde bereits besiegt, neun sind auf dem Feld")
	check_eq(_game.hud.get_wave_info_text(), "Gegner erscheinen: 10 / 10 · Aufklärung")
	for enemy in _game.get_active_enemies():
		enemy.take_damage(1000.0)
	check(not _game.wave_manager.is_wave_active())
	check_eq(_game.hud.get_enemies_value(), "0")
	check(not wave_button.disabled, "nächste Welle ist wieder startbar")
	check_eq(wave_button.text, "Welle 2 starten")
	check_eq(_game.hud.get_wave_info_text(), "Nächste: Vorstoß · Startbonus 12 Credits")
	check(_game.hud.is_phase_badge_visible())
	check_eq(_game.hud.get_phase_badge_text(), "Bereit · Nächste Welle 2: Vorstoß")
	check_eq(_game.hud.get_wave_value(), "1 / 10", "Welle zeigt die zuletzt gestartete Welle")
	check_eq(_game.hud.get_wave_progress(), 0.0)
	check_eq(_game.economy.resources, 200 + 10 + 10 * 12 + 30, "Startbonus +10, 10 Belohnungen, Abschlussbonus +30")


func test_tower_kills_enemy_and_grants_reward() -> void:
	_begin_battle()
	var point := _nearest_free_to_spawn()
	_game.hud.get_card("clone_trooper").pressed.emit()
	check(_game.place_tower_at(point, "clone_trooper"), "Turm in Spawnnähe muss baubar sein")
	check_eq(_game.economy.resources, 140)
	check_eq(_game.hud.get_towers_value(), "1")
	_game.start_wave()
	var start_resources := _game.economy.resources
	var frames := 0
	while _game.economy.resources == start_resources and frames < 600:
		await tree.physics_frame
		frames += 1
	check(frames < 600, "Turm soll einen Gegner innerhalb von 10 Sekunden besiegen")
	check_eq(_game.economy.resources, start_resources + 12, "erster Abschuss gibt 12 Credits")
	check_eq(_game.hud.get_credits_value(), str(start_resources + 12))
	check(_game.hud.get_wave_progress() > 0.0, "Wellenfortschritt steigt nach einem Abschuss")
	check_eq(_game.wave_manager.get_enemies_remaining(), 9, "Welle 1 hat 10 Gegner, einer ist besiegt")
	check(_game.projectile_pool.created_count() <= 24, "Projektile kommen aus dem Pool")


func test_enemy_reaching_goal_costs_life_and_updates_hud() -> void:
	_begin_battle()
	_game.start_wave()
	_game.wave_manager.advance(0.0)
	var enemies := _game.get_active_enemies()
	check_eq(enemies.size(), 1)
	if enemies.is_empty():
		return
	enemies[0].advance(1000.0)
	check_eq(_game.economy.lives, 19)
	check_eq(_game.hud.get_lives_value(), "19")
	check_eq(_game.get_active_enemy_count(), 0)
	check_eq(_game.hud.get_enemies_value(), "0")
	check(_game.wave_manager.is_wave_active(), "Welle läuft weiter, solange Gegner ausstehen")


# --- Tempo, Autostart, Hilfe --------------------------------------------------

func test_speed_buttons_and_hotkeys_change_time_scale() -> void:
	_begin_battle()
	_game.hud.get_speed_button(2).pressed.emit()
	check_eq(_game.get_speed(), 2)
	check_eq(Engine.time_scale, 2.0)
	check_eq(_game.hud.get_speed(), 2)
	_game.hud.get_speed_button(4).pressed.emit()
	check_eq(Engine.time_scale, 4.0)
	_press_key(KEY_MINUS)
	check_eq(_game.get_speed(), 3)
	check_eq(Engine.time_scale, 3.0)
	_press_key(KEY_EQUAL)
	check_eq(_game.get_speed(), 4)
	check_eq(Engine.time_scale, 4.0)

	_game.open_settings()
	check_eq(Engine.time_scale, 0.0, "geöffnete Einstellungen pausieren die Schlacht")
	_game.settings_panel.press_apply()
	check_eq(Engine.time_scale, 4.0, "nach dem Schließen gilt das gewählte Tempo weiter")
	check_eq(_game.get_speed(), 4)


func test_autostart_toggle_countdown_and_auto_start() -> void:
	_begin_battle()
	var auto_button := _game.hud.get_autostart_button()
	auto_button.pressed.emit()
	check(_game.is_autostart())
	check(_game.hud.is_autostart_on())
	check(has_text(auto_button, "Ein"))
	check_eq(_game.hud.get_toast_text(), "Autostart ein: nächste Welle beginnt nach 2.5 s.")
	check_eq(_game.hud.get_phase_badge_text(), "Autostart · Welle 1 („Aufklärung“) beginnt in 2.5 s")
	check_eq(_game.hud.get_wave_info_text(), "Autostart: Welle 1 („Aufklärung“) beginnt in 2.5 s")
	check_eq(_game.hud.get_autostart_button().get_theme_stylebox("normal").border_color, UIStyle.AUTO_ON_BORDER)

	_game._process(1.0)
	check_almost_eq(_game.get_autostart_timer(), 1.5, 0.001)
	check_eq(_game.hud.get_phase_badge_text(), "Autostart · Welle 1 („Aufklärung“) beginnt in 1.5 s")
	check_eq(_game.hud.get_wave_info_text(), "Autostart: Welle 1 („Aufklärung“) beginnt in 1.5 s")

	# Pause durch Einstellungen stoppt den Countdown.
	_game.open_settings()
	check_eq(Engine.time_scale, 0.0)
	_game._process(1.0)
	check_almost_eq(_game.get_autostart_timer(), 1.5, 0.001, "Countdown ruht bei geöffneten Einstellungen")
	_game.settings_panel.press_cancel()
	check_eq(Engine.time_scale, 1.0)

	_game._process(2.0)
	check(_game.wave_manager.is_wave_active(), "Autostart startet Welle 1 nach Ablauf")
	check_eq(_game.wave_manager.current_wave, 1)
	check(_game.hud.get_wave_button().disabled)
	check_eq(_game.hud.get_wave_button().text, "Welle 1 läuft")
	check(not _game.hud.is_phase_badge_visible())

	# Welle abschließen: Autostart setzt den Timer für Welle 2 neu (Vorbereitungszeit, Standard 10 s).
	_game.wave_manager.advance(1000.0)
	for enemy in _game.get_active_enemies():
		enemy.take_damage(1000.0)
	check_eq(_game.hud.get_wave_button().text, "Welle 2 starten")
	check_almost_eq(_game.get_autostart_timer(), 10.0, 0.001)
	check_eq(_game.hud.get_phase_badge_text(), "Autostart · Welle 2 („Vorstoß“) beginnt in 10.0 s")
	check_eq(_game.hud.get_wave_info_text(), "Autostart: Welle 2 („Vorstoß“) beginnt in 10.0 s")

	auto_button.pressed.emit()
	check(not _game.is_autostart())
	check(not _game.hud.is_autostart_on())
	check(has_text(auto_button, "Aus"))
	check_eq(_game.hud.get_toast_text(), "Autostart aus.")
	check_eq(_game.hud.get_phase_badge_text(), "Bereit · Nächste Welle 2: Vorstoß")
	check_eq(_game.hud.get_wave_info_text(), "Nächste: Vorstoß · Startbonus 12 Credits")


func test_autostart_setting_applies_to_new_battles() -> void:
	_begin_battle()
	_game.open_settings()
	_game.settings_panel.get_tab_button("gameplay").pressed.emit()
	_game.settings_panel.get_switch("auto_start_new").toggle()
	_game.settings_panel.press_apply()
	check_eq(_game.settings.data["gameplay"]["auto_start_new"], true)
	_game.start_new_game()
	check(_game.is_autostart(), "neue Partie übernimmt Autostart aus den Einstellungen")
	check(_game.hud.is_autostart_on())
	check_almost_eq(_game.get_autostart_timer(), 2.5, 0.001)
	check_eq(_game.hud.get_phase_badge_text(), "Autostart · Welle 1 („Aufklärung“) beginnt in 2.5 s")


func test_help_popup_and_escape_order() -> void:
	_begin_battle()
	var help_button := _game.hud.get_icon_button("help")
	check(not _game.hud.is_help_visible())
	help_button.pressed.emit()
	check(_game.hud.is_help_visible())
	check(_game.hud.get_help_text().contains("Türme bauen:"))
	check(_game.hud.get_help_text().contains("Leertaste"))
	check(_game.hud.get_help_text().contains("Esc"))

	_game.hud.get_card("clone_trooper").pressed.emit()
	check_eq(_game.get_build_type(), "clone_trooper")
	_press_key(KEY_ESCAPE)
	check_eq(_game.get_build_type(), "", "Esc hebt zuerst die Bauauswahl auf")
	check(_game.hud.is_help_visible(), "Hilfe bleibt dabei offen")
	_press_key(KEY_ESCAPE)
	check(not _game.hud.is_help_visible(), "Esc schließt danach die Hilfe")
	_press_key(KEY_ESCAPE)
	check(_game.is_pause_menu_open(), "Esc öffnet bei leerer Auswahl das Pausenmenü")
	check(not _game.settings_panel.is_open(), "Esc öffnet nicht mehr direkt die Einstellungen")
	check_eq(Engine.time_scale, 0.0)
	_game.close_pause_menu()
	check(not _game.is_pause_menu_open())
	check_eq(Engine.time_scale, 1.0)
	help_button.pressed.emit()
	check(_game.hud.is_help_visible())
	help_button.pressed.emit()
	check(not _game.hud.is_help_visible())


# --- Einstellungen im Spiel ---------------------------------------------------

## Gleiche Zahlenformatierung wie Game._fmt_stat (HUD-Infotext).
func _fmt_stat(value: float) -> String:
	if absf(value - roundf(value)) < 0.05:
		return str(int(roundf(value)))
	return "%.1f" % value


func _pick(panel: SettingsPanel, key: String, value: Variant) -> void:
	var select := panel.get_select(key)
	var values: Array = select.get_meta("values")
	var index := values.find(value)
	select.select(index)
	select.item_selected.emit(index)


func test_settings_from_hud_pause_and_apply_graphics_live() -> void:
	_begin_battle()
	# Einstellungen im Spiel laufen über den Pause-Knopf im HUD und dann über das Pausenmenü.
	check(_game.hud.get_icon_button("settings") == null, "Einstellungsrad ist entfernt")
	_game.hud.get_icon_button("pause").pressed.emit()
	check(_game.is_pause_menu_open(), "Pause-Knopf öffnet das Pausenmenü")
	_game.pause_menu.get_button("settings").pressed.emit()
	var panel := _game.settings_panel
	check(panel.is_open())
	check(_game.is_paused_for_settings())
	check_eq(Engine.time_scale, 0.0)
	check(_game.hud.is_pause_badge_visible())
	check_eq(_game.hud.get_pause_badge_text(), "Pausiert")
	check_eq(panel.get_context_text(), "Laufende Schlacht · pausiert")
	check(panel.is_return_box_visible())
	check_eq(panel.get_active_tab(), "display")

	# Schneefall auf "Aus" stellen: Live-Vorschau wirkt sofort, Übernehmen speichert.
	_pick(panel, "snow", "off")
	check_eq(_game.snow.get_flake_count(), 0, "Live-Vorschau blendet den Schnee schon vor dem Übernehmen aus")
	check_eq(_game.settings.data["graphics"]["snow"], "normal", "Vorschau ändert die gespeicherten Werte nicht")
	panel.press_apply()
	check(not panel.is_open())
	check(not _game.is_paused_for_settings())
	check_eq(Engine.time_scale, 1.0)
	check(not _game.hud.is_pause_badge_visible())
	check_eq(_game.hud.get_toast_text(), "Einstellungen übernommen.")
	check_eq(_game.settings.data["graphics"]["snow"], "off")
	check_eq(_game.settings.data["graphics"]["quality"], "custom")
	check_eq(_game.snow.get_flake_count(), 0)
	check(not _game.snow.visible)
	check(FileAccess.file_exists(TEST_SETTINGS_PATH), "Übernehmen speichert in user://settings.cfg")
	var saved := ConfigFile.new()
	check_eq(saved.load(TEST_SETTINGS_PATH), OK)
	check_eq(saved.get_value("graphics", "values", {}).get("snow", ""), "off")

	# Grafikprofil Niedrig + 30 fps.
	_game.open_settings()
	panel = _game.settings_panel
	_pick(panel, "quality", "low")
	_pick(panel, "fps_limit", 30)
	panel.press_apply()
	check_eq(_game.settings.data["graphics"]["quality"], "low")
	check_eq(_game.settings.data["graphics"]["fps_limit"], 30)
	check_eq(Engine.max_fps, 30)
	check_eq(_game.get_viewport().msaa_3d, Viewport.MSAA_DISABLED)
	check_eq(_game.get_viewport().screen_space_aa, Viewport.SCREEN_SPACE_AA_DISABLED, "Niedrig schaltet auch FXAA aus")
	check_almost_eq(_game.get_viewport().scaling_3d_scale, 0.67, 0.001, "Niedrig rendert die 3D-Welt mit 67 %")
	check(_game.sun.shadow_enabled, "Niedrige Schatten bleiben aktiv")
	check_almost_eq(_game.sun.directional_shadow_max_distance, 56.0, 0.1)
	check_eq(_game.snow.get_flake_count(), 30, "Wenig (55) mal Faktor 0,55 bei niedriger Umgebungsqualität")
	check(_game.snow.visible)

	# Zurück auf Hoch + Unbegrenzt.
	_game.open_settings()
	panel = _game.settings_panel
	_pick(panel, "quality", "high")
	_pick(panel, "fps_limit", 0)
	panel.press_apply()
	check_eq(_game.get_viewport().msaa_3d, Viewport.MSAA_DISABLED, "Hoch nutzt FXAA statt MSAA")
	check_eq(_game.get_viewport().screen_space_aa, Viewport.SCREEN_SPACE_AA_FXAA)
	check_almost_eq(_game.get_viewport().scaling_3d_scale, 1.0, 0.001)
	check(_game.sun.shadow_enabled)
	check_eq(_game.snow.get_flake_count(), 130)
	check_eq(Engine.max_fps, 0)


func test_settings_cancel_restores_sound_preview_and_discards_draft() -> void:
	_begin_battle()
	var master := AudioServer.get_bus_index("Master")
	var music := AudioServer.get_bus_index("Music")
	_game.open_settings()
	var panel := _game.settings_panel
	panel.get_tab_button("sound").pressed.emit()
	check_eq(panel.get_active_tab(), "sound")
	check(panel.is_pane_visible("sound"))
	check_eq(panel.get_slider_value_text("master"), "80 %")
	panel.get_slider("master").value = 30.0
	panel.get_slider("music").value = 10.0
	panel.get_switch("mute").toggle()
	check_eq(panel.get_draft()["sound"]["master"], 30)
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(master)), 0.30, 0.02, "Vorschau wirkt sofort")
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(music)), 0.10, 0.02)
	check(AudioServer.is_bus_mute(master), "Stummschaltung wirkt sofort")
	panel.press_cancel()
	check(not panel.is_open())
	check_eq(_game.settings.data["sound"]["master"], 80, "Abbrechen verwirft den Entwurf")
	check_eq(_game.settings.data["sound"]["music"], 45)
	check_eq(_game.settings.data["sound"]["mute"], false)
	check(not _game.is_paused_for_settings())
	check_eq(Engine.time_scale, 1.0)
	check(not _game.hud.is_pause_badge_visible())
	check(not _game.hud.is_sound_muted())
	check(not AudioServer.is_bus_mute(master))
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(master)), 0.80, 0.02, "Abbrechen stellt alte Lautstärke wieder her")
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(music)), 0.45, 0.02)
	check(not FileAccess.file_exists(TEST_SETTINGS_PATH), "Abbrechen speichert nichts")

	# Esc im Einstellungsfenster bricht ebenfalls ab und stellt den Ton wieder her.
	_game.open_settings()
	panel = _game.settings_panel
	panel.get_slider("master").value = 15.0
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(master)), 0.15, 0.02)
	panel.press_key_for_capture(KEY_ESCAPE)
	check(not panel.is_open())
	check(not _game.is_paused_for_settings())
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(master)), 0.80, 0.02)


func test_sound_button_toggles_mute_and_persists() -> void:
	_begin_battle()
	var sound_button := _game.hud.get_icon_button("sound")
	sound_button.pressed.emit()
	check_eq(_game.settings.data["sound"]["mute"], true)
	check(_game.hud.is_sound_muted())
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")))
	check_eq(_game.hud.get_toast_text(), "Ton aus.")
	var saved := ConfigFile.new()
	check_eq(saved.load(TEST_SETTINGS_PATH), OK)
	check_eq(saved.get_value("sound", "values", {}).get("mute", false), true)
	sound_button.pressed.emit()
	check_eq(_game.settings.data["sound"]["mute"], false)
	check(not _game.hud.is_sound_muted())
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")))
	check_eq(_game.hud.get_toast_text(), "Ton ein.")


func test_new_key_binding_controls_build_selection() -> void:
	_begin_battle()
	_game.open_settings()
	var panel := _game.settings_panel
	panel.select_tab("keys")
	panel.start_key_capture("clone_trooper")
	panel.press_key_for_capture(KEY_K)
	check_eq(panel.get_draft()["keys"]["clone_trooper"], KEY_K)
	panel.press_apply()
	check(_game.hud.get_card("clone_trooper").tooltip_text.ends_with("Taste K"), "HUD zeigt die neue Taste")
	check(has_text(_game.hud.get_card("clone_trooper"), "K"))
	_press_key(KEY_1)
	check_eq(_game.get_build_type(), "", "alte Taste 1 ist nicht mehr belegt")
	_press_key(KEY_K)
	check_eq(_game.get_build_type(), "clone_trooper", "neue Taste K wählt den Klon-Soldaten")
	check_eq((InputMap.action_get_events("eb_clone_trooper")[0] as InputEventKey).keycode, KEY_K)


func test_focus_loss_pauses_and_resumes_when_enabled() -> void:
	_begin_battle()
	_game.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(_game.is_auto_paused())
	check_eq(Engine.time_scale, 0.0)
	check(_game.hud.is_pause_badge_visible())
	check_eq(_game.hud.get_pause_badge_text(), "Pausiert")
	_game.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(not _game.is_auto_paused())
	check_eq(Engine.time_scale, 1.0)
	check(not _game.hud.is_pause_badge_visible())

	# Speed bleibt erhalten, wenn die Pause endet.
	_game.hud.get_speed_button(2).pressed.emit()
	check_eq(Engine.time_scale, 2.0)
	_game.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check_eq(Engine.time_scale, 0.0)
	_game.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	check_eq(Engine.time_scale, 2.0)

	# Einstellung "Pause bei Fokusverlust" aus.
	_game.open_settings()
	_game.settings_panel.get_tab_button("gameplay").pressed.emit()
	_game.settings_panel.get_switch("pause_on_blur").toggle()
	_game.settings_panel.press_apply()
	check_eq(_game.settings.data["gameplay"]["pause_on_blur"], false)
	_game.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not _game.is_auto_paused(), "ohne Pause bei Fokusverlust läuft das Spiel weiter")
	check_eq(Engine.time_scale, 2.0)


func test_health_bar_setting_applies_to_existing_and_new_enemies() -> void:
	_begin_battle()
	check(not (_game.settings.data["gameplay"]["show_all_hp"] == true))
	_game.start_wave()
	_game.wave_manager.advance(0.0)
	var enemies := _game.get_active_enemies()
	check_eq(enemies.size(), 1)
	if enemies.is_empty():
		return
	var first := enemies[0]
	var first_bar := first.get_node("HealthBar") as Node3D
	check_not_null(first_bar)
	check(not first_bar.visible, "unverletzter Gegner zeigt ohne Option keinen Lebensbalken")
	first.take_damage(5.0)
	check(first_bar.visible, "verletzter Gegner zeigt seinen Lebensbalken")

	_game.open_settings()
	_game.settings_panel.get_tab_button("gameplay").pressed.emit()
	_game.settings_panel.get_switch("show_all_hp").toggle()
	_game.settings_panel.press_apply()
	check_eq(_game.settings.data["gameplay"]["show_all_hp"], true)
	check(first.always_show_health_bar)
	_game.wave_manager.advance(1.0)
	enemies = _game.get_active_enemies()
	check_eq(enemies.size(), 2)
	var second := enemies[1]
	var second_bar := second.get_node("HealthBar") as Node3D
	check(second.always_show_health_bar)
	check(second_bar.visible, "mit Option zeigen auch unverletzte Gegner ihren Balken")

	_game.open_settings()
	_game.settings_panel.get_tab_button("gameplay").pressed.emit()
	_game.settings_panel.get_switch("show_all_hp").toggle()
	_game.settings_panel.press_apply()
	check_eq(_game.settings.data["gameplay"]["show_all_hp"], false)
	check(not second.always_show_health_bar)
	check(not second_bar.visible, "unverletzter Gegner verliert den Balken wieder")
	check(first_bar.visible, "verletzter Gegner behält seinen Balken")


# --- Kampfende, Neustart, Hauptmenü ------------------------------------------

func test_defeat_overlay_new_battle_and_return_to_menu() -> void:
	_begin_battle()
	_game.economy.lose_lives(19)
	check_eq(_game.economy.lives, 1)
	_game.start_wave()
	_game.wave_manager.advance(0.0)
	var enemies := _game.get_active_enemies()
	check_eq(enemies.size(), 1)
	enemies[0].advance(1000.0)
	check_eq(_game.economy.lives, 0)
	check(_game.is_game_over())
	check(not _game.is_victory())
	check(not _game.wave_manager.is_wave_active())
	check(_game.hud.is_end_overlay_visible())
	check_eq(_game.hud.get_end_title(), "Echo Base gefallen")
	check_eq(_game.hud.get_end_text(), "Die imperiale Armee hat den Eingang gestürmt. Du hast Welle 1 von 10 erreicht.")
	check(_game.hud.get_wave_button().disabled)
	check_eq(_game.hud.get_wave_button().text, "Spiel beendet")
	check_eq(_game.hud.get_wave_info_text(), "Keine aktive Welle")
	check_eq(_game.hud.get_enemies_value(), "0")
	check_eq(_game.get_active_enemy_count(), 0)
	check_eq(Engine.time_scale, 1.0, "Nach Spielende läuft die Zeit wieder normal")
	check(not _game.start_wave(), "nach Spielende startet keine neue Welle")

	# "Neue Schlacht" setzt alles zurück.
	_game.hud.get_end_primary_button().pressed.emit()
	check(_game.is_playing())
	check(not _game.is_game_over())
	check(not _game.hud.is_end_overlay_visible())
	check(_game.hud.visible)
	check_eq(_game.economy.resources, 200)
	check_eq(_game.economy.lives, 20)
	check_eq(_game.hud.get_credits_value(), "200")
	check_eq(_game.hud.get_lives_value(), "20")
	check_eq(_game.hud.get_towers_value(), "0")
	check_eq(_game.towers_root.get_child_count(), 0)
	check_eq(_game.wave_manager.current_wave, 0)
	check_eq(_game.hud.get_wave_value(), "0 / 10")
	check_eq(_game.hud.get_wave_button().text, "Welle 1 starten")
	check(not _game.hud.get_wave_button().disabled)
	check_eq(_game.hud.get_phase_badge_text(), "Bereit · Nächste Welle 1: Aufklärung")
	check(_game.can_place_at(FREE_POINTS[0]), "Fläche ist nach Neustart wieder frei bebaubar")
	check_eq(Engine.time_scale, 1.0)

	# Zweite Niederlage: über das Overlay zurück ins Hauptmenü.
	_game.economy.lose_lives(20)
	check(_game.is_game_over())
	check(_game.hud.is_end_overlay_visible())
	_game.hud.get_end_menu_button().pressed.emit()
	check(_game.is_in_menu())
	check(_game.main_menu.is_open())
	check(not _game.hud.visible)
	check_eq(_game.economy.resources, 200)
	check_eq(_game.economy.lives, 20)
	check_eq(_game.wave_manager.current_wave, 0)
	check_eq(Engine.time_scale, 1.0)


func test_return_to_menu_from_settings_requires_confirmation() -> void:
	_begin_battle()
	_game.open_settings()
	var panel := _game.settings_panel
	check(_game.is_paused_for_settings())
	panel.get_tab_button("gameplay").pressed.emit()
	check_eq(panel.get_active_tab(), "gameplay")
	check(panel.is_return_box_visible())
	panel.press_return_to_menu()
	var confirm := panel.get_confirm()
	check(confirm.is_open())
	check(panel.is_open(), "Einstellungen bleiben hinter der Rückfrage offen")
	_game._process(0.0)
	check_eq(_game.hud.get_pause_badge_text(), "Bestätigung offen")
	confirm.press_cancel()
	check(not confirm.is_open())
	check(panel.is_open())
	check(_game.is_paused_for_settings())
	_game._process(0.0)
	check_eq(_game.hud.get_pause_badge_text(), "Pausiert")

	panel.press_return_to_menu()
	check(confirm.is_open())
	confirm.press_ok()
	check(not panel.is_open())
	check(_game.is_in_menu())
	check(_game.main_menu.is_open())
	check(not _game.hud.visible)
	check(not _game.is_paused_for_settings())
	check_eq(Engine.time_scale, 1.0)
	check_eq(_game.economy.resources, 200)
	check_eq(_game.economy.lives, 20)
	check_eq(_game.wave_manager.current_wave, 0)
	check(not _game.hud.is_pause_badge_visible())


func test_reset_view_button_and_hotkey_restore_camera() -> void:
	_begin_battle()
	_game.camera.complete_transition()
	check(_game.camera.global_position.y > 9.0, "Standardblick steht erhöht über der Karte")
	check((- _game.camera.global_transform.basis.z).y < -0.2, "Standardblick blickt schräg auf die Karte")
	var home := _game.camera.global_position
	var home_basis := _game.camera.global_transform.basis
	_game.camera.global_position += Vector3(3.0, 1.0, -2.0)
	_game.hud.get_icon_button("reset_view").pressed.emit()
	check_almost_eq(_game.camera.global_position.distance_to(home), 0.0, 0.001)
	check(_game.camera.global_transform.basis.is_equal_approx(home_basis))
	check_eq(_game.hud.get_toast_text(), "Ansicht zurückgesetzt.")
	_game.camera.global_position += Vector3(2.0, 0.0, 0.0)
	_press_key(KEY_0)
	check_almost_eq(_game.camera.global_position.distance_to(home), 0.0, 0.001)


func test_wave_hotkey_starts_wave_and_settings_hotkey_opens_panel() -> void:
	_begin_battle()
	_press_key(KEY_SPACE)
	check(_game.wave_manager.is_wave_active(), "Leertaste startet die nächste Welle")
	_press_key(KEY_P)
	check(_game.settings_panel.is_open(), "P öffnet die Einstellungen")
	check_eq(Engine.time_scale, 0.0)
	_game.settings_panel.press_cancel()
	check(not _game.settings_panel.is_open())
	check_eq(Engine.time_scale, 1.0)


func test_mute_hotkey_and_autostart_hotkey() -> void:
	_begin_battle()
	_press_key(KEY_M)
	check_eq(_game.settings.data["sound"]["mute"], true)
	check_eq(_game.hud.get_toast_text(), "Ton aus.")
	_press_key(KEY_M)
	check_eq(_game.settings.data["sound"]["mute"], false)
	check_eq(_game.hud.get_toast_text(), "Ton ein.")
	_press_key(KEY_A)
	check(_game.is_autostart())
	_press_key(KEY_A)
	check(not _game.is_autostart())
