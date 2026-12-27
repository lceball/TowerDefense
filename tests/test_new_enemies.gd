extends TestCase
## Tests der drei neuen Gegnertypen (Kampfsystem-Overhaul):
## Schneespäher (Ausweichen auf dem Pfad), Schildträger (Aura, Energieschild, Überlast,
## Erholung) und Feldtechniker (begrenzte Reparatur, Unterbrechung durch Ionen).

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_new_enemies_settings.cfg"

var _game: Game = null


func before_each() -> void:
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
	OS.set_environment("EB_PROGRESS_PATH", "")
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)
	_game.settings.data["graphics"]["display_mode"] = "window"
	_game.start_new_game()
	_game.main_menu.close_instant()
	_game.camera.complete_transition()


func after_each() -> void:
	if _game != null:
		root.remove_child(_game)
		_game.free()
		_game = null
	Engine.time_scale = 1.0
	GameSettings.release_actions()
	OS.set_environment("EB_SETTINGS_PATH", "")
	OS.set_environment("EB_PROGRESS_PATH", "")
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))


func _spawn(type: String, progress: float = 0.0, hp_mult: float = 1.0, variant: int = 0) -> Enemy:
	var enemy := _game.spawn_enemy(type, 1, hp_mult, 1.0, variant)
	enemy.set_physics_process(false)
	enemy.progress = progress
	return enemy


func _step(enemy: Enemy, seconds: float, dt: float = 1.0 / 60.0) -> void:
	var t := 0.0
	while t < seconds:
		var d := minf(dt, seconds - t)
		enemy.advance(d)
		t += d


func _path_point(distance: float) -> Vector3:
	var path := _game.map.path
	return path.global_transform * path.curve.sample_baked(clampf(distance, 0.0, path.curve.get_baked_length()))


## Erster Pfadfortschritt, dessen Welposition mindestens min_dist (flach) von origin entfernt ist.
func _progress_far_from(origin: Vector3, min_dist: float = 8.0) -> float:
	var length: float = _game.map.path.curve.get_baked_length()
	var p := 0.0
	while p <= length:
		var q := _path_point(p)
		if Vector2(q.x - origin.x, q.z - origin.z).length() >= min_dist:
			return p
		p += 0.5
	return length


# --- Schneespäher ----------------------------------------------------------------------

func test_scout_is_fast_low_hp_and_dodges_in_bursts_along_the_path() -> void:
	var scout := _spawn("scout")
	var vis := scout.get_visual()
	check_almost_eq(scout.max_health, 24.0, 0.001, "Schneespäher: 24 LP")
	check_almost_eq(scout.move_speed, GameData.px(76.0), 0.0001, "Schneespäher: 76 px/s")
	check_eq(scout.get_behavior(), "scout")
	check(scout is PathFollow3D and scout.get_parent() == _game.map.path, "Späher bleibt im PathFollow3D-Pfad")
	check(vis.has_model(), "Späher nutzt sein eigenes Modell")
	# Bis kurz vor dem ersten Ausweichschub (1,1 s) läuft er mit vollem Tempo auf dem Pfad.
	_step(scout, 1.0)
	check_almost_eq(scout.progress, scout.move_speed * 1.0, 0.01, "erstes Ausweichen startet erst nach 1,1 s")
	check_eq(scout.get_dodge_count(), 0)
	# Über sechs Sekunden: mindestens zwei kurze Ausweichschübe, Tempo-Boost, Pfad bleibt intakt.
	var dodge_frames := 0
	var boosted_frames := 0
	var pose_frames := 0
	var prev_progress := scout.progress
	var path_ok := true
	var monotonic := true
	var max_weave := 0.0
	for i in 300:
		scout.advance(1.0 / 60.0)
		if scout.progress < prev_progress - 0.0001:
			monotonic = false
		prev_progress = scout.progress
		if scout.get_parent() != _game.map.path or not (scout is PathFollow3D):
			path_ok = false
		if scout.is_dodging():
			dodge_frames += 1
			if scout.get_current_speed() > scout.move_speed * 1.2:
				boosted_frames += 1
		if vis.is_dodge_pose_active():
			pose_frames += 1
		max_weave = maxf(max_weave, absf(vis.get_dodge_offset()))
	check(path_ok, "Pfadstruktur bleibt während des Ausweichens unverändert")
	check(monotonic, "Fortschritt entlang des Pfades bleibt monoton")
	check(scout.get_dodge_count() >= 2, "mehrere Ausweichschübe in 6 s (%d)" % scout.get_dodge_count())
	check(dodge_frames > 10 and dodge_frames < 120, "Ausweichen bleibt kurz und gelegentlich (%d Frames)" % dodge_frames)
	check(boosted_frames > 10, "Späher wird während des Ausweichschubs schneller")
	check(pose_frames > 5, "eigene Ausweichanimation wird ausgelöst")
	check(max_weave > 0.01, "laterale Ausweichbewegung ist sichtbar (%.2f m)" % max_weave)
	# Position bleibt auf der Pfadkurve (kein Verlassen des Pfades).
	var curve := _game.map.path.curve
	var on_curve := curve.sample_baked(scout.progress)
	check(scout.global_position.distance_to(_game.map.path.global_transform * on_curve) < 0.05, "Späher bleibt auf der Pfadkurve")
	# Ein Ausweichschub endet von selbst wieder (nächster Start erst nach Abklingen + Intervall).
	check(not scout.is_dodging(), "Ausweichschub ist beendet")
	_step(scout, 0.5)
	check(not scout.is_dodging(), "zwischen den Schüben läuft der Späher normal")
	check(not vis.is_dodge_pose_active(), "Ausweichpose ist zurückgesetzt")


func test_scout_dodge_is_interrupted_by_force_push_lock() -> void:
	var scout := _spawn("scout")
	_step(scout, GameData.SCOUT_DODGE_FIRST + 0.05)
	check(scout.is_dodging(), "Ausweichschub läuft")
	check(scout.get_visual().is_dodge_pose_active(), "Ausweichpose aktiv")
	var count_before := scout.get_dodge_count()
	scout.interrupt_actions(0.0, 3.0)
	check(not scout.is_dodging(), "Machtstoß bricht den Ausweichschub ab")
	check_almost_eq(scout.get_action_lock_left(), 3.0, 0.001)
	_step(scout, 0.1)
	check(not scout.get_visual().is_dodge_pose_active(), "Ausweichpose endet")
	check_almost_eq(scout.get_action_lock_left(), 2.9, 0.02, "Sperre läuft")
	_step(scout, 2.5)
	check_eq(scout.get_dodge_count(), count_before, "während der Sperre kein neues Ausweichen")
	_step(scout, 1.0)
	check(scout.get_dodge_count() > count_before, "nach Ablauf der Sperre weicht der Späher wieder aus")


func test_scout_state_resets_when_pooled() -> void:
	var scout := _spawn("scout")
	_step(scout, 1.3)
	check(scout.get_dodge_count() >= 1)
	scout.take_damage(9999.0)
	check(scout.is_dying())
	scout.advance(scout.get_death_duration() + 0.1)
	check_eq(_game.get_enemy_pool_active_count(), 0, "Späher zurück im Pool")
	var again := _game.spawn_enemy("scout", 1, 1.0, 1.0, 0)
	again.set_physics_process(false)
	check_eq(again.get_dodge_count(), 0, "Ausweichzähler wird bei Wiederverwendung zurückgesetzt")
	check(not again.is_dodging())
	check_almost_eq(again.health, 24.0, 0.001)


# --- Schildträger ----------------------------------------------------------------------

func test_shield_bearer_aura_protects_allies_but_not_itself() -> void:
	var bearer := _spawn("shield_bearer", 20.0)
	var ally := _spawn("stormtrooper", 20.5, 4.0)
	var far_ally := _spawn("stormtrooper", _progress_far_from(bearer.global_position, 8.0), 4.0)
	check_eq(bearer.get_behavior(), "shield")
	check_eq(bearer.get_shield_state(), "active")
	check_almost_eq(bearer.get_shield_max_energy(), 110.0, 0.001)
	check(_game.get_aura_sources().has(bearer), "Schildträger ist Aura-Quelle")
	# Verbündeter in Reichweite: 35 % weniger Schaden (flache Panzerung zuerst, hier 0).
	var hp_ally := ally.health
	var applied_ally := _game._apply_damage(ally, 20.0, "blaster", null)
	check_almost_eq(applied_ally, 13.0, 0.001, "Aura reduziert Schaden um 35 %")
	check_almost_eq(ally.health, hp_ally - 13.0, 0.001)
	# Außerhalb der Aura: voller Schaden.
	var applied_far := _game._apply_damage(far_ally, 20.0, "blaster", null)
	check_almost_eq(applied_far, 20.0, 0.001, "außerhalb der Aura kein Schutz")
	# Der Schildträger selbst erhält keine Aura-Reduktion, sondern nutzt seinen Energieschild.
	var hp_bearer := bearer.health
	var applied_self := _game._apply_damage(bearer, 20.0, "blaster", null)
	check_almost_eq(applied_self, 8.1, 0.001, "eigener Schild: 20 - 2 Panzerung = 18, davon 55 % absorbiert")
	check_almost_eq(bearer.health, hp_bearer - 8.1, 0.001)
	check_almost_eq(bearer.get_shield_energy(), 110.0 - 18.0, 0.001)
	# Zweiter Schildträger in Reichweite stapelt die Aura nicht.
	_spawn("shield_bearer", 21.0)
	_game._update_support_units(0.0)
	check_eq(_game.get_aura_sources().size(), 2)
	var hp_ally2 := ally.health
	var applied_stacked := _game._apply_damage(ally, 20.0, "blaster", null)
	check_almost_eq(applied_stacked, 13.0, 0.001, "Aura stapelt sich nicht")


func test_shield_bearer_shield_weakens_overloads_and_recovers() -> void:
	var bearer := _spawn("shield_bearer", 20.0)
	var vis := bearer.get_visual()
	var ally := _spawn("stormtrooper", 20.4, 4.0)
	var states: Array[String] = []
	bearer.shield_state_changed.connect(func(_e: Enemy, state: String) -> void: states.append(state))
	_step(bearer, 0.05)
	check(vis.is_shield_dome_visible(), "sichtbarer Schild-Effekt bei aktivem Schild")
	# Ionenangriff zieht 2,2-fache Energie und schwächt den Schild schnell.
	var hp := bearer.health
	var ion_applied := _game._apply_damage(bearer, 20.0, "ion", null, {"ion_bonus": 2.0})
	# 20 * 2 = 40, -2 Panzerung = 38; 55 % absorbiert -> 17,1 durch; Energie 110 - 38*2,2 = 26,4.
	check_almost_eq(ion_applied, 17.1, 0.001)
	check_almost_eq(bearer.health, hp - 17.1, 0.001)
	check_almost_eq(bearer.get_shield_energy(), 26.4, 0.001)
	check_eq(bearer.get_shield_state(), "weakened", "unter 35 % Energie: geschwächt")
	check(states.has("weakened"), "Zustandswechsel geschwächt wird gemeldet")
	_step(bearer, 0.05)
	check_eq(vis.get_shield_state(), "weakened", "Visual zeigt geschwächten Schild")
	# Geschwächt: nur noch 25 % Absorption; zwischen den Treffern regeneriert der Schild (11/s).
	var energy_weakened := 26.4 + 11.0 * 0.05
	check_almost_eq(bearer.get_shield_energy(), energy_weakened, 0.01, "leichte Regeneration im geschwächten Zustand")
	var hp2 := bearer.health
	var weak_applied := _game._apply_damage(bearer, 20.0, "blaster", null)
	check_almost_eq(weak_applied, 13.5, 0.001, "geschwächt: 18 - 25 % = 13,5")
	check_almost_eq(bearer.health, hp2 - 13.5, 0.001)
	check_almost_eq(bearer.get_shield_energy(), energy_weakened - 18.0, 0.01)
	# Nächster Treffer leert die Energie: Überlast, Aura und Puffer fallen aus.
	_game._apply_damage(bearer, 20.0, "blaster", null)
	check_eq(bearer.get_shield_state(), "disabled", "Schild überlastet")
	check(states.has("disabled"), "Überlast wird gemeldet")
	check_almost_eq(bearer.get_overload_time_left(), GameData.SHIELD_OVERLOAD_TIME, 0.01)
	_step(bearer, 0.05)
	check(not vis.is_shield_dome_visible(), "deaktivierter Schild ist nicht mehr sichtbar")
	check_eq(vis.get_shield_state(), "disabled")
	# Deaktiviert: Aura schützt nicht mehr, der Träger nimmt vollen Schaden.
	_game._update_support_units(0.0)
	check(not _game.get_aura_sources().has(bearer), "überlasteter Schildträger liefert keine Aura")
	var ally_hp := ally.health
	check_almost_eq(_game._apply_damage(ally, 20.0, "blaster", null), 20.0, 0.001, "kein Auraschutz bei deaktiviertem Schild")
	check_almost_eq(ally.health, ally_hp - 20.0, 0.001)
	var hp3 := bearer.health
	check_almost_eq(_game._apply_damage(bearer, 10.0, "blaster", null), 8.0, 0.001, "kein Schildpuffer bei Überlast")
	check_almost_eq(bearer.health, hp3 - 8.0, 0.001)
	# Erholung nach der Überlastzeit: Schild kehrt mit 40 % Energie zurück, Aura wirkt wieder.
	_step(bearer, GameData.SHIELD_OVERLOAD_TIME + 0.05)
	check_eq(bearer.get_shield_state(), "active", "Schild erholt sich")
	check(states.has("active"), "Reaktivierung wird gemeldet")
	var energy_recovered := bearer.get_shield_energy()
	check(energy_recovered >= 44.0 and energy_recovered <= 45.0, "Schild kehrt mit 40 % Energie zurück und regeneriert leicht (" + str(energy_recovered) + ")")
	# Für die Aura-Prüfung zurück neben den Verbündeten stellen (der Träger ist während der Erholung gelaufen).
	bearer.progress = 20.0
	_game._update_support_units(0.0)
	check(_game.get_aura_sources().has(bearer), "Aura ist nach der Erholung wieder aktiv")
	check_almost_eq(_game._apply_damage(ally, 20.0, "blaster", null), 13.0, 0.001, "Auraschutz wieder aktiv")
	check(bearer.is_alive(), "Schildträger überlebt den Test")


func test_shield_bearer_state_resets_when_pooled() -> void:
	var bearer := _spawn("shield_bearer", 20.0)
	_game._apply_damage(bearer, 60.0, "ion", null, {"ion_bonus": 2.0})
	_game._apply_damage(bearer, 60.0, "ion", null, {"ion_bonus": 2.0})
	check_eq(bearer.get_shield_state(), "disabled")
	bearer.take_damage(9999.0)
	bearer.advance(bearer.get_death_duration() + 0.1)
	check_eq(_game.get_enemy_pool_active_count(), 0)
	var again := _game.spawn_enemy("shield_bearer", 1, 1.0, 1.0, 0)
	again.set_physics_process(false)
	check_eq(again.get_shield_state(), "active", "Schildzustand wird beim Pooling zurückgesetzt")
	check_almost_eq(again.get_shield_energy(), 110.0, 0.001)


# --- Feldtechniker ---------------------------------------------------------------------

func test_technician_repairs_at_limited_rate_with_finite_reserve() -> void:
	var walker := _spawn("atSt", 20.0)
	var tech := _spawn("technician", 20.5)
	check_eq(tech.get_behavior(), "technician")
	check(not GameData.is_mechanical("technician"))
	check_almost_eq(tech.get_repair_reserve(), GameData.REPAIR_RESERVE, 0.001)
	walker.take_damage(100.0)
	check_almost_eq(walker.health, 50.0, 0.001, "AT-ST auf 50 von 150 LP")
	check(_game.get_aura_sources().is_empty())
	# 1 s Reparatur: volle Rate 16 LP/s, Reserve sinkt um die geheilten LP.
	_game._update_support_units(1.0)
	check_almost_eq(walker.health, 66.0, 0.001, "Reparaturrate 16 LP/s")
	check_almost_eq(tech.get_repair_reserve(), GameData.REPAIR_RESERVE - 16.0, 0.001)
	check(tech.is_repairing(), "Techniker repariert sichtbar")
	check(tech.get_visual().is_repair_fx_visible(), "Reparaturstrahl ist sichtbar")
	# Kürzerer Schritt heilt anteilig (keine Sprünge).
	_game._update_support_units(0.25)
	check_almost_eq(walker.health, 70.0, 0.001)
	# Keine Heilung über maximale LP hinaus.
	_game._update_support_units(100.0)
	check_almost_eq(walker.health, walker.max_health, 0.001, "keine Heilung über max. LP")
	check(not tech.is_repairing(), "bei vollen LP keine Reparatur")
	check_almost_eq(tech.get_repair_reserve(), GameData.REPAIR_RESERVE - 100.0, 0.001, "Reserve nur um tatsächlich geheilte LP verbraucht")
	# Reserve begrenzt die Gesamtheilung: kein unendliches Nachheilen.
	walker.take_damage(140.0)
	check_almost_eq(walker.health, 10.0, 0.001)
	_game._update_support_units(1000.0)
	check_almost_eq(walker.health, 130.0, 0.001, "Reserve (120 LP) begrenzt die Heilung")
	check_almost_eq(tech.get_repair_reserve(), 0.0, 0.001)
	check(not tech.can_repair(), "leere Reserve: keine weitere Reparatur")
	check(not tech.is_repairing())
	check(not tech.get_visual().is_repair_fx_visible())
	_game._update_support_units(10.0)
	check_almost_eq(walker.health, 130.0, 0.001, "keine Heilung ohne Reserve")


func test_technician_ignores_infantry_and_enemies_out_of_range() -> void:
	var tech := _spawn("technician", 20.0)
	var scout := _spawn("scout", 20.3, 4.0)
	var far_walker := _spawn("atSt", _progress_far_from(tech.global_position, 6.0))
	scout.take_damage(40.0)
	far_walker.take_damage(100.0)
	var scout_hp := scout.health
	var walker_hp := far_walker.health
	_game._update_support_units(1.0)
	check_almost_eq(scout.health, scout_hp, 0.001, "Infanterie wird nicht repariert")
	check_almost_eq(far_walker.health, walker_hp, 0.001, "AT-ST außerhalb der Reparaturreichweite wird nicht repariert")
	check(not tech.is_repairing())
	check_almost_eq(tech.get_repair_reserve(), GameData.REPAIR_RESERVE, 0.001, "keine Reserve verbraucht")
	# Techniker reparieren sich auch nicht gegenseitig (keine Mechanik).
	var tech2 := _spawn("technician", 20.4)
	tech.take_damage(30.0)
	var tech_hp := tech.health
	_game._update_support_units(1.0)
	check_almost_eq(tech.health, tech_hp, 0.001)
	check(not tech2.is_repairing())


func test_technician_repair_is_interrupted_by_ion_damage() -> void:
	var walker := _spawn("atSt", 20.0)
	var tech := _spawn("technician", 20.5)
	walker.take_damage(100.0)
	_game._update_support_units(1.0)
	check(tech.is_repairing(), "Reparatur läuft")
	var hp_before := walker.health
	# Ionentreffer auf den Techniker unterbricht die Reparatur (2,5 s).
	var applied := _game._apply_damage(tech, 10.0, "ion", null, {"ion_bonus": 2.0})
	check_almost_eq(applied, 19.0, 0.001, "20 - 1 Panzerung")
	check(tech.is_alive())
	check(not tech.is_repairing(), "Reparatur sofort gestoppt")
	check(tech.is_repair_interrupted(), "Techniker ist unterbrochen")
	check(not tech.can_repair())
	check_almost_eq(tech.get_repair_interrupt_left(), GameData.REPAIR_INTERRUPT_TIME, 0.001)
	check(not tech.get_visual().is_repair_fx_visible(), "Reparaturstrahl verschwindet")
	_game._update_support_units(1.0)
	check_almost_eq(walker.health, hp_before, 0.001, "während der Unterbrechung keine Heilung")
	tech.advance(1.0)
	tech.progress = 20.5
	check(tech.is_repair_interrupted(), "Unterbrechung läuft noch")
	_game._update_support_units(1.0)
	check_almost_eq(walker.health, hp_before, 0.001)
	tech.advance(1.6)
	tech.progress = 20.5
	check(not tech.is_repair_interrupted(), "Unterbrechung abgelaufen")
	check(tech.can_repair())
	_game._update_support_units(1.0)
	check_almost_eq(walker.health, hp_before + 16.0, 0.001, "Reparatur läuft nach der Unterbrechung weiter")
	check(tech.is_repairing())


func test_intro_hints_are_queued_once_per_enemy_type() -> void:
	_game.hud.clear_toast_queue()
	# Sichtbaren Toast setzen, damit neue Hinweise deterministisch in die Warteschlange gehen.
	_game.hud.toast("Test")
	check(_game.hud.is_toast_visible())
	check_eq(_game.hud.get_toast_queue_size(), 0)
	var first := _spawn("scout")
	check_eq(_game.hud.get_toast_queue_size(), 1, "Hinweis beim ersten Schneespäher")
	_spawn("scout")
	check_eq(_game.hud.get_toast_queue_size(), 1, "kein zweiter Hinweis für denselben Typ")
	_spawn("stormtrooper")
	check_eq(_game.hud.get_toast_queue_size(), 1, "Sturmtruppler (bekannter Typ) ohne Einführungshinweis")
	_spawn("shield_bearer")
	check_eq(_game.hud.get_toast_queue_size(), 2, "Hinweis beim ersten Schildträger")
	_spawn("technician")
	check_eq(_game.hud.get_toast_queue_size(), 3, "Hinweis beim ersten Feldtechniker")
	_spawn("atAt")
	check_eq(_game.hud.get_toast_queue_size(), 4, "Hinweis beim ersten AT-AT-Boss")
	check_eq(_game.hud.get_toast_text(), "Test", "laufender Toast bleibt unangetastet")
	check(first.is_alive())
	_spawn("shield_bearer")
	_spawn("technician")
	_spawn("atAt")
	check_eq(_game.hud.get_toast_queue_size(), 4, "keine Wiederholungen bei weiteren Gegnern")
	_game.hud.clear_toast_queue()
	check_eq(_game.hud.get_toast_queue_size(), 0)
	_spawn("scout")
	check_eq(_game.hud.get_toast_queue_size(), 0, "auch später kein zweiter Hinweis")
