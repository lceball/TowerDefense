extends TestCase
## Tests for wave scaling, spawn timing and wave completion.


func _record_spawns(wm: WaveManager) -> Array[Dictionary]:
	var spawns: Array[Dictionary] = []
	var sink := func(wave: int, health_mult: float, speed_mult: float) -> void:
		spawns.append({"wave": wave, "health": health_mult, "speed": speed_mult})
	spawns_holder.append(sink)
	wm.enemy_spawn_requested.connect(sink)
	return spawns


var spawns_holder: Array[Callable] = []


func test_wave_scaling_grows_with_wave_number() -> void:
	var wm := WaveManager.new()
	check_eq(wm.enemy_count_for_wave(1), 6)
	check_eq(wm.enemy_count_for_wave(2), 8)
	check_eq(wm.enemy_count_for_wave(3), 10)
	check_almost_eq(wm.health_multiplier_for_wave(1), 1.0)
	check_almost_eq(wm.health_multiplier_for_wave(3), 1.5)
	check(wm.spawn_interval_for_wave(2) < wm.spawn_interval_for_wave(1), "later waves should spawn faster")
	check_almost_eq(wm.spawn_interval_for_wave(100), wm.minimum_spawn_interval)
	check_almost_eq(wm.speed_multiplier_for_wave(100), wm.max_speed_multiplier)
	check(wm.speed_multiplier_for_wave(2) > wm.speed_multiplier_for_wave(1), "later waves should be faster")
	wm.free()


func test_start_next_wave_emits_signal_and_blocks_second_start() -> void:
	var wm := WaveManager.new()
	var started: Array = []
	wm.wave_started.connect(func(wave: int, count: int) -> void: started.append([wave, count]))
	check(wm.start_next_wave(), "first start should succeed")
	check_eq(wm.current_wave, 1)
	check(wm.is_wave_active())
	check_eq(started.size(), 1)
	check_eq(started[0][0], 1)
	check_eq(started[0][1], 6)
	check(not wm.start_next_wave(), "second start during an active wave must fail")
	check_eq(wm.current_wave, 1)
	check_eq(started.size(), 1)
	wm.free()


func test_advance_spawns_enemies_on_interval() -> void:
	var wm := WaveManager.new()
	var spawns := _record_spawns(wm)
	wm.start_next_wave()
	wm.advance(0.0)
	check_eq(spawns.size(), 1, "first enemy should spawn at wave start")
	wm.advance(0.5)
	check_eq(spawns.size(), 1, "no spawn before the interval has passed")
	wm.advance(0.4)
	check_eq(spawns.size(), 2, "second enemy should spawn after 0.9 seconds")
	check_eq(spawns[0]["wave"], 1)
	check_almost_eq(spawns[0]["health"], 1.0)
	check_eq(wm.get_enemies_remaining(), 6)
	wm.free()


func test_large_delta_spawns_expected_number() -> void:
	var wm := WaveManager.new()
	var spawns := _record_spawns(wm)
	wm.start_next_wave()
	wm.advance(1.85)
	check_eq(spawns.size(), 3, "spawns at 0.0, 0.9 and 1.8 seconds")
	wm.free()


func test_advance_outside_active_wave_spawns_nothing() -> void:
	var wm := WaveManager.new()
	var spawns := _record_spawns(wm)
	wm.advance(5.0)
	check_eq(spawns.size(), 0)
	wm.free()


func test_wave_completes_when_all_spawned_and_resolved() -> void:
	var wm := WaveManager.new()
	var completed: Array[int] = []
	wm.wave_completed.connect(func(wave: int) -> void: completed.append(wave))
	wm.start_next_wave()
	wm.advance(10.0)
	check_eq(wm.get_enemies_remaining(), 6)
	for i in 5:
		wm.notify_enemy_resolved()
	check_eq(completed.size(), 0, "wave must wait for the last enemy")
	check(wm.is_wave_active())
	wm.notify_enemy_resolved()
	check(not wm.is_wave_active())
	check_eq(completed.size(), 1)
	check_eq(completed[0], 1)
	wm.notify_enemy_resolved()
	check_eq(completed.size(), 1, "extra resolve calls must not complete the wave twice")
	wm.free()


func test_wave_does_not_complete_before_all_enemies_spawned() -> void:
	var wm := WaveManager.new()
	var completed: Array[int] = []
	wm.wave_completed.connect(func(wave: int) -> void: completed.append(wave))
	wm.start_next_wave()
	wm.advance(0.0)
	wm.notify_enemy_resolved()
	check_eq(completed.size(), 0)
	check(wm.is_wave_active())
	wm.free()


func test_second_wave_is_larger_and_stronger() -> void:
	var wm := WaveManager.new()
	var spawns := _record_spawns(wm)
	wm.start_next_wave()
	wm.advance(100.0)
	var first_wave_spawns := spawns.size()
	var first_health: float = spawns[0]["health"]
	for i in first_wave_spawns:
		wm.notify_enemy_resolved()
	check(not wm.is_wave_active(), "wave 1 should be complete after all enemies are resolved")
	spawns.clear()

	check(wm.start_next_wave(), "next wave should start after completion")
	check_eq(wm.current_wave, 2)
	wm.advance(100.0)
	check(spawns.size() > first_wave_spawns, "wave 2 must contain more enemies")
	check(spawns[0]["health"] > first_health, "wave 2 enemies must have more health")
	check_eq(spawns[0]["wave"], 2)
	wm.free()


func test_abort_stops_wave_without_completion() -> void:
	var wm := WaveManager.new()
	var completed: Array[int] = []
	wm.wave_completed.connect(func(wave: int) -> void: completed.append(wave))
	var spawns := _record_spawns(wm)
	wm.start_next_wave()
	wm.advance(0.0)
	wm.abort()
	check(not wm.is_wave_active())
	check_eq(wm.get_enemies_remaining(), 0, "aborted wave must report no remaining enemies")
	wm.advance(10.0)
	check_eq(spawns.size(), 1, "aborted wave must not spawn more enemies")
	wm.notify_enemy_resolved()
	check_eq(completed.size(), 0)
	wm.free()


# --- Original wave definitions (GameData.WAVES) --------------------------------

func _new_original_wave_manager() -> WaveManager:
	var wm := WaveManager.new()
	wm.set_wave_definitions(GameData.WAVES)
	return wm


func _record_typed_spawns(wm: WaveManager) -> Array[String]:
	var typed: Array[String] = []
	wm.enemy_type_spawn_requested.connect(func(_wave: int, enemy_type: String) -> void: typed.append(enemy_type))
	return typed


func _resolve_remaining(wm: WaveManager) -> void:
	for i in wm.get_enemies_remaining():
		wm.notify_enemy_resolved()


func test_definitions_expose_original_wave_counts_labels() -> void:
	var wm := _new_original_wave_manager()
	check(wm.uses_definitions())
	check_eq(wm.total_waves(), 10)
	# Kampfsystem-Overhaul: neue Zusammensetzung mit Spähern, Schildträgern und Technikern.
	var counts := [10, 16, 17, 21, 23, 28, 32, 40, 47, 34]
	for i in counts.size():
		check_eq(wm.enemy_count_for_wave(i + 1), counts[i], "wave %d" % (i + 1))
	check_eq(wm.enemy_count_for_wave(0), 0)
	check_eq(wm.enemy_count_for_wave(11), 0)
	check_eq(wm.get_wave_label(1), "Aufklärung")
	check_eq(wm.get_wave_label(9), "Letzte Welle vor dem Boss")
	check_eq(wm.get_wave_label(10), "AT-AT")
	check_eq(wm.get_wave_label(0), "")
	check_eq(wm.get_wave_label(11), "")
	check_eq(wm.get_next_wave_label(), "Aufklärung")
	check(wm.has_more_waves())
	wm.free()


func test_typed_wave_spawns_at_original_times_and_completes() -> void:
	var wm := _new_original_wave_manager()
	var typed := _record_typed_spawns(wm)
	var legacy_spawns := [0]
	wm.enemy_spawn_requested.connect(func(_w: int, _h: float, _s: float) -> void: legacy_spawns[0] += 1)
	var started: Array = []
	wm.wave_started.connect(func(wave: int, count: int) -> void: started.append([wave, count]))
	var completed: Array[int] = []
	wm.wave_completed.connect(func(wave: int) -> void: completed.append(wave))

	check(wm.start_next_wave())
	check_eq(wm.current_wave, 1)
	check_eq(started.size(), 1)
	check_eq(started[0][0], 1)
	check_eq(started[0][1], 10)
	check_eq(wm.current_wave_label(), "Aufklärung")

	wm.advance(0.0)
	check_eq(typed.size(), 1, "first stormtrooper spawns at t = 0")
	check_eq(typed[0], "stormtrooper")
	wm.advance(0.85)
	check_eq(typed.size(), 1, "no spawn before 0.9 seconds")
	wm.advance(0.05)
	check_eq(typed.size(), 2, "second stormtrooper spawns at 0.9 seconds")
	wm.advance(1000.0)
	check_eq(typed.size(), 10)
	for enemy_type in typed:
		check_eq(enemy_type, "stormtrooper")
	check_eq(wm.get_spawned_count(), 10)
	check_eq(wm.get_total_to_spawn(), 10)
	check_eq(wm.get_enemies_remaining(), 10)
	check_almost_eq(wm.wave_progress(), 0.0)
	check_eq(legacy_spawns[0], 0, "legacy signal must stay silent in definition mode")
	check_eq(completed.size(), 0)

	wm.notify_enemy_resolved()
	check_eq(wm.get_enemies_remaining(), 9)
	check_almost_eq(wm.wave_progress(), 0.1, 0.0001)
	for i in 9:
		wm.notify_enemy_resolved()
	check(not wm.is_wave_active())
	check_eq(completed.size(), 1)
	check_eq(completed[0], 1)
	check_almost_eq(wm.wave_progress(), 0.0, 0.0001, "progress resets after completion")
	wm.free()


func test_wave_three_mixes_stormtroopers_and_scout_walker_with_delay() -> void:
	var wm := _new_original_wave_manager()
	var typed := _record_typed_spawns(wm)
	for wave in 2:
		check(wm.start_next_wave())
		wm.advance(1000.0)
		_resolve_remaining(wm)
		check(not wm.is_wave_active())
	typed.clear()
	check(wm.start_next_wave())
	check_eq(wm.current_wave, 3)
	check_eq(wm.current_wave_label(), "Scout-Fahrzeuge")

	# Welle 3 (Overhaul): 10 Sturmtruppler (0,8 s), 6 Schneespäher (0,9 s, Verzögerung 1,5 s),
	# 1 AT-ST (Verzögerung 4,5 s).
	wm.advance(3.5)
	check_eq(typed.size(), 8, "5 Truppler (0,0..3,2 s) + 3 Späher (1,5 / 2,4 / 3,3 s) bis 3,5 s")
	check_eq(typed[0], "stormtrooper")
	check_eq(typed[1], "stormtrooper")
	check_eq(typed[2], "scout", "erster Späher nach 1,5 s")
	check_eq(typed[3], "stormtrooper", "Truppler bei 1,6 s")
	check_eq(typed[4], "stormtrooper", "Truppler bei 2,4 s vor dem Späher (Gruppenreihenfolge bei Gleichstand)")
	check_eq(typed[5], "scout", "Späher bei 2,4 s")
	check_eq(typed[6], "stormtrooper", "Truppler bei 3,2 s")
	check_eq(typed[7], "scout", "Späher bei 3,3 s")
	wm.advance(1.0)
	check_eq(typed.size(), 11, "bis 4,5 s: Truppler 4,0 s, Späher 4,2 s, AT-ST 4,5 s")
	check_eq(typed[8], "stormtrooper")
	check_eq(typed[9], "scout")
	check_eq(typed[10], "atSt", "AT-ST erscheint nach seiner 4,5-s-Verzögerung")
	wm.advance(1000.0)
	check_eq(typed.size(), 17, "10 Sturmtruppler + 6 Schneespäher + 1 AT-ST")
	var troopers := 0
	var scouts := 0
	var walkers := 0
	for enemy_type in typed:
		if enemy_type == "stormtrooper":
			troopers += 1
		elif enemy_type == "scout":
			scouts += 1
		elif enemy_type == "atSt":
			walkers += 1
	check_eq(troopers, 10)
	check_eq(scouts, 6)
	check_eq(walkers, 1)
	check_eq(wm.get_enemies_remaining(), 17)
	_resolve_remaining(wm)
	check(not wm.is_wave_active())
	wm.free()


func test_boss_wave_spawns_atat_first_then_escorts() -> void:
	var wm := _new_original_wave_manager()
	var typed := _record_typed_spawns(wm)
	var completed: Array[int] = []
	wm.wave_completed.connect(func(wave: int) -> void: completed.append(wave))
	for wave in 9:
		check(wm.start_next_wave())
		wm.advance(1000.0)
		_resolve_remaining(wm)
	typed.clear()
	check_eq(wm.current_wave, 9)
	check(wm.start_next_wave())
	check_eq(wm.current_wave, 10)
	check_eq(wm.current_wave_label(), "AT-AT")
	check_eq(wm.get_total_to_spawn(), 34, "Boss + 33 Begleiter (Overhaul-Zusammensetzung)")

	wm.advance(0.0)
	check_eq(typed.size(), 1)
	check_eq(typed[0], "atAt", "the AT-AT leads the boss wave")
	wm.advance(5.5)
	check_eq(typed.size(), 1, "no escorts within the first 5.5 seconds")
	wm.advance(0.5)
	check_eq(typed.size(), 2, "stormtroopers join at 6 seconds")
	check_eq(typed[1], "stormtrooper")
	wm.advance(2.0)
	# Bis 8,0 s: AT-AT, 4 Sturmtruppler (6,0 / 6,55 / 7,1 / 7,65 s) und der erste Techniker bei 8,0 s.
	check_eq(typed.size(), 6)
	check_eq(typed[5], "technician", "Feldtechniker erscheint bei 8,0 s")
	wm.advance(1000.0)
	check_eq(typed.size(), 34)
	var at_at := 0
	var troopers := 0
	var scouts := 0
	var shields := 0
	var technicians := 0
	var walkers := 0
	for enemy_type in typed:
		match enemy_type:
			"atAt": at_at += 1
			"stormtrooper": troopers += 1
			"scout": scouts += 1
			"shield_bearer": shields += 1
			"technician": technicians += 1
			"atSt": walkers += 1
	check_eq(at_at, 1)
	check_eq(troopers, 18)
	check_eq(scouts, 6)
	check_eq(shields, 2)
	check_eq(technicians, 3)
	check_eq(walkers, 4)
	_resolve_remaining(wm)
	check_eq(completed.size(), 10)
	check_eq(completed[9], 10)
	check(not wm.has_more_waves())
	check(not wm.start_next_wave(), "there is no eleventh wave")
	check_eq(wm.current_wave, 10)
	wm.free()


func test_abort_and_reset_in_definition_mode() -> void:
	var wm := _new_original_wave_manager()
	var typed := _record_typed_spawns(wm)
	var completed: Array[int] = []
	wm.wave_completed.connect(func(wave: int) -> void: completed.append(wave))
	check(wm.start_next_wave())
	wm.advance(1000.0)
	check_eq(typed.size(), 10)
	check_eq(wm.get_enemies_remaining(), 10)
	wm.abort()
	check(not wm.is_wave_active())
	check_eq(wm.get_enemies_remaining(), 0)
	check_almost_eq(wm.wave_progress(), 0.0)
	wm.advance(100.0)
	check_eq(typed.size(), 10, "aborted wave spawns nothing more")
	wm.notify_enemy_resolved()
	check_eq(completed.size(), 0)

	wm.reset()
	check_eq(wm.current_wave, 0)
	check(wm.has_more_waves())
	typed.clear()
	check(wm.start_next_wave())
	check_eq(wm.current_wave, 1)
	check_eq(wm.get_wave_label(wm.current_wave), "Aufklärung")
	wm.advance(0.0)
	check_eq(typed.size(), 1)
	wm.free()


func test_legacy_scaling_mode_ignores_definition_signals() -> void:
	var wm := WaveManager.new()
	check(not wm.uses_definitions())
	check_eq(wm.total_waves(), 0)
	check_eq(wm.enemy_count_for_wave(2), 8, "legacy scaling still works")
	var typed := _record_typed_spawns(wm)
	var legacy := [0]
	wm.enemy_spawn_requested.connect(func(_w: int, _h: float, _s: float) -> void: legacy[0] += 1)
	check(wm.start_next_wave())
	wm.advance(0.0)
	check_eq(legacy[0], 1)
	check_eq(typed.size(), 0)
	wm.free()
