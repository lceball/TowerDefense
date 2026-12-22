extends TestCase
## Tests der GUI-Überarbeitung: gemeinsames Theme, Pausenmenü, Handbuch, Klick-Schutz
## über dem HUD, Layoutgrenzen bei 1280×720 und Zustände der neuen Bedienelemente.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_ui_overhaul_settings.cfg"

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


func _mouse(index: int, pressed: bool, pos: Vector2) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = index as MouseButton
	event.pressed = pressed
	event.position = pos
	event.global_position = pos
	return event


func _key(keycode: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode as Key
	event.pressed = true
	return event


func _rects_overlap(a: Rect2, b: Rect2) -> bool:
	return a.grow(-0.5).intersects(b.grow(-0.5))


# --- Theme ---------------------------------------------------------------------

func test_shared_theme_styles_tooltips_popups_and_scrollbars() -> void:
	var theme := UIStyle.build_theme()
	check_not_null(theme)
	check(theme == UIStyle.build_theme(), "Theme wird gecacht")
	check(theme.default_font == UIStyle.body_font(400))
	check(theme.default_font_size == 13)
	var tip := theme.get_stylebox("panel", "TooltipPanel") as GlassStyleBox
	check_not_null(tip)
	check(tip.fill_top.a > 0.9, "Tooltip ist fast deckend")
	check(tip.border_color.a > 0.2)
	check_eq(theme.get_font_size("font_size", "TooltipLabel"), 12)
	check_eq(theme.get_color("font_color", "TooltipLabel"), UIStyle.TEXT)
	var popup := theme.get_stylebox("panel", "PopupMenu") as GlassStyleBox
	check_not_null(popup)
	check_not_null(theme.get_stylebox("grabber", "VScrollBar"))
	check_not_null(theme.get_stylebox("grabber_highlight", "VScrollBar"))
	check(_game.hud._root.theme == theme, "HUD nutzt das gemeinsame Theme")
	check(_game.main_menu._root.theme == theme, "Hauptmenü nutzt das gemeinsame Theme")
	check(_game.settings_panel._root.theme == theme, "Einstellungen nutzen das gemeinsame Theme")
	check(_game.pause_menu._root.theme == theme, "Pausenmenü nutzt das gemeinsame Theme")
	check(_game.guide_panel._root.theme == theme, "Handbuch nutzt das gemeinsame Theme")


func test_buttons_have_hover_and_press_motion() -> void:
	var card := _game.hud.get_card("blaster")
	check(card.has_meta("eb_motion"), "Baukarten haben Hover-/Klickbewegung")
	var wave_button := _game.hud.get_wave_button()
	check(wave_button.has_meta("eb_motion"))
	wave_button.mouse_entered.emit()
	for i in 6:
		await tree.process_frame
	check(wave_button.scale.x > 1.005 or wave_button.scale.x < 0.995, "Hover skaliert den Button leicht")
	wave_button.mouse_exited.emit()
	for i in 8:
		await tree.process_frame
	check(absf(wave_button.scale.x - 1.0) < 0.03, "Nach dem Verlassen kehrt der Button zur Normalgröße zurück")


# --- Hauptmenü / Handbuch --------------------------------------------------------

func test_main_menu_has_help_button_and_opens_guide() -> void:
	var help_button := _game.main_menu.get_button("help")
	check_not_null(help_button)
	check(has_text(help_button, "Hilfe & Anleitung"))
	check(has_text(help_button, "Türme, Gegner, Steuerung und Tipps"))
	help_button.pressed.emit()
	check(_game.is_guide_open(), "Hilfe-Knopf öffnet das Handbuch")
	check(_game.guide_panel.is_open())
	check(_game.is_in_menu(), "Das Hauptmenü bleibt im Hintergrund")
	var texts := collect_texts(_game.guide_panel)
	var joined := " ".join(texts)
	var joined_upper := joined.to_upper()
	for needle in ["Hilfe & Anleitung", "Ziel der Schlacht", "Türme", "Gegner", "Steuerung", "Tipps"]:
		check(joined_upper.contains(needle.to_upper()), "Handbuch enthält Abschnitt %s" % needle)
	check(joined.contains("AT-AT"), "Handbuch erklärt den AT-AT")
	check(joined.contains("Blaster"), "Handbuch listet die Türme")
	check(joined.contains("Leertaste"), "Handbuch zeigt die aktuelle Tastenbelegung")
	check(joined.contains("Mausrad"), "Handbuch erklärt die Kamera")
	# Esc schließt das Handbuch über die Eingabe des Handbuchs.
	_game.guide_panel._input(_key(KEY_ESCAPE))
	check(not _game.is_guide_open())
	# Erneut öffnen und über den Schließen-Knopf beenden.
	_game.open_guide_from_menu()
	check(_game.guide_panel.is_open())
	_game.guide_panel.get_close_button().pressed.emit()
	check(not _game.guide_panel.is_open())


# --- Pausenmenü -------------------------------------------------------------------

func test_pause_button_opens_pause_menu_and_resume_continues() -> void:
	_begin_battle()
	var pause_button := _game.hud.get_icon_button("pause")
	check_not_null(pause_button)
	check_eq(pause_button.tooltip_text, "Pausenmenü")
	check(not _game.is_pause_menu_open())
	_game.hud.get_speed_button(2).pressed.emit()
	check_almost_eq(Engine.time_scale, 2.0, 0.0001)
	pause_button.pressed.emit()
	check(_game.is_pause_menu_open())
	check(_game.is_game_paused())
	check_almost_eq(Engine.time_scale, 0.0, 0.0001)
	check(not _game.hud.is_pause_badge_visible(), "Im Pausenmenü ist das Pausen-Badge nicht doppelt sichtbar")
	check_not_null(_game.pause_menu.get_button("resume"))
	# Esc im Pausenmenü setzt fort.
	_game.pause_menu._input(_key(KEY_ESCAPE))
	check(not _game.is_pause_menu_open())
	check_almost_eq(Engine.time_scale, 2.0, 0.0001, "Nach Weiter läuft das gewählte Tempo weiter")
	check(ps_connected_ok())

	# Pause → Einstellungen öffnet die Einstellungen im laufenden Spiel.
	_game.open_pause_menu()
	_game.pause_menu.get_button("settings").pressed.emit()
	check(not _game.is_pause_menu_open())
	check(_game.settings_panel.is_open())
	check(_game.is_paused_for_settings())
	check_almost_eq(Engine.time_scale, 0.0, 0.0001)
	_game.settings_panel.press_cancel()
	check(not _game.settings_panel.is_open())
	check_almost_eq(Engine.time_scale, 2.0, 0.0001)

	# Pause → Hilfe & Anleitung: Handbuch liegt über dem Pausenmenü, danach bleibt pausiert.
	_game.open_pause_menu()
	_game.pause_menu.get_button("guide").pressed.emit()
	check(_game.is_guide_open())
	check(_game.guide_panel._context_label.text == "Pausenmenü")
	check_almost_eq(Engine.time_scale, 0.0, 0.0001)
	_game.guide_panel._input(_key(KEY_ESCAPE))
	check(not _game.is_guide_open())
	check(_game.is_pause_menu_open(), "Nach dem Handbuch ist das Pausenmenü wieder frei")
	check_almost_eq(Engine.time_scale, 0.0, 0.0001)
	_game.close_pause_menu()
	check_almost_eq(Engine.time_scale, 2.0, 0.0001)
	_game.hud.get_speed_button(1).pressed.emit()


func ps_connected_ok() -> bool:
	# Hilfsprüfung: HUD bleibt bedienbar, keine Sperre hängen geblieben.
	return _game.hud.get_speed_button(1) != null and _game.is_playing()


func test_pause_menu_new_game_and_main_menu_buttons() -> void:
	_begin_battle()
	_game.economy.earn(300)
	_game.open_pause_menu()
	_game.pause_menu.get_button("new_game").pressed.emit()
	check(not _game.is_pause_menu_open())
	check(_game.is_playing() and not _game.is_game_over())
	check_eq(_game.economy.resources, 200, "Neue Schlacht setzt das Guthaben zurück")
	check_eq(_game.hud.get_credits_value(), "200")

	_game.economy.earn(50)
	_game.open_pause_menu()
	_game.pause_menu.get_button("main_menu").pressed.emit()
	check(not _game.is_pause_menu_open())
	check(_game.is_in_menu())
	check(_game.main_menu.is_open())
	check(not _game.hud.visible)


# --- Klick-Schutz über dem HUD ----------------------------------------------------

func test_clicks_on_hud_never_build_or_select_in_the_world() -> void:
	_begin_battle()
	_game.economy.earn(500)
	var stats_rect: Rect2 = _game.hud.get_blocker_rects()[0]
	var card_rect: Rect2 = _game.hud.get_card("blaster").get_global_rect()
	var spots := _game.map.build_spots
	for i in 4:
		# Klick auf Baukarte: darf keinen Turm platzieren und keinen Bauplatz wählen.
		var card_pos := card_rect.get_center()
		_game._unhandled_input(_mouse(MOUSE_BUTTON_LEFT, true, card_pos))
		_game._input(_mouse(MOUSE_BUTTON_LEFT, false, card_pos))
		check(not _game._left_down, "HUD-Klick startet kein Kameraziehen")
		check_eq(_game.economy.resources, 700, "HUD-Klick kostet keine Credits")
		check_eq(_game.towers_root.get_child_count(), 0, "HUD-Klick baut keinen Turm")
		check(not spots[0].is_occupied())

	# Bauauswahl aktiv, dann im Spielfeld drücken und über dem HUD loslassen.
	_game.hud.get_card("blaster").pressed.emit()
	check_eq(_game.get_build_type(), "blaster")
	_game._unhandled_input(_mouse(MOUSE_BUTTON_LEFT, true, Vector2(640, 360)))
	check(_game._left_down, "Druck im Spielfeld beginnt ein Ziehen")
	_game._input(_mouse(MOUSE_BUTTON_LEFT, false, stats_rect.get_center()))
	check(not _game._left_down, "Loslassen über dem HUD beendet das Ziehen")
	check_eq(_game.towers_root.get_child_count(), 0)
	check_eq(_game.get_build_type(), "blaster", "Bauauswahl bleibt erhalten")
	# Direkter Welt-Klick auf eine HUD-Fläche wird abgewiesen.
	_game._handle_world_click(stats_rect.get_center())
	_game._handle_world_click(card_rect.get_center())
	check_eq(_game.towers_root.get_child_count(), 0)
	check_eq(_game.economy.resources, 700)

	# Freie Fläche (weit weg vom HUD) bleibt bedienbar: Karte anklicken wählt den Bauplatz.
	check(_game.hud.is_pointer_over_ui(stats_rect.get_center()))
	check(not _game.hud.is_pointer_over_ui(Vector2(640, 360)), "Spielfeldmitte gilt nicht als HUD")
	_game.select_spot(null)
	_game.hud.get_card("blaster").pressed.emit()  # Auswahl aufheben
	check_eq(_game.get_build_type(), "")
	_game._handle_world_click(Vector2(640, 360))
	check(_game.is_playing())


# --- Layout 1280×720 ---------------------------------------------------------------

func test_hud_docks_fit_1280x720_without_overlap_or_clipping() -> void:
	_begin_battle()
	await tree.process_frame
	await tree.process_frame
	# Headless nutzt eine quadratische Fensterfläche; geprüft wird das logische Layout.
	# Die 16:9-Darstellung bei 1280×720, 1920×1080 und 2560×1440 belegen die Screenshots.
	var view := _game.hud._root.get_global_rect()
	check_almost_eq(view.size.x, 1280.0, 0.5, "Logische Breite beträgt 1280 px")
	var rects := _game.hud.get_blocker_rects()
	check_eq(rects.size(), 4, "Status, Welle, Turm und Bau-Dock sind HUD-Flächen")
	for rect in rects:
		check(rect.size.x > 50.0 and rect.size.y > 40.0, "Dock hat eine sinnvolle Größe")
		check(rect.position.x >= 8.0 and rect.position.y >= 8.0, "Dock hält Abstand zum Fensterrand")
		check(rect.end.x <= view.end.x - 8.0 + 0.5, "Dock läuft nicht rechts heraus")
		check(rect.end.y <= view.end.y - 8.0 + 0.5, "Dock läuft nicht unten heraus")
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			check(not _rects_overlap(rects[i], rects[j]), "Docks %d und %d überlappen nicht" % [i, j])
	# Karten passen vollständig in ihre Kartenfläche (kein Überlauf).
	for type in ["blaster", "ion", "artillery"]:
		var card := _game.hud.get_card(type)
		var card_rect := card.get_global_rect()
		for child in card.get_children():
			if child is MarginContainer:
				var content_rect: Rect2 = (child as Control).get_global_rect()
				check(content_rect.end.x <= card_rect.end.x + 0.5, "%s: Inhalt läuft nicht rechts aus der Karte" % type)
		check(card_rect.end.x <= view.end.x, "%s: Karte bleibt im Fenster" % type)
	# Hinweis-Pille und Toast überdecken das Bau-Dock nicht.
	var build_rect := _game.hud._build_dock.get_global_rect()
	var hint_rect := _game.hud._view_hint.get_global_rect()
	check(hint_rect.end.x <= view.end.x - 8.0 + 0.5 and hint_rect.end.y <= view.end.y - 8.0 + 0.5)
	check(not _rects_overlap(build_rect, hint_rect), "Kamera-Hinweis überdeckt das Bau-Dock nicht")
	_game.hud.toast("Testmeldung")
	await tree.process_frame
	var toast_rect := _game.hud._toast.get_global_rect()
	check(not _rects_overlap(build_rect, toast_rect), "Toast überdeckt das Bau-Dock nicht")
	check(toast_rect.position.y >= 0.0)

	# Boss-Leiste + Phasen-Badge + Pause-Badge kollidieren nicht mit den Docks.
	_game.hud.set_phase_badge("Bereit · Nächste Welle 1: Aufklärung")
	_game.hud.show_boss_bar("AT-AT · 3600 / 3600", 1.0)
	_game.hud.set_pause_badge(true)
	await tree.process_frame
	await tree.process_frame
	var top_rects: Array[Rect2] = [
		_game.hud._stats_dock.get_global_rect(),
		_game.hud._wave_dock.get_global_rect(),
		_game.hud._boss_bar.get_global_rect(),
		_game.hud._phase_badge.get_global_rect(),
		_game.hud._pause_badge.get_global_rect(),
	]
	for i in top_rects.size():
		for j in range(i + 1, top_rects.size()):
			check(not _rects_overlap(top_rects[i], top_rects[j]), "Obere Anzeigen %d und %d überlappen nicht" % [i, j])
	# Hilfe-Panel bleibt im Fenster und überdeckt das Bau-Dock nicht.
	_game.hud.set_pause_badge(false)
	_game.hud.hide_boss_bar()
	_game.hud.set_help_visible(true)
	await tree.process_frame
	var help_rect := _game.hud._help_panel.get_global_rect()
	check(help_rect.end.x <= 964.0 + 0.5, "Hilfe-Panel stößt nicht an die rechte Spalte")
	check(help_rect.end.y <= view.end.y - 12.0 + 0.5, "Hilfe-Panel bleibt im Fenster")
	check(not _rects_overlap(help_rect, _game.hud._tower_dock.get_global_rect()), "Hilfe überdeckt das Turm-Dock nicht")
	check(not _rects_overlap(help_rect, _game.hud._build_dock.get_global_rect()), "Hilfe überdeckt das Bau-Dock nicht")


# --- Zustände und Rückmeldungen ---------------------------------------------------

func test_hud_states_and_feedback_remain_clear() -> void:
	_begin_battle()
	var hud := _game.hud
	# Wertänderungen aktualisieren Text und lösen eine kurze Rückmeldung aus.
	hud.set_resources(420)
	check_eq(hud.get_credits_value(), "420")
	check(hud._value_tweens.has(hud._credits_value), "Wertänderung startet eine kurze Puls-Rückmeldung")
	hud.set_lives(19)
	check_eq(hud.get_lives_value(), "19")
	await tree.process_frame
	await tree.process_frame
	hud.set_lives(20)
	check_eq(hud.get_lives_value(), "20")
	# Wellenzustände mit Chip.
	hud.set_wave_ready(1, 10, "Aufklärung", 10)
	check_eq(hud._wave_state_label.text, "Bereit")
	hud.set_wave_running(1)
	check_eq(hud._wave_state_label.text, "Läuft")
	hud.show_wave_stopped()
	check_eq(hud._wave_state_label.text, "Beendet")
	hud.show_all_waves_done()
	check_eq(hud._wave_state_label.text, "Abgeschlossen")
	# Deaktivierte Turmknöpfe sind klar abgeschwächt, aktive voll sichtbar.
	hud.show_tower_idle()
	check_almost_eq(hud.get_upgrade_button().modulate.a, 0.45)
	check(hud._tower_hint.visible)
	hud.show_tower_info("[b]Blaster[/b]", "Upgrade (70)", true, "Verkaufen (+36)", true)
	check(not hud._tower_hint.visible)
	check_almost_eq(hud.get_upgrade_button().modulate.a, 1.0)
	# Autostart- und Tempo-Zustände.
	hud.set_speed(4)
	check_eq(hud.get_speed(), 4)
	check_eq(hud.get_speed_button(4).get_theme_color("font_color"), Color.WHITE)
	check(hud.get_speed_button(1).get_theme_color("font_color") != Color.WHITE)
	hud.set_autostart(true)
	check(has_text(hud.get_autostart_button(), "Ein"))
	hud.set_autostart(false)
	check(has_text(hud.get_autostart_button(), "Aus"))
	# Boss-Leiste zeigt Prozent und Farbe, End-Overlay zeigt Kennzahlen-Chips.
	hud.show_boss_bar("AT-AT · 1800 / 3600", 0.5)
	check_eq(hud._boss_percent.text, "50 %")
	hud.hide_boss_bar()
	hud.show_end_overlay(true, 10, 14)
	check(has_text(hud._end_stats_row, "Wellen 10 / 10"))
	check(has_text(hud._end_stats_row, "Leben übrig 14"))
	check(has_text(hud._end_eyebrow, "SCHLACHT GEWONNEN"))
	hud.show_end_overlay(false, 3, 0)
	check(has_text(hud._end_stats_row, "Erreichte Welle 3 / 10"))
	check(has_text(hud._end_eyebrow, "SCHLACHT VERLOREN"))
	hud.hide_end_overlay()


func test_confirm_dialog_styled_and_confirm_flow() -> void:
	_begin_battle()
	_game.open_settings()
	_game.settings_panel.select_tab("gameplay")
	_game.settings_panel.press_return_to_menu()
	var confirm: ConfirmDialog = _game.settings_panel.get_confirm()
	check(confirm.is_open())
	check(confirm._root.theme == UIStyle.build_theme())
	check(has_text(confirm._root, "BESTÄTIGUNG"))
	check(has_text(confirm._root, "Zum Hauptmenü zurückkehren?"))
	confirm._input(_key(KEY_ESCAPE))
	check(not confirm.is_open())
	check(_game.settings_panel.is_open(), "Esc schließt nur die Rückfrage")
	_game.settings_panel.press_cancel()
	check_almost_eq(Engine.time_scale, 1.0, 0.0001)
