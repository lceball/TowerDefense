extends TestCase
## Abschluss-QA (Teilschritt 4.4): durchgängiger Funktionspfad der Hauptszene.
## Deckt Menüs/Einstellungen/Hilfe, Turmauswahl/Upgrade/Verkauf für alle drei Typen,
## alle Gegnertypen mit Todeseffekten, Kamera- und Mausbedienung, Fehleingaben,
## Sieg nach Welle 10 mit Neustart, Pooling über Neustarts sowie die Schneefall-Ebene ab.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_phase4_4_qa_settings.cfg"

var _game: Game = null


func before_each() -> void:
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)


func after_each() -> void:
	if _game != null:
		root.remove_child(_game)
		_game.free()
		_game = null
	Engine.time_scale = 1.0
	Engine.max_fps = 0
	GameSettings.release_actions()
	OS.set_environment("EB_SETTINGS_PATH", "")
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))


func _begin_battle() -> void:
	_game.start_new_game()
	_game.main_menu.close_instant()
	_game.camera.snap_to_gameplay()


func _press_key(keycode: int) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode as Key
	event.pressed = true
	_game._unhandled_input(event)


func _kill_all_and_finish() -> void:
	for enemy in _game.get_active_enemies():
		enemy.take_damage(1000000.0)
	for node in _pool_enemy_nodes():
		if node.is_dying():
			node.advance(3.0)


func _pool_enemy_nodes() -> Array[Enemy]:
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


# --- Menü, Einstellungen, Hilfe ---------------------------------------------------

func test_menu_settings_all_tabs_apply_and_cancel_then_start_battle() -> void:
	check(_game.is_in_menu())
	check(_game.main_menu.is_open())
	_game.main_menu.get_button("settings").pressed.emit()
	var panel := _game.settings_panel
	check(panel.is_open())
	check(not panel.is_return_box_visible(), "Im Hauptmenü gibt es keinen Rückkehr-Knopf in die laufende Schlacht")
	for tab in ["display", "quality", "advanced", "sound", "keys", "camera", "gameplay", "a11y"]:
		panel.get_tab_button(tab).pressed.emit()
		check_eq(panel.get_active_tab(), tab)
		check(panel.is_pane_visible(tab), "Reiter %s zeigt seinen Inhalt" % tab)
	# Abbrechen verwirft und schließt.
	panel.press_cancel()
	check(not panel.is_open())
	check(_game.main_menu.is_open(), "Nach Abbrechen bleibt das Hauptmenü offen")
	check_eq(Engine.time_scale, 1.0)

	# Grafikprofil Mittel ändern und übernehmen: gespeichert, Menü bleibt.
	panel = _game.settings_panel
	_game.open_settings()
	panel.get_tab_button("quality").pressed.emit()
	var quality := panel.get_select("quality")
	quality.select(2)
	quality.item_selected.emit(2)
	panel.press_apply()
	check(not panel.is_open())
	check_eq(_game.settings.data["graphics"]["quality"], "medium")
	check_eq(_game.settings.data["graphics"]["aa"], "fxaa")
	check_eq(_game.settings.data["graphics"]["shadows"], "medium")
	check_eq(_game.settings.data["graphics"]["ssao"], "low")
	check_eq(_game.get_viewport().msaa_3d, Viewport.MSAA_DISABLED)
	check_eq(_game.get_viewport().screen_space_aa, Viewport.SCREEN_SPACE_AA_FXAA)
	check_almost_eq(_game.get_viewport().scaling_3d_scale, 0.85, 0.001, "Mittel rendert die 3D-Welt mit 85 %")
	check_eq(_game.sun.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "Mittel nutzt zwei Schattenstufen")
	var env_medium := (_game.get_node("WorldEnvironment") as HothEnvironment).environment
	check(env_medium.ssao_enabled, "Mittel aktiviert leichtes SSAO")
	check(FileAccess.file_exists(TEST_SETTINGS_PATH))
	check(_game.is_in_menu(), "Übernehmen aus dem Hauptmenü startet keine Schlacht")
	# Zurück auf Hoch, damit die restlichen Prüfungen die Standardqualität nutzen.
	_game.open_settings()
	quality = _game.settings_panel.get_select("quality")
	quality.select(3)
	quality.item_selected.emit(3)
	_game.settings_panel.press_apply()
	check_eq(_game.settings.data["graphics"]["quality"], "high")
	check_almost_eq(_game.get_viewport().scaling_3d_scale, 1.0, 0.001)
	check_eq(_game.sun.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)
	check(not env_medium.ssao_enabled, "Hoch schaltet SSAO wieder aus")

	# Startknopf: über Hauptquartier, Strategietisch und Kartenauswahl beginnt die Schlacht mit vollem HUD.
	check(_game.is_in_menu() and _game.main_menu.is_open())
	_game.main_menu.get_button("start").pressed.emit()
	check(_game.is_in_menu() and _game.is_headquarters_open(), "Start öffnet das Hauptquartier")
	check(not _game.galaxy_selection.is_open(), "Planetenauswahl noch geschlossen")
	_game.headquarters.activate_station("strategy_table")
	check(_game.is_in_menu() and _game.galaxy_selection.is_open(), "Strategietisch öffnet die Hologramm-Planetenauswahl")
	_game.galaxy_selection.complete_transition_now()
	_game.galaxy_selection.get_hoth_button().pressed.emit()
	_game.galaxy_selection.complete_transition_now()
	check(_game.galaxy_selection.get_state_name() == "ZOOMED" and _game.is_in_menu())
	_game.galaxy_selection.select_mission("echo_base")
	_game.galaxy_selection.get_card().get_start_button().pressed.emit()
	check(_game.is_playing())
	check(_game.hud.visible)
	check_eq(_game.economy.resources, 200)
	check_eq(_game.economy.lives, 20)
	check_eq(_game.hud.get_wave_value(), "0 / 10")
	_game.camera.complete_transition()
	check(not _game.camera.is_transitioning())


func test_help_overlay_and_ingame_settings_pause_resume() -> void:
	_begin_battle()
	var help_button := _game.hud.get_icon_button("help")
	help_button.pressed.emit()
	check(_game.hud.is_help_visible())
	var help_text := _game.hud.get_help_text()
	for needle in ["Türme bauen:", "Leertaste", "Esc", "Mausrad", "Autostart"]:
		check(help_text.contains(needle), "Hilfetext erklärt %s" % needle)
	help_button.pressed.emit()
	check(not _game.hud.is_help_visible())

	# Einstellungen aus dem Spiel pausieren und kehren mit dem gewählten Tempo zurück.
	_game.hud.get_speed_button(3).pressed.emit()
	check_almost_eq(Engine.time_scale, 3.0, 0.0001)
	_game.open_settings()
	check(_game.settings_panel.is_open())
	check(_game.settings_panel.is_return_box_visible())
	check_almost_eq(Engine.time_scale, 0.0, 0.0001)
	check(_game.hud.is_pause_badge_visible())
	_game.settings_panel.press_cancel()
	check(not _game.settings_panel.is_open())
	check_almost_eq(Engine.time_scale, 3.0, 0.0001, "Abbrechen stellt das Tempo wieder her")
	check(not _game.hud.is_pause_badge_visible())
	_game.hud.get_speed_button(1).pressed.emit()


# --- Türme: Auswahl, Upgrade, Verkauf -------------------------------------------

func test_all_four_tower_types_build_develop_via_skill_tree_and_sell() -> void:
	_begin_battle()
	var points: Array[Vector2] = [Vector2(-15.0, 2.0), Vector2(-12.0, 2.0), Vector2(-9.0, 2.0), Vector2(-3.0, 2.0)]
	_game.economy.earn(5000)
	var types := ["clone_trooper", "clone_heavy", "ahsoka", "anakin"]
	var total_spent := 0
	var total_refunded := 0
	for i in types.size():
		var type: String = types[i]
		_game.hud.get_card(type).pressed.emit()
		check_eq(_game.get_build_type(), type)
		check(_game.place_tower_at(points[i], type), "Turm %s lässt sich bauen" % type)
		var tower := _game.towers_root.get_child(_game.towers_root.get_child_count() - 1) as Tower
		check_not_null(tower)
		check_eq(tower.get_type(), type)
		check_eq(tower.get_level(), 1)
		check_eq(tower.visual_tier(), 1, "Basisausführung ohne Skills")
		check_not_null(tower.get_visual())
		check_not_null(tower.get_visual_head())
		check_eq(_game.hud.get_towers_value(), "1", "Turmzähler zeigt den gebauten Turm")
		total_spent += int(GameData.tower(type)["cost"])
		_game.set_selected_tower(tower)
		check_eq(_game.get_selected_tower(), tower)
		check(tower.is_selected())
		check(tower.is_range_visible(), "Ausgewählter Turm zeigt seinen Reichweitenring")
		# Einheitenentwicklung läuft ausschließlich über den individuellen Skill Tree.
		check(not tower.has_method("upgrade"), "kein Credit-Upgrade mehr am Turm")
		check(not _game.has_method("_on_upgrade_pressed"), "kein Upgrade-Callback mehr im Spiel")
		check(not _game.hud.has_method("get_upgrade_button"), "kein Upgrade-Knopf mehr im HUD")
		var credits_before_skills := _game.economy.resources
		var objectives_before_xp := _game.get_objectives().credits_rewarded_total()
		tower.add_xp(100000.0)
		var objective_gain := _game.get_objectives().credits_rewarded_total() - objectives_before_xp
		check_eq(tower.get_level(), 10, "Level 10 nach genug XP")
		check_eq(tower.get_progress().available_points(), 9, "maximal 9 Skillpunkte")
		var unlocked := 0
		for id in SkillTrees.node_ids(type):
			if tower.get_progress().available_points() <= 0:
				break
			if tower.unlock_skill(id):
				unlocked += 1
		check(unlocked >= 4, "%s: mehrere Knoten über den Skill Tree freigeschaltet (%d)" % [type, unlocked])
		check_eq(tower.get_progress().available_points(), 0, "Punkte verbraucht")
		check_eq(_game.economy.resources, credits_before_skills + objective_gain, "Skill Tree kostet keine Credits (nur ggf. einmalige Zielprämie)")
		check(tower.visual_tier() >= 2, "%s: Skill-Stufe ändert die Modell-Ausführung" % type)
		check(tower.has_skill_ring(), "Skill-Ring sichtbar")
		check(float(tower.stats["damage"]) > 0.0)
		check_almost_eq(float(tower.stats["range"]), tower.attack_range, 0.001, "Reichweite = Skill-Wert")
		# Verkauf: 60 % der Baukosten, Fläche wird wieder frei, Fortschritt bleibt nicht zurück.
		var credits_before := _game.economy.resources
		var refund := tower.get_sell_value()
		check_eq(refund, GameData.sell_refund(tower.spent), "Verkaufserlös sind 60 % der Ausgaben")
		check_eq(refund, GameData.sell_refund(int(GameData.tower(type)["cost"])), "Skills verändern den Verkaufserlös nicht")
		check(_game.hud.get_sell_button().text.contains("+%d" % refund))
		_game._on_sell_pressed()
		check_eq(_game.economy.resources, credits_before + refund, "Verkauf erstattet den berechneten Betrag")
		total_refunded += refund
		check(_game.can_place_at(points[i]), "Fläche ist nach dem Verkauf wieder frei")
		check_null(_game.get_selected_tower())
		check_eq(_game.hud.get_towers_value(), "0", "Turmzähler steht nach dem Verkauf wieder auf 0")
		check_eq(_game.towers_root.get_child_count(), 0, "verkaufte Einheit ist entfernt")
		check_eq(tower.get_progress().available_points(), 0, "Fortschritt bleibt an der verkauften Instanz und wird verworfen")
	# Gesamtbilanz: Startguthaben + 5000 - alle Baukosten + alle Erstattungen.
	check_eq(_game.economy.resources, 200 + 5000 - total_spent + total_refunded + _game.get_objectives().credits_rewarded_total(), "Alle vier Türme gekauft, über den Skill Tree entwickelt und mit 60 % erstattet (inkl. einmaliger Zielprämie)")
	check_eq(_game.towers_root.get_child_count(), 0)


func test_tower_rejects_build_without_credits_or_on_occupied_spot() -> void:
	_begin_battle()
	var point := Vector2(-4.0, 0.0)
	_game.hud.get_card("ahsoka").pressed.emit()
	check_eq(_game.get_build_type(), "ahsoka")
	check(_game.economy.resources >= int(GameData.tower("ahsoka")["cost"]), "Startguthaben reicht für einen Jedi-Turm")
	var centerline := _game.map.route_centerline_2d("main")
	var road_point: Vector2 = centerline[centerline.size() / 2]
	var built := _game.place_tower_at(road_point, "ahsoka")
	check(not built, "Auf der Straße wird nicht gebaut")
	check_eq(_game.economy.resources, 200, "Fehlversuch auf der Straße kostet keine Credits")
	check(_game.place_tower_at(point, "ahsoka"))
	check_eq(_game.economy.resources, 80)
	_game.hud.get_card("clone_trooper").pressed.emit()
	check(not _game.place_tower_at(point, "clone_trooper"), "Belegte Fläche lehnt den Bau ab")
	check_eq(_game.hud.get_toast_text(), "Dort ist kein Platz zum Bauen.")
	check_eq(_game.economy.resources, 80, "Fehlversuch kostet keine Credits")


# --- Gegnertypen, Todeseffekte, Boss ---------------------------------------------

func test_all_enemy_types_with_models_health_bars_and_death_effects() -> void:
	_begin_battle()
	var fx := _game.get_combat_fx()
	var kinds_expected := {"stormtrooper": "trooper", "atSt": "atst", "atAt": "boss"}
	for type in ["stormtrooper", "atSt", "atAt"]:
		var enemy := _game.spawn_enemy(type, 1, 1.0, 1.0, -1)
		check_not_null(enemy)
		check_eq(enemy.get_type(), type)
		check(enemy.is_alive())
		var visual := enemy.get_visual()
		check_not_null(visual)
		check(visual.has_model(), "%s hat ein Modell" % type)
		check(visual.get_triangle_count() > 100, "%s besitzt sichtbare Modellgeometrie" % type)
		var bar := enemy.get_node("HealthBar") as Node3D
		check_not_null(bar)
		check(not bar.visible, "Unverletzter Gegner zeigt ohne Option keinen Balken")
		enemy.take_damage(1.0)
		check(bar.visible, "Verletzter Gegner zeigt seinen Lebensbalken")
		check(enemy.is_alive())
		if type == "atAt":
			check(_game.hud.is_boss_bar_visible(), "AT-AT zeigt die Boss-Leiste")
			check(enemy.is_boss())
		enemy.take_damage(100000.0)
		check(not enemy.is_alive())
		check(enemy.is_dying(), "%s spielt seine Todesanimation" % type)
		check_eq(fx.get_last_explosion().get_kind(), str(kinds_expected[type]))
		var reward_shown := false
		for slot in 12:
			var text_label := fx.get_text_at(slot)
			if text_label != null and text_label.visible and text_label.text == "+%d" % enemy.reward:
				reward_shown = true
		check(reward_shown, "Belohnungstext +%d erscheint" % enemy.reward)
		check_eq(_game.get_active_enemy_count(), 0, "Sterbende Gegner zählen nicht mehr als aktiv")
		# Todesanimation zu Ende fahren → Pool-Freigabe.
		var guard := 0
		while enemy.is_dying() and guard < 10:
			enemy.advance(1.0)
			guard += 1
		check(not enemy.is_dying(), "%s kehrt nach der Todesanimation in den Pool zurück" % type)
		check_eq(_game.get_enemy_pool_active_count(), 0)
		if type == "atAt":
			check(not _game.hud.is_boss_bar_visible(), "Boss-Leiste verschwindet mit dem Boss")
			check(fx.scheduled_count() >= 0)
	# Die Todesanimationen sind unterschiedlich lang (Originalwerte).
	var durations := {}
	for type in ["stormtrooper", "atSt", "atAt"]:
		var enemy := _game.spawn_enemy(type, 1, 1.0, 1.0, -1)
		enemy.take_damage(100000.0)
		durations[type] = enemy.get_death_duration()
		var guard := 0
		while enemy.is_dying() and guard < 10:
			enemy.advance(1.0)
			guard += 1
	check(float(durations["atAt"]) > float(durations["atSt"]) and float(durations["atSt"]) > float(durations["stormtrooper"]), "AT-AT fällt langsamer als AT-ST und Truppler")


# --- Kamera und Mausbedienung ------------------------------------------------------

func test_camera_drag_zoom_pan_keys_and_reset() -> void:
	_begin_battle()
	var cam := _game.camera
	check(cam.current)
	var yaw0 := cam.get_yaw()
	var pitch0 := cam.get_pitch()
	var dist0 := cam.get_distance()
	var focus0 := cam.get_focus()
	# Links ziehen dreht und kippt; das Loslassen beendet den Zug.
	_game._handle_mouse_press(_mouse_button(MOUSE_BUTTON_LEFT, true, Vector2(500, 360)))
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(620, 400)
	motion.relative = Vector2(120, 40)
	_game._input(motion)
	_game._handle_mouse_release(_mouse_button(MOUSE_BUTTON_LEFT, false, Vector2(620, 400)))
	for i in 30:
		cam._process(0.016)
	check(absf(cam.get_target_yaw() - yaw0) > 0.1, "Ziehen mit links dreht die Kamera")
	check(absf(cam.get_target_pitch() - pitch0) > 0.05, "Ziehen mit links kippt die Kamera")
	# Rechts ziehen verschiebt den Fokus.
	_game._handle_mouse_press(_mouse_button(MOUSE_BUTTON_RIGHT, true, Vector2(500, 360)))
	var pan := InputEventMouseMotion.new()
	pan.position = Vector2(560, 420)
	pan.relative = Vector2(60, 60)
	_game._input(pan)
	_game._handle_mouse_release(_mouse_button(MOUSE_BUTTON_RIGHT, false, Vector2(560, 420)))
	for i in 30:
		cam._process(0.016)
	check(cam.get_target_focus().distance_to(focus0) > 0.05, "Rechtsziehen verschiebt den Fokus")
	# Mausrad zoomt.
	var dist_before := cam.get_target_distance()
	_game._handle_mouse_press(_mouse_button(MOUSE_BUTTON_WHEEL_UP, true, Vector2(640, 360)))
	check(cam.get_target_distance() < dist_before - 0.5, "Mausrad vergrößert die Ansicht")
	# Tastatur: drehen, kippen, Tempo, Ansicht zurücksetzen.
	var yaw_before := cam.get_target_yaw()
	cam.rotate_view(0.3)
	cam.tilt_view(0.05)
	check(cam.get_target_yaw() != yaw_before)
	cam._process(0.016)
	_game.hud.get_icon_button("reset_view").pressed.emit()
	check_almost_eq(cam.get_target_yaw(), CameraRig.HOME_YAW, 0.0001)
	check_almost_eq(cam.get_target_pitch(), CameraRig.HOME_PITCH, 0.0001)
	check_almost_eq(cam.get_target_distance(), CameraRig.HOME_DISTANCE, 0.0001)
	check_almost_eq(cam.get_target_focus().distance_to(CameraRig.HOME_FOCUS), 0.0, 0.001)
	# Doppelklick ins Leere setzt ebenfalls zurück.
	cam.rotate_view(0.4)
	cam._process(0.016)
	var empty := Vector2(8, 8)
	_game._handle_mouse_press(_mouse_button(MOUSE_BUTTON_LEFT, true, empty))
	_game._handle_mouse_release(_mouse_button(MOUSE_BUTTON_LEFT, false, empty))
	_game._handle_mouse_press(_mouse_button(MOUSE_BUTTON_LEFT, true, empty + Vector2(1, 1)))
	_game._handle_mouse_release(_mouse_button(MOUSE_BUTTON_LEFT, false, empty + Vector2(1, 1)))
	check_almost_eq(cam.get_target_yaw(), CameraRig.HOME_YAW, 0.0001, "Doppelklick setzt die Ansicht zurück")
	check_eq(_game.hud.get_toast_text(), "Ansicht zurückgesetzt.")
	# Zoom bleibt in den Grenzen.
	for i in 40:
		cam.zoom_at(Vector2(640, 360), 1.0)
	check(cam.get_target_distance() >= CameraRig.DIST_MIN - 0.001, "Zoom ist nach innen begrenzt")
	for i in 80:
		cam.zoom_at(Vector2(640, 360), -1.0)
	check(cam.get_target_distance() <= CameraRig.DIST_MAX + 0.001, "Zoom ist nach außen begrenzt")


func _mouse_button(index: int, pressed: bool, position: Vector2) -> InputEventMouseButton:
	var button := InputEventMouseButton.new()
	button.button_index = index as MouseButton
	button.pressed = pressed
	button.position = position
	button.global_position = position
	return button


# --- Fehleingaben ------------------------------------------------------------------

func test_invalid_inputs_are_ignored_and_never_break_state() -> void:
	_begin_battle()
	# Aktionen ohne Auswahl.
	_game._on_sell_pressed()
	check_eq(_game.economy.resources, 200)
	_game._handle_action("gibt_es_nicht")
	_game._handle_action("")
	_game._handle_action("upgrade")  # alte Credit-Upgrade-Aktion ist wirkungslos
	check_eq(_game.economy.resources, 200, "alte Upgrade-Aktion ändert nichts")
	check_eq(_game.towers_root.get_child_count(), 0, "alte Upgrade-Aktion baut nichts")
	_game._handle_action("wave")  # Welle 1 startet über die Aktion
	check(_game.wave_manager.is_wave_active())
	_game._on_speed_selected(99)
	check_eq(_game.get_speed(), 4, "Ungültiges Tempo wird auf 4× begrenzt")
	_game._on_speed_selected(-7)
	check_eq(_game.get_speed(), 1, "Ungültiges Tempo wird auf 1× begrenzt")
	_game.hud.get_speed_button(1).pressed.emit()
	# Klicks ins Leere, an den Rand und mit unbekanntem Turmtyp.
	_game._handle_world_click(Vector2(-50, -50))
	_game._handle_world_click(Vector2(4000, 3000))
	_game._handle_world_click(Vector2(640, 5))
	_game._handle_mouse_press(_mouse_button(MOUSE_BUTTON_LEFT, true, Vector2(10, 10)))
	_game._handle_mouse_release(_mouse_button(MOUSE_BUTTON_LEFT, false, Vector2(10, 10)))
	_game._handle_mouse_release(_mouse_button(MOUSE_BUTTON_RIGHT, false, Vector2(10, 10)))
	_game._handle_mouse_press(_mouse_button(MOUSE_BUTTON_MIDDLE, true, Vector2(10, 10)))
	_game._handle_mouse_release(_mouse_button(MOUSE_BUTTON_MIDDLE, false, Vector2(10, 10)))
	check(_game.is_playing() and not _game.is_game_over())
	check(not _game.place_tower_at(Vector2(-15.0, 2.0), "gibt_es_nicht"), "Unbekannter Turmtyp wird abgelehnt")
	check(not _game.place_tower_at(Vector2(-15.0, 2.0), ""), "Leerer Turmtyp wird abgelehnt")
	check_eq(_game.economy.resources, 210, "Fehleingaben verändern das Guthaben nicht (nur Startbonus +10)")
	# Tastenbelegung: nicht belegbare Taste und Doppelbelegung werden abgelehnt.
	_game.open_settings()
	var panel := _game.settings_panel
	panel.select_tab("keys")
	panel.start_key_capture("clone_trooper")
	panel.press_key_for_capture(KEY_ESCAPE)
	check_eq(panel.get_draft()["keys"]["clone_trooper"], KEY_1, "Esc bricht die Tastenaufnahme ab")
	panel.start_key_capture("clone_trooper")
	panel.press_key_for_capture(KEY_SHIFT)
	check_eq(panel.get_draft()["keys"]["clone_trooper"], KEY_1, "Modifiktasten sind nicht belegbar")
	panel.start_key_capture("clone_trooper")
	panel.press_key_for_capture(KEY_SPACE)
	check_eq(panel.get_draft()["keys"]["clone_trooper"], KEY_1, "Bereits belegte Taste wird abgelehnt")
	check_eq(panel.get_capturing_action(), "clone_trooper", "Nach abgelehnter Taste bleibt die Aufnahme aktiv")
	panel.press_cancel()
	check(panel.is_open(), "Esc beendet zuerst nur die Tastenaufnahme")
	check_eq(panel.get_capturing_action(), "")
	panel.press_cancel()
	check(not panel.is_open(), "Zweites Abbrechen schließt die Einstellungen")
	check_almost_eq(Engine.time_scale, 1.0, 0.0001)


# --- Sieg, Neustart, Pooling -------------------------------------------------------

func test_wave_ten_boss_victory_restart_and_pool_stability() -> void:
	_begin_battle()
	# Direkt zur Boss-Welle springen (nur Testaufbau; die Wellen selbst prüft test_original_waves_game).
	_game.wave_manager.current_wave = 9
	check(_game.start_wave())
	check_eq(_game.wave_manager.current_wave, 10)
	check_eq(_game.economy.resources, 228, "Startbonus Welle 10: +28 Credits")
	_game.wave_manager.advance(1000.0)
	var active := _game.get_active_enemies()
	check_eq(active.size(), 34, "Welle 10 enthält alle 34 Gegner (Boss + 33 Begleiter)")
	var boss: Enemy = null
	for enemy in active:
		if enemy.is_boss():
			boss = enemy
	check_not_null(boss)
	check_eq(boss.max_health, 3600.0, "Boss bleibt unscaliert")
	check(_game.hud.is_boss_bar_visible())
	boss.take_damage(100.0)
	check(_game.hud.is_boss_bar_visible(), "Boss-Leiste zeigt Schaden")
	check(_game.hud.get_boss_ratio() < 1.0 and _game.hud.get_boss_ratio() > 0.9)
	check(_game.hud.get_boss_title_text().contains("AT-AT"))

	# Vollständige Bosswelle abschließen → Sieg (Belohnung und Todeseffekte laufen genau einmal).
	_kill_all_and_finish()
	for i in 120:
		await tree.process_frame
		if _game.get_enemy_pool_active_count() == 0:
			break
	check(_game.is_game_over(), "Nach dem letzten Gegner endet die Schlacht")
	check(_game.is_victory())
	check(_game.hud.is_end_overlay_visible())
	check_eq(_game.hud.get_end_title(), "Echo Base hält!")
	check(_game.hud.get_end_text().contains("10 von 10 Wellen"))
	check_eq(_game.hud.get_wave_value(), "10 / 10")
	check_eq(_game.hud.get_enemies_value(), "0")
	check_eq(_game.get_active_enemy_count(), 0)
	check_eq(_game.get_enemy_pool_active_count(), 0, "Alle Gegner sind zurück im Pool")
	check(not _game.hud.is_boss_bar_visible())
	check_almost_eq(Engine.time_scale, 1.0, 0.0001)
	check_eq(_game.hud.get_end_primary_button().text, "Neue Schlacht", "Siegbildschirm bietet eine neue Schlacht an")
	var created_enemies := _game.get_enemy_pool_created_count()
	var created_projectiles := _game.projectile_pool.created_count()
	check(created_enemies >= 34, "Gegnerpool ist für die Bosswelle gewachsen")

	# Neustart über den Siegbildschirm.
	_game.hud.get_end_primary_button().pressed.emit()
	check(_game.is_playing() and not _game.is_game_over())
	check(not _game.hud.is_end_overlay_visible())
	check_eq(_game.economy.resources, 200)
	check_eq(_game.economy.lives, 20)
	check_eq(_game.hud.get_wave_value(), "0 / 10")
	check_eq(_game.get_enemy_pool_active_count(), 0)
	check_eq(_game.projectile_pool.active_count(), 0)
	check_eq(_game.get_enemy_pool_created_count(), created_enemies, "Neustart nutzt den vorhandenen Gegnerpool weiter")
	check_eq(_game.projectile_pool.created_count(), created_projectiles, "Neustart nutzt den vorhandenen Projektilpool weiter")
	check(not _game.get_combat_fx().has_active_effects())
	check_eq(_game.towers_root.get_child_count(), 0, "Türme sind nach dem Neustart entfernt")
	# Welle 1 nach dem Neustart: gleiche Pools, keine neuen Knoten nötig.
	_game.economy.earn(500)
	_game.hud.get_card("clone_trooper").pressed.emit()
	check(_game.place_tower_at(Vector2(-15.0, 2.0), "clone_trooper"))
	check(_game.start_wave())
	_game.wave_manager.advance(1000.0)
	check_eq(_game.get_active_enemy_count(), 10)
	check_eq(_game.get_enemy_pool_created_count(), created_enemies, "Welle 1 nach Neustart ohne neue Gegnerknoten")
	var nodes_before := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	for i in 90:
		await tree.physics_frame
	var nodes_after := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	check(nodes_after - nodes_before < 60, "Knotenzahl wächst bei einer Welle nicht unkontrolliert (Delta %d)" % (nodes_after - nodes_before))
	check(_game.get_enemy_pool_active_count() <= 10)
	check(not _pool_enemy_nodes().is_empty())


# --- Schneefall-Ebene (MultiMesh-Optimierung) ---------------------------------------

func test_snow_overlay_uses_single_multimesh_and_follows_settings() -> void:
	_begin_battle()
	check(_game.snow.visible)
	check_eq(_game.snow.get_flake_count(), 130)
	var multimesh := _game.snow._multimesh as MultiMesh
	check_not_null(multimesh, "Schneefall nutzt ein MultiMesh")
	check_eq(multimesh.instance_count, 130)
	check_eq(multimesh.visible_instance_count, 130)
	check_eq(multimesh.transform_format, MultiMesh.TRANSFORM_2D)
	check(multimesh.use_colors)
	# Bewegung: deterministische Flockenpositionen ändern sich mit der Uhrzeit und bleiben im Band.
	var view := Vector2(1280, 720)
	var before_pos := _game.snow._flake_position(0, 10.0, view)
	var after_pos := _game.snow._flake_position(0, 10.12, view)
	check(before_pos.distance_to(after_pos) > 1.0, "Flocken treiben mit der echten Uhrzeit")
	for i in 130:
		var pos := _game.snow._flake_position(i, 10.0, view)
		check(pos.x >= -20.0 and pos.x <= view.x + 20.0 and pos.y >= 0.0 and pos.y <= view.y, "Flocke %d bleibt im Bildband" % i)
		if pos.x < -20.0 or pos.x > view.x + 20.0 or pos.y < 0.0 or pos.y > view.y:
			break
	# Das Control zeichnet auch mit 0-Größe nicht fehlerhaft und hat im Spiel Größe.
	check(_game.snow._flake_texture != null and _game.snow._flake_texture.get_width() == 32)
	# Einstellungen: Aus blendet die Ebene aus, Hoch vergrößert die Instanzzahl.
	_game.settings.data["graphics"]["quality"] = "custom"
	_game.settings.data["graphics"]["snow"] = "off"
	_game.snow.refresh()
	check_eq(_game.snow.get_flake_count(), 0)
	check(not _game.snow.visible)
	check_eq(multimesh.visible_instance_count, 0)
	_game.settings.data["graphics"]["snow"] = "high"
	_game.snow.refresh()
	check_eq(_game.snow.get_flake_count(), 220)
	check_eq(multimesh.instance_count, 220)
	check_eq(multimesh.visible_instance_count, 220)
	check(_game.snow.visible)
	_game.settings.data["graphics"]["env_detail"] = "low"
	_game.snow.refresh()
	check_eq(_game.snow.get_flake_count(), 121, "Umgebungsdetail Niedrig skaliert das Overlay")
	_game.settings.data["graphics"]["env_detail"] = "high"
	_game.snow.refresh()
	check_eq(_game.snow.get_flake_count(), 220)
