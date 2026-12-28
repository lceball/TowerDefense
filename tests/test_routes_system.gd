extends TestCase
## Gegnerrouten der Hoth-Kampagne: Level 1 mit einem Hauptweg, Level 2–3 mit zwei,
## Level 4–6 mit drei Routen. Prüft Pfade, Wellenverteilung, Spawn-Zuordnung,
## Bewegung bis Basis/Tod, Pool-Wiederverwendung ohne falsche Pfadreferenzen,
## Routenwarnungen und HUD-Vorschau.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_routes_settings.cfg"

var _game: Game = null


func before_each() -> void:
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)
	_game._progress = CampaignProgress.new()
	_game.campaign_screen.set_progress(_game._progress)
	_game.settings.data["graphics"]["display_mode"] = "window"
	_game.main_menu.close_instant()
	_start_level("echo_base")


func after_each() -> void:
	if _game != null:
		root.remove_child(_game)
		_game.free()
		_game = null
		GameSettings.release_actions()
		OS.set_environment("EB_SETTINGS_PATH", "")
		if FileAccess.file_exists(TEST_SETTINGS_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	RouteData.reset()
	Engine.time_scale = 1.0


func _start_level(level_id: String) -> void:
	_game.start_new_game(level_id)
	_game.main_menu.close_instant()
	_game.camera.complete_transition()


func _pool_enemies() -> Array[Enemy]:
	var result: Array[Enemy] = []
	for route_id in RouteData.ORDER:
		var route_path := _game.map.get_route_path(route_id)
		if route_path == null:
			continue
		for child in route_path.get_children():
			var enemy := child as Enemy
			if enemy != null:
				result.append(enemy)
	return result


func _finish_dying() -> void:
	for enemy in _pool_enemies():
		if enemy.is_dying():
			enemy.advance(10.0)


func _kill_active() -> void:
	for enemy in _game.get_active_enemies():
		enemy.take_damage(1000000.0)
	_finish_dying()


func _enemy_on_own_route(enemy: Enemy) -> bool:
	var route_path := _game.map.get_route_path(enemy.get_route_id())
	return route_path != null and enemy.get_parent() == route_path


func _wave_total(wave: int) -> int:
	return _game.wave_manager.enemy_count_for_wave(wave)


func _first_wave_with_all_routes() -> int:
	for wave in range(1, 11):
		var counts := _game.wave_manager.route_counts_for_wave(wave)
		var all_used := true
		for route_id in RouteData.ORDER:
			if int(counts.get(route_id, 0)) <= 0:
				all_used = false
				break
		if all_used:
			return wave
	return 0


func _first_free_point() -> Vector2:
	var z := -10.6
	while z <= 10.6:
		var x := -17.0
		while x <= 12.6:
			var p := Vector2(x, z)
			if _game.placement_reason(p).is_empty():
				return p
			x += 0.7
		z += 0.7
	return Vector2.ZERO


# --- Pfade -------------------------------------------------------------------------

func test_level_one_has_single_valid_main_route() -> void:
	check_eq(RouteData.ORDER, ["main"] as Array[String], "Level 1 besitzt genau einen Hauptweg")
	check_eq(RouteData.ids().size(), 1)
	check(RouteData.is_route("main"))
	check(not RouteData.is_route("north") and not RouteData.is_route("south"))
	var path := _game.map.get_route_path("main")
	check_not_null(path)
	check(path.get_parent() == _game.map, "Hauptweg hängt als eigener Pfad in der Karte")
	check(path.curve != null and path.curve.point_count >= 2, "Hauptweg hat eine gültige Kurve")
	var length := _game.map.get_route_length("main")
	check(length > 20.0, "Hauptweg ist lang genug (%.1f m)" % length)
	check(length > 45.0, "Hauptweg von Echo Base Perimeter ist großzügig (%.1f m)" % length)
	var start := _game.map.get_route_start("main")
	check(Vector2(start.x, start.z).distance_to(_game.map.route_centerline_2d("main")[0]) < 1.0, "Startpunkt liegt auf der Route")
	check(RouteData.route_name("main") != "", "Hauptweg hat einen Namen")
	check(RouteData.route_desc("main") != "", "Hauptweg hat eine Charakterbeschreibung")
	check_eq(_game.map.get_route_path("main"), _game.map.path, "Hauptweg bleibt der Kartenpfad")
	check_not_null(_game.map.route_visuals, "Routenmarkierungen sind aufgebaut")
	check_eq(RouteData.normalize("gibt_es_nicht"), "main", "unbekannte Route fällt auf den Hauptweg zurück")
	check_eq(_game.map.get_route_path("gibt_es_nicht"), _game.map.path)
	check_eq(_game.map.get_route_path("north"), _game.map.path, "nicht vorhandene Route fällt auf den Hauptweg zurück")


func test_all_levels_have_valid_distinct_routes_and_visuals() -> void:
	var seen_start_sets := {}
	for level_id in HothLevels.ids():
		_start_level(level_id)
		var def := HothLevels.get_level(level_id)
		var order: Array = def.get("route_order", [])
		check_eq(RouteData.ORDER, order, "%s: Routenreihenfolge" % level_id)
		check_eq(RouteData.ids().size(), order.size(), "%s: Routenanzahl" % level_id)
		check_eq(RouteData.ORDER[0], "main", "%s: Hauptweg zuerst" % level_id)
		var starts: Array[Vector3] = []
		var lengths: Array[float] = []
		var colors: Array[Color] = []
		for route_id in RouteData.ORDER:
			check(RouteData.is_route(route_id), "%s/%s ist eine bekannte Route" % [level_id, route_id])
			var path := _game.map.get_route_path(route_id)
			check_not_null(path)
			if path == null:
				continue
			check(path.get_parent() == _game.map, "%s/%s hängt als eigener Pfad in der Karte" % [level_id, route_id])
			check(path.curve != null and path.curve.point_count >= 2, "%s/%s hat eine gültige Kurve" % [level_id, route_id])
			var length := _game.map.get_route_length(route_id)
			check(length > 20.0, "%s/%s ist lang genug (%.1f m)" % [level_id, route_id, length])
			check_almost_eq(length, path.curve.get_baked_length(), 0.05, "%s/%s Pfadlänge stimmt mit Kurve überein" % [level_id, route_id])
			lengths.append(length)
			var start := _game.map.get_route_start(route_id)
			starts.append(start)
			var centerline := _game.map.route_centerline_2d(route_id)
			check(Vector2(start.x, start.z).distance_to(centerline[0]) < 1.0, "%s/%s: Startpunkt liegt auf der Route" % [level_id, route_id])
			var goal := centerline[centerline.size() - 1]
			var base_pos: Vector3 = def.get("base_position", Vector3(14.4, 0.0, 3.5))
			check(goal.distance_to(Vector2(base_pos.x, base_pos.z)) < 3.6, "%s/%s: Endpunkt liegt an der Basis" % [level_id, route_id])
			check(RouteData.route_name(route_id) != "", "%s/%s hat einen Namen" % [level_id, route_id])
			check(RouteData.route_desc(route_id) != "", "%s/%s hat eine Charakterbeschreibung" % [level_id, route_id])
			colors.append(RouteData.route_color(route_id))
		check_eq(_game.map.get_route_path("main"), _game.map.path, "%s: Hauptweg bleibt der Kartenpfad" % level_id)
		for i in starts.size():
			for j in range(i + 1, starts.size()):
				check(starts[i].distance_to(starts[j]) > 3.0, "%s: Routen %d/%d starten getrennt" % [level_id, i, j])
		for i in colors.size():
			for j in range(i + 1, colors.size()):
				check(colors[i] != colors[j], "%s: Routenfarben %d/%d unterscheidbar" % [level_id, i, j])
		if order.size() > 1:
			var distinct_lengths := false
			for i in lengths.size():
				for j in range(i + 1, lengths.size()):
					if absf(lengths[i] - lengths[j]) > 2.0:
						distinct_lengths = true
			check(distinct_lengths, "%s: Routen unterscheiden sich in der Länge" % level_id)
		var start_key := "%s" % str(starts)
		check(not seen_start_sets.has(start_key), "%s: eigener Routenstart (keine kopierte Karte)" % level_id)
		seen_start_sets[start_key] = true
		check_not_null(_game.map.route_visuals, "%s: Routenmarkierungen sind aufgebaut" % level_id)
		if order.size() >= 2:
			check_not_null(_game.map.path_north)
		if order.size() >= 3:
			check_not_null(_game.map.path_south)
	check_eq(HothLevels.ids().size(), 6)
	check_eq(RouteData.normalize("gibt_es_nicht"), "main")


# --- Wellenverteilung ---------------------------------------------------------------

func test_wave_route_distribution_matches_definitions_and_hud_preview() -> void:
	for level_id in HothLevels.ids():
		_start_level(level_id)
		var def := HothLevels.get_level(level_id)
		var waves: Array = def["waves"]
		check_eq(waves.size(), 10, "%s: zehn Wellen" % level_id)
		for wave in range(1, 11):
			var counts := _game.wave_manager.route_counts_for_wave(wave)
			var direct := RouteData.wave_route_counts(waves[wave - 1])
			check_eq(counts, direct, "%s Welle %d: WaveManager und RouteData stimmen überein" % [level_id, wave])
			var sum := 0
			for route_id in RouteData.ORDER:
				sum += int(counts.get(route_id, 0))
				check(not counts.has("north") or RouteData.ORDER.has("north") or int(counts.get("north", 0)) == 0)
			check_eq(sum, _wave_total(wave), "%s Welle %d: Summe der Routen = Gegnerzahl" % [level_id, wave])
			check(sum > 0, "%s Welle %d hat Gegner" % [level_id, wave])
			if wave == 10:
				var has_boss := false
				for group in (waves[9] as Dictionary)["spawn"]:
					if str((group as Dictionary).get("type", "")) == "atAt":
						has_boss = true
				check(has_boss, "%s: Welle 10 enthält den Boss" % level_id)
		for route_id in RouteData.ORDER:
			var used := false
			for wave in range(1, 11):
				if int(_game.wave_manager.route_counts_for_wave(wave).get(route_id, 0)) > 0:
					used = true
			check(used, "%s: Route %s wird in mindestens einer Welle genutzt" % [level_id, route_id])
		if RouteData.ORDER.size() > 1:
			check(_first_wave_with_all_routes() > 0, "%s: mindestens eine Welle nutzt alle Routen gleichzeitig" % level_id)

	# Level 1: Original-Gegnerzahlen, nur Hauptweg; Welle 2/3 exakt wie definiert.
	_start_level("echo_base")
	for wave in range(1, 11):
		check_eq(_wave_total(wave), [10, 16, 17, 21, 23, 28, 32, 40, 47, 34][wave - 1], "Level 1 Welle %d: Original-Gegnerzahl unverändert" % wave)
		check_eq(_game.wave_manager.route_counts_for_wave(wave), {"main": _wave_total(wave)}, "Level 1 Welle %d: nur Hauptweg" % wave)
	check_eq(_game.hud.get_wave_routes_text(), WaveBriefing.routes_plain({"main": 10}, "Routen"), "Routenvorschau im Wellen-Dock")
	check(_game.hud.get_wave_routes_text().contains("Hauptweg 10"))
	check(_game.map.route_visuals.is_alert_visible("main"), "Hauptweg ist vor Welle 1 markiert")
	check(not _game.map.route_visuals.is_alert_visible("north") and not _game.map.route_visuals.is_alert_visible("south"), "ungenutzte Routen sind nicht alarmiert")
	_game.wave_manager.current_wave = 1
	_game._refresh_route_display()
	check(_game.hud.get_wave_routes_text().contains("Hauptweg 16"), "Level 1 Welle 2 im Dock")
	check_eq(_game.map.route_visuals.get_alert_count("main"), 16)

	# Level 2: zwei Routen, Vorschau, Alarme und Einsatzlage.
	_start_level("whiteout_canyon")
	check_eq(_game.wave_manager.route_counts_for_wave(1), {"main": 10, "north": 1}, "Level 2 Welle 1: erste Gruppe fast vollständig auf der Hauptroute")
	var w2 := _game.wave_manager.route_counts_for_wave(2)
	check(int(w2["main"]) > 0 and int(w2["north"]) > 0, "Level 2 Welle 2: beide Routen aktiv")
	_game.wave_manager.current_wave = 1
	_game._refresh_route_display()
	var text := _game.hud.get_wave_routes_text()
	check_eq(text, WaveBriefing.routes_plain(w2, "Routen"), "Level 2 Routenvorschau Welle 2")
	check(text.contains("Canyon-Hauptroute") and text.contains("Nordplateau-Pfad"), "beide Routennamen im Dock: %s" % text)
	check(_game.map.route_visuals.is_alert_visible("main") and _game.map.route_visuals.is_alert_visible("north"), "beide Routen vor Welle 2 gewarnt")
	check_eq(_game.map.route_visuals.get_alert_count("main"), int(w2["main"]))
	check_eq(_game.map.route_visuals.get_alert_count("north"), int(w2["north"]))
	for entry in WaveBriefing.situation_route_entries(_game.wave_manager):
		var row: Dictionary = entry
		check_eq(_game.hud.get_situation_route_text(str(row["id"])), "%s · %d · %s" % [str(row["name"]), int(row["count"]), str(row["threat_label"])], "Einsatzlage zeigt Routenlast %s" % str(row["id"]))
	check(_game.hud.get_situation_primary_text().contains("Primär: 1/10 Wellen"), "Einsatzlage zeigt das primäre Ziel")
	var preview := _game.get_wave_preview(2)
	check_eq(int(preview["wave"]), 2)
	check_eq(int(preview["enemy_count"]), _wave_total(2))
	check(str(preview["enemies_text"]).contains("13× Sturmtruppler") and str(preview["enemies_text"]).contains("4× Schneespäher"), "Vorschau nennt die Gegner: %s" % str(preview["enemies_text"]))
	check(str(preview["routes_text"]).contains("Canyon-Hauptroute") and str(preview["routes_text"]).contains("Nordplateau-Pfad"), "Vorschau nennt beide Routen")
	check(str(preview["specials_text"]).contains("Schneespäher"))
	var boss_preview := _game.get_wave_preview(10)
	check(str(boss_preview["boss_text"]).contains("AT-AT") and str(boss_preview["boss_text"]).contains("Boss"), "Welle 10 kündigt den Boss an")
	check(str(boss_preview["specials_text"]).contains("AT-AT-Boss"))
	check_eq(_game.get_wave_preview(10)["route_counts"], _game.wave_manager.route_counts_for_wave(10), "Bossvorschau zeigt die Routenverteilung")


# --- Spawn, Bewegung, Ziel, Pool ------------------------------------------------------

func test_wave_spawns_enemies_on_assigned_routes() -> void:
	_start_level("whiteout_canyon")
	check(_game.start_wave(), "Welle 1 startet")
	_game.wave_manager.advance(1000.0)
	var active1 := _game.get_active_enemies()
	var counts_w1 := _game.wave_manager.route_counts_for_wave(1)
	check_eq(active1.size(), _wave_total(1), "Welle 1: vollständige Gegnerzahl")
	var w1_routes := {}
	for enemy in active1:
		w1_routes[enemy.get_route_id()] = int(w1_routes.get(enemy.get_route_id(), 0)) + 1
		check(enemy.get_parent() == _game.map.get_route_path(enemy.get_route_id()), "Welle 1: Gegner hängt am Pfad seiner Route")
	check_eq(w1_routes.get("main", 0), int(counts_w1["main"]), "Welle 1: Hauptroute wie geplant")
	check_eq(w1_routes.get("north", 0), int(counts_w1["north"]), "Welle 1: Nordroute wie geplant")
	_kill_active()
	check_eq(_game.get_active_enemy_count(), 0)
	check_eq(_game.get_enemy_pool_active_count(), 0, "Welle 1: Pool vollständig zurückgesetzt")

	# Welle 2: Sturmtruppler auf beiden Routen, Späher über die Nordroute.
	check(_game.start_wave(), "Welle 2 startet")
	var routes_by_type := {}
	var routes_total := {}
	var listener := func(_wave: int, type: String) -> void:
		if not routes_by_type.has(type):
			routes_by_type[type] = {}
		var rid := _game.wave_manager.get_last_spawn_route()
		routes_by_type[type][rid] = int(routes_by_type[type].get(rid, 0)) + 1
		routes_total[rid] = int(routes_total.get(rid, 0)) + 1
	_game.wave_manager.enemy_type_spawn_requested.connect(listener)
	_game.wave_manager.advance(1000.0)
	_game.wave_manager.enemy_type_spawn_requested.disconnect(listener)
	var w2 := _game.wave_manager.route_counts_for_wave(2)
	check_eq(routes_total.get("main", 0), int(w2["main"]), "Hauptroute erhält die geplante Anzahl")
	check_eq(routes_total.get("north", 0), int(w2["north"]), "Nordroute erhält die geplante Anzahl")
	check_eq(routes_by_type.get("scout", {}), {"north": 4}, "alle Späher kommen über die Nordroute")
	var storm_routes: Dictionary = routes_by_type.get("stormtrooper", {})
	check(int(storm_routes.get("main", 0)) > 0 and int(storm_routes.get("north", 0)) > 0, "Sturmtruppler verteilen sich auf beide Routen")
	var active := _game.get_active_enemies()
	check_eq(active.size(), _wave_total(2), "vollständige Gegnerzahl")
	check(_game.get_enemy_pool_created_count() <= active.size(), "Pool wächst nur auf die benötigte Größe")
	var parent_ok := 0
	for enemy in active:
		var rid := enemy.get_route_id()
		check(RouteData.ORDER.has(rid), "gültige Route %s" % rid)
		check(_enemy_on_own_route(enemy), "%s hängt am Pfad seiner Route %s" % [enemy.get_type(), rid])
		if _enemy_on_own_route(enemy):
			parent_ok += 1
		enemy.advance(0.0)
		check(enemy.global_position.distance_to(_game.map.get_route_start(rid)) < 0.8, "%s startet am Eingang seiner Route %s" % [enemy.get_type(), rid])
	check_eq(parent_ok, active.size())

	# Flüssige Bewegung ohne Positionssprünge.
	var scout: Enemy = null
	for enemy in active:
		if enemy.get_type() == "scout":
			scout = enemy
			break
	check_not_null(scout)
	if scout != null:
		scout.set_physics_process(false)
		var route_path := _game.map.get_route_path(scout.get_route_id())
		var path_length := route_path.curve.get_baked_length()
		check(scout.progress_ratio >= 0.0 and scout.progress_ratio <= 1.0, "Startfortschritt gültig")
		var p0 := scout.global_position
		var prog0 := scout.progress
		scout.advance(0.5)
		var p1 := scout.global_position
		var prog1 := scout.progress
		scout.advance(0.5)
		var p2 := scout.global_position
		var moved1 := p0.distance_to(p1)
		var moved2 := p1.distance_to(p2)
		check(prog1 > prog0 and scout.progress > prog1, "Fortschritt entlang des Pfads steigt")
		check(scout.progress <= path_length + 0.5, "Fortschritt bleibt im Pfadbereich")
		check(moved1 > 0.05 and moved1 < 6.0, "gleichmäßiger erster Schritt (%.2f m)" % moved1)
		check(moved2 > 0.05 and moved2 < 6.0, "gleichmäßiger zweiter Schritt (%.2f m)" % moved2)
		check(absf(moved2 - moved1) < 1.0, "keine Positionssprünge zwischen Schritten")

	_kill_active()
	check_eq(_game.get_active_enemy_count(), 0)
	check_eq(_game.get_enemy_pool_active_count(), 0, "alle Gegner zurück im Pool")


func test_enemies_on_all_routes_are_defeated_or_reach_goal_and_pool_clears() -> void:
	_start_level("abandoned_iceworks")
	var wave := _first_wave_with_all_routes()
	check(wave > 0, "eine Welle nutzt alle drei Werk-Routen")
	if wave <= 0:
		return
	_game.wave_manager.current_wave = wave - 1
	check(_game.start_wave(), "Welle %d startet" % wave)
	_game.wave_manager.advance(100000.0)
	var active := _game.get_active_enemies()
	check_eq(active.size(), _wave_total(wave))
	var keep := {}
	for enemy in active:
		var rid := enemy.get_route_id()
		if not keep.has(rid):
			keep[rid] = enemy
	check(keep.has("main") and keep.has("north") and keep.has("south"), "Gegner auf allen drei Routen vorhanden")
	for enemy in active:
		if not keep.values().has(enemy):
			enemy.take_damage(1000000.0)
	_finish_dying()
	var lives_before := _game.economy.lives
	for enemy in keep.values():
		var e: Enemy = enemy
		e.set_physics_process(false)
		e.advance(100000.0)
		check(not e.is_alive(), "%s auf %s hat die Basis erreicht" % [e.get_type(), e.get_route_id() if e.get_route_id() != "" else "?"])
	check(_game.economy.lives < lives_before, "Durchbrüche über die Routen kosten Leben")
	check_eq(_game.get_active_enemy_count(), 0, "keine Gegner bleiben auf dem Feld zurück")
	check_eq(_game.get_enemy_pool_active_count(), 0, "Pool vollständig freigegeben")
	check(not _game.wave_manager.is_wave_active(), "Welle %d ist nach Tod und Durchbruch abgeschlossen" % wave)
	for enemy in _pool_enemies():
		check(not enemy.is_alive(), "kein lebender Gegner in einem Routenpfad")
	check(_game.is_playing() and not _game.is_game_over(), "Schlacht läuft weiter")
	check(_game.get_objectives().total_count() > 0, "Missionsziele bleiben unabhängig vom Routenverlauf aktiv")
	check_eq(_game.get_objectives().total_count(), 6, "Iceworks nutzt sechs Missionsziele")


func test_pool_reuse_clears_route_reference_and_uses_new_route() -> void:
	_start_level("abandoned_iceworks")
	var created_before := _game.get_enemy_pool_created_count()
	var enemy := _game.spawn_enemy("scout", 2, 1.0, 1.0, 0, "north")
	check_not_null(enemy)
	check_eq(enemy.get_route_id(), "north")
	check_eq(enemy.get_parent(), _game.map.get_route_path("north"))
	var pooled_id := enemy.get_instance_id()
	enemy.take_damage(1000000.0)
	_finish_dying()
	check_eq(_game.get_active_enemy_count(), 0)
	check_eq(_game.get_enemy_pool_active_count(), 0)
	# Nach der Freigabe: keine Routen- oder Pfadreferenz mehr am Poolobjekt.
	check(enemy.get_route_id() == "", "deaktivierter Gegner hat keine Routenkennung mehr")
	check(enemy.get_parent() != _game.map.get_route_path("north"), "Poolobjekt hängt nicht mehr am Nord-Pfad")
	check(enemy.get_parent() != _game.map.path and enemy.get_parent() != _game.map.get_route_path("south"))
	check_eq(_game.get_enemy_pool_created_count(), created_before, "kein neuer Knoten nötig")
	# Wiederverwendung über eine andere Route: Südroute statt Nordroute.
	var reused := _game.spawn_enemy("scout", 2, 1.0, 1.0, 0, "south")
	check_eq(reused.get_instance_id(), pooled_id, "dasselbe Poolobjekt wird wiederverwendet")
	check_eq(reused.get_route_id(), "south", "neue Route ist gesetzt")
	check_eq(reused.get_parent(), _game.map.get_route_path("south"), "Gegner hängt jetzt am Süd-Pfad")
	reused.advance(0.0)
	check(reused.global_position.distance_to(_game.map.get_route_start("south")) < 0.8, "Gegner startet am neuen Routenbeginn (kein Positionssprung vom alten Pfad)")
	reused.take_damage(1000000.0)
	_finish_dying()
	# Dritte Wiederverwendung auf dem Hauptweg.
	var reused_main := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0, 0, "main")
	check_eq(reused_main.get_instance_id(), pooled_id, "Poolobjekt bleibt dasselbe")
	check_eq(reused_main.get_parent(), _game.map.path, "dritte Wiederverwendung auf dem Hauptweg")
	check_eq(reused_main.get_route_id(), "main")
	reused_main.advance(0.0)
	check(reused_main.global_position.distance_to(_game.map.get_route_start("main")) < 0.8, "Gegner startet am Hauptweg-Beginn")
	reused_main.take_damage(1000000.0)
	_finish_dying()
	check_eq(_game.get_enemy_pool_active_count(), 0)
	check_eq(_game.get_enemy_pool_created_count(), created_before)
	for route_id in RouteData.ORDER:
		for child in _game.map.get_route_path(route_id).get_children():
			check(not child is Enemy or not (child as Enemy).is_alive(), "kein aktiver Gegner mehr unter %s" % route_id)


func test_placement_rules_block_every_route_and_route_alerts_reset() -> void:
	_start_level("abandoned_iceworks")
	var free_point := _first_free_point()
	check(_game.placement_reason(free_point) == "", "freie Fläche bleibt bebaubar")
	for route_id in RouteData.ORDER:
		var waypoints := _game.map.get_route_waypoints(route_id)
		for i in waypoints.size():
			var p := Vector2(waypoints[i].x, waypoints[i].z)
			check(_game.placement_reason(p) != "", "%s: Wegpunkt %d ist gesperrt" % [route_id, i])
			if i + 1 < waypoints.size():
				var q := Vector2(waypoints[i + 1].x, waypoints[i + 1].z)
				for frac in [0.25, 0.5, 0.75]:
					var mid := p.lerp(q, frac)
					check(_game.placement_reason(mid) != "", "%s: Abschnitt %d (%.2f) ist gesperrt" % [route_id, i, frac])
		var centerline := _game.map.route_centerline_2d(route_id)
		var sample: Vector2 = centerline[centerline.size() / 2]
		check(_game.placement_reason(sample) != "", "%s: Mittellinie ist gesperrt" % route_id)
		check(_game.placement_reason(sample + Vector2(0.4, 0.0)) != "", "%s: Straßenbereich ist gesperrt" % route_id)
	# Routenwarnungen zeigen die nächste Welle, Neustart setzt auf Welle 1 zurück.
	var wave := _first_wave_with_all_routes()
	_game.wave_manager.current_wave = wave - 1
	_game._refresh_route_display()
	var expected := _game.wave_manager.route_counts_for_wave(wave)
	for route_id in RouteData.ORDER:
		check(_game.map.route_visuals.is_alert_visible(route_id), "%s vor Welle %d markiert" % [route_id, wave])
		check_eq(_game.map.route_visuals.get_alert_count(route_id), int(expected[route_id]))
	_game.start_new_game()
	_game.main_menu.close_instant()
	var wave1 := _game.wave_manager.route_counts_for_wave(1)
	for route_id in RouteData.ORDER:
		check_eq(_game.map.route_visuals.is_alert_visible(route_id), int(wave1[route_id]) > 0, "%s nach Neustart passend zu Welle 1 markiert" % route_id)
	check_eq(_game.hud.get_wave_routes_text(), WaveBriefing.routes_plain(wave1, "Routen"))


## Überarbeitete Straßen: jede Route hat einen eigenen Stil, ein eigenes Start- und
## Endportal, die Fahrbahn reicht in die Portale hinein, und in Levels mit mehreren
## Routen überlappen sich die Straßen nicht.
func test_route_styles_terminals_and_non_overlapping_roads() -> void:
	var seen_styles := {}
	for level_id in HothLevels.ids():
		_start_level(level_id)
		var def := HothLevels.get_level(level_id)
		var order: Array = def.get("route_order", [])
		var multi := order.size() > 1
		var styles := {}
		var starts_kinds := {}
		var end_kinds := {}
		var goals: Array[Vector2] = []
		var centerlines := {}
		var halves := {}
		var terminal_root := _game.map.get_node_or_null("RouteTerminals")
		check_not_null(terminal_root, "%s: RouteTerminals vorhanden" % level_id)
		if level_id == "echo_base":
			check_not_null(_game.map.get_node_or_null("GlacierGate"), "Level 1: Gletschertor am Start")
			check_not_null(_game.map.get_node_or_null("HangarGate"), "Level 1: Hangartor am Ende")
			check_eq(terminal_root.get_child_count(), 0, "Level 1: bestehende Tore statt Ersatzportale")
		for route_id in order:
			var rid := str(route_id)
			var route: Dictionary = (def["routes"] as Dictionary).get(rid, {})
			var wps: Array = route.get("waypoints", [])
			var half_wps: Array[Vector2] = []
			for raw_wp in wps:
				var wp: Vector3 = raw_wp
				half_wps.append(Vector2(wp.x, wp.z))
			var style_key := str(route.get("road_style", ""))
			check(RouteStyleData.STYLES.has(style_key), "%s/%s: Straßenstil existiert (%s)" % [level_id, rid, style_key])
			check(not seen_styles.has(style_key), "%s/%s: weltweit eigener Straßenstil (%s)" % [level_id, rid, style_key])
			seen_styles[style_key] = true
			check(not styles.has(style_key), "%s/%s: Stil im Level eindeutig" % [level_id, rid])
			styles[style_key] = true
			var start_kind := str(route.get("start_kind", ""))
			var end_kind := str(route.get("end_kind", ""))
			check(start_kind != "" and end_kind != "", "%s/%s: Start- und Endtyp benannt" % [level_id, rid])
			check(not starts_kinds.has(start_kind), "%s/%s: eigener Starttyp (%s)" % [level_id, rid, start_kind])
			starts_kinds[start_kind] = true
			check(not end_kinds.has(end_kind), "%s/%s: eigener Endtyp (%s)" % [level_id, rid, end_kind])
			end_kinds[end_kind] = true
			var style := RouteStyleData.get_style(style_key)
			var half := float(style.get("half_width", 0.86))
			halves[rid] = half
			var centerline := _game.map.route_centerline_2d(rid)
			centerlines[rid] = centerline
			goals.append(centerline[centerline.size() - 1])
			# Fahrbahn-Mesh reicht in die Portale hinein.
			var visual_root := _game.map.get_node_or_null("PathVisual" if rid == "main" else ("RouteVisuals/Route" + rid.capitalize()))
			check_not_null(visual_root, "%s/%s: Straßenvisual vorhanden" % [level_id, rid])
			var road := visual_root.get_node_or_null("IceRoad") as MeshInstance3D
			check_not_null(road, "%s/%s: IceRoad vorhanden" % [level_id, rid])
			var road_mat := road.material_override as ShaderMaterial
			check_not_null(road_mat, "%s/%s: Straßen-Shader vorhanden" % [level_id, rid])
			check_almost_eq(float(road_mat.get_shader_parameter("road_width")), half * 2.0, 0.02, "%s/%s: Straßenbreite folgt dem Stil" % [level_id, rid])
			var ext := RouteRoadBuilder.styled_points(_game.map, rid)
			check(ext.size() >= half_wps.size() + 2, "%s/%s: Anschlussstücke an beiden Enden" % [level_id, rid])
			var road_aabb := road.mesh.get_aabb().grow(0.20)
			if level_id == "echo_base":
				check(road_aabb.has_point(Vector3(half_wps[0].x, 0.04, half_wps[0].y)), "%s/%s: Fahrbahn beginnt am Gletschertor" % [level_id, rid])
				check(road_aabb.has_point(Vector3(half_wps[half_wps.size() - 1].x, 0.04, half_wps[half_wps.size() - 1].y)), "%s/%s: Fahrbahn endet am Hangartor" % [level_id, rid])
				check_not_null(visual_root.get_node_or_null("StartRoad"), "%s/%s: Startanschluss vorhanden" % [level_id, rid])
				check_not_null(visual_root.get_node_or_null("ApronRoad"), "%s/%s: Endanschluss vorhanden" % [level_id, rid])
				continue
			check(road_aabb.has_point(Vector3(ext[0].x, 0.04, ext[0].y)), "%s/%s: Fahrbahn beginnt im Startportal" % [level_id, rid])
			check(road_aabb.has_point(Vector3(ext[ext.size() - 1].x, 0.04, ext[ext.size() - 1].y)), "%s/%s: Fahrbahn endet im Zielportal" % [level_id, rid])
			# Eigene Portale für Start und Ende, ausgerichtet und mit Meshes bestückt.
			for role in ["Start", "End"]:
				var node_name := "%sTerminal_%s" % [role, rid]
				var terminal := terminal_root.get_node_or_null(node_name) as Node3D
				check_not_null(terminal, "%s/%s: %s vorhanden" % [level_id, rid, node_name])
				if terminal == null:
					continue
				var wp: Vector3 = wps[0] if role == "Start" else wps[wps.size() - 1]
				check(Vector2(terminal.position.x, terminal.position.z).distance_to(Vector2(wp.x, wp.z)) < 0.01, "%s/%s: %s sitzt auf dem Wegpunkt" % [level_id, rid, node_name])
				var expected_kind := start_kind if role == "Start" else end_kind
				check_eq(str(terminal.get_meta("terminal_kind", "")), expected_kind, "%s/%s: %s hat den Routentyp" % [level_id, rid, node_name])
				check_eq(str(terminal.get_meta("terminal_role", "")), role.to_lower(), "%s/%s: %s Rolle" % [level_id, rid, node_name])
				var dir: Vector2
				if role == "Start":
					dir = (half_wps[1] - half_wps[0]).normalized()
				else:
					dir = (half_wps[half_wps.size() - 1] - half_wps[half_wps.size() - 2]).normalized()
				var local_z := Vector2(terminal.basis.z.x, terminal.basis.z.z).normalized()
				check(local_z.dot(dir) > 0.98, "%s/%s: %s zeigt zur Fahrbahn" % [level_id, rid, node_name])
				var mesh_count := 0
				for child in terminal.get_children():
					if child is MeshInstance3D and (child as MeshInstance3D).mesh != null:
						mesh_count += 1
				check(mesh_count >= 2, "%s/%s: %s besitzt eigene Portal-Meshes (%d)" % [level_id, rid, node_name, mesh_count])
		if multi:
			for i in goals.size():
				for j in range(i + 1, goals.size()):
					check(goals[i].distance_to(goals[j]) >= 1.8, "%s: Routen %d/%d enden an getrennten Toren" % [level_id, i, j])
			for i in order.size():
				for j in range(i + 1, order.size()):
					var a: String = str(order[i])
					var b: String = str(order[j])
					var min_dist := 999.0
					var ca: Array = centerlines[a]
					var cb: Array = centerlines[b]
					for pa in ca:
						for pb in cb:
							min_dist = minf(min_dist, (pa as Vector2).distance_to(pb))
					var required := float(halves[a]) + float(halves[b]) + 0.40
					check(min_dist >= required, "%s: Straßen %s/%s überlappen nicht (%.2f m >= %.2f m)" % [level_id, a, b, min_dist, required])
	check_eq(seen_styles.size(), 14, "alle 14 Routen besitzen unterschiedliche Straßenstile")


## Start-/Endbauwerke sind je Route eigenstaendig; Level 2-6 nutzen eigene Basisanlagen
## statt der Echo Base, und entlang der Fahrbahnen stehen keine Laternen/Pfosten.
func test_level_specific_landmarks_and_base_sites() -> void:
	var seen_families := {}
	var seen_base_styles := {}
	for level_id in HothLevels.ids():
		_start_level(level_id)
		var map := _game.map
		check_not_null(map.get_echo_base(), "%s: Basisobjekt vorhanden" % level_id)
		if level_id == "echo_base":
			check(map.echo_base.visible, "echo_base: klassische Echo Base sichtbar")
			check(map.get_node_or_null("BaseSite") == null, "echo_base: keine zusaetzliche Basisanlage")
		else:
			check(not map.echo_base.visible, "%s: klassische Echo Base ausgeblendet" % level_id)
			var site := map.get_node_or_null("BaseSite") as Node3D
			check_not_null(site, "%s: eigene Basisanlage vorhanden" % level_id)
			if site != null:
				check_eq(str(site.get_meta("base_site_style", "")), level_id, "%s: eigene Basisbauart" % level_id)
				seen_base_styles[level_id] = true
				check(site.position.distance_to(map.echo_base.position) < 0.01, "%s: Basisanlage an der Basisposition" % level_id)
				var base_meshes := 0
				for child in site.get_children():
					if child is MeshInstance3D and (child as MeshInstance3D).mesh != null:
						base_meshes += 1
				check(base_meshes >= 4, "%s: Basisanlage besitzt mehrere Bauteile (%d)" % [level_id, base_meshes])
		var terminals := map.get_node_or_null("RouteTerminals")
		var terminal_count := 0
		if terminals != null:
			for child in terminals.get_children():
				var terminal := child as Node3D
				if terminal == null:
					continue
				terminal_count += 1
				var fam := str(terminal.get_meta("landmark_family", ""))
				check(fam != "", "%s/%s: eigene Landmark-Familie benannt" % [level_id, terminal.name])
				check(not seen_families.has(fam), "%s/%s: Landmark-Familie weltweit eindeutig (%s)" % [level_id, terminal.name, fam])
				seen_families[fam] = true
				check(terminal.get_node_or_null("TermRock") != null or terminal.get_node_or_null("TermMetal") != null, "%s/%s: Bauwerk besitzt eigene Meshes" % [level_id, terminal.name])
		if level_id != "echo_base":
			var expected_terminals := (map.get_level_def().get("route_order", []) as Array).size() * 2
			check_eq(terminal_count, expected_terminals, "%s: Start- und Endbauwerk je Route" % level_id)
		# Nirgends stehen Laternen oder Leuchtpfosten direkt an der Strecke.
		for rid_raw in map.get_level_def().get("route_order", []):
			var rid := str(rid_raw)
			var visual_root: Node = map.get_node_or_null("PathVisual" if rid == "main" else ("RouteVisuals/Route" + rid.capitalize()))
			if visual_root == null:
				continue
			for banned in ["RoutePosts", "RoutePostLights", "GuidePosts", "GuidePostLights", "RouteEntryBeacon", "RouteGoalBeacon"]:
				check(visual_root.get_node_or_null(banned) == null, "%s/%s: kein %s an der Strecke" % [level_id, rid, banned])
			var marks := visual_root.get_node_or_null("RoadMarkings" if rid == "main" else "RouteMarkings")
			check_not_null(marks, "%s/%s: ueberarbeitete Fahrbahnmarkierungen vorhanden" % [level_id, rid])
			var route_vis := map.route_visuals
			if route_vis != null:
				var ind: Node = route_vis._alert_indicator_nodes.get(rid, null)
				check(ind != null and ind.get_node_or_null("ThreatChevrons") != null, "%s/%s: ueberarbeitete Bedrohungspfeile vorhanden" % [level_id, rid])
	check_eq(seen_base_styles.size(), 5, "fuenf eigene Basisanlagen fuer Level 2-6")
	check_eq(seen_families.size(), 26, "26 eigene Start-/Endbauwerke fuer Level 2-6")
