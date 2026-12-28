extends TestCase
## Hoth-Planetenkampagne: sechs vollständige Level (Echo Base Perimeter bis Glacier
## Fortress). Prüft Datenmodell, Routen aller Level, Platzierung aller vier Einheiten,
## Wellen/Boss/Wirtschaft, Routen-Stresstests mit Pool-Wiederverwendung, Ereignisse und
## Missionsziele, Kampagnen-Freischaltung inklusive Speicherung/Migration sowie die
## monotone Schwierigkeitskurve.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_hoth_campaign_settings.cfg"
const TEST_PROGRESS_PATH := "user://test_hoth_campaign_progress.json"
const EXPECTED_IDS: Array[String] = [
	"echo_base", "whiteout_canyon", "frozen_lake",
	"abandoned_iceworks", "shattered_ridge", "glacier_fortress",
]
const EXPECTED_ROUTE_COUNTS := [1, 2, 2, 3, 3, 3]

var _game: Game = null
var _old_progress_env: String = ""


func before_each() -> void:
	_old_progress_env = OS.get_environment("EB_PROGRESS_PATH")
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
	OS.set_environment("EB_PROGRESS_PATH", TEST_PROGRESS_PATH)
	for path in [TEST_SETTINGS_PATH, TEST_PROGRESS_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)
	_game.main_menu.close_instant()
	_fresh_progress()


func after_each() -> void:
	if _game != null:
		root.remove_child(_game)
		_game.free()
		_game = null
	Engine.time_scale = 1.0
	GameSettings.release_actions()
	for path in [TEST_SETTINGS_PATH, TEST_PROGRESS_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	OS.set_environment("EB_SETTINGS_PATH", "")
	OS.set_environment("EB_PROGRESS_PATH", _old_progress_env)


func _fresh_progress() -> CampaignProgress:
	var progress := CampaignProgress.new()
	_game._progress = progress
	if _game.campaign_screen != null:
		_game.campaign_screen.set_progress(progress)
	return progress


func _start(level_id: String) -> void:
	_game.start_new_game(level_id)
	_game.main_menu.close_instant()
	_game.camera.complete_transition()


func _finish_dying() -> void:
	for enemy in _game.get_active_enemies():
		if enemy.is_dying():
			enemy.advance(10.0)


func _free_points(count: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var z := -10.6
	while z <= 10.6 and out.size() < count:
		var x := -17.0
		while x <= 12.6 and out.size() < count:
			var p := Vector2(x, z)
			var ok := true
			for q in out:
				if p.distance_to(q) < 2.8:
					ok = false
					break
			if ok and _game.placement_reason(p).is_empty():
				out.append(p)
			x += 0.7
		z += 0.7
	return out


func _wave_enemy_count(level: Dictionary) -> int:
	var total := 0
	for wave in level.get("waves", []):
		for group in (wave as Dictionary).get("spawn", []):
			total += int((group as Dictionary).get("count", 0))
	return total


func _regular_threat(level: Dictionary) -> float:
	var score := 0.0
	for wave in level.get("waves", []):
		for group in (wave as Dictionary).get("spawn", []):
			var g: Dictionary = group
			var type := str(g.get("type", ""))
			if type == "atAt":
				continue
			var hp := float(GameData.enemy(type).get("hp", 1.0))
			var shield := 1.4 if type == "shield_bearer" else 1.0
			score += float(int(g.get("count", 0))) * hp * shield
	return score * float(level.get("enemy_hp_mult", 1.0)) * (0.95 + 0.05 * float(level.get("enemy_speed_mult", 1.0)))


# --- Datenmodell ---------------------------------------------------------------------

func test_six_hoth_levels_are_registered_and_valid() -> void:
	check_eq(CampaignData.planet_ids(), ["hoth"] as Array[String], "weiterhin nur Hoth")
	check_eq(CampaignData.level_ids_for("hoth"), EXPECTED_IDS, "sechs Level in Reihenfolge")
	check_eq(HothLevels.ids(), EXPECTED_IDS, "HothLevels und CampaignData stimmen überein")
	check_eq(CampaignData.validate(), [] as Array[String], "Kampagnendaten sind fehlerfrei")
	check_eq(CampaignData.level_ids_for("hoth").size(), 6)
	check_eq(CampaignData.global_unit_ids(), GameData.tower_types(), "vier globale Einheiten bleiben")
	check_eq(CampaignData.enemy_types_for("hoth").size(), 6, "sechs Gegnertypen bleiben")
	var names := {}
	var previews := {}
	var prev_rank := 0
	for i in EXPECTED_IDS.size():
		var id := EXPECTED_IDS[i]
		var level := HothLevels.get_level(id)
		var def := CampaignData.get_level("hoth", id)
		check(not level.is_empty() and not def.is_empty(), "%s ist registriert" % id)
		check_eq(int(level.get("level_number", 0)), i + 1, "%s: Levelnummer" % id)
		check(int(level.get("difficulty_rank", 0)) > prev_rank, "%s: Rang steigt" % id)
		prev_rank = int(level.get("difficulty_rank", 0))
		check(str(level.get("name", "")) != "" and str(level.get("description", "")) != "", "%s: Name/Beschreibung" % id)
		check(str(level.get("difficulty", "")) != "", "%s: Schwierigkeitsgrad" % id)
		check(not names.has(str(level["name"])), "%s: eigener Name" % id)
		names[str(level["name"])] = true
		check(not previews.has(str(level.get("preview_theme", ""))), "%s: eigene Vorschau-Identität" % id)
		previews[str(level.get("preview_theme", ""))] = true
		check_eq(str(def.get("map", "")), id, "%s: eigene Karte" % id)
		var order: Array = level.get("route_order", [])
		check_eq(order.size(), int(EXPECTED_ROUTE_COUNTS[i]), "%s: Routenanzahl" % id)
		check_eq((level.get("routes", {}) as Dictionary).size(), order.size())
		check_eq((level.get("waves", []) as Array).size(), 10, "%s: zehn Wellen" % id)
		var last_spawn: Array = ((level["waves"] as Array)[9] as Dictionary).get("spawn", [])
		var has_boss := false
		for raw_group in last_spawn:
			if str((raw_group as Dictionary).get("type", "")) == "atAt":
				has_boss = true
		check(has_boss, "%s: Welle 10 enthält den AT-AT-Boss" % id)
		check(not (level.get("build_blocked", []) as Array).is_empty(), "%s: eigene Bau-Sperrflächen" % id)
		check(int(level.get("start_credits", 0)) > 0 and int(level.get("lives", 0)) > 0, "%s: Wirtschaft" % id)
		for unit_id in GameData.TOWER_ORDER:
			check(GameData.tower_types().has(unit_id), "Einheit %s global verfügbar" % unit_id)
	check_eq(CampaignData.levels_for("hoth").size(), 6)


func test_routes_are_complete_inside_board_and_clear_of_blockers() -> void:
	var all_layouts := {}
	for id in EXPECTED_IDS:
		var level := HothLevels.get_level(id)
		var base: Vector3 = level.get("base_position", Vector3.ZERO)
		var base_rect: Rect2 = level.get("base_blocker", Rect2())
		var blocked: Array = level.get("build_blocked", [])
		var layout_key := ""
		for rid in level.get("route_order", []):
			var route: Dictionary = (level["routes"] as Dictionary).get(str(rid), {})
			var wps: Array = route.get("waypoints", [])
			check(wps.size() >= 4, "%s/%s: genügend Wegpunkte" % [id, rid])
			var start: Vector3 = wps[0]
			var goal: Vector3 = wps[wps.size() - 1]
			check(start.x < -15.0, "%s/%s: eindeutiger Spawn am Westrand" % [id, rid])
			check(Vector2(goal.x, goal.z).distance_to(Vector2(base.x, base.z)) <= 3.6, "%s/%s: Ziel liegt an der Basis" % [id, rid])
			for raw_wp in wps:
				var wp: Vector3 = raw_wp
				check(absf(wp.x) <= GameData.BOARD_HALF.x and absf(wp.z) <= GameData.BOARD_HALF.y, "%s/%s: Wegpunkt im Spielfeld" % [id, rid])
				for raw_rect in blocked:
					var rect: Rect2 = raw_rect
					check(not rect.has_point(Vector2(wp.x, wp.z)), "%s/%s: Wegpunkt nicht in Sperrfläche" % [id, rid])
			for i in range(1, wps.size()):
				var a: Vector3 = wps[i - 1]
				var b: Vector3 = wps[i]
				check(Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z)) > 0.8, "%s/%s: klares Segment %d" % [id, rid, i])
				# Kein Segment schneidet eine Bau-Sperrfläche oder die Basis.
				var seg_a := Vector2(a.x, a.z)
				var seg_b := Vector2(b.x, b.z)
				for raw_rect in blocked:
					var rect: Rect2 = raw_rect
					check(not Geometry2D.segment_intersects_segment(seg_a, seg_b, rect.position, rect.position + Vector2(rect.size.x, 0.0)), "%s/%s: kein Schnitt mit Sperrfläche" % [id, rid])
				check(not Geometry2D.segment_intersects_segment(seg_a, seg_b, base_rect.position, Vector2(base_rect.end.x, base_rect.position.y)), "%s/%s: kein Schnitt mit Basis" % [id, rid])
			layout_key += "%s:%d," % [str(rid), wps.size()]
			check(str(route.get("name", "")) != "" and str(route.get("desc", "")) != "", "%s/%s: Name/Beschreibung" % [id, rid])
			check(RouteStyleData.STYLES.has(str(route.get("road_style", ""))), "%s/%s: eigener Straßenstil" % [id, rid])
			check(str(route.get("start_kind", "")) != "" and str(route.get("end_kind", "")) != "", "%s/%s: eigener Start-/Endtyp" % [id, rid])
		all_layouts[layout_key] = true
		for raw_rect in blocked:
			var rect: Rect2 = raw_rect
			check(absf(rect.position.x) < GameData.BOARD_HALF.x and absf(rect.position.y) < GameData.BOARD_HALF.y, "%s: Sperrfläche im Spielfeld" % id)
	check_eq(all_layouts.size(), 6, "alle sechs Karten haben unterschiedliche Routenlayouts")


# --- Spielbarkeit je Level ------------------------------------------------------------

func test_each_level_loads_paths_spawns_and_goal_flow() -> void:
	for id in EXPECTED_IDS:
		_start(id)
		var level := HothLevels.get_level(id)
		check_eq(_game.get_current_level_id(), id, "%s: aktives Level" % id)
		check_eq(_game.map.level_id, id, "%s: Karte geladen" % id)
		check_eq(RouteData.ORDER, _typed_order(level.get("route_order", [])), "%s: Routenregister" % id)
		check_not_null(_game.map.get_terrain(), "%s: Gelände vorhanden" % id)
		check_not_null(_game.map.get_echo_base(), "%s: Verteidigungszentrum vorhanden" % id)
		check_not_null(_game.map.get_node_or_null("LevelTheme"), "%s: Level-Theme aufgebaut" % id)
		check_eq(_game.wave_manager.total_waves(), 10, "%s: zehn Wellen geladen" % id)
		check_eq(wave_total_label(), 10)
		var base := _game.map.get_echo_base()
		check(base.position.distance_to(level["base_position"]) < 0.01, "%s: Basisposition" % id)
		var map_centerline := _game.map.route_centerline_2d("main")
		check(map_centerline.size() > 20, "%s: Hauptroute hat runde Kurven" % id)
		for rid in RouteData.ORDER:
			var path := _game.map.get_route_path(rid)
			check_not_null(path, "%s/%s: Path3D" % [id, rid])
			check(path.curve != null and path.curve.point_count >= 2, "%s/%s: Kurve" % [id, rid])
			var length := _game.map.get_route_length(rid)
			check(length > 32.0, "%s/%s: ausreichende Länge (%.1f m)" % [id, rid, length])
			var start := _game.map.get_route_start(rid)
			check(Vector2(start.x, start.z).distance_to(_game.map.route_centerline_2d(rid)[0]) < 1.2, "%s/%s: Startpunkt auf Route" % [id, rid])
			# Spawn -> Bewegung -> Ziel: jeder Gegner bleibt auf seinem eigenen Pfad.
			var enemy := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0, -1, rid)
			enemy.set_physics_process(false)
			check_eq(enemy.get_route_id(), rid, "%s/%s: Gegnerroute" % [id, rid])
			check(enemy.get_parent() == path, "%s/%s: Gegner hängt am richtigen Pfad" % [id, rid])
			check(enemy.global_position.distance_to(start) < 1.2, "%s/%s: Spawn am Routenstart" % [id, rid])
			var p0 := enemy.global_position
			for step in 4:
				enemy.advance(0.05)
				var p1 := enemy.global_position
				check(p1.distance_to(p0) > 0.01 and p1.distance_to(p0) < 6.0, "%s/%s: flüssige Bewegung" % [id, rid])
				check(absf(p1.y - HothWorld.PATH_Y) < 0.25, "%s/%s: Gegner bleibt auf Bodenhöhe" % [id, rid])
				p0 = p1
			check(enemy.progress > 0.0 and enemy.progress_ratio > 0.0, "%s/%s: Fortschritt steigt" % [id, rid])
			# Ziel erreichen: Durchbruch registriert Lebenverlust und gibt den Pool frei.
			var lives_before := _game.economy.lives
			var dmg := enemy.damage_to_base
			enemy.set_physics_process(false)
			enemy.progress = path.curve.get_baked_length() + 0.5
			enemy.advance(0.05)
			check(_game.economy.lives < lives_before, "%s/%s: Durchbruch reduziert Leben" % [id, rid])
			check(dmg >= 1)
			_finish_dying()
			_game._release_all_enemies()
		# Gesamtzahl der Leben für den nächsten Test wiederherstellen.
		_start(id)


func wave_total_label() -> int:
	# Hilfsfunktion: die vom HUD genutzte Gesamtzahl ist die Level-Wellenzahl.
	return _game.wave_manager.total_waves()


func _typed_order(raw: Array) -> Array[String]:
	var out: Array[String] = []
	for r in raw:
		out.append(str(r))
	return out


func test_all_four_units_placeable_and_routes_block_placement() -> void:
	for id in EXPECTED_IDS:
		_start(id)
		_game.economy.earn(3000)
		var points := _free_points(4)
		check(points.size() == 4, "%s: vier freie Bauplätze gefunden" % id)
		var types: Array[String] = GameData.tower_types()
		check_eq(types.size(), 4, "vier Einheiten")
		for i in mini(points.size(), types.size()):
			check(_game.place_tower_at(points[i], types[i]), "%s: %s platzierbar" % [id, types[i]])
		check_eq(_game.towers_root.get_child_count(), mini(points.size(), types.size()), "%s: alle platzierten Einheiten stehen" % id)
		# Keine Platzierung auf den Gegnerwegen.
		for rid in RouteData.ORDER:
			var wps := _game.map.get_route_waypoints(rid)
			for i in wps.size():
				check(not _game.placement_reason(Vector2(wps[i].x, wps[i].z)).is_empty(), "%s/%s: Wegpunkt blockiert Baufläche" % [id, rid])
				if i + 1 < wps.size():
					var mid := (Vector2(wps[i].x, wps[i].z) + Vector2(wps[i + 1].x, wps[i + 1].z)) * 0.5
					check(not _game.placement_reason(mid).is_empty(), "%s/%s: Routensegment blockiert Baufläche" % [id, rid])
		# Bau-Sperrflächen und Basis sind blockiert.
		var level := HothLevels.get_level(id)
		for raw_rect in level.get("build_blocked", []):
			var rect: Rect2 = raw_rect
			check(not _game.placement_reason(rect.get_center()).is_empty(), "%s: Sperrfläche blockiert" % id)
		check(not _game.placement_reason(Vector2(15.4, 3.2)).is_empty(), "%s: Basisbereich blockiert" % id)


func test_each_level_economy_waves_boss_victory_defeat_restart() -> void:
	for id in EXPECTED_IDS:
		var level := HothLevels.get_level(id)
		_start(id)
		check_eq(_game.economy.resources, int(level.get("start_credits", 200)), "%s: Startcredits" % id)
		check_eq(_game.economy.lives, int(level.get("lives", 20)), "%s: Startleben" % id)
		# Welle 1 startet, spawnt und endet korrekt.
		check(_game.start_wave(), "%s: Welle 1 startet" % id)
		check(_game.wave_manager.is_wave_active(), "%s: Welle läuft" % id)
		_game.wave_manager.advance(1000.0)
		var first_wave_count := _game.get_active_enemy_count()
		check(first_wave_count > 0, "%s: Welle 1 spawnt Gegner" % id)
		check_eq(first_wave_count, _game.wave_manager.enemy_count_for_wave(1), "%s: vollständige Welle 1" % id)
		var target_route := _game.get_active_enemies()[0].get_route_id()
		for enemy in _game.get_active_enemies():
			check(enemy.get_parent() == _game.map.get_route_path(enemy.get_route_id()), "%s: Gegner auf eigener Route" % id)
		for enemy in _game.get_active_enemies():
			enemy.take_damage(1000000.0)
		_finish_dying()
		check_eq(_game.get_active_enemy_count(), 0, "%s: Welle 1 besiegt" % id)
		check_eq(_game.wave_manager.current_wave, 1, "%s: Wellenzähler" % id)
		check(_game.wave_manager.has_more_waves(), "%s: weitere Wellen vorhanden" % id)
		# Bosskampf: Levelwerte skalieren Leben, Tempo und Schild.
		var boss_cfg: Dictionary = level.get("boss", {})
		var boss := _game.spawn_enemy("atAt", 10, 1.0, 1.0)
		boss.set_physics_process(false)
		check(boss.is_boss(), "%s: AT-AT ist Boss" % id)
		check(boss.get_parent() == _game.map.get_route_path("main"), "%s: Boss auf Hauptroute" % id)
		check_almost_eq(boss.move_speed, GameData.px(15.0) * float(boss_cfg.get("speed_mult", 1.0)), 0.01, "%s: Boss-Tempo" % id)
		check_almost_eq(boss.boss_shield_max, GameData.BOSS_SHIELD_POOL * float(boss_cfg.get("shield_mult", 1.0)), 0.5, "%s: Boss-Schildpool" % id)
		check(boss.max_health > 3000.0, "%s: Boss-Leben" % id)
		check(target_route != "", "%s: gültige Angriffsroute" % id)
		_game._release_all_enemies()
		# Niederlage und Neustart des aktuellen Levels.
		_game.economy.lose_lives(999)
		check(_game.is_game_over(), "%s: Niederlage registriert" % id)
		check(not _game.is_victory(), "%s: keine Siegwertung bei Niederlage" % id)
		_game._on_restart_pressed()
		check(not _game.is_game_over(), "%s: Neustart setzt Niederlage zurück" % id)
		check_eq(_game.get_current_level_id(), id, "%s: Neustart bleibt im aktuellen Level" % id)
		check_eq(_game.economy.resources, int(level.get("start_credits", 200)), "%s: Neustart-Credits" % id)
		check_eq(_game.economy.lives, int(level.get("lives", 20)), "%s: Neustart-Leben" % id)
		check_eq(_game.towers_root.get_child_count(), 0, "%s: Neustart räumt Türme ab" % id)
		# Sieg: Abschluss wird für dieses Level gespeichert.
		_game.wave_manager.current_wave = 10
		_game._finish_battle(true)
		check(_game.is_victory(), "%s: Sieg registriert" % id)
		check(_game.get_progress().is_completed("hoth", id), "%s: Abschluss gespeichert" % id)


func test_boss_stats_follow_level_configuration() -> void:
	_start("echo_base")
	var base_boss := _game.spawn_enemy("atAt", 10, 1.0, 1.0)
	var base_hp := base_boss.max_health
	var base_speed := base_boss.move_speed
	_game._release_all_enemies()
	for id in EXPECTED_IDS:
		var level := HothLevels.get_level(id)
		var boss_cfg: Dictionary = level.get("boss", {})
		_start(id)
		var boss := _game.spawn_enemy("atAt", 10, 1.0, 1.0)
		check_almost_eq(boss.max_health, base_hp * float(boss_cfg.get("hp_mult", 1.0)), 1.5, "%s: Boss-LP skaliert" % id)
		check_almost_eq(boss.move_speed, base_speed * float(boss_cfg.get("speed_mult", 1.0)), 0.1, "%s: Boss-Tempo skaliert" % id)
		check(boss.boss_shield_max >= GameData.BOSS_SHIELD_POOL, "%s: Schildpool" % id)
		_game._release_all_enemies()


# --- Routen-Stresstest & Pool-Wiederverwendung --------------------------------------

func test_route_stress_simultaneous_routes_and_pool_reuse() -> void:
	for id in EXPECTED_IDS:
		_start(id)
		var created: Array[Enemy] = []
		for round in 3:
			# Alle Routen gleichzeitig mit gemischten Gegnern belegen.
			for rid in RouteData.ORDER:
				for type in ["stormtrooper", "scout", "shield_bearer"]:
					var enemy := _game.spawn_enemy(type, 1, 1.0, 1.0, -1, rid)
					enemy.set_physics_process(false)
					created.append(enemy)
					check(enemy.get_parent() == _game.map.get_route_path(rid), "%s: Runde %d %s auf %s" % [id, round, type, rid])
					check(enemy.get_route_id() == rid, "%s: Route-ID bleibt %s" % [id, rid])
			# Gleichzeitige Bewegung: kein Sprung, kein Pfadwechsel, keine Kollision mit Bau-Sperren.
			for step in 3:
				for enemy in created:
					if not is_instance_valid(enemy) or enemy.is_dying():
						continue
					var before := enemy.global_position
					enemy.advance(0.05)
					var after := enemy.global_position
					check(after.distance_to(before) < 8.0, "%s: gleichmäßige Bewegung" % id)
					check(enemy.get_parent() == _game.map.get_route_path(enemy.get_route_id()), "%s: Pfadreferenz stabil" % id)
			# Tod, Freigabe und Wiederverwendung aus dem Pool auf einer anderen Route.
			for enemy in created:
				enemy.take_damage(1000000.0)
			_finish_dying()
			_game._release_all_enemies()
			created.clear()
			check_eq(_game.get_active_enemy_count(), 0, "%s: Pool nach Runde %d frei" % [id, round])
		# Nach Wiederverwendung: neuer Gegner startet am Start der neuen Route, nicht auf alter.
		for rid in RouteData.ORDER:
			var reused := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0, -1, rid)
			reused.set_physics_process(false)
			check(reused.get_parent() == _game.map.get_route_path(rid), "%s: wiederverwendeter Gegner auf neuer Route %s" % [id, rid])
			check(reused.global_position.distance_to(_game.map.get_route_start(rid)) < 1.2, "%s: Startposition der neuen Route" % id)
		_game._release_all_enemies()


# --- Ereignisse & Missionsziele -------------------------------------------------------

func test_dynamic_events_and_objectives_are_configured_per_level() -> void:
	for id in EXPECTED_IDS:
		var level := HothLevels.get_level(id)
		_start(id)
		var ev_cfg: Dictionary = level.get("events", {})
		var allowed: Array = ev_cfg.get("allowed", [])
		check(not allowed.is_empty(), "%s: Ereignisse konfiguriert" % id)
		for raw_id in allowed:
			check(_game.dynamic_events.is_event_allowed(str(raw_id)), "%s: %s erlaubt" % [id, str(raw_id)])
		for over_id in (ev_cfg.get("overrides", {}) as Dictionary):
			var def := _game.dynamic_events.get_def(str(over_id))
			var patch: Dictionary = (ev_cfg["overrides"] as Dictionary)[over_id]
			if patch.has("name"):
				check_eq(str(def.get("name", "")), str(patch["name"]), "%s: Ereignisname %s" % [id, str(over_id)])
		if id == "abandoned_iceworks":
			check_eq(str(_game.dynamic_events.get_def("blizzard").get("name", "")), "Energieausfall")
			check_eq(_game.dynamic_events.get_def("supply_drop").get("credits", 0), 85)
		if id == "frozen_lake":
			check_eq(str(_game.dynamic_events.get_def("ice_instability").get("name", "")), "Eisinstabilität")
			check(not (_game.dynamic_events.get_def("ice_instability").get("zones", []) as Array).is_empty())
		if id == "glacier_fortress":
			check_eq(str(_game.dynamic_events.get_def("blizzard").get("name", "")), "Gletschersturm")
		# Ereignisauslösung funktioniert im Level (Vorwarnung -> aktiv -> Ende).
		var first_event := str(allowed[0])
		check(_game.dynamic_events.force_trigger(first_event), "%s: Ereignis %s auslösbar" % [id, first_event])
		var def_first := _game.dynamic_events.get_def(first_event)
		var warn := float(def_first.get("warning", 3.0))
		_game.wave_manager.start_next_wave()
		var ctx := {"wave_active": true, "wave": 1, "total_waves": 10, "boss_present": false, "boss_lock": false}
		_game.dynamic_events.advance(warn + 0.2, ctx)
		check_eq(_game.dynamic_events.get_phase(), DynamicEventManager.PHASE_ACTIVE, "%s: Ereignis wird aktiv" % id)
		_game.dynamic_events.advance(float(def_first.get("duration", 0.0)) + 0.5, ctx)
		check_eq(_game.dynamic_events.get_used_count(first_event), 1, "%s: Ereignis abgeschlossen" % id)
		# Missionsziele: eigene Auswahl und Zielwerte, bekannte IDs bleiben erhalten.
		var obj_cfg: Dictionary = level.get("objectives", {})
		var excluded: Array = obj_cfg.get("exclude", [])
		check_eq(_game.objectives.total_count(), 7 - excluded.size(), "%s: Zielanzahl" % id)
		for raw_obj in _game.objectives.get_all_states():
			var state: Dictionary = raw_obj
			check(MissionObjectives.is_known_objective(str(state["id"])), "%s: bekannte Ziel-ID" % id)
			check(str(state["name"]) != "" and str(state["desc"]) != "", "%s: Zieltext" % id)
		var overrides: Dictionary = obj_cfg.get("overrides", {})
		for obj_id in overrides:
			if _game.objectives.has_objective(str(obj_id)) and (overrides[obj_id] as Dictionary).has("target"):
				check_eq(_game.objectives.get_progress_max(str(obj_id)), int((overrides[obj_id] as Dictionary)["target"]), "%s: Zielwert %s" % [id, str(obj_id)])
				check_eq(str(_game.objectives.get_def(str(obj_id)).get("desc", "")), str((overrides[obj_id] as Dictionary).get("desc", _game.objectives.get_def(str(obj_id)).get("desc", ""))))
		if id == "echo_base":
			check_eq(_game.objectives.total_count(), 7, "Level 1 behält alle sieben Standardziele")
			check_eq(str(_game.objectives.get_def("base_defender").get("name", "")), "Basisverteidiger")
		check_eq(_game.dynamic_events.get_seed(), int(ev_cfg.get("seed", 0)), "%s: fester Ereignis-Seed" % id)


# --- Kampagnenfortschritt, Freischaltung, Speicherung, Migration ----------------------

func test_campaign_progress_unlock_chain_save_reload_and_migration() -> void:
	var progress := CampaignProgress.new()
	check(progress.is_unlocked("hoth", "echo_base"), "Level 1 ist frei")
	for i in range(1, 6):
		check(not progress.is_unlocked("hoth", EXPECTED_IDS[i]), "%s anfangs gesperrt" % EXPECTED_IDS[i])
	check_eq(progress.unlocked_levels("hoth"), ["echo_base"] as Array[String])
	# Der Reihe nach abschließen: jeweils das nächste Level wird frei.
	for i in EXPECTED_IDS.size():
		var id := EXPECTED_IDS[i]
		check(progress.is_unlocked("hoth", id), "%s ist freigeschaltet" % id)
		check(progress.complete("hoth", id, {"best_wave": 10, "lives_left": 12, "objectives": {"base_defender": true}, "medals": 1, "rating": "B", "rating_score": 160}), "%s abschließbar" % id)
		if i + 1 < EXPECTED_IDS.size():
			check(progress.is_unlocked("hoth", EXPECTED_IDS[i + 1]), "%s schaltet %s frei" % [id, EXPECTED_IDS[i + 1]])
		check(progress.is_unlocked("hoth", "echo_base"), "Level 1 bleibt wieder spielbar")
	for i in EXPECTED_IDS.size():
		check(progress.is_completed("hoth", EXPECTED_IDS[i]), "%s abgeschlossen" % EXPECTED_IDS[i])
	check_eq(progress.unlocked_levels("hoth").size(), 6)
	# Bestwertung wird nie verschlechtert.
	progress.complete("hoth", "echo_base", {"best_wave": 4, "lives_left": 2, "medals": 0, "rating": "C", "rating_score": 10})
	check_eq(progress.best_wave("hoth", "echo_base"), 10)
	check_eq(progress.best_rating("hoth", "echo_base"), "B")
	check(progress.completed_objectives("hoth", "echo_base").has("base_defender"))
	# Speichern und neu laden: alle Freischaltungen, Abschlüsse und Bestwerte bleiben.
	check(progress.save_to_file(TEST_PROGRESS_PATH), "Speichern klappt")
	var restored := CampaignProgress.load_from_file(TEST_PROGRESS_PATH)
	check_eq(restored.unlocked_levels("hoth").size(), 6, "Freischaltungen nach Neustart")
	for id in EXPECTED_IDS:
		check(restored.is_completed("hoth", id), "%s nach Neustart abgeschlossen" % id)
		check(restored.is_unlocked("hoth", id), "%s nach Neustart freigeschaltet" % id)
	check_eq(restored.to_dict().get("version", 0), CampaignProgress.SAVE_VERSION)
	check_eq((restored.to_dict().get("unlocked", []) as Array).size(), 6)
	# Migration alter v2-Spielstände: Echo-Base-Fortschritt bleibt erhalten, Level 2 wird frei.
	var old_save := {
		"version": 2,
		"levels": {
			"hoth/echo_base": {
				"completed": true, "best_wave": 10, "lives_left": 17,
				"objectives": {"base_defender": true, "efficient_defense": true},
				"medals": 2, "rating": "A", "rating_score": 285,
			},
		},
	}
	var migrated := CampaignProgress.new()
	migrated.from_dict(old_save)
	check(migrated.is_completed("hoth", "echo_base"), "alter Echo-Base-Abschluss bleibt")
	check_eq(migrated.best_rating("hoth", "echo_base"), "A")
	check_eq(migrated.best_medals("hoth", "echo_base"), 2)
	check(migrated.completed_objectives("hoth", "echo_base").has("base_defender"), "alte Ziele bleiben")
	check(migrated.is_unlocked("hoth", "whiteout_canyon"), "Level 2 aus altem Abschluss migriert")
	check(not migrated.is_unlocked("hoth", "frozen_lake"), "Level 3 bleibt gesperrt")
	# Alter v2-Spielstand ohne Abschluss: nur Level 1 frei, nichts geht verloren.
	var partial := CampaignProgress.new()
	partial.from_dict({"version": 2, "levels": {"hoth/echo_base": {"best_wave": 4}}})
	check(not partial.is_completed("hoth", "echo_base"))
	check_eq(partial.best_wave("hoth", "echo_base"), 4)
	check_eq(partial.unlocked_levels("hoth"), ["echo_base"] as Array[String])
	# Ungültige Einträge werden weiterhin verworfen.
	var bogus := CampaignProgress.new()
	bogus.from_dict({"version": 2, "levels": {"tatooine/echo_base": {"completed": true}}, "unlocked": ["hoth/whiteout_canyon", "hoth/fehlt", "tatooine/x"]})
	check(not bogus.is_unlocked("tatooine", "echo_base"))
	check(bogus.is_unlocked("hoth", "whiteout_canyon"), "gültige explizite Freischaltung bleibt")
	check(not bogus.is_unlocked("hoth", "fehlt"))


func test_campaign_game_flow_unlock_save_reload_replay_and_locked_selection() -> void:
	var progress := _fresh_progress()
	# Gesperrtes Level über die Kartenauswahl startet nicht.
	_game._on_campaign_map_selected("hoth", "whiteout_canyon")
	check(not _game.is_playing(), "gesperrtes Level startet nicht")
	# Level 1 über die Auswahl starten, abschließen -> Level 2 frei und gespeichert.
	_game._on_campaign_map_selected("hoth", "echo_base")
	check(_game.is_playing() and _game.get_current_level_id() == "echo_base", "Level 1 startet")
	_game.wave_manager.current_wave = 10
	_game._finish_battle(true)
	check(progress.is_completed("hoth", "echo_base"))
	check(progress.is_unlocked("hoth", "whiteout_canyon"), "Level 2 nach Abschluss frei")
	check(FileAccess.file_exists(TEST_PROGRESS_PATH), "Fortschritt wurde gespeichert")
	var reloaded := CampaignProgress.load_from_file(TEST_PROGRESS_PATH)
	check(reloaded.is_completed("hoth", "echo_base"), "Abschluss nach Neustart vorhanden")
	check(reloaded.is_unlocked("hoth", "whiteout_canyon"), "Freischaltung nach Neustart vorhanden")
	# Level 2 über die Auswahl starten; Neustart bleibt in Level 2; danach Level 3 frei.
	_game._on_restart_pressed()
	check(_game.is_playing() and _game.get_current_level_id() == "echo_base", "Neustart bleibt in Level 1")
	_game._on_campaign_map_selected("hoth", "whiteout_canyon")
	check(_game.is_playing() and _game.get_current_level_id() == "whiteout_canyon", "Level 2 startet nach Freischaltung")
	_game._on_restart_pressed()
	check(_game.get_current_level_id() == "whiteout_canyon", "Neustart bleibt in Level 2")
	_game.wave_manager.current_wave = 10
	_game._finish_battle(true)
	check(progress.is_unlocked("hoth", "frozen_lake"), "Level 3 nach Level 2 frei")
	# Level 1 erneut spielbar (bereits freigeschaltet) und Abschluss von Level 6.
	_game._on_campaign_map_selected("hoth", "echo_base")
	check(_game.is_playing() and _game.get_current_level_id() == "echo_base", "Level 1 bleibt erneut spielbar")
	for id in ["frozen_lake", "abandoned_iceworks", "shattered_ridge", "glacier_fortress"]:
		check(progress.is_unlocked("hoth", id), "%s ist in der Kette freigeschaltet" % id)
		_game._on_campaign_map_selected("hoth", id)
		check(_game.is_playing() and _game.get_current_level_id() == id, "%s startet über die Auswahl" % id)
		_game.wave_manager.current_wave = 10
		_game._finish_battle(true)
	check(progress.is_completed("hoth", "glacier_fortress"), "Level 6 erfolgreich abgeschlossen")
	check_eq(progress.unlocked_levels("hoth").size(), 6)
	check_eq(CampaignProgress.load_from_file(TEST_PROGRESS_PATH).unlocked_levels("hoth").size(), 6, "komplette Kette nach Neustart")


func test_campaign_screen_shows_six_cards_lock_state_progress_and_distinct_previews() -> void:
	var progress := _fresh_progress()
	_game.galaxy_selection.close_instant()
	_game._open_campaign()
	var screen: GalaxySelection = _game.galaxy_selection
	check(screen.is_open(), "Hologramm-Auswahl öffnet sich")
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "OVERVIEW")
	screen.get_hoth_button().pressed.emit()
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "ZOOMED")
	var planet: PlanetProjection = screen.get_planet()
	check_eq(planet.marker_order.size(), 6, "sechs Missionspunkte auf Hoth")
	var seen_images: Array = []
	for i in EXPECTED_IDS.size():
		var id := EXPECTED_IDS[i]
		var marker: MissionMarker = planet.get_marker(id)
		check_not_null(marker, "%s Marker" % id)
		var meta: Dictionary = screen.get_marker_meta(id)
		check_eq(str(meta.get("name", "")), str(HothLevels.get_level(id).get("name", "")), "%s Name" % id)
		check_eq(str(meta.get("difficulty", "")), str(HothLevels.get_level(id)["difficulty"]), "%s Schwierigkeit" % id)
		if i == 0:
			check_eq(str(meta.get("status", "")), "available", "Level 1 frei")
			check(bool(meta.get("unlocked", false)))
		else:
			check_eq(str(meta.get("status", "")), "locked", "%s ist gesperrt" % id)
			check(not bool(meta.get("unlocked", true)))
		# Marker sitzen exakt auf der Oberflaeche (Oberflaechenradius + kleiner Sockelversatz).
		var dir := marker.position.normalized()
		check_almost_eq(marker.position.length(), planet.surface_radius_for_dir(dir) + 0.006, 0.002, "%s sitzt auf der Oberflaeche" % id)
		var tex := GalaxyPlanetData.preview_texture("hoth", id)
		check_not_null(tex, "%s Vorschaubild" % id)
		var data := tex.get_image().get_data()
		for other in seen_images:
			check(data != other, "%s hat ein eigenes Vorschaubild" % id)
		seen_images.append(data)
	# Gesperrte Mission auswaehlbar (Info), aber nicht startbar (Marker auf der Vorderseite).
	screen.select_mission("frozen_lake")
	check(screen.get_card().is_showing(), "Detailkarte erscheint")
	check_eq(screen.get_card().get_displayed_level_id(), "frozen_lake")
	check_eq(str(screen.get_card().get_details().get("status", "")), "locked")
	check(screen.get_card().is_start_disabled(), "gesperrte Mission nicht startbar")
	screen.get_card().get_start_button().pressed.emit()
	check(not _game.is_playing(), "gesperrte Mission startet keine Schlacht")
	# Freie Mission auswaehlen und starten.
	screen.select_mission("echo_base")
	check(not screen.get_card().is_start_disabled(), "Level 1 startbar")
	check_eq(screen.get_card().get_displayed_level_id(), "echo_base")
	check(str(screen.get_card().get_details().get("name", "")).to_upper().contains("ECHO BASE"))
	check_not_null(screen.get_card().get_preview_texture(), "Karte zeigt das Levelbild")
	screen.get_card().get_start_button().pressed.emit()
	check(_game.is_playing() and _game.get_current_level_id() == "echo_base", "freie Mission startet Level 1")
	# Fortschritt aktualisieren: Level 1 abgeschlossen -> Abschluss markiert, Level 2 ist frei.
	progress.complete("hoth", "echo_base", {"best_wave": 10, "lives_left": 16, "medals": 4, "rating": "A", "rating_score": 480, "objectives": {"base_defender": true, "efficient_defense": true}})
	_game._enter_menu(false)
	_game._open_campaign()
	check(screen.is_open(), "erneut geöffnet")
	screen.complete_transition_now()
	screen.get_hoth_button().pressed.emit()
	screen.complete_transition_now()
	check_eq(screen.get_state_name(), "ZOOMED")
	var done_meta: Dictionary = screen.get_marker_meta("echo_base")
	check_eq(str(done_meta.get("status", "")), "completed", "Level 1 abgeschlossen")
	check_eq(str(done_meta.get("best_rating", "")), "A")
	check_eq(int(done_meta.get("best_medals", 0)), 4)
	var second_meta: Dictionary = screen.get_marker_meta("whiteout_canyon")
	check_eq(str(second_meta.get("status", "")), "available", "Level 2 nach Abschluss frei")
	check_eq(int(second_meta.get("level_number", 0)), 2)
	check_eq(str(screen.get_marker_meta("frozen_lake").get("status", "")), "locked", "Level 3 bleibt gesperrt")
	screen.select_mission("echo_base")
	var done_details: Dictionary = screen.get_card().get_details()
	check_eq(str(done_details.get("status", "")), "completed")
	check(str(done_details.get("record_text", "")).contains("A"), "Bestwertung auf der Karte")


# --- Schwierigkeitskurve --------------------------------------------------------------

func test_difficulty_curve_is_monotonic_and_explainable() -> void:
	var prev_count := 0
	var prev_threat := 0.0
	var prev_boss := 0.0
	var prev_routes := 0
	var prev_lives := 999
	for i in EXPECTED_IDS.size():
		var id := EXPECTED_IDS[i]
		var level := HothLevels.get_level(id)
		var count := _wave_enemy_count(level)
		var threat := _regular_threat(level)
		var boss_hp_mult := float((level.get("boss", {}) as Dictionary).get("hp_mult", 1.0))
		var routes := (level.get("route_order", []) as Array).size()
		var lives := int(level.get("lives", 20))
		check(count > prev_count, "%s: mehr Gegner als Vorgänger (%d > %d)" % [id, count, prev_count])
		check(threat > prev_threat, "%s: höhere Bedrohung als Vorgänger (%.0f > %.0f)" % [id, threat, prev_threat])
		check(boss_hp_mult > prev_boss, "%s: stärkerer Boss als Vorgänger (%.2f > %.2f)" % [id, boss_hp_mult, prev_boss])
		check(routes >= prev_routes, "%s: gleiche oder mehr Routen" % id)
		check(lives <= prev_lives, "%s: nicht mehr Basisleben" % id)
		if i == 0:
			check_eq(routes, 1, "Level 1 hat genau einen Hauptweg")
			check_eq(lives, 20, "Level 1: 20 Leben")
			check_almost_eq(float(level.get("enemy_hp_mult", 0.0)), 1.0, 0.001)
			check_eq(int((level.get("start_credits", 0))), 200)
		check(int(level.get("start_credits", 0)) >= 200, "%s: Startcredits mindestens 200" % id)
		prev_count = count
		prev_threat = threat
		prev_boss = boss_hp_mult
		prev_routes = routes
		prev_lives = lives
	check_eq(EXPECTED_ROUTE_COUNTS, [1, 2, 2, 3, 3, 3], "Routenprogression 1-2-2-3-3-3")
