extends TestCase
## Tests für das HUD (Stat-Dock, Wellen-Dock, Bau-Dock, Turm-Dock, Hilfe, Badges, Toast, Overlay).

var _hud: HUD


func before_each() -> void:
	_hud = HUD.new()
	root.add_child(_hud)


func after_each() -> void:
	root.remove_child(_hud)
	_hud.free()


func _label_sizes(node: Node, sizes: Array) -> void:
	if node is Label:
		sizes.append((node as Label).get_theme_font_size("font_size"))
	elif node is Button:
		sizes.append((node as Button).get_theme_font_size("font_size"))
	for child in node.get_children():
		_label_sizes(child, sizes)


func test_initial_state_matches_original_defaults() -> void:
	check_eq(_hud.get_credits_value(), "0")
	check_eq(_hud.get_lives_value(), "20")
	check_eq(_hud.get_wave_value(), "0 / 10")
	check_eq(_hud.get_enemies_value(), "0")
	check_eq(_hud.get_towers_value(), "0")
	check(not _hud.is_sound_muted())
	var wave_button := _hud.get_wave_button()
	check(not wave_button.disabled)
	check_eq(wave_button.text, "Welle 1 starten")
	check_eq(_hud.get_speed(), 1)
	check(not _hud.is_autostart_on())
	check_eq(_hud.get_tower_info_text(), HUD.TOWER_IDLE_TEXT)
	check(not _hud._tower_buttons_box.visible, "im Leerzustand keine Turmknöpfe")
	check(_hud._sell_button.disabled)
	check_eq(_hud._sell_button.text, "Verkaufen")
	check(not _hud.has_method("get_upgrade_button"), "kein Upgrade-Knopf mehr")
	check(not _hud.is_help_visible())
	check(not _hud.is_end_overlay_visible())
	check(not _hud.is_phase_badge_visible())
	check(not _hud.is_pause_badge_visible())
	check(not _hud.is_boss_bar_visible())
	check(not _hud.is_toast_visible())
	var sound_button := _hud.get_icon_button("sound")
	check_not_null(sound_button)
	check_eq(_hud.get_icon_kind("sound"), "sound")
	check_eq(_hud.get_icon_kind("reset_view"), "reset_view")
	check_eq(_hud.get_icon_kind("help"), "help")
	check(_hud.get_icon_button("settings") == null, "Einstellungsrad ist aus dem HUD entfernt")
	check_eq(_hud.get_icon_kind("pause"), "pause")
	check(not _hud._tower_buttons_box.visible, "im Leerzustand keine toten Upgrade-/Verkaufen-Knöpfe")
	# Rucksack startet kompakt geschlossen; das alte Bau-Dock ist dauerhaft ersetzt.
	check(not _hud.is_backpack_open())
	check(_hud.get_backpack_tab().visible)
	check(not _hud.get_backpack_panel().visible)
	check_eq(_hud.get_backpack_state(), "closed")
	for type in ["clone_trooper", "clone_heavy", "ahsoka", "anakin"]:
		check_not_null(_hud.get_card(type))
		check_not_null((_hud.get_card(type) as Node).get_parent())


func test_stat_setters_update_values() -> void:
	_hud.set_resources(345)
	_hud.set_lives(17)
	_hud.set_wave(3)
	_hud.set_enemies_remaining(9)
	_hud.set_towers(4)
	check_eq(_hud.get_credits_value(), "345")
	check_eq(_hud.get_lives_value(), "17")
	check_eq(_hud.get_wave_value(), "3 / 10")
	check_eq(_hud.get_enemies_value(), "9")
	check_eq(_hud.get_towers_value(), "4")


func test_sound_button_state_visual() -> void:
	var normal_color: Color = _hud.get_icon_color("sound")
	_hud.set_sound_muted(true)
	check(_hud.is_sound_muted())
	var muted_color: Color = _hud.get_icon_color("sound")
	check(muted_color.a < normal_color.a, "stummer Ton-Button ist blasser")
	check(muted_color != normal_color)
	_hud.set_sound_muted(false)
	check(not _hud.is_sound_muted())
	check_eq(_hud.get_icon_color("sound"), normal_color)


func test_wave_states_and_button_texts() -> void:
	var seen := [0]
	_hud.start_wave_pressed.connect(func() -> void: seen[0] += 1)
	_hud.get_wave_button().pressed.emit()
	check_eq(seen[0], 1)

	_hud.set_wave_ready(2, 8, "", -1)
	check(not _hud.get_wave_button().disabled)
	check_eq(_hud.get_wave_button().text, "Welle 2 starten")
	check_eq(_hud.get_wave_info_text(), "Nächste Welle: 8 Gegner")
	check_eq(_hud.get_wave_progress(), 0.0)

	_hud.set_wave_ready(2, 8, "Vorstoß", 12)
	check_eq(_hud.get_wave_info_text(), "Nächste: Vorstoß · Startbonus 12 Credits")
	_hud.set_wave_info("Autostart: Welle 2 beginnt in 2.4 s")
	check_eq(_hud.get_wave_info_text(), "Autostart: Welle 2 beginnt in 2.4 s")

	_hud.set_wave_running(2)
	check(_hud.get_wave_button().disabled)
	check_eq(_hud.get_wave_button().text, "Welle 2 läuft")
	_hud.update_wave_progress(3, 8, 0.375, "Vorstoß")
	check_eq(_hud.get_wave_info_text(), "Gegner erscheinen: 3 / 8 · Vorstoß")
	check_almost_eq(_hud.get_wave_progress(), 0.375)
	_hud.update_wave_progress(3, 8, 0.5, "")
	check_eq(_hud.get_wave_info_text(), "Gegner erscheinen: 3 / 8")
	check_eq(_hud.get_wave_progress(), 0.5)

	_hud.show_wave_stopped()
	check(_hud.get_wave_button().disabled)
	check_eq(_hud.get_wave_button().text, "Spiel beendet")
	check_eq(_hud.get_wave_info_text(), "Keine aktive Welle")
	check_eq(_hud.get_wave_progress(), 0.0)

	_hud.show_all_waves_done()
	check(_hud.get_wave_button().disabled)
	check_eq(_hud.get_wave_button().text, "Alle Wellen beendet")
	check_eq(_hud.get_wave_info_text(), "")


func test_speed_and_autostart_buttons_emit_signals_and_restyle() -> void:
	var speeds: Array = []
	var autos: Array = []
	_hud.speed_selected.connect(func(speed: int) -> void: speeds.append(speed))
	_hud.autostart_toggled.connect(func(enabled: bool) -> void: autos.append(enabled))
	for speed in [1, 2, 3, 4]:
		var button := _hud.get_speed_button(speed)
		check_not_null(button)
		check_eq(button.text, "%d×" % speed)
		button.pressed.emit()
	check_eq(speeds, [1, 2, 3, 4])
	_hud.set_speed(3)
	check_eq(_hud.get_speed(), 3)
	check_eq(_hud.get_speed_button(3).get_theme_color("font_color"), Color.WHITE)
	check(_hud.get_speed_button(1).get_theme_color("font_color") != Color.WHITE)

	_hud.get_autostart_button().pressed.emit()
	check_eq(autos, [true])
	_hud.set_autostart(true)
	check(_hud.is_autostart_on())
	check(_hud.get_autostart_button().get_theme_stylebox("normal") is GlassStyleBox)
	check_eq((_hud.get_autostart_button().get_theme_stylebox("normal") as GlassStyleBox).border_color, UIStyle.AUTO_ON_BORDER)
	check(has_text(_hud.get_autostart_button(), "Ein"))
	_hud.set_autostart(false)
	check(has_text(_hud.get_autostart_button(), "Aus"))
	check_eq((_hud.get_autostart_button().get_theme_stylebox("normal") as GlassStyleBox).border_color, UIStyle.SPEED_BORDER)


func test_build_cards_match_original_data() -> void:
	_hud.set_hotkey_labels({"clone_trooper": KEY_1, "clone_heavy": KEY_2, "ahsoka": KEY_3, "anakin": KEY_4})
	_hud.set_build_state(200, "", ["clone_trooper", "clone_heavy", "ahsoka", "anakin"])
	for type in ["clone_trooper", "clone_heavy", "ahsoka", "anakin"]:
		var card := _hud.get_card(type)
		var def := GameData.tower(type)
		check_not_null(card, "Einheitenkarte für %s muss existieren" % type)
		check_eq(card.custom_minimum_size, Vector2(HUD.BACKPACK_CARD_W, HUD.BACKPACK_CARD_H))
		check(has_text(card, str(def["name"])))
		check(has_text(card, "%d Credits" % int(def["cost"])))
		check(has_text(card, str(def["desc"])))
		check(has_text(card, "Bereit"))
		var portrait: UnitPortrait = _find_portrait(card)
		check_not_null(portrait, "%s hat ein eigenes Charakterporträt" % type)
		check_eq(portrait.unit_type, type)
	check(has_text(_hud.get_card("clone_trooper"), "1"))
	check(has_text(_hud.get_card("clone_heavy"), "2"))
	check(has_text(_hud.get_card("ahsoka"), "3"))
	check(has_text(_hud.get_card("anakin"), "4"))
	check(has_text(_hud, "RUCKSACK"))
	# Karten sind echte Buttons mit Turmname, Kosten und Beschreibung.
	var card_texts := collect_texts(_hud.get_card("clone_trooper"))
	check(card_texts.has("Klon-Soldat"))
	check(card_texts.has("60 Credits"))
	check(card_texts.has("Schnell, günstig, stark gegen Sturmtruppler."))
	var jedi_texts := collect_texts(_hud.get_card("ahsoka"))
	check(jedi_texts.has("Ahsoka Tano"))
	check(jedi_texts.has("120 Credits"))
	check(jedi_texts.has("Nahkampf mit zwei Lichtschwertern. Lichtschwertwurf per Skill Tree."))


func _find_portrait(node: Node) -> UnitPortrait:
	if node is UnitPortrait:
		return node as UnitPortrait
	for child in node.get_children():
		var found := _find_portrait(child)
		if found != null:
			return found
	return null


func test_build_state_selection_availability_and_events() -> void:
	_hud.set_hotkey_labels({"clone_trooper": KEY_1, "clone_heavy": KEY_2, "ahsoka": KEY_3, "anakin": KEY_4})
	var chosen: Array = []
	_hud.build_type_selected.connect(func(type: String) -> void: chosen.append(type))
	var available: Array[String] = ["clone_trooper"]
	_hud.set_build_state(200, "", available)
	check(not _hud.get_card("clone_trooper").disabled)
	check(not _hud.get_card("clone_heavy").disabled, "Gesperrte Karte bleibt für die Rückmeldung anklickbar")
	check_eq(_hud.get_card_affordability_text("clone_trooper"), "Bereit")
	check_eq(_hud.get_card_affordability_text("clone_heavy"), "Gesperrt")
	check_almost_eq(_hud.get_card("clone_heavy").modulate.a, 0.58)
	check(not _hud.is_card_selected("clone_trooper"))
	check(_hud.get_card("clone_heavy").get_meta("unavailable_tooltip", false))
	check(_hud.get_card("ahsoka").get_meta("unavailable_tooltip", false))
	check(not _hud.get_card("clone_trooper").get_meta("unavailable_tooltip", true))

	_hud.set_build_state(200, "clone_trooper", available)
	check(_hud.is_card_selected("clone_trooper"))
	check(not _hud.is_card_selected("clone_heavy"))
	check_eq(_hud.get_card_affordability_text("clone_trooper"), "Aktiv")
	check_eq((_hud.get_card("clone_trooper").get_theme_stylebox("normal") as GlassStyleBox).border_color, UIStyle.ACCENT)
	check(_hud.is_backpack_open(), "Auswahl öffnet den Rucksack und hält ihn sichtbar")
	check_eq(_hud.get_backpack_state(), "placing")

	_hud.set_build_state(55, "", available)
	check(not _hud.get_card("clone_trooper").disabled, "Zu teure Karte bleibt für die Fehlermeldung anklickbar")
	check_eq(_hud.get_card_affordability_text("clone_trooper"), "Fehlt 5")
	check_eq(_hud.get_card_affordability_text("clone_heavy"), "Gesperrt")
	check_almost_eq(_hud.get_card("clone_trooper").modulate.a, 1.0)
	check_eq(_hud.get_backpack_state(), "cancelled")
	_hud.set_build_state(55, "clone_trooper", available)
	check(not _hud.get_card("clone_trooper").disabled, "ausgewählte Karte bleibt aktiv")
	check_eq(_hud.get_card_affordability_text("clone_trooper"), "Aktiv")

	for type in ["clone_trooper", "clone_heavy", "ahsoka", "anakin"]:
		_hud.get_card(type).pressed.emit()
	check_eq(chosen, ["clone_trooper", "clone_heavy", "ahsoka", "anakin"])
	_hud.set_build_state(200, "", available)
	check_eq(_hud.get_card("clone_heavy").tooltip_text, "Klon-Schwerer bauen – nicht verfügbar")
	check_eq(_hud.get_card("clone_trooper").tooltip_text, "Klon-Soldat bauen – Taste 1")
	_hud.set_hotkey_labels({"clone_trooper": KEY_K, "clone_heavy": KEY_2, "ahsoka": KEY_3, "anakin": KEY_4})
	check_eq(_hud.get_card("clone_trooper").tooltip_text, "Klon-Soldat bauen – Taste K")
	check(has_text(_hud.get_card("clone_trooper"), "K"))


func test_tower_dock_info_and_enabled_state() -> void:
	_hud.show_tower_info("[b]Klon-Soldat[/b] · Basisausführung\nSchaden: 9", "Verkaufen (+36)", true)
	check(_hud.get_tower_info_text().contains("Klon-Soldat"))
	check(_hud._tower_buttons_box.visible, "Turmknöpfe erscheinen mit der Auswahl")
	check_eq(_hud._sell_button.text, "Verkaufen (+36)")
	check(not _hud._sell_button.disabled)
	check_almost_eq(_hud._sell_button.modulate.a, 1.0)
	check_eq(_hud._skill_button.text, "SKILL TREE")
	check(_hud._skill_button.disabled, "reiner Text-Aufruf ohne Skill-Kontext deaktiviert den Skill-Tree-Knopf")
	_hud.show_tower_info("x", "Verkaufen (+36)", false)
	check(_hud._sell_button.disabled)
	check_almost_eq(_hud._sell_button.modulate.a, 0.45)
	_hud.show_tower_idle()
	check_eq(_hud.get_tower_info_text(), HUD.TOWER_IDLE_TEXT)
	check(not _hud._tower_buttons_box.visible)
	check(_hud._sell_button.disabled)


func test_help_popup_toggles() -> void:
	var help_button := _hud.get_icon_button("help")
	check_not_null(help_button)
	check(not _hud.is_help_visible())
	help_button.pressed.emit()
	check(_hud.is_help_visible())
	check_eq(_hud.get_icon_kind("help"), "help")
	check(_hud.get_help_text().contains("Türme bauen:"))
	check(_hud.get_help_text().contains("Rucksack"))
	check(_hud.get_help_text().contains("Leertaste"))
	check(_hud.get_help_text().contains("Q"))
	help_button.pressed.emit()
	check(not _hud.is_help_visible())
	_hud.set_help_visible(true)
	check(_hud.is_help_visible())


func test_badges_boss_bar_and_toast() -> void:
	_hud.set_phase_badge("Bereit · Nächste Welle 1: Aufklärung")
	check(_hud.is_phase_badge_visible())
	check_eq(_hud.get_phase_badge_text(), "Bereit · Nächste Welle 1: Aufklärung")
	_hud.set_phase_badge("")
	check(not _hud.is_phase_badge_visible())

	_hud.set_pause_badge(true)
	check(_hud.is_pause_badge_visible())
	check_eq(_hud.get_pause_badge_text(), "Pausiert")
	_hud.set_pause_badge_text("Bestätigung offen")
	check_eq(_hud.get_pause_badge_text(), "Bestätigung offen")
	_hud.set_pause_badge(false)
	check(not _hud.is_pause_badge_visible())

	check(not _hud.is_boss_bar_visible())
	_hud.show_boss_bar("AT-AT · 3600 / 3600", 1.0)
	check(_hud.is_boss_bar_visible())
	check_eq(_hud._boss_title.text, "AT-AT · 3600 / 3600")
	check_almost_eq(_hud._boss_progress.progress, 1.0)
	_hud.update_boss_bar("AT-AT · 1800 / 3600", 0.5)
	check_eq(_hud._boss_title.text, "AT-AT · 1800 / 3600")
	check_almost_eq(_hud._boss_progress.progress, 0.5)
	_hud.hide_boss_bar()
	check(not _hud.is_boss_bar_visible())

	_hud.toast("Einstellungen übernommen.")
	check(_hud.is_toast_visible())
	check_eq(_hud.get_toast_text(), "Einstellungen übernommen.")


func test_end_overlay_texts_and_buttons() -> void:
	var new_games := [0]
	var menus := [0]
	_hud.new_game_pressed.connect(func() -> void: new_games[0] += 1)
	_hud.main_menu_pressed.connect(func() -> void: menus[0] += 1)
	_hud.show_end_overlay(false, 3, 0)
	check(_hud.is_end_overlay_visible())
	check_eq(_hud.get_end_title(), "Echo Base gefallen")
	check_eq(_hud.get_end_text(), "Die imperiale Armee hat den Eingang gestürmt. Du hast Welle 3 von 10 erreicht.")
	check_eq(_hud.get_end_primary_button().text, "Neue Schlacht")
	check_eq(_hud.get_end_menu_button().text, "Hauptmenü")
	_hud.get_end_primary_button().pressed.emit()
	_hud.get_end_menu_button().pressed.emit()
	check_eq(new_games[0], 1)
	check_eq(menus[0], 1)

	_hud.show_end_overlay(true, 10, 14)
	check_eq(_hud.get_end_title(), "Echo Base hält!")
	check_eq(_hud.get_end_text(), "Der AT-AT liegt im Schnee. Die Schlacht von Hoth ist gewonnen – 10 von 10 Wellen abgewehrt, 14 Leben übrig.")
	_hud.hide_end_overlay()
	check(not _hud.is_end_overlay_visible())


func test_play_enter_and_hide_immediately() -> void:
	_hud.visible = false
	_hud.set_help_visible(true)
	_hud.set_pause_badge(true)
	_hud.set_phase_badge("Bereit")
	_hud.show_end_overlay(false, 1, 0)
	_hud.toast("Test")
	_hud.play_enter()
	check(_hud.visible)
	_hud.hide_immediately()
	check(not _hud.visible)
	check(not _hud.is_help_visible())
	check(not _hud.is_pause_badge_visible())
	check(not _hud.is_phase_badge_visible())
	check(not _hud.is_end_overlay_visible())
	check(not _hud.is_toast_visible())


func test_font_sizes_follow_gui_scale() -> void:
	# Einheitenkarte: Name 13 px, Kosten 14 px, Beschreibung 12 px, Tastenkapsel/Status 11 px.
	var card_sizes: Array = []
	_label_sizes(_hud.get_card("clone_trooper"), card_sizes)
	check(card_sizes.has(13), "Kartenname 13 px")
	check(card_sizes.has(14), "Kosten 14 px")
	check(card_sizes.has(12), "Beschreibung 12 px")
	check(card_sizes.has(11), "Tastenkapsel und Status 11 px")
	check(not card_sizes.has(10), "keine Schrift unter 11 px")
	var stats_sizes: Array = []
	_label_sizes(_hud._credits_value.get_parent().get_parent().get_parent(), stats_sizes)
	check(stats_sizes.has(11), "Stat-Beschriftung 11 px")
	check(stats_sizes.has(20), "Stat-Wert 20 px")
	var wave_sizes: Array = []
	_label_sizes(_hud._wave_dock, wave_sizes)
	check(wave_sizes.has(15), "Wellenbutton 15 px")
	check(wave_sizes.has(12), "Welleninfo 12 px")
	check(wave_sizes.has(11), "Tempo-Beschriftung 11 px")
	check(wave_sizes.has(17), "Wellenname 17 px")


func test_modal_overlay_state_suppresses_and_restores_tooltips() -> void:
	check(not _hud.is_modal_overlay_active())
	var card: Button = _hud.get_card("ahsoka")
	check(card.tooltip_text.contains("Taste"), "Tooltip initial gesetzt")
	check(_hud._wave_button.tooltip_text.contains("Leertaste"))
	_hud.set_modal_overlay(true)
	check(_hud.is_modal_overlay_active())
	check_eq(card.tooltip_text, "", "Karte ohne Tooltip bei modalem Overlay")
	check_eq(_hud._wave_button.tooltip_text, "", "Wellenknopf ohne Tooltip bei modalem Overlay")
	_hud.set_show_tooltips(false)
	_hud.set_modal_overlay(false)
	check_eq(card.tooltip_text, "", "deaktivierte Tooltips bleiben aus")
	check_eq(_hud._wave_button.tooltip_text, "")
	_hud.set_show_tooltips(true)
	check(card.tooltip_text.contains("Taste"), "Tooltip nach Schließen wiederhergestellt")
	check(_hud._wave_button.tooltip_text.contains("Leertaste"))
	# Doppelte Zustandswechsel bleiben idempotent.
	_hud.set_modal_overlay(true)
	_hud.set_modal_overlay(true)
	check_eq(card.tooltip_text, "")
	_hud.set_modal_overlay(false)
	check(card.tooltip_text.contains("Taste"))
