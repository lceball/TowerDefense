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

	# --- 0: Start ueber Hauptmenue oeffnet das Hauptquartier ----------------
	var start_btn := game.main_menu.get_button("start")
	await _real_click(start_btn.get_global_rect().get_center())
	await wait_seconds(1.30)
	expect(game.main_menu.is_station_panel_open(), "Kamerafahrt zur Taktikstation zeigt die Einsatzvorbereitung")
	var slot_btn := game.main_menu.get_station_button("slot_1")
	expect(slot_btn != null, "Speicherplatz 1 im Stationspanel waehlbar")
	if slot_btn != null:
		await _real_click(slot_btn.get_global_rect().get_center())
	await wait_seconds(1.40)
	expect(game.is_headquarters_open(), "Hauptquartier nach echtem Klick auf SPIELEN und Speicherplatzwahl geoeffnet")
	expect(game.get_active_slot() == 1, "Neue Kampagne nutzt Speicherplatz 1")
	expect(not screen.is_open(), "Planetenauswahl noch geschlossen")
	# --- 1: Strategietisch oeffnet die bestehende Auswahl, Projektor-Aktivierung ---
	game.headquarters.activate_station("strategy_table")
	await wait_seconds(0.42)
	expect(screen.is_open(), "Auswahl ueber den Strategietisch geoeffnet")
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
	# Karussell-Reihenfolge: naechster Koerper rechts, vorheriger links.
	var carousel: PlanetCarousel = screen.get_carousel()
	expect(screen.get_planet_by_id("unknown_02").position.x > 1.0 and screen.get_planet_by_id("unknown_03").position.x < -1.0, "Karussell: 02 rechts (naechster), 03 links (vorheriger) bei aktivem Hoth")
	expect(carousel.direction_to("unknown_02") == 1 and carousel.direction_to("unknown_03") == -1, "Karussell-Richtungen korrekt")
	# Der holografische Weg ist in der Systemansicht (ohne Marker) ausgeblendet.
	expect(not screen.get_hoth_planet().get_mission_route().visible, "Weg in der Systemansicht ausgeblendet")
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
	var front_ids: Array[String] = ["echo_base", "whiteout_canyon", "frozen_lake"]
	var back_ids: Array[String] = ["abandoned_iceworks", "shattered_ridge", "glacier_fortress"]
	expect(screen.get_visible_marker_ids().size() == 3, "drei frontseitige Missionspunkte sichtbar")
	for id in LEVEL_IDS:
		expect(screen.get_planet().get_marker(id) != null, "Marker %s existiert" % id)
	for id in front_ids:
		expect(screen.get_visible_marker_ids().has(id), "Marker %s liegt auf der Vorderseite" % id)
		expect(screen.get_marker_screen(id).get("fade", 0.0) > 0.30, "Marker %s sichtbar" % id)
	for id in back_ids:
		expect(not screen.get_visible_marker_ids().has(id), "Marker %s liegt auf der Rueckseite" % id)
		expect(screen.get_marker_screen(id).get("fade", 0.0) < 0.05, "Marker %s anfangs verdeckt" % id)
	# Holografischer Kampagnenweg: fuenf Segmente in Reihenfolge, an der Orientation.
	var route: PlanetMissionRoute = hoth.get_mission_route()
	expect(route != null and route.segment_count() == 5, "fuenf Wegsegmente verbinden die sechs Level")
	if route != null:
		for i in route.segment_count():
			var seg := route.get_segment_node(i)
			expect(seg != null and seg.get_parent().get_parent().get_parent() == hoth.get_node("Orientation"), "Segment %d haengt an der Planeten-Orientation" % i)
			expect(str(seg.get_meta("from_level", "")) == LEVEL_IDS[i] and str(seg.get_meta("to_level", "")) == LEVEL_IDS[i + 1], "Segment %d folgt der Kampagnenreihenfolge" % i)
			expect(route.segment_state(i) == ("available" if i == 0 else "locked"), "Segment %d Status %s" % [i, route.segment_state(i)])
		var pts := route.segment_points_world(0, 9)
		expect(pts.size() == 9, "Wegabtastung liefert neun Punkte")
		var max_center_diff := 0.0
		for wp in pts:
			var local_dir := (wp - hoth.global_position).normalized()
			var expected_r := hoth.surface_radius_for_dir((hoth.get_node("Orientation") as Node3D).global_transform.basis.inverse() * local_dir) + PlanetMissionRoute.ROUTE_LIFT
			max_center_diff = maxf(max_center_diff, absf(wp.distance_to(hoth.global_position) / maxf(hoth.scale.x, 0.001) - expected_r))
		expect(max_center_diff < 0.04, "Weg liegt auf der Planetenoberflaeche (max %.3f)" % max_center_diff)
		expect(route.visible, "Weg erscheint gemeinsam mit den Markern")
	await capture("03_hoth_vergroessert.png")
	await capture("08_sechs_missionspunkte.png")
	_perf.append(await _measure_perf("hoth_zoom_idle"))

	# Rueckseite: Halbdrehung zeigt die drei hinteren Marker und die Wegsegmente.
	_reset_orientation(hoth)
	await wait_frames(3)
	hoth.rotate_view(PI, 0.0)
	await wait_frames(4)
	expect(screen.get_visible_marker_ids().size() == 3, "drei rueckseitige Marker nach Halbdrehung sichtbar")
	for id in back_ids:
		expect(screen.get_visible_marker_ids().has(id), "Marker %s auf der Rueckseite erreichbar" % id)
		expect(screen.get_marker_screen(id).get("fade", 0.0) > 0.30, "Marker %s auf der Rueckseite sichtbar" % id)
	for id in front_ids:
		expect(not screen.get_visible_marker_ids().has(id), "Marker %s nun verdeckt" % id)
	await capture("08b_holografischer_weg_rueckseite.png")
	_reset_orientation(hoth)
	await wait_frames(4)
	await wait_seconds(0.12)

	# --- 3: Rotation mit linker Maus, Achsen, Traegheit ----------------------
	var planet: PlanetProjection = screen.get_planet()
	_reset_orientation(planet)
	await wait_frames(3)
	# Projektionsringe sind ein kamera-zugewandter Halo um die Planetenscheibe: kein
	# Eigenlauf, keine Kopplung an die Planetendrehung, nie auf der Scheibe.
	var orientation := planet.get_node("Orientation") as Node3D
	var ring_a := planet.get_node("OrbitRings/OrbitRingA") as Node3D
	var ring_b := planet.get_node("OrbitRings/OrbitRingB") as Node3D
	var cam_back := screen._camera.global_transform.basis.z.normalized()
	for ring in [ring_a, ring_b, planet.get_node("OrbitRings/ActivateRing")]:
		var rn: Node3D = ring
		expect(absf(rn.global_transform.basis.y.normalized().dot(cam_back)) > 0.999, "Projektionsring %s ist kamera-zugewandt" % rn.name)
	var ring_probe := Vector3(1.27, 0.0, 0.0)
	var ring_world_before := ring_a.global_transform * ring_probe
	var scale_xy := screen._screen_scale_xy()
	var ring_screen_before: Vector2 = screen._view_rect.position + Vector2(screen._camera.unproject_position(ring_world_before).x * scale_xy.x, screen._camera.unproject_position(ring_world_before).y * scale_xy.y)
	expect(ring_screen_before.distance_to(screen._planet_center_screen()) > screen._planet_screen_radius() + 8.0, "Halo-Ring liegt ausserhalb der Planetenscheibe")
	await wait_seconds(0.35)
	expect((ring_a.global_transform * ring_probe).distance_to(ring_world_before) < 0.003, "Ringpunkte rotieren nicht eigenstaendig")
	var yaw0 := planet.yaw()
	var pitch0 := planet.pitch()
	var echo_before := screen.get_marker_screen_pos("echo_base")
	var echo_local_before := orientation.global_transform.basis.inverse() * (planet.get_marker("echo_base").anchor_world() - planet.global_position)
	await _real_drag(_free_planet_point(screen), Vector2(110.0, 0.0), 8)
	await wait_seconds(0.10)
	var yaw1 := planet.yaw()
	expect(yaw1 > yaw0 + 0.35, "horizontales Ziehen dreht um Y (%.2f -> %.2f)" % [yaw0, yaw1])
	expect(absf(planet.pitch() - pitch0) < 0.012, "horizontales Ziehen aendert Neigung nicht")
	expect(screen.get_marker_screen_pos("echo_base").distance_to(echo_before) > 15.0, "Marker rotieren mit der Oberflaeche")
	var anchor_echo: Vector3 = planet.get_marker("echo_base").anchor_world()
	var projected := screen._view_rect.position + Vector2(screen._camera.unproject_position(anchor_echo).x * scale_xy.x, screen._camera.unproject_position(anchor_echo).y * scale_xy.y)
	expect(projected.distance_to(screen.get_marker_screen_pos("echo_base")) < 1.2, "Marker bleibt exakt auf der Oberflaeche verankert")
	# Starrheit unter der Maus-Drehung: Marker und Oberflaeche drehen gemeinsam,
	# der Halo-Ring bleibt fest um die Scheibe (kein Punkt wandert ueber den Planeten).
	var echo_after := screen.get_marker_screen_pos("echo_base")
	var ring_world_after := ring_a.global_transform * ring_probe
	var ring_screen_after: Vector2 = screen._view_rect.position + Vector2(screen._camera.unproject_position(ring_world_after).x * scale_xy.x, screen._camera.unproject_position(ring_world_after).y * scale_xy.y)
	expect(echo_after.x > echo_before.x + 15.0, "Marker wandert mit dem Zug nach rechts (%.1f -> %.1f)" % [echo_before.x, echo_after.x])
	expect(ring_screen_after.distance_to(ring_screen_before) < 1.0, "Halo-Ring bleibt waehrend der Drehung stehen (%.2f px)" % ring_screen_after.distance_to(ring_screen_before))
	expect(ring_screen_after.distance_to(screen._planet_center_screen()) > screen._planet_screen_radius() + 8.0, "Halo-Ring ueberstreicht nie die Planetenscheibe")
	var echo_local_now := orientation.global_transform.basis.inverse() * (planet.get_marker("echo_base").anchor_world() - planet.global_position)
	expect(echo_local_now.distance_to(echo_local_before) < 0.002, "Marker bleibt starr im Planetenkoordinatensystem")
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

	# Langsamer Zug mit Zwischenbild: Oberflaeche, Marker und Ringe laufen gemeinsam.
	_reset_orientation(planet)
	await wait_frames(4)
	await wait_seconds(0.12)
	var slow_from := _free_planet_point(screen)
	var slow_marker_start := screen.get_marker_screen_pos("echo_base")
	var slow_ring_start := ring_a.global_transform * ring_probe
	await _real_move(slow_from, Vector2.ZERO, false)
	await _real_button(slow_from, true)
	var slow_prev := slow_from
	for i in 6:
		var slow_p := slow_from + Vector2(15.0 * float(i + 1), 0.0)
		await _real_move(slow_p, slow_p - slow_prev, true)
		slow_prev = slow_p
	var slow_marker_mid := screen.get_marker_screen_pos("echo_base")
	var slow_ring_mid_world := ring_a.global_transform * ring_probe
	var slow_ring_mid: Vector2 = screen._view_rect.position + Vector2(screen._camera.unproject_position(slow_ring_mid_world).x * scale_xy.x, screen._camera.unproject_position(slow_ring_mid_world).y * scale_xy.y)
	var slow_ring_start_screen: Vector2 = screen._view_rect.position + Vector2(screen._camera.unproject_position(slow_ring_start).x * scale_xy.x, screen._camera.unproject_position(slow_ring_start).y * scale_xy.y)
	expect(slow_marker_mid.x > slow_marker_start.x + 10.0, "Zwischenbild: Marker folgt dem Zug nach rechts")
	expect(slow_ring_mid.distance_to(slow_ring_start_screen) < 1.0, "Zwischenbild: Halo-Ring bleibt waehrend des Zugs stehen (%.2f px)" % slow_ring_mid.distance_to(slow_ring_start_screen))
	await capture("07e_drag_zwischenbild.png")
	await _real_button(slow_prev, false)
	await _wait_still(planet)

	# --- 4: Marker-Hover, Auswahl, Linie, Detailkarte -----------------------
	_reset_orientation(planet)
	await wait_frames(4)
	await wait_seconds(0.12)
	# Drag, der auf einem Marker beginnt, dreht und darf nie auswaehlen oder starten.
	var echo_drag_pos := screen.get_marker_screen_pos("echo_base")
	var yaw_marker_before := planet.yaw()
	await _real_move(echo_drag_pos, Vector2.ZERO, false)
	await _real_button(echo_drag_pos, true)
	var drag_prev := echo_drag_pos
	for i in 6:
		var drag_p := echo_drag_pos + Vector2(15.0 * float(i + 1), 0.0)
		await _real_move(drag_p, drag_p - drag_prev, true)
		drag_prev = drag_p
	await _real_button(drag_prev, false)
	await wait_seconds(0.06)
	expect(planet.yaw() > yaw_marker_before + 0.35, "Drag ab Missionsmarker dreht den Planeten")
	expect(screen.get_selected_mission().is_empty() and not screen.get_card().is_showing(), "Drag ab Marker waehlt keine Mission")
	expect(not game.is_playing(), "Drag ab Marker startet kein Level")
	await capture("07d_drag_ab_marker.png")
	await _wait_still(planet)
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
	expect(hoth.get_mission_route().segment_state(0) == "completed", "Wegsegment Echo->Whiteout leuchtet abgeschlossen")
	expect(hoth.get_mission_route().segment_state(1) == "available", "Wegsegment Whiteout->Frozen Lake ist aktiv")
	expect(hoth.get_mission_route().segment_state(2) == "locked", "Gespertes Wegsegment bleibt gedeckt")
	await capture("12a_wegsegment_fortschritt.png")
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
	expect(campaign_btn != null and campaign_btn.text == "Hauptquartier", "Hauptquartier-Knopf vorhanden")
	if campaign_btn != null:
		await _real_click(campaign_btn.get_global_rect().get_center())
	await wait_seconds(1.0)
	expect(game.is_headquarters_open(), "Rueckkehr ins Hauptquartier nach der Partie")
	expect(not screen.is_open(), "Auswahl nach der Partie geschlossen")
	game.headquarters.activate_station("strategy_table")
	await _wait_state(screen, "OVERVIEW", 4.0)
	await wait_seconds(0.25)
	expect(screen.is_open() and screen.get_state_name() == "OVERVIEW", "Strategietisch oeffnet die Planetenauswahl erneut")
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
	expect(screen.get_carousel().last_direction() == 1, "Wechsel Hoth->02 dreht die Auswahl (02 kommt von rechts)")
	var mid_p02_x0: float = screen.get_planet_by_id("unknown_02").position.x
	var mid_hoth_x0: float = hoth.position.x
	await wait_seconds(0.22)
	var mid_p02: Vector3 = screen.get_planet_by_id("unknown_02").position
	var mid_p03: Vector3 = screen.get_planet_by_id("unknown_03").position
	var mid_hoth: Vector3 = hoth.position
	expect(mid_p02.x < mid_p02_x0 - 0.3 and mid_p02.x > 0.2, "02 schwenkt von der rechten Flanke ins Zentrum (x %.2f)" % mid_p02.x)
	expect(mid_hoth.x < mid_hoth_x0 - 0.3, "Hoth wandert gleichsinnig nach links (x %.2f)" % mid_hoth.x)
	expect(mid_p03.z < PlanetCarousel.OVERVIEW_LEFT_POS.z - 0.25, "03 umlaeuft die Rueckseite des Karussells (z %.2f)" % mid_p03.z)
	await wait_seconds(0.23)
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
	expect(screen.get_carousel().last_direction() == 1, "Weiter-Knopf dreht die Auswahl weiter (03 kommt von rechts)")
	var p03_zoom_start_x: float = screen.get_carousel().get_planet("unknown_03").position.x
	await wait_seconds(0.22)
	expect(screen.get_carousel().get_planet("unknown_03").position.x < p03_zoom_start_x - 0.3, "03 schwenkt in der Fokusansicht von rechts ins Zentrum")
	await wait_seconds(0.20)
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
	expect(screen.get_visible_marker_ids().size() == 3, "drei frontseitige Hoth-Marker nach Rueckwechsel sichtbar")
	for id in front_ids:
		expect(screen.get_marker_screen(id).get("fade", 0.0) > 0.30, "Marker %s nach Rueckwechsel auf Vorderseite" % id)
	expect(absf(planet.yaw()) < 0.02 and absf(planet.pitch()) < 0.02, "Hoth-Ausrichtung nach Rueckwechsel zurueckgesetzt")
	expect(hoth.get_mission_route().segment_state(0) == "completed" and hoth.get_mission_route().segment_state(1) == "available", "Wegfortschritt nach Rueckwechsel erhalten")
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
	expect(screen.get_carousel().last_direction() == 1, "02 -> 03 dreht die Auswahl weiter (Richtung +1)")
	expect(screen.get_planet_by_id("unknown_03").position.x > 1.0 and hoth.position.x < -1.0, "Nach Drehung: 02 links, 03 rechts")
	var f03: Vector2 = screen._planet_screen_geom(screen.get_planet_by_id("unknown_03")).get("center", Vector2.ZERO)
	await _real_click(f03)
	await _wait_state(screen, "OVERVIEW", 2.5)
	await wait_seconds(0.15)
	expect(screen.get_active_planet_id() == "unknown_03", "System 03 in Uebersicht gewaehlt")
	expect(screen.get_carousel().last_direction() == 1, "03 -> Hoth dreht die Auswahl weiter (Richtung +1)")
	expect(hoth.position.x > 1.0 and screen.get_planet_by_id("unknown_02").position.x < -1.0, "Nach Drehung: 03 links, Hoth rechts")
	await capture("06e_system03_uebersicht.png")
	var fh: Vector2 = screen._planet_screen_geom(screen.get_planet_by_id("hoth")).get("center", Vector2.ZERO)
	await _real_click(fh)
	await _wait_state(screen, "OVERVIEW", 2.5)
	await wait_seconds(0.2)
	expect(screen.get_active_planet_id() == "hoth", "Hoth in Uebersicht zurueckgewaehlt")
	# Gegenrichtung: Voriger-Knopf dreht die Auswahl rueckwaerts (Hoth -> 03 kommt von links).
	await _real_click(screen.get_prev_button().get_global_rect().get_center())
	await wait_frames(3)
	expect(screen.get_state_name() == "SWITCHING" and screen.get_active_planet_id() == "unknown_03", "Voriger-Knopf wechselt zu System 03")
	expect(screen.get_carousel().last_direction() == -1, "Voriger-Knopf dreht die Auswahl in die Gegenrichtung (03 kommt von links)")
	var rev_03_x0: float = screen.get_planet_by_id("unknown_03").position.x
	await wait_seconds(0.22)
	expect(screen.get_planet_by_id("unknown_03").position.x > rev_03_x0 + 0.3, "03 schwenkt von links ins Zentrum (x %.2f)" % screen.get_planet_by_id("unknown_03").position.x)
	await capture("06f_drehung_gegenrichtung.png")
	await _wait_state(screen, "OVERVIEW", 2.5)
	await wait_seconds(0.15)
	expect(screen.get_active_planet_id() == "unknown_03", "System 03 nach Gegenrichtung aktiv")
	await _real_click(screen.get_planet_entry("hoth").get_global_rect().get_center())
	await _wait_state(screen, "OVERVIEW", 2.5)
	await wait_seconds(0.2)
	expect(screen.get_active_planet_id() == "hoth", "Hoth ueber Planetenauswahl zurueckgewaehlt")
	expect(str(screen.get_marker_meta("echo_base").get("status", "")) == "completed", "Fortschritt in Uebersicht erhalten")
	# Zurueck ins Hauptquartier
	await _real_click(screen.get_back_button().get_global_rect().get_center())
	await wait_frames(3)
	expect(screen.get_state_name() == "DEACTIVATING", "Zurueck deaktiviert den Projektor")
	await wait_seconds(0.9)
	expect(not screen.is_open() and screen.get_state_name() == "CLOSED", "Auswahl geschlossen (CLOSED)")
	expect(game.is_headquarters_open() and game.is_in_menu(), "Hauptquartier wieder offen")
	expect(not screen.get_planet().is_processing(), "geschlossene Auswahl verarbeitet nicht")

	# --- 14: Erneut oeffnen: Fortschritt und Auswahl erhalten ---------------
	game.headquarters.activate_station("strategy_table")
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
	print("QA_SUMMARY shots=37 perf=%d failures=%d" % [_perf.size(), failures.size()])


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
