extends TestCase
## Tests der vier aktiven Spezialfähigkeiten (Kampfsystem-Overhaul):
## Präzisionssalve (501st), Ionen-EMP (212th), Doppelklingenwirbel (Ahsoka), Machtstoß (Anakin)
## inklusive Abklingzeit, HUD-Knopf, X-Taste, Animationsauslösung und Pfadintegrität.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_abilities_settings.cfg"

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


func _path_point(distance: float) -> Vector3:
	var path := _game.map.path
	return path.global_transform * path.curve.sample_baked(clampf(distance, 0.0, path.curve.get_baked_length()))


func _progress_far_from(origin: Vector3, min_dist: float = 9.0) -> float:
	var length: float = _game.map.path.curve.get_baked_length()
	var p := 0.0
	while p <= length:
		var q := _path_point(p)
		if Vector2(q.x - origin.x, q.z - origin.z).length() >= min_dist:
			return p
		p += 0.5
	return length


func _free_point_near(point: Vector3, min_r: float = 1.5, max_r: float = 3.4) -> Variant:
	var base := Vector2(point.x, point.z)
	var r := min_r
	while r <= max_r + 0.001:
		for i in 24:
			var ang := TAU * float(i) / 24.0
			var cand := base + Vector2(cos(ang), sin(ang)) * r
			if _game.can_place_at(cand):
				return cand
		r += 0.2
	return null


## Sucht rund um ratio einen Pfadpunkt mit freiem Bauplatz direkt daneben.
func _build_spot(ratio: float = 0.4) -> Dictionary:
	var length: float = _game.map.path.curve.get_baked_length()
	var base := length * ratio
	for off in range(0, 80):
		for dir in [1.0, -1.0]:
			var p: float = base + dir * float(off) * 0.5
			if p < 4.0 or p > length - 4.0:
				continue
			var fp: Variant = _free_point_near(_path_point(p))
			if fp != null:
				return {"progress": p, "point": fp as Vector2}
	return {}


func _build_tower(type: String, spot: Dictionary) -> Tower:
	_game.economy.earn(1000)
	var ok := _game.place_tower_at(spot["point"], type)
	check(ok, "%s muss am freien Platz neben dem Pfad baubar sein" % type)
	var tower := _game.towers_root.get_child(_game.towers_root.get_child_count() - 1) as Tower
	return tower


func _spawn(type: String, progress: float, hp_mult: float = 1.0, variant: int = 0) -> Enemy:
	var enemy := _game.spawn_enemy(type, 1, hp_mult, 1.0, variant)
	enemy.set_physics_process(false)
	enemy.progress = progress
	return enemy


func _freeze_normal_attacks(tower: Tower) -> void:
	# Nur für die Testisolation: verhindert normale Angriffe zwischen den Fähigkeits-Ticks.
	tower._attack_cooldown = 10.0


func _active_projectiles() -> Array[Projectile]:
	var out: Array[Projectile] = []
	for child in _game.projectile_pool.get_node("Projectiles").get_children():
		var p := child as Projectile
		if p != null and p.is_active():
			out.append(p)
	return out


func _advance_projectiles_until_done(max_steps: int = 400) -> int:
	var steps := 0
	while steps < max_steps and _game.projectile_pool.active_count() > 0:
		for p in _active_projectiles():
			p.advance(1.0 / 60.0)
		steps += 1
	return steps


func _press_key(keycode: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode as Key
	ev.pressed = true
	_game._unhandled_input(ev)


# --- Daten & UI --------------------------------------------------------------------------

func test_all_four_units_have_distinct_abilities_with_sounds_and_hud_button() -> void:
	var ids: Array[String] = []
	var names: Array[String] = []
	var events := AudioDefs.events()
	for type in GameData.tower_types():
		check(AbilityData.has_ability(type), "%s hat eine aktive Fähigkeit" % type)
		var def := AbilityData.def(type)
		check(not str(def.get("name", "")).is_empty(), "%s: Fähigkeitsname" % type)
		check(not str(def.get("desc", "")).is_empty(), "%s: Beschreibung" % type)
		check(float(def.get("cooldown", 0.0)) >= 10.0, "%s: Abklingzeit" % type)
		var snd := str(def.get("sound", ""))
		check(not snd.is_empty() and events.has(snd), "%s: eigener Fähigkeitssound (%s)" % [type, snd])
		ids.append(str(def.get("id", "")))
		names.append(AbilityData.ability_name(type))
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			check(ids[i] != ids[j], "Fähigkeits-IDs eindeutig")
			check(names[i] != names[j], "Fähigkeitsnamen eindeutig")
	check(events.has("ability_ready"), "Bereitschaftssound registriert")
	check_eq(AbilityData.tick_count("clone_trooper"), 5, "Präzisionssalve: 5 Schüsse")
	check_eq(AbilityData.tick_count("ahsoka"), 3, "Doppelklingenwirbel: 3 Trefferwellen")
	check_eq(AbilityData.tick_count("anakin"), 1)
	check_eq(AbilityData.tick_count("clone_heavy"), 1)
	# HUD-Knopf im Einheitenpanel.
	var spot := _build_spot()
	check(not spot.is_empty(), "Bauplatz gefunden")
	if spot.is_empty():
		return
	var tower := _build_tower("ahsoka", spot)
	check(_game.hud.ability_pressed.get_connections().size() > 0, "HUD-Fähigkeitssignal ist verbunden")
	_game.set_selected_tower(tower)
	check(_game.hud.get_ability_button_visible(), "Fähigkeitsknopf erscheint bei ausgewähltem Trupp")
	check_eq(_game.hud.get_ability_button_text(), "Fähigkeit: Doppelklingenwirbel [X] · Bereit")
	check(not _game.hud.get_ability_button().disabled, "Knopf ist bereit")
	check_eq(_game.hud.get_ability_button().text, _game.hud.get_ability_button_text())
	_game.set_selected_tower(null)
	_game.set_selected_tower(tower)
	check_eq(_game.hud.get_ability_button_text(), "Fähigkeit: Doppelklingenwirbel [X] · Bereit")


# --- 501st: Präzisionssalve -----------------------------------------------------------------

func test_clone_trooper_precision_salvo_fires_five_fast_piercing_shots() -> void:
	var spot := _build_spot()
	check(not spot.is_empty())
	if spot.is_empty():
		return
	var tower := _build_tower("clone_trooper", spot)
	var d := float(spot["progress"])
	var target := _spawn("atSt", d, 5.0)
	check_almost_eq(target.max_health, 750.0, 0.001)
	_freeze_normal_attacks(tower)
	_game.set_selected_tower(tower)
	check(tower.is_ability_ready())
	check_eq(tower.get_ability_block_reason(), "")
	var hp0 := target.health
	check(_game.use_selected_ability(), "Präzisionssalve startet")
	check(tower.is_ability_active(), "Fähigkeit läuft")
	check_almost_eq(tower.ability_cooldown_left, 14.0, 0.001, "Abklingzeit beginnt mit 14 s")
	check(tower.get_visual().is_flash_visible(), "Mündungsfeuer der Schussanimation sichtbar")
	# Erster Schuss fällt sofort (Tick 0).
	check_eq(_game.projectile_pool.active_count(), 1, "erster Salvenschuss sofort")
	var first: Projectile = null
	var active := _active_projectiles()
	if not active.is_empty():
		first = active[0]
	check_not_null(first)
	if first != null:
		check_eq(first.get_kind(), "blaster")
		check_eq(first.get_target(), target, "Salve zielt auf das gewählte Ziel")
		check_almost_eq(first.get_damage(), 9.0 * 1.5, 0.001, "+50 % Schaden")
		check_almost_eq(first.get_speed(), 16.5 * 1.45, 0.01, "Hochgeschwindigkeitsschuss")
		check_almost_eq(first.get_armor_pierce(), 0.4, 0.001, "40 % Panzerungsdurchdringung")
	# Vier weitere Schüsse im Takt von 0,16 s.
	for i in 4:
		tower.advance(0.165)
		check_eq(_game.projectile_pool.active_count(), i + 2, "Schuss %d abgefeuert" % (i + 2))
	check(not tower.is_ability_active(), "Salve nach fünf Schüssen beendet")
	for p in _active_projectiles():
		check_eq(p.get_kind(), "blaster")
		check_almost_eq(p.get_damage(), 13.5, 0.001)
		check_almost_eq(p.get_armor_pierce(), 0.4, 0.001)
	# Alle fünf Treffer: 13,5 - 3 * 0,6 = 11,7 je Schuss.
	var steps := _advance_projectiles_until_done()
	check(steps < 400, "alle Projektile kommen an")
	check_eq(_game.projectile_pool.active_count(), 0)
	check_almost_eq(target.health, hp0 - 5.0 * 11.7, 0.01, "fünf Treffer mit je 11,7 Schaden")
	check(target.is_alive())
	check_eq(tower.kills, 0)
	# HUD zeigt die Abklingzeit und sperrt den Knopf.
	check(_game.hud.get_ability_button_text().begins_with("Fähigkeit: Präzisionssalve [X] · "), "HUD nennt die Fähigkeit")
	check(_game.hud.get_ability_button_text().contains(" s"), "HUD zeigt Restzeit")
	check(_game.hud.get_ability_button().disabled, "Knopf während der Abklingzeit gesperrt")
	check_eq(tower.get_ability_block_reason(), "cooldown")
	check(not _game.use_selected_ability(), "zweite Nutzung während der Abklingzeit abgelehnt")


func test_precision_salvo_needs_a_target_and_returns_after_cooldown() -> void:
	var spot := _build_spot()
	check(not spot.is_empty())
	if spot.is_empty():
		return
	var tower := _build_tower("clone_trooper", spot)
	var d := float(spot["progress"])
	_freeze_normal_attacks(tower)
	_game.set_selected_tower(tower)
	_game.hud.clear_toast_queue()
	# Ohne Ziel in Reichweite: klarer Blockgrund, keine Abklingzeit, Rückmeldung.
	check_eq(tower.get_ability_block_reason(), "no_target")
	check_eq(_game.hud.get_ability_button_text(), "Fähigkeit: Präzisionssalve [X] · Kein Ziel")
	check(_game.hud.get_ability_button().disabled, "Knopf ohne Ziel gesperrt")
	check(not _game.use_selected_ability(), "ohne Ziel nicht nutzbar")
	check_eq(tower.ability_cooldown_left, 0.0, "keine Abklingzeit ohne Einsatz")
	check(_game.hud.get_toast_text().contains("kein Ziel in Reichweite"), "Hinweis auf fehlendes Ziel")
	# Ziel erscheint: Fähigkeit ist nutzbar.
	var target := _spawn("atSt", d, 6.0)
	check(tower.is_ability_ready())
	check(_game.use_selected_ability(), "mit Ziel in Reichweite startet die Salve")
	check_almost_eq(tower.ability_cooldown_left, 14.0, 0.001)
	for i in 4:
		tower.advance(0.165)
	_advance_projectiles_until_done()
	check(target.is_alive())
	check_eq(tower.get_ability_block_reason(), "cooldown")
	# Ziel entfernen, Abklingzeit ablaufen lassen: danach wieder einsatzbereit.
	target.take_damage(99999.0)
	target.advance(3.0)
	_game.projectile_pool.cancel_all()
	tower.advance(13.0)
	check(tower.ability_cooldown_left > 0.0, "kurz vor Ablauf noch gesperrt")
	check_eq(tower.get_ability_block_reason(), "cooldown")
	tower.advance(0.5)
	check_almost_eq(tower.ability_cooldown_left, 0.0, 0.001, "Abklingzeit abgelaufen")
	check_eq(tower.get_ability_block_reason(), "no_target", "ohne Ziel wieder gesperrt, aber nicht abklingend")
	var target2 := _spawn("atSt", d, 6.0)
	check(tower.is_ability_ready())
	check(_game.use_selected_ability(), "nach Ablauf erneut einsetzbar")
	check(target2.health > 0.0)


# --- Ahsoka: Doppelklingenwirbel -------------------------------------------------------------

func test_ahsoka_whirl_hits_surrounding_enemies_three_times_with_dual_blades() -> void:
	var spot := _build_spot()
	check(not spot.is_empty())
	if spot.is_empty():
		return
	var tower := _build_tower("ahsoka", spot)
	var d := float(spot["progress"])
	var e1 := _spawn("stormtrooper", d - 0.4, 4.0)
	var e2 := _spawn("stormtrooper", d, 4.0)
	var e3 := _spawn("stormtrooper", d + 0.4, 4.0)
	var far := _spawn("stormtrooper", _progress_far_from(tower.global_position, 9.0), 4.0)
	check_almost_eq(e2.max_health, 136.0, 0.001)
	_freeze_normal_attacks(tower)
	_game.set_selected_tower(tower)
	var tv := tower.get_visual()
	var rig = tv._ahsoka_rig
	check_not_null(rig, "Ahsoka-Rig vorhanden")
	if rig != null:
		check(bool(rig._clips.has("whirl_dual")), "eigener Wirbel-Clip vorhanden")
		check(bool(rig._clips.has("obi_spin_high")), "bestehender rechter Lichtschwert-Spin bleibt erhalten")
	check_eq(_game.hud.get_ability_button_text(), "Fähigkeit: Doppelklingenwirbel [X] · Bereit")
	check(_game.use_selected_ability(), "Doppelklingenwirbel startet")
	check(tower.is_ability_active(), "Wirbel läuft (mehrere Trefferwellen)")
	check_almost_eq(tower.ability_cooldown_left, 16.0, 0.001)
	check(tv.is_ability_animating(), "Fähigkeitsanimation läuft")
	if rig != null:
		check(bool(rig.is_whirling()), "Wirbel-Choreografie aktiv")
		check_eq(rig.get_active_clip_name(), "whirl_dual", "beide Klingen kreisen im eigenen Clip")
	check_eq(_game.hud.get_ability_button_text(), "Fähigkeit: Doppelklingenwirbel [X] · Aktiv")
	check(_game.hud.get_ability_button().disabled, "Knopf während der aktiven Fähigkeit gesperrt")
	# Welle 1 (×0,8): 26 * 0,8 = 20,8 je Gegner.
	check_almost_eq(e1.health, 136.0 - 20.8, 0.001, "Welle 1 trifft Gegner 1")
	check_almost_eq(e2.health, 136.0 - 20.8, 0.001, "Welle 1 trifft Gegner 2")
	check_almost_eq(e3.health, 136.0 - 20.8, 0.001, "Welle 1 trifft Gegner 3")
	check_almost_eq(far.health, 136.0, 0.001, "Gegner außerhalb des Radius bleibt unversehrt")
	# Welle 2 (×1,0): +26,0.
	tower.advance(0.16)
	check_almost_eq(e2.health, 136.0 - 20.8 - 26.0, 0.001, "Welle 2 trifft")
	check_almost_eq(e1.health, e2.health, 0.001)
	check_almost_eq(e3.health, e2.health, 0.001)
	check_eq(_game.projectile_pool.active_count(), 0, "Wirbel ist Nahkampf ohne Projektile")
	# Welle 3 (×1,2): +31,2; danach endet die Fähigkeit.
	tower.advance(0.16)
	check_almost_eq(e2.health, 136.0 - 20.8 - 26.0 - 31.2, 0.001, "Welle 3 trifft härter")
	check_almost_eq(e1.health, e2.health, 0.001)
	check_almost_eq(e3.health, e2.health, 0.001)
	check(not tower.is_ability_active(), "drei Wellen beendet")
	check(e1.is_alive() and e2.is_alive() and e3.is_alive())
	check_almost_eq(far.health, 136.0, 0.001)
	# Animationsende und HUD-Abklingzeit.
	tower.advance(0.8)
	check(not tv.is_ability_animating(), "Fähigkeitsanimation abgeschlossen")
	check(tower.get_ability_cooldown_left() > 10.0, "Abklingzeit läuft")
	check(_game.hud.get_ability_button_text().contains("Doppelklingenwirbel") and _game.hud.get_ability_button_text().contains(" s"), "HUD zeigt Restzeit")
	check(_game.hud.get_ability_button().disabled)


# --- Anakin: Machtstoß ----------------------------------------------------------------------

func test_anakin_force_push_damages_slows_and_interrupts_without_moving_enemies() -> void:
	var spot := _build_spot()
	check(not spot.is_empty())
	if spot.is_empty():
		return
	var tower := _build_tower("anakin", spot)
	var d := float(spot["progress"])
	var scout := _spawn("scout", d, 3.0)
	var tech := _spawn("technician", d + 0.3, 3.0)
	var walker := _spawn("atSt", d + 0.3, 5.0)
	var far := _spawn("atSt", _progress_far_from(tower.global_position, 9.0), 2.0)
	check_almost_eq(scout.max_health, 72.0, 0.001)
	# Techniker repariert gerade; Späher ist mitten im Ausweichschub.
	walker.take_damage(300.0)
	_game._update_support_units(0.5)
	check(tech.is_repairing(), "Techniker repariert vor dem Stoß")
	scout.advance(GameData.SCOUT_DODGE_FIRST + 0.05)
	check(scout.is_dodging(), "Späher weicht vor dem Stoß aus")
	_freeze_normal_attacks(tower)
	_game.set_selected_tower(tower)
	var tv := tower.get_visual()
	# Ausgangszustand für die Pfadprüfung.
	var scout_pos := scout.global_position
	var scout_prog := scout.progress
	var tech_pos := tech.global_position
	var tech_prog := tech.progress
	var walker_pos := walker.global_position
	var walker_prog := walker.progress
	var walker_hp := walker.health
	var far_hp := far.health
	check_eq(_game.hud.get_ability_button_text(), "Fähigkeit: Machtstoß [X] · Bereit")
	check(_game.use_selected_ability(), "Machtstoß startet")
	check_almost_eq(tower.ability_cooldown_left, 17.0, 0.001)
	check(tv.is_ability_animating(), "Machtstoß-Animation (Stoßpose) läuft")
	check(not tower.is_ability_active(), "Machtstoß ist ein einmaliger Impuls")
	# Schaden: 34 * 1,7 = 57,8; Durchdringung 30 %.
	check_almost_eq(scout.health, 72.0 - 57.8, 0.001, "Späher: 57,8 Schaden (Panzerung 0)")
	check_almost_eq(scout.get_slow_factor(), 0.5, 0.001, "Späher auf 50 % Tempo verlangsamt")
	check_almost_eq(scout.get_slow_time_left(), 2.0, 0.001)
	check_almost_eq(scout.get_current_speed(), scout.move_speed * 0.5, 0.01)
	check_almost_eq(tech.health, 174.0 - (57.8 - 1.0 * 0.7), 0.001, "Techniker: Panzerung 1, 30 % durchdrungen")
	check_almost_eq(walker.health, walker_hp - (57.8 - 3.0 * 0.7), 0.001, "AT-ST: Panzerung 3, 30 % durchdrungen")
	check(not walker.is_ion_weak(), "Machtstoß ist kein Ionenschaden")
	# Unterbrechung: Ausweichen und Reparatur gestoppt, 3 s gesperrt.
	check(not scout.is_dodging(), "Ausweichschub abgebrochen")
	check_almost_eq(scout.get_action_lock_left(), 3.0, 0.001, "Späher 3 s ausweichgesperrt")
	check(not tech.is_repairing(), "Reparatur unterbrochen")
	check(tech.is_repair_interrupted(), "Techniker reparaturgesperrt")
	check_almost_eq(tech.get_repair_interrupt_left(), 3.0, 0.001, "Reparatur 3 s gesperrt")
	check(not tech.can_repair())
	check_almost_eq(tech.get_slow_factor(), 0.5, 0.001, "Techniker ebenfalls verlangsamt")
	check_almost_eq(walker.get_slow_factor(), 0.5, 0.001, "AT-ST verlangsamt")
	# Pfadintegrität: keine Verschiebung, PathFollow3D unverändert.
	for enemy in [scout, tech, walker]:
		check(enemy is PathFollow3D and enemy.get_parent() == _game.map.path, "Gegner bleibt im PathFollow3D-Pfad")
	check_almost_eq(scout.progress, scout_prog, 0.0001, "Späher-Fortschritt unverändert")
	check_almost_eq(tech.progress, tech_prog, 0.0001, "Techniker-Fortschritt unverändert")
	check_almost_eq(walker.progress, walker_prog, 0.0001, "AT-ST-Fortschritt unverändert")
	check(scout.global_position.distance_to(scout_pos) < 0.001, "Späher nicht vom Pfad geschoben")
	check(tech.global_position.distance_to(tech_pos) < 0.001, "Techniker nicht verschoben")
	check(walker.global_position.distance_to(walker_pos) < 0.001, "AT-ST nicht verschoben")
	# Die Ausweichpose blendet weich aus und ist danach zurückgesetzt.
	scout.advance(0.15)
	check(not scout.get_visual().is_dodge_pose_active(), "Ausweichpose abgeklungen")
	check(scout.is_slowed(), "Verlangsamung läuft weiter")
	# Außerhalb des Radius: kein Schaden, keine Verlangsamung.
	check_almost_eq(far.health, far_hp, 0.001)
	check(not far.is_slowed())
	# Animation endet, HUD zeigt Abklingzeit.
	tower.advance(0.9)
	check(not tv.is_ability_animating(), "Stoßpose abgeschlossen")
	check(_game.hud.get_ability_button_text().contains("Machtstoß") and _game.hud.get_ability_button_text().contains(" s"))
	check(_game.hud.get_ability_button().disabled)
	# Verlangsamung läuft wieder ab.
	scout.advance(2.1)
	check(not scout.is_slowed(), "Verlangsamung endet nach 2 s")


# --- 212th: Ionen-EMP ------------------------------------------------------------------------

func test_clone_heavy_ion_emp_damages_slows_machines_and_overloads_shield() -> void:
	var spot := _build_spot()
	check(not spot.is_empty())
	if spot.is_empty():
		return
	var tower := _build_tower("clone_heavy", spot)
	var d := float(spot["progress"])
	var walker := _spawn("atSt", d, 4.0)
	var trooper := _spawn("stormtrooper", d - 0.3, 4.0)
	var tech := _spawn("technician", d + 0.2, 3.0)
	var bearer := _spawn("shield_bearer", d + 0.4, 1.0)
	var far := _spawn("atSt", _progress_far_from(tower.global_position, 9.0), 2.0)
	check_almost_eq(walker.max_health, 600.0, 0.001)
	# Techniker repariert den beschädigten AT-ST.
	walker.take_damage(200.0)
	_game._update_support_units(0.5)
	check(tech.is_repairing(), "Techniker repariert vor dem EMP")
	var walker_hp := walker.health
	var trooper_hp := trooper.health
	var tech_hp := tech.health
	var bearer_hp := bearer.health
	var far_hp := far.health
	var walker_prog := walker.progress
	var bearer_prog := bearer.progress
	_freeze_normal_attacks(tower)
	_game.set_selected_tower(tower)
	var tv := tower.get_visual()
	check_eq(_game.hud.get_ability_button_text(), "Fähigkeit: Ionen-EMP [X] · Bereit")
	_game.hud.clear_toast_queue()
	check(_game.use_selected_ability(), "Ionen-EMP startet")
	check_almost_eq(tower.ability_cooldown_left, 18.0, 0.001)
	check(tv.is_ability_animating(), "EMP-Energieanimation läuft")
	check(not tower.is_ability_active(), "EMP ist ein einmaliger Impuls")
	# Schaden: 8 * 2,0 (Fähigkeit) * 2,0 (Ion) = 32, Panzerung flach. Der Schildträger steht in der
	# Nähe und wird als letzter getroffen: seine Aura (-35 %) schützt AT-ST, Sturmtruppler und Techniker.
	check_almost_eq(walker.health, walker_hp - (32.0 - 3.0) * 0.65, 0.001, "AT-ST: 29 Ionenschaden, 35 % Aura")
	check_almost_eq(trooper.health, trooper_hp - 32.0 * 0.65, 0.001, "Sturmtruppler: 32 Ionenschaden, 35 % Aura")
	check_almost_eq(tech.health, tech_hp - (32.0 - 1.0) * 0.65, 0.001, "Techniker: 31 Ionenschaden, 35 % Aura")
	# Mechanische Gegner werden verlangsamt, Infanterie nicht.
	check(walker.is_slowed(), "AT-ST verlangsamt")
	check_almost_eq(walker.get_slow_factor(), 0.40, 0.001, "AT-ST auf 40 % Tempo")
	check_almost_eq(walker.get_slow_time_left(), 3.0, 0.001)
	check_almost_eq(walker.get_current_speed(), walker.move_speed * 0.40, 0.01)
	check(walker.is_ion_weak(), "Ionenschwäche auf AT-ST")
	check(trooper.is_ion_weak(), "Ionenschwäche auf Infanterie")
	check(not trooper.is_slowed(), "Sturmtruppler nicht mechanisch verlangsamt")
	check(not tech.is_slowed(), "Techniker nicht mechanisch verlangsamt")
	# Reparatur gestoppt.
	check(not tech.is_repairing(), "Reparatur durch EMP gestoppt")
	check(tech.is_repair_interrupted())
	check(not tech.can_repair())
	check(not tech.get_visual().is_repair_fx_visible())
	# Schildträger: 32 - 2 = 30; Schild absorbiert 55 % (16,5), Energie -30*2,2 = -66 -> 44,
	# zusätzlicher EMP-Entzug -70 -> 0: Schild überlastet.
	check_almost_eq(bearer.health, bearer_hp - 13.5, 0.001, "Schildträger: nur 13,5 durch den Schild")
	check_eq(bearer.get_shield_state(), "disabled", "Schild durch EMP überlastet")
	check_almost_eq(bearer.get_overload_time_left(), GameData.SHIELD_OVERLOAD_TIME, 0.01)
	check(_game.hud.get_toast_queue_size() >= 1, "Überlastung wird gemeldet")
	check_almost_eq(far.health, far_hp, 0.001, "Gegner außerhalb des Radius unversehrt")
	check(not far.is_slowed())
	# Pfadintegrität.
	check(walker.get_parent() == _game.map.path and bearer.get_parent() == _game.map.path)
	check_almost_eq(walker.progress, walker_prog, 0.0001)
	check_almost_eq(bearer.progress, bearer_prog, 0.0001)
	# HUD und Animationsende.
	check(_game.hud.get_ability_button_text().contains("Ionen-EMP") and _game.hud.get_ability_button_text().contains(" s"))
	check(_game.hud.get_ability_button().disabled)
	tower.advance(0.9)
	check(not tv.is_ability_animating(), "EMP-Animation abgeschlossen")


func test_ion_emp_breaks_boss_defence_shield() -> void:
	var spot := _build_spot()
	check(not spot.is_empty())
	if spot.is_empty():
		return
	var tower := _build_tower("clone_heavy", spot)
	var d := float(spot["progress"])
	var boss := _spawn("atAt", d, 1.0)
	check_almost_eq(boss.max_health, 3600.0, 0.001)
	boss.take_damage(3600.0 * 0.40)
	check_eq(boss.get_boss_phase(), 2, "Boss in Phase 2")
	check(boss.is_boss_shield_active())
	boss.boss_shield_pool = 100.0
	_freeze_normal_attacks(tower)
	_game.set_selected_tower(tower)
	_game.hud.clear_toast_queue()
	var hp0 := boss.health
	check(_game.use_selected_ability(), "EMP gegen den Boss")
	# 32 - 6 Panzerung = 26; 45 % absorbiert -> 14,3 Schaden; Pool -26*1,6*0,85, dann -130 -> Bruch.
	check_almost_eq(boss.health, hp0 - 26.0 * 0.55, 0.01, "Ionenschaden trotz Boss-Schild")
	check(not boss.is_boss_shield_active(), "Boss-Schild durch EMP gebrochen")
	check_almost_eq(boss.get_boss_shield_down_left(), GameData.BOSS_SHIELD_DOWN_TIME, 0.05, "Angriffsfenster geöffnet")
	check(_game.hud.get_toast_queue_size() >= 1, "Schildbruch-Meldung")
	check(boss.is_alive())
	check(boss.get_boss_phase() == 2, "Phase bleibt 2, solange der Boss lebt")
	check(boss.is_ion_weak(), "Boss ionengeschwächt")
	check(boss.is_slowed(), "Boss als mechanische Einheit verlangsamt")
	check_almost_eq(boss.get_slow_factor(), 0.40, 0.001)
	var hp1 := boss.health
	check_almost_eq(_game._apply_damage(boss, 100.0, "blaster", null), 94.0, 0.001, "danach voller Schaden im Angriffsfenster")
	check_almost_eq(boss.health, hp1 - 94.0, 0.001)


# --- Input, HUD-Knopf und mehrere Türme ------------------------------------------------------

func _place_separated_tower(type: String, existing: Array, min_dist: float = 6.6) -> Dictionary:
	var length: float = _game.map.path.curve.get_baked_length()
	var p := length * 0.10
	while p <= length * 0.90:
		var pp := _path_point(p)
		var base := Vector2(pp.x, pp.z)
		var r := 1.5
		while r <= 3.2:
			for i in 32:
				var cand := base + Vector2(cos(TAU * float(i) / 32.0), sin(TAU * float(i) / 32.0)) * r
				if not _game.can_place_at(cand):
					continue
				var ok := true
				for e in existing:
					var tp: Vector3 = (e["tower"] as Tower).global_position
					var tp2 := Vector2(tp.x, tp.z)
					if cand.distance_to(tp2) < min_dist:
						ok = false
						break
					# Auch die Gegner-Pfadpunkte müssen weit genug von fremden Türmen weg sein
					# (Fähigkeitsradius max. 5 m + Gegnerradius 0,78 m = 5,78 m), damit keine
					# Fähigkeit eines anderen Turms den Gegner mit trifft.
					var ep3: Vector3 = _path_point(float(e["progress"]))
					if cand.distance_to(Vector2(ep3.x, ep3.z)) < 6.05 or base.distance_to(tp2) < 6.05:
						ok = false
						break
				if ok:
					_game.economy.earn(1000)
					if _game.place_tower_at(cand, type):
						var tower := _game.towers_root.get_child(_game.towers_root.get_child_count() - 1) as Tower
						return {"tower": tower, "progress": p}
			r += 0.3
		p += 0.4
	return {}


func test_x_key_hud_button_and_multiple_towers_use_their_own_abilities() -> void:
	_game.economy.earn(2000)
	var entries: Array = []
	for type in ["clone_trooper", "clone_heavy", "ahsoka", "anakin"]:
		var e := _place_separated_tower(type, entries)
		check(not e.is_empty(), "separater Bauplatz für %s gefunden" % type)
		if e.is_empty():
			return
		entries.append(e)
	# Getrennte Positionen: keine Synergie aktiv, also unabhängige Fähigkeiten.
	for id in SynergyData.ORDER:
		check(not _game.is_synergy_active(id), "keine Synergie zwischen den weit getrennten Türmen (%s)" % id)
	var enemies: Array[Enemy] = []
	for e in entries:
		var t: Tower = e["tower"]
		_freeze_normal_attacks(t)
		enemies.append(_spawn("atSt", float(e["progress"]), 6.0))
	# 1) 501st per X-Taste.
	var trooper: Tower = entries[0]["tower"]
	_game.set_selected_tower(trooper)
	check_eq(_game.hud.get_ability_button_text(), "Fähigkeit: Präzisionssalve [X] · Bereit")
	_press_key(KEY_X)
	check(trooper.ability_cooldown_left > 13.9, "X löst die Fähigkeit des ausgewählten Trupps aus")
	check(_game.projectile_pool.active_count() >= 1, "erster Salvenschuss unterwegs")
	# 2) 212th per HUD-Knopf.
	var heavy: Tower = entries[1]["tower"]
	_game.set_selected_tower(heavy)
	check_eq(_game.hud.get_ability_button_text(), "Fähigkeit: Ionen-EMP [X] · Bereit")
	_game.hud.get_ability_button().pressed.emit()
	check(heavy.ability_cooldown_left > 17.9, "HUD-Knopf löst Ionen-EMP aus")
	check(enemies[1].is_slowed(), "Ionen-EMP wirkt auf den AT-ST am zweiten Turm")
	# 3) Ahsoka per HUD-Knopf (mehrere Ticks).
	var ahsoka: Tower = entries[2]["tower"]
	_game.set_selected_tower(ahsoka)
	_game.hud.get_ability_button().pressed.emit()
	check(ahsoka.is_ability_active(), "Doppelklingenwirbel läuft am dritten Turm")
	check(ahsoka.ability_cooldown_left > 15.9)
	# Wirbel: 26 * 0,8 = 20,8; Panzerdurchdringung 0,6 (Basis) + 0,6 (Fähigkeit) = 0,95 -> nur 5 % von Panzerung 3 = 0,15.
	check_almost_eq(enemies[2].health, 900.0 - (20.8 - 0.15), 0.01, "Wirbel trifft den AT-ST am dritten Turm")
	# 4) Anakin per X-Taste.
	var anakin: Tower = entries[3]["tower"]
	_game.set_selected_tower(anakin)
	_press_key(KEY_X)
	check(anakin.ability_cooldown_left > 16.9, "X löst Machtstoß aus")
	check(enemies[3].is_slowed(), "Machtstoß wirkt auf den AT-ST am vierten Turm")
	check_almost_eq(enemies[3].get_slow_factor(), 0.5, 0.001)
	# Die Türme stören sich nicht gegenseitig: jeder hat seine eigene Abklingzeit.
	check_almost_eq(trooper.ability_cooldown_left, 14.0, 0.35)
	check_almost_eq(heavy.ability_cooldown_left, 18.0, 0.01)
	check_almost_eq(ahsoka.ability_cooldown_left, 16.0, 0.01)
	check_almost_eq(anakin.ability_cooldown_left, 17.0, 0.01)
	check(_game.projectile_pool.active_count() >= 1)
	for i in 2:
		ahsoka.advance(0.16)
	check(not ahsoka.is_ability_active(), "Wirbel am dritten Turm beendet")
	check_eq(ahsoka.get_ability_block_reason(), "cooldown")
	# Ein weiterer X-Druck auf einen Turm in Abklingzeit startet nichts Neues.
	var before_left := ahsoka.ability_cooldown_left
	_game.set_selected_tower(ahsoka)
	_press_key(KEY_X)
	check_almost_eq(ahsoka.ability_cooldown_left, before_left, 0.0001, "gesperrte Fähigkeit wird nicht neu gestartet")
	check(not ahsoka.is_ability_active())
	# Ohne Auswahl bewirkt X nichts (kein Absturz, keine Abklingzeit).
	_game.set_selected_tower(null)
	_press_key(KEY_X)
	check_almost_eq(heavy.ability_cooldown_left, 18.0, 0.01, "andere Türme bleiben unberührt")
	_game.projectile_pool.cancel_all()
