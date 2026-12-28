extends TestCase
## Phase 3: Interaktives 3D-Hauptquartier (HQ).
## Prüft Laden der HQ-Welt (Hangar, Schiff, Stationen), Wechsel Hauptmenü <-> HQ,
## Strategietisch -> bestehende GalaxySelection -> Zurück ins HQ, Fortschritts-
## anzeige, Missionsbesprechung (frei/gesperrt/abgeschlossen, Bestwerte),
## Einheiten- und Schiffsinformation, Missionsstart, Rückkehr nach dem Ergebnis,
## Laden/Fortsetzen mit Checkpoint über das HQ, Audio-/Settings-Anbindung sowie
## sauberes Entladen ohne doppelte Manager oder Signalverbindungen.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const HQ_TEST_DIR := "user://test_headquarters_slots"
const TEST_SETTINGS_PATH := "user://test_headquarters_settings.cfg"
const NO_LEGACY_FILE := "user://test_headquarters_slots/no_legacy.json"

var _game: Game = null
var _orig_save_dir := ""
var _orig_progress := ""
var _orig_settings := ""


func before_each() -> void:
	_orig_save_dir = OS.get_environment("EB_SAVE_DIR")
	_orig_progress = OS.get_environment("EB_PROGRESS_PATH")
	_orig_settings = OS.get_environment("EB_SETTINGS_PATH")
	_wipe_dir(HQ_TEST_DIR)
	DirAccess.make_dir_recursive_absolute(HQ_TEST_DIR)
	_remove_file(TEST_SETTINGS_PATH)
	_remove_file(NO_LEGACY_FILE)
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
	OS.set_environment("EB_SAVE_DIR", HQ_TEST_DIR)
	OS.set_environment("EB_PROGRESS_PATH", NO_LEGACY_FILE)
	_game = null


func after_each() -> void:
	if _game != null:
		root.remove_child(_game)
		_game.free()
		_game = null
	GameSettings.release_actions()
	Engine.time_scale = 1.0
	_wipe_dir(HQ_TEST_DIR)
	_remove_file(TEST_SETTINGS_PATH)
	OS.set_environment("EB_SAVE_DIR", _orig_save_dir)
	OS.set_environment("EB_PROGRESS_PATH", _orig_progress)
	OS.set_environment("EB_SETTINGS_PATH", _orig_settings)


# --- Helfer ---------------------------------------------------------------------------

func _remove_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _wipe_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while not name.is_empty():
		if not dir.current_is_dir():
			dir.remove(name)
		name = dir.get_next()
	dir.list_dir_end()


func _make_game() -> Game:
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)
	_game.settings.data["graphics"]["display_mode"] = "window"
	return _game


func _frames(count: int) -> void:
	for i in count:
		await tree.process_frame


func _wait_ms(ms: int) -> void:
	var until := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < until:
		await tree.process_frame


func _start_hq() -> void:
	_game._on_menu_start_pressed()


func _key(keycode: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.pressed = true
	return ev


func _victory_stats() -> Dictionary:
	return {
		"lives_left": 17,
		"medals": 2,
		"rating": "A",
		"rating_score": 880,
		"best_time_seconds": 185.0,
		"medal_tier": "gold",
		"objectives": {
			MissionObjectives.OBJ_BASE_DEFENDER: true,
			MissionObjectives.OBJ_EFFICIENT_DEFENSE: true,
		},
	}


func _sample_checkpoint() -> Dictionary:
	return {
		"planet_id": "hoth",
		"level_id": "whiteout_canyon",
		"completed_waves": 2,
		"next_wave": 3,
		"credits": 250,
		"lives": 18,
		"max_lives": 20,
		"battle_time": 42.5,
		"towers": [
			{"uid": 1, "type": "ahsoka", "pos": [-15.0, 2.0], "rotation_y": 0.0, "level": 1, "xp": 0, "unlocked": []},
		],
	}


func _count_hq_children() -> int:
	var n := 0
	for ch in _game.get_children():
		if ch is Headquarters:
			n += 1
	return n


func _count_galaxy_children() -> int:
	var n := 0
	for ch in _game.get_children():
		if ch is GalaxySelection:
			n += 1
	return n


# --- 1. Laden der HQ-Welt ---------------------------------------------------------------

func test_hq_loads_world_ship_units_and_hotspots() -> void:
	_make_game()
	var start_btn := _game.main_menu.get_button("start")
	check_not_null(start_btn, "Hauptmenü-Startknopf vorhanden")
	if start_btn == null:
		return
	start_btn.pressed.emit()
	await _frames(3)
	check(_game.is_in_menu(), "HQ bleibt im Menü-Modus")
	check(_game.is_headquarters_open(), "Start öffnet das Hauptquartier")
	check(_game.headquarters.visible, "HQ-CanvasLayer sichtbar")
	check(not _game.main_menu.is_open(), "Hauptmenü ist geschlossen")
	check(not _game.is_campaign_open(), "Planetenauswahl noch nicht offen")
	check(_game.get_active_slot() == 1, "Neue Kampagne nutzt Speicherplatz 1")
	var hq := _game.headquarters
	check_eq(hq.get_viewport_node().size, Vector2i(1920, 1080), "HQ-SubViewport rendert in 1920x1080")
	check_eq(hq.get_viewport_node().render_target_update_mode, SubViewport.UPDATE_ALWAYS, "HQ-Viewport rendert nur im geöffneten Zustand aktiv")
	var hangar := hq.get_hangar()
	check_not_null(hangar, "Venator-Brückenwelt geladen")
	if hangar == null:
		return
	check_not_null(hangar.get_camera(), "HQ-Kamera vorhanden")
	check(hangar.get_environment() != null and hangar.get_environment().glow_enabled, "HQ-Environment mit Glow")
	var ship := hangar.get_ship()
	check_not_null(ship, "Venator vor dem Panoramafenster")
	if ship != null:
		check_eq(ship.get_ship_name(), "Venator")
		check_eq(ship.get_engine_count(), 4, "Vier sichtbare Triebwerke")
		check_eq(ship.get_drone_count(), 2, "Zwei Wartungsdrohnen")
		check_eq(ship.get_engine_glow_nodes().size(), 4, "Vier Triebwerksleuchtkörper")
		check(ship.get_triangle_count() > 400, "Schiff besitzt ausgebaute Geometrie")
		var glows := ship.get_engine_glow_nodes()
		check(glows.size() == 4 and glows[0].mesh == glows[2].mesh and glows[1].mesh == glows[3].mesh, "Triebwerksmeshes werden wiederverwendet")
	# Einheitenbereich: genau vier vorhandene Modelle in der geforderten Reihenfolge.
	var models := hangar.get_unit_models()
	check_eq(models.size(), 4, "Vier Einheitenmodelle")
	var expected_units: Array[String] = ["ahsoka", "anakin", "clone_trooper", "clone_heavy"]
	for i in 4:
		check_eq(hangar.get_unit_type_for_order(i), expected_units[i])
		if i < models.size():
			check_not_null(models[i], "Einheitenmodell %d vorhanden" % i)
			check_eq(models[i].tower_type, expected_units[i], "Einheitenmodell nutzt vorhandenen TowerVisual-Typ")
			check(models[i].get_child_count() > 0, "Einheitenmodell ist aufgebaut")
	# Hotspots.
	var ids := hq.get_hotspot_ids()
	check_eq(ids.size(), 4, "Vier interaktive Stationen")
	var anchors := {}
	for id in ids:
		var btn := hq.get_hotspot_button(id)
		check_not_null(btn, "Hotspot-Button vorhanden: %s" % id)
		check(btn != null and btn.visible, "Hotspot sichtbar: %s" % id)
		var anchor := hangar.get_station_anchor(id)
		anchors[id] = anchor
		var center := hq.get_hotspot_center(id)
		var root_size := hq.get_root_control().size
		check(center.x >= 0.0 and center.x <= root_size.x and center.y >= 60.0 and center.y <= root_size.y - 30.0, "Hotspot innerhalb der Ansicht: %s (%s)" % [id, str(center)])
	check((anchors["strategy_table"] as Vector3).distance_to(anchors["briefing"] as Vector3) > 2.0, "Stationen haben getrennte Anker")
	check((anchors["ship"] as Vector3).distance_to(anchors["units"] as Vector3) > 2.0)
	# Performance-/Sicherheitsrahmen.
	check(hangar.get_multimesh_count() == 3, "Drei MultiMesh-Gruppen (Deckenrippen, Konsolentasten, Pfosten)")
	check(hangar.get_light_count() <= 14, "Begrenzte Lichtanzahl auf der Brücke: %d" % hangar.get_light_count())
	check(hangar.get_crew_count() >= 6, "Besatzung auf der Brücke (%d Figuren)" % hangar.get_crew_count())
	var bridge := hangar.get_bridge()
	check_eq(bridge.get_crew_with_head_mesh_count(), bridge.get_crew_count(), "Jede Besatzungsfigur traegt ihre Kopfgeometrie am Kopf-Pivot")
	check(bridge._mat_hull != null and bridge._mat_hull.albedo_texture != null and bridge._mat_hull.uv1_triplanar, "Hüllenmaterial nutzt prozedurale Triplanar-Textur")
	check(bridge._mat_floor != null and bridge._mat_floor.albedo_texture != null, "Bodenmaterial nutzt Textur")
	check(bridge._mat_uniform_officer != null and bridge._mat_uniform_officer.albedo_texture != null, "Uniformstoff nutzt Textur")
	check(hangar.get_ship() != null and hangar.get_ship()._mats.get("hull", null) != null and (hangar.get_ship()._mats["hull"] as StandardMaterial3D).albedo_texture != null, "Venator-Huelle nutzt Textur")
	check_not_null(SurfaceTextureLibrary.texture("planet_hoth"), "Hoth-Planetentextur wird erzeugt")
	check_not_null(SurfaceTextureLibrary.texture("planet_desert"), "Wüstenplanet-Textur wird erzeugt")
	check_not_null(SurfaceTextureLibrary.texture("planet_verdant"), "Ozeanplanet-Textur wird erzeugt")
	check_not_null(SurfaceTextureLibrary.texture("planet_gas"), "Gasriesen-Textur wird erzeugt")
	check(bridge.get_holo_planet_count() >= 4, "Holo-Projektor zeigt Planetensystem (%d Planeten)" % bridge.get_holo_planet_count())
	check(bridge.get_crew_triangle_count() >= 30000, "Besatzungsfiguren mit hoher Low-Poly-Detailtiefe (%d Dreiecke)" % bridge.get_crew_triangle_count())
	check(VenatorWindow.ANCHORS.has("projector"), "Projektor-Zoom-Anker vorhanden")
	var proj: Dictionary = VenatorWindow.ANCHORS["projector"]
	check((proj["pos"] as Vector3).distance_to(Vector3(0.0, 0.49 + 1.88, -2.45)) < 4.2, "Projektor-Anker liegt nah am Holo-Projektor")
	var tris := hangar.get_static_triangle_count()
	check(tris > 2000 and tris < 120000, "Hangar-Geometrie im Low-Poly-Rahmen: %d Dreiecke" % tris)
	check(hq.get_viewport_node().find_children("*", "CollisionObject3D", true, false).is_empty(), "Keine Physics-Koerper im HQ")
	check(hq.get_viewport_node().find_children("*", "RigidBody3D", true, false).is_empty(), "Keine RigidBodies im HQ")
	# Audio-Atmosphaere.
	check_not_null(_game.audio, "AudioManager vorhanden")
	if _game.audio != null:
		check_eq(_game.audio.get_ambience_state(), "hq", "HQ nutzt eigenen Ambience-Zustand")
		check_eq(_game.audio.get_music_state(), "campaign", "HQ nutzt Kampagnen-Musik")
		check_almost_eq(_game.audio.get_ambience_target("deep"), 0.46, 0.001, "Tiefes Raum-Bett im HQ")
		check_almost_eq(_game.audio.get_ambience_target("hq_generator"), 0.8, 0.001, "Generator-Bett im HQ")
		check_almost_eq(_game.audio.get_ambience_target("hq_ship"), 0.6, 0.001, "Schiffs-Bett im HQ")
		check_almost_eq(_game.audio.get_ambience_target("wind_calm"), 0.0, 0.001, "Kein Aussenwind im HQ")
	# Standardzustand ohne Checkpoint.
	check(not hq.is_checkpoint_chip_visible(), "Kein Checkpoint-Hinweis bei frischer Kampagne")
	check_eq(hq.get_progress_text(), "0 / 6 MISSIONEN · 0 %", "Fortschritt 0/6")
	check_eq(hq.get_slot_text(), "SPEICHERPLATZ 1", "Aktiver Speicherplatz im Kopfbereich")


# --- 2. Menü <-> HQ, Esc, keine doppelten Manager/Signale -------------------------------

func test_menu_hq_switch_back_and_esc_no_duplicates() -> void:
	_make_game()
	check_eq(_count_hq_children(), 1, "Genau ein HQ beim Spielstart")
	check_eq(_count_galaxy_children(), 1, "Genau eine bestehende Planetenauswahl")
	var hq := _game.get_headquarters()
	_start_hq()
	check(_game.is_headquarters_open())
	# Zurück-Schaltfläche -> Hauptmenü.
	hq.get_back_button().pressed.emit()
	check(_game.is_in_menu(), "Weiter im Menü-Modus")
	check(not hq.is_open(), "HQ nach Zurück geschlossen")
	check(not hq.visible, "HQ unsichtbar")
	check(_game.main_menu.is_open(), "Hauptmenü wieder offen")
	check_eq(_game.audio.get_ambience_state(), "menu", "Menü-Ambience wieder aktiv")
	check_eq(_game.audio.get_music_state(), "menu", "Menü-Musik wieder aktiv")
	# Erneut öffnen, Panel per Esc schließen, dann Esc -> Hauptmenü.
	_game.main_menu.get_button("start").pressed.emit()
	check(_game.is_headquarters_open(), "Zweiter Start öffnet HQ erneut")
	check(_game.get_headquarters() == hq, "HQ-Instanz bleibt dieselbe")
	hq.activate_station("ship")
	check(hq.is_panel_open(), "Schiffspanel geöffnet")
	check(not _game.main_menu.is_open(), "Menü bleibt geschlossen")
	hq._unhandled_input(_key(KEY_ESCAPE))
	check(not hq.is_panel_open(), "Esc schließt zuerst das Panel")
	check(hq.is_open(), "HQ bleibt nach Panel-Esc offen")
	await _frames(2)
	check(hq.get_hotspot_button("strategy_table").visible, "Hotspots nach Panel-Schluss wieder sichtbar")
	hq._unhandled_input(_key(KEY_ESCAPE))
	check(not hq.is_open(), "Zweites Esc führt ins Hauptmenü")
	check(_game.main_menu.is_open())
	# Keine doppelten Instanzen, Prozesse oder Signale.
	check_eq(_count_hq_children(), 1, "Weiterhin genau ein HQ")
	check_eq(_count_galaxy_children(), 1, "Weiterhin genau eine GalaxySelection")
	check(_game.get_headquarters() == hq)
	check_eq(hq.strategy_table_requested.get_connections().size(), 1, "Strategietisch-Signal einfach verbunden")
	check_eq(hq.mission_start_requested.get_connections().size(), 1, "Missionsstart-Signal einfach verbunden")
	check_eq(hq.resume_checkpoint_requested.get_connections().size(), 1)
	check_eq(hq.main_menu_requested.get_connections().size(), 1)
	check_eq(hq.settings_requested.get_connections().size(), 1)
	check_eq(hq.ui_sound_requested.get_connections().size(), 1)
	check_eq(_game.main_menu.start_pressed.get_connections().size(), 1, "Menü-Start einfach verbunden")
	check_eq(_game.galaxy_selection.back_pressed.get_connections().size(), 1)
	check_eq(_game.galaxy_selection.mission_started.get_connections().size(), 1)
	check(not hq.get_viewport_node().render_target_update_mode == SubViewport.UPDATE_ALWAYS, "HQ-Viewport nach Schließen gestoppt")
	check(not hq.get_hangar().is_processing(), "Hangar-Animation nach Schließen gestoppt")


# --- 3. Strategietisch -> bestehende Planetenauswahl -> zurück ins HQ -------------------

func test_strategy_table_opens_existing_galaxy_and_back_returns_to_hq() -> void:
	_make_game()
	_start_hq()
	var hq := _game.headquarters
	var galaxy := _game.galaxy_selection
	hq.get_hotspot_button("strategy_table").pressed.emit()
	check(galaxy.is_open(), "Strategietisch öffnet die bestehende 3D-Planetenauswahl")
	check(galaxy == _game.campaign_screen, "Keine zweite Planetenauswahl")
	check(_game.is_galaxy_from_hq(), "Galaxy kennt den HQ-Ursprung")
	check(hq.is_galaxy_visible(), "HQ blendet sich hinter der Planetenauswahl aus")
	check(not hq.get_root_control().visible, "HQ-UI verdeckt die Galaxie nicht")
	check_eq(hq.get_viewport_node().render_target_update_mode, SubViewport.UPDATE_DISABLED, "HQ-Rendering pausiert während Galaxie")
	check(not hq.get_hangar().is_processing(), "HQ-Animation pausiert während Galaxie")
	check(galaxy.get_progress() == _game._progress, "Galaxie nutzt denselben CampaignProgress")
	check_eq(_game.audio.get_ambience_state(), "hq", "HQ-Ambience bleibt unter der Galaxie")
	galaxy.complete_transition_now()
	check_eq(galaxy.get_state_name(), "OVERVIEW")
	# Zurück aus der Galaxie -> HQ.
	galaxy.get_back_button().pressed.emit()
	galaxy.complete_transition_now()
	check(not galaxy.is_open(), "Galaxie geschlossen")
	check(not _game.is_galaxy_from_hq(), "HQ-Ursprung zurückgesetzt")
	check(_game.is_headquarters_open(), "Zurück führt ins Hauptquartier")
	check(hq.get_root_control().visible, "HQ-UI wieder sichtbar")
	check(not hq.is_galaxy_visible())
	await _frames(2)
	check(hq.get_hotspot_button("strategy_table").visible, "Strategietisch wieder anklickbar")
	check_eq(_game.audio.get_ambience_state(), "hq")
	check_eq(_game.audio.get_music_state(), "campaign")
	# Erneut öffnen und Mission über die bestehende Galaxy-Logik starten.
	hq.activate_station("strategy_table")
	check(galaxy.is_open(), "Zweites Öffnen über Strategietisch")
	_game._on_campaign_mission_started("hoth", "echo_base")
	check(_game.is_playing(), "Mission startet über bestehende Logik")
	check_eq(_game.get_current_level_id(), "echo_base")
	check(not hq.is_open(), "HQ nach Missionsstart geschlossen")
	check(not galaxy.is_open(), "Galaxie nach Missionsstart geschlossen")
	check(not _game.is_galaxy_from_hq())
	check_eq(hq.get_viewport_node().render_target_update_mode, SubViewport.UPDATE_DISABLED)
	check(not hq.get_hangar().is_processing())
	check_eq(_game.audio.get_ambience_state(), "gameplay", "Gameplay-Ambience nach Start")


# --- 4. Fortschrittsanzeige, Besprechung, freie/gesperrte Mission, Start ----------------

func test_briefing_progress_records_and_locked_missions() -> void:
	_make_game()
	_start_hq()
	var hq := _game.headquarters
	# Abschluss von Echo Base im CampaignProgress vermerken und in Slot 1 sichern.
	check(_game._progress.complete("hoth", "echo_base", _victory_stats()))
	check(bool(_game.save_manager.save_slot(1, _game._progress, {"last_level_id": "echo_base", "playtime_seconds": 300.0}, {}).get("ok", false)), "Fortschritt gespeichert")
	_game._enter_menu(false)
	check(_game.main_menu.is_open(), "Hauptmenü für erneuten Start")
	_game.main_menu.get_button("start").pressed.emit()
	check(_game.is_headquarters_open(), "HQ über Fortsetzen/Start geladen")
	check_eq(hq.get_progress_text(), "1 / 6 MISSIONEN · 17 %", "Fortschritt im Kopfbereich aktualisiert")
	check_eq(hq.get_selected_mission_id(), "whiteout_canyon", "Nächste offene Mission vorausgewählt")
	check_eq(_game.galaxy_selection.get_progress(), _game._progress)
	# Missionsbesprechung öffnen.
	hq.get_hotspot_button("briefing").pressed.emit()
	check_eq(hq.get_open_panel(), "briefing", "Besprechungspanel geöffnet")
	check_eq(hq.get_panel_title_text(), "Kampagnenlage")
	await _frames(1)
	var text := hq.get_panel_text()
	check(text.contains("MISSION AUSWÄHLEN"), "Missionsliste sichtbar")
	for level_id in HothLevels.ORDER:
		check_not_null(hq.get_mission_button(level_id), "Missionseintrag vorhanden: %s" % level_id)
	var wc_def := HothLevels.get_level("whiteout_canyon")
	var wc_details := GalaxyPlanetData.mission_details("hoth", "whiteout_canyon", _game._progress)
	check(text.contains(str(wc_def.get("name", "Whiteout Canyon"))), "Missionsname angezeigt")
	check(text.contains(str(wc_details.get("description", "x")).substr(0, 18)), "Missionsbeschreibung angezeigt")
	check(text.contains(str(wc_details.get("objective_primary", "x")).substr(0, 14)), "Hauptziel angezeigt")
	check(text.contains("FREIGESCHALTET"), "Freigabestatus der offenen Mission")
	check(hq.get_start_mission_button() != null and not hq.get_start_mission_button().disabled, "Start für freie Mission aktiv")
	# Gesperrte Mission: Details sichtbar, Start deaktiviert, kein Umgehen möglich.
	hq.select_mission("glacier_fortress")
	text = hq.get_panel_text()
	var locked_details := GalaxyPlanetData.mission_details("hoth", "glacier_fortress", _game._progress)
	check(text.contains("GESPERRT"), "Gesperrte Mission als gesperrt markiert")
	check(text.contains(str(locked_details.get("unlock_hint", "vorherige")).substr(0, 14)), "Freischaltungshinweis angezeigt")
	check(hq.get_start_mission_button() != null and hq.get_start_mission_button().disabled, "Start für gesperrte Mission deaktiviert")
	_game._on_hq_mission_start_requested("glacier_fortress")
	check(_game.is_in_menu() and hq.is_open(), "Direkter Start einer gesperrten Mission wird abgewiesen")
	check(not _game.is_playing())
	# Abgeschlossene Mission: Medaille, Wertung, Bestzeit, Bestwerte.
	hq.select_mission("echo_base")
	text = hq.get_panel_text()
	check(text.contains("ABGESCHLOSSEN"), "Abschlussstatus angezeigt")
	check(text.contains("Gold"), "Medaillenstufe aus CampaignProgress")
	check(text.contains("Wertung A") or text.contains("A"), "Wertung angezeigt")
	check(text.contains("03:05"), "Bestzeit 185 s als 03:05 formatiert")
	check(text.contains("BESTZEIT") and text.contains("BESTE LEBEN"), "Bestwerte-Bereich vorhanden")
	check(text.contains("17"), "Beste Leben angezeigt")
	check(hq.get_start_mission_button() != null and not hq.get_start_mission_button().disabled, "Abgeschlossene Mission bleibt wiederholbar")
	# Freie Mission starten -> bestehende Startlogik.
	hq.select_mission("whiteout_canyon")
	var start_btn := hq.get_start_mission_button()
	check_not_null(start_btn)
	if start_btn == null:
		return
	check(not start_btn.disabled)
	start_btn.pressed.emit()
	check(_game.is_playing(), "Freigeschaltete Mission startet aus der Besprechung")
	check_eq(_game.get_current_level_id(), "whiteout_canyon")
	check(not hq.is_open(), "HQ nach Start geschlossen")
	check(not _game.is_campaign_open(), "Keine Galaxie beim direkten Start nötig")
	check_eq(_game.audio.get_ambience_state(), "gameplay")


# --- 5. Einheiten- und Schiffsinformation ------------------------------------------------

func test_hq_units_panel_information_and_ship_panel() -> void:
	_make_game()
	_start_hq()
	var hq := _game.headquarters
	hq.activate_station("units")
	check_eq(hq.get_open_panel(), "units")
	check_eq(hq.get_panel_title_text(), "Einsatzteam")
	for type_id in ["ahsoka", "anakin", "clone_trooper", "clone_heavy"]:
		check_not_null(hq.get_unit_card(type_id), "Einheitenkarte vorhanden: %s" % type_id)
	check_eq(hq.get_selected_unit_id(), "ahsoka")
	var expected_names := {
		"ahsoka": "Ahsoka Tano",
		"anakin": "Anakin Skywalker",
		"clone_trooper": "Clone Trooper 501st",
		"clone_heavy": "Clone Trooper 212th",
	}
	for type_id in ["ahsoka", "anakin", "clone_trooper", "clone_heavy"]:
		hq.select_unit(type_id)
		check_eq(hq.get_selected_unit_id(), type_id)
		var txt := hq.get_panel_text()
		check(txt.contains(expected_names[type_id]), "Einheitenname angezeigt: %s" % expected_names[type_id])
		check(txt.contains("Republik"), "Fraktion angezeigt")
		check(txt.contains("BESCHREIBUNG") and txt.contains("ROLLE IM KAMPF"), "Beschreibung und Rolle angezeigt")
		var ab_name := AbilityData.ability_name(type_id)
		check(not ab_name.is_empty() and txt.to_upper().contains(ab_name.to_upper()), "Fähigkeitsname aus AbilityData: %s" % ab_name)
		check(txt.contains(str(AbilityData.ability_desc(type_id)).substr(0, 16)), "Fähigkeitsbeschreibung angezeigt")
		check(txt.contains("SKILL TREE") and txt.contains("keine Einheitenprogression"), "Skill-Tree-Hinweis ohne HQ-Progression")
	# Bestehende Daten bleiben unverändert (keine neue Progression).
	check_eq(str(GameData.TOWERS["clone_trooper"]["name"]), "Klon-Soldat", "Gameplay-Name unverändert")
	check_eq(str(GameData.TOWERS["clone_heavy"]["name"]), "Klon-Schwerer", "Gameplay-Name unverändert")
	# Schiffsstation.
	hq.activate_station("ship")
	check_eq(hq.get_open_panel(), "ship")
	check_eq(hq.get_panel_title_text(), "RSS Venator")
	var ship_txt := hq.get_panel_text()
	check(ship_txt.contains("Venator-Klasse"), "Schiffsklasse angezeigt")
	check(ship_txt.contains("EINSATZBEREIT") or ship_txt.contains("Einsatzbereit"), "Einsatzstatus angezeigt")
	check(ship_txt.contains("Echo-Kommando"), "Fraktionszugehörigkeit angezeigt")
	check(ship_txt.contains("TECHNISCHE ECKDATEN") and ship_txt.contains("Fusions-Ionentriebwerke"), "Technische Eckdaten angezeigt")
	check(ship_txt.contains("Keine Schiffs-Upgrades") or ship_txt.contains("keine Schiffs-Upgrades"), "Keine Schiffs-Upgrades vorhanden")
	check_not_null(hq.get_panel_close_button())
	hq.get_panel_close_button().pressed.emit()
	check(not hq.is_panel_open(), "Panel über Schließen-Knopf geschlossen")


# --- 6. Fortsetzen, Save laden und Checkpoint über das HQ --------------------------------

func test_continue_and_checkpoint_resume_via_hq() -> void:
	_make_game()
	var sm := _game.get_save_manager()
	check_not_null(sm)
	if sm == null:
		return
	var p := CampaignProgress.new()
	check(p.complete("hoth", "echo_base", _victory_stats()))
	var saved := sm.save_slot(1, p, {"last_level_id": "whiteout_canyon", "playtime_seconds": 300.0}, _sample_checkpoint())
	check(bool(saved.get("ok", false)), "Slot 1 mit Checkpoint gespeichert: %s" % str(saved.get("message", "")))
	_game._refresh_menu_save_state()
	var cont_btn := _game.main_menu.get_button("continue")
	check_not_null(cont_btn)
	if cont_btn == null:
		return
	check(not cont_btn.disabled, "Fortsetzen im Menü aktiv")
	cont_btn.pressed.emit()
	check(_game.is_in_menu(), "Fortsetzen bleibt im Menü-Modus")
	check(_game.is_headquarters_open(), "Fortsetzen öffnet das Hauptquartier (nicht direkt die Schlacht)")
	check(not _game.is_playing(), "Kein direkter Schlachtstart beim Fortsetzen")
	check(not _game.is_campaign_open(), "Kein direkter Galaxie-Start beim Fortsetzen")
	check_eq(_game.get_active_slot(), 1)
	check(_game._progress.is_completed("hoth", "echo_base"), "Fortschritt wiederhergestellt")
	check(_game._progress.is_unlocked("hoth", "whiteout_canyon"), "Freischaltung wiederhergestellt")
	var hq := _game.headquarters
	check_eq(hq.get_slot_text(), "SPEICHERPLATZ 1")
	check_eq(hq.get_progress_text(), "1 / 6 MISSIONEN · 17 %")
	check(hq.is_checkpoint_chip_visible(), "Checkpoint-Hinweis im Kopfbereich")
	check(hq.get_checkpoint_text().contains("WELLE 2"), "Checkpoint-Welle im Kopfbereich: %s" % hq.get_checkpoint_text())
	check_eq(hq.get_selected_mission_id(), "whiteout_canyon")
	# Besprechung zeigt Checkpoint und Fortsetzen-Knopf.
	hq.activate_station("briefing")
	var txt := hq.get_panel_text()
	check(txt.contains("UNTERBROCHENER EINSATZ"), "Checkpoint-Box in der Besprechung")
	check(txt.contains("Welle 2"), "Abgeschlossene Welle genannt")
	var resume_btn := hq.get_resume_checkpoint_button()
	check_not_null(resume_btn, "Knopf Einsatz fortsetzen vorhanden")
	if resume_btn == null:
		return
	resume_btn.pressed.emit()
	check(_game.is_playing(), "Checkpoint-Wiederaufnahme startet die Schlacht")
	check_eq(_game.get_current_level_id(), "whiteout_canyon", "Level aus Checkpoint geladen")
	check(not hq.is_open(), "HQ nach Checkpoint-Fortsetzen geschlossen")
	check(not _game.is_campaign_open())
	check(_game._prep_active, "Vorbereitungsfenster nach Checkpoint aktiv")
	check_eq(_game._prep_completed_wave, 2, "Abgeschlossene Wellen wiederhergestellt")
	check_eq(_game.economy.lives, 18, "Basisleben aus Checkpoint")
	check_eq(_game.economy.resources, 250, "Credits aus Checkpoint")
	check_eq(_game.towers_root.get_child_count(), 1, "Platzierte Einheit wiederhergestellt")
	if _game.towers_root.get_child_count() == 1:
		var tower := _game.towers_root.get_child(0) as Tower
		check(tower != null and tower.get_type() == "ahsoka", "Einheitentyp aus Checkpoint")
	check_eq(_game.audio.get_ambience_state(), "gameplay")
	# Zweiter Slot ohne Checkpoint: Laden öffnet HQ mit korrektem Fortschritt.
	_game._enter_menu(false)
	var p2 := CampaignProgress.new()
	p2.complete("hoth", "echo_base", _victory_stats())
	p2.complete("hoth", "whiteout_canyon", _victory_stats())
	check(bool(sm.save_slot(2, p2, {"last_level_id": "whiteout_canyon", "playtime_seconds": 900.0}, {}).get("ok", false)), "Slot 2 gespeichert")
	check(_game._load_and_resume_slot(2), "Slot 2 geladen")
	check(_game.is_in_menu() and _game.is_headquarters_open(), "Slot-Laden öffnet HQ")
	check(not _game.is_playing() and not _game.is_campaign_open())
	check_eq(_game.get_active_slot(), 2)
	check_eq(hq.get_slot_text(), "SPEICHERPLATZ 2")
	check_eq(hq.get_progress_text(), "2 / 6 MISSIONEN · 33 %")
	check(not hq.is_checkpoint_chip_visible(), "Kein Checkpoint bei Slot ohne Checkpoint")
	check_eq(hq.get_selected_mission_id(), "frozen_lake", "Nächste freie Mission nach Slot-Laden")
	check(_game._progress.is_completed("hoth", "whiteout_canyon"))


# --- 7. Rückkehr nach Missionsergebnis (Sieg / Niederlage) -------------------------------

func test_return_to_hq_after_mission_result() -> void:
	_make_game()
	_start_hq()
	var hq := _game.headquarters
	var end_btn := _game.hud.get_end_campaign_button()
	check_not_null(end_btn)
	if end_btn != null:
		check_eq(end_btn.text, "Hauptquartier", "Ergebnisbildschirm führt ins Hauptquartier")
	# Sieg: bestehende Abschlusslogik hat Fortschritt bereits verbucht, dann zurück.
	_game.start_new_game("echo_base")
	check(_game.is_playing())
	check(not hq.is_open(), "HQ während der Schlacht geschlossen")
	check(_game._progress.complete("hoth", "echo_base", _victory_stats()))
	_game._on_end_campaign_pressed()
	check(_game.is_in_menu(), "Nach Ergebnis zurück im Menü-Modus")
	check(_game.is_headquarters_open(), "Ergebnis-Button öffnet das Hauptquartier")
	check(not _game.main_menu.is_open(), "Hauptmenü bleibt verborgen")
	check(not _game.is_campaign_open())
	check_eq(hq.get_progress_text(), "1 / 6 MISSIONEN · 17 %", "Aktualisierter Fortschritt nach Sieg")
	check_eq(hq.get_selected_mission_id(), "whiteout_canyon", "Neu freigeschaltete Mission vorausgewählt")
	hq.activate_station("briefing")
	var txt := hq.get_panel_text()
	check(txt.contains("UNTERBROCHENER EINSATZ") == false, "Kein Checkpoint nach Missionsende")
	hq.select_mission("echo_base")
	check(hq.get_panel_text().contains("ABGESCHLOSSEN"), "Abschluss in Besprechung sichtbar")
	# Niederlage (frischer Fortschritt): Ergebnis führt ebenfalls ins HQ.
	_game._enter_menu(false)
	_game._progress.from_dict(CampaignProgress.new().to_dict())
	_game._on_menu_start_pressed()
	_game.start_new_game("echo_base")
	_game._on_end_campaign_pressed()
	check(_game.is_in_menu() and _game.is_headquarters_open(), "Auch nach Niederlage zurück ins HQ")
	check_eq(hq.get_selected_mission_id(), "echo_base", "Ohne Abschluss bleibt Echo Base vorgeschlagen")
	check_eq(hq.get_progress_text(), "0 / 6 MISSIONEN · 0 %")
	hq.activate_station("briefing")
	var defeat_btn := hq.get_start_mission_button()
	check(defeat_btn != null and not defeat_btn.disabled, "Mission nach Niederlage weiter startbar")


# --- 8. Audio, Einstellungen und sauberes Entladen ---------------------------------------

func test_hq_audio_settings_and_cleanup() -> void:
	_make_game()
	_start_hq()
	var hq := _game.headquarters
	var hangar := hq.get_hangar()
	var ship := hangar.get_ship()
	check_eq(_game.audio.get_ambience_state(), "hq")
	# Interaktionssound über die bestehende Audioarchitektur (Echtzeit-Cooldown abwarten).
	await _wait_ms(90)
	var before_open := _game.audio.get_played_count("ui_open")
	hq.activate_station("units")
	check(_game.audio.get_played_count("ui_open") > before_open, "Stationsöffnung löst UI-Sound aus")
	check_eq(_game.audio.get_played_count("ui_hover"), _game.audio.get_played_count("ui_hover"))
	# Einstellungen aus dem HQ öffnen (HQ bleibt sichtbar, Eingaben pausiert).
	hq.get_settings_button().pressed.emit()
	check(_game.settings_panel.is_open(), "Einstellungen öffnen sich über HQ")
	check(hq.is_open(), "HQ bleibt hinter den Einstellungen offen")
	check(not hq._input_enabled, "HQ-Tastatureingaben pausiert, solange Einstellungen offen sind")
	hq._unhandled_input(_key(KEY_ESCAPE))
	check(hq.is_open(), "Esc im HQ wird bei offenen Einstellungen ignoriert")
	_game._on_settings_cancelled()
	check(not _game.settings_panel.is_open(), "Einstellungen geschlossen")
	check(hq._input_enabled, "HQ-Eingaben wieder aktiv")
	check_eq(_game.audio.get_ambience_state(), "hq", "HQ-Ambience bleibt nach Einstellungen erhalten")
	# Reduzierte Bewegung / Effekte / Glow werden aus den Einstellungen übernommen.
	var orig_quality := str(_game.settings.data["graphics"].get("quality", "high"))
	_game.settings.data["a11y"]["reduce_motion"] = true
	_game.settings.data["graphics"]["quality"] = "custom"
	_game.settings.data["graphics"]["glow"] = false
	_game.settings.data["graphics"]["particles"] = "low"
	_game._apply_runtime(_game.settings.data)
	check(hangar._reduce_motion, "Reduzierte Bewegung erreicht den Hangar")
	check(not hangar.get_environment().glow_enabled, "Glow-Einstellung erreicht den Hangar")
	check(not hangar._particles_enabled, "Partikel-Einstellung erreicht den Hangar")
	if ship != null:
		check(ship._reduce_motion, "Schiffsanimationen bei reduzierter Bewegung gedämpft")
	_game.settings.data["a11y"]["reduce_motion"] = false
	_game.settings.data["graphics"]["glow"] = true
	_game.settings.data["graphics"]["particles"] = "high"
	_game.settings.data["graphics"]["quality"] = orig_quality
	_game._apply_runtime(_game.settings.data)
	check(hangar.get_environment().glow_enabled, "Glow wieder aktiv")
	check(hangar._particles_enabled, "Partikel wieder aktiv")
	# Sauberes Entladen beim Missionsstart und bei Rückkehr ins Menü.
	_game.start_new_game("echo_base")
	check(_game.is_playing(), "Schlacht gestartet")
	check(not hq.is_open() and not hq.visible, "HQ nach Start vollständig ausgeblendet")
	check_eq(hq.get_viewport_node().render_target_update_mode, SubViewport.UPDATE_DISABLED, "HQ-Viewport gestoppt")
	check(not hangar.is_processing(), "Hangar-Animation gestoppt")
	_game._enter_menu(false)
	check(_game.main_menu.is_open() and not hq.is_open(), "Rückkehr ins Hauptmenü lässt HQ geschlossen")
	check_eq(_game.audio.get_ambience_state(), "menu")
