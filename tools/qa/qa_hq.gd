extends "res://tools/qa/qa_base.gd"
## Phase 3 QA (1920x1080, echtes Fenster): Interaktives 3D-Hauptquartier.
## Prueft Hauptmenue -> Hauptquartier -> Strategietisch -> bestehende Planetenauswahl
## -> Zurueck ins HQ -> Missionsbesprechung (frei/gesperrt) -> Einheitenbereich ->
## Schiffsstation -> Einstellungen aus dem HQ -> Hauptmenue -> HQ -> Mission starten
## -> Ergebnisbildschirm -> zurueck ins Hauptquartier mit aktualisiertem Fortschritt.
## Aufruf: tools/qa/run_qa.ps1 -Scenario hq -OutDir <ordner>

const EXPECTED_STATIONS: Array[String] = ["strategy_table", "briefing", "units", "ship"]

var _perf: Array[String] = []


func run_scenario() -> void:
	expect(game.get_save_manager() != null and game.get_save_manager().storage_allowed(), "QA läuft im echten Speichermodus (EB_SAVE_DIR)")
	game._progress = CampaignProgress.new()
	game.galaxy_selection.set_progress(game._progress)
	await _wait_real(1.0)

	# --- 1: Start ueber das Hauptmenue oeffnet das Hauptquartier -------------
	game._on_menu_start_pressed()
	await _wait_real(1.3)
	var hq: Headquarters = game.headquarters
	expect(hq != null and game.is_in_menu() and game.is_headquarters_open(), "Start öffnet das Hauptquartier")
	expect(not game.galaxy_selection.is_open(), "Planetenauswahl noch geschlossen")
	expect(hq.get_progress_text() == "0 / 6 MISSIONEN · 0 %", "Hauptquartier zeigt frischen Kampagnenstand (0/6)")
	expect(hq.get_slot_text() == "SPEICHERPLATZ 1", "Hauptquartier zeigt den aktiven Speicherplatz")
	expect(not hq.is_checkpoint_chip_visible(), "Kein Checkpoint-Chip ohne unterbrochenen Einsatz")
	expect(game.audio.get_ambience_state() == "hq", "HQ-Ambience ist aktiv")
	expect(game.audio.is_music_playing("campaign"), "HQ-Musik (Kampagne) läuft")
	expect(_count_instances("Headquarters") == 1 and _count_instances("GalaxySelection") == 1 and _count_instances("AudioManager") == 1, "Keine doppelten Manager oder Szenen")
	expect(hq.strategy_table_requested.get_connections().size() == 1, "Strategietisch-Signal genau einmal verbunden")
	expect(hq.mission_start_requested.get_connections().size() == 1, "Missionsstart-Signal genau einmal verbunden")
	expect(hq.main_menu_requested.get_connections().size() == 1, "Hauptmenü-Signal genau einmal verbunden")

	# 3D-Welt: Kamera, Schiff, Einheiten, Beleuchtung, Instancing.
	var hangar: HQHangar = hq.get_hangar()
	expect(hangar != null, "HQ-Hangar geladen")
	await wait_frames(3)
	var cam := hangar.get_camera()
	expect(cam != null and cam.current, "HQ-Kamera ist aktiv")
	expect(cam.position.distance_to(HQHangar.CAMERA_POS) < 0.8, "HQ-Kamera nutzt die feste Inszenierung")
	var ship: HQShip = hangar.get_ship()
	expect(ship != null and ship.get_ship_name() == "Venator", "Eigener Venator vor dem Panoramafenster vorhanden")
	expect(ship.get_engine_count() == 4, "Schiff hat vier Triebwerke (%d)" % ship.get_engine_count())
	expect(ship.get_engine_glow_nodes().size() == 4, "Alle Triebwerke besitzen Glow-Meshes")
	expect(ship.get_drone_count() == 2 and ship.get_drone_nodes().size() == 2, "Zwei Wartungsdrohnen vorhanden")
	expect(ship.get_nav_materials().size() >= 3, "Positionslichter (rot/grün/weiß) vorhanden")
	expect(ship.get_triangle_count() > 200, "Schiff besitzt Low-Poly-Detailgeometrie (%d Dreiecke)" % ship.get_triangle_count())
	var models: Array[TowerVisual] = hangar.get_unit_models()
	expect(models.size() == 4, "Vier Einheitenmodelle im HQ aufgestellt")
	if models.size() == 4:
		expect(hangar.get_unit_type_for_order(0) == "ahsoka" and hangar.get_unit_type_for_order(1) == "anakin" and hangar.get_unit_type_for_order(2) == "clone_trooper" and hangar.get_unit_type_for_order(3) == "clone_heavy", "Reihenfolge der Einheitenmodelle korrekt")
		expect(models[0] != null and models[1] != null and models[2] != null and models[3] != null, "Alle Einheitenmodelle instanziiert")
	expect(hangar.get_static_triangle_count() > 1000, "Hangar-Geometrie vorhanden (%d Dreiecke)" % hangar.get_static_triangle_count())
	expect(hangar.get_light_count() > 0 and hangar.get_light_count() <= 32, "Sparsame Beleuchtung (%d Lichter)" % hangar.get_light_count())
	expect(hangar.get_multimesh_count() == 3, "Wiederkehrende Deko nutzt drei MultiMesh-Instanzen")
	var env := hangar.get_environment()
	expect(env != null and env.glow_enabled, "Environment mit Glow aktiv")
	expect(hq.get_viewport_node().render_target_update_mode == SubViewport.UPDATE_ALWAYS, "HQ-SubViewport rendert bei offenem HQ")

	# Hotspots sichtbar und im Bild.
	for id in EXPECTED_STATIONS:
		var btn := hq.get_hotspot_button(id)
		expect(btn != null and btn.visible, "Hotspot %s sichtbar" % id)
		var center := hq.get_hotspot_center(id)
		expect(center.x > 24.0 and center.x < 1256.0 and center.y > 84.0 and center.y < 684.0, "Hotspot %s liegt im sichtbaren Bild (%s)" % [id, str(center)])
		var bar := hq.get_top_bar().get_global_rect()
		expect(bar.position.x >= 0.0 and bar.end.x <= 1280.0, "Top-Leiste passt in die logische Breite (%s)" % str(bar))
		var panel_rect := hq.get_top_bar().get_global_rect()
		expect(panel_rect.position.y >= 0.0 and panel_rect.size.y > 0.0, "Top-Leiste messbar")
	await _wait_real(0.3)
	await capture("01_hq_gesamtansicht.png")
	_perf.append(await _measure_perf("hq_idle"))

	# --- 2: Hangar mit Raumschiff (Hover-Hervorhebung) -----------------------
	await _hover(hq, "ship")
	expect(hangar._hover_station == "ship", "Hover hebt die Schiffsstation hervor")
	await _wait_real(0.4)
	await capture("02_hangar_mit_schiff.png")

	# --- 3: Strategietisch (Hover + Klick) -----------------------------------
	await _hover(hq, "strategy_table")
	expect(hangar._hover_station == "strategy_table", "Hover hebt den Strategietisch hervor")
	await _wait_real(0.4)
	await capture("03_strategietisch.png")
	await _real_click(hq.get_hotspot_center("strategy_table"), hq.get_root_control().size)
	await _wait_real(0.45)
	var screen: GalaxySelection = game.galaxy_selection
	expect(screen.is_open(), "Strategietisch öffnet die bestehende 3D-Planetenauswahl")
	expect(game.is_campaign_open() and game.is_galaxy_from_hq(), "Auswahl kennt den Rückweg ins Hauptquartier")
	expect(hq.is_galaxy_visible() and not hq.get_root_control().visible, "Hauptquartier tritt hinter die Auswahl zurück")
	expect(screen.get_viewport_node().render_target_update_mode == SubViewport.UPDATE_ALWAYS, "Galaxy-SubViewport rendert")
	await _wait_galaxy(screen, "OVERVIEW", 5.0)
	await _wait_real(0.35)
	expect(screen.get_state_name() == "OVERVIEW", "Planetenauswahl im Übersichtszustand")
	expect(screen.get_active_planet_id() == "hoth", "Hoth ist aktiver Planet")
	expect(str(screen.get_marker_meta("echo_base").get("status", "")) == "available", "Fortschritt in der Auswahl: Echo Base frei")
	expect(str(screen.get_marker_meta("whiteout_canyon").get("status", "")) == "locked", "Fortschritt in der Auswahl: Whiteout Canyon gesperrt")
	expect(screen._planet_entries["hoth"]["sub_label"].text.contains("0/6"), "Planetenkarte zeigt 0/6 Missionen")
	await capture("04_planetenauswahl.png")

	# Zurueck ins Hauptquartier.
	await _real_click(screen.get_back_button().get_global_rect().get_center(), screen.get_root_control().size)
	await _wait_real(1.4)
	expect(not screen.is_open() and screen.get_state_name() == "CLOSED", "Zurück schließt die Planetenauswahl")
	expect(game.is_headquarters_open() and hq.get_root_control().visible, "Zurück kehrt ins Hauptquartier zurück")
	expect(not hq.is_galaxy_visible() and not game.is_galaxy_from_hq(), "Hauptquartier wieder sichtbar und aktiv")
	expect(hq.get_viewport_node().render_target_update_mode == SubViewport.UPDATE_ALWAYS, "HQ-SubViewport rendert wieder")
	expect(game.audio.get_ambience_state() == "hq", "HQ-Ambience nach Rückkehr aktiv")
	expect(game.audio.is_music_playing("campaign"), "HQ-Musik nach Rückkehr aktiv")
	await _wait_real(0.4)
	expect(hq.get_hotspot_button("briefing").visible, "Hotspots nach Rückkehr sichtbar")

	# --- 4: Missionsbesprechung (frei / gesperrt) ----------------------------
	await _real_click(hq.get_hotspot_center("briefing"), hq.get_root_control().size)
	await _wait_real(0.75)
	expect(hq.get_open_panel() == "briefing", "Missionsbesprechung geöffnet")
	expect(hq.get_selected_mission_id() == "echo_base", "Nächste freie Mission vorausgewählt (echo_base)")
	var brief := hq.get_panel_text()
	expect(brief.contains("Echo Base"), "Besprechung nennt den Missionsnamen")
	expect(hq.get_start_mission_button() != null and hq.get_start_mission_button().text == "MISSION STARTEN", "Freie Mission zeigt Mission starten")
	expect(brief.contains("WELLEN 10"), "Besprechung nennt die Wellenzahl")
	expect(hq.get_start_mission_button() != null and not hq.get_start_mission_button().disabled, "Startknopf für freie Mission aktiv")
	expect(brief.contains("ZIELE") or brief.contains("MISSION"), "Besprechung listet Ziele/Freigabestatus")
	var panel_rect := hq.get_panel_node().get_global_rect()
	expect(panel_rect.position.x >= 0.0 and panel_rect.end.x <= 1280.0 and panel_rect.end.y <= 720.0, "Panel liegt vollständig im 1920x1080-Bild (%s)" % str(panel_rect))
	await capture("05_missionsbesprechung.png")

	var locked_btn := hq.get_mission_button("glacier_fortress")
	expect(locked_btn != null, "Gesperrte Mission in der Liste vorhanden")
	if locked_btn != null:
		await _real_click(locked_btn.get_global_rect().get_center(), hq.get_root_control().size)
		await _wait_real(0.65)
	expect(hq.get_selected_mission_id() == "glacier_fortress", "Gesperrte Mission auswählbar")
	var locked_text := hq.get_panel_text()
	expect(locked_text.contains("GESPERRT"), "Besprechung kennzeichnet die Mission als gesperrt")
	expect(hq.get_start_mission_button() != null and hq.get_start_mission_button().disabled, "Startknopf für gesperrte Mission deaktiviert")
	await capture("06_besprechung_gesperrt.png")
	if hq.get_start_mission_button() != null:
		await _real_click(hq.get_start_mission_button().get_global_rect().get_center(), hq.get_root_control().size)
	await _wait_real(0.4)
	expect(not game.is_playing() and game.is_headquarters_open(), "Gesperrte Mission startet nicht über das Hauptquartier")
	expect(hq.get_selected_mission_id() == "glacier_fortress", "Gesperrte Mission bleibt gesperrt")
	# Zurueck auf die freie Mission und Panel schliessen.
	hq.select_mission("echo_base")
	await _wait_real(0.3)
	await _real_click(hq.get_panel_close_button().get_global_rect().get_center(), hq.get_root_control().size)
	await _wait_real(0.55)
	expect(hq.get_open_panel() == "" and hq.get_hotspot_button("units").visible, "Panel geschlossen, Hotspots wieder sichtbar")

	# --- 5: Einheiten-Informationsbereich ------------------------------------
	await _real_click(hq.get_hotspot_center("units"), hq.get_root_control().size)
	await _wait_real(0.75)
	expect(hq.get_open_panel() == "units", "Einheitenbereich geöffnet")
	var unit_text := hq.get_panel_text()
	for type_id in ["ahsoka", "anakin", "clone_trooper", "clone_heavy"]:
		expect(hq.get_unit_card(type_id) != null, "Einheitenkarte %s vorhanden" % type_id)
	expect(unit_text.contains("Ahsoka Tano") and unit_text.contains("Anakin Skywalker"), "Einheitenbereich zeigt Jedi-Karten")
	expect(unit_text.contains("Clone Trooper 501st") and unit_text.contains("Clone Trooper 212th"), "Einheitenbereich zeigt beide Klon-Einheiten")
	expect(unit_text.contains("AKTIVE FÄHIGKEIT") and unit_text.contains("SKILL TREE"), "Fähigkeiten und Skill-Tree-Hinweis erklärt")
	await capture("07_einheitenbereich.png")
	var heavy_card := hq.get_unit_card("clone_heavy")
	if heavy_card != null:
		await _real_click(heavy_card.get_global_rect().get_center(), hq.get_root_control().size)
		await _wait_real(0.65)
	expect(hq.get_selected_unit_id() == "clone_heavy", "Clone Trooper 212th ausgewählt")
	var heavy_text := hq.get_panel_text()
	expect(heavy_text.contains("Clone Trooper 212th") and heavy_text.contains("212. Legion"), "Detail nennt Name und Fraktion")
	expect(heavy_text.contains("ROLLE IM KAMPF") and heavy_text.contains("Schwere Waffeninfanterie"), "Detail nennt Rolle im Kampf")
	expect(heavy_text.contains("BESCHREIBUNG") and heavy_text.contains("AKTIVE FÄHIGKEIT"), "Detail nennt Beschreibung und Fähigkeit")
	expect(heavy_text.contains("keine Einheitenprogression"), "Kein Progressionselement im HQ-Einheitenbereich")
	await capture("08_einheiten_212th.png")
	await _real_click(hq.get_panel_close_button().get_global_rect().get_center(), hq.get_root_control().size)
	await _wait_real(0.55)

	# --- 6: Schiffsstation ---------------------------------------------------
	await _real_click(hq.get_hotspot_center("ship"), hq.get_root_control().size)
	await _wait_real(0.75)
	expect(hq.get_open_panel() == "ship", "Schiffsstation geöffnet")
	var ship_text := hq.get_panel_text()
	expect(ship_text.contains("RSS Venator") and ship_text.contains("Venator-Klasse"), "Schiffsinfo nennt Name und Klasse")
	expect(ship_text.contains("EINSATZBEREIT") and ship_text.contains("Einsatzbereit"), "Schiffsinfo nennt Einsatzstatus")
	expect(ship_text.contains("TECHNISCHE ECKDATEN") and ship_text.contains("4× Fusions-Ionentriebwerke"), "Technische Eckdaten sichtbar")
	expect(ship_text.contains("keine Schiffs-Upgrades"), "Schiffsstation ist rein informativ")
	await capture("09_schiffsstation.png")
	await _real_click(hq.get_panel_close_button().get_global_rect().get_center(), hq.get_root_control().size)
	await _wait_real(0.55)

	# --- 7: Einstellungen aus dem HQ -----------------------------------------
	await _real_click(hq.get_settings_button().get_global_rect().get_center(), hq.get_root_control().size)
	await _wait_real(0.75)
	expect(game.settings_panel.is_open(), "Einstellungen öffnen sich aus dem Hauptquartier")
	expect(not hq._input_enabled, "HQ-Eingaben während der Einstellungen gesperrt")
	await capture("10_hq_einstellungen.png")
	game.settings_panel.press_cancel()
	await _wait_real(0.55)
	expect(not game.settings_panel.is_open(), "Einstellungen geschlossen")
	expect(hq._input_enabled and game.is_headquarters_open(), "HQ nach Einstellungen wieder bedienbar")

	# --- 8: Hauptmenue und Rueckkehr ins HQ ----------------------------------
	await _real_click(hq.get_back_button().get_global_rect().get_center(), hq.get_root_control().size)
	await _wait_real(1.3)
	expect(game.is_in_menu() and game.main_menu.is_open() and not game.is_headquarters_open(), "Hauptmenü-Knopf führt zurück ins Hauptmenü")
	expect(not hq.visible and hq.get_viewport_node().render_target_update_mode == SubViewport.UPDATE_DISABLED, "HQ entladen/deaktiviert im Hauptmenü")
	expect(game.audio.get_ambience_state() == "menu", "Menü-Ambience nach Rückkehr aktiv")
	expect(_count_instances("Headquarters") == 1 and _count_instances("AudioManager") == 1, "Keine doppelten Manager nach Szenenwechsel")
	game._on_menu_start_pressed()
	await _wait_real(1.2)
	expect(game.is_headquarters_open() and hq.get_progress_text() == "0 / 6 MISSIONEN · 0 %", "Erneuter Start öffnet das Hauptquartier mit erhaltenem Stand")

	# --- 9: Mission aus der Besprechung starten -------------------------------
	await _real_click(hq.get_hotspot_center("briefing"), hq.get_root_control().size)
	await _wait_real(0.75)
	expect(hq.get_selected_mission_id() == "echo_base", "Echo Base für Missionsstart ausgewählt")
	var start_btn := hq.get_start_mission_button()
	expect(start_btn != null and not start_btn.disabled, "Missionsstart-Knopf aktiv")
	if start_btn != null:
		await _real_click(start_btn.get_global_rect().get_center(), hq.get_root_control().size)
	await _wait_real(1.9)
	expect(game.is_playing() and game.current_level_id == "echo_base", "Mission startet über die bestehende Startlogik")
	expect(not game.is_headquarters_open() and not game.galaxy_selection.is_open(), "HQ und Auswahl nach Missionsstart geschlossen")
	expect(hq.get_viewport_node().render_target_update_mode == SubViewport.UPDATE_DISABLED, "HQ-SubViewport nach Start deaktiviert")
	expect(game.audio.get_ambience_state() == "gameplay", "Gameplay-Ambience nach Missionsstart aktiv")
	expect(_count_instances("Headquarters") == 1, "Kein doppeltes Hauptquartier während der Mission")
	game.wave_manager.set_physics_process(false)
	game._autostart = false
	await _wait_real(0.9)
	await capture("11_mission_gestartet.png")

	# --- 10: Ergebnisbildschirm und Rueckkehr ins Hauptquartier ---------------
	game._battle_time = 154.0
	game.wave_manager.current_wave = 10
	game._finish_battle(true)
	await _wait_real(1.2)
	expect(game.is_game_over() and game.is_victory(), "Echo Base gewonnen")
	expect(game.hud.is_end_overlay_visible(), "Ergebnisbildschirm bleibt sichtbar")
	var end_btn := game.hud.get_end_campaign_button()
	expect(end_btn != null and end_btn.text == "Hauptquartier", "Ergebnisbildschirm bietet Rückkehr ins Hauptquartier")
	await capture("12_ergebnis_nach_mission.png")
	if end_btn != null:
		await _real_click(end_btn.get_global_rect().get_center(), game.hud.get_viewport().get_visible_rect().size)
	await _wait_real(1.5)
	expect(game.is_in_menu() and game.is_headquarters_open() and not game.is_playing(), "Rückkehr ins Hauptquartier nach der Mission")
	expect(hq.get_progress_text() == "1 / 6 MISSIONEN · 17 %", "Hauptquartier zeigt aktualisierten Fortschritt (1/6)")
	expect(hq.get_open_panel() == "" and hq.get_hotspot_button("briefing").visible, "Hauptquartier nach Mission mit Hotspots")
	await _wait_real(0.35)
	await capture("13_hq_nach_mission.png")

	# Besprechung zeigt Medaille, Bestzeit und Freischaltung aus CampaignProgress.
	await _real_click(hq.get_hotspot_center("briefing"), hq.get_root_control().size)
	await _wait_real(0.75)
	var post_hint := hq.get_selected_mission_id()
	expect(post_hint == "whiteout_canyon", "Besprechung schlägt die nächste freie Mission vor (%s)" % post_hint)
	var echo_btn := hq.get_mission_button("echo_base")
	if echo_btn != null:
		await _real_click(echo_btn.get_global_rect().get_center(), hq.get_root_control().size)
		await _wait_real(0.65)
	var post_text := hq.get_panel_text()
	expect(hq.get_selected_mission_id() == "echo_base", "Abgeschlossene Mission in der Besprechung wählbar")
	expect(post_text.contains("Stufe") and post_text.contains("02:34"), "Besprechung zeigt Medaille und Bestzeit (02:34)")
	expect(post_text.contains("BESTZEIT") and post_text.contains("BESTE LEBEN"), "Besprechung zeigt Bestwerte")
	expect(hq.get_start_mission_button() != null and not hq.get_start_mission_button().disabled, "Abgeschlossene Mission bleibt startbar")
	await capture("14_hq_besprechung_nach_sieg.png")
	await _real_click(hq.get_panel_close_button().get_global_rect().get_center(), hq.get_root_control().size)
	await _wait_real(0.55)
	_perf.append(await _measure_perf("hq_nach_sieg"))

	for line in _perf:
		print(line)
	print("QA_SUMMARY shots=14 perf=%d failures=%d" % [_perf.size(), failures.size()])


# --- Helfer -------------------------------------------------------------------

func _count_instances(cls_label: String) -> int:
	var n := 0
	for child in game.get_children():
		var matched := false
		if cls_label == "Headquarters":
			matched = child is Headquarters
		elif cls_label == "GalaxySelection":
			matched = child is GalaxySelection
		elif cls_label == "AudioManager":
			matched = child is AudioManager
		if matched:
			n += 1
	return n


func _wait_real(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func _wait_galaxy(screen: GalaxySelection, state_name: String, timeout: float) -> void:
	var elapsed := 0.0
	while elapsed < timeout and screen.get_state_name() != state_name:
		await _wait_real(0.05)
		elapsed += 0.05


func _hover(hq: Headquarters, id: String) -> void:
	await _real_move(hq.get_hotspot_center(id), Vector2.ZERO, false, hq.get_root_control().size)
	await wait_frames(2)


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


## Misst Bildrate, Frame-Zeiten und Draw Calls ueber eine ruhige Messstrecke.
func _measure_perf(label: String) -> String:
	for i in 12:
		await process_frame
	var samples: Array[float] = []
	var draw_sum := 0.0
	var prim_sum := 0.0
	var frames := 100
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
	var line := "QA_PERF %s fps=%.1f avg_ms=%.2f p95_ms=%.2f draw_calls=%.0f primitives=%.0f" % [
		label, fps, avg_ms, p95_ms, draw_sum / float(frames), prim_sum / float(frames),
	]
	print(line)
	return line
