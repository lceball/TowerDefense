extends TestCase
## Tests für das Einstellungsfenster (Tabs, Entwurf, Vorschau, Tastenaufnahme, Zurückfragen).

const TEST_FILE := "user://test_settings_panel.cfg"

var _panel: SettingsPanel
var _settings: GameSettings


func before_each() -> void:
	if FileAccess.file_exists(TEST_FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_FILE))
	_settings = GameSettings.new()
	_settings.storage_path = TEST_FILE
	_settings.data = GameSettings.defaults()
	_panel = SettingsPanel.new()
	root.add_child(_panel)


func after_each() -> void:
	if _panel != null:
		root.remove_child(_panel)
		_panel.free()
	var cleanup := GameSettings.new()
	cleanup.apply_sound_preview(GameSettings.defaults()["sound"])
	GameSettings.release_actions()
	Engine.max_fps = 0
	if FileAccess.file_exists(TEST_FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_FILE))


func _select_option(key: String, index: int) -> void:
	var select := _panel.get_select(key)
	select.select(index)
	select.item_selected.emit(index)


func test_open_from_menu_shows_graphics_and_context() -> void:
	check(not _panel.is_open())
	_panel.open(_settings, true, false)
	check(_panel.is_open())
	check_eq(_panel.get_context_text(), "Hauptmenü")
	check_eq(_panel.get_active_tab(), "graphics")
	check(_panel.is_pane_visible("graphics"))
	check(not _panel.is_pane_visible("sound"))
	check(not _panel.is_return_box_visible())
	check(has_text(_panel, "Einstellungen"))
	check(has_text(_panel, "Standardwerte"))
	check(has_text(_panel, "Abbrechen"))
	check(has_text(_panel, "Übernehmen"))
	check_eq(_panel.get_notice_text(), "")
	# Originalwerte in den Auswahlfeldern.
	check_eq(_panel.get_select("resolution").selected, 1, "1360 x 860 ist Standard")
	check_eq(_panel.get_select("display_mode").selected, 0)
	check_eq(_panel.get_select("quality").selected, 0)
	check_eq(_panel.get_select("fps_limit").selected, 0)
	check_eq(_panel.get_select("snow").selected, 2, "Schneefall Normal")
	var labels: Array = []
	for i in _panel.get_select("resolution").item_count:
		labels.append(_panel.get_select("resolution").get_item_text(i))
	check_eq(labels, ["1280 × 720", "1360 × 860", "1440 × 900", "1600 × 900", "1920 × 1080", "2560 × 1440"])
	check_eq(_panel.get_select("fps_limit").get_item_text(3), "30 fps")


func test_open_in_game_shows_pause_context_and_return_box() -> void:
	_panel.open(_settings, false, true)
	check_eq(_panel.get_context_text(), "Laufende Schlacht · pausiert")
	check(_panel.is_return_box_visible())
	check(has_text(_panel, "Aktuelle Schlacht verlassen"))
	check(has_text(_panel, "Zurück zum Hauptmenü"))


func test_tabs_switch_content() -> void:
	_panel.open(_settings, true, false)
	var seen_tabs: Array = []
	for tab in SettingsPanel.TABS:
		var id := str(tab["id"])
		var button := _panel.get_tab_button(id)
		check_not_null(button)
		button.pressed.emit()
		seen_tabs.append(_panel.get_active_tab())
		check(_panel.is_pane_visible(id))
		check(has_text(_panel, str(tab["label"])))
	check_eq(seen_tabs, ["graphics", "sound", "keys", "gameplay"])
	_panel.select_tab("graphics")
	check(_panel.is_pane_visible("graphics"))
	check(not _panel.is_pane_visible("keys"))


func test_graphics_selection_marks_dirty_and_apply_emits_draft() -> void:
	_panel.open(_settings, true, false)
	var applied: Array = []
	_panel.applied.connect(func(next: Dictionary) -> void: applied.append(next))
	_select_option("snow", 0)
	_select_option("quality", 2)
	_select_option("fps_limit", 3)
	_select_option("display_mode", 2)
	check_eq(_panel.get_draft()["graphics"]["snow"], "off")
	check_eq(_panel.get_draft()["graphics"]["quality"], "low")
	check_eq(_panel.get_draft()["graphics"]["fps_limit"], 30)
	check_eq(_panel.get_draft()["graphics"]["display_mode"], "full")
	check_eq(_panel.get_notice_text(), GameSettings.MSG_NOTICE_DIRTY)
	_panel.press_apply()
	check_eq(applied.size(), 1)
	check_eq(applied[0]["graphics"]["snow"], "off")
	check_eq(applied[0]["graphics"]["quality"], "low")
	check_eq(_settings.data["graphics"]["snow"], "normal", "Panel ändert die gespeicherten Werte nicht selbst")


func test_sound_sliders_and_mute_preview_live() -> void:
	var master := AudioServer.get_bus_index("Master")
	var music := AudioServer.get_bus_index("Music")
	_panel.open(_settings, false, true)
	var cancelled: Array = [0]
	_panel.cancelled.connect(func() -> void: cancelled[0] += 1)
	_panel.get_tab_button("sound").pressed.emit()
	check_eq(_panel.get_active_tab(), "sound")
	check_eq(_panel.get_slider_value_text("master"), "80 %")
	check_eq(_panel.get_slider_value_text("music"), "45 %")
	check_eq(_panel.get_slider_value_text("effects"), "80 %")
	var slider := _panel.get_slider("master")
	check_eq(slider.min_value, 0.0)
	check_eq(slider.max_value, 100.0)
	check_eq(slider.custom_minimum_size.x, 200.0)
	slider.value = 30.0
	check_eq(_panel.get_slider_value_text("master"), "30 %")
	check_eq(_panel.get_draft()["sound"]["master"], 30)
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(master)), 0.30, 0.02, "Vorschau wirkt sofort")
	check_eq(_panel.get_notice_text(), GameSettings.MSG_NOTICE_DIRTY)
	_panel.get_slider("music").value = 10.0
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(music)), 0.10, 0.02)
	var mute_switch := _panel.get_switch("mute")
	check_not_null(mute_switch)
	check(not mute_switch.is_pressed())
	mute_switch.toggle()
	check(mute_switch.is_pressed())
	check_eq(_panel.get_draft()["sound"]["mute"], true)
	check(AudioServer.is_bus_mute(master), "Stummschaltung wirkt sofort zur Vorschau")
	_panel.press_cancel()
	check_eq(cancelled[0], 1)
	check_eq(_panel.get_draft()["sound"]["master"], 30, "Entwurf bleibt bis zum Schließen erhalten")


func test_reset_loads_original_defaults_and_reapplies_sound_preview() -> void:
	_panel.open(_settings, true, false)
	_select_option("snow", 0)
	_panel.get_tab_button("sound").pressed.emit()
	_panel.get_slider("master").value = 25.0
	_panel.get_switch("mute").toggle()
	_panel.press_reset()
	check_eq(_panel.get_draft()["graphics"]["snow"], "normal")
	check_eq(_panel.get_draft()["sound"]["master"], 80)
	check_eq(_panel.get_draft()["sound"]["mute"], false)
	check_eq(_panel.get_select("snow").selected, 2)
	check_eq(_panel.get_slider_value_text("master"), "80 %")
	check(not _panel.get_switch("mute").is_pressed())
	check_eq(_panel.get_notice_text(), GameSettings.MSG_NOTICE_DEFAULTS)
	var master := AudioServer.get_bus_index("Master")
	check(not AudioServer.is_bus_mute(master))
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(master)), 0.80, 0.02)


func test_gameplay_controls_and_auto_start_default() -> void:
	_panel.open(_settings, true, false)
	_panel.get_tab_button("gameplay").pressed.emit()
	check_eq(_panel.get_active_tab(), "gameplay")
	var sensitivity := _panel.get_slider("camera_sensitivity")
	check_eq(sensitivity.min_value, 40.0)
	check_eq(sensitivity.max_value, 180.0)
	check_eq(sensitivity.step, 5.0)
	check_eq(_panel.get_slider_value_text("camera_sensitivity"), "100 %")
	sensitivity.value = 140.0
	check_eq(_panel.get_slider_value_text("camera_sensitivity"), "140 %")
	check_eq(_panel.get_draft()["gameplay"]["camera_sensitivity"], 140)
	var inertia := _panel.get_switch("camera_inertia")
	var auto_start := _panel.get_switch("auto_start_new")
	var pause_blur := _panel.get_switch("pause_on_blur")
	var show_hp := _panel.get_switch("show_all_hp")
	check(inertia.is_pressed())
	check(not auto_start.is_pressed())
	check(pause_blur.is_pressed())
	check(not show_hp.is_pressed())
	auto_start.toggle()
	show_hp.toggle()
	inertia.toggle()
	check_eq(_panel.get_draft()["gameplay"]["auto_start_new"], true)
	check_eq(_panel.get_draft()["gameplay"]["show_all_hp"], true)
	check_eq(_panel.get_draft()["gameplay"]["camera_inertia"], false)
	check_eq(_panel.get_draft()["gameplay"]["pause_on_blur"], true)
	check(has_text(_panel, "Kamera-Empfindlichkeit"))
	check(has_text(_panel, "Autostart für neue Partien"))
	check(has_text(_panel, "Lebensbalken immer anzeigen"))


func test_key_list_has_all_sixteen_actions_with_labels() -> void:
	_panel.open(_settings, true, false)
	_panel.select_tab("keys")
	var expected := {
		"clone_trooper": "1", "clone_heavy": "2", "ahsoka": "3", "anakin": "4", "upgrade": "U", "wave": "Leertaste",
		"auto_start": "A", "speed_up": "+", "speed_down": "-", "sound": "M",
		"rotate_left": "Q", "rotate_right": "E", "tilt_up": "R", "tilt_down": "F",
		"reset_view": "0", "settings": "P",
	}
	for action in GameSettings.ACTIONS:
		var id := str(action["id"])
		var button := _panel.get_key_button(id)
		check_not_null(button, "Tastenfeld für %s" % id)
		check_eq(button.text, str(expected[id]))
		check(button.custom_minimum_size.x >= 112.0, "Tastenfeld mindestens 112 px breit")
	check_eq(GameSettings.ACTIONS.size(), 16, "vier Bautasten + zwölf weitere Aktionen")
	check(has_text(_panel, "Klon-Soldat bauen"))
	check(has_text(_panel, "Klon-Schwerer bauen"))
	check(has_text(_panel, "Ahsoka bauen"))
	check(has_text(_panel, "Anakin bauen"))
	check(has_text(_panel, "Kamera nach oben kippen"))
	check(has_text(_panel, "Standardbelegung wiederherstellen"))
	check_eq(_panel.get_conflict_text(), "")


func test_key_capture_rebinds_and_checks_conflicts() -> void:
	_panel.open(_settings, true, false)
	_panel.select_tab("keys")
	_panel.start_key_capture("clone_trooper")
	check_eq(_panel.get_capturing_action(), "clone_trooper")
	check_eq(_panel.get_key_button("clone_trooper").text, "Taste drücken…")
	_panel.press_key_for_capture(KEY_K)
	check_eq(_panel.get_capturing_action(), "")
	check_eq(_panel.get_draft()["keys"]["clone_trooper"], KEY_K)
	check_eq(_panel.get_key_button("clone_trooper").text, "K")
	check_eq(_panel.get_notice_text(), GameSettings.MSG_NOTICE_DIRTY)

	# Konflikt: U gehört bereits zu "Turm verbessern".
	_panel.start_key_capture("clone_heavy")
	_panel.press_key_for_capture(KEY_U)
	check_eq(_panel.get_capturing_action(), "clone_heavy", "bei Konflikt bleibt die Aufnahme aktiv")
	check_eq(_panel.get_conflict_text(), "„U“ ist bereits für „Turm verbessern“ belegt. Bitte eine andere Taste wählen oder Esc zum Abbrechen.")
	check_eq(_panel.get_draft()["keys"]["clone_heavy"], KEY_2)
	# Esc bricht die Aufnahme ab.
	_panel.press_key_for_capture(KEY_ESCAPE)
	check_eq(_panel.get_capturing_action(), "")
	check_eq(_panel.get_conflict_text(), "")
	check_eq(_panel.get_key_button("clone_heavy").text, "2")

	# Ungeeignete Taste (Modifikator).
	_panel.start_key_capture("upgrade")
	_panel.press_key_for_capture(KEY_SHIFT)
	check_eq(_panel.get_capturing_action(), "upgrade")
	check_eq(_panel.get_conflict_text(), GameSettings.MSG_UNSUITABLE)
	check_eq(_panel.get_draft()["keys"]["upgrade"], KEY_U)
	_panel.cancel_key_capture()

	# Neue Taste für eine andere Aktion darf die alte Taste übernehmen.
	_panel.start_key_capture("upgrade")
	_panel.press_key_for_capture(KEY_1)
	check_eq(_panel.get_draft()["keys"]["upgrade"], KEY_1)
	check_eq(_panel.get_conflict_text(), "")


func test_keys_reset_restores_original_bindings() -> void:
	_panel.open(_settings, true, false)
	_panel.select_tab("keys")
	_panel.start_key_capture("wave")
	_panel.press_key_for_capture(KEY_W)
	check_eq(_panel.get_draft()["keys"]["wave"], KEY_W)
	_panel.start_key_capture("clone_trooper")
	_panel.press_key_for_capture(KEY_W)
	check_eq(_panel.get_capturing_action(), "clone_trooper", "W ist jetzt von Welle belegt")
	_panel.cancel_key_capture()
	_panel.press_reset_keys()
	check_eq(_panel.get_draft()["keys"]["wave"], KEY_SPACE)
	check_eq(_panel.get_draft()["keys"]["clone_trooper"], KEY_1)
	check_eq(_panel.get_key_button("wave").text, "Leertaste")
	check_eq(_panel.get_conflict_text(), "")


func test_escape_cancels_settings_when_not_capturing() -> void:
	_panel.open(_settings, true, false)
	var cancelled: Array = [0]
	_panel.cancelled.connect(func() -> void: cancelled[0] += 1)
	_panel.press_key_for_capture(KEY_ESCAPE)
	check_eq(cancelled[0], 1)


func test_return_to_menu_requires_confirmation() -> void:
	_panel.open(_settings, false, true)
	var returned: Array = [0]
	_panel.return_to_menu_requested.connect(func() -> void: returned[0] += 1)
	_panel.get_tab_button("gameplay").pressed.emit()
	_panel.press_return_to_menu()
	var confirm := _panel.get_confirm()
	check(confirm.is_open())
	check_eq(returned[0], 0, "ohne Bestätigung passiert nichts")
	confirm.press_cancel()
	check(not confirm.is_open())
	check(_panel.is_open())
	check_eq(returned[0], 0)
	_panel.press_return_to_menu()
	check(confirm.is_open())
	confirm.press_ok()
	check(not confirm.is_open())
	check_eq(returned[0], 1)
	check(_panel.get_draft()["gameplay"]["auto_start_new"] == false, "Zurückfragen verändert den Entwurf nicht")


func test_close_resets_panel_state() -> void:
	_panel.open(_settings, false, true)
	_panel.start_key_capture("clone_trooper")
	_panel.close()
	check(not _panel.is_open())
	check_eq(_panel.get_capturing_action(), "")
	check(not _panel.get_confirm().is_open())


func test_settings_fit_window_size() -> void:
	_panel.open(_settings, true, false)
	var panel_min: Vector2 = _panel._panel.custom_minimum_size
	var view: Vector2 = root.get_viewport().get_visible_rect().size
	check(panel_min.x <= 980.0, "Panel höchstens 980 px breit")
	check(panel_min.y <= 820.0, "Panel höchstens 820 px hoch")
	check(panel_min.x <= view.x - 36.0 + 0.5, "Panel passt mit 18 px Rand ins Fenster")
	check(panel_min.y <= view.y - 36.0 + 0.5, "Panel passt mit 18 px Rand ins Fenster")
