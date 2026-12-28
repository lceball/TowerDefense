extends "res://tools/qa/qa_base.gd"
## Hauptmenü-QA (1920x1080, echtes Fenster): Venator-Brückenkulisse, Kamerafahrten
## vom Überblick zu jeder Station, Stationspanel mit drei Speicherplätzen, externe
## Panels (Einstellungen, Speicherplätze, Hilfe), Beenden-Bestätigung, Rückfahrten,
##Doppelklick-Schutz, Wechsel in den HQ-Hub derselben Brücke und Performance.
## Aufruf: tools/qa/run_qa.ps1 -Scenario menu -OutDir <ordner>

var _perf: Array[String] = []


func run_scenario() -> void:
	await wait_frames(4)
	var menu: MainMenu = game.main_menu
	expect(menu != null and menu.is_open(), "Hauptmenü beim Start offen")
	await wait_seconds(0.6)
	var win := menu.get_backdrop_node()
	expect(win != null, "Venator-Brückenwelt geladen")
	if win != null:
		expect(win.get_camera() != null and win.get_camera().current, "Menü-Kamera aktiv")
		expect(win.get_ship() != null and win.get_ship().get_ship_name() == "Venator", "Venator vor dem Panoramafenster")
		expect(win.get_ship().get_engine_count() == 4, "Venator zeigt vier Triebwerke")
		expect(win.get_crew_count() >= 10, "Besatzung auf der Brücke (%d)" % win.get_crew_count())
		expect(win.get_light_count() >= 8 and win.get_light_count() <= 14, "Sparsame Brückenbeleuchtung (%d)" % win.get_light_count())
		expect(win.get_multimesh_count() == 3, "Drei MultiMesh-Gruppen")
	expect(menu._menu_viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "Brückenkulisse rendert bei offenem Menü")
	expect(menu.get_current_anchor_id() == "overview", "Startperspektive ist die Brückenübersicht")
	expect(menu.get_button("continue").disabled, "Fortsetzen ohne Spielstand deaktiviert")
	expect(menu.get_button("start").has_focus() or menu.get_button("continue").has_focus(), "Startfokus liegt auf einer Aktion")
	await capture("01_hauptmenue_brueckenuebersicht.png")

	# Hover auf Einstellungen: Hervorhebung und UI-Sound.
	var settings_btn := menu.get_button("settings")
	await _real_move(settings_btn.get_global_rect().get_center(), Vector2.ZERO, false, menu._root.size)
	await wait_frames(3)
	await wait_seconds(0.25)
	expect(game.audio.get_played_count("ui_hover") > 0, "Hover im Menü löst UI-Sound aus")
	await capture("02_hauptmenue_hover_einstellungen.png")

	# Tastaturfokus: Pfeiltaste bewegt den Fokus.
	menu.get_button("start").grab_focus()
	await wait_frames(2)
	var action := InputEventAction.new()
	action.action = "ui_down"
	action.pressed = true
	menu.get_button("start").get_viewport().push_input(action)
	await wait_frames(3)
	expect(not menu.get_button("start").has_focus(), "Pfeiltaste bewegt den Fokus von Start weg")
	await capture("03_hauptmenue_tastaturfokus.png")

	# --- Einstellungen: Kamerafahrt zur Technikstation, Panel, Rückfahrt --------------
	var cam := win.get_camera() if win != null else null
	var eng_anchor: Dictionary = VenatorWindow.ANCHORS["engineering"]
	await _real_click(settings_btn.get_global_rect().get_center(), menu._root.size)
	await wait_frames(4)
	expect(win != null and win.is_flying(), "Kamera startet die Fahrt zur Technikstation")
	expect(menu.is_flight_locked() and not menu._station_panel.visible, "Während der Fahrt ist die Navigation gesperrt")
	await wait_seconds(1.15)
	expect(menu.get_current_anchor_id() == "engineering", "Kamera steht am Ziel 'engineering'")
	if cam != null:
		expect(cam.position.distance_to(eng_anchor["pos"] as Vector3) < 0.05, "Kameraposition entspricht dem Zielpunkt (%s)" % str(cam.position))
		expect(cam.fov < 50.0, "Brennweite wurde mitgeführt (%.1f)" % cam.fov)
	expect(game.settings_panel.is_open(), "Einstellungen öffnen sich an der Technikstation")
	expect(menu.is_open(), "Hauptmenü bleibt als Brückenkulisse sichtbar")
	expect(not menu._actions_panel.visible, "Hauptaktionen treten während der Stationsansicht zurück")
	await capture("04_kamera_technikstation_einstellungen.png")
	game.settings_panel.press_cancel()
	await wait_frames(4)
	expect(win != null and win.is_flying(), "Rückfahrt zur Übersicht läuft")
	await wait_seconds(1.1)
	expect(menu.get_current_anchor_id() == "overview", "Kamera ist zurück in der Übersicht")
	expect(menu._actions_panel.visible and not menu.is_flight_locked(), "Hauptmenü wieder vollständig bedienbar")

	# --- Speicherplätze: Kamerafahrt zum Datenarchiv --------------------------------
	var arch_anchor: Dictionary = VenatorWindow.ANCHORS["archive"]
	await _real_click(menu.get_button("slots").get_global_rect().get_center(), menu._root.size)
	await wait_seconds(1.2)
	var slots := game.get_save_slots_panel()
	expect(menu.get_current_anchor_id() == "archive", "Kamera steht am Datenarchiv")
	if cam != null:
		expect(cam.position.distance_to(arch_anchor["pos"] as Vector3) < 0.05, "Archiv-Kameraposition korrekt")
	expect(slots != null and slots.is_open(), "Speicherplatz-Auswahl öffnet sich am Archivterminal")
	expect(menu.is_open(), "Brücke bleibt hinter der Speicherplatz-Auswahl sichtbar")
	await capture("05_kamera_datenarchiv_speicherplaetze.png")
	if slots != null:
		await _real_click(slots.get_back_button().get_global_rect().get_center(), slots._root.size)
	await wait_seconds(1.25)
	expect(not slots.is_open(), "Speicherplatz-Auswahl geschlossen")
	expect(menu.is_open() and menu.get_current_anchor_id() == "overview" and menu._actions_panel.visible, "Kamera zurück in der Übersicht, Menü bedienbar")

	# --- Hilfe: Kamerafahrt zur Kommunikationsstation --------------------------------
	var comm_anchor: Dictionary = VenatorWindow.ANCHORS["communications"]
	await _real_click(menu.get_button("help").get_global_rect().get_center(), menu._root.size)
	await wait_seconds(1.2)
	expect(menu.get_current_anchor_id() == "communications", "Kamera steht an der Kommunikationsstation")
	if cam != null:
		expect(cam.position.distance_to(comm_anchor["pos"] as Vector3) < 0.05, "Kommunikations-Kameraposition korrekt")
	expect(game.is_guide_open(), "Hilfe & Anleitung öffnet sich an der Kommunikationsstation")
	await capture("06_kamera_kommunikation_hilfe.png")
	game.guide_panel.get_close_button().pressed.emit()
	await wait_seconds(1.2)
	expect(not game.is_guide_open() and menu.get_current_anchor_id() == "overview" and menu._actions_panel.visible, "Hilfe geschlossen, Kamera zurück in der Übersicht")

	# --- Beenden: Kamerafahrt zum Kommandositz mit Bestätigung -----------------------
	var cmd_anchor: Dictionary = VenatorWindow.ANCHORS["command"]
	await _real_click(menu.get_button("quit").get_global_rect().get_center(), menu._root.size)
	await wait_seconds(1.2)
	expect(menu.get_current_anchor_id() == "command", "Kamera steht am Kommandositz")
	if cam != null:
		expect(cam.position.distance_to(cmd_anchor["pos"] as Vector3) < 0.05, "Kommandositz-Kameraposition korrekt")
	expect(menu.is_station_panel_open() and menu.get_station_button("quit_confirm") != null, "Bestätigung zum Beenden erscheint")
	await capture("07_kamera_kommandositz_beenden_bestaetigung.png")
	expect(game.mode == Game.Mode.MENU, "Beenden wird erst nach Bestätigung ausgeführt")
	await _real_click(menu.get_station_button("quit_cancel").get_global_rect().get_center(), menu._root.size)
	await wait_seconds(1.2)
	expect(menu.get_current_anchor_id() == "overview" and not menu.is_station_panel_open() and menu._actions_panel.visible, "Abbrechen führt zur Übersicht zurück")

	# --- Schnelles Mehrfachklicken: nur eine Fahrt, ein Panel ------------------------
	var start_btn := menu.get_button("start")
	await _real_click(start_btn.get_global_rect().get_center(), menu._root.size)
	await wait_frames(2)
	await _real_click(start_btn.get_global_rect().get_center(), menu._root.size)
	await wait_frames(2)
	expect(menu.is_flight_locked(), "Doppelklick während der Fahrt wird ignoriert")
	expect(not menu.is_station_panel_open(), "Noch kein Panel während der Fahrt")
	await wait_seconds(1.25)
	var proj_anchor: Dictionary = VenatorWindow.ANCHORS["projector"]
	expect(menu.get_current_anchor_id() == "projector", "Kamera zoomt auf den Holo-Projektor mit Planetensystem")
	if cam != null:
		expect(cam.position.distance_to(proj_anchor["pos"] as Vector3) < 0.05, "Projektor-Kameraposition korrekt")
	if win != null:
		expect(win.get_holo_planet_count() >= 4, "Holo-Projektor zeigt Planetensystem (%d Planeten)" % win.get_holo_planet_count())
	expect(menu.is_station_panel_open(), "Einsatzvorbereitung erscheint an der Taktikstation")
	expect(menu.get_station_button("slot_1") != null and menu.get_station_button("slot_2") != null and menu.get_station_button("slot_3") != null, "Drei Speicherplätze erscheinen im Stationspanel")
	expect(_has_text(menu.get_station_panel(), "Neue Kampagne"), "Möglichkeit zur neuen Kampagne sichtbar")
	await capture("08_kamera_taktikstation_einsatzvorbereitung.png")

	# --- Neue Kampagne über Speicherplatz 1 startet auf derselben Brücke in den Hub ---
	var before_confirm := game.audio.get_played_count("ui_confirm")
	await _real_click(menu.get_station_button("slot_1").get_global_rect().get_center(), menu._root.size)
	await wait_seconds(1.5)
	expect(game.mode == Game.Mode.MENU and game.is_headquarters_open(), "Neue Kampagne öffnet den Hub auf der Venator-Brücke")
	expect(game.get_active_slot() == 1, "Kampagne nutzt Speicherplatz 1")
	expect(game.audio.get_played_count("ui_confirm") > before_confirm, "Klick erzeugt Bestätigungssound")
	var hq := game.headquarters
	expect(hq != null and hq.is_open(), "HQ-Hub ist offen")
	if hq != null:
		var hangar := hq.get_hangar()
		expect(hangar.get_camera() != null and hangar.get_camera().current, "Brückenkamera auch im Hub aktiv")
		expect(hangar.get_ship() != null and hangar.get_ship().get_ship_name() == "Venator", "Derselbe Venator im Hub")
		expect(hangar.get_unit_models().size() == 4, "Vier bestehende Einheitenmodelle im Hub")
		expect(hangar.get_crew_count() == win.get_crew_count() if win != null else false, "Gleiche Besatzungszahl wie im Menü")
	expect(not menu.is_open(), "Hauptmenü-Overlay ist geschlossen, die Brücke bleibt")
	await capture("09_hub_nach_start_ueber_taktikstation.png")
	_perf.append(await _measure_perf("hq_nach_menu_start"))

	# Zurück ins Hauptmenü: Kulisse startet wieder in der Übersicht.
	game._enter_menu(false)
	await wait_frames(4)
	await wait_seconds(0.5)
	expect(menu.is_open() and menu.get_current_anchor_id() == "overview" and menu._actions_panel.visible, "Rückkehr ins Hauptmenü zeigt die Übersicht")
	expect(menu._menu_viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "Brückenkulisse rendert wieder")
	await capture("10_hauptmenue_wieder_uebersicht.png")
	_perf.append(await _measure_perf("hauptmenue_idle"))
	expect(_count("MainMenu") == 1 and _count("AudioManager") == 1 and _count("Headquarters") == 1, "Keine doppelten Manager oder Szenen")
	for line in _perf:
		print(line)
	print("QA_SUMMARY shots=10 perf=%d failures=%d" % [_perf.size(), failures.size()])


func _has_text(node: Node, needle: String) -> bool:
	for child in node.find_children("*", "Label", true, false):
		var label := child as Label
		if label != null and label.text.contains(needle):
			return true
	return false


func _count(cls_label: String) -> int:
	var n := 0
	for child in game.get_children():
		if cls_label == "MainMenu" and child is MainMenu:
			n += 1
		elif cls_label == "AudioManager" and child is AudioManager:
			n += 1
		elif cls_label == "Headquarters" and child is Headquarters:
			n += 1
	return n


func _to_window(logical: Vector2, logical_size: Vector2) -> Vector2:
	var win := Vector2(DisplayServer.window_get_size())
	return Vector2(logical.x / logical_size.x * win.x, logical.y / logical_size.y * win.y)


func _real_move(logical: Vector2, delta: Vector2, held: bool, logical_size: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = _to_window(logical, logical_size)
	ev.global_position = ev.position
	ev.relative = _to_window(delta, logical_size)
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	Input.warp_mouse(ev.position)
	Input.parse_input_event(ev)
	await wait_frames(1)


func _real_button(logical: Vector2, pressed: bool, logical_size: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = _to_window(logical, logical_size)
	ev.global_position = ev.position
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	Input.warp_mouse(ev.position)
	Input.parse_input_event(ev)
	await wait_frames(2)


func _real_click(logical: Vector2, logical_size: Vector2) -> void:
	await _real_move(logical, Vector2.ZERO, false, logical_size)
	await _real_button(logical, true, logical_size)
	await _real_button(logical, false, logical_size)


func _measure_perf(label: String) -> String:
	for i in 10:
		await process_frame
	var samples: Array[float] = []
	var draw_sum := 0.0
	var prim_sum := 0.0
	var frames := 90
	var prev := Time.get_ticks_usec()
	var start := prev
	for i in frames:
		await process_frame
		var now := Time.get_ticks_usec()
		samples.append(float(now - prev) / 1000.0)
		prev = now
		draw_sum += float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		prim_sum += float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	var total_ms := float(Time.get_ticks_usec() - start) / 1000.0
	samples.sort()
	var avg_ms := total_ms / float(frames)
	var p95_ms: float = samples[clampi(int(float(samples.size()) * 0.95), 0, samples.size() - 1)]
	var fps := 1000.0 / maxf(avg_ms, 0.001)
	var line := "QA_PERF %s fps=%.1f avg_ms=%.2f p95_ms=%.2f draw_calls=%.0f primitives=%.0f" % [label, fps, avg_ms, p95_ms, draw_sum / float(frames), prim_sum / float(frames)]
	print(line)
	return line
