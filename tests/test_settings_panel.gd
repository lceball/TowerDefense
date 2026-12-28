extends TestCase
## Tests für das Einstellungsfenster (8 Tabs, Entwurf, Live-Vorschau, Tastenaufnahme,
## Anzeige-Reset, Zurückfragen).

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


func _select_value(key: String, value: Variant) -> void:
	var select := _panel.get_select(key)
	var values: Array = select.get_meta("values")
	_select_option(key, values.find(value))


func _selected_value(key: String) -> Variant:
	var select := _panel.get_select(key)
	var values: Array = select.get_meta("values")
	return values[select.selected]


func _expected_resolution_labels() -> Array:
	var labels: Array = []
	for res in GameSettings.available_resolutions():
		var size := GameSettings.resolution_size(res)
		labels.append("%d × %d" % [size.x, size.y])
	return labels


func test_open_from_menu_shows_graphics_and_context() -> void:
	check(not _panel.is_open())
	_panel.open(_settings, true, false)
	check(_panel.is_open())
	check_eq(_panel.get_context_text(), "Hauptmenü")
	check_eq(_panel.get_active_tab(), "display")
	check(_panel.is_pane_visible("display"))
	check(not _panel.is_pane_visible("sound"))
	check(not _panel.is_return_box_visible())
	check(has_text(_panel, "Einstellungen"))
	check(has_text(_panel, "Standardwerte"))
	check(has_text(_panel, "Abbrechen"))
	check(has_text(_panel, "Übernehmen"))
	check_eq(_panel.get_notice_text(), "")
	# Standardwerte in den Auswahlfeldern.
	check_eq(_selected_value("resolution"), "1360x860", "1360 x 860 ist Standard")
	check_eq(_selected_value("display_mode"), "window")
	check_eq(_selected_value("quality"), "high")
	check_eq(_selected_value("fps_limit"), 0)
	check_eq(_selected_value("snow"), "normal", "Schneefall Normal")
	var labels: Array = []
	for i in _panel.get_select("resolution").item_count:
		labels.append(_panel.get_select("resolution").get_item_text(i))
	check_eq(labels, _expected_resolution_labels(), "Auflösungsliste folgt den angebotenen Modi")
	var fps := _panel.get_select("fps_limit")
	var fps_labels: Array = []
	for i in fps.item_count:
		fps_labels.append(fps.get_item_text(i))
	check_eq(fps_labels, ["Unbegrenzt", "30 fps", "60 fps", "90 fps", "120 fps", "144 fps", "165 fps", "240 fps"])


func test_open_in_game_shows_pause_context_and_return_box() -> void:
	_panel.open(_settings, false, true)
	check_eq(_panel.get_context_text(), "Laufende Schlacht · pausiert")
	check(_panel.is_return_box_visible())
	check(has_text(_panel, "Aktuelle Schlacht verlassen"))
	check(has_text(_panel, "Zurück zum Hauptmenü"))


func test_tabs_switch_content() -> void:
	_panel.open(_settings, true, false)
	check_eq(SettingsPanel.TABS.size(), 8, "acht Kategorien")
	var seen_tabs: Array = []
	for tab in SettingsPanel.TABS:
		var id := str(tab["id"])
		var button := _panel.get_tab_button(id)
		check_not_null(button)
		button.pressed.emit()
		seen_tabs.append(_panel.get_active_tab())
		check(_panel.is_pane_visible(id))
		check(has_text(_panel, str(tab["label"])))
	check_eq(seen_tabs, ["display", "quality", "advanced", "sound", "keys", "camera", "gameplay", "a11y"])
	_panel.select_tab("display")
	check(_panel.is_pane_visible("display"))
	check(not _panel.is_pane_visible("keys"))


func test_graphics_selection_marks_dirty_and_apply_emits_draft() -> void:
	_panel.open(_settings, true, false)
	var applied: Array = []
	var previews: Array = []
	_panel.applied.connect(func(next: Dictionary) -> void: applied.append(next))
	_panel.preview_changed.connect(func(next: Dictionary) -> void: previews.append(next))
	_select_value("quality", "medium")
	check_eq(_panel.get_draft()["graphics"]["quality"], "medium")
	check_eq(_panel.get_draft()["graphics"]["scaling"], 0.85, "Profil Mittel setzt die 3D-Auflösung")
	check_eq(_panel.get_draft()["graphics"]["shadows"], "medium")
	_select_value("snow", "off")
	_select_value("fps_limit", 90)
	_select_value("display_mode", "full")
	check_eq(_panel.get_draft()["graphics"]["snow"], "off")
	check_eq(_panel.get_draft()["graphics"]["quality"], "custom", "abweichende Einzeloption -> Benutzerdefiniert")
	check_eq(_selected_value("quality"), "custom", "Auswahlfeld zeigt Benutzerdefiniert")
	check_eq(_panel.get_draft()["graphics"]["fps_limit"], 90)
	check_eq(_panel.get_draft()["graphics"]["display_mode"], "full")
	check_eq(_panel.get_notice_text(), GameSettings.MSG_NOTICE_DIRTY)
	check(previews.size() >= 4, "jede Änderung sendet eine Live-Vorschau")
	check_eq(previews[previews.size() - 1]["graphics"]["display_mode"], "full")
	_panel.press_apply()
	check_eq(applied.size(), 1)
	check_eq(applied[0]["graphics"]["snow"], "off")
	check_eq(applied[0]["graphics"]["quality"], "custom")
	check_eq(applied[0]["graphics"]["fps_limit"], 90)
	check_eq(_settings.data["graphics"]["snow"], "normal", "Panel ändert die gespeicherten Werte nicht selbst")
	check_eq(_settings.data["graphics"]["fps_limit"], 0, "Panel speichert nichts selbst")


func test_quality_presets_sync_all_controls_and_hint() -> void:
	_panel.open(_settings, true, false)
	_select_value("quality", "low")
	var draft: Dictionary = _panel.get_draft()["graphics"]
	check_eq(draft["aa"], "off")
	check_eq(draft["scaling"], 0.67)
	check_eq(draft["shadows"], "low")
	check_eq(draft["particles"], "low")
	check_eq(draft["snow"], "low")
	check_eq(draft["decor"], "low")
	check_eq(_selected_value("aa"), "off", "Auswahlfeld Kantenglättung folgt dem Profil")
	check_eq(_selected_value("scaling"), 0.67)
	check_eq(_selected_value("shadows"), "low")
	check_eq(_selected_value("glow"), true)
	check_eq(_selected_value("ssao"), "off")
	check_eq(_selected_value("texture_filter"), "trilinear")
	check_eq(_selected_value("particles"), "low")
	check_eq(_selected_value("snow"), "low")
	check_eq(_selected_value("decor"), "low")
	check_eq(_panel.get_switch("debanding").is_pressed(), false)
	check_eq(_selected_value("height_fog"), "off")
	check_eq(_selected_value("ssr"), "off")
	check_eq(_selected_value("tonemap"), "aces")
	check(_panel.get_quality_hint_text().begins_with("Niedrig"), "Hinweis erklärt die Stufe")
	_select_value("quality", "ultra")
	draft = _panel.get_draft()["graphics"]
	check_eq(draft["aa"], "msaa4")
	check_eq(draft["scaling"], 1.25)
	check_eq(draft["shadows"], "ultra")
	check_eq(draft["ssao"], "high")
	check_eq(draft["texture_filter"], "aniso")
	check_eq(draft["fog"], "high")
	check_eq(draft["particles"], "ultra")
	check_eq(draft["snow"], "high")
	check_eq(draft["debanding"], true)
	check_eq(draft["height_fog"], "high")
	check_eq(draft["ssr"], "high")
	check_eq(draft["tonemap"], "aces")
	check_eq(_panel.get_switch("debanding").is_pressed(), true)
	check_eq(_selected_value("height_fog"), "high")
	check_eq(_selected_value("ssr"), "high")
	check(_panel.get_quality_hint_text().begins_with("Ultra"))
	check_eq(_selected_value("quality"), "ultra")
	_select_value("quality", "high")
	check_eq(_panel.get_draft()["graphics"]["debanding"], true)
	check_eq(_panel.get_draft()["graphics"]["height_fog"], "low")
	check_eq(_panel.get_draft()["graphics"]["ssr"], "low")
	_select_value("quality", "ultra")
	# Einzeländerung -> Benutzerdefiniert, Hinweis wechselt.
	_select_value("fog", "low")
	check_eq(_panel.get_draft()["graphics"]["quality"], "custom")
	check(_panel.get_quality_hint_text().begins_with("Benutzerdefiniert"))
	_select_value("quality", "very_low")
	draft = _panel.get_draft()["graphics"]
	check_eq(draft["aa"], "off")
	check_eq(draft["scaling"], 0.5)
	check_eq(draft["shadows"], "off")
	check_eq(draft["glow"], false)
	check_eq(draft["fog"], "low")
	check_eq(draft["texture_filter"], "bilinear")
	check_eq(_selected_value("glow"), false)


func test_advanced_graphics_controls_change_draft() -> void:
	_panel.open(_settings, true, false)
	_panel.select_tab("advanced")
	_select_value("fog", "off")
	_select_value("texture_filter", "aniso")
	_select_value("aniso", "16x")
	_select_value("particles", "low")
	_select_value("env_detail", "medium")
	_select_value("decor", "ultra")
	_select_value("tonemap", "agx")
	_select_value("height_fog", "medium")
	_select_value("ssr", "medium")
	_panel.get_switch("debanding").toggle()
	var draft: Dictionary = _panel.get_draft()["graphics"]
	check_eq(draft["fog"], "off")
	check_eq(draft["texture_filter"], "aniso")
	check_eq(draft["aniso"], "16x")
	check_eq(draft["particles"], "low")
	check_eq(draft["env_detail"], "medium")
	check_eq(draft["decor"], "ultra")
	check_eq(draft["tonemap"], "agx")
	check_eq(draft["height_fog"], "medium")
	check_eq(draft["ssr"], "medium")
	check_eq(draft["debanding"], false)
	check_eq(draft["quality"], "custom")
	check(has_text(_panel, "SSIL"), "nicht verwendete Effekte werden erklärt, nicht als Option angeboten")
	check(has_text(_panel, "LOD"), "LOD wird als nicht implementiert dokumentiert")
	check_eq(_panel.get_select("aniso").get_item_text(3), "16× (Neustart)", "Neustart-Kennzeichnung bei Anisotropie")
	check(_panel.get_select("aniso").get_item_text(0).contains("Neustart"))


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
	check_eq(_panel.get_slider_value_text("ambience"), "70 %")
	check_eq(_panel.get_slider_value_text("weapons"), "80 %")
	check_eq(_panel.get_slider_value_text("explosions"), "85 %")
	check_eq(_panel.get_slider_value_text("units"), "80 %")
	check_eq(_panel.get_slider_value_text("enemies"), "75 %")
	check_eq(_panel.get_slider_value_text("ui"), "70 %")
	check_not_null(_panel.get_switch("mute_music"))
	check_not_null(_panel.get_switch("mute_ambience"))
	check_not_null(_panel.get_sound_test_button())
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
	var ambience := AudioServer.get_bus_index("Ambience")
	var weapons := AudioServer.get_bus_index("Weapons")
	var ui := AudioServer.get_bus_index("UI")
	_panel.get_slider("ambience").value = 40.0
	_panel.get_slider("weapons").value = 55.0
	_panel.get_slider("ui").value = 25.0
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(ambience)), 0.40, 0.02, "Umgebungsregler steuert den Ambience-Bus")
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(weapons)), 0.55, 0.02, "Waffenregler steuert den Weapons-Bus")
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(ui)), 0.25, 0.02, "UI-Regler steuert den UI-Bus")
	var mute_music := _panel.get_switch("mute_music")
	mute_music.toggle()
	check(AudioServer.is_bus_mute(music), "Musik lässt sich separat stummschalten")
	check(not AudioServer.is_bus_mute(master) and not AudioServer.is_bus_mute(ambience), "übrige Busse bleiben hörbar")
	_panel.get_switch("mute_ambience").toggle()
	check(AudioServer.is_bus_mute(ambience), "Umgebung lässt sich separat stummschalten")
	check(not AudioServer.is_bus_mute(ui), "UI bleibt von der Umgebungs-Stummschaltung unberührt")
	# Testton-Knopf zieht den Entwurf nach und ist an den Test-Sound gekoppelt (ohne Manager No-op).
	_panel.get_sound_test_button().pressed.emit()
	check_eq(_panel.get_draft()["sound"]["ui"], 25)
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
	_select_value("quality", "low")
	_select_value("snow", "off")
	_panel.get_tab_button("sound").pressed.emit()
	_panel.get_slider("master").value = 25.0
	_panel.get_switch("mute").toggle()
	_panel.get_switch("mute_music").toggle()
	_panel.get_switch("mute_ambience").toggle()
	var previews: Array = []
	_panel.preview_changed.connect(func(next: Dictionary) -> void: previews.append(next))
	_panel.press_reset()
	check_eq(_panel.get_draft()["graphics"]["snow"], "normal")
	check_eq(_panel.get_draft()["graphics"]["quality"], "high")
	check_eq(_panel.get_draft()["graphics"]["shadows"], "high")
	check_eq(_panel.get_draft()["sound"]["master"], 80)
	check_eq(_panel.get_draft()["sound"]["mute"], false)
	check_eq(_selected_value("snow"), "normal")
	check_eq(_selected_value("quality"), "high")
	check_eq(_panel.get_slider_value_text("master"), "80 %")
	check(not _panel.get_switch("mute").is_pressed())
	check(not _panel.get_switch("mute_music").is_pressed())
	check(not _panel.get_switch("mute_ambience").is_pressed())
	check_eq(_panel.get_notice_text(), GameSettings.MSG_NOTICE_DEFAULTS)
	check(previews.size() >= 1, "Zurücksetzen zeigt die Standardwerte sofort als Vorschau")
	var master := AudioServer.get_bus_index("Master")
	check(not AudioServer.is_bus_mute(master))
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(master)), 0.80, 0.02)
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")))
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Ambience")))


func test_display_reset_restores_display_defaults_in_draft() -> void:
	_panel.open(_settings, true, false)
	_select_value("display_mode", "full")
	_select_value("fps_limit", 60)
	_panel.get_switch("vsync").toggle()
	check(not _panel.get_switch("vsync").is_pressed())
	var reset_button := _panel.get_display_reset_button()
	check_not_null(reset_button)
	reset_button.pressed.emit()
	var draft: Dictionary = _panel.get_draft()["graphics"]
	check_eq(draft["resolution"], "1360x860")
	check_eq(draft["display_mode"], "window")
	check_eq(draft["fps_limit"], 0)
	check_eq(draft["vsync"], true)
	check(_panel.get_switch("vsync").is_pressed(), "Schalter zeigt wieder V-Sync an")
	check_eq(_selected_value("fps_limit"), 0)
	check_eq(_selected_value("display_mode"), "window")
	# Andere Grafikwerte bleiben beim Anzeige-Reset unangetastet.
	_select_value("shadows", "low")
	reset_button.pressed.emit()
	check_eq(_panel.get_draft()["graphics"]["shadows"], "low")


func test_camera_controls_and_defaults() -> void:
	_panel.open(_settings, true, false)
	_panel.get_tab_button("camera").pressed.emit()
	check_eq(_panel.get_active_tab(), "camera")
	var sensitivity := _panel.get_slider("sensitivity")
	check_eq(sensitivity.min_value, 40.0)
	check_eq(sensitivity.max_value, 180.0)
	check_eq(sensitivity.step, 5.0)
	check_eq(_panel.get_slider_value_text("sensitivity"), "100 %")
	sensitivity.value = 140.0
	check_eq(_panel.get_slider_value_text("sensitivity"), "140 %")
	check_eq(_panel.get_draft()["camera"]["sensitivity"], 140)
	var rotate_speed := _panel.get_slider("rotate_speed")
	check_eq(rotate_speed.min_value, 50.0)
	check_eq(rotate_speed.max_value, 200.0)
	check_eq(_panel.get_slider_value_text("rotate_speed"), "100 %")
	rotate_speed.value = 160.0
	check_eq(_panel.get_draft()["camera"]["rotate_speed"], 160)
	var zoom_speed := _panel.get_slider("zoom_speed")
	check_eq(_panel.get_slider_value_text("zoom_speed"), "100 %")
	zoom_speed.value = 70.0
	check_eq(_panel.get_draft()["camera"]["zoom_speed"], 70)
	var inertia := _panel.get_switch("inertia")
	var invert_x := _panel.get_switch("invert_x")
	var invert_y := _panel.get_switch("invert_y")
	check(inertia.is_pressed())
	check(not invert_x.is_pressed())
	check(not invert_y.is_pressed())
	inertia.toggle()
	invert_x.toggle()
	invert_y.toggle()
	check_eq(_panel.get_draft()["camera"]["inertia"], false)
	check_eq(_panel.get_draft()["camera"]["invert_x"], true)
	check_eq(_panel.get_draft()["camera"]["invert_y"], true)
	check(has_text(_panel, "Maus-Empfindlichkeit"))
	check(has_text(_panel, "Rotationsgeschwindigkeit"))
	check(has_text(_panel, "Zoomgeschwindigkeit"))
	check(has_text(_panel, "Horizontale Achse umkehren"))


func test_gameplay_controls_and_auto_start_default() -> void:
	_panel.open(_settings, true, false)
	_panel.get_tab_button("gameplay").pressed.emit()
	check_eq(_panel.get_active_tab(), "gameplay")
	var auto_start := _panel.get_switch("auto_start_new")
	var pause_blur := _panel.get_switch("pause_on_blur")
	var show_hp := _panel.get_switch("show_all_hp")
	var damage := _panel.get_switch("show_damage_numbers")
	var shake := _panel.get_switch("screen_shake")
	var tooltips := _panel.get_switch("show_tooltips")
	var hints := _panel.get_switch("show_hints")
	var confirm := _panel.get_switch("confirm_dialogs")
	check(not auto_start.is_pressed())
	check(pause_blur.is_pressed())
	check(not show_hp.is_pressed())
	check(damage.is_pressed())
	check(shake.is_pressed())
	check(tooltips.is_pressed())
	check(hints.is_pressed())
	check(confirm.is_pressed())
	auto_start.toggle()
	show_hp.toggle()
	damage.toggle()
	shake.toggle()
	tooltips.toggle()
	hints.toggle()
	confirm.toggle()
	check_eq(_panel.get_draft()["gameplay"]["auto_start_new"], true)
	check_eq(_panel.get_draft()["gameplay"]["show_all_hp"], true)
	check_eq(_panel.get_draft()["gameplay"]["pause_on_blur"], true)
	check_eq(_panel.get_draft()["gameplay"]["show_damage_numbers"], false)
	check_eq(_panel.get_draft()["gameplay"]["screen_shake"], false)
	check_eq(_panel.get_draft()["gameplay"]["show_tooltips"], false)
	check_eq(_panel.get_draft()["gameplay"]["show_hints"], false)
	check_eq(_panel.get_draft()["gameplay"]["confirm_dialogs"], false)
	_select_value("default_speed", 2)
	check_eq(_panel.get_draft()["gameplay"]["default_speed"], 2)
	check(has_text(_panel, "Standard-Spielgeschwindigkeit"))
	check(has_text(_panel, "Autostart für neue Partien"))
	check(has_text(_panel, "Lebensbalken immer anzeigen"))
	check(has_text(_panel, "Schadenszahlen anzeigen"))
	check(has_text(_panel, "Bildschirmwackeln"))


func test_accessibility_controls_change_draft_and_preview() -> void:
	_panel.open(_settings, true, false)
	_panel.get_tab_button("display").pressed.emit()
	check(has_text(_panel, "GUI-Größe (UI-Skalierung)"), "GUI-Größe ist im Reiter Anzeige beschriftet")
	check(_panel.get_slider("ui_scale").is_visible_in_tree(), "GUI-Größe steht sichtbar im Reiter Anzeige")
	_panel.get_tab_button("a11y").pressed.emit()
	check_eq(_panel.get_active_tab(), "a11y")
	var ui_scale := _panel.get_slider("ui_scale")
	check_eq(ui_scale.min_value, 80.0)
	check_eq(ui_scale.max_value, 140.0)
	check_eq(ui_scale.step, 5.0)
	check_eq(_panel.get_slider_value_text("ui_scale"), "100 %")
	ui_scale.value = 125.0
	check_eq(_panel.get_slider_value_text("ui_scale"), "125 %")
	check_eq(_panel.get_draft()["a11y"]["ui_scale"], 125)
	var reduce_motion := _panel.get_switch("reduce_motion")
	var contrast := _panel.get_switch("high_contrast")
	check(not reduce_motion.is_pressed())
	check(not contrast.is_pressed())
	reduce_motion.toggle()
	contrast.toggle()
	check_eq(_panel.get_draft()["a11y"]["reduce_motion"], true)
	check_eq(_panel.get_draft()["a11y"]["high_contrast"], true)
	check(has_text(_panel, "UI-Skalierung"))
	check(has_text(_panel, "Reduzierte Bewegung"))
	check(has_text(_panel, "Erhöhter Szenenkontrast"))


func test_key_list_has_all_fifteen_actions_with_labels() -> void:
	_panel.open(_settings, true, false)
	_panel.select_tab("keys")
	var expected := {
		"clone_trooper": "1", "clone_heavy": "2", "ahsoka": "3", "anakin": "4", "wave": "Leertaste",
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
	check_eq(GameSettings.ACTIONS.size(), 15, "vier Bautasten + elf weitere Aktionen; kein Upgrade-Hotkey")
	check_eq(_panel.get_key_button("upgrade"), null, "kein Tastenfeld für Turm-Upgrades mehr")
	check(not has_text(_panel, "Turm verbessern"), "kein Upgrade-Eintrag in der Tastenliste")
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

	# Konflikt: 3 gehört bereits zu "Ahsoka bauen".
	_panel.start_key_capture("clone_heavy")
	_panel.press_key_for_capture(KEY_3)
	check_eq(_panel.get_capturing_action(), "clone_heavy", "bei Konflikt bleibt die Aufnahme aktiv")
	check_eq(_panel.get_conflict_text(), "„3“ ist bereits für „Ahsoka bauen“ belegt. Bitte eine andere Taste wählen oder Esc zum Abbrechen.")
	check_eq(_panel.get_draft()["keys"]["clone_heavy"], KEY_2)
	# Esc bricht die Aufnahme ab.
	_panel.press_key_for_capture(KEY_ESCAPE)
	check_eq(_panel.get_capturing_action(), "")
	check_eq(_panel.get_conflict_text(), "")
	check_eq(_panel.get_key_button("clone_heavy").text, "2")

	# Ungeeignete Taste (Modifikator).
	_panel.start_key_capture("wave")
	_panel.press_key_for_capture(KEY_SHIFT)
	check_eq(_panel.get_capturing_action(), "wave")
	check_eq(_panel.get_conflict_text(), GameSettings.MSG_UNSUITABLE)
	check_eq(_panel.get_draft()["keys"]["wave"], KEY_SPACE)
	_panel.cancel_key_capture()

	# Neue Taste für eine andere Aktion darf die alte Taste übernehmen (1 ist frei, weil Klon-Soldat auf K liegt).
	_panel.start_key_capture("wave")
	_panel.press_key_for_capture(KEY_1)
	check_eq(_panel.get_draft()["keys"]["wave"], KEY_1)
	check_eq(_panel.get_conflict_text(), "")

	# U ist seit dem Skill-Tree-Overhaul frei: kein Konflikt mit einem Upgrade-Hotkey mehr.
	_panel.start_key_capture("clone_heavy")
	_panel.press_key_for_capture(KEY_U)
	check_eq(_panel.get_capturing_action(), "", "U ist frei belegbar")
	check_eq(_panel.get_draft()["keys"]["clone_heavy"], KEY_U)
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
	# Ohne Bestätigungsdialoge führt der Knopf direkt zurück.
	_panel.open(_settings, false, true)
	_panel.get_switch("confirm_dialogs").toggle()
	_panel.press_return_to_menu()
	check(not confirm.is_open())
	check_eq(returned[0], 2, "deaktivierte Bestätigungsdialoge überspringen die Rückfrage")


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
