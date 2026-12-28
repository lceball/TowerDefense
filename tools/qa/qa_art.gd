extends "res://tools/qa/qa_base.gd"
## Low-Poly-Art-Direction-QA (1920x1080, echtes Fenster).
## Liefert die Motivliste aus docs/LOW_POLY_VISUAL_OVERHAUL.md:
## Hauptmenue (Gesamt, Kulisse, Schiffe, Jaeger, Planet/Mond), Charaktere
## (Ahsoka, Anakin, 501st, 212th), Gegner (Infanterie, Laeufer, Boss), alle sechs
## Hoth-Level (Uebersicht + Basis) und Gameplay (Kampf, Boss, Faehigkeit, Effekte).
## Aufruf: tools/qa/run_qa.ps1 -Scenario art -OutDir <ordner>

const LEVEL_IDS: Array[String] = [
	"echo_base", "whiteout_canyon", "frozen_lake",
	"abandoned_iceworks", "shattered_ridge", "glacier_fortress",
]

var _free_cam: Camera3D = null


func _free_shot(pos: Vector3, target: Vector3, fov: float) -> void:
	if _free_cam == null:
		_free_cam = Camera3D.new()
		_free_cam.name = "QAArtCamera"
		_free_cam.near = 0.2
		_free_cam.far = 3200.0
		game.add_child(_free_cam)
	_free_cam.fov = fov
	_free_cam.global_position = pos
	_free_cam.look_at(target, Vector3.UP)
	_free_cam.make_current()
	await wait_frames(4)


func _end_free_cam() -> void:
	if _free_cam != null:
		_free_cam.queue_free()
		_free_cam = null
	if game.camera != null:
		game.camera.make_current()
	await wait_frames(3)


func run_scenario() -> void:
	await _qa_menu()
	await _qa_characters()
	await _qa_enemies()
	await _qa_levels()
	await _qa_gameplay()


# --- Hauptmenue ---------------------------------------------------------------

func _qa_menu() -> void:
	await wait_seconds(0.6)
	await capture("01_hauptmenue_gesamt.png")
	game.main_menu.visible = false
	await wait_frames(3)
	await capture("02_hauptmenue_kulisse.png")
	var backdrop := game.get_space_backdrop()
	var venator := backdrop.get_venator() as Node3D
	if venator != null:
		var vp := venator.global_position
		await _free_shot(vp + Vector3(72.0, 30.0, 86.0), vp + Vector3(0.0, 2.0, 0.0), 42.0)
		await capture("03_menu_venator.png")
	var sd := backdrop.get_star_destroyer() as Node3D
	if sd != null:
		var sp := sd.global_position
		await _free_shot(sp + Vector3(90.0, 34.0, 105.0), sp + Vector3(0.0, 2.0, 0.0), 44.0)
		await capture("04_menu_sternenzerstoerer.png")
	var fighters: Array = backdrop.get_fighters()
	if not fighters.is_empty():
		var f0 := (fighters[0] as Node3D).global_position
		await _free_shot(f0 + Vector3(16.0, -6.0, 46.0), f0 + Vector3(22.0, 0.0, 0.0), 38.0)
		await capture("05_menu_jaeger.png")
	var planet := backdrop.get_planet() as Node3D
	if planet != null:
		var pp := planet.global_position
		await _free_shot(pp + Vector3(-120.0, -50.0, 430.0), pp + Vector3(-70.0, -40.0, 0.0), 46.0)
		await capture("06_menu_planet_mond.png")
	await _end_free_cam()
	game.main_menu.visible = true
	await wait_frames(2)


# --- Gemeinsame Hilfen ---------------------------------------------------------

func _new_battle(level_id: String) -> void:
	await start_battle(false)
	game.start_new_game(level_id)
	game.main_menu.close_instant()
	game.camera.snap_to_gameplay()
	game.camera.complete_transition()
	game.wave_manager.set_physics_process(false)
	game._autostart = false
	game.hud.visible = false
	game.economy.lives = 1000000
	await wait_frames(4)


# --- Charaktere ---------------------------------------------------------------

func _qa_characters() -> void:
	await _new_battle("echo_base")
	place_standard_towers(6)
	await wait_frames(4)
	var files := {
		"clone_trooper": "12_char_clone_501st.png",
		"clone_heavy": "12_char_clone_212th.png",
		"ahsoka": "10_char_ahsoka.png",
		"anakin": "11_char_anakin.png",
	}
	var seen := {}
	for tower in game.towers_root.get_children():
		if not (tower is Node3D):
			continue
		var key := str((tower as Node3D).get("tower_type"))
		if not files.has(key) or seen.has(key):
			continue
		seen[key] = true
		var pos := (tower as Node3D).global_position
		var focus := pos + Vector3(0.0, 1.05, 0.0)
		var offset := Vector3(1.7, 0.42, -3.0) if key == "anakin" else Vector3(2.5, 0.38, 2.7)
		await _free_shot(focus + offset, focus, 34.0)
		await capture(str(files[key]))
	await _end_free_cam()
	expect(seen.size() == 4, "Alle vier Charaktere im Bild erfasst")


# --- Gegner -------------------------------------------------------------------

## Spawnt Gegner auf einem Routenabschnitt; Start und Abstand als Bruchteil der
## Routenlänge (0..1), damit die Positionen unabhängig von der Meterlänge sind.
func _spawn_line(types: Array, variants: Array, start_frac: float, gap_frac: float, route_id: String = "main") -> Array:
	var spawned: Array = []
	var length := game.map.get_route_length(route_id)
	for i in types.size():
		var variant := int(variants[i % variants.size()])
		var enemy := game.spawn_enemy(str(types[i]), variant, 1.0, 1.0, 0, route_id)
		if enemy == null:
			continue
		enemy.set_physics_process(false)
		enemy.progress = length * (start_frac + gap_frac * float(i))
		enemy.advance(0.001)
		spawned.append(enemy)
	return spawned


func _route_point(path: Path3D, frac: float) -> Vector3:
	var curve := path.curve
	return path.global_transform * curve.sample_baked(curve.get_baked_length() * frac)


func _qa_enemies() -> void:
	await _new_battle("echo_base")
	var path: Path3D = game.map.path
	var infantry := _spawn_line(
		["stormtrooper", "stormtrooper", "scout", "shield_bearer", "technician"],
		[0, 1, 0, 0, 0], 0.24, 0.036)
	expect(infantry.size() == 5, "Fußvolk-Gegner gespawnt")
	await set_camera(1.05, 0.06, 8.0, _route_point(path, 0.315) + Vector3(0.0, 1.05, 0.0), 38.0)
	await wait_seconds(0.25)
	await capture("20_gegner_infanterie.png")
	# Nahaufnahme Stormtrooper, Kommandant und Schildträger.
	await _new_battle("echo_base")
	path = game.map.path
	_spawn_line(["stormtrooper", "stormtrooper", "shield_bearer"], [0, 1, 0], 0.27, 0.045)
	await set_camera(1.05, 0.05, 5.8, _route_point(path, 0.315) + Vector3(0.0, 1.1, 0.0), 38.0)
	await wait_seconds(0.25)
	await capture("21_gegner_sturmtruppler_schild.png")
	# Laeufer
	await _new_battle("echo_base")
	path = game.map.path
	var walkers := _spawn_line(["atSt", "atSt", "atAt"], [0, 0, 0], 0.20, 0.085)
	expect(walkers.size() == 3, "Laeufer gespawnt")
	await set_camera(1.05, 0.09, 15.0, _route_point(path, 0.285) + Vector3(0.0, 1.6, 0.0), 42.0)
	await wait_seconds(0.3)
	await capture("22_gegner_laeufer_atst_atat.png")
	# Boss-Nahaufnahme AT-AT
	await _new_battle("echo_base")
	path = game.map.path
	var boss := _spawn_line(["atAt"], [0], 0.30, 0.0)
	await set_camera(1.05, 0.06, 10.0, _route_point(path, 0.30) + Vector3(0.0, 1.8, 0.0), 40.0)
	await wait_seconds(0.3)
	await capture("23_gegner_boss_atat.png")
	expect(boss.size() == 1, "AT-AT-Boss gespawnt")


# --- Level --------------------------------------------------------------------

func _qa_levels() -> void:
	for idx in LEVEL_IDS.size():
		var level_id := LEVEL_IDS[idx]
		await _new_battle(level_id)
		await wait_frames(6)
		await wait_seconds(0.35)
		var prefix := "L%02d_%s" % [idx + 1, level_id]
		await capture("%s_uebersicht.png" % prefix)
		var map: HothWorld = game.map
		var base: Node3D = map.get_echo_base() if level_id == "echo_base" else map.get_node_or_null("BaseSite") as Node3D
		if base != null:
			var focus := base.global_position + Vector3(0.0, 1.7, 0.0)
			var yaw := 0.0 if level_id == "echo_base" else -PI * 0.5
			await set_camera(yaw, 0.13, 14.5, focus, 42.0)
			await wait_seconds(0.25)
			await capture("%s_basis.png" % prefix)
		else:
			expect(false, "%s: Basis fuer Nahaufnahme gefunden" % level_id)


# --- Gameplay -----------------------------------------------------------------

func _qa_gameplay() -> void:
	await _new_battle("echo_base")
	place_standard_towers(6)
	var wave := _spawn_line(
		["stormtrooper", "scout", "shield_bearer", "technician", "atSt", "stormtrooper", "scout", "atSt"],
		[0, 0, 0, 0, 0, 1, 0, 0], 0.22, 0.028)
	expect(wave.size() == 8, "Kampfszene gespawnt")
	await wait_seconds(1.1)
	await capture("30_gameplay_kampf.png")
	# Spezialfaehigkeit eines Jedi ausloesen (Lichtschwertwurf / Machtstoss).
	var towers := game.towers_root.get_children()
	var ability_started := false
	var ability_tower: Tower = null
	# Bevorzugt Ahsokas Spezialfaehigkeit zeigen; sonst die erste einsatzbereite.
	for tower in towers:
		if tower is Tower and (tower as Tower).get_type() == "ahsoka" and (tower as Tower).can_use_ability():
			if (tower as Tower).start_ability():
				ability_started = true
				ability_tower = tower as Tower
				break
	if not ability_started:
		for tower in towers:
			if tower is Tower and (tower as Tower).has_ability() and (tower as Tower).can_use_ability():
				if (tower as Tower).start_ability():
					ability_started = true
					ability_tower = tower as Tower
					break
	if ability_tower != null:
		await set_camera(1.05, 0.10, 9.5, ability_tower.global_position + Vector3(2.0, 1.3, 0.0), 42.0)
	await wait_seconds(0.20)
	await capture("31_gameplay_faehigkeit.png")
	expect(ability_started, "Spezialfaehigkeit gestartet")
	# Explosionen und Treffer-Effekte in der Naehe der Kamera.
	await _new_battle("echo_base")
	place_standard_towers(6)
	var path: Path3D = game.map.path
	var fx_pos: Vector3 = _route_point(path, 0.30)
	var fx_pos2: Vector3 = _route_point(path, 0.355)
	await set_camera(1.05, 0.10, 10.0, _route_point(path, 0.325) + Vector3(0.0, 1.2, 0.0), 42.0)
	game._combat_fx.play_artillery_explosion(fx_pos, 2.2)
	game._combat_fx.play_sabre_explosion(fx_pos2, 1.8, Color(0.42, 0.82, 1.0))
	game._combat_fx.play_hit(fx_pos + Vector3(0.6, 1.0, 0.0), true, 1.4)
	await wait_seconds(0.16)
	await capture("32_gameplay_explosion_effekte.png")
	# Bosskampf mit AT-AT und Eskorte.
	await _new_battle("echo_base")
	place_standard_towers(6)
	_spawn_line(["atAt", "atSt", "stormtrooper", "stormtrooper", "scout"], [0, 0, 0, 1, 0], 0.20, 0.05)
	await wait_seconds(1.0)
	await capture("33_gameplay_boss_atat.png")
