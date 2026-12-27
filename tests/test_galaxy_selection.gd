extends TestCase
## Tests des neuen holografischen Planetennavigationssystems:
## Drei Koerper (Hoth + zwei Platzhalter), Karussell/Flanken, Quaternionen-Rotation,
## Traegheit, Klick-vs-Drag, Zoom, Rueckseitenblendung, Verbindungslinie, Detailkarte,
## Platzhalterstatus, Kampagnen-Startschutz, Lebenszyklus und Darstellungsstruktur.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_galaxy_selection_settings.cfg"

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


func _screen() -> GalaxySelection:
	return _game.galaxy_selection


func _open_overview() -> GalaxySelection:
	_game.main_menu.get_button("start").pressed.emit()
	var screen := _screen()
	screen.complete_transition_now()
	return screen


func _open_zoomed() -> GalaxySelection:
	var screen := _open_overview()
	screen._on_overview_action_pressed()
	screen.complete_transition_now()
	return screen


func _key(keycode: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode as Key
	event.pressed = true
	return event


func _refresh_screen(screen: GalaxySelection) -> void:
	screen._update_markers_screen()
	screen._update_selection_view()


func _free_point_near_center(screen: GalaxySelection) -> Vector2:
	var center := screen._planet_center_screen()
	if screen._marker_at(center).is_empty():
		return center
	for raw_r in [18.0, 28.0, 38.0, 50.0]:
		var r := float(raw_r)
		for k in 12:
			var p := center + Vector2.from_angle(float(k) * TAU / 12.0) * r
			if screen._marker_at(p).is_empty():
				return p
	return center


func _contains_text(node: Node, needle: String) -> bool:
	if node == null:
		return false
	if node is Label and (node as Label).text.contains(needle):
		return true
	if node is Button and (node as Button).text.contains(needle):
		return true
	for child in node.get_children():
		if _contains_text(child, needle):
			return true
	return false


# --- Daten, drei Koerper, Platzhalter ---------------------------------------

func test_three_bodies_profiles_and_placeholder_metadata() -> void:
	check_eq(GalaxyPlanetData.body_ids(), ["hoth", "unknown_02", "unknown_03"], "genau drei Planeten")
	var defs := GalaxyPlanetData.bodies()
	check_eq(defs.size(), 3)
	var hoth_profile := GalaxyPlanetData.planet_profile("hoth")
	var p02 := GalaxyPlanetData.planet_profile("unknown_02")
	var p03 := GalaxyPlanetData.planet_profile("unknown_03")
	check_eq(str(hoth_profile.get("name", "")), "Hoth")
	check(bool(hoth_profile.get("playable", false)))
	check(not bool(hoth_profile.get("placeholder", true)))
	check_almost_eq(float(hoth_profile.get("overview_scale", 0.0)), 0.90, 0.001)
	check_almost_eq(float(hoth_profile.get("zoom_scale", 0.0)), 1.42, 0.001)
	check_eq(str(p02.get("name", "")), "UNBEKANNTES SYSTEM 02")
	check_eq(str(p03.get("name", "")), "UNBEKANNTES SYSTEM 03")
	check_eq(str(p02.get("style", "")), "desert")
	check_eq(str(p03.get("style", "")), "verdant")
	check(str(p02.get("placeholder_headline", "")) == "PLANET NOCH NICHT VERFÜGBAR")
	check(str(p03.get("placeholder_headline", "")) == "PLANET NOCH NICHT VERFÜGBAR")
	check(str(p02.get("placeholder_text", "")).contains("noch nicht vollständig kartiert"))
	check(str(p03.get("placeholder_text", "")).contains("noch nicht vollständig kartiert"))
	check(not bool(p02.get("playable", true)) and not bool(p03.get("playable", true)))
	check(bool(p02.get("placeholder", false)) and bool(p03.get("placeholder", false)))
	# Unterschiedliche visuelle Identitaet: eigene Paletten und Shader-Parameter.
	var look02: Dictionary = p02.get("look", {})
	var look03: Dictionary = p03.get("look", {})
	var pal02: Dictionary = p02.get("palette", {})
	var pal03: Dictionary = p03.get("palette", {})
	check(not look02.is_empty() and not look03.is_empty())
	check(not pal02.is_empty() and not pal03.is_empty(), "eigene Paletten")
	check((pal02.get("sand", Color.BLACK) as Color) != (pal03.get("ocean", Color.BLACK) as Color), "verschiedene Grundfarben")
	check((look02.get("ring", Color.BLACK) as Color) != (look03.get("ring", Color.BLACK) as Color), "verschiedene Atmosphaeren/Akzente")
	check(int(p02.get("seed", 0)) != int(p03.get("seed", 0)) or p02.get("seed", 0) != p03.get("seed", 0))
	check(GalaxyPlanetData.is_placeholder("unknown_02") and GalaxyPlanetData.is_placeholder("unknown_03"))
	check(not GalaxyPlanetData.is_placeholder("hoth"))
	check(not GalaxyPlanetData.has_body("tatooine"))
	check(GalaxyPlanetData.planet_profile("tatooine").is_empty())
	check_eq(GalaxyPlanetData.playable_planet_ids(), ["hoth"])
	# Platzhalter sind keine Kampagnenplaneten und besitzen keine Level/Marker.
	var future := GalaxyPlanetData.future_slots()
	check_eq(future.size(), 2)
	for slot in future:
		var id := str(slot.get("id", ""))
		check(not id.is_empty())
		check(not CampaignData.has_planet(id), "%s fehlt in CampaignData" % id)
		check(CampaignData.level_ids_for(id).is_empty(), "%s hat keine Level" % id)
		check(GalaxyPlanetData.markers_for(id).is_empty(), "%s hat keine Missionsmarker" % id)
		check(GalaxyPlanetData.mission_details(id, "any").is_empty(), "%s hat keine Missionsdaten" % id)
		check(str(slot.get("status", "")) == "PLATZHALTER", "Kompatibilitaetsstatus im Slot")


func test_hoth_markers_and_mission_details_match_campaign_data() -> void:
	check_eq(GalaxyPlanetData.direction_from_angles(0.0, 0.0).distance_to(Vector3(0, 0, 1)), 0.0)
	check(GalaxyPlanetData.direction_from_angles(90.0, 0.0).is_equal_approx(Vector3(1, 0, 0)))
	check(GalaxyPlanetData.direction_from_angles(0.0, 90.0).is_equal_approx(Vector3(0, 1, 0)))
	var markers := GalaxyPlanetData.markers_for("hoth")
	var ids := CampaignData.level_ids_for("hoth")
	check_eq(markers.size(), 6, "sechs Hoth-Marker")
	check_eq(ids.size(), 6)
	var dirs: Array[Vector3] = []
	for i in markers.size():
		var def: Dictionary = markers[i]
		var id := str(def.get("level_id", ""))
		check_eq(id, ids[i], "Marker-Reihenfolge entspricht CampaignData")
		check_eq(int(def.get("level_number", 0)), i + 1)
		var dir: Vector3 = def.get("surface_dir", Vector3.ZERO)
		check_almost_eq(dir.length(), 1.0, 0.0001, "%s ist Einheitsvektor" % id)
		check(dir.z > 0.0, "%s liegt initial auf der Vorderseite" % id)
		for other in dirs:
			check(dir.angle_to(other) > deg_to_rad(18.0), "Missionspunkte sind verteilt")
		dirs.append(dir)
		var details := GalaxyPlanetData.mission_details("hoth", id, CampaignProgress.new())
		var level := HothLevels.get_level(id)
		check_eq(str(details.get("name", "")), str(level.get("name", "")))
		check_eq(str(details.get("description", "")), str(level.get("description", "")))
		check_eq(str(details.get("difficulty", "")), str(level.get("difficulty", "")))
		check_eq(int(details.get("difficulty_rank", 0)), int(level.get("difficulty_rank", 0)))
		check_eq(int(details.get("route_count", 0)), (level.get("route_order", []) as Array).size())
		check_eq(int(details.get("wave_count", 0)), (level.get("waves", []) as Array).size())
		check(not str(details.get("enemies_text", "")).is_empty())
		check(not str(details.get("environment_text", "")).is_empty())
		check(not str(details.get("objective_primary", "")).is_empty())
		check(not (details.get("objective_optional", []) as Array).is_empty(), "optionale Ziele vorhanden")
		check_not_null(GalaxyPlanetData.preview_texture("hoth", id), "%s Vorschau" % id)
		if i == 0:
			check_eq(str(details.get("status", "")), "available")
		else:
			check_eq(str(details.get("status", "")), "locked")
			check(str(details.get("unlock_hint", "")).contains("Schließe zuerst"))
	# Fortschritt: Abschluss, Bestwertung, Singular/Plural.
	var progress := CampaignProgress.new()
	progress.complete("hoth", "echo_base", {"best_wave": 10, "lives_left": 15, "medals": 4, "rating": "A", "rating_score": 480, "objectives": {"base_defender": true}})
	var done := GalaxyPlanetData.mission_details("hoth", "echo_base", progress)
	check_eq(str(done.get("status", "")), "completed")
	var record := str(done.get("record_text", ""))
	check(record.contains("Wertung A"), "Bestwertung im Text")
	check(record.contains("4 Medaillen"), "Medaillen im Text")
	check(record.contains("1 Ziel") and not record.contains("1 Ziele"), "Singular fuer ein Ziel")
	check_eq(int(done.get("best_medals", 0)), 4)
	check_eq(str(GalaxyPlanetData.mission_details("hoth", "whiteout_canyon", progress).get("status", "")), "available")
	check_eq(str(GalaxyPlanetData.mission_details("hoth", "frozen_lake", progress).get("status", "")), "locked")


# --- Karussell und Zoom ------------------------------------------------------

func test_carousel_three_bodies_flanks_never_overlap() -> void:
	var screen := _open_overview()
	var carousel: PlanetCarousel = screen.get_carousel()
	check_eq(carousel.planet_ids(), ["hoth", "unknown_02", "unknown_03"])
	var hoth := carousel.get_planet("hoth")
	var p02 := carousel.get_planet("unknown_02")
	var p03 := carousel.get_planet("unknown_03")
	check(hoth.position.distance_to(PlanetCarousel.OVERVIEW_ACTIVE_POS) < 0.01, "Hoth zentriert")
	check(hoth.scale.x > p02.scale.x and hoth.scale.x > p03.scale.x, "aktiver Planet groesser")
	check_almost_eq(p02.scale.x, float(GalaxyPlanetData.planet_profile("unknown_02").get("overview_scale", 0.74)) * PlanetCarousel.OVERVIEW_FLANK_SCALE, 0.01)
	check(p02.position.x < -1.0 and p03.position.x > 1.0, "Flanken liegen links und rechts")
	check(absf(p02.position.z - p03.position.z) > 0.01, "Flanken gestaffelt in der Tiefe")
	# Aktiver Platzhalter: die beiden anderen liegen je links/rechts, nie uebereinander.
	carousel.set_layout("unknown_02", false, 0.0, true)
	check(hoth.position.x < -1.0 and p03.position.x > 1.0, "Hoth links, 03 rechts bei aktivem 02")
	carousel.set_layout("unknown_03", false, 0.0, true)
	check(hoth.position.x < -1.0 and p02.position.x > 1.0, "Hoth links, 02 rechts bei aktivem 03")
	# Fokusansicht: aktiver Planet gross, Flanken klein und getrennt.
	carousel.set_layout("hoth", true, 0.0, true)
	check_almost_eq(hoth.scale.x, 1.42, 0.001, "Zoomgroesse Hoth")
	check(p02.position.x < -1.0 and p03.position.x > 1.0, "Flanken in der Fokusansicht getrennt")
	check(p02.scale.x < hoth.scale.x * 0.5 and p03.scale.x < hoth.scale.x * 0.5, "Flanken deutlich kleiner")
	carousel.set_zoom_display(1.2)
	check_almost_eq(hoth.scale.x, 1.42 * 1.20, 0.002, "Zoomfaktor skaliert den aktiven Planeten")
	check(not carousel.is_transitioning())
	# Weicher Zwischenzustand der Wechselanimation.
	carousel.set_layout("unknown_03", true, 0.9)
	check(carousel.is_transitioning())
	var hoth_start := hoth.position
	carousel.advance(0.3)
	check(carousel.is_transitioning())
	check(not hoth.position.is_equal_approx(hoth_start), "alter Planet bewegt sich waehrend des Wechsels")
	carousel.advance(5.0)
	check(not carousel.is_transitioning())
	check(p03.position.distance_to(PlanetCarousel.ZOOM_ACTIVE_POS) < 0.01)


func test_zoom_keeps_center_markers_and_connector_consistent() -> void:
	var screen := _open_zoomed()
	var planet := screen.get_planet()
	check_eq(planet.planet_id, "hoth")
	check(screen.get_overview_panel().visible == false)
	check(screen.get_zoom_panel().visible, "Missionskontrolle sichtbar")
	check_eq(screen.get_visible_marker_ids().size(), 6, "alle sechs Marker sichtbar")
	screen.select_mission("echo_base")
	_refresh_screen(screen)
	check(screen.get_card().is_showing())
	var center_before := screen._planet_center_screen()
	var radius_before := screen._planet_screen_radius()
	var marker_before := screen.get_marker_screen_pos("echo_base")
	var scale_before := planet.scale.x
	for i in 6:
		screen._on_wheel(-1)
	check_almost_eq(screen.get_zoom_target(), GalaxySelection.ZOOM_MAX, 0.001, "Mausrad zoomt hinein bis zum Maximalwert")
	for i in 4:
		screen._update_zoom_display(1.0)
	check(screen.get_zoom_display() > 1.2, "Zoom weich angenaehert (%.3f)" % screen.get_zoom_display())
	check(planet.scale.x > scale_before + 0.2, "Planet vergroessert sich")
	check(planet.position.distance_to(PlanetCarousel.ZOOM_ACTIVE_POS) < 0.01, "Planet haelt seinen Mittelpunkt")
	var center_after := screen._planet_center_screen()
	check(center_before.distance_to(center_after) < 1.5, "Bildschirmmittelpunkt bleibt stabil")
	check(screen._planet_screen_radius() > radius_before + 10.0, "Sichtbarer Radius waechst")
	_refresh_screen(screen)
	var marker_after := screen.get_marker_screen_pos("echo_base")
	var dir_before := (marker_before - center_before).normalized()
	var dir_after := (marker_after - center_after).normalized()
	check(dir_after.distance_to(dir_before) < 0.01, "Marker bleibt an derselben Oberflaechenstelle")
	var echo_marker := planet.get_marker("echo_base")
	var world_dir := (echo_marker.global_position - planet.global_position).normalized()
	check(world_dir.dot((planet.get_node("Orientation") as Node3D).global_transform.basis * echo_marker.position.normalized()) > 0.999, "Marker exakt radial verankert")
	check_almost_eq(echo_marker.position.length(), planet.surface_radius_for_dir(echo_marker.position.normalized()) + 0.005, 0.002, "Oberflaechenabstand bleibt beim Zoom")
	check(screen.get_connector().build_path()[0].distance_to(marker_after) < 0.5, "Linie folgt dem Marker beim Zoom")
	check(not screen.get_card().is_occluded() and screen.get_card().visible)
	for i in 10:
		screen._on_wheel(1)
	check_almost_eq(screen.get_zoom_target(), GalaxySelection.ZOOM_MIN, 0.001, "wieder auf Minimalzoom")
	for i in 6:
		screen._update_zoom_display(1.0)
	check_almost_eq(screen.get_zoom_display(), 1.0, 0.002)
	check_almost_eq(planet.scale.x, 1.42, 0.01)


# --- Rotation, Quaternionen, Traegheit --------------------------------------

func test_quaternion_rotation_axes_stable_after_pitch() -> void:
	var c := PlanetRotationController.new(0.2, -0.3, 0.05)
	var base := c.base_basis()
	c.reset()
	check(c.basis().is_equal_approx(base))
	# Horizontales Ziehen: reine Yaw-Aenderung, Pitch unveraendert.
	c.apply_drag_pixels(Vector2(100.0, 0.0))
	check_almost_eq(c.yaw, 100.0 * PlanetRotationController.YAW_PER_PIXEL, 0.0001)
	check_almost_eq(c.pitch, 0.0, 0.0001, "Horizontaldrag kippt nicht")
	# Vertikales Ziehen: reine Pitch-Aenderung, Yaw unveraendert.
	c.apply_drag_pixels(Vector2(0.0, 80.0))
	check_almost_eq(c.pitch, 80.0 * PlanetRotationController.PITCH_PER_PIXEL, 0.0001)
	check_almost_eq(c.yaw, 100.0 * PlanetRotationController.YAW_PER_PIXEL, 0.0001, "Vertikaldrag dreht nicht seitlich")
	# Auch nach starkem Kippen bleibt horizontales Ziehen eine reine Drehung um die Welt-Y-Achse.
	c.set_angles(0.35, 0.85)
	var before := c.basis()
	var yaw_before := c.yaw
	var pitch_before := c.pitch
	c.apply_drag_pixels(Vector2(60.0, 0.0))
	check_almost_eq(c.pitch, pitch_before, 0.0001, "Pitch bleibt beim Horizontalzug nach dem Kippen konstant")
	check_almost_eq(c.yaw, wrapf(yaw_before + 60.0 * PlanetRotationController.YAW_PER_PIXEL, -PI, PI), 0.0001)
	var expected := Basis(Quaternion(Vector3.UP, c.yaw) * Quaternion(Vector3.RIGHT, c.pitch)) * base
	check(c.basis().is_equal_approx(expected), "Basis bleibt Qy * Qx * Basis (kein Rollen)")
	check(c.quaternion().is_equal_approx(expected.get_rotation_quaternion()) or absf(c.quaternion().dot(expected.get_rotation_quaternion())) > 0.9999)
	check_almost_eq(c.quaternion().length(), 1.0, 0.0001)
	# Lokale Hochachse kippt nur entsprechend Pitch/Yaw, ohne zusaetzliche Rollkomponente.
	var q_delta := (c.basis() * before.inverse()).get_rotation_quaternion()
	check(q_delta.get_axis().dot(Vector3.UP) > 0.9999, "Drehung erfolgt um die senkrechte Weltachse")
	check_almost_eq(absf(q_delta.get_angle()), 60.0 * PlanetRotationController.YAW_PER_PIXEL, 0.001)
	# Pitch ist begrenzt, Yaw laeuft weiter.
	c.apply_drag_pixels(Vector2(0.0, 100000.0))
	check_almost_eq(c.pitch, PlanetRotationController.MAX_PITCH, 0.0001, "Kippen nach oben begrenzt")
	c.apply_drag_pixels(Vector2(0.0, -200000.0))
	check_almost_eq(c.pitch, PlanetRotationController.MIN_PITCH, 0.0001, "Kippen nach unten begrenzt")
	# Mehrfache Richtungswechsel ohne Achsenfehler.
	for step in [Vector2(40, 0), Vector2(-90, 30), Vector2(0, -60), Vector2(55, 0), Vector2(0, 25)]:
		c.apply_drag_pixels(step)
	var expected_final := Basis(Quaternion(Vector3.UP, c.yaw) * Quaternion(Vector3.RIGHT, c.pitch)) * base
	check(c.basis().is_equal_approx(expected_final), "Basis nach Richtungswechseln stabil")


func test_inertia_is_subtle_bounded_decelerates_and_stops() -> void:
	var c := PlanetRotationController.new()
	c.release_with_velocity(Vector2(1000.0, -1000.0))
	check(c.velocity.length() <= PlanetRotationController.MAX_ANGULAR_SPEED + 0.001, "Traegheit ist begrenzt")
	check(c.velocity.length() <= 1000.0 * PlanetRotationController.INERTIA_SCALE + 0.001, "Traegheitsfaktor ist dezent")
	c.set_angles(0.0, 0.0)
	c.release_with_velocity(Vector2(3.0, 0.0))
	var v0 := c.velocity.length()
	check(v0 > 0.5 and v0 <= PlanetRotationController.MAX_ANGULAR_SPEED)
	var prev_speed := v0
	var prev_yaw := 0.0
	var steps := 0
	var monotonic := true
	while c.velocity != Vector2.ZERO and steps < 600:
		c.advance(1.0 / 60.0)
		var speed := c.velocity.length()
		if speed > prev_speed + 0.0001:
			monotonic = false
		prev_speed = speed
		steps += 1
		check(c.yaw >= prev_yaw - 0.0001, "Traegheit dreht nicht rueckwaerts")
		prev_yaw = c.yaw
	check(monotonic, "Geschwindigkeit nimmt gleichmaessig ab")
	check(steps < 600, "Traegheit kommt kontrolliert zum Stillstand")
	check_eq(c.velocity, Vector2.ZERO)
	check(prev_yaw > 0.05, "sanfter Nachlauf vorhanden")
	check(prev_yaw < deg_to_rad(32.0), "Nachlauf bleibt dezent (%.1f Grad)" % rad_to_deg(prev_yaw))
	var yaw_rest := c.yaw
	for i in 30:
		c.advance(1.0 / 60.0)
	check_almost_eq(c.yaw, yaw_rest, 0.0001, "kein dauerhaftes Weiterdrehen")
	# Reduzierte Bewegung schaltet die Traegheit ab.
	c.release_with_velocity(Vector2(3.0, 2.0), true)
	check_eq(c.velocity, Vector2.ZERO)


func test_pointer_drag_threshold_inertia_and_pivot() -> void:
	var screen := _open_zoomed()
	var planet := screen.get_planet()
	planet.set_idle_rotation(false)
	var center := _free_point_near_center(screen)
	var yaw0 := planet.yaw()
	var pivot_world := planet.global_position
	# Kleine Bewegung unter der Schwelle ist ein Klick, keine Drehung.
	screen.pointer_down(center)
	screen.pointer_move(center + Vector2(3.0, 2.0))
	check(not screen._drag_active, "unter der Drag-Schwelle keine Drehung")
	check_almost_eq(planet.yaw(), yaw0, 0.0001)
	screen.pointer_up(center + Vector2(3.0, 2.0))
	check_almost_eq(planet.yaw(), yaw0, 0.0001, "Klick dreht den Planeten nicht")
	check_eq(screen.get_state_name(), "ZOOMED")
	# Horizontaldrag: exakte Winkelzuordnung, kein Kippen, kein Missionsstart.
	screen.pointer_down(center)
	screen.pointer_move(center + Vector2(40.0, 0.0))
	check(screen._drag_active, "Ziehen ab Schwelle aktiv")
	check_almost_eq(planet.yaw(), yaw0 + 40.0 * PlanetRotationController.YAW_PER_PIXEL, 0.0005, "Horizontaldrag folgt exakt der Maus")
	check_almost_eq(planet.pitch(), 0.0, 0.0001, "Horizontaldrag kippt nicht")
	screen.pointer_move(center + Vector2(90.0, 0.0))
	check_almost_eq(planet.yaw(), yaw0 + 90.0 * PlanetRotationController.YAW_PER_PIXEL, 0.0005)
	check(planet.global_position.distance_to(pivot_world) < 0.0001, "Drehpunkt bleibt der Planetenmittelpunkt")
	screen.pointer_up(center + Vector2(90.0, 0.0))
	check(not screen._drag_active)
	check(screen._drag_vel_rad == Vector2.ZERO)
	var vel_after_release := planet.controller.velocity
	check(vel_after_release.length() > 0.05, "dezente Traegheit nach dem Loslassen")
	# Nachlauf ueber die echte Planetenrotation.
	var yaw_release := planet.yaw()
	planet.advance_rotation(0.05)
	check(planet.yaw() > yaw_release + 0.002, "Planet dreht kurz nach")
	var v_prev := planet.controller.velocity.length()
	var guard := 0
	while planet.controller.velocity != Vector2.ZERO and guard < 300:
		planet.advance_rotation(0.05)
		check(planet.controller.velocity.length() <= v_prev + 0.0001, "Traegheit beschleunigt nicht")
		v_prev = planet.controller.velocity.length()
		guard += 1
	check(planet.controller.velocity == Vector2.ZERO, "Traegheit stoppt sanft")
	var yaw_rest := planet.yaw()
	planet.advance_rotation(1.0)
	check_almost_eq(planet.yaw(), yaw_rest, 0.0001, "Stillstand bleibt erhalten")
	check_eq(screen.get_state_name(), "ZOOMED", "Drehen wechselt keinen Zustand")
	check_eq(screen.get_selected_mission(), "", "Drehen waehlt keine Mission")
	check(not _game.is_playing(), "Drehen startet kein Level")
	# Vertikaldrag.
	planet.set_orientation(0.0, 0.0)
	center = _free_point_near_center(screen)
	screen.pointer_down(center)
	screen.pointer_move(center + Vector2(0.0, 30.0))
	screen.pointer_move(center + Vector2(0.0, 60.0))
	check_almost_eq(planet.pitch(), 60.0 * PlanetRotationController.PITCH_PER_PIXEL, 0.0005, "Vertikaldrag folgt exakt der Maus")
	check_almost_eq(planet.yaw(), 0.0, 0.0001, "Vertikaldrag dreht nicht seitlich")
	screen.pointer_up(center + Vector2(0.0, 60.0))
	planet.controller.velocity = Vector2.ZERO
	# Neigung begrenzt.
	center = _free_point_near_center(screen)
	screen.pointer_down(center)
	screen.pointer_move(center + Vector2(0.0, 2000.0))
	check_almost_eq(planet.pitch(), PlanetRotationController.MAX_PITCH, 0.0005)
	screen.pointer_move(center + Vector2(0.0, -6000.0))
	check_almost_eq(planet.pitch(), PlanetRotationController.MIN_PITCH, 0.0005)
	screen.pointer_up(center + Vector2(0.0, -6000.0))
	planet.controller.velocity = Vector2.ZERO
	# UI-Platten blockieren Rotation; nur freie Leinwand dreht.
	screen._update_panels_for_state(true)
	check(screen._pointer_over_ui(screen.get_top_bar().get_global_rect().get_center()), "Top-Bar blockiert")
	check(screen._pointer_over_ui(screen.get_planet_selector().get_global_rect().get_center()), "Planetenwaehler blockiert")
	check(screen._pointer_over_ui(screen.get_zoom_panel().get_global_rect().get_center()), "Missionskontrolle blockiert")
	check(not screen._pointer_over_ui(screen._planet_center_screen()), "freie Planetenflaeche ist durchlaessig")
	check_eq(screen.get_root_control().mouse_filter, Control.MOUSE_FILTER_STOP)
	check_eq(screen.get_top_bar().mouse_filter, Control.MOUSE_FILTER_STOP)
	check_eq(screen.get_planet_selector().mouse_filter, Control.MOUSE_FILTER_STOP)
	check_eq(screen.get_zoom_panel().mouse_filter, Control.MOUSE_FILTER_STOP)
	check_eq(screen.get_card().mouse_filter, Control.MOUSE_FILTER_STOP)
	check_eq(screen.get_connector().mouse_filter, Control.MOUSE_FILTER_IGNORE)
	check_eq(screen.get_hint_bar().mouse_filter, Control.MOUSE_FILTER_IGNORE)
	check_eq(screen.get_backside_notice().mouse_filter, Control.MOUSE_FILTER_STOP, "Backside-Hinweis ist bedienbar")


# --- Marker, Karte, Linie ----------------------------------------------------

func test_marker_picking_click_vs_drag_and_card_close() -> void:
	var screen := _open_zoomed()
	var planet := screen.get_planet()
	planet.set_idle_rotation(false)
	_refresh_screen(screen)
	var echo_pos := screen.get_marker_screen_pos("echo_base")
	check_eq(screen._marker_at(echo_pos), "echo_base")
	check_eq(screen._marker_at(echo_pos + Vector2(8.0, -6.0)), "echo_base", "grosszuegiges Fanggebiet")
	check_eq(screen._marker_at(echo_pos + Vector2(200.0, 0.0)), "")
	var selected: Array = []
	var started: Array = []
	screen.mission_selected.connect(func(pid: String, lid: String) -> void: selected.append("%s/%s" % [pid, lid]))
	screen.mission_started.connect(func(pid: String, lid: String) -> void: started.append("%s/%s" % [pid, lid]))
	# Druck auf Marker + Bewegung: keine Drehung, keine Auswahl, kein Start.
	var yaw_a := planet.yaw()
	screen.pointer_down(echo_pos)
	check(not screen._drag_active and screen._pressed_marker == "echo_base", "Marker-Press startet keinen Dreh-Kandidaten")
	screen.pointer_move(echo_pos + Vector2(45.0, 14.0))
	screen.pointer_up(echo_pos + Vector2(45.0, 14.0))
	check_almost_eq(planet.yaw(), yaw_a, 0.0001, "Ziehen ab Marker dreht nicht")
	check_eq(selected.size(), 0, "Ziehen ab Marker waehlt nicht")
	check_eq(started.size(), 0)
	# Sauberer Klick waehlt die Mission.
	screen.pointer_down(echo_pos)
	screen.pointer_up(echo_pos)
	check_eq(selected, ["hoth/echo_base"])
	check_eq(screen.get_selected_mission(), "echo_base")
	check(screen.get_card().is_showing() and screen.get_card().visible)
	check(screen.get_connector()._active, "Verbindungslinie aktiv")
	check(not screen.get_zoom_panel().visible, "Karte verdraengt die Missionskontrolle")
	check_almost_eq(planet.yaw(), yaw_a, 0.0001, "Marker-Klick dreht nicht")
	check_eq(started.size(), 0, "Klick startet noch kein Level")
	# Klick auf freie Planetenflaeche schliesst die Karte.
	var empty := _free_point_near_center(screen)
	screen.pointer_down(empty)
	screen.pointer_up(empty)
	check_eq(screen.get_selected_mission(), "")
	check(not screen.get_card().is_showing())
	check(screen.get_zoom_panel().visible)
	# Gesperrter Marker: Karte erscheint, Start bleibt gesperrt.
	_refresh_screen(screen)
	var frozen_pos := screen.get_marker_screen_pos("frozen_lake")
	check_eq(screen._marker_at(frozen_pos), "frozen_lake")
	screen.pointer_down(frozen_pos)
	screen.pointer_up(frozen_pos)
	check_eq(screen.get_selected_mission(), "frozen_lake")
	check(screen.get_card().is_showing())
	check(screen.get_card().is_start_disabled(), "gesperrte Mission nicht startbar")
	check(_contains_text(screen.get_card(), "GESPERRT"))


func test_backside_hides_marker_card_and_connector_then_focus_restores() -> void:
	var screen := _open_zoomed()
	var planet := screen.get_planet()
	var card := screen.get_card()
	var connector := screen.get_connector()
	screen.select_mission("echo_base")
	_refresh_screen(screen)
	var marker := planet.get_marker("echo_base")
	check(marker.visible and card.visible and connector._active)
	check(not screen._selected_on_back)
	# Ausgewaehlten Punkt auf die Rueckseite drehen.
	planet.rotate_view(PI, 0.0)
	_refresh_screen(screen)
	check(screen._selected_on_back, "Rueckseite erkannt")
	check(not marker.visible, "Rueckseiten-Marker ausgeblendet")
	check(not connector._active, "Linie abgeschaltet")
	check(card.is_occluded() and not card.visible, "Karte weicht der Alternative")
	check(screen.get_backside_notice().visible, "Alternativanzeige sichtbar")
	check(_contains_text(screen.get_backside_notice(), "ECHO BASE PERIMETER"), "Alternative nennt die Mission")
	check_eq(screen.get_selected_mission(), "echo_base", "Auswahl bleibt erhalten")
	check_eq(screen.get_state_name(), "ZOOMED")
	check(screen._marker_at(screen.get_marker_screen_pos("echo_base")) != "echo_base" or screen.get_marker_screen("echo_base").is_empty())
	# Fokus-Aktion dreht den Marker weich zurueck in die Vorderansicht.
	screen.focus_selected_marker(true)
	_refresh_screen(screen)
	check(not screen._selected_on_back, "Fokus bringt Marker nach vorne")
	check(marker.visible, "Marker wieder sichtbar")
	check(connector._active, "Linie wieder aktiv")
	check(not card.is_occluded() and card.visible and card.is_showing())
	check(not screen.get_backside_notice().visible)
	var facing := (screen.get_camera().global_position - marker.anchor_world()).normalized().dot(marker.outward_normal_world())
	check(facing > 0.25, "Marker zeigt zur Kamera (%.2f)" % facing)
	check(connector.build_path()[0].distance_to(screen.get_marker_screen_pos("echo_base")) < 0.5)
	# Rueckdrehung in die Ruhelage stellt ebenfalls alles wieder her.
	planet.set_orientation(0.0, 0.0)
	_refresh_screen(screen)
	check(not screen._selected_on_back and card.visible and connector._active)


func test_connector_path_starts_at_marker_and_avoids_planet_disc() -> void:
	var screen := _open_zoomed()
	var planet := screen.get_planet()
	var card := screen.get_card()
	var connector := screen.get_connector()
	for level_id in ["echo_base", "frozen_lake", "glacier_fortress"]:
		planet.reset_orientation()
		planet.controller.velocity = Vector2.ZERO
		if not screen.get_selected_mission().is_empty():
			screen._clear_mission_selection(true)
		_refresh_screen(screen)
		screen.select_mission(level_id)
		_refresh_screen(screen)
		check(connector._active, "%s: Linie aktiv" % level_id)
		var center := screen._planet_center_screen()
		var radius := screen._planet_screen_radius()
		check(radius > 100.0, "Planetenscheibe projiziert")
		var path := connector.build_path()
		check(path.size() > 10, "%s: Bogen mit Zwischenpunkten" % level_id)
		check(path[0].distance_to(screen.get_marker_screen_pos(level_id)) < 0.5, "%s: Start exakt am Marker" % level_id)
		var anchor := Vector2(card._home_position.x, card._home_position.y + GalaxySelection.CARD_ANCHOR_Y)
		check(path[path.size() - 1].distance_to(anchor) < 0.5, "%s: Ende am Kartenanker" % level_id)
		check(anchor.distance_to(connector._card_anchor) < 0.5)
		check(path[1].distance_to(center) > radius + GalaxyConnector.RAIL_PAD - 1.0, "%s: Schiene ausserhalb der Kugel" % level_id)
		var rail_min := 9999.0
		for i in range(2, path.size()):
			rail_min = minf(rail_min, path[i].distance_to(center))
		check(rail_min >= radius + GalaxyConnector.RAIL_PAD - 3.0, "%s: Pfad bleibt ausserhalb der Scheibe (%.1f)" % [level_id, rail_min])
		for i in range(1, path.size() - 1):
			for k in 7:
				var q := path[i].lerp(path[i + 1], float(k) / 6.0)
				check(q.distance_to(center) > radius - 0.5, "%s: Segment %d kreuzt die Kugel nicht" % [level_id, i])
		check(card._home_position.x > center.x + radius - 1.0, "Karte ueberdeckt die Planetenscheibe nicht")
		var prefix_half := connector.path_prefix(0.5)
		check(prefix_half.size() < path.size(), "Linie baut sich schrittweise auf")
		connector.set_reveal(1.0)
		check_eq(connector.path_prefix(1.0).size(), path.size())
		var mid := connector.point_along(0.4)
		check(mid.distance_to(center) > radius - 1.0, "Energieimpuls laeuft auf der Aussenschiene")


func test_mission_card_content_geometry_lock_and_completed_states() -> void:
	var screen := _open_zoomed()
	var card := screen.get_card()
	var ids := CampaignData.level_ids_for("hoth")
	var previews: Array = []
	var view := screen.get_root_control().size
	for i in ids.size():
		var id := ids[i]
		screen.select_mission(id)
		check(card.is_showing(), "%s Karte erscheint" % id)
		var details := card.get_details()
		var level := HothLevels.get_level(id)
		check_eq(card.get_displayed_level_id(), id)
		check_eq(str(details.get("name", "")), str(level.get("name", "")))
		check_eq(int(details.get("level_number", 0)), i + 1)
		check_eq(int(details.get("level_total", 0)), 6)
		check_eq(str(details.get("description", "")), str(level.get("description", "")))
		check_eq(str(details.get("difficulty", "")), str(level.get("difficulty", "")))
		check_eq(int(details.get("route_count", 0)), (level.get("route_order", []) as Array).size())
		check_eq(int(details.get("wave_count", 0)), (level.get("waves", []) as Array).size())
		check_eq(str(details.get("status", "")), "available" if i == 0 else "locked")
		check(_contains_text(card, str(level.get("name", "")).to_upper()), "%s Name auf Karte" % id)
		check(_contains_text(card, "MISSION %02d / 06" % (i + 1)), "%s Levelnummer" % id)
		check(_contains_text(card, str(level.get("difficulty", "")).to_upper()), "%s Schwierigkeit" % id)
		check(_contains_text(card, "VERFÜGBAR" if i == 0 else "GESPERRT"), "%s Status" % id)
		var preview := card.get_preview_texture()
		check_not_null(preview, "%s Vorschau" % id)
		check_eq(preview.resource_path, "res://assets/galaxy/previews/%s.png" % id, "%s nutzt das echte Levelbild" % id)
		check_eq(preview.get_width(), 640)
		check_eq(preview.get_height(), 360)
		previews.append(preview.get_image().get_data())
		if i == 0:
			check(not card.is_start_disabled(), "Level 1 startbar")
			check_eq(card.get_start_button().text, "MISSION STARTEN")
		else:
			check(card.is_start_disabled(), "%s gesperrt" % id)
			check(card.get_start_button().text.contains("GESPERRT"))
			check(str(details.get("record_text", "")).contains("Schließe zuerst"), "%s Freischalthinweis" % id)
		# Geometrie: Karte vollstaendig sichtbar, kein Ueberlauf, keine Ueberdeckung der Top-Bar.
		check(card.visible)
		# Heimatposition pruefen (waehrend der Einblendung ist die Karte kurz nach rechts versetzt).
		check(card._home_position.distance_to(screen._card_home_position()) < 0.5, "Karte sitzt an ihrer Heimatposition")
		var rect := Rect2(card._home_position, card.size)
		check(rect.position.x >= 0.0 and rect.position.y >= 0.0)
		check(rect.end.x <= view.x + 0.5, "Karte ragt nicht rechts heraus")
		check(rect.end.y <= view.y + 0.5, "Karte ragt nicht unten heraus")
		check(card.get_combined_minimum_size().y <= MissionDetailCard.CARD_SIZE.y + 1.0, "Karteninhalt passt ohne Ueberlauf (%s <= 632)" % str(card.get_combined_minimum_size()))
		check(card.size.y <= MissionDetailCard.CARD_SIZE.y + 1.0)
		check(not rect.intersects(screen.get_top_bar().get_global_rect()), "Karte ueberdeckt die Top-Bar nicht")
		check(_contains_text(card, "OPTIONAL"), "optionale Ziele auf der Karte")
	for a in previews.size():
		for b in range(a + 1, previews.size()):
			check(previews[a] != previews[b], "Vorschaubilder %d und %d sind verschieden" % [a, b])
	# Fortschritt: Level 1 abschliessen -> Karte zeigt Abschluss/Bestwertung, Start bleibt moeglich.
	_game._progress.complete("hoth", "echo_base", {"best_wave": 10, "lives_left": 14, "medals": 4, "rating": "A", "rating_score": 480, "objectives": {"base_defender": true}})
	screen.refresh_progress()
	screen.select_mission("echo_base")
	_refresh_screen(screen)
	var done := card.get_details()
	check_eq(str(done.get("status", "")), "completed")
	var record := str(done.get("record_text", ""))
	check(record.contains("A") and record.contains("4 Medaillen") and record.contains("1 Ziel"))
	check(not card.is_start_disabled(), "abgeschlossene Mission bleibt spielbar")
	check(_contains_text(card, "ABGESCHLOSSEN"))
	check(card.get_preview_texture().resource_path.ends_with("echo_base.png"))


# --- Platzhalter, Wechsel, Start, Lebenszyklus --------------------------------

func test_placeholder_planets_zoom_rotate_and_return_to_hoth() -> void:
	var screen := _open_overview()
	check_eq(screen.get_planet_entry("unknown_02") != null, true)
	screen.select_planet("unknown_02")
	check_eq(screen.get_state_name(), "SWITCHING", "Wechsel in der Systemansicht animiert")
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "OVERVIEW")
	check_eq(screen.get_active_planet_id(), "unknown_02")
	check_eq(screen.get_selected_planet(), "")
	check(screen.get_overview_panel().visible)
	check(_contains_text(screen.get_overview_panel(), "PLATZHALTER"))
	check(_contains_text(screen.get_overview_panel(), "UNBEKANNTES SYSTEM 02"))
	var actions := screen.get_overview_panel().find_children("*", "Button", true, false)
	check_eq(actions.size(), 1)
	(actions[0] as Button).pressed.emit()
	check_eq(screen.get_state_name(), "ZOOMING")
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "ZOOMED")
	check_eq(screen.get_selected_planet(), "unknown_02")
	var p02 := screen.get_planet_by_id("unknown_02")
	check(p02.position.distance_to(PlanetCarousel.ZOOM_ACTIVE_POS) < 0.01)
	check_almost_eq(p02.scale.x, float(GalaxyPlanetData.planet_profile("unknown_02").get("zoom_scale", 1.28)), 0.01, "Platzhalter wird vergroessert")
	check(screen.get_placeholder_panel().visible, "Statusanzeige PLANET NOCH NICHT VERFÜGBAR")
	check(not screen.get_zoom_panel().visible)
	check(not screen.get_card().is_showing())
	check_eq(screen.get_visible_marker_ids().size(), 0, "keine Missionsmarker auf Platzhaltern")
	check(_contains_text(screen.get_placeholder_panel(), "PLANET NOCH NICHT VERFÜGBAR"))
	check(_contains_text(screen.get_placeholder_panel(), "noch nicht vollständig kartiert"))
	check(not _contains_text(screen.get_placeholder_panel(), "MISSION STARTEN"), "kein Startbutton auf Platzhaltern")
	check(screen.get_card().get_start_button().disabled)
	check(not screen.get_card().visible)
	check_almost_eq(screen.get_hoth_planet()._marker_reveal, 0.0, 0.001, "Hoth-Marker bleiben ausgeblendet")
	# Platzhalter laesst sich drehen und zoomen, ohne Mittelpunkt zu verlieren.
	p02.set_idle_rotation(false)
	var center := screen._planet_center_screen()
	screen.pointer_down(center)
	screen.pointer_move(center + Vector2(80.0, 20.0))
	check(screen._drag_active)
	check(p02.yaw() > 0.3, "Platzhalter folgt der Maus")
	screen.pointer_up(center + Vector2(80.0, 20.0))
	p02.controller.velocity = Vector2.ZERO
	screen._on_wheel(-1)
	screen._update_zoom_display(1.0)
	check(p02.scale.x > float(GalaxyPlanetData.planet_profile("unknown_02").get("zoom_scale", 1.28)) + 0.03, "Platzhalter zoomt")
	check(p02.position.distance_to(PlanetCarousel.ZOOM_ACTIVE_POS) < 0.01)
	check(center.distance_to(screen._planet_center_screen()) < 1.5)
	# Direkter Wechsel in der Fokusansicht zu Planet 03.
	screen.select_planet("unknown_03")
	check_eq(screen.get_state_name(), "SWITCHING")
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "ZOOMED")
	check_eq(screen.get_active_planet_id(), "unknown_03")
	check(screen.get_placeholder_panel().visible)
	check(_contains_text(screen.get_placeholder_panel(), "UNBEKANNTES SYSTEM 03"))
	check(_contains_text(screen.get_placeholder_panel(), "PLANET NOCH NICHT VERFÜGBAR"))
	check_eq(screen.get_visible_marker_ids().size(), 0)
	var p03 := screen.get_planet_by_id("unknown_03")
	check(not p03.position.is_equal_approx(Vector3.ZERO))
	check(p03.position.distance_to(PlanetCarousel.ZOOM_ACTIVE_POS) < 0.01)
	# Rueckwechsel zu Hoth jederzeit: Marker und Freischaltungen intakt.
	_game._progress.complete("hoth", "echo_base", {"best_wave": 10, "lives_left": 12, "medals": 3, "rating": "B", "rating_score": 380})
	screen.refresh_progress()
	screen.select_planet("hoth")
	check_eq(screen.get_state_name(), "SWITCHING")
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "ZOOMED")
	check_eq(screen.get_active_planet_id(), "hoth")
	check_eq(screen.get_selected_planet(), "hoth")
	check_eq(screen.get_visible_marker_ids().size(), 6, "alle sechs Hoth-Marker wieder sichtbar")
	check_eq(str(screen.get_marker_meta("echo_base").get("status", "")), "completed", "Freischaltung erhalten")
	check_eq(str(screen.get_marker_meta("whiteout_canyon").get("status", "")), "available")
	check_eq(str(screen.get_marker_meta("frozen_lake").get("status", "")), "locked")
	check_almost_eq(screen.get_hoth_planet()._marker_reveal, 1.0, 0.001)
	check(screen.get_hoth_planet().position.distance_to(PlanetCarousel.ZOOM_ACTIVE_POS) < 0.01)


func test_planet_switch_overview_zoom_and_ui_navigation() -> void:
	var screen := _open_overview()
	var seen: Array = []
	screen.planet_selected.connect(func(pid: String) -> void: seen.append(pid))
	var hoth := screen.get_planet_by_id("hoth")
	var p02 := screen.get_planet_by_id("unknown_02")
	var p03 := screen.get_planet_by_id("unknown_03")
	# Weiter-Knopf in der Systemuebersicht: Hoth -> 02, Flanken korrekt.
	screen.get_next_button().pressed.emit()
	check_eq(screen.get_state_name(), "SWITCHING")
	check_eq(screen.get_active_planet_id(), "unknown_02")
	check_eq(screen.get_selected_planet(), "")
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "OVERVIEW")
	check(hoth.position.x < -1.0 and p03.position.x > 1.0, "Nach Wechsel liegt Hoth links, 03 rechts")
	check(_contains_text(screen.get_overview_panel(), "UNBEKANNTES SYSTEM 02"))
	# Zurueck-Knopf in der Systemuebersicht.
	screen.get_prev_button().pressed.emit()
	screen.complete_transition_now()
	check_eq(screen.get_active_planet_id(), "hoth")
	# Mausrad in der Systemuebersicht wechselt den Planeten statt zu zoomen.
	screen._on_wheel(1)
	check_eq(screen.get_state_name(), "SWITCHING")
	check_eq(screen.get_active_planet_id(), "unknown_02")
	screen.complete_transition_now()
	check_eq(screen.get_zoom_target(), 1.0, "kein Zoom in der Systemansicht")
	# Tastatur 1 waehlt Hoth, Enter/Fokus oeffnet nicht automatisch: Aktion -> Zoom.
	screen._unhandled_input(_key(KEY_1))
	screen.complete_transition_now()
	check_eq(screen.get_active_planet_id(), "hoth")
	screen._on_overview_action_pressed()
	check_eq(screen.get_state_name(), "ZOOMING")
	check_eq(screen.get_selected_planet(), "hoth")
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "ZOOMED")
	check_eq(screen.get_visible_marker_ids().size(), 6)
	# Pfeiltaste rechts in der Fokusansicht wechselt direkt mit Animation.
	screen._unhandled_input(_key(KEY_RIGHT))
	check_eq(screen.get_state_name(), "SWITCHING")
	check_eq(screen.get_selected_planet(), "unknown_02", "Fokusansicht bleibt beim Wechsel erhalten")
	check(screen.get_hoth_planet()._marker_reveal <= 0.001, "Hoth-Marker verschwinden beim Wechsel")
	check(not screen.get_card().is_showing())
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "ZOOMED")
	check_eq(screen.get_active_planet_id(), "unknown_02")
	check(screen.get_placeholder_panel().visible)
	check(hoth.position.x < -1.0 and p03.position.x > 1.0, "Flanken in Fokusansicht getrennt")
	# Zurueck-Eintrag im Planetenwaehler wechselt zu Hoth.
	screen.get_planet_entry("hoth").pressed.emit()
	check_eq(screen.get_state_name(), "SWITCHING")
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "ZOOMED")
	check_eq(screen.get_active_planet_id(), "hoth")
	check_eq(screen.get_visible_marker_ids().size(), 6)
	# Esc in der Fokusansicht fuehrt in die Systemuebersicht zurueck.
	screen._unhandled_input(_key(KEY_ESCAPE))
	check_eq(screen.get_state_name(), "RETURNING")
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "OVERVIEW")
	check(screen.get_overview_panel().visible)
	check(not screen.get_zoom_panel().visible)
	check(hoth.position.distance_to(PlanetCarousel.OVERVIEW_ACTIVE_POS) < 0.01, "Hoth wieder im Zentrum der Uebersicht")
	check_eq(seen, ["unknown_02", "hoth", "unknown_02", "hoth", "hoth", "unknown_02", "hoth"])


func test_activation_sequence_deactivation_and_panels() -> void:
	check(not _screen().is_open())
	_game.main_menu.get_button("start").pressed.emit()
	var screen := _screen()
	check_eq(screen.get_state_name(), "ACTIVATING")
	var projector := screen.get_projector()
	check_almost_eq(projector.activation, 0.0, 0.001, "Projektor startet dunkel")
	check_almost_eq(projector.beam_visual_energy(), 0.0, 0.001)
	check_almost_eq(screen.get_carousel()._global_reveal, 0.0, 0.001, "Planeten noch nicht aufgebaut")
	check_eq(screen.get_visible_marker_ids().size(), 0)
	check(screen.get_overview_panel().visible)
	check_almost_eq(screen.get_overview_panel().modulate.a, 0.0, 0.01)
	projector.set_activation(0.12)
	check(projector.led_activation_state(0) > 0.0 and projector.led_activation_state(1) < 0.001, "Status-LEDs zuenden nacheinander")
	projector.set_activation(1.0)
	check_almost_eq(projector.beam_visual_energy(), 1.0, 0.001)
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "OVERVIEW")
	check(screen.get_carousel()._global_reveal >= 0.999)
	check_almost_eq(screen.get_overview_panel().modulate.a, 1.0, 0.01)
	check_almost_eq(screen.get_top_bar().modulate.a, 1.0, 0.01)
	check_almost_eq(screen.get_planet_selector().modulate.a, 1.0, 0.01)
	check(not screen.get_zoom_panel().visible and not screen.get_placeholder_panel().visible)
	check(screen.get_planet_by_id("hoth").scale.x > 0.85, "Hoth nach Aktivierung aufgebaut")
	check_eq(screen.get_visible_marker_ids().size(), 0, "Systemansicht zeigt noch keine Missionspunkte")
	var backs := [0]
	screen.back_pressed.connect(func() -> void: backs[0] += 1)
	screen.get_back_button().pressed.emit()
	check_eq(screen.get_state_name(), "DEACTIVATING")
	screen.complete_transition_now()
	check_eq(backs[0], 1, "Zurueck meldet sich genau einmal")
	check(not screen.is_open())
	check(_game.main_menu.is_open() and _game.is_in_menu())
	check_eq(screen.get_viewport_node().render_target_update_mode, SubViewport.UPDATE_DISABLED)


func test_mission_start_guard_single_start_and_campaign_return() -> void:
	var screen := _open_zoomed()
	var started: Array = []
	var mapped: Array = []
	screen.mission_started.connect(func(pid: String, lid: String) -> void: started.append("%s/%s" % [pid, lid]))
	screen.map_selected.connect(func(pid: String, lid: String) -> void: mapped.append("%s/%s" % [pid, lid]))
	var card := screen.get_card()
	# Ohne gewaehlte Mission abgewiesen.
	screen._on_card_start_requested("hoth", "echo_base")
	check_eq(started.size(), 0)
	# Gesperrte Mission: Button deaktiviert, Handler weist ab.
	screen.select_mission("glacier_fortress")
	check(card.is_start_disabled())
	screen._on_card_start_requested("hoth", "glacier_fortress")
	check_eq(started.size(), 0, "gesperrte Mission startet nicht")
	check_eq(screen.get_state_name(), "ZOOMED")
	check(not card._busy)
	screen._on_card_start_requested("tatooine", "glacier_fortress")
	screen._on_card_start_requested("hoth", "unbekannt")
	check_eq(started.size(), 0)
	# Freie Mission mit losgeloestem Game: Doppelstart verhindern, abort_start erholt sich.
	screen.mission_started.disconnect(_game._on_campaign_mission_started)
	screen.select_mission("echo_base")
	check(not card.is_start_disabled())
	card.get_start_button().pressed.emit()
	check_eq(started, ["hoth/echo_base"], "genau ein Start-Signal")
	check_eq(mapped, ["hoth/echo_base"], "Kompatibilitaetssignal einmalig parallel")
	check_eq(screen.get_state_name(), "STARTING")
	card.get_start_button().pressed.emit()
	screen._on_card_start_requested("hoth", "echo_base")
	check_eq(started.size(), 1, "kein doppelter Start im STARTING-Zustand")
	check(_game.is_in_menu() and not _game.is_playing())
	screen.abort_start()
	check_eq(screen.get_state_name(), "ZOOMED")
	check(not card._busy and not card.is_start_disabled())
	screen.mission_started.connect(_game._on_campaign_mission_started)
	# Jetzt normal starten: Game uebernimmt und laedt Level 1.
	card.get_start_button().pressed.emit()
	check(_game.is_playing(), "Mission startet die Schlacht")
	check_eq(_game.get_current_level_id(), "echo_base")
	check_eq(_game._faction_id, "hoth_arctic")
	check(not screen.is_open())
	card.get_start_button().pressed.emit()
	check_eq(started.size(), 2, "nach dem Start kein weiteres Signal")
	# Nach der Partie zurueck zur Planetenauswahl (End-Overlay-Knopf).
	_game._finish_battle(false)
	check(_game.hud.is_end_overlay_visible())
	var campaign_button := _game.hud.get_end_campaign_button()
	check_not_null(campaign_button)
	campaign_button.pressed.emit()
	check(_game.is_in_menu() and not _game.is_playing())
	check(screen.is_open(), "Rueckkehr zur holografischen Auswahl")
	check_eq(screen.get_state_name(), "ACTIVATING")
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "OVERVIEW")
	check(screen.get_overview_panel().visible)
	check_eq(screen.get_selected_mission(), "")


func test_lifecycle_cleanup_reopen_and_reduce_motion() -> void:
	check(not _screen().is_open())
	var screen := _screen()
	var viewport := screen.get_viewport_node()
	check_eq(viewport.render_target_update_mode, SubViewport.UPDATE_DISABLED, "geschlossene Auswahl rendert nicht")
	check(not screen.is_processing(), "geschlossene Auswahl verarbeitet nicht")
	check(not screen.get_planet().is_processing())
	check(not screen.get_projector().is_processing())
	# Oeffnen, zoomen, drehen, Mission waehlen, dann hart schliessen.
	screen.open()
	check(screen.is_open() and screen.get_state_name() == "ACTIVATING")
	screen.complete_transition_now()
	check(screen.get_overview_panel().visible)
	screen._on_overview_action_pressed()
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "ZOOMED")
	check_eq(viewport.render_target_update_mode, SubViewport.UPDATE_ALWAYS)
	check(screen.is_processing() and screen.get_planet().is_processing() and screen.get_projector().is_processing() and screen.get_connector().is_processing())
	check_eq(screen.get_planet().process_priority, -10, "Planet rotiert vor der Markerauswertung")
	check_eq(screen.get_projector().process_priority, -5)
	screen.select_mission("echo_base")
	check(screen.get_card().is_showing())
	screen.close_instant()
	check_eq(screen.get_state_name(), "CLOSED")
	check(not screen.is_open())
	check_eq(viewport.render_target_update_mode, SubViewport.UPDATE_DISABLED)
	check(not screen.is_processing())
	check(not screen.get_planet().is_processing())
	check(not screen.get_projector().is_processing())
	check(not screen.get_connector().is_processing())
	check(not screen.get_card().is_showing())
	check(not screen.get_card().visible)
	check(not screen.get_backside_notice().visible)
	# Erneut oeffnen: vollstaendig zurueckgesetzter Zustand.
	screen.open()
	check_eq(screen.get_state_name(), "ACTIVATING")
	check_eq(screen.get_selected_mission(), "")
	check_eq(screen.get_active_planet_id(), "hoth")
	check_eq(screen.get_zoom_target(), 1.0)
	check_eq(screen.get_marker_screen_pos("echo_base"), Vector2(-9999, -9999))
	check_almost_eq(screen.get_planet().yaw(), 0.0, 0.0001)
	check(not screen.get_connector()._active)
	check_eq(viewport.render_target_update_mode, SubViewport.UPDATE_ALWAYS)
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "OVERVIEW")
	# Reduzierte Bewegung: kuerzere Uebergaenge, keine Traegheit, kein Idle-Spin.
	screen.set_reduce_motion(true)
	check(screen._reduce_motion and screen.get_projector().reduce_motion)
	check(not screen.get_planet()._idle_spin, "kein Idle-Spin bei reduzierter Bewegung")
	screen._on_overview_action_pressed()
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "ZOOMED")
	var planet := screen.get_planet()
	check(not planet._idle_spin)
	var center := _free_point_near_center(screen)
	var yaw := planet.yaw()
	screen.pointer_down(center)
	screen.pointer_move(center + Vector2(30.0, 0.0))
	check(planet.yaw() > yaw, "Drehen bleibt moeglich")
	screen.pointer_up(center + Vector2(30.0, 0.0))
	check_eq(planet.controller.velocity, Vector2.ZERO, "keine Traegheit bei reduzierter Bewegung")
	screen.set_reduce_motion(false)
	check(not screen._reduce_motion and not screen.get_projector().reduce_motion)
	screen._unhandled_input(_key(KEY_ESCAPE))
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "OVERVIEW")
	check(planet._idle_spin, "Idle-Rotation in der Systemansicht wieder aktiv")


func test_scene_structure_meshes_markers_and_projector() -> void:
	var screen := _open_zoomed()
	var planet := screen.get_planet()
	var projector := screen.get_projector()
	var viewport := screen.get_viewport_node()
	check_eq(viewport.size, Vector2i(1920, 1080), "3D-Viewport rendert in 1920x1080")
	check(viewport.transparent_bg and viewport.own_world_3d)
	check(viewport.msaa_3d == Viewport.MSAA_4X)
	check_eq(screen.get_camera().fov, 42.0)
	# Oberflaeche: 5120 flache Dreiecke, Facettenfarben, Relief, keine Spalten an gemeinsamen Kanten.
	var surface := planet.get_node("Orientation/Surface") as MeshInstance3D
	check_not_null(surface)
	var mesh := surface.mesh as ArrayMesh
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	check_eq(verts.size(), 5120 * 3, "Hoth hat 5120 Dreiecke")
	check_eq(normals.size(), verts.size())
	check_eq(colors.size(), verts.size())
	var unique_colors := {}
	var min_r := 99.0
	var max_r := 0.0
	var welded := {}
	var seam_errors := 0
	var shared := 0
	for i in range(0, verts.size(), 3):
		check(normals[i].is_equal_approx(normals[i + 1]) and normals[i].is_equal_approx(normals[i + 2]), "flache Facettennormalen")
		unique_colors[colors[i].to_rgba32()] = true
		for k in 3:
			var v := verts[i + k]
			var r := v.length()
			min_r = minf(min_r, r)
			max_r = maxf(max_r, r)
			var d := v / r
			var key := Vector3i(roundi(d.x * 2000.0), roundi(d.y * 2000.0), roundi(d.z * 2000.0))
			if welded.has(key):
				shared += 1
				if absf(float(welded[key]) - r) > 0.0006:
					seam_errors += 1
			else:
				welded[key] = r
	check(unique_colors.size() >= 60, "Schnee/Eis/Fels-Facetten unterschieden (%d Farben)" % unique_colors.size())
	check(min_r < 0.975 and max_r > 1.025, "radiales Relief erkennbar (%.3f..%.3f)" % [min_r, max_r])
	check(min_r > 0.94 and max_r < 1.06, "keine unerwuenschte Verzerrung")
	check(shared > 1000, "Dreiecke teilen Eckpunkte")
	check_eq(seam_errors, 0, "keine Spalten zwischen benachbarten Dreiecken")
	# Holografische Schalen: Raster deaktiviert, Wolken und Atmosphaere aktiv.
	var grid := planet.get_node("Orientation/HoloGrid") as MeshInstance3D
	check_not_null(grid)
	check(grid.material_override is ShaderMaterial)
	check(not grid.visible, "flaechendeckendes Holo-Raster ausgeblendet")
	for shell_name in ["Clouds", "Atmosphere"]:
		var shell := planet.get_node_or_null("Orientation/%s" % shell_name) as MeshInstance3D
		check_not_null(shell, "%s vorhanden" % shell_name)
		check(shell.visible and shell.material_override is ShaderMaterial)
	check_not_null(planet.get_node_or_null("OrbitRings/OrbitRingA"))
	check_not_null(planet.get_node_or_null("OrbitRings/OrbitRingB"))
	check_not_null(planet.get_node_or_null("OrbitRings/ActivateRing"))
	# Marker exakt radial auf der Oberflaeche, mit eigenen Bausteinen.
	check_eq(planet.marker_order.size(), 6)
	for i in planet.marker_order.size():
		var id: String = planet.marker_order[i]
		var marker: MissionMarker = planet.get_marker(id)
		check_not_null(marker, "%s Marker existiert" % id)
		var dir_local := marker.position.normalized()
		check(marker.planet_id == "hoth" and marker.level_id == id)
		check_almost_eq(marker.position.length(), planet.surface_radius_for_dir(dir_local) + 0.005, 0.002, "%s sitzt auf der Kugel" % id)
		var outward := (marker.global_position - planet.global_position).normalized()
		check_almost_eq(marker.global_transform.basis.y.normalized().dot(outward), 1.0, 0.001, "%s zeigt radial nach aussen" % id)
		check_eq(marker.status, "available" if i == 0 else "locked")
		for part in ["BasePlate", "Core", "Halo", "Tick", "Stem", "Pulse", "LightColumn"]:
			check_not_null(marker.get_node_or_null(part), "%s: Baustein %s" % [id, part])
		check_almost_eq(planet.marker_reveal_for(i), 1.0, 0.01, "%s eingeblendet" % id)
	# Nebenplaneten besitzen keine Marker.
	for pid in ["unknown_02", "unknown_03"]:
		var p := screen.get_planet_by_id(pid)
		check_not_null(p)
		check_eq(p.marker_order.size(), 0, "%s ohne Missionspunkte" % pid)
		check_not_null(p.get_node_or_null("Orientation/Surface"))
		check_not_null(p.get_node_or_null("Orientation/Atmosphere"))
		check(not p.get_node("Orientation/HoloGrid").visible)
	# Projektor: neue Bausteine, Kern, Strahl, Partikel, Licht.
	for node_name in ["OuterDais", "DaisTrim", "BaseRing", "StepPlate", "InnerDeck", "EmitterWell", "CoreChamber", "CoreLens",
			"EnergyRing0", "EnergyRing1", "EnergyRing2", "EnergyRing3", "LensArray", "RadialChannels", "ContactPads", "DeckStuds", "RimTicks",
			"GantryRing0", "GantryRing1", "GantryRing2", "GantryRing3",
			"ProjectionBeam", "ProjectionCore", "ProjectionHalo", "EnergyMotes", "CoreLight"]:
		check_not_null(projector.get_node_or_null(node_name), "Projektor-Baustein %s" % node_name)
	check_eq(projector.find_children("StatusLED*", "MeshInstance3D", false, false).size(), HologramProjector.LED_COUNT)
	check_eq(projector.find_children("Pod*", "MeshInstance3D", false, false).size(), 4)
	check_eq(projector.find_children("EmitterPylon*", "MeshInstance3D", false, false).size(), 6)
	check(projector.get_node("CoreLight") is OmniLight3D)
	check(projector.get_node("CoreLight").light_energy > 0.2, "Energiekammer leuchtet")
	# Strahl endet am unteren Planetenrand (nicht auf der Vorderseite).
	var expected_span := clampf((planet.global_position.y - planet.scale.x * 0.96) - (projector.global_position.y + 0.22), 0.5, 4.9)
	check_almost_eq(projector.beam_span, expected_span, 0.02, "Strahl reicht bis zum unteren Planetenrand")
	var beam := projector.get_node("ProjectionBeam") as MeshInstance3D
	check(beam.visible)
	check(projector.beam_visual_energy() > 0.5)
	check_almost_eq(screen._cam_blend, 1.0, 0.001)
	check(screen.get_camera().global_position.distance_to(GalaxySelection.CAM_ZOOM_POS) < 0.01)
	check_almost_eq(screen.get_camera().fov, 42.0, 0.001)
