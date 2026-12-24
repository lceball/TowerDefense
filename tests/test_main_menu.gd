extends TestCase
## Tests für das Hauptmenü (Aufbau, Texte, Schaltflächen, Ein-/Ausblenden).

var _menu: MainMenu


func before_each() -> void:
	_menu = MainMenu.new()
	root.add_child(_menu)


func after_each() -> void:
	root.remove_child(_menu)
	_menu.free()


func test_open_shows_original_texts_and_buttons() -> void:
	check(not _menu.is_open(), "Menü startet geschlossen")
	_menu.open(false)
	check(_menu.is_open())
	check(_menu.visible)
	var texts := _menu.get_title_texts()
	check_eq(texts["star"], "STAR")
	check_eq(texts["fight"], "FIGHT")
	check_eq(texts["sub"], "KAMPF UM DIE GALAXIS")
	check(texts["lead"].contains("zehn Wellen"), "Leittext muss die zehn Wellen nennen")
	check(texts["lead"].contains("AT-AT"))
	var start := _menu.get_button("start")
	var cont := _menu.get_button("continue")
	var settings := _menu.get_button("settings")
	var quit := _menu.get_button("quit")
	check_not_null(start)
	check_not_null(cont)
	check_not_null(settings)
	check_not_null(quit)
	check(not start.disabled)
	check(cont.disabled, "Fortsetzen ist ohne Spielstand deaktiviert")
	check(not settings.disabled)
	check(not quit.disabled)
	check(has_text(start, "Spiel starten"))
	check(has_text(start, "Neue Schlacht beginnen"))
	check(has_text(cont, "Fortsetzen"))
	check(has_text(cont, "Kein Spielstand vorhanden"))
	check(has_text(settings, "Einstellungen"))
	check(has_text(settings, "Grafik, Sound, Steuerung und Spiel"))
	check(has_text(quit, "Spiel beenden"))
	check(has_text(_menu, "REBELLEN-FLOTTE · RAND DER GALAXIS"))
	check(has_text(_menu, "STAR FIGHT V1.0"))
	check(has_text(_menu, "Zehn Wellen bis zum AT-AT"))
	check(has_text(_menu, "Steuerung in den Einstellungen frei belegbar"), "Fußzeile nennt die Belegung der Steuerung")
	check(has_text(_menu, "Handbuch unter Hilfe & Anleitung"), "Fußzeile verweist auf das Handbuch")


func test_gradient_title_uses_original_colors() -> void:
	_menu.open(false)
	var base_label := _menu._base_label
	check_eq(base_label.color_top, Color("#ffffff"))
	check_eq(base_label.color_mid, Color("#cfe7fb"))
	check_eq(base_label.color_bottom, Color("#86b9e2"))
	check_almost_eq(base_label.mid_stop, 0.48)


func test_buttons_emit_signals() -> void:
	var seen: Dictionary = {"start": 0, "settings": 0, "quit": 0}
	_menu.start_pressed.connect(func() -> void: seen["start"] += 1)
	_menu.settings_pressed.connect(func() -> void: seen["settings"] += 1)
	_menu.quit_pressed.connect(func() -> void: seen["quit"] += 1)
	_menu.open(false)
	_menu.get_button("start").pressed.emit()
	_menu.get_button("settings").pressed.emit()
	_menu.get_button("quit").pressed.emit()
	_menu.get_button("continue").pressed.emit()
	check_eq(seen["start"], 1)
	check_eq(seen["settings"], 1)
	check_eq(seen["quit"], 1)


func test_close_instant_hides_immediately() -> void:
	_menu.open(false)
	_menu.close_instant()
	check(not _menu.is_open())
	check(not _menu.visible)
	check(not _menu._root.visible)


func test_close_animated_finishes_and_disables_further_clicks() -> void:
	_menu.open(false)
	_menu.close_animated()
	check(not _menu.is_open(), "während des Schließens zählt das Menü nicht mehr als offen")
	check(_menu.is_closing())
	var deadline := Time.get_ticks_msec() + 900
	while Time.get_ticks_msec() < deadline and _menu.visible:
		await tree.process_frame
	check(not _menu.visible, "Menü muss nach der Animation ausgeblendet sein")
	check(not _menu.is_closing())


func test_reopen_after_close_restores_visibility() -> void:
	_menu.open(false)
	_menu.close_instant()
	_menu.open(false)
	check(_menu.is_open())
	check(_menu.visible)
	check_almost_eq(_menu._root.modulate.a, 1.0)
