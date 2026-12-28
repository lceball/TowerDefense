extends TestCase
## Tests des Kampfsystems (Teilschritt 4.3): Schadensformel mit Panzerung und Ionenbonus,
## Verlangsamung, Flächenschaden, alle drei Projektiltypen, Treffererkennung, Todeseffekte,
## einmalige Belohnung, Boss-Durchbruch und gepoolte Effekte.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const ENEMY_SCENE := preload("res://scenes/enemies/enemy_basic.tscn")
const TOWER_SCENE := preload("res://scenes/towers/tower_basic.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectiles/projectile_basic.tscn")
const TEST_SETTINGS_PATH := "user://test_combat_system_settings.cfg"

var _path: Path3D
var _game: Game = null
var _extra: Array[Node] = []


func before_each() -> void:
	_path = Path3D.new()
	var curve := Curve3D.new()
	curve.add_point(Vector3(0, 0, 0))
	curve.add_point(Vector3(0, 0, 40))
	_path.curve = curve
	root.add_child(_path)


func after_each() -> void:
	for node in _extra:
		if is_instance_valid(node):
			if node.get_parent() != null:
				node.get_parent().remove_child(node)
			node.free()
	_extra.clear()
	root.remove_child(_path)
	_path.free()
	if _game != null:
		root.remove_child(_game)
		_game.free()
		_game = null
		GameSettings.release_actions()
		OS.set_environment("EB_SETTINGS_PATH", "")
		if FileAccess.file_exists(TEST_SETTINGS_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	Engine.time_scale = 1.0


func _start_game() -> void:
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)
	_game.settings.data["graphics"]["display_mode"] = "window"
	_game.start_new_game()
	_game.main_menu.close_instant()
	_game.camera.complete_transition()


func _make_enemy(type: String, progress: float = 5.0, variant: int = 0) -> Enemy:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	_path.add_child(enemy)
	enemy.configure(type, variant)
	enemy.set_physics_process(false)
	enemy.activate()
	enemy.progress = progress
	return enemy


func _make_pool(initial: int = 4) -> ProjectilePool:
	var pool := ProjectilePool.new()
	pool.projectile_scene = PROJECTILE_SCENE
	pool.initial_size = initial
	pool.projectile_speed = 20.0
	root.add_child(pool)
	_extra.append(pool)
	return pool


func _advance_projectile(projectile: Projectile, max_frames: int = 600) -> void:
	for i in max_frames:
		if not projectile.is_active():
			return
		projectile.advance(1.0 / 60.0)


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


func _finish_all_enemies() -> void:
	for enemy in _pool_enemies():
		if enemy.is_dying():
			enemy.advance(2.0)


## Bogenlänge (Fortschritt) auf dem Kartenpfad, die dem Punkt (x, z) am nächsten liegt.
## So bleiben die Tests unabhängig von der genauen Kurvenlänge der Karte.
func _map_progress_at(x: float, z: float) -> float:
	var curve := _game.map.path.curve
	var length := curve.get_baked_length()
	var best := 0.0
	var best_dist := INF
	for i in 401:
		var t := length * float(i) / 400.0
		var p := curve.sample_baked(t, true)
		var d := Vector2(p.x - x, p.z - z).length()
		if d < best_dist:
			best_dist = d
			best = t
	return best


func _visible_reward_texts() -> Array[String]:
	var texts: Array[String] = []
	for text in _all_visible_texts():
		if text.begins_with("+"):
			texts.append(text)
	return texts


func _all_visible_texts() -> Array[String]:
	var texts: Array[String] = []
	var fx := _game.get_combat_fx()
	for i in CombatFX.TEXT_POOL_SIZE:
		var label := fx.get_text_at(i)
		if label != null and label.visible:
			texts.append(label.text)
	return texts


# --- Schadensformel, Panzerung, Ionenbonus --------------------------------------

func test_hit_damage_original_formula_with_ion_bonus_and_armor() -> void:
	# Blaster (9 / 13,5 / 20,25) gegen Panzerung 0 / 3 / 6.
	check_almost_eq(GameData.hit_damage(9.0, 0.0), 9.0)
	check_almost_eq(GameData.hit_damage(9.0, 3.0), 6.0)
	check_almost_eq(GameData.hit_damage(9.0, 6.0), 3.0)
	check_almost_eq(GameData.hit_damage(13.5, 3.0), 10.5)
	check_almost_eq(GameData.hit_damage(20.25, 6.0), 14.25)
	# Artillerie (36) gegen Panzerung.
	check_almost_eq(GameData.hit_damage(36.0, 0.0), 36.0)
	check_almost_eq(GameData.hit_damage(36.0, 3.0), 33.0)
	check_almost_eq(GameData.hit_damage(36.0, 6.0), 30.0)
	# Ionenbonus (Original: Schaden * Bonus, danach Panzerung): 8*2, 12*3, 18*4,5.
	check_almost_eq(GameData.hit_damage(8.0, 0.0, 2.0), 16.0)
	check_almost_eq(GameData.hit_damage(8.0, 3.0, 2.0), 13.0)
	check_almost_eq(GameData.hit_damage(8.0, 6.0, 2.0), 10.0)
	check_almost_eq(GameData.hit_damage(12.0, 6.0, 3.0), 30.0)
	check_almost_eq(GameData.hit_damage(18.0, 6.0, 4.5), 75.0)
	# Nie negativ oder null: mindestens 1 Schaden.
	check_almost_eq(GameData.hit_damage(2.0, 6.0), 1.0)
	check_almost_eq(GameData.hit_damage(0.25, 100.0), 1.0)
	check(GameData.hit_damage(0.0, 0.0) >= 1.0)
	check(GameData.hit_damage(8.0, 6.0) > 0.0)
	# Bonus 0 bedeutet keinen Multiplikator.
	check_almost_eq(GameData.hit_damage(8.0, 3.0, 0.0), 5.0)
	check_almost_eq(GameData.hit_damage(9.0, 3.0), GameData.damage_after_armor(9.0, 3.0))


func test_ion_bonus_comes_from_base_and_skill_tree() -> void:
	# Basiswert bleibt für jede Stufe gleich (keine Credit-Ausbaustufen mehr).
	for lvl in [1, 2, 3, 9]:
		check_almost_eq(float(GameData.tower_stats("clone_heavy", lvl)["ion_bonus"]), 2.0)
	check_almost_eq(float(GameData.tower_stats("clone_trooper", 1)["ion_bonus"]), 0.0)
	check_almost_eq(float(GameData.tower_stats("ahsoka", 1)["ion_bonus"]), 0.0)
	check_almost_eq(float(GameData.tower_stats("anakin", 1)["ion_bonus"]), 0.0)
	# Ionenspezialisierung kommt aus dem Skill Tree des 212th: b1 +12 %, b2 +10 %, b3 +8 %.
	var tower := TOWER_SCENE.instantiate() as Tower
	tower.configure("clone_heavy")
	root.add_child(tower)
	tower.set_physics_process(false)
	_extra.append(tower)
	check_almost_eq(float(tower.stats["ion_bonus"]), 2.0)
	tower.add_xp(100000.0)
	check(tower.unlock_skill("ct212_b1"))
	check_almost_eq(float(tower.stats["ion_bonus"]), 2.0 * 1.12, 0.0001, "Aufgeladener Schuss: +12 % Ionenbonus")
	check(tower.unlock_skill("ct212_b2"))
	check(tower.unlock_skill("ct212_b3"))
	check_almost_eq(float(tower.stats["ion_bonus"]), 2.0 * 1.30, 0.0001, "Ionensturm-Kette: ×1,30 – jeder Effekt genau einmal")


func test_blaster_projectile_applies_armor_and_damages_once() -> void:
	var pool := _make_pool()
	var trooper := _make_enemy("stormtrooper")
	var walker := _make_enemy("atSt")
	var boss := _make_enemy("atAt")
	var t_hp := trooper.health
	var w_hp := walker.health
	var b_hp := boss.health
	var p1 := pool.fire_typed(Vector3(0, 1, 0), trooper, 9.0, {"kind": "blaster", "speed": 20.0})
	_advance_projectile(p1)
	check_almost_eq(trooper.health, t_hp - 9.0, 0.001, "Panzerung 0: voller Schaden")
	var p2 := pool.fire_typed(Vector3(0, 1, 0), walker, 9.0, {"kind": "blaster", "speed": 20.0})
	_advance_projectile(p2)
	check_almost_eq(walker.health, w_hp - 6.0, 0.001, "AT-ST: 9 - 3 Panzerung")
	var p3 := pool.fire_typed(Vector3(0, 1, 0), boss, 9.0, {"kind": "blaster", "speed": 20.0})
	_advance_projectile(p3)
	check_almost_eq(boss.health, b_hp - 3.0, 0.001, "AT-AT: 9 - 6 Panzerung")
	check(not p3.is_active())
	p3.advance(1.0)
	p3.advance(1.0)
	check_almost_eq(boss.health, b_hp - 3.0, 0.001, "kein doppelter Schaden nach dem Einschlag")
	check_eq(pool.active_count(), 0)


func test_ion_projectile_multiplies_damage_slows_and_flashes() -> void:
	var pool := _make_pool()
	var boss := _make_enemy("atAt")
	var fx := CombatFX.new()
	root.add_child(fx)
	_extra.append(fx)
	pool.projectile_hit.connect(func(_p: Projectile, _t: Enemy, _d: float) -> void:
		fx.play_hit(Vector3(0, 2, 5), true, 1.3)
	)
	var hp_before := boss.health
	var shot := pool.fire_typed(Vector3(0, 1, 0), boss, 8.0, {
		"kind": "ion", "speed": 20.0, "level": 1, "ion_bonus": 2.0, "slow": 0.55, "slow_duration": 2.0,
	})
	check_eq(shot.get_kind(), "ion")
	_advance_projectile(shot)
	check_almost_eq(boss.health, hp_before - 10.0, 0.001, "Ion Stufe 1: 8 * 2 - 6 Panzerung = 10")
	check(boss.is_slowed(), "Ionentrffer verlangsamt auch den Boss (Original ohne Widerstand)")
	check_almost_eq(boss.get_slow_factor(), 0.55, 0.001)
	check_almost_eq(boss.get_slow_time_left(), 2.0, 0.001)
	check_eq(fx.hits_played, 1)
	check(fx.get_last_hit().is_ion_hit(), "Ionentrffer erzeugt cyanfarbenen Effekt")
	fx.advance(0.3)
	check_eq(fx.active_hit_count(), 0)

	var hp2 := boss.health
	var shot2 := pool.fire_typed(Vector3(0, 1, 0), boss, 12.0, {
		"kind": "ion", "speed": 20.0, "level": 2, "ion_bonus": 3.0, "slow": 0.49, "slow_duration": 2.3,
	})
	_advance_projectile(shot2)
	check_almost_eq(boss.health, hp2 - 30.0, 0.001, "Ion Stufe 2: 12 * 3 - 6 = 30")
	check_almost_eq(boss.get_slow_factor(), 0.49, 0.001, "stärkere Verlangsamung ersetzt die alte")
	check_almost_eq(boss.get_slow_time_left(), 2.3, 0.001)


# --- Verlangsamung --------------------------------------------------------------

func test_slow_reduces_speed_for_duration_and_never_stacks() -> void:
	var enemy := _make_enemy("stormtrooper", 0.0)
	var vis := enemy.get_visual()
	check(not enemy.is_slowed())
	check(not vis.is_slow_effect_visible(), "ohne Verlangsamung kein Eisring")
	check_almost_eq(enemy.get_current_speed(), 1.725, 0.0001)

	enemy.apply_slow(0.55, 2.0)
	check(enemy.is_slowed())
	check_almost_eq(enemy.get_current_speed(), 1.725 * 0.55, 0.0001)
	enemy.advance(1.0 / 60.0)
	check(vis.is_slow_effect_visible(), "verlangsamter Gegner zeigt den Eisring")
	check(vis.get_solid_emission_energy() > 0.035, "verlangsamter Gegner glüht eisig")
	var ring := vis.get_slow_ring()
	check_not_null(ring)
	check(ring != null and ring.visible)
	var p0 := enemy.progress

	# Zweiter Treffer frischt nur die Dauer auf und stapelt nicht.
	enemy.apply_slow(0.55, 2.0)
	check_almost_eq(enemy.get_slow_time_left(), 2.0, 0.001)
	enemy.advance(1.0)
	check_almost_eq(enemy.progress - p0, 1.725 * 0.55, 0.005, "eine Sekunde langsam gelaufen")
	check_almost_eq(enemy.get_slow_time_left(), 1.0, 0.005)
	check_almost_eq(enemy.get_slow_factor(), 0.55, 0.0001)

	enemy.advance(1.0)
	check_almost_eq(enemy.progress - p0, 1.725 * 0.55 * 2.0, 0.01)
	check(not enemy.is_slowed(), "nach Ablauf der Dauer wieder normal")
	check_almost_eq(enemy.get_slow_factor(), 1.0, 0.001)
	check_almost_eq(enemy.get_slow_time_left(), 0.0, 0.001)
	check(not vis.is_slow_effect_visible(), "Eisring verschwindet am Ende")
	check_almost_eq(vis.get_solid_emission_energy(), 0.0, 0.001)
	var p1 := enemy.progress
	enemy.advance(1.0)
	check_almost_eq(enemy.progress - p1, 1.725, 0.001, "danach wieder volle Geschwindigkeit")
	check(not enemy.is_slowed())


func test_slow_visual_starts_hidden_and_hides_on_death() -> void:
	var trooper := _make_enemy("stormtrooper")
	var walker := _make_enemy("atSt")
	var boss := _make_enemy("atAt")
	for enemy in [trooper, walker, boss]:
		enemy.advance(0.05)
		check(not enemy.get_visual().is_slow_effect_visible(), "%s ohne Verlangsamung ohne Ring" % enemy.get_type())
		check_almost_eq(enemy.get_visual().get_solid_emission_energy(), 0.0, 0.001)
		enemy.apply_slow(0.43, 2.6)
		enemy.advance(0.05)
		check(enemy.get_visual().is_slow_effect_visible(), "%s verlangsamt mit Eisring" % enemy.get_type())
		check(enemy.get_visual().get_solid_emission_energy() > 0.04)
		check_almost_eq(enemy.get_slow_factor(), 0.43, 0.001)
	trooper.take_damage(100000.0)
	check(trooper.is_dying())
	check(not trooper.get_visual().is_slow_effect_visible(), "im Tod kein Verlangsamungseffekt mehr")


func test_slow_does_not_apply_to_dying_enemy() -> void:
	var enemy := _make_enemy("atSt")
	enemy.take_damage(100000.0)
	check(enemy.is_dying())
	enemy.apply_slow(0.55, 2.0)
	check(not enemy.is_slowed())
	enemy.advance(0.1)
	check_almost_eq(enemy.get_slow_time_left(), 0.0, 0.001)


# --- Lichtschwertwurf und Flächenschaden ---------------------------------------

func test_sabre_aim_predicts_movement_slow_and_path_end() -> void:
	var trooper := _make_enemy("stormtrooper", 10.0)
	var speed := float(GameData.tower_stats("ahsoka", 2)["projectile_speed"])
	var aim := Combat.artillery_aim(Vector3.ZERO, trooper, speed)
	var expected_travel := maxf(0.1, 10.0 / speed)
	check_almost_eq(float(aim["travel_time"]), expected_travel, 0.001)
	check_almost_eq(float(aim["lead"]), 1.725 * expected_travel, 0.001)
	check_almost_eq((aim["land_pos"] as Vector3).z, 10.0 + 1.725 * expected_travel, 0.01)
	check_almost_eq((aim["land_pos"] as Vector3).x, 0.0, 0.001)

	trooper.apply_slow(0.55, 5.0)
	var slowed := Combat.artillery_aim(Vector3.ZERO, trooper, speed)
	check_almost_eq(float(slowed["lead"]), 1.725 * 0.55 * expected_travel, 0.001, "Verlangsamung zählt für die Vorhersage")

	var almost_end := _make_enemy("stormtrooper", 39.5)
	var capped := Combat.artillery_aim(Vector3.ZERO, almost_end, speed)
	check_almost_eq(float(capped["lead"]), 0.5, 0.001, "Vorhersage endet am Pfadende")
	check_almost_eq((capped["land_pos"] as Vector3).z, 40.0, 0.01)

	# Sehr kurze Entfernung: Mindestflugzeit 0,1 s laut Original.
	var near := _make_enemy("stormtrooper", 0.0)
	var point_blank := Combat.artillery_aim(Vector3(0, 0, 0.4), near, speed)
	check_almost_eq(float(point_blank["travel_time"]), 0.1, 0.0001)
	check_almost_eq((point_blank["land_pos"] as Vector3).z, 1.725 * 0.1, 0.01, "Landepunkt liegt auf dem Pfad bei Fortschritt + Vorhalt")


func test_sabre_projectile_flies_arc_and_explodes_at_aim_point() -> void:
	var pool := _make_pool()
	var target := _make_enemy("stormtrooper", 12.0)
	var exploded_positions: Array[Vector3] = []
	pool.projectile_exploded.connect(func(_p: Projectile, pos: Vector3) -> void: exploded_positions.append(pos))
	var land := Vector3(1.5, 0.0, 15.0)
	var sabre := pool.fire_typed(Vector3(0, 1.0, 0), target, 39.0, {
		"kind": "sabre", "speed": 11.25, "level": 2, "splash": 1.575, "land_pos": land, "travel_time": 0.6,
		"armor_pierce": 0.6, "sabre_color": Color(0.72, 1.0, 0.40),
	})
	check(sabre.is_sabre())
	check_null(sabre.get_target(), "Lichtschwertwurf fliegt auf den Zielpunkt, nicht auf den Gegner")
	check_almost_eq(sabre.get_splash(), 1.575, 0.001)
	check_almost_eq(sabre.get_armor_pierce(), 0.6, 0.001)
	check_eq(sabre.get_sabre_color(), Color(0.72, 1.0, 0.40))
	check(sabre.get_node_or_null("TargetMarker") != null, "Zielmarkierung vorhanden")
	check(sabre.get_node_or_null("SabreThrow") != null, "geworfenes Lichtschwert hat ein Modell")
	var samples := [0.15, 0.15]
	for dt in samples:
		sabre.advance(dt)
		check(sabre.is_active())
		check(sabre.global_position.y > 1.0, "Lichtschwert steigt auf der Bogenbahn")
	var mid := sabre.global_position
	check(mid.y > 1.4, "Scheitelpunkt liegt über dem Boden")
	check_eq(exploded_positions.size(), 0)
	_advance_projectile(sabre)
	check_eq(exploded_positions.size(), 1, "Einschlag genau einmal")
	check_almost_eq(exploded_positions[0].distance_to(land), 0.0, 0.001)
	check(not sabre.is_active())
	check_eq(pool.active_count(), 0)
	sabre.advance(1.0)
	check_eq(exploded_positions.size(), 1)


func test_sabre_splash_hits_all_living_enemies_in_radius_once() -> void:
	_start_game()
	var fx := _game.get_combat_fx()
	var center := Vector3(-15.0, 0.0, -8.2)
	var near_a := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0, 0)
	var near_b := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0, 0)
	var near_c := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0, 0)
	var outside := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0, 0)
	for enemy in [near_a, near_b, near_c, outside]:
		enemy.set_physics_process(false)
	var center_p := _map_progress_at(-15.0, -8.2)
	var positions := [[near_a, center_p - 1.0], [near_b, center_p], [near_c, center_p + 1.0], [outside, center_p + 3.5]]
	for entry in positions:
		var enemy: Enemy = entry[0]
		enemy.progress = float(entry[1])
		enemy.max_health = 100.0
		enemy.health = 100.0
	# Explosionszentrum (−15,0 | −8,2) auf dem geraden Weststück: Abstand near_a/b/c = 1,0 / 0,0 / 1,0 m;
	# outside liegt bei +3,5 m Bogenlänge (ca. 3,4 m Luftlinie hinter der Kurve) > 2,25 m.
	var candidates := _game.get_active_enemies()
	check_eq(candidates.size(), 4)
	var in_radius := Combat.splash_targets(candidates, center, 2.25)
	check_eq(in_radius.size(), 3, "genau die drei Gegner im Radius")
	check(not in_radius.has(outside), "Gegner außerhalb des Radius bleibt ungeschädigt")
	check_eq(Combat.splash_targets(candidates, center, 2.25), in_radius, "keine Duplikate")
	check_eq(Combat.splash_targets([], center, 2.25).size(), 0)

	var credits_before := _game.economy.resources
	var tower := TOWER_SCENE.instantiate() as Tower
	tower.configure("ahsoka")
	root.add_child(tower)
	tower.set_physics_process(false)
	_extra.append(tower)
	var shell := _game.projectile_pool.fire_typed(Vector3(0, 1.0, 0), near_b, 39.0, {
		"kind": "sabre", "speed": 11.25, "level": 2, "splash": 1.575, "land_pos": center, "travel_time": 0.3, "tower": tower,
		"sabre_color": Color(0.72, 1.0, 0.40),
	})
	check_not_null(shell)
	_advance_projectile(shell)
	check(near_a.is_alive(), "39 Schaden gegen 100 LP: Gegner lebt noch")
	check_almost_eq(near_a.health, 61.0, 0.001)
	check_almost_eq(near_b.health, 61.0, 0.001)
	check_almost_eq(near_c.health, 61.0, 0.001)
	check_almost_eq(outside.health, 100.0, 0.001, "außerhalb des Radius kein Schaden")
	check_eq(fx.explosions_played, 1, "ein Lichtschwert-Einschlag")
	var last := fx.get_last_explosion()
	check_not_null(last)
	check_eq(last.get_kind(), "sabre")
	check_almost_eq(last.get_radius(), 1.575, 0.001)
	check_almost_eq(last.get_color().r, 0.72, 0.01)
	check_almost_eq(last.get_color().g, 1.0, 0.01)
	check_eq(fx.scorches_played, 0, "Lichtschwert hinterlässt keinen Brandfleck")
	check_eq(fx.active_scorch_count(), 0)
	check_eq(credits_before, _game.economy.resources, "keine Belohnung ohne Abschuss")
	check_eq(tower.kills, 0)
	# Keine zweite Anwendung desselben Einschlags.
	shell.advance(1.0)
	check_almost_eq(near_b.health, 61.0, 0.001)


func test_sabre_splash_kills_respect_armor_and_reward_once() -> void:
	_start_game()
	var fx := _game.get_combat_fx()
	var center := Vector3(-15.0, 0.0, -8.2)
	var trooper := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0, 0)
	var walker := _game.spawn_enemy("atSt", 1, 1.0, 1.0, 0)
	var boss := _game.spawn_enemy("atAt", 1, 1.0, 1.0, 0)
	for enemy in [trooper, walker, boss]:
		enemy.set_physics_process(false)
	var center_p := _map_progress_at(-15.0, -8.2)
	trooper.progress = center_p - 1.0
	walker.progress = center_p + 0.2
	boss.progress = center_p + 1.0
	# AT-AT-Bossleiste ist aktiv; AT-ST hat 150 LP, Boss 3600 LP.
	walker.max_health = 150.0
	walker.health = 150.0
	var credits_before := _game.economy.resources
	var tower := TOWER_SCENE.instantiate() as Tower
	tower.configure("ahsoka")
	root.add_child(tower)
	tower.set_physics_process(false)
	_extra.append(tower)
	var shell := _game.projectile_pool.fire_typed(Vector3(0, 1.0, 0), trooper, 39.0, {
		"kind": "sabre", "speed": 11.25, "level": 2, "splash": 1.575, "land_pos": center, "travel_time": 0.2, "tower": tower,
		"armor_pierce": 0.6,
	})
	_advance_projectile(shell)
	check(not trooper.is_alive(), "Sturmtruppler (34 LP) stirbt durch 39 Schaden")
	check_almost_eq(walker.health, 150.0 - 37.8, 0.001, "AT-ST: Panzerung 3 * 0,4 = 1,2; 39 - 1,2 = 37,8")
	check_almost_eq(boss.health, 3600.0 - 36.6, 0.001, "AT-AT: Panzerung 6 * 0,4 = 2,4; 39 - 2,4 = 36,6")
	check_eq(tower.kills, 1, "Abschuss wird dem Jedi-Turm gutgeschrieben")
	check_eq(_game.economy.resources, credits_before + 12, "Belohnung genau einmal")
	check_eq(fx.deaths_played, 1)
	check_eq(fx.get_death_kinds_played(), ["trooper"] as Array[String])
	check_eq(_visible_reward_texts(), ["+12"] as Array[String])
	var all_texts := _all_visible_texts()
	check_eq(all_texts.size(), 4, "drei Schadenszahlen plus eine Belohnung")
	check(all_texts.has("34!") and all_texts.has("38!") and all_texts.has("37!"), "Schadenszahlen zeigen den tatsächlichen LP-Verlust (Sturmtruppler 34 LP, kein Überkill): %s" % str(all_texts))
	# Der sterbende Truppler bleibt im Radius, darf aber keinen Schaden oder Ruhm mehr erhalten.
	check(trooper.is_dying())
	var credits_after := _game.economy.resources
	var shell2 := _game.projectile_pool.fire_typed(Vector3(0, 1.0, 0), walker, 39.0, {
		"kind": "sabre", "speed": 11.25, "level": 2, "splash": 1.575, "land_pos": center, "travel_time": 0.2, "tower": tower,
		"armor_pierce": 0.6,
	})
	_advance_projectile(shell2)
	check_almost_eq(walker.health, 112.2 - 37.8, 0.001)
	check_almost_eq(boss.health, 3563.4 - 36.6, 0.001)
	check_eq(trooper.health, 0.0)
	check_eq(fx.deaths_played, 1, "sterbender Gegner löst keinen zweiten Tod aus")
	check_eq(_game.economy.resources, credits_after, "keine zweite Belohnung für den sterbenden Truppler")


func test_sabre_splash_radius_grows_with_skill_tree_in_game() -> void:
	_start_game()
	var fx := _game.get_combat_fx()
	var center := Vector3(-15.0, 0.0, -8.2)
	var inner := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0, 0)
	var borderline := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0, 0)
	inner.set_physics_process(false)
	borderline.set_physics_process(false)
	var center_p := _map_progress_at(-15.0, -8.2)
	inner.progress = center_p + 0.5          # 0,5 m vom Zentrum
	borderline.progress = center_p + 1.65    # Basis (1,575 m) verfehlt, Gebündelter Wurf (1,89 m) trifft
	inner.max_health = 200.0
	inner.health = 200.0
	borderline.max_health = 200.0
	borderline.health = 200.0
	# Der Basiswurfradius reicht nicht an den Grenzgegner heran.
	var base_splash := float(GameData.tower_stats("ahsoka", 1)["throw_splash"])
	check(base_splash < 1.65, "Basisradius 1,575 m verfehlt den Grenzgegner")
	var first := _game.projectile_pool.fire_typed(Vector3(0, 1.0, 0), inner, 81.0, {
		"kind": "sabre", "speed": 11.25, "level": 1, "splash": base_splash, "land_pos": center, "travel_time": 0.2,
		"armor_pierce": 0.6,
	})
	_advance_projectile(first)
	check_almost_eq(inner.health, 200.0 - 81.0, 0.001)
	check_almost_eq(borderline.health, 200.0, 0.001, "außerhalb des Basisradius kein Schaden")
	# Skill Tree: Lichtschwertwurf + Gebündelter Wurf (+20 % Wurfradius) an einer echten Einheit.
	_game.economy.earn(430)
	check(_game.place_tower_at(Vector2(-15.0, 2.0), "ahsoka"))
	var tower := _game.towers_root.get_child(_game.towers_root.get_child_count() - 1) as Tower
	tower.add_xp(100000.0)
	check(tower.unlock_skill("ahsoka_b1"))
	check(tower.unlock_skill("ahsoka_b2"))
	var splash_b2 := float(tower.stats["splash"])
	check(splash_b2 > 1.65, "Gebündelter Wurf: Radius 42 * 1,20 px")
	check(splash_b2 < 1.9)
	check_almost_eq(splash_b2, float(GameData.tower_stats("ahsoka", 1)["throw_splash"]) * 1.20, 0.0001, "Flächenbonus genau einmal angewendet")
	var shell := _game.projectile_pool.fire_typed(Vector3(0, 1.0, 0), inner, 81.0, {
		"kind": "sabre", "speed": 11.25, "level": 1, "splash": splash_b2, "land_pos": center, "travel_time": 0.2,
		"armor_pierce": 0.6, "tower": tower,
	})
	_advance_projectile(shell)
	check_almost_eq(inner.health, 200.0 - 81.0 * 2.0, 0.001, "zweiter Treffer auf den inneren Gegner")
	check_almost_eq(borderline.health, 200.0 - 81.0, 0.001, "größerer Skill-Radius trifft weiter entfernten Gegner")
	check_almost_eq(fx.get_last_explosion().get_radius(), splash_b2, 0.001)
	check_eq(fx.get_last_explosion().get_kind(), "sabre")


# --- Projektiltypen im Spiel ----------------------------------------------------

func test_game_routes_tower_types_to_distinct_projectiles() -> void:
	_start_game()
	_game.economy.earn(400)
	var types := ["clone_trooper", "clone_heavy", "ahsoka"]
	var points: Array[Vector2] = [Vector2(-15.0, 2.0), Vector2(-12.0, 2.0), Vector2(-9.0, 2.0)]
	var towers: Array[Tower] = []
	for i in types.size():
		_game.hud.get_card(types[i]).pressed.emit()
		check(_game.place_tower_at(points[i], types[i]), "Turm %s baubar" % types[i])
		towers.append(_game.towers_root.get_child(_game.towers_root.get_child_count() - 1) as Tower)
	check_eq(towers.size(), 3)
	# Ahsoka wirft ihr Lichtschwert erst mit dem Skill-Tree-Knoten Lichtschwertwurf.
	towers[2].add_xp(100000.0)
	check(towers[2].unlock_skill("ahsoka_b1"), "Lichtschwertwurf per Skill Tree freischalten")
	var target := _game.spawn_enemy("atAt", 1, 1.0, 1.0, 0)
	target.set_physics_process(false)
	target.progress = 36.4
	_game.projectile_pool.cancel_all()
	for i in towers.size():
		var tower := towers[i]
		var before := _game.projectile_pool.active_count()
		_game._on_tower_fired(tower.get_muzzle_position(), target, tower.damage, tower)
		check_eq(_game.projectile_pool.active_count(), before + 1, "%s erzeugt ein Projektil" % tower.get_type())
	var projectiles: Array[Projectile] = []
	for node in _game.projectile_pool.get_node("Projectiles").get_children():
		var p := node as Projectile
		if p != null and p.is_active():
			projectiles.append(p)
	check_eq(projectiles.size(), 3)
	var kinds: Array[String] = []
	for p in projectiles:
		kinds.append(p.get_kind())
	kinds.sort()
	check_eq(kinds, ["blaster", "ion", "sabre"] as Array[String], "jeder Turm nutzt seinen eigenen Projektiltyp")
	for p in projectiles:
		match p.get_kind():
			"blaster":
				check_eq(p.get_target(), target)
				check_almost_eq(p.get_speed(), GameData.px(440.0), 0.001)
				check_almost_eq(p.get_ion_bonus(), 0.0, 0.001)
			"ion":
				check_eq(p.get_target(), target)
				check_almost_eq(p.get_speed(), GameData.px(320.0), 0.001)
				check_almost_eq(p.get_ion_bonus(), 2.0, 0.001)
				check_almost_eq(p.get_slow_factor(), 0.55, 0.001)
				check_almost_eq(p.get_slow_duration(), 2.0, 0.001)
			"sabre":
				check(p.is_sabre())
				check_almost_eq(p.get_speed(), GameData.px(300.0), 0.001)
				check_almost_eq(p.get_splash(), GameData.px(42.0), 0.001)
				check_almost_eq(p.get_armor_pierce(), 0.6, 0.001)
				check_eq(p.get_sabre_color(), Color(0.72, 1.0, 0.40))
				check(p.get_travel_time() >= 0.1)
				check(p.get_target() == null)
	_game.projectile_pool.cancel_all()
	check_eq(_game.projectile_pool.active_count(), 0)


func test_blaster_and_ion_hits_create_matching_effects_and_credit_kills() -> void:
	_start_game()
	var fx := _game.get_combat_fx()
	_game.hud.get_card("clone_trooper").pressed.emit()
	check(_game.place_tower_at(Vector2(-15.0, 2.0), "clone_trooper"))
	var tower := _game.towers_root.get_child(_game.towers_root.get_child_count() - 1) as Tower
	var origin := Vector3(1.5, 1.5, -1.0)

	var trooper := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0, 0)
	trooper.set_physics_process(false)
	trooper.progress = 31.0
	var hp := trooper.health
	var bolt := _game.projectile_pool.fire_typed(origin, trooper, 9.0, {"kind": "blaster", "speed": 30.0, "tower": tower})
	for i in 120:
		if not bolt.is_active():
			break
		bolt.advance(1.0 / 60.0)
	check_almost_eq(trooper.health, hp - 9.0, 0.001)
	check_eq(fx.hits_played, 1)
	check(not fx.get_last_hit().is_ion_hit(), "Blastertreffer ist gelb")
	check_eq(tower.kills, 0, "kein Abschuss bei 34 LP")
	check_eq(fx.deaths_played, 0)

	var walker := _game.spawn_enemy("atSt", 1, 1.0, 1.0, 0)
	walker.set_physics_process(false)
	walker.progress = 32.0
	var w_hp := walker.health
	var ion := _game.projectile_pool.fire_typed(origin, walker, 8.0, {
		"kind": "ion", "speed": 24.0, "ion_bonus": 2.0, "slow": 0.55, "slow_duration": 2.0, "tower": tower,
	})
	for i in 180:
		if not ion.is_active():
			break
		ion.advance(1.0 / 60.0)
	check_almost_eq(walker.health, w_hp - 13.0, 0.001, "Ion: 16 - 3 Panzerung")
	check(walker.is_slowed())
	check_eq(fx.hits_played, 2)
	check(fx.get_last_hit().is_ion_hit(), "Ionentrffer ist cyan")
	check_eq(fx.active_hit_count(), 2)
	fx.advance(0.5)
	check_eq(fx.active_hit_count(), 0, "Treffereffekte laufen ab")

	# Tödlicher Treffer: Abschuss zählt für den Turm, Belohnung genau einmal.
	var credits_before := _game.economy.resources
	var killer := _game.projectile_pool.fire_typed(origin, trooper, 100.0, {"kind": "blaster", "speed": 30.0, "tower": tower})
	for i in 120:
		if not killer.is_active():
			break
		killer.advance(1.0 / 60.0)
	check(not trooper.is_alive())
	check(trooper.is_dying())
	check_eq(tower.kills, 1, "Abschuss wird dem Klon-Soldaten gutgeschrieben")
	check_eq(_game.economy.resources, credits_before + 12)
	check_eq(fx.deaths_played, 1)
	check_eq(fx.get_death_kinds_played(), ["trooper"] as Array[String])
	tower.kills = 0
	killer.advance(1.0)
	trooper.take_damage(50.0)
	check_eq(tower.kills, 0, "kein doppelter Abschuss")
	check_eq(_game.economy.resources, credits_before + 12, "keine doppelte Belohnung")


# --- Todeseffekte ---------------------------------------------------------------

func test_death_effects_for_all_types_match_original_and_chain_for_boss() -> void:
	_start_game()
	var fx := _game.get_combat_fx()
	var expectations := [
		{"type": "stormtrooper", "kind": "trooper", "reward": 12, "bursts": 0},
		{"type": "atSt", "kind": "atst", "reward": 35, "bursts": 1},
		{"type": "atAt", "kind": "boss", "reward": 300, "bursts": 4},
	]
	for entry in expectations:
		var type := str(entry["type"])
		var enemy := _game.spawn_enemy(type, 1, 1.0, 1.0, 0)
		enemy.set_physics_process(false)
		enemy.progress = 33.0
		var credits := _game.economy.resources
		var explosions_before := fx.explosions_played
		var scheduled_before := fx.scheduled_count()
		var deaths_before := fx.deaths_played
		var texts_before := fx.reward_texts_played
		var spec := GameData.enemy_death_fx(type)
		enemy.take_damage(100000.0)
		check(not enemy.is_alive())
		check(enemy.is_dying(), "%s spielt Todesanimation" % type)
		check_eq(_game.economy.resources, credits + int(entry["reward"]), "%s: Belohnung genau einmal" % type)
		check_eq(fx.deaths_played, deaths_before + 1)
		check_eq(fx.explosions_played, explosions_before + 1, "%s: Hauptexplosion" % type)
		check_eq(fx.scheduled_count(), scheduled_before + int(entry["bursts"]), "%s: Nachexplosionen" % type)
		check_eq(fx.reward_texts_played, texts_before + 1)
		var last := fx.get_last_explosion()
		check_eq(last.get_kind(), str(entry["kind"]))
		check_almost_eq(last.get_radius(), float(spec["radius"]), 0.001, "%s: Originalradius" % type)
		check_almost_eq(last.get_color().r, (spec["color"] as Color).r, 0.01)
		check_almost_eq(last.get_color().g, (spec["color"] as Color).g, 0.01)
		check(last.get_particles("Sparks").amount > 0)
		check(last.get_particles("Smoke").amount > 0)
		match type:
			"stormtrooper":
				check(last.has_light_debris(), "Truppler: helle Rüstungstrümmer")
				check_eq(last.get_particles("Debris").amount, 12)
				check_eq(last.get_particles("Sparks").amount, 14)
			"atSt":
				check(not last.has_light_debris(), "AT-ST: dunkle Metalltrümmer")
				check(last.get_particles("Debris").amount >= 20)
				check(last.get_particles("Smoke").amount >= 14)
			"atAt":
				check(last.get_particles("Sparks").amount >= 60, "AT-AT: besonders viele Funken")
				check(last.get_particles("Smoke").amount >= 28, "AT-AT: besonders viel Rauch")
				check(last.get_particles("Debris").amount >= 40)
				check(last.get_particles("Embers").amount >= 32)
		# Kein weiterer Schaden/Ruhm an sterbenden Gegnern.
		var credits_after := _game.economy.resources
		enemy.take_damage(500.0)
		check_eq(_game.economy.resources, credits_after)
		check_eq(fx.deaths_played, deaths_before + 1)
		# 3 s: deckt auch die verlängerte Boss-Zerstörung (2,2 s) ab.
		enemy.advance(3.0)
		check(not enemy.is_dying())
	# Boss-Kette: Nachexplosionen starten zeitversetzt.
	var played_before := fx.explosions_played
	fx.advance(0.25)
	check(fx.explosions_played > played_before, "Nachexplosionen zünden während der Todesanimation")
	check(fx.scheduled_count() < 4)
	fx.advance(6.0)
	check_eq(fx.active_explosion_count(), 0, "alle Explosionen laufen ab")
	check_eq(fx.active_text_count(), 0)
	check(not fx.has_active_effects(), "Effekte enden sauber")


func test_reward_text_matches_original_format_and_fades() -> void:
	_start_game()
	var fx := _game.get_combat_fx()
	var enemy := _game.spawn_enemy("atSt", 1, 1.0, 1.0, 0)
	enemy.set_physics_process(false)
	enemy.take_damage(100000.0)
	var texts := _visible_reward_texts()
	check(texts.has("+35"), "Belohnungstext '+35' erscheint")
	var label: Label3D = null
	for i in CombatFX.TEXT_POOL_SIZE:
		var candidate := fx.get_text_at(i)
		if candidate != null and candidate.visible and candidate.text == "+35":
			label = candidate
	check_not_null(label)
	check_almost_eq(label.modulate.r, 1.0, 0.01)
	check_almost_eq(label.modulate.g, 0.89, 0.02, "Originalfarbe #ffe37a")
	var y_start := label.position.y
	fx.advance(0.45)
	check(label.position.y > y_start, "Text steigt auf")
	check(label.modulate.a < 1.0 and label.modulate.a > 0.0)
	fx.advance(0.5)
	check(not label.visible, "Text verschwindet nach 0,9 s")


# --- Durchbruch, Niederlage, Neustart -------------------------------------------

func test_boss_leak_costs_exactly_twenty_lives() -> void:
	_start_game()
	_game.economy.reset(200, 25)
	check_eq(_game.economy.lives, 25)
	var boss := _game.spawn_enemy("atAt", 10, 1.0, 1.0, 0)
	boss.set_physics_process(false)
	check(_game.hud.is_boss_bar_visible(), "Boss-Leiste sichtbar")
	boss.advance(1000.0)
	check_eq(_game.economy.lives, 5, "AT-AT-Durchbruch kostet exakt 20 Leben")
	check_eq(_game.hud.get_lives_value(), "5")
	check(not boss.is_alive())
	check_eq(_game.get_active_enemy_count(), 0)
	check(not _game.hud.is_boss_bar_visible(), "Boss-Leiste verschwindet beim Durchbruch")
	check(not _game.is_game_over(), "5 Leben übrig: Schlacht läuft weiter")

	# Zweiter Durchbruch mit 5 Leben: Niederlage.
	var boss2 := _game.spawn_enemy("atAt", 10, 1.0, 1.0, 0)
	boss2.set_physics_process(false)
	boss2.advance(1000.0)
	check_eq(_game.economy.lives, 0)
	check(_game.is_game_over())
	check(not _game.is_victory())
	check(_game.hud.is_end_overlay_visible())
	check_eq(_game.hud.get_end_title(), "Echo Base gefallen")
	check(not _game.hud.is_boss_bar_visible())


func test_reward_texts_stagger_when_they_overlap() -> void:
	_start_game()
	var fx := _game.get_combat_fx()
	var base := Vector3(2.0, 2.0, -3.5)
	fx.play_reward(base, "+12")
	fx.play_reward(base + Vector3(0.3, 0.0, 0.0), "+12")
	fx.play_reward(base + Vector3(0.6, 0.0, 0.0), "+12")
	fx.play_reward(base + Vector3(8.0, 0.0, 0.0), "+12")
	var heights: Array[float] = []
	for i in 4:
		var label := fx.get_text_at(i)
		if label != null and label.visible:
			heights.append(label.position.y)
	check_eq(heights.size(), 4)
	check_almost_eq(heights[0], 2.0, 0.001)
	check_almost_eq(heights[1], 2.46, 0.001, "zweiter Text rückt nach oben")
	check_almost_eq(heights[2], 2.92, 0.001)
	check_almost_eq(heights[3], 2.0, 0.001, "weit entfernter Text bleibt auf seiner Höhe")
	fx.advance(1.0)
	fx.play_reward(base, "+12")
	check_almost_eq(fx.get_text_at(0).position.y, 2.0, 0.001, "nach dem Ablaufen ist der Platz wieder frei")


func test_fx_pools_are_bounded_reused_and_cleared_on_restart() -> void:
	_start_game()
	var fx := _game.get_combat_fx()
	var child_count := fx.get_child_count()
	check(child_count >= CombatFX.EXPLOSION_POOL_SIZE + CombatFX.HIT_POOL_SIZE, "feste Pools angelegt")
	for i in 60:
		fx.play_artillery_explosion(Vector3(float(i % 5), 0.0, -3.5), 2.25)
		fx.play_hit(Vector3(0.0, 1.0, -3.5), i % 2 == 0)
	check_eq(fx.explosions_played, 60)
	check_eq(fx.hits_played, 60)
	check_eq(fx.active_explosion_count(), CombatFX.EXPLOSION_POOL_SIZE, "Pool bleibt begrenzt und wird wiederverwendet")
	check_eq(fx.active_hit_count(), CombatFX.HIT_POOL_SIZE)
	check_eq(fx.active_scorch_count(), CombatFX.SCORCH_POOL_SIZE)
	check_eq(fx.get_child_count(), child_count, "keine neuen Knoten zur Laufzeit")
	fx.advance(10.0)
	check_eq(fx.active_explosion_count(), 0)
	check_eq(fx.active_hit_count(), 0)
	check_eq(fx.active_scorch_count(), 0)
	check(not fx.has_active_effects())
	var total := CombatFX.TEXT_POOL_SIZE
	fx.play_reward(Vector3.ZERO, "+1")
	for i in total + 3:
		fx.play_reward(Vector3.ZERO, "+%d" % i)
	check(fx.active_text_count() <= total)
	check_eq(fx.get_child_count(), child_count)

	# Laufende Effekte und Projektile werden beim Neustart sofort geleert.
	var enemy := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0, 0)
	enemy.set_physics_process(false)
	_game.projectile_pool.fire(Vector3(0, 1, 0), enemy, 5.0)
	enemy.take_damage(100000.0)
	check(fx.has_active_effects())
	check(_game.projectile_pool.active_count() >= 1)
	_game.start_new_game()
	_game.main_menu.close_instant()
	check_eq(_game.get_active_enemy_count(), 0)
	check_eq(_game.get_enemy_pool_active_count(), 0)
	check_eq(_game.projectile_pool.active_count(), 0)
	check(not fx.has_active_effects(), "Neustart räumt alle Effekte auf")
	check_eq(fx.active_explosion_count(), 0)
	check_eq(fx.active_text_count(), 0)
	check_eq(fx.scheduled_count(), 0)
	# Danach funktionieren die Pools weiter.
	fx.play_hit(Vector3.ZERO, false)
	check_eq(fx.active_hit_count(), 1)
	check(not _game.hud.is_boss_bar_visible())
