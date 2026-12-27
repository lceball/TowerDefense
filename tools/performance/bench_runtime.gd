extends SceneTree
## Wiederverwendbarer Runtime-Benchmark (echtes Fenster, 1920×1080, VSync aus).
## Aufruf:
##   godot --path . --script res://tools/performance/bench_runtime.gd
## Szenarien über EB_BENCH_SCENARIOS (Komma-Liste), z. B. "enemies100,enemies300,combat".
## Messdauer über EB_BENCH_SECONDS (Standard 4.0), Warmlauf EB_BENCH_WARMUP (Standard 2.0).
## Ausgabe: eine Zeile "BENCH_RESULT ..." je Szenario + "BENCH_DONE".
## Verändert keine Spielwerte dauerhaft und schreibt nur in die per EB_* umgelenkten Dateien.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const DEFAULT_SCENARIOS := "enemies100,enemies300,combat"
const DEFAULT_SECONDS := 4.0
const DEFAULT_WARMUP := 2.0
const TOWER_POINTS := [Vector2(-15.0, 2.0), Vector2(-12.0, 2.0), Vector2(-9.0, 2.0), Vector2(-4.0, 0.0), Vector2(-3.0, 2.0), Vector2(-6.0, 2.0), Vector2(-16.0, -1.0), Vector2(-11.0, -1.0)]
const TOWER_TYPES := ["clone_trooper", "clone_heavy", "ahsoka", "anakin", "clone_trooper", "clone_heavy", "clone_trooper", "clone_heavy"]

var _game: Game = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_position(Vector2i(0, 0))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await process_frame
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)
	await process_frame
	_game.settings.data["graphics"]["display_mode"] = "window"
	_game.settings.data["graphics"]["resolution"] = "1920x1080"
	_game.settings.data["graphics"]["vsync"] = false
	_game.settings.apply(_game.settings.data, false)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await process_frame
	if OS.get_environment("EB_BENCH_NO_LOD") == "1":
		Enemy.visual_lod_enabled = false
	if OS.get_environment("EB_BENCH_NO_SHADOW") == "1":
		for child in _game.map.get_children():
			_disable_shadows(child)
	var seconds := _env_float("EB_BENCH_SECONDS", DEFAULT_SECONDS)
	var warmup := _env_float("EB_BENCH_WARMUP", DEFAULT_WARMUP)
	var raw := OS.get_environment("EB_BENCH_SCENARIOS")
	var scenario_text := raw if not raw.is_empty() else DEFAULT_SCENARIOS
	print("BENCH_START window=", DisplayServer.window_get_size(), " screen=", DisplayServer.screen_get_size(), " scenarios=", scenario_text)
	for scenario in scenario_text.split(",", false):
		await _run_scenario(scenario.strip_edges(), seconds, warmup)
	print("BENCH_DONE")
	await process_frame
	quit(0)


func _env_float(key: String, fallback: float) -> float:
	var value := OS.get_environment(key)
	if value.is_empty():
		return fallback
	return maxf(0.1, value.to_float())


func _disable_shadows(node: Node) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_disable_shadows(child)


func _new_battle() -> void:
	_game.start_new_game()
	_game.main_menu.close_instant()
	_game.camera.snap_to_gameplay()
	_game.camera.complete_transition()
	_game.hud.visible = false
	# Keine Welle, keine Autostarts, keine Ereignisse: nur die Stressgegner.
	_game.wave_manager.set_physics_process(false)
	_game._autostart = false
	Engine.time_scale = 1.0


func _add_towers(count: int) -> void:
	_game.economy.earn(5000)
	for i in mini(count, TOWER_POINTS.size()):
		_game.place_tower_at(TOWER_POINTS[i], TOWER_TYPES[i % TOWER_TYPES.size()])


func _clear_enemies() -> void:
	for enemy in _game.get_active_enemies():
		enemy.take_damage(1000000000.0)
		enemy.advance(10.0)


func _spawn_stress(count: int, routes_cycle: Array) -> void:
	_game.economy.lives = 1000000
	for i in count:
		var route_id: String = str(routes_cycle[i % routes_cycle.size()])
		var enemy := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0, 0, route_id)
		if enemy != null:
			# Über den vorderen Routenabschnitt verteilen: alle bleiben während der Messung im Feld.
			var length := _game.map.get_route_length(route_id)
			enemy.progress = length * (0.02 + 0.5 * float((i * 37) % maxi(1, count)) / float(maxi(1, count - 1)))


func _spawn_mixed(count: int) -> void:
	var types := ["stormtrooper", "scout", "shield_bearer", "technician", "atSt"]
	var routes := ["main", "south", "north"]
	_game.economy.lives = 1000000
	for i in count:
		var enemy_type: String = str(types[i % types.size()])
		var route_id: String = str(routes[i % routes.size()])
		var enemy := _game.spawn_enemy(enemy_type, 1, 1.0, 1.0, 0, route_id)
		if enemy != null:
			var length := _game.map.get_route_length(route_id)
			enemy.progress = length * (0.02 + 0.45 * float((i * 53) % maxi(1, count)) / float(maxi(1, count - 1)))


func _run_scenario(scenario: String, seconds: float, warmup: float) -> void:
	_new_battle()
	_game.economy.lives = 1000000
	var desc := ""
	match scenario:
		"empty":
			desc = "0 Gegner, 0 Türme"
		"enemies100":
			_spawn_stress(100, ["main", "south", "north"])
			desc = "100 Sturmtruppler, 0 Türme"
		"enemies300":
			_spawn_stress(300, ["main", "south", "north"])
			desc = "300 Sturmtruppler, 0 Türme"
		"combat":
			_add_towers(8)
			_spawn_mixed(100)
			desc = "8 Türme, 100 gemischte Gegner"
		"wave8":
			_game.wave_manager.set_physics_process(true)
			_game.wave_manager.current_wave = 7
			_game.start_wave()
			_game.wave_manager.advance(1000.0)
			_add_towers(8)
			desc = "Welle 8 (40 Gegner) + 8 Türme"
		_:
			push_warning("Unbekanntes Bench-Szenario: %s" % scenario)
			return
	if OS.get_environment("EB_BENCH_NO_SHADOW") == "1":
		for enemy in _game.get_active_enemies():
			_disable_shadows(enemy)
	await create_timer(warmup).timeout
	var frame_times: Array[float] = []
	var process_ms_total := 0.0
	var physics_ms_total := 0.0
	var draw_calls := 0
	var max_draw := 0
	var start_usec := Time.get_ticks_usec()
	var last_usec := start_usec
	var samples := 0
	var fixed_dt := 1.0 / 60.0
	var elapsed := 0.0
	while elapsed < seconds:
		await process_frame
		var now := Time.get_ticks_usec()
		var frame_ms := float(now - last_usec) / 1000.0
		last_usec = now
		frame_times.append(frame_ms)
		process_ms_total += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		physics_ms_total += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		var dc := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		draw_calls += dc
		max_draw = maxi(max_draw, dc)
		samples += 1
		elapsed = float(now - start_usec) / 1000000.0
	frame_times.sort()
	var total_ms := 0.0
	for t in frame_times:
		total_ms += t
	var count := frame_times.size()
	var avg_ms := total_ms / float(maxi(1, count))
	var avg_fps := 1000.0 / maxf(avg_ms, 0.001)
	var p95_ms: float = frame_times[clampi(int(float(count) * 0.95), 0, maxi(0, count - 1))] if count > 0 else 0.0
	var p99_ms: float = frame_times[clampi(int(float(count) * 0.99), 0, maxi(0, count - 1))] if count > 0 else 0.0
	var enemies := _game.get_active_enemy_count()
	var towers := _game.towers_root.get_child_count()
	var lod_hidden := 0
	var in_frustum := 0
	var cam := _game.camera
	for enemy in _game.get_active_enemies():
		if enemy._lod_hidden:
			lod_hidden += 1
		if cam != null and cam.is_position_in_frustum(enemy.global_position + Vector3(0.0, 0.9, 0.0)):
			in_frustum += 1
	print("BENCH_RESULT scenario=%s enemies=%d towers=%d frames=%d avg_fps=%.1f avg_frame_ms=%.2f p95_ms=%.2f p99_ms=%.2f process_ms=%.2f physics_ms=%.2f draw_calls=%.0f max_draw=%d lod_hidden=%d in_frustum=%d desc=\"%s\"" % [
		scenario, enemies, towers, count, avg_fps, avg_ms, p95_ms, p99_ms,
		process_ms_total / float(maxi(1, samples)),
		physics_ms_total / float(maxi(1, samples)),
		float(draw_calls) / float(maxi(1, samples)), max_draw, lod_hidden, in_frustum, desc,
	])
	_clear_enemies()
	await process_frame
	await process_frame
