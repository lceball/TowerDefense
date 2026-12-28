extends TestCase
## Tests der holografischen Planeten- und Levelauswahl nach „Spiel starten“:
## Projektor-Aktivierung, Hoth-Zoom, sechs Missionspunkte, nur Hoth spielbar,
## gesperrte Missionen, Missionsstart, Zurück/Esc, erneutes Öffnen und End-Overlay-Rückkehr.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_campaign_screen_settings.cfg"

var _game: Game = null


func before_each() -> void:
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)
	_game._progress = CampaignProgress.new()
	_game.galaxy_selection.set_progress(_game._progress)


func after_each() -> void:
	if _game != null:
		root.remove_child(_game)
		_game.free()
		_game = null
	Engine.time_scale = 1.0
	GameSettings.release_actions()
	OS.set_environment("EB_SETTINGS_PATH", "")
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))


func _key(keycode: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode as Key
	event.pressed = true
	return event


func _open_campaign() -> void:
	# Direkter Einstieg in die bestehende Planetenauswahl (ohne Hauptquartier), fuer die Galaxy-Tests.
	_game._open_campaign()


func _open_overview() -> GalaxySelection:
	_open_campaign()
	var screen: GalaxySelection = _game.galaxy_selection
	screen.complete_transition_now()
	return screen


func _open_zoomed() -> GalaxySelection:
	var screen := _open_overview()
	screen.get_hoth_button().pressed.emit()
	screen.complete_transition_now()
	return screen


func test_start_button_opens_holographic_galaxy_selection() -> void:
	check(_game.is_in_menu())
	# Seit Phase 3: Start öffnet das Hauptquartier, der Strategietisch öffnet die bestehende Auswahl.
	_game.main_menu.get_button("start").pressed.emit()
	check(_game.is_in_menu(), "Hauptquartier bleibt im Menü")
	check(_game.is_headquarters_open(), "Start öffnet zuerst das Hauptquartier")
	check(not _game.galaxy_selection.is_open(), "Planetenauswahl noch nicht offen")
	_game.headquarters.activate_station("strategy_table")
	var screen: GalaxySelection = _game.galaxy_selection
	check(_game.is_in_menu(), "Hologramm-Auswahl bleibt im Menü")
	check(_game.is_campaign_open())
	check(screen.is_open())
	check(_game.is_galaxy_from_hq(), "Auswahl kennt den Rückweg ins Hauptquartier")
	check_eq(_game.campaign_screen, screen, "campaign_screen bleibt Alias auf dieselbe Instanz")
	check_eq(_game.get_node("GalaxySelection"), screen)
	check_eq(screen.get_state_name(), "ACTIVATING", "Projektor startet mit Aktivierung")
	check_eq(screen.get_viewport_node().render_target_update_mode, SubViewport.UPDATE_ALWAYS)
	check(not _game.main_menu.is_open(), "Hauptmenü bleibt hinter dem Hauptquartier geschlossen")
	check(not _game.main_menu.visible, "Hauptmenü ist ausgeblendet")
	check(_game.get_space_backdrop().visible, "Weltraum bleibt im Hintergrund sichtbar")
	check(not _game.hud.visible)
	check(not _game.is_playing())
	check_not_null(screen.get_planet(), "Hoth-Projektion vorhanden")
	check_not_null(screen.get_projector(), "Projektor vorhanden")
	check_not_null(screen.get_card(), "Detailkarte vorhanden")
	check(not screen.get_card().is_showing(), "Detailkarte anfangs verborgen")
	check(screen.get_overview_panel().visible, "Sektorübersicht sichtbar")
	check(not screen.get_zoom_panel().visible, "Zoombedienung erst nach Planetenauswahl")
	# Drei projizierte Koerper: Hoth (spielbar) + zwei reine Platzhalter.
	check_eq(CampaignData.planet_ids(), ["hoth"])
	check_eq(GalaxyPlanetData.body_ids(), ["hoth", "unknown_02", "unknown_03"], "genau drei Planeten im System")
	var future: Array[Dictionary] = GalaxyPlanetData.future_slots()
	check_eq(future.size(), 2, "zwei Platzhalterkoerper")
	for slot in future:
		var id := str(slot.get("id", ""))
		check(not CampaignData.has_planet(id), "%s ist kein spielbarer Planet" % id)
		check(CampaignData.level_ids_for(id).is_empty(), "%s hat keine Level" % id)
		check(GalaxyPlanetData.markers_for(id).is_empty(), "%s hat keine Missionsmarker" % id)
		var entry := screen.get_planet_entry(id)
		check_not_null(entry, "Platzhalter im Planetenwaehler vorhanden")
		if entry != null:
			check(entry.visible and not entry.disabled, "Platzhalter ist anwaehlbar")
	check_eq(GalaxyPlanetData.playable_planet_ids(), ["hoth"])
	var overview_buttons := screen.get_overview_panel().find_children("*", "Button", true, false)
	check_eq(overview_buttons.size(), 1, "eine Fokus-Aktion in der Systemuebersicht")
	check_not_null(screen.get_hoth_button(), "Hoth-Eintrag im Planetenwaehler")
	check_not_null(screen.get_planet_entry("unknown_02"), "Platzhalter 02 im Waehler")
	check_not_null(screen.get_planet_entry("unknown_03"), "Platzhalter 03 im Waehler")
	check(screen.get_card().get_start_button().disabled, "ohne Mission ist kein Start möglich")


func test_projector_activation_is_sequential_and_deactivation_closes() -> void:
	_open_campaign()
	var screen: GalaxySelection = _game.galaxy_selection
	screen._kill_flow_tween()
	var projector: HologramProjector = screen.get_projector()
	projector.reset_state()
	check_eq(projector.activation, 0.0)
	check_eq(projector.beam_visual_energy(), 0.0, "kein Strahl vor der Aktivierung")
	check_eq(projector.core_energy(), 0.0)
	for i in HologramProjector.LED_COUNT:
		check_almost_eq(projector.led_activation_state(i), 0.0, 0.001)
	projector.set_activation(0.12)
	check(projector.led_activation_state(0) > 0.0, "erste Status-LED zündet zuerst")
	check_almost_eq(projector.led_activation_state(1), 0.0, 0.001, "zweite LED folgt später")
	check(projector.led_activation_state(0) > projector.led_activation_state(1))
	check_almost_eq(projector.beam_visual_energy(), 0.0, 0.001, "Strahl noch nicht aufgebaut")
	projector.set_activation(0.36)
	check(projector.led_activation_state(2) > 0.2, "frühe LEDs leuchten nacheinander")
	check_almost_eq(projector.led_activation_state(11), 0.0, 0.001, "späte LED noch dunkel")
	check(projector.core_energy() > 0.25, "Energiezentrum beginnt zu leuchten")
	check_almost_eq(projector.beam_visual_energy(), 0.0, 0.001, "Strahl startet erst nach dem Kern")
	projector.set_activation(0.70)
	check(projector.led_activation_state(11) > 0.5, "alle LEDs erreicht")
	check(projector.beam_visual_energy() > 0.2, "Projektionsstrahl baut sich auf")
	projector.set_activation(1.0)
	check_almost_eq(projector.beam_visual_energy(), 1.0, 0.001)
	check_almost_eq(projector.core_energy(), 1.0, 0.001)
	check(projector.chip_glow() > 0.95, "Chip voll aktiv")
	for i in HologramProjector.LED_COUNT:
		check_almost_eq(projector.led_activation_state(i), 1.0, 0.001, "LED %d dauerhaft an" % i)
	check(projector.get_node_or_null("OuterDais") != null, "Projektionssockel vorhanden")
	check(projector.get_node_or_null("CoreLight") is OmniLight3D)
	check(projector.get_node_or_null("EnergyMotes") is MultiMeshInstance3D)
	check_eq(projector.find_children("StatusLED*", "MeshInstance3D", false, false).size(), HologramProjector.LED_COUNT)
	# Deaktivierung ueber Zurueck: Strahl verschwindet, Signal schliesst die Auswahl.
	var backs := [0]
	screen.back_pressed.connect(func() -> void: backs[0] += 1)
	screen._on_back_pressed()
	check_eq(screen.get_state_name(), "DEACTIVATING")
	screen.complete_transition_now()
	check_eq(backs[0], 1, "Zurück meldet sich einmal")
	check(not screen.is_open())
	check(_game.main_menu.is_open())
	check(_game.is_in_menu())
	check_eq(screen.get_viewport_node().render_target_update_mode, SubViewport.UPDATE_DISABLED)


func test_unknown_planet_is_rejected_and_placeholders_are_selectable() -> void:
	var screen := _open_overview()
	var seen: Array = []
	screen.planet_selected.connect(func(planet_id: String) -> void: seen.append(planet_id))
	screen.select_planet("tatooine")
	check_eq(seen.size(), 0, "unbekannter Planet löst kein Signal aus")
	check_eq(screen.get_state_name(), "OVERVIEW")
	check_eq(screen.get_selected_planet(), "")
	for slot in GalaxyPlanetData.future_slots():
		var id := str(slot.get("id", ""))
		screen.select_planet(id)
		check_eq(screen.get_state_name(), "SWITCHING", "%s wird cineastisch in den Fokus geholt" % id)
		check_eq(screen.get_selected_planet(), "", "Systemansicht zoomt noch nicht")
		screen.complete_transition_now()
		check_eq(screen.get_state_name(), "OVERVIEW")
		check_eq(screen.get_active_planet_id(), id, "%s ist aktiver Koerper" % id)
		check_eq(screen.get_selected_planet(), "")
	check_eq(seen, ["unknown_02", "unknown_03"])
	check(_game.is_campaign_open() and not _game.is_playing())
	screen.select_planet("hoth")
	screen.complete_transition_now()
	check_eq(screen.get_active_planet_id(), "hoth")
	check_eq(screen.get_selected_planet(), "")


func test_hoth_selection_zooms_and_reveals_all_six_markers() -> void:
	var screen := _open_overview()
	var planet: PlanetProjection = screen.get_planet()
	var overview_pos := screen.get_camera().global_position
	var overview_scale := planet.scale.x
	check_almost_eq(overview_scale, float(GalaxyPlanetData.planet_profile("hoth").get("overview_scale", 0.90)), 0.01)
	check_eq(screen.get_visible_marker_ids().size(), 0, "Marker erscheinen erst nach dem Zoom")
	var seen: Array = []
	screen.planet_selected.connect(func(planet_id: String) -> void: seen.append(planet_id))
	var actions := screen.get_overview_panel().find_children("*", "Button", true, false)
	check_eq(actions.size(), 1)
	(actions[0] as Button).pressed.emit()
	check_eq(seen, ["hoth"])
	check_eq(screen.get_state_name(), "ZOOMING", "weicher Zoom statt Szenenwechsel")
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "ZOOMED")
	check_eq(screen.get_selected_planet(), "hoth")
	check(planet.scale.x > overview_scale * 1.4, "Hoth wird deutlich größer")
	check_almost_eq(planet.scale.x, float(GalaxyPlanetData.planet_profile("hoth").get("zoom_scale", 1.42)), 0.01)
	check(screen.get_camera().global_position.distance_to(planet.global_position) < overview_pos.distance_to(planet.global_position) - 1.0, "Kamera fährt näher heran")
	check_almost_eq(screen.get_camera().global_position.x, GalaxySelection.CAM_ZOOM_POS.x, 0.01)
	check_almost_eq(screen.get_projector().zoom_boost, 1.0, 0.01, "Projektor verstärkt")
	check_almost_eq(planet._marker_reveal, 1.0, 0.01, "Marker schrittweise eingeblendet")
	check_eq(planet.marker_order.size(), 6, "alle sechs Hoth-Level als Missionspunkte")
	var visible_ids := screen.get_visible_marker_ids()
	check_eq(visible_ids.size(), 3, "drei frontseitige Missionspunkte sichtbar")
	check_eq(visible_ids, ["echo_base", "whiteout_canyon", "frozen_lake"], "erste drei Missionen bilden die Vorderseite")
	var expected_order := CampaignData.level_ids_for("hoth")
	for i in expected_order.size():
		var id := expected_order[i]
		var marker: MissionMarker = planet.get_marker(id)
		check_not_null(marker, "%s Marker existiert" % id)
		check_eq(marker.level_id, id)
		check_eq(marker.planet_id, "hoth")
		check_eq(marker.status, "available" if i == 0 else "locked")
		check_almost_eq(planet.marker_reveal_for(i), 1.0, 0.01, "%s eingeblendet" % id)
		if visible_ids.has(id):
			check(screen.get_marker_screen_pos(id).x > 0.0 and screen.get_marker_screen_pos(id).x < 1280.0, "%s auf dem Bildschirm" % id)
		else:
			check(i >= 3, "%s liegt auf der Rueckseite" % id)
			var views := planet.update_marker_views(screen.get_camera())
			check(float((views[id] as Dictionary).get("fade", 1.0)) < 0.01, "%s ist ausgeblendet" % id)
	# Kampagnenweg liegt als Kind der Planeten-Orientation vor und rotiert mit.
	var route: PlanetMissionRoute = planet.get_mission_route()
	check_not_null(route)
	check_eq(route.segment_count(), 5, "fuenf Wegsegmente in Kampagnenreihenfolge")
	for i in route.segment_count():
		var seg := route.get_segment_node(i)
		check_not_null(seg)
		check_eq(str(seg.get_meta("from_level", "")), expected_order[i])
		check_eq(str(seg.get_meta("to_level", "")), expected_order[i + 1])
		check(seg.get_parent() != null and seg.get_parent().get_parent() != null and seg.get_parent().get_parent().get_parent() == planet.get_node("Orientation"), "Segment haengt an der Orientation")
	# Horizontal- und Vertikalrotation bleiben waehrend des Zooms erhalten.
	check(not screen.get_overview_panel().visible, "Übersicht weicht der Missionsansicht")
	check(screen.get_zoom_panel().visible, "Missionskontrolle sichtbar")
	check(not screen.get_card().is_showing(), "noch keine Missionskarte")


func test_echo_base_starts_battle_once_and_closes_selection() -> void:
	var screen := _open_zoomed()
	var started: Array = []
	var mapped: Array = []
	var selected: Array = []
	screen.mission_started.connect(func(planet_id: String, level_id: String) -> void: started.append("%s/%s" % [planet_id, level_id]))
	screen.map_selected.connect(func(planet_id: String, level_id: String) -> void: mapped.append("%s/%s" % [planet_id, level_id]))
	screen.mission_selected.connect(func(planet_id: String, level_id: String) -> void: selected.append("%s/%s" % [planet_id, level_id]))
	screen.select_mission("echo_base")
	check_eq(selected, ["hoth/echo_base"])
	check(screen.get_card().is_showing(), "Detailkarte erscheint")
	check_eq(screen.get_card().get_displayed_level_id(), "echo_base")
	check(not _game.is_playing(), "Auswahl startet noch keine Schlacht")
	screen.get_card().get_start_button().pressed.emit()
	check_eq(started, ["hoth/echo_base"], "genau ein Start-Signal")
	check_eq(mapped, ["hoth/echo_base"], "Kompatibilitätssignal einmalig parallel")
	check(_game.is_playing(), "Hoth / Echo Base startet die Schlacht")
	check(_game.hud.visible)
	check(not screen.is_open())
	check(not _game.is_campaign_open())
	check(not _game.get_space_backdrop().visible)
	check_eq(_game.get_current_level_id(), "echo_base")
	check_eq(_game.economy.resources, 200)
	check_eq(_game.economy.lives, 20)
	# Doppeltes Druecken darf keinen zweiten Start ausloesen.
	screen.get_card().get_start_button().pressed.emit()
	check_eq(started.size(), 1, "kein doppelter Start")
	check_eq(mapped.size(), 1)
	_game.camera.complete_transition()
	check(not _game.camera.is_transitioning())


func test_back_escape_and_reopen_reset_state_cleanly() -> void:
	var screen := _open_zoomed()
	var planet: PlanetProjection = screen.get_planet()
	var backs := [0]
	screen.back_pressed.connect(func() -> void: backs[0] += 1)
	# Planet drehen, Mission waehlen.
	planet.rotate_view(0.6, 0.1)
	screen.select_mission("echo_base")
	check(screen.get_card().is_showing())
	# Esc 1: Missionskarte schliessen.
	screen._unhandled_input(_key(KEY_ESCAPE))
	check_eq(screen.get_selected_mission(), "")
	check(not screen.get_card().is_showing())
	check_eq(screen.get_state_name(), "ZOOMED")
	check(screen.get_zoom_panel().visible)
	# Esc 2: zurueck zur Planetenuebersicht.
	screen._unhandled_input(_key(KEY_ESCAPE))
	check_eq(screen.get_state_name(), "RETURNING")
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "OVERVIEW")
	check_almost_eq(planet.yaw(), 0.0, 0.001, "Ausrichtung zurueckgesetzt")
	check_almost_eq(planet.pitch(), 0.0, 0.001, "Neigungsdelta zurueckgesetzt")
	check_almost_eq(planet.absolute_pitch(), float(GalaxyPlanetData.planet_profile("hoth").get("pitch_offset", 0.30)), 0.001, "Ruhelage aus dem Profil")
	check(screen.get_overview_panel().visible)
	check(not screen.get_zoom_panel().visible)
	# Esc 3: zurueck ins Hauptmenue.
	screen._unhandled_input(_key(KEY_ESCAPE))
	check_eq(screen.get_state_name(), "DEACTIVATING")
	screen.complete_transition_now()
	check_eq(backs[0], 1)
	check(not screen.is_open())
	check(not _game.is_campaign_open())
	check(_game.main_menu.is_open(), "Hauptmenü erscheint wieder")
	check(_game.is_in_menu() and not _game.is_playing())
	# Erneut oeffnen: sauberer Anfangszustand.
	_open_campaign()
	check(screen.is_open())
	check_eq(screen.get_state_name(), "ACTIVATING")
	check_eq(screen.get_selected_mission(), "")
	check(not screen.get_card().is_showing())
	check(not screen.get_backside_notice().visible)
	check_almost_eq(planet.yaw(), 0.0, 0.001)
	check_almost_eq(planet.scale.x, 0.90 * 0.86, 0.02, "Planet startet klein und waechst in der Aktivierung")
	check_eq(screen.get_visible_marker_ids().size(), 0)
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "OVERVIEW")
	check(screen.get_overview_panel().visible)
	check_almost_eq(screen.get_overview_panel().modulate.a, 1.0, 0.01)
	# Zurueck-Knopf in der Uebersicht.
	screen.get_back_button().pressed.emit()
	check_eq(screen.get_state_name(), "DEACTIVATING")
	screen.complete_transition_now()
	check(_game.main_menu.is_open() and not screen.is_open())
	check_eq(backs[0], 2)


func test_previews_are_real_level_images_and_distinct() -> void:
	for map_def in CampaignData.levels_for("hoth"):
		check(str(map_def.get("subtitle", "")) != "", "jede Karte beschreibt kurz ihren Inhalt")
	var ids := CampaignData.level_ids_for("hoth")
	check_eq(ids.size(), 6)
	var images: Array = []
	for id in ids:
		var path := "res://assets/galaxy/previews/%s.png" % id
		check(ResourceLoader.exists(path), "%s besitzt eine echte Levelaufnahme" % id)
		var direct := load(path) as Texture2D
		check_not_null(direct, "%s PNG ladbar" % id)
		if direct != null:
			check_eq(direct.get_width(), 640, "%s Vorschaubild 16:9" % id)
			check_eq(direct.get_height(), 360)
		var tex := GalaxyPlanetData.preview_texture("hoth", id)
		check_not_null(tex, "%s Vorschaubild" % id)
		check_eq(tex.resource_path, path, "%s nutzt die echte Aufnahme" % id)
		var data := tex.get_image().get_data()
		for other in images:
			check(data != other, "%s hat ein eigenes Vorschaubild" % id)
		images.append(data)
	# Prozeduraler Rueckfall bleibt erhalten und unterscheidet sich je Level.
	var hoth := GalaxyPreviewArt.planet_texture("ice", 11)
	var tatooine := GalaxyPreviewArt.planet_texture("desert", 23)
	check_not_null(hoth)
	check_eq(hoth.get_width(), 120)
	check(hoth.get_image().get_pixel(45, 60) != tatooine.get_image().get_pixel(45, 60), "Planetenbilder unterscheiden sich")
	var fallback: Array = []
	for map_def in CampaignData.levels_for("hoth"):
		var tex := GalaxyPreviewArt.map_texture(map_def, "ice", GameData.tower_color("clone_trooper"))
		check_not_null(tex, "%s Fallback-Vorschau" % str((map_def as Dictionary)["id"]))
		fallback.append(tex.get_image().get_data())
	for i in fallback.size():
		for j in range(i + 1, fallback.size()):
			check(fallback[i] != fallback[j], "Fallback-Vorschau %d unterscheidet sich von %d" % [i, j])


func test_campaign_layers_keep_settings_and_help_on_top() -> void:
	_open_campaign()
	var screen: GalaxySelection = _game.galaxy_selection
	check(screen.layer > _game.main_menu.layer, "Auswahl liegt über dem Hauptmenü")
	check(screen.layer < _game.settings_panel.layer, "Einstellungen liegen über der Auswahl")
	check(screen.layer < _game.guide_panel.layer, "Hilfe liegt über der Auswahl")
	check_eq(_game.get_node("GalaxySelection"), screen)
	# Solange die Auswahl offen ist, öffnet der Startknopf sie nicht doppelt.
	screen._kill_flow_tween()
	screen._projector.set_activation(0.4)
	_game._open_campaign()
	check_almost_eq(screen.get_projector().activation, 0.4, 0.001, "zweiter Aufruf startet die Aktivierung nicht neu")
	# Ein neues Spiel schließt die Auswahl sofort.
	_game.start_new_game()
	check(not screen.is_open() and _game.is_playing())


func test_end_overlay_campaign_button_returns_to_galaxy_and_shows_progress() -> void:
	_game.start_new_game("echo_base")
	_game.hud.show_end_overlay(true, 10, 16, {"total_waves": 10, "rating": "A", "medals": 4})
	var button := _game.hud.get_end_campaign_button()
	check_not_null(button)
	check_eq(button.text, "Hauptquartier")
	_game._progress.complete("hoth", "echo_base", {"best_wave": 10, "lives_left": 16, "medals": 4, "rating": "A", "rating_score": 480})
	button.pressed.emit()
	check(_game.is_in_menu(), "Hauptquartier-Knopf führt in den Menüzustand zurück")
	check(not _game.is_playing())
	check(not _game.hud.visible)
	check(_game.is_headquarters_open(), "Hauptquartier öffnet sich nach der Schlacht")
	check(not _game.galaxy_selection.is_open(), "Planetenauswahl noch geschlossen")
	check_eq(_game.headquarters.get_progress_text(), "1 / 6 MISSIONEN · 17 %", "Hauptquartier zeigt den Fortschritt")
	_game.headquarters.activate_station("strategy_table")
	var screen: GalaxySelection = _game.galaxy_selection
	check(screen.is_open(), "Hologramm-Auswahl öffnet sich über den Strategietisch")
	check_eq(screen.get_state_name(), "ACTIVATING")
	screen.complete_transition_now()
	screen.get_hoth_button().pressed.emit()
	screen.complete_transition_now()
	var echo_meta: Dictionary = screen.get_marker_meta("echo_base")
	check_eq(str(echo_meta.get("status", "")), "completed", "Fortschritt bleibt erhalten")
	check_eq(str(echo_meta.get("best_rating", "")), "A")
	check_eq(int(echo_meta.get("best_medals", 0)), 4)
	check_eq(str(screen.get_marker_meta("whiteout_canyon").get("status", "")), "available")
	check_eq(str(screen.get_marker_meta("frozen_lake").get("status", "")), "locked")


func test_settings_reduce_motion_and_glow_reach_galaxy() -> void:
	_game.settings.data["a11y"]["reduce_motion"] = true
	_game.settings.data["graphics"]["glow"] = false
	_game._apply_runtime(_game.settings.data)
	var screen: GalaxySelection = _game.galaxy_selection
	var projector: HologramProjector = screen.get_projector()
	check(screen._reduce_motion, "reduzierte Bewegung weitergereicht")
	check(projector.reduce_motion, "Projektor dreht ohne reduzierte Bewegung")
	check(not screen._glow_enabled, "Glow-Option weitergereicht")
	_open_campaign()
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "OVERVIEW")
	check(not screen.get_planet()._idle_spin, "keine automatische Planetendrehung bei reduzierter Bewegung")
	_game.settings.data["a11y"]["reduce_motion"] = false
	_game.settings.data["graphics"]["glow"] = true
	_game._apply_runtime(_game.settings.data)
	check(not screen._reduce_motion)
	check(screen.get_planet()._idle_spin, "Ruhe rotation wieder aktiv")
	check(screen._glow_enabled)
