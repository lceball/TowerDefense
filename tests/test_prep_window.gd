extends TestCase
## Phase 2: Taktisches Vorbereitungsfenster zwischen den Wellen.
## Prüft Öffnen nach Wellenabschluss, Inhalte, Countdown, manuellen Start, Autostart,
## Pause/Tempo, keine Doppelstarts, Einstellung prep_time und Platzieren/Verkaufen/
## Skill Tree während der Vorbereitung.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_prep_window_settings.cfg"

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


## Startet die angegebene Welle sofort, spawnt alle Gegner, besiegt sie und lässt die
## Todesanimationen auslaufen, sodass die Welle abgeschlossen ist und das Vorbereitungsfenster
## (bzw. bei Welle 10 der Endbildschirm) erscheint.
func _complete_wave(wave: int, set_wave_first: bool = true) -> void:
	if set_wave_first and wave > 1:
		_game.wave_manager.current_wave = wave - 1
	check(_game.start_wave(), "Welle %d ist startbar" % wave)
	_game.wave_manager.advance(1000.0)
	for enemy in _game.get_active_enemies():
		enemy.take_damage(1000000.0)
	_finish_dying()


# --- Inhalt und Darstellung -----------------------------------------------------------

func test_prep_window_opens_after_wave_and_shows_summary_and_next_wave() -> void:
	check(not _game.hud.is_prep_window_visible(), "vor Welle 1 kein Vorbereitungsfenster")
	check(not _game.is_prep_active())
	_game.start_wave()
	_game.wave_manager.advance(1000.0)
	for enemy in _game.get_active_enemies():
		enemy.take_damage(1000000.0)
	_finish_dying()
	check(not _game.wave_manager.is_wave_active())
	check(_game.is_prep_active(), "Vorbereitungsphase ist aktiv")
	check(_game.hud.is_prep_window_visible(), "Vorbereitungsfenster ist sichtbar")
	check_eq(_game.wave_manager.current_wave, 1)
	check_eq(_game.economy.resources, 200 + 10 + 10 * 12 + 30, "Startbonus, Kopfgeld und Abschlussbonus +30")
	# Zusammenfassung der abgeschlossenen Welle.
	var title := _game.hud.get_prep_title()
	check(title.contains("Welle 1") and title.contains("Aufklärung") and title.contains("abgeschlossen"), "Titel nennt die abgeschlossene Welle: %s" % title)
	var summary := _game.hud.get_prep_summary_text()
	check(summary.contains("Abschlussbonus +30 Credits"), "Abschlussbonus sichtbar: %s" % summary)
	check(summary.contains("Basis 20 / 20 Leben"), "Basiszustand sichtbar")
	check(summary.contains("Besiegte Gegner gesamt 10"), "besiegte Gegner gesamt sichtbar")
	# Nächste Welle: Gegner, Routen, Besonderheiten, Elite/Boss.
	var next_text := _game.hud.get_prep_next_text()
	check(next_text.contains("Nächste Welle 2") and next_text.contains("Vorstoß"), "nächste Welle mit Namen: %s" % next_text)
	check(next_text.contains("12× Sturmtruppler"), "Gegnertypen der nächsten Welle")
	check(next_text.contains("4× Schneespäher"), "alle Gegnertypen der nächsten Welle")
	var routes := _game.hud.get_prep_routes_text()
	check(routes.contains("Hauptweg 16"), "einzige Route mit Anzahl/Bedrohung: %s" % routes)
	check(not routes.contains("Südschneise") and not routes.contains("Nordrinne"), "Level 1 nutzt nur den Hauptweg")
	var specials := _game.hud.get_prep_specials_text()
	check(specials.begins_with("Besonderheiten:"), "Besonderheiten-Abschnitt")
	check(specials.contains("Schneespäher"), "besondere Gegnerfähigkeiten werden erklärt")
	# Startknopf und Countdown (Autostart standardmäßig aus -> manueller Start).
	check_eq(_game.hud.get_prep_start_button().text, "Welle 2 starten")
	check(not _game.hud.get_prep_start_button().disabled)
	check_eq(_game.hud.get_prep_countdown_text(), "Manuell starten")
	check_eq(_game.get_autostart_timer(), 0.0)
	check_eq(_game.hud.get_wave_button().text, "Welle 2 starten", "Haupt-Wellenknopf bleibt synchron")
	check_eq(_game.hud.get_wave_info_text(), "Nächste: Vorstoß · Startbonus 12 Credits")
	check_eq(_game.hud.get_phase_badge_text(), "Bereit · Nächste Welle 2: Vorstoß")
	check(_game.hud.get_wave_routes_text().contains("Hauptweg 16"), "Routenvorschau im Dock zeigt die nächste Welle")
	check(_game.hud.get_situation_primary_text().contains("Primär: 1/10 Wellen"), "Einsatzlage nennt den Fortschritt")
	await tree.process_frame
	await tree.process_frame
	# Kompaktes Fenster: Spielwelt bleibt sichtbar, keine Vollbildüberlagerung.
	var panel_rect := _game.hud.get_prep_panel().get_global_rect()
	var view_rect := _game.hud._root.get_global_rect()
	check(panel_rect.size.x >= 400.0 and panel_rect.size.x <= 560.0, "Fensterbreite kompakt (%.0f px)" % panel_rect.size.x)
	check(panel_rect.size.y > 100.0 and panel_rect.size.y < 420.0, "Fensterhöhe kompakt (%.0f px)" % panel_rect.size.y)
	check(panel_rect.get_area() < view_rect.get_area() * 0.35, "Fenster verdeckt nicht den Großteil der Spielwelt")
	check(panel_rect.position.y <= 120.0, "Fenster sitzt oben")
	check(absf(panel_rect.get_center().x - view_rect.get_center().x) < 4.0, "Fenster sitzt horizontal mittig")
	check(view_rect.size.x == 1280.0, "logisches HUD-Raster 1280×720")
	check(_game.hud.is_pointer_over_ui(panel_rect.get_center()), "Klicks auf dem Fenster erreichen die Spielwelt nicht")
	check(not _game.hud.is_pointer_over_ui(Vector2(640.0, 360.0)), "Spielfeldmitte bleibt bedienbar")
	check_eq(_game.hud.get_blocker_rects().size(), 6, "sichtbares Vorbereitungsfenster kommt als weitere HUD-Fläche dazu")
	for i in _game.hud.get_blocker_rects().size():
		var a: Rect2 = _game.hud.get_blocker_rects()[i]
		check(a.position.x >= 8.0 and a.position.y >= 8.0, "HUD-Fläche %d hält Randabstand" % i)
		check(a.end.x <= view_rect.end.x - 8.0 + 0.5 and a.end.y <= view_rect.end.y - 8.0 + 0.5, "HUD-Fläche %d bleibt im Bild" % i)
		for j in range(i + 1, _game.hud.get_blocker_rects().size()):
			var b: Rect2 = _game.hud.get_blocker_rects()[j]
			check(not a.intersects(b), "HUD-Fläche %d überlappt nicht mit Fläche %d" % [i, j])
	# Boss-/Elitehinweis: Vorschau der Boss-Welle nennt den AT-AT.
	var boss_preview := _game.get_wave_preview(10)
	check(str(boss_preview["boss_text"]).contains("AT-AT") and str(boss_preview["specials_text"]).contains("AT-AT-Boss"))
	var elite_preview := _game.get_wave_preview(8)
	check(str(elite_preview["boss_text"]).contains("Elite"), "Welle 8 kündigt Elitegegner an")
	check(int(elite_preview["route_counts"]["main"]) == 40, "Vorschau enthält die Routenverteilung")
	check(not (elite_preview["route_counts"] as Dictionary).has("north"), "Level 1 kennt keine Nordroute")


func test_manual_start_from_prep_starts_exactly_once() -> void:
	_complete_wave(1)
	check(_game.hud.is_prep_window_visible())
	var button := _game.hud.get_prep_start_button()
	button.pressed.emit()
	check(_game.wave_manager.is_wave_active(), "manueller Start beginnt Welle 2 sofort")
	check_eq(_game.wave_manager.current_wave, 2)
	check(not _game.hud.is_prep_window_visible(), "Fenster schließt beim Start")
	check(not _game.is_prep_active())
	check_eq(_game.get_autostart_timer(), 0.0)
	check_eq(_game.hud.get_wave_button().text, "Welle 2 läuft")
	check(_game.hud.get_wave_button().disabled)
	# Kein Doppelstart über Knopf, Signal, Direktaufruf oder Wellenmanager.
	button.pressed.emit()
	_game.hud.start_wave_pressed.emit()
	check(not _game.start_wave(), "start_wave während laufender Welle abgelehnt")
	check(not _game.wave_manager.start_next_wave(), "WaveManager lehnt Doppelstart ab")
	check_eq(_game.wave_manager.current_wave, 2, "Wellennummer bleibt 2")
	check_eq(_game.wave_manager.get_total_to_spawn(), 16, "Spawn-Zähler bleibt unverändert")
	check_eq(_game.get_active_enemy_count(), 0, "keine doppelten Gegner erzeugt")
	_game.wave_manager.advance(1000.0)
	check_eq(_game.get_active_enemy_count(), 16, "genau 16 Gegner der Welle 2")
	for enemy in _game.get_active_enemies():
		enemy.take_damage(1000000.0)
	_finish_dying()
	check(_game.hud.is_prep_window_visible(), "nach Welle 2 erscheint das Fenster erneut")
	check(_game.hud.get_prep_title().contains("Welle 2") and _game.hud.get_prep_title().contains("Vorstoß"))
	check(_game.hud.get_prep_summary_text().contains("Abschlussbonus +35 Credits"), "Abschlussbonus Welle 2 = 25 + 5×2")
	check(_game.hud.get_prep_next_text().contains("Welle 3") and _game.hud.get_prep_next_text().contains("Scout-Fahrzeuge"))
	check(_game.hud.get_prep_specials_text().contains("AT-ST"), "Welle 3 kündigt den ersten AT-ST an")
	check(_game.hud.get_prep_start_button().text == "Welle 3 starten")
	_game.hud.get_prep_start_button().pressed.emit()
	check(_game.wave_manager.is_wave_active())
	check_eq(_game.wave_manager.current_wave, 3)


func test_autostart_countdown_pause_speed_toggle_and_auto_start() -> void:
	_complete_wave(1)
	var auto_button := _game.hud.get_autostart_button()
	check(not _game.is_autostart())
	check_eq(_game.hud.get_prep_countdown_text(), "Manuell starten")
	auto_button.pressed.emit()
	check(_game.is_autostart())
	check_almost_eq(_game.get_autostart_timer(), 10.0, 0.001, "Standarddauer ~10 s nach einer Welle")
	check_eq(_game.hud.get_toast_text(), "Autostart ein: nächste Welle beginnt nach 10.0 s.")
	check_eq(_game.hud.get_prep_countdown_text(), "Start in 10.0 s")
	check_eq(_game.hud.get_phase_badge_text(), "Autostart · Welle 2 („Vorstoß“) beginnt in 10.0 s")
	check_eq(_game.hud.get_wave_info_text(), "Autostart: Welle 2 („Vorstoß“) beginnt in 10.0 s")
	_game._process(2.0)
	check_almost_eq(_game.get_autostart_timer(), 8.0, 0.001)
	check_eq(_game.hud.get_prep_countdown_text(), "Start in 8.0 s")
	check_eq(_game.hud.get_phase_badge_text(), "Autostart · Welle 2 („Vorstoß“) beginnt in 8.0 s")
	check(_game.hud.is_prep_window_visible(), "Fenster bleibt während des Countdowns offen")
	# Pause (Einstellungen) hält den Countdown an.
	_game.open_settings()
	check_eq(Engine.time_scale, 0.0)
	_game._process(5.0)
	check_almost_eq(_game.get_autostart_timer(), 8.0, 0.001, "Countdown ruht bei geöffneten Einstellungen")
	check_eq(_game.hud.get_prep_countdown_text(), "Start in 8.0 s")
	_game.settings_panel.press_cancel()
	check_almost_eq(Engine.time_scale, 1.0, 0.001)
	# Spielgeschwindigkeit: 2× beschleunigt die Spielzeit, der Countdown läuft weiter.
	_game.hud.get_speed_button(2).pressed.emit()
	check_eq(_game.get_speed(), 2)
	check_almost_eq(Engine.time_scale, 2.0, 0.0001)
	_game._process(1.0)
	check_almost_eq(_game.get_autostart_timer(), 7.0, 0.001)
	check_eq(_game.hud.get_prep_countdown_text(), "Start in 7.0 s")
	check(_game.hud.is_prep_window_visible())
	# Manueller Start beendet den Countdown sofort, ohne Doppelstart.
	var button := _game.hud.get_prep_start_button()
	button.pressed.emit()
	check(_game.wave_manager.is_wave_active())
	check_eq(_game.wave_manager.current_wave, 2)
	check_almost_eq(_game.get_autostart_timer(), 0.0, 0.001, "manueller Start beendet den Countdown")
	check(not _game.hud.is_prep_window_visible())
	check_almost_eq(Engine.time_scale, 2.0, 0.0001, "gewähltes Tempo bleibt erhalten")
	_game.hud.get_speed_button(1).pressed.emit()
	check_almost_eq(Engine.time_scale, 1.0, 0.0001)
	# Welle 2 abschließen: Autostart plant Welle 3 mit 10 s und startet sie nach Ablauf.
	_game.wave_manager.advance(1000.0)
	for enemy in _game.get_active_enemies():
		enemy.take_damage(1000000.0)
	_finish_dying()
	check(_game.hud.is_prep_window_visible())
	check_almost_eq(_game.get_autostart_timer(), 10.0, 0.001)
	check_eq(_game.hud.get_prep_countdown_text(), "Start in 10.0 s")
	check_eq(_game.hud.get_prep_start_button().text, "Welle 3 starten")
	_game._process(9.0)
	check_almost_eq(_game.get_autostart_timer(), 1.0, 0.001)
	check_eq(_game.hud.get_prep_countdown_text(), "Start in 1.0 s")
	check(not _game.wave_manager.is_wave_active(), "vor Ablauf läuft noch keine Welle")
	_game._process(1.1)
	check(_game.wave_manager.is_wave_active(), "Autostart startet Welle 3 nach Ablauf")
	check_eq(_game.wave_manager.current_wave, 3)
	check(not _game.hud.is_prep_window_visible(), "Fenster schließt beim automatischen Start")
	check_eq(_game.hud.get_prep_start_button().text, "Welle 3 starten")
	_game._process(5.0)
	check_eq(_game.wave_manager.current_wave, 3, "kein doppelter Autostart")
	# Welle 3 abschließen, Autostart ausschalten: kein automatischer Start mehr.
	_game.wave_manager.advance(1000.0)
	for enemy in _game.get_active_enemies():
		enemy.take_damage(1000000.0)
	_finish_dying()
	check(_game.hud.is_prep_window_visible())
	check_almost_eq(_game.get_autostart_timer(), 10.0, 0.001)
	auto_button.pressed.emit()
	check(not _game.is_autostart())
	check_eq(_game.get_autostart_timer(), 0.0)
	check_eq(_game.hud.get_toast_text(), "Autostart aus.")
	check_eq(_game.hud.get_prep_countdown_text(), "Manuell starten")
	check_eq(_game.hud.get_phase_badge_text(), "Bereit · Nächste Welle 4: Sturmangriff")
	_game._process(30.0)
	check(not _game.wave_manager.is_wave_active(), "ohne Autostart startet keine Welle von selbst")
	check_eq(_game.wave_manager.current_wave, 3)
	check(_game.hud.is_prep_window_visible(), "Fenster bleibt bis zum manuellen Start offen")
	check_eq(_game.hud.get_prep_countdown_text(), "Manuell starten")


func test_prep_duration_follows_gameplay_setting() -> void:
	check_eq(GameSettings.PREP_TIME_DEFAULT, 10)
	check(GameSettings.PREP_TIME_OPTIONS.has(5) and GameSettings.PREP_TIME_OPTIONS.has(10) and GameSettings.PREP_TIME_OPTIONS.has(15) and GameSettings.PREP_TIME_OPTIONS.has(20))
	check_eq(int(_game.settings.data["gameplay"]["prep_time"]), 10, "Standard aus den Einstellungen")
	check_almost_eq(_game.prep_duration(), 10.0, 0.001)
	_game.settings.data["gameplay"]["prep_time"] = 15
	check_almost_eq(_game.prep_duration(), 15.0, 0.001)
	_complete_wave(1)
	check_eq(_game.hud.get_prep_countdown_text(), "Manuell starten", "ohne Autostart kein Countdown")
	_game.hud.get_autostart_button().pressed.emit()
	check_almost_eq(_game.get_autostart_timer(), 15.0, 0.001, "Vorbereitungszeit 15 s aus den Einstellungen")
	check_eq(_game.hud.get_prep_countdown_text(), "Start in 15.0 s")
	check_eq(_game.hud.get_toast_text(), "Autostart ein: nächste Welle beginnt nach 15.0 s.")
	_game._process(5.0)
	check_eq(_game.hud.get_prep_countdown_text(), "Start in 10.0 s")
	# Vor Welle 1 gilt weiterhin die kurze Startpause von 2.5 s.
	_game.hud.get_autostart_button().pressed.emit()
	_game.hud.get_prep_start_button().pressed.emit()
	check(_game.wave_manager.is_wave_active())
	_game.start_new_game()
	_game.main_menu.close_instant()
	check_eq(int(_game.settings.data["gameplay"]["prep_time"]), 15, "Einstellung überlebt den Neustart der Partie")
	_game.hud.get_autostart_button().pressed.emit()
	check_almost_eq(_game.get_autostart_timer(), 2.5, 0.001, "vor Welle 1 weiterhin 2.5 s")
	check_eq(_game.hud.get_phase_badge_text(), "Autostart · Welle 1 („Aufklärung“) beginnt in 2.5 s")
	check(not _game.hud.is_prep_window_visible(), "vor Welle 1 kein Vorbereitungsfenster")


func test_placement_sell_and_skill_tree_work_during_prep() -> void:
	_complete_wave(1)
	check(_game.hud.is_prep_window_visible())
	_game.economy.earn(430)
	var credits_before := _game.economy.resources
	check(_game.place_tower_at(Vector2(-15.0, 2.0), "clone_trooper"), "Einheit lässt sich während der Vorbereitung platzieren")
	check_eq(_game.towers_root.get_child_count(), 1)
	check_eq(_game.economy.resources, credits_before - 60)
	var tower := _game.towers_root.get_child(0) as Tower
	check_eq(tower.get_type(), "clone_trooper")
	# Skill Tree öffnen und schließen.
	_game.set_selected_tower(tower)
	check(_game.open_skill_tree(tower), "Skill Tree lässt sich in der Vorbereitung öffnen")
	check(_game.is_skill_tree_open())
	_game.close_skill_tree()
	check(not _game.is_skill_tree_open())
	# Skillpunkte vergeben (kein Credit-Upgrade): Levelaufstieg bringt einen Punkt.
	tower.add_xp(60.0)
	check_eq(tower.get_level(), 2)
	check_eq(tower.get_progress().available_points(), 1, "ein Skillpunkt steht bereit")
	check(_game.open_skill_tree(tower))
	var panel := _game.get_skill_tree_panel()
	var next_nodes := panel.get_next_node_ids(0)
	check(next_nodes.size() > 0, "ein Skill-Knoten ist freischaltbar")
	var first_node := str(next_nodes[0]) if next_nodes.size() > 0 else ""
	if first_node != "":
		check_eq(panel.node_state(first_node), "available")
		_game._on_skill_unlock_requested(first_node)
		check(tower.get_progress().has_skill(first_node), "Skillpunkt wird während der Vorbereitung vergeben")
		check_eq(tower.get_progress().available_points(), 0)
	_game.close_skill_tree()
	# Verkaufen während der Vorbereitung.
	_game.set_selected_tower(tower)
	var credits_before_sell := _game.economy.resources
	var sell_value := tower.get_sell_value()
	check(sell_value > 0)
	_game.hud.sell_pressed.emit()
	check_eq(_game.towers_root.get_child_count(), 0, "Einheit wurde verkauft")
	check_eq(_game.economy.resources, credits_before_sell + sell_value, "Verkauf schreibt den Rückerstattungsbetrag gut")
	check(_game.is_prep_active(), "Vorbereitungsphase läuft weiter")
	check(_game.hud.is_prep_window_visible(), "Vorbereitungsfenster bleibt geöffnet")
	check(not _game.wave_manager.is_wave_active())
	# Die nächste Welle lässt sich danach normal starten.
	check(_game.place_tower_at(Vector2(-12.0, 2.0), "clone_heavy"), "Neuaufstellung möglich")
	_game.hud.get_prep_start_button().pressed.emit()
	check(_game.wave_manager.is_wave_active())
	check_eq(_game.wave_manager.current_wave, 2)
	check(not _game.hud.is_prep_window_visible())


# --- HUD-Freiraum (QA-Nachbesserung) ---------------------------------------------------

func test_toasts_and_long_phase_badge_do_not_overlap_prep_window_or_docks() -> void:
	_game.hud.toast("Welle 1: Aufklärung")
	_complete_wave(1)
	check(_game.hud.is_prep_window_visible(), "Vorbereitungsfenster ist offen")
	for i in 4:
		await tree.process_frame
	_game.hud.toast("Missionsziel erfüllt: Test")
	for i in 8:
		await tree.process_frame
	check(_game.hud.is_toast_visible(), "Toast bleibt sichtbar")
	var panel_rect: Rect2 = _game.hud.get_prep_panel().get_global_rect()
	var toast_rect: Rect2 = _game.hud._toast.get_global_rect()
	check(toast_rect.position.y >= panel_rect.end.y, "Toast liegt unter dem Vorbereitungsfenster (%.1f >= %.1f)" % [toast_rect.position.y, panel_rect.end.y])
	_game.hud.set_phase_badge("Autostart · Welle 2 („Vorstoß“) beginnt in 10.0 s")
	for i in 4:
		await tree.process_frame
	var badge_rect: Rect2 = _game.hud._phase_badge.get_global_rect()
	var stats_rect: Rect2 = _game.hud._stats_dock.get_global_rect()
	var wave_rect: Rect2 = _game.hud._wave_dock.get_global_rect()
	check(badge_rect.position.x >= stats_rect.end.x - 1.0, "Badge beginnt rechts der Kommandozeile (%.1f >= %.1f)" % [badge_rect.position.x, stats_rect.end.x])
	check(badge_rect.end.x <= wave_rect.position.x + 1.0, "Badge endet links der rechten Spalte (%.1f <= %.1f)" % [badge_rect.end.x, wave_rect.position.x])
	check_eq(_game.hud.get_phase_badge_text(), "Autostart · Welle 2 („Vorstoß“) beginnt in 10.0 s", "vollständiger Badge-Text bleibt erhalten")
	_game.hud.set_phase_badge("")