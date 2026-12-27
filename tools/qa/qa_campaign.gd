extends "res://tools/qa/qa_base.gd"
## Holografisches Planetennavigationssystem – Fenster-QA (1920x1080).
## Prueft Projektor-Aktivierung, drei Planeten, Platzhalterstatus, Zoom, Rotation
## (Achsen, Richtungswechsel, Traegheit, Stillstand), Marker, Rueckseite,
## Verbindungslinie/Detailkarte, gesperrte/abgeschlossene Mission, Missionsstart,
## Rueckkehr, Planetwechsel zu Platzhaltern und zurueck zu Hoth samt Fortschritt.
## Aufruf: tools/qa/run_qa.ps1 -Scenario campaign -OutDir <ordner>

const LEVEL_IDS: Array[String] = [
	"echo_base", "whiteout_canyon", "frozen_lake",
	"abandoned_iceworks", "shattered_ridge", "glacier_fortress",
]

var _perf: Array[String] = []


func run_scenario() -> void:
	game._progress = CampaignProgress.new()
	var screen: GalaxySelection = game.galaxy_selection
	screen.set_progress(game._progress)
	await wait_seconds(0.30)

	# --- 1: Start ueber Hauptmenue, Projektor-Aktivierung -------------------
	var start_btn := game.main_menu.get_button("start")
	await _real_click(start_btn.get_global_rect().get_center())
	await wait_seconds(0.42)
	expect(screen.is_open(), "Auswahl nach echtem Klick auf SPIELEN geoeffnet")
	expect(screen.get_state_name() == "ACTIVATING", "Projektor startet im Aktivierungszustand")
	var projector: HologramProjector = screen.get_projector()
	expect(projector.activation > 0.10 and projector.activation < 0.95, "Aktivierung laeuft (%.2f)" % projector.activation)
	await capture("01a_projektor_aktivierung.png")
	await _wait_state(screen, "OVERVIEW", 4.5)
	expect(screen.get_state_name() == "OVERVIEW", "Projektor im Uebersichtszustand aktiv")
	await wait_seconds(0.25)
	expect(projector.chip_glow() > 0.95 and projector.beam_visual_energy() > 0.95, "Projektor voll aktiv")
	expect(screen.get_planet_by_id("hoth") != null and screen.get_planet_by_id("unknown_02") != null and screen.get_planet_by_id("unknown_03") != null, "drei Planeten geladen")
	var styles := {}
	for pid in ["hoth", "unknown_02", "unknown_03"]:
		styles[str(screen.get_planet_by_id(pid).profile.get("style", ""))] = true
	expect(styles.size() == 3 and styles.has("ice") and styles.has("desert") and styles.has("verdant"), "drei unterschiedliche Planetstile")
	expect(screen.get_active_planet_id() == "hoth" and screen.get_selected_planet() == "", "Hoth initial aktiv, Systemansicht offen")
	expect(screen.get_visible_marker_ids().is_empty(), "in der Systemansicht keine Missionspunkte")
	expect(screen.get_overview_panel().visible and not screen.get_zoom_panel().visible and not screen.get_placeholder_panel().visible, "Systemdaten sichtbar, Fokuspanels aus")
	expect(screen.get_planet_entry("hoth") != null and screen.get_planet_entry("unknown_02") != null and screen.get_planet_entry("unknown_03") != null, "drei waehlbare Planetenkarten")
	await capture("01_gesamtansicht_projektor.png")
	await capture("02_hoth_ruhezustand.png")
	_perf.append(await _measure_perf("uebersicht_idle"))

	# --- 2: Hoth per Klick auf den aktiven Planeten oeffnen -----------------
	var hoth: PlanetProjection = screen.get_planet()
	var overview_scale := hoth.scale.x
	await _real_click(screen._planet_center_screen())
	await wait_frames(3)
	expect(screen.get_state_name() == "ZOOMING", "Klick auf Hoth startet weichen Zoom")
	expect(screen.get_selected_planet() == "hoth", "Hoth ausgewaehlt")
	await wait_seconds(0.50)
	await capture("03a_zoom_verlauf.png")
	await _wait_state(screen, "ZOOMED", 3.0)
	await wait_seconds(0.35)
	expect(screen.get_state_name() == "ZOOMED", "Zoom zu Hoth abgeschlossen")
	expect(hoth.scale.x > overview_scale * 1.4, "Hoth deutlich vergroessert (%.2f -> %.2f)" % [overview_scale, hoth.scale.x])
	expect(screen.get_zoom_panel().visible and not screen.get_overview_panel().visible, "Missionskontrolle sichtbar")
	expect(screen.get_visible_marker_ids().size() == 6, "alle sechs Missionspunkte sichtbar")
	for id in LEVEL_IDS:
		expect(screen.get_marker_screen(id).get("fade", 0.0) > 0.30, "Marker %s auf Vorderseite" % id)
		expect(screen.get_planet().get_marker(id) != null, "Marker %s existiert" % id)
	await capture("03_hoth_vergroessert.png")
	await capture("08_sechs_missionspunkte.png")
	_perf.append(await _measure_perf("hoth_zoom_idle"))

	# --- 3: Rotation mit linker Maus, Achsen, Traegheit ----------------------
	var planet: PlanetProjection = screen.get_planet()
	_reset_orientation(planet)
	await wait_frames(3)
	var yaw0 := planet.yaw()
	var pitch0 := planet.pitch()
	var echo_before := screen.get_marker_screen_pos("echo_base")
	await _real_drag(_free_planet_point(screen), Vector2(110.0, 0.0), 8)
	await wait_seconds(0.10)
	var yaw1 := planet.yaw()
	expect(yaw1 > yaw0 + 0.35, "horizontales Ziehen dreht um Y (%.2f -> %.2f)" % [yaw0, yaw1])
	expect(absf(planet.pitch() - pitch0) < 0.012, "horizontales Ziehen aendert Neigung nicht")
	expect(screen.get_marker_screen_pos("echo_base").distance_to(echo_before) > 15.0, "Marker rotieren mit der Oberflaeche")
	var anchor_echo: Vector3 = planet.get_marker("echo_base").anchor_world()
	var scale_xy := screen._screen_scale_xy()
	var projected := screen._view_rect.position + Vector2(screen._camera.unproject_position(anchor_echo).x * scale_xy.x, screen._camera.unproject_position(anchor_echo).y * scale_xy.y)
	expect(projected.distance_to(screen.get_marker_screen_pos("echo_base")) < 1.2, "Marker bleibt exakt auf der Oberflaeche verankert")
	await capture("07a_rotation_horizontal.png")
	var vel_release := planet.controller.velocity.length()
	expect(vel_release > 0.10, "dezente Traegheit nach Loslassen aktiv (%.2f rad/s)" % vel_release)
	await wait_seconds(0.25)
	var vel_later := planet.controller.velocity.length()
	expect(vel_later < vel_release, "Traegheit klingt gleichmaessig ab (%.2f -> %.2f)" % [vel_release, vel_later])
	await wait_seconds(2.4)
	expect(planet.controller.velocity.length() < 0.0001, "Planet kommt kontrolliert zum Stillstand")
	var yaw_still := planet.yaw()
	await wait_seconds(0.25)
	expect(absf(planet.yaw() - yaw_still) < 0.0001, "kein Dauerlauf nach Stillstand")

	# Vertikales Ziehen: nur Pitch, danach horizontales Ziehen (Richtungswechsel)
	var yaw_before_v := planet.yaw()
	var pitch_before_v := planet.pitch()
	await _real_drag(_free_planet_point(screen), Vector2(0.0, 70.0), 7)
	await wait_seconds(0.08)
	expect(planet.pitch() > pitch_before_v + 0.15, "vertikales Ziehen kippt um X (%.2f -> %.2f)" % [pitch_before_v, planet.pitch()])
	expect(absf(planet.yaw() - yaw_before_v) < 0.035, "vertikales Ziehen dreht nicht seitlich")
	await capture("07b_rotation_vertikal.png")
	await _wait_still(planet)
	var pitch_tilted := planet.pitch()
	var yaw_tilted := planet.yaw()
	await _real_drag(_free_planet_point(screen), Vector2(-90.0, 0.0), 6)
	await wait_seconds(0.06)
	expect(planet.yaw() < yaw_tilted - 0.25, "Richtungswechsel horizontal funktioniert")
	expect(absf(planet.pitch() - pitch_tilted) < 0.010, "horizontales Ziehen bleibt nach Kippen sauber (kein Rollen/Achsenwechsel)")
	await capture("07c_rotation_nach_kippen_links.png")
	await _wait_still(planet)

	# --- 4: Marker-Hover, Auswahl, Linie, Detailkarte -----------------------
	_reset_orientation(planet)
	await wait_frames(4)
	await wait_seconds(0.12)
	var echo_pos := screen.get_marker_screen_pos("echo_base")
	await _real_move(echo_pos, Vector2.ZERO, false)
	await wait_seconds(0.18)
	expect(screen.get_hovered_mission() == "echo_base", "Hover auf Missionspunkt erkannt")
	await capture("09a_hover_missionspunkt.png")
	await _real_click(echo_pos)
	await wait_seconds(0.95)
	var card: MissionDetailCard = screen.get_card()
	var connector: GalaxyConnector = screen.get_connector()
	expect(screen.get_selected_mission() == "echo_base", "Klick auf Marker waehlt Echo Base")
	expect(card.is_showing() and card.get_displayed_level_id() == "echo_base", "Detailkarte zeigt Echo Base Perimeter")
	expect(connector._active, "Verbindungslinie aktiv")
	expect(connector.get_connector_reveal() > 0.6, "Verbindungslinie sichtbar aufgebaut")
	var path := connector.build_path()
	expect(path.size() > 3 and path[0].distance_to(screen.get_marker_screen_pos("echo_base")) < 0.8, "Linie startet am ausgewaehlten Marker")
	var card_anchor := screen._card_anchor_screen()
	expect(path[path.size() - 1].distance_to(card_anchor) < 1.2, "Linie endet am Kartenanker")
	# Ab der Orbit-Schiene (Pfadindex 2) darf kein Punkt in die Planetenscheibe eintauchen;
	# nur das erste radiale Teilstueck verbindet den Marker auf der Vorderseite mit der Schiene.
	var rail_min := 9999.0
	for pi in range(2, path.size()):
		rail_min = minf(rail_min, path[pi].distance_to(screen._planet_center_screen()))
	var rail_need := screen._planet_screen_radius() + GalaxyConnector.RAIL_PAD - 3.0
	expect(rail_min >= rail_need, "Linie bleibt ab der Schiene ausserhalb der Planetenscheibe (min %.1f >= %.1f px)" % [rail_min, rail_need])
	expect(str(card.get_details().get("name", "")) == "Echo Base Perimeter", "Kartenname korrekt")
	expect(card.get_preview_texture() != null and card.get_preview_texture().resource_path.ends_with("assets/galaxy/previews/echo_base.png"), "echtes Levelvorschaubild geladen")
	expect(not card.is_start_disabled(), "freigeschaltete Mission startbar")
	await capture("09_missionspunkt_ausgewaehlt.png")
	await capture("10_verbindungslinie_detailkarte.png")
	_perf.append(await _measure_perf("karte_und_linie_offen"))

	# Rotation bei offener Karte: Linie folgt dem Marker, Karte bleibt verbunden.
	var anchor_before := screen.get_marker_screen_pos("echo_base")
	await _real_drag(_free_planet_point(screen), Vector2(46.0, 0.0), 6)
	await wait_seconds(0.08)
	expect(screen.get_selected_mission() == "echo_base" and card.is_showing() and not card.is_occluded(), "Karte bleibt bei leichter Rotation offen")
	expect(screen.get_marker_screen_pos("echo_base").distance_to(anchor_before) > 8.0, "Marker bewegt sich unter Rotation")
	expect(connector._active and connector._marker_pos.distance_to(screen.get_marker_screen_pos("echo_base")) < 0.8, "Verbindungslinie folgt Marker exakt")
	await capture("10b_rotation_mit_karte_und_linie.png")
	await _wait_still(planet)
	# Karte per Klick auf freie Planetenflaeche schliessen.
	await _real_click(_free_planet_point(screen))
	await wait_seconds(0.35)
	expect(screen.get_selected_mission().is_empty(), "Klick auf freie Flaeche schliesst die Mission")
	expect(screen.get_zoom_panel().visible and not card.is_showing(), "Missionskontrolle kehrt zurueck")

	# --- 5: Rueckseite: Karte/Linie aus, Alternativhinweis, Fokusknopf -------
	_reset_orientation(planet)
	await wait_frames(4)
	await wait_seconds(0.12)
	await _real_click(screen.get_marker_screen_pos("frozen_lake"))
	await wait_seconds(0.85)
	expect(screen.get_selected_mission() == "frozen_lake" and card.is_showing(), "Frozen Lake Crossing ausgewaehlt")
	for i in 6:
		if screen._selected_on_back:
			break
		await _real_drag(_free_planet_point(screen), Vector2(150.0, 0.0), 8)
		await _wait_still(planet)
		await wait_frames(3)
	expect(screen._selected_on_back, "ausgewaehlter Punkt auf der Rueckseite erkannt")
	expect(not connector._active, "Verbindungslinie auf der Rueckseite aus")
	expect(card.is_occluded() and not card.visible, "Detailkarte auf der Rueckseite ausgeblendet")
	expect(screen.get_backside_notice().visible, "Alternativhinweis auf der Rueckseite sichtbar")
	expect(not screen.get_zoom_panel().visible, "kein doppeltes Kontextpanel")
	await capture("09c_rueckseite_hinweis.png")
	await _real_click(screen.get_backside_button().get_global_rect().get_center())
	await wait_seconds(1.0)
	expect(not screen._selected_on_back and not card.is_occluded(), "ZUR MISSION DREHEN dreht Marker zur Kamera")
	expect(connector._active and card.visible and card.is_showing(), "Karte und Linie wiederhergestellt")
	expect(screen.get_marker_screen("frozen_lake").get("facing", 0.0) > 0.45, "Marker zeigt zur Kamera")
	await capture("09d_rueckseite_fokus.png")
	_reset_orientation(planet)
	await wait_frames(4)
	await wait_seconds(0.15)
	expect(not screen._selected_on_back and connector._active, "Zurueckdrehen stellt Karte und Linie wieder her")
	await _real_click(_free_planet_point(screen))
	await wait_seconds(0.35)

	# --- 6: Gesperrtes Level ------------------------------------------------
	await _real_click(screen.get_marker_screen_pos("whiteout_canyon"))
	await wait_seconds(0.9)
	expect(card.get_displayed_level_id() == "whiteout_canyon" and str(card.get_details().get("status", "")) == "locked", "Whiteout Canyon ist gesperrt")
	expect(card.is_start_disabled() and card.get_start_button().text.contains("GESPERRT"), "Startknopf fuer gesperrtes Level deaktiviert")
	expect(str(screen.get_marker_screen("whiteout_canyon").get("status", "")) == "locked", "Marker-Status gesperrt")
	await capture("11_gesperrtes_level.png")
	await _real_click(_free_planet_point(screen))
	await wait_seconds(0.35)

	# --- 7: Abgeschlossenes Level ------------------------------------------
	game._progress.complete("hoth", "echo_base", {
		"best_wave": 10, "lives_left": 15, "medals": 5, "rating": "A", "rating_score": 520,
		"objectives": {"base_defender": true},
	})
	screen.refresh_progress()
	await wait_frames(4)
	expect(str(screen.get_marker_meta("echo_base").get("status", "")) == "completed", "Fortschritt: Echo Base abgeschlossen")
	expect(str(screen.get_marker_meta("whiteout_canyon").get("status", "")) == "available", "Whiteout Canyon jetzt verfuegbar")
	await _real_click(screen.get_marker_screen_pos("echo_base"))
	await wait_seconds(0.95)
	expect(screen.get_selected_mission() == "echo_base" and str(card.get_details().get("status", "")) == "completed", "Echo Base abgeschlossen ausgewaehlt")
	expect(str(card.get_details().get("record_text", "")).contains("Abgeschlossen") and str(card.get_details().get("record_text", "")).contains("Wertung"), "Bestwertung auf der Karte sichtbar")
	expect(not card.is_start_disabled(), "abgeschlossenes Level bleibt startbar")
	expect(planet.get_marker("echo_base").visible, "abgeschlossener Marker sichtbar")
	await capture("12_abgeschlossenes_level.png")

	# --- 8: Mission starten ------------------------------------------------
	await _real_click(card.get_start_button().get_global_rect().get_center())
	await wait_frames(5)
	expect(game.is_playing(), "Mission startet ueber MISSION STARTEN")
	expect(game.get_current_level_id() == "echo_base", "richtiges Level geladen (echo_base)")
	expect(game._faction_id == "hoth_arctic", "Kampagnendaten korrekt uebergeben")
	expect(not screen.is_open() and not game.is_campaign_open(), "Auswahl nach Start geschlossen")
	game.wave_manager.set_physics_process(false)
	game._autostart = false
	await wait_seconds(0.85)
	expect(game.hud.visible, "Spiel-HUD sichtbar")
	await capture("13_mission_start.png")

	# --- 9: Rueckkehr zur Kampagne nach der Partie --------------------------
	game._finish_battle(false)
	await wait_seconds(0.35)
	expect(game.hud.is_end_overlay_visible(), "End-Overlay nach Partie sichtbar")
	var campaign_btn := game.hud.get_end_campaign_button()
	expect(campaign_btn != null, "Kampagnenkarte-Knopf vorhanden")
	if campaign_btn != null:
		await _real_click(campaign_btn.get_global_rect().get_center())
	await _wait_state(screen, "OVERVIEW", 4.0)
	await wait_seconds(0.25)
	expect(screen.is_open() and screen.get_state_name() == "OVERVIEW", "Kampagnenkarte wieder geoeffnet")
	expect(screen.get_active_planet_id() == "hoth" and screen.get_selected_mission().is_empty(), "Hoth aktiv, keine Mission vorausgewaehlt")
	expect(not card.is_showing() and not connector._active and screen.get_visible_marker_ids().is_empty(), "keine Altlasten von Karte/Linie/Markern")
	expect(str(screen.get_marker_meta("echo_base").get("status", "")) == "completed", "Fortschritt nach Rueckkehr erhalten")
	expect(str(screen.get_marker_meta("whiteout_canyon").get("status", "")) == "available", "Freischaltung erhalten")
	await capture("13b_nach_partie.png")

	# --- 10: Platzhalter 02 in der Systemansicht waehlen und oeffnen --------
	var flank02: Vector2 = screen._planet_screen_geom(screen.get_planet_by_id("unknown_02")).get("center", Vector2.ZERO)
	await _real_click(flank02)
	await wait_frames(3)
	expect(screen.get_state_name() == "SWITCHING", "Klick auf Nebenplanet startet Wechsel")
	await wait_seconds(0.45)
	await capture("06a_wechsel_hoth_zu_02.png")
	await _wait_state(screen, "OVERVIEW", 3.0)
	await wait_seconds(0.2)
	expect(screen.get_active_planet_id() == "unknown_02" and screen.get_selected_planet() == "", "System 02 in der Systemansicht aktiv")
	expect(screen.get_overview_panel().visible and screen._overview_name_label.text.contains("UNBEKANNTES SYSTEM 02"), "Systemdaten zeigen UNBEKANNTES SYSTEM 02")
	expect(screen._overview_placeholder_block.visible and not screen._overview_progress_block.visible, "Platzhalterhinweis statt Fortschritt")
	expect(not CampaignData.has_planet("unknown_02") and CampaignData.level_ids_for("unknown_02").is_empty(), "Platzhalter 02 hat keine Kampagnendaten")
	await capture("06b_system02_uebersicht.png")
	# Aktiven Platzhalter oeffnen (Aktionsknopf der Systemdaten)
	await _real_click(screen._overview_action_button.get_global_rect().get_center())
	await wait_frames(3)
	expect(screen.get_state_name() == "ZOOMING", "Platzhalter 02 wird fokussiert")
	await wait_seconds(0.50)
	await capture("04a_planet02_zoomverlauf.png")
	await _wait_state(screen, "ZOOMED", 3.0)
	await wait_seconds(0.35)
	expect(screen.get_state_name() == "ZOOMED" and screen.get_selected_planet() == "unknown_02", "System 02 vergroessert und zentriert")
	var p02: PlanetProjection = screen.get_planet()
	expect(p02.planet_id == "unknown_02" and p02.profile.get("style", "") == "desert", "Wuestenplanet 02 aktiv")
	expect(screen.get_placeholder_panel().visible and not screen.get_zoom_panel().visible, "Platzhalterpanel sichtbar, kein Missionspanel")
	expect(screen.get_visible_marker_ids().is_empty() and screen._marker_meta.size() == 6, "keine Missionsmarker auf Platzhalter")
	expect(screen._placeholder_headline_label.text == "PLANET NOCH NICHT VERFÜGBAR", "Status PLANET NOCH NICHT VERFÜGBAR angezeigt")
	expect(screen._placeholder_text_label.text.contains("noch nicht vollständig kartiert"), "Platzhaltertext angezeigt")
	expect(not card.is_showing() and not card.visible, "kein Startbutton auf Platzhalter")
	expect(screen.get_placeholder_panel().find_children("*", "Button", true, false).size() == 1, "Platzhalterpanel hat nur Zurueck-Knopf")
	await capture("04_planet02_ausgewaehlt.png")
	# Platzhalter drehen
	var p02_yaw := p02.yaw()
	var p02_pitch := p02.pitch()
	await _real_drag(_free_planet_point(screen), Vector2(90.0, 26.0), 7)
	await wait_seconds(0.08)
	expect(absf(p02.yaw() - p02_yaw) > 0.3 and absf(p02.pitch() - p02_pitch) > 0.08, "Platzhalter 02 laesst sich horizontal und vertikal drehen")
	await capture("04b_planet02_gedreht.png")
	await _wait_still(p02)
	# Zoom per Mausrad
	var z_before := screen.get_zoom_display()
	var center_before := screen._planet_center_screen()
	var scale_before := p02.scale.x
	await _real_wheel(_free_planet_point(screen), true)
	await wait_seconds(0.40)
	expect(screen.get_zoom_target() > 1.05 and screen.get_zoom_display() > 1.02, "Mausrad zoomt hinein (%.2f -> %.2f)" % [z_before, screen.get_zoom_display()])
	expect(p02.scale.x > scale_before * 1.015, "Planetenskala folgt Zoom weich")
	expect(screen._planet_center_screen().distance_to(center_before) < 2.0, "Planet verliert Mittelpunkt beim Zoom nicht")
	await _real_wheel(_free_planet_point(screen), true)
	await _real_wheel(_free_planet_point(screen), true)
	await _real_wheel(_free_planet_point(screen), true)
	await wait_seconds(0.35)
	expect(screen.get_zoom_target() <= GalaxySelection.ZOOM_MAX + 0.001, "Zoom bleibt begrenzt (%.2f)" % screen.get_zoom_target())
	await capture("04c_planet02_zoom.png")
	for i in 5:
		await _real_wheel(_free_planet_point(screen), false)
	await wait_seconds(0.35)
	expect(screen.get_zoom_target() <= 1.001 and screen.get_zoom_display() < 1.02, "Mausrad zoomt wieder heraus (Ziel %.2f)" % screen.get_zoom_target())

	# --- 11: Weiter zu Platzhalter 03 (Wechselanimation in der Fokusansicht) -
	await _real_click(screen.get_next_button().get_global_rect().get_center())
	await wait_frames(3)
	expect(screen.get_state_name() == "SWITCHING" and screen.get_active_planet_id() == "unknown_03", "Weiter-Knopf wechselt zu System 03")
	await wait_seconds(0.42)
	await capture("06c_wechsel_02_zu_03.png")
	await _wait_state(screen, "ZOOMED", 3.0)
	await wait_seconds(0.30)
	expect(screen.get_state_name() == "ZOOMED" and screen.get_selected_planet() == "unknown_03", "System 03 fokussiert")
	var p03: PlanetProjection = screen.get_planet()
	expect(p03.planet_id == "unknown_03" and p03.profile.get("style", "") == "verdant", "Ozeanplanet 03 aktiv")
	expect(screen.get_placeholder_panel().visible and screen._placeholder_system_label.text.contains("UNBEKANNTES SYSTEM 03"), "Platzhalterpanel zeigt System 03")
	expect(screen.get_visible_marker_ids().is_empty(), "keine Missionsmarker auf Platzhalter 03")
	await capture("05_planet03_ausgewaehlt.png")
	var p03_yaw := p03.yaw()
	var p03_pitch := p03.pitch()
	await _real_drag(_free_planet_point(screen), Vector2(72.0, -22.0), 6)
	await wait_seconds(0.08)
	expect(absf(p03.yaw() - p03_yaw) > 0.2 and absf(p03.pitch() - p03_pitch) > 0.06, "Platzhalter 03 laesst sich drehen")
	await capture("05b_planet03_gedreht.png")
	await _wait_still(p03)

	# --- 12: Rueckwechsel zu Hoth ueber die Planetenauswahl -----------------
	await _real_click(screen.get_planet_entry("hoth").get_global_rect().get_center())
	await wait_frames(3)
	expect(screen.get_state_name() == "SWITCHING" and screen.get_active_planet_id() == "hoth", "Hoth ueber Planetenauswahl zurueckgewaehlt")
	await _wait_state(screen, "ZOOMED", 3.2)
	await wait_seconds(0.95)
	expect(screen.get_state_name() == "ZOOMED" and screen.get_selected_planet() == "hoth", "Hoth wieder fokussiert")
	expect(screen.get_visible_marker_ids().size() == 6, "alle sechs Hoth-Marker nach Rueckwechsel sichtbar")
	for id in LEVEL_IDS:
		expect(screen.get_marker_screen(id).get("fade", 0.0) > 0.30, "Marker %s nach Rueckwechsel auf Vorderseite" % id)
	expect(absf(planet.yaw()) < 0.02 and absf(planet.pitch()) < 0.02, "Hoth-Ausrichtung nach Rueckwechsel zurueckgesetzt")
	expect(str(screen.get_marker_meta("echo_base").get("status", "")) == "completed", "Echo Base weiterhin abgeschlossen")
	expect(str(screen.get_marker_meta("whiteout_canyon").get("status", "")) == "available", "Whiteout Canyon weiterhin freigeschaltet")
	expect(screen.get_zoom_panel().visible and not screen.get_placeholder_panel().visible, "Missionskontrolle wieder sichtbar")
	await capture("08b_hoth_nach_platzhalterwechsel.png")

	# --- 13: Rueckkehr Systemansicht, Platzhalterwechsel in Uebersicht, Menue -
	await _real_click(screen.get_system_view_button().get_global_rect().get_center())
	await wait_frames(3)
	expect(screen.get_state_name() == "RETURNING", "Systemansicht-Knopf startet Rueckkehr")
	await wait_seconds(0.45)
	await capture("06d_rueckkehr_systemansicht.png")
	await _wait_state(screen, "OVERVIEW", 3.0)
	await wait_seconds(0.2)
	expect(screen.get_state_name() == "OVERVIEW" and screen.get_active_planet_id() == "hoth", "Systemansicht mit Hoth aktiv")
	# Platzhalter in der Systemansicht durchklicken (02 -> 03 -> Hoth)
	var f02: Vector2 = screen._planet_screen_geom(screen.get_planet_by_id("unknown_02")).get("center", Vector2.ZERO)
	await _real_click(f02)
	await _wait_state(screen, "OVERVIEW", 2.5)
	await wait_seconds(0.15)
	expect(screen.get_active_planet_id() == "unknown_02", "System 02 in Uebersicht gewaehlt")
	var f03: Vector2 = screen._planet_screen_geom(screen.get_planet_by_id("unknown_03")).get("center", Vector2.ZERO)
	await _real_click(f03)
	await _wait_state(screen, "OVERVIEW", 2.5)
	await wait_seconds(0.15)
	expect(screen.get_active_planet_id() == "unknown_03", "System 03 in Uebersicht gewaehlt")
	await capture("06e_system03_uebersicht.png")
	var fh: Vector2 = screen._planet_screen_geom(screen.get_planet_by_id("hoth")).get("center", Vector2.ZERO)
	await _real_click(fh)
	await _wait_state(screen, "OVERVIEW", 2.5)
	await wait_seconds(0.2)
	expect(screen.get_active_planet_id() == "hoth", "Hoth in Uebersicht zurueckgewaehlt")
	expect(str(screen.get_marker_meta("echo_base").get("status", "")) == "completed", "Fortschritt in Uebersicht erhalten")
	# Zurueck ins Hauptmenue
	await _real_click(screen.get_back_button().get_global_rect().get_center())
	await wait_frames(3)
	expect(screen.get_state_name() == "DEACTIVATING", "Zurueck deaktiviert den Projektor")
	await wait_seconds(0.9)
	expect(not screen.is_open() and screen.get_state_name() == "CLOSED", "Auswahl geschlossen (CLOSED)")
	expect(game.main_menu.is_open() and game.is_in_menu(), "Hauptmenue wieder offen")
	expect(not screen.get_planet().is_processing(), "geschlossene Auswahl verarbeitet nicht")

	# --- 14: Erneut oeffnen: Fortschritt und Auswahl erhalten ---------------
	game.main_menu.get_button("start").pressed.emit()
	await _wait_state(screen, "OVERVIEW", 4.0)
	await wait_seconds(0.3)
	expect(screen.get_state_name() == "OVERVIEW", "erneutes Oeffnen erreicht Systemansicht")
	expect(screen.get_active_planet_id() == "hoth" and screen.get_selected_planet() == "", "Hoth aktiv, keine Mission vorausgewaehlt")
	expect(screen.get_visible_marker_ids().is_empty() and not card.is_showing() and not connector._active, "keine Altlasten beim erneuten Oeffnen")
	expect(str(screen.get_marker_meta("echo_base").get("status", "")) == "completed", "Fortschritt beim erneuten Oeffnen erhalten")
	expect(screen._planet_entries["hoth"]["sub_label"].text.contains("1/6"), "Planetenauswahl zeigt 1/6 Missionen")
	await capture("14_wiedereroeffnet.png")

	for line in _perf:
		print(line)
	print("QA_SUMMARY shots=26 perf=%d failures=%d" % [_perf.size(), failures.size()])


# --- Helfer -----------------------------------------------------------------

func expect(condition: bool, message: String) -> void:
	if condition:
		print("QA_CHECK ok %s" % message)
	else:
		failures.append(message)
		print("QA_CHECK FAIL %s" % message)


func _wait_state(screen: GalaxySelection, state_name: String, timeout: float) -> void:
	var elapsed := 0.0
	while elapsed < timeout and screen.get_state_name() != state_name:
		await wait_frames(2)
		elapsed += 1.0 / 60.0
	if screen.get_state_name() == state_name:
		await wait_frames(2)


func _wait_still(planet: PlanetProjection) -> void:
	var elapsed := 0.0
	while elapsed < 3.2 and planet.controller != null and planet.controller.velocity.length() > 0.001:
		await wait_frames(2)
		elapsed += 1.0 / 60.0
	await wait_frames(2)


func _reset_orientation(planet: PlanetProjection) -> void:
	if planet == null or planet.controller == null:
		return
	planet.controller.velocity = Vector2.ZERO
	planet.set_orientation(0.0, 0.0)


func _free_planet_point(screen: GalaxySelection) -> Vector2:
	var center := screen._planet_center_screen()
	if screen.get_state_name() == "ZOOMED" and screen.get_active_planet_id() == GalaxyPlanetData.PLANET_ID and not screen._marker_at(center).is_empty():
		for radius in [18.0, 28.0, 40.0, 54.0, 70.0]:
			for k in 20:
				var p := center + Vector2.from_angle(float(k) * TAU / 20.0) * float(radius)
				if screen._marker_at(p).is_empty():
					return p
	return center


func _root_logical_size() -> Vector2:
	return game.galaxy_selection.get_root_control().size


func _to_window(logical: Vector2) -> Vector2:
	var win := Vector2(DisplayServer.window_get_size())
	var logical_size := _root_logical_size()
	return Vector2(logical.x / logical_size.x * win.x, logical.y / logical_size.y * win.y)


func _real_move(logical: Vector2, delta: Vector2, held: bool) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = _to_window(logical)
	ev.global_position = ev.position
	ev.relative = _to_window(delta)
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	Input.warp_mouse(ev.position)
	Input.parse_input_event(ev)
	await wait_frames(1)


func _real_button(logical: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = _to_window(logical)
	ev.global_position = ev.position
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	Input.warp_mouse(ev.position)
	Input.parse_input_event(ev)
	await wait_frames(2)


func _real_click(logical: Vector2) -> void:
	await _real_move(logical, Vector2.ZERO, false)
	await _real_button(logical, true)
	await _real_button(logical, false)


func _real_drag(from: Vector2, delta: Vector2, steps: int) -> void:
	await _real_move(from, Vector2.ZERO, false)
	await _real_button(from, true)
	var prev := from
	for i in steps:
		var p := from + delta * (float(i + 1) / float(steps))
		await _real_move(p, p - prev, true)
		prev = p
	await _real_button(prev, false)


func _real_wheel(logical: Vector2, up: bool) -> void:
	await _real_move(logical, Vector2.ZERO, false)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
	ev.pressed = true
	ev.factor = 1.0
	ev.position = _to_window(logical)
	ev.global_position = ev.position
	Input.parse_input_event(ev)
	await wait_frames(1)
	# Auch das Loslassen senden: ein offener Rad-Press wuerde sonst den GUI-Mausfokus halten.
	var rel := InputEventMouseButton.new()
	rel.button_index = ev.button_index
	rel.pressed = false
	rel.position = ev.position
	rel.global_position = ev.position
	Input.parse_input_event(rel)
	await wait_frames(2)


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
