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
	check(has_text(start, "Neue Kampagne an Bord der Venator"))
	check(has_text(cont, "Fortsetzen"))
	check(has_text(cont, "Kein Spielstand vorhanden"))
	check(has_text(settings, "Einstellungen"))
	check(has_text(settings, "Grafik, Sound, Steuerung und Spiel"))
	check(has_text(quit, "Spiel beenden"))
	check(has_text(_menu, "REPUBLIK-FLOTTE · VENATOR-KOMMANDOBRÜCKE"))
	check(has_text(_menu, "REPUBLIK · KLONKRIEGE · BRÜCKE DER RSS VENATOR"))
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


func test_console_layout_stays_inside_window_and_uses_new_elements() -> void:
	_menu.open(false)
	await tree.process_frame
	_menu._apply_layout()
	await tree.process_frame
	await tree.process_frame
	var root_rect: Rect2 = _menu._root.get_global_rect()
	check(root_rect.size.x >= 1280.0 - 0.5 and root_rect.size.y >= 720.0 - 0.5, "logisches Layout mindestens 1280×720 (%s)" % str(root_rect.size))
	var panel: Rect2 = _menu._actions_panel.get_global_rect()
	check(root_rect.encloses(panel), "Kommandozentrale bleibt vollständig im Fenster (%s)" % str(panel))
	check(panel.size.x >= 340.0 and panel.size.y >= 360.0, "Kommandozentrale hat eine wertige Größe (%s)" % str(panel.size))
	var brand: Rect2 = _menu._brand.get_global_rect()
	check(root_rect.encloses(brand), "Titelblock bleibt im Fenster")
	check(not brand.intersects(panel), "Titelblock und Kommandozentrale überlappen nicht")
	var lead_rect: Rect2 = _menu._lead_row.get_global_rect()
	check(lead_rect.end.x <= panel.position.x + 0.5, "Leittext stößt nicht an die Kommandozentrale")
	var top_rect: Rect2 = _menu._top_margin.get_global_rect()
	var foot_rect: Rect2 = _menu._foot_margin.get_global_rect()
	check(root_rect.encloses(top_rect) and root_rect.encloses(foot_rect), "Kopf- und Fußzeile bleiben im Fenster")
	check(not top_rect.intersects(panel) and not foot_rect.intersects(panel), "Kopf- und Fußzeile überlappen die Kommandozentrale nicht")
	# Alle Aktionsbuttons liegen vollständig in der Platte und tragen eine Icon-Kachel.
	for id in ["start", "continue", "settings", "help", "quit"]:
		var button := _menu.get_button(id)
		check_not_null(button)
		var rect := button.get_global_rect()
		check(rect.size.x >= 260.0 and rect.size.y >= 33.0, "%s: Button hat eine bequeme Größe (%s)" % [id, str(rect.size)])
		check(rect.position.x >= panel.position.x and rect.end.x <= panel.end.x + 0.5, "%s: Button bleibt in der Platte" % id)
		check(rect.position.y >= panel.position.y and rect.end.y <= panel.end.y + 0.5, "%s: Button bleibt vertikal in der Platte" % id)
		check_eq(button.find_children("IconTile", "PanelContainer", true, false).size(), 1, "%s: Button hat eine Icon-Kachel" % id)
		check(has_text(button, _label_for_button(id)), "%s: Beschriftung ist lesbar" % id)
	var start := _menu.get_button("start")
	var settings := _menu.get_button("settings")
	check(start.size.y > settings.size.y, "Primäraktion ist größer als die Nebenaktionen")
	check(settings.size.y > _menu.get_button("quit").size.y, "Spiel beenden ist die ruhigste Zeile")
	# Atmosphäre (Vignette/Scanlinien) liegt als Shader-Ebene über der Kulisse.
	var atmosphere := _menu._root.get_node_or_null("Atmosphere") as ColorRect
	check_not_null(atmosphere, "Atmosphäre-Ebene vorhanden")
	check(atmosphere.material is ShaderMaterial and (atmosphere.material as ShaderMaterial).shader.resource_path.ends_with("main_menu_overlay.gdshader"), "Atmosphäre nutzt den Menü-Overlay-Shader")
	check(atmosphere.get_index() < _menu._content_margin.get_index(), "Atmosphäre liegt hinter den Bedienelementen")
	# 3D-Kulisse: eigener SubViewport mit Venator-Fensterblick, nur bei offenem Menü aktiv.
	check_not_null(_menu._backdrop_rect, "3D-Hintergrundfläche vorhanden")
	check_not_null(_menu._menu_viewport, "Eigener Menü-SubViewport vorhanden")
	check_eq(_menu._menu_viewport.size, Vector2i(1920, 1080))
	check(_menu._menu_viewport.own_world_3d, "Menü-Kulisse nutzt eigene 3D-Welt")
	var window := _menu.get_backdrop_node()
	check_not_null(window, "Venator-Fensterblick geladen")
	if window != null:
		check_not_null(window.get_camera(), "Menü-Kamera vorhanden")
		check_not_null(window.get_ship(), "Venator im Menü-Hintergrund")
		check_eq(window.get_ship().get_ship_name(), "Venator")
		check_eq(window.get_crew_with_head_mesh_count(), window.get_crew_count(), "Alle Brückenfiguren haben Kopfgeometrie am Kopf-Pivot")
		check(window.get_crew_triangle_count() >= 30000, "Besatzungsfiguren mit hoher Low-Poly-Detailtiefe (%d Dreiecke)" % window.get_crew_triangle_count())
		check(window.get_holo_planet_count() >= 4, "Holo-Projektor zeigt ein Planetensystem (%d Planeten)" % window.get_holo_planet_count())
		check(window._mat_hull != null and window._mat_hull.albedo_texture != null, "Brückenmaterialien nutzen Texturen")
		check(window.get_ship().get_engine_count() == 4 and window.get_ship().get_drone_count() == 2)
	check_eq(_menu._menu_viewport.render_target_update_mode, SubViewport.UPDATE_ALWAYS, "Menü-Kulisse rendert bei offenem Menü")
	# Design-System: zentrale Farben und Bausteine sind bindend.
	check_eq(RepublicDesign.AMBER, Color("#f5c04a"))
	check_eq(RepublicDesign.HOLO, Color("#66d6ff"))
	check_eq(RepublicDesign.FONT_DISPLAY, "Bahnschrift")
	check_not_null(RepublicDesign.panel_box())
	check_not_null(RepublicDesign.button_box("primary", "hover"))
	# Hover verschiebt den Buttoninhalt weich, ohne die Platte zu verlassen.
	var content: Control = _menu._button_content["settings"]
	var base_x := content.position.x
	_menu._slide_content("settings", 5.0)
	for i in 12:
		await tree.process_frame
	check(content.position.x > base_x + 1.0, "Hover schiebt den Buttoninhalt leicht nach rechts")
	_menu._slide_content("settings", 0.0)


func _label_for_button(id: String) -> String:
	match id:
		"start":
			return "Spiel starten"
		"continue":
			return "Fortsetzen"
		"settings":
			return "Einstellungen"
		"help":
			return "Hilfe & Anleitung"
		"quit":
			return "Spiel beenden"
	return ""


func test_reopen_after_close_restores_visibility() -> void:
	_menu.open(false)
	check_eq(_menu._menu_viewport.render_target_update_mode, SubViewport.UPDATE_ALWAYS)
	_menu.close_instant()
	check_eq(_menu._menu_viewport.render_target_update_mode, SubViewport.UPDATE_DISABLED, "Kulisse stoppt im geschlossenen Menü")
	_menu.open(false)
	check(_menu.is_open())
	check(_menu.visible)
	check_almost_eq(_menu._root.modulate.a, 1.0)
	check_eq(_menu._menu_viewport.render_target_update_mode, SubViewport.UPDATE_ALWAYS, "Kulisse rendert wieder")


func test_buttons_emit_ui_sounds_and_support_keyboard_focus() -> void:
	_menu.open(false)
	var events: Array[String] = []
	_menu.ui_sound_requested.connect(func(ev: String) -> void: events.append(ev))
	var start := _menu.get_button("start")
	var settings := _menu.get_button("settings")
	check_eq(start.focus_mode, Control.FOCUS_ALL, "Startknopf ist per Tastatur fokussierbar")
	check_eq(settings.focus_mode, Control.FOCUS_ALL, "Einstellungen sind per Tastatur fokussierbar")
	start.mouse_entered.emit()
	start.pressed.emit()
	settings.mouse_entered.emit()
	settings.pressed.emit()
	check(events.has("ui_hover"), "Hover löst UI-Sound-Anforderung aus")
	check(events.has("ui_confirm"), "Start löst Bestätigungssound aus")
	check(events.has("ui_click"), "Nebenaktion löst Klicksound aus")
	# Fokuswanderung mit den Pfeiltasten (Godot-Standardnavigation).
	_menu._grab_default_focus()
	await tree.process_frame
	check(start.has_focus() or (not settings.disabled and settings.has_focus()) or (not _menu.get_button("continue").disabled), "Standardfokus liegt auf einer Aktion")
	var event := InputEventAction.new()
	event.action = "ui_down"
	event.pressed = true
	start.grab_focus()
	start.get_viewport().push_input(event)
	await tree.process_frame
	check(not start.has_focus() or start.find_next_valid_focus() == null, "Pfeiltaste nach unten bewegt den Fokus")


func test_reduced_motion_and_glow_reach_menu_backdrop() -> void:
	var window := _menu.get_backdrop_node()
	if window == null:
		check(false, "VenatorWindow fehlt")
		return
	_menu.set_reduce_motion(true)
	check(window._reduce_motion, "Reduzierte Bewegung erreicht die Menü-Kulisse")
	_menu.set_glow_enabled(false)
	check(not window._env.glow_enabled, "Glow-Einstellung erreicht die Menü-Kulisse")
	_menu.set_reduce_motion(false)
	_menu.set_glow_enabled(true)
	check(window._env.glow_enabled)


func test_camera_flight_to_tactical_station_shows_three_slots() -> void:
	_menu._instant_flight = false
	_menu.open(false)
	_menu.set_slot_summaries([
		{"slot_id": 2, "occupied": true, "planet_name": "Hoth", "last_level_name": "Echo Base Perimeter"},
		{"slot_id": 1, "occupied": false},
		{"slot_id": 3, "occupied": false},
	])
	var window := _menu.get_backdrop_node()
	var cam := window.get_camera()
	check_eq(_menu.get_current_anchor_id(), "overview")
	var new_slots: Array[int] = []
	var cont_slots: Array[int] = []
	_menu.slot_new_campaign_requested.connect(func(id: int) -> void: new_slots.append(id))
	_menu.slot_continue_requested.connect(func(id: int) -> void: cont_slots.append(id))
	var start := _menu.get_button("start")
	start.pressed.emit()
	check(_menu.is_flight_locked(), "Kamerafahrt sperrt die Menüeingabe")
	check(window.is_flying(), "Brückenkamera fährt zur Station")
	start.pressed.emit()
	check(not _menu.is_station_panel_open(), "Während der Fahrt erscheint kein Panel")
	await tree.create_timer(1.15).timeout
	check(not _menu.is_flight_locked(), "Nach der Fahrt ist die Station bedienbar")
	check_eq(_menu.get_current_anchor_id(), "projector")
	check(_menu.is_station_panel_open(), "Taktikstation zeigt die Einsatzvorbereitung")
	var anchor: Dictionary = VenatorWindow.ANCHORS["projector"]
	check(cam.position.distance_to(anchor["pos"] as Vector3) < 0.05, "Kamera am Projektor-Zielpunkt (Zoom auf das Planetensystem)")
	check_almost_eq(cam.fov, float(anchor["fov"]), 0.05, "FOV wurde mitgefahren")
	check(float(anchor["fov"]) < 46.0, "Projektor-Zoom nutzt einen engeren Blickwinkel")
	var holo_center := Vector3(0.0, 0.49 + 1.88, -2.45)
	check(cam.position.distance_to(holo_center) < 4.2, "Kamera steht für den Zoom nah am Holo-Projektor")
	check(window.get_holo_planet_count() >= 4, "Holo-Projektor zeigt ein Planetensystem (%d Planeten)" % window.get_holo_planet_count())
	check_not_null(_menu.get_station_button("slot_1"))
	check_not_null(_menu.get_station_button("slot_2"))
	check_not_null(_menu.get_station_button("slot_3"))
	check(has_text(_menu.get_station_button("slot_2"), "Fortsetzen"), "Belegter Platz bietet Fortsetzen")
	check(has_text(_menu.get_station_button("slot_1"), "Neue Kampagne"), "Freier Platz bietet neue Kampagne")
	_menu.get_station_button("slot_2").pressed.emit()
	check_eq(cont_slots, [2], "Fortsetzen meldet den gewählten Speicherplatz")
	check(_menu.is_flight_locked(), "Aktion bleibt während der Übergabe gesperrt")
	new_slots.clear()
	_menu._flight_locked = false
	_menu._station_mode = true
	_menu._on_station_slot_pressed(3, "new")
	check_eq(new_slots, [3], "Neue Kampagne meldet den gewählten Speicherplatz")


func test_quit_flight_confirmation_and_return_to_overview() -> void:
	_menu._instant_flight = false
	_menu.open(false)
	var quit_count := [0]
	_menu.quit_pressed.connect(func() -> void: quit_count[0] += 1)
	_menu.get_button("quit").pressed.emit()
	_menu.get_button("quit").pressed.emit()
	await tree.create_timer(1.15).timeout
	check_eq(_menu.get_current_anchor_id(), "command")
	check(_menu.is_station_panel_open(), "Beenden-Bestätigung erscheint am Kommandositz")
	check_eq(quit_count[0], 0, "Beenden wird nicht ohne Bestätigung ausgelöst")
	_menu.get_station_button("quit_cancel").pressed.emit()
	check(_menu.is_flight_locked(), "Rückfahrt sperrt die Eingabe")
	check(not _menu.is_station_panel_open(), "Panel verschwindet vor der Rückfahrt")
	await tree.create_timer(1.05).timeout
	check_eq(_menu.get_current_anchor_id(), "overview")
	check(not _menu.is_flight_locked())
	check(_menu._actions_panel.visible, "Hauptmenü ist wieder vollständig sichtbar")


func test_corrupt_slot_opens_existing_save_management() -> void:
	_menu._instant_flight = false
	_menu.open(false)
	_menu.set_slot_summaries([{"slot_id": 1, "occupied": false, "corrupt": true, "backup_available": true}])
	var slots_emits := [0]
	_menu.slots_pressed.connect(func() -> void: slots_emits[0] += 1)
	_menu.get_button("start").pressed.emit()
	await tree.create_timer(1.15).timeout
	check(_menu.is_station_panel_open())
	var b := _menu.get_station_button("slot_1")
	check_not_null(b)
	check(has_text(b, "prüfen"), "Beschädigter Platz verweist auf die Prüfung")
	b.pressed.emit()
	await tree.create_timer(1.15).timeout
	check_eq(slots_emits[0], 1, "Beschädigter Platz öffnet die Speicherplatzverwaltung")
	check(not _menu.is_station_panel_open(), "Stationspanel weicht der Speicherplatzverwaltung")
