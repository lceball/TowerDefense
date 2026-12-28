extends "res://tools/qa/qa_base.gd"
## Level-QA (1920x1080, echtes Fenster) für alle sechs Hoth-Level:
## Übersicht, Start- und Zielbereiche jeder Route, Level-1-Höhle aus mehreren
## Winkeln (vorne, hinten, Seiten, oben, innen), Path3D/Curve3D/PathFollow3D-
## Konsistenz, Öffnungsbreiten, Bedrohungsanzeige statt Kreisen, alle sechs
## Gegnertypen auf allen Routen (Bewegung, Turmangriff, Tod, Durchbruch),
## echte Wellenabschlüsse (Welle 1 und finale Welle 10 mit AT-AT-Boss),
## Sieg, Niederlage und Neustart je Level. Screenshots unter EB_QA_OUT.
## Aufruf: tools/qa/run_qa.ps1 -Scenario levels -OutDir <ordner>

const LEVEL_IDS: Array[String] = [
	"echo_base", "whiteout_canyon", "frozen_lake",
	"abandoned_iceworks", "shattered_ridge", "glacier_fortress",
]
const ENEMY_TYPES: Array[String] = ["stormtrooper", "scout", "shield_bearer", "technician", "atSt", "atAt"]
## Start-/Zielportale öffnen mit halber Breite `half_width + 0.42` (Standard 0.86 + 0.42).
const TERMINAL_OPENING_HALF := 1.28

var _fixed_active := false
var _fixed_hp: Callable


func run_scenario() -> void:
	var report: Array[String] = []
	for level_index in LEVEL_IDS.size():
		var level_id := LEVEL_IDS[level_index]
		report.append(await _qa_level(level_id, level_index + 1))
	for line in report:
		print("QA_LEVEL %s" % line)


func _qa_level(level_id: String, number: int) -> String:
	await start_battle(true)
	game.start_new_game(level_id)
	game.main_menu.close_instant()
	game.camera.snap_to_gameplay()
	game.camera.complete_transition()
	game.wave_manager.set_physics_process(false)
	game._autostart = false
	game.economy.lives = 1000000
	game.economy.earn(6000)
	await wait_frames(6)
	await wait_seconds(0.25)
	var map: HothWorld = game.map
	var def := HothLevels.get_level(level_id)
	var order: Array = def.get("route_order", [])
	var prefix := "L%02d" % number
	expect(map != null and map.level_id == level_id, "%s: Welt geladen" % level_id)
	expect(game.wave_manager.total_waves() == 10, "%s: zehn Wellen vorhanden" % level_id)
	expect(order.size() >= 1 and game.wave_manager.uses_definitions(), "%s: Wellendefinitionen aktiv" % level_id)

	# --- Keine alten Kreismarkierungen mehr; Bedrohungsanzeige vorhanden ------
	var legacy_rings := map.find_children("AlertRing*", "", true, false)
	expect(legacy_rings.is_empty(), "%s: keine alten AlertRing-Kreise in der Welt" % level_id)
	expect(map.route_visuals != null, "%s: RouteVisuals vorhanden" % level_id)
	expect(map.get_node_or_null("RouteTerminals") != null, "%s: Routenportale vorhanden" % level_id)
	# --- Levelspezifische Bauwerke, eigene Basisanlage, keine Laternen an der Strecke ---
	expect(map.get_beacon_count() == 0, "%s: keine Leuchtfeuer/Laternen entlang der Strecke" % level_id)
	var base_site := map.get_node_or_null("BaseSite")
	var theme_node := map.get_node_or_null("LevelTheme")
	var families := {}
	if level_id == "echo_base":
		expect(map.echo_base != null and map.echo_base.visible, "echo_base: klassische Echo Base sichtbar")
		expect(base_site == null, "echo_base: keine zusaetzliche Basisanlage")
	else:
		expect(map.echo_base != null and not map.echo_base.visible, "%s: klassische Echo Base ausgeblendet" % level_id)
		expect(base_site != null and str(base_site.get_meta("base_site_style", "")) == level_id, "%s: eigene levelspezifische Basisanlage vorhanden" % level_id)
	var puffs := 0
	var rotors := 0
	if theme_node != null:
		puffs += theme_node.find_children("AtmoPuff*", "", true, false).size()
		rotors += theme_node.find_children("AtmoRotor*", "", true, false).size()
	if base_site != null:
		rotors += base_site.find_children("BaseRotor*", "", true, false).size()
	expect(puffs >= 3, "%s: animierte Dampf-/Schneeschwaden vorhanden (%d)" % [level_id, puffs])
	expect(rotors >= 1, "%s: animierter Radar-/Windrad-Rotor vorhanden (%d)" % [level_id, rotors])
	if level_id == "echo_base":
		expect(map.get_node_or_null("GlacierGate") != null and map.get_node_or_null("HangarGate") != null, "echo_base: Gletschertor und Hangartor vorhanden")
		expect(map.find_children("CaveShellInner", "", true, false).size() >= 1, "echo_base: geschlossene Höhlen-Innenschale vorhanden")
		expect(map.find_children("CaveMountain", "", true, false).size() >= 1, "echo_base: geschlossene Bergaußenmasse vorhanden")
		expect(map.find_children("CaveLight0", "", true, false).size() == 1 and map.find_children("CaveLight1", "", true, false).size() == 1, "echo_base: Höhlen-Innenbeleuchtung vorhanden")

	# --- Übersicht mit allen Wegen -------------------------------------------
	await set_camera(0.0, deg_to_rad(52.0), 42.0, Vector3(-1.0, 0.0, 0.4), 52.0)
	await wait_seconds(0.20)
	await capture("%s_%s_overview.png" % [prefix, level_id])

	# --- Start-/Endportale, Pfadkonsistenz und Ansichten je Route -------------
	for rid_raw in order:
		var rid := str(rid_raw)
		var wps: Array = map.get_route_waypoints(rid)
		if wps.size() < 2:
			expect(false, "%s/%s: Wegpunkte fehlen" % [level_id, rid])
			continue
		var path_node: Path3D = map.get_route_path(rid)
		var curve: Curve3D = path_node.curve if path_node != null else null
		expect(curve != null and curve.point_count >= 4, "%s/%s: Curve3D mit Wegpunkten vorhanden" % [level_id, rid])
		if curve != null:
			var baked := curve.get_baked_length()
			expect(baked > 12.0, "%s/%s: Curve3D-Länge %.1f m" % [level_id, rid, baked])
			var c0: Vector3 = path_node.global_transform * curve.sample_baked(0.0)
			var c1: Vector3 = path_node.global_transform * curve.sample_baked(baked)
			expect(c0.distance_to(wps[0]) < 0.15, "%s/%s: Kurvenstart entspricht erstem Wegpunkt (%.2f m)" % [level_id, rid, c0.distance_to(wps[0])])
			expect(c1.distance_to(wps[wps.size() - 1]) < 0.15, "%s/%s: Kurvenende entspricht letztem Wegpunkt (%.2f m)" % [level_id, rid, c1.distance_to(wps[wps.size() - 1])])
			expect(absf(baked - map.get_route_length(rid)) < 0.05, "%s/%s: Routenlänge konsistent" % [level_id, rid])
		expect(map.spawn_position_for_route(rid).distance_to(wps[0]) < 0.15, "%s/%s: Spawnposition entspricht Wegstart" % [level_id, rid])
		if map.route_visuals != null:
			var ind: Node = map.route_visuals._alert_indicator_nodes.get(rid, null)
			expect(ind != null and ind.get_node_or_null("ThreatEdges") != null and ind.get_node_or_null("ThreatChevrons") != null, "%s/%s: Bedrohungsindikator (Kanten + Chevrons) vorhanden" % [level_id, rid])
		# Keine Laternen/Pfosten direkt an der Fahrbahn oder an den Portalen.
		var route_visual_root := map.get_node_or_null("PathVisual" if rid == "main" else ("RouteVisuals/Route" + rid.capitalize()))
		if route_visual_root != null:
			for lantern_name in ["GuidePosts", "GuidePostLights", "RoutePosts", "RoutePostLights", "RouteEntryBeacon", "RouteGoalBeacon"]:
				expect(route_visual_root.get_node_or_null(lantern_name) == null, "%s/%s: kein %s direkt an der Strecke" % [level_id, rid, lantern_name])
		if level_id != "echo_base":
			for role in ["Start", "End"]:
				var term := map.get_node_or_null("RouteTerminals/%sTerminal_%s" % [role, rid]) as Node3D
				var fam := str(term.get_meta("landmark_family", "")) if term != null else ""
				expect(fam != "", "%s/%s: %s hat eigene Landmark-Familie" % [level_id, rid, role])
				if fam != "":
					families[fam] = true
		var start: Vector3 = wps[0]
		var second: Vector3 = wps[1]
		var sdir := Vector3(second.x - start.x, 0.0, second.z - start.z).normalized()
		if level_id == "echo_base":
			# Level-1-Höhle aus mehreren Blickwinkeln prüfen.
			expect(start.x > -22.2 and start.x < -16.4, "echo_base: Gegnerstart liegt im Höhlenbereich (x=%.2f)" % start.x)
			await _cave_views(start)
		else:
			# Frontansicht des Startportals (Kamera exakt auf der Fahrbahnseite).
			await _set_fixed_camera(atan2(sdir.x, sdir.z), deg_to_rad(10.0), 8.6, start + Vector3(0.0, 1.7, 0.0), 55.0, false)
			await capture("%s_%s_%s_start.png" % [prefix, level_id, rid])
			# Rückseite schräg oben: geschlossene Hülle prüfen.
			await _set_fixed_camera(atan2(-sdir.x, -sdir.z) + 0.55, deg_to_rad(34.0), 10.0, start + Vector3(0.0, 1.8, 0.0), 55.0, false)
			await capture("%s_%s_%s_start_back.png" % [prefix, level_id, rid])
		var last: Vector3 = wps[wps.size() - 1]
		var prev: Vector3 = wps[wps.size() - 2]
		var edir := Vector3(last.x - prev.x, 0.0, last.z - prev.z).normalized()
		var cam_e_dir := -edir
		await _set_fixed_camera(atan2(cam_e_dir.x, cam_e_dir.z), deg_to_rad(13.0), 8.8, last + Vector3(0.0, 1.6, 0.0), 55.0, false)
		await capture("%s_%s_%s_end.png" % [prefix, level_id, rid])
		# Streckenverlauf mit Fahrbahn (nur beim Hauptweg, sofern nur eine Route).
		var mdir := Vector3(last.x - start.x, 0.0, last.z - start.z).normalized()
		var side := Vector3(-mdir.z, 0.0, mdir.x)
		if order.size() == 1:
			await _set_fixed_camera(atan2(mdir.x + side.x * 0.6, mdir.z + side.z * 0.6), deg_to_rad(30.0), 16.0, start.lerp(last, 0.5), 58.0, false)
			await capture("%s_%s_strecke.png" % [prefix, level_id])
		_release_fixed_camera()
	if level_id != "echo_base":
		expect(families.size() == order.size() * 2, "%s: alle Start-/Endbauwerke besitzen eigene Familien (%d)" % [level_id, families.size()])

	# --- Bedrohungsanzeige aktivieren und alle sechs Gegnertypen spawnen ------
	var alerts := {}
	for i in order.size():
		alerts[str(order[i])] = 8 - i * 3
	map.set_route_alerts(alerts)
	if map.route_visuals != null:
		for rid_raw in order:
			var rid := str(rid_raw)
			expect(map.route_visuals.is_alert_visible(rid) and map.route_visuals.get_alert_count(rid) == int(alerts[rid]), "%s/%s: Bedrohungsanzeige aktiv (%d)" % [level_id, rid, int(alerts[rid])])
	var spawned: Array = []
	var max_enemy_radius := 0.0
	for r_i in order.size():
		var rid := str(order[r_i])
		var length := map.get_route_length(rid)
		for e_i in ENEMY_TYPES.size():
			var enemy := game.spawn_enemy(ENEMY_TYPES[e_i], 1, 1.0, 1.0, 0, rid)
			if enemy == null:
				expect(false, "%s/%s: Gegner %s konnte nicht spawnen" % [level_id, rid, ENEMY_TYPES[e_i]])
				continue
			enemy.progress = length * (0.08 + 0.085 * float(r_i) + 0.075 * float(e_i))
			spawned.append({"enemy": enemy, "route": rid, "type": ENEMY_TYPES[e_i]})
			max_enemy_radius = maxf(max_enemy_radius, enemy.get_radius())
			expect(enemy.get_parent() == map.get_route_path(rid), "%s/%s: %s hängt am richtigen Path3D" % [level_id, rid, ENEMY_TYPES[e_i]])
	expect(spawned.size() == order.size() * ENEMY_TYPES.size(), "%s: alle Gegnertypen gespawnt (%d)" % [level_id, spawned.size()])
	expect(max_enemy_radius + 0.15 <= TERMINAL_OPENING_HALF, "%s: größter Gegner (r=%.2f) passt durch Portalböffnungen (%.2f)" % [level_id, max_enemy_radius, TERMINAL_OPENING_HALF])
	# PathFollow3D-Konsistenz und Bewegung (kein Hängenbleiben).
	await wait_frames(2)
	var before_progress: Array[float] = []
	for entry in spawned:
		var e: Enemy = entry["enemy"]
		if is_instance_valid(e) and e.is_alive():
			before_progress.append(e.progress)
			var expected := e.get_path_point_at(e.progress)
			expect(e.global_position.distance_to(expected) < 0.25, "%s/%s: %s sitzt auf der Kurve (%.3f m)" % [level_id, entry["route"], entry["type"], e.global_position.distance_to(expected)])
		else:
			before_progress.append(-1.0)
	await set_camera(0.0, deg_to_rad(50.0), 38.0, Vector3(-2.0, 0.0, 0.3), 55.0)
	await wait_seconds(0.55)
	var moved := 0
	var advance_fail := 0
	for i in spawned.size():
		var e: Enemy = spawned[i]["enemy"]
		if is_instance_valid(e) and e.is_alive() and before_progress[i] >= 0.0:
			if e.progress > before_progress[i] + 0.01:
				moved += 1
			else:
				advance_fail += 1
		elif before_progress[i] >= 0.0:
			# Bereits am Ziel durchgebrochen zählt als fortbewegt.
			moved += 1
	expect(advance_fail == 0 and moved >= spawned.size() - 1, "%s: alle Gegner bewegen sich auf ihren Pfaden (%d bewegt, %d blockiert)" % [level_id, moved, advance_fail])
	await capture("%s_%s_gegner_und_bedrohung.png" % [prefix, level_id])

	# --- Türme, Angriff, Tod und Durchbruch -----------------------------------
	var hp_before := {}
	for e in game.get_active_enemies():
		if is_instance_valid(e) and e.is_alive():
			hp_before[e.get_instance_id()] = e.health
	var placed := _place_adaptive_towers(6)
	expect(placed >= 3, "%s: %d Türme auf gültigen Bauflächen platziert" % [level_id, placed])
	_place_tower_near_enemy(spawned, order)
	await wait_seconds(1.8)
	var damaged := 0
	var destroyed_by_towers := 0
	for e in game.get_active_enemies():
		if not is_instance_valid(e):
			continue
		var id := e.get_instance_id()
		if hp_before.has(id) and e.health < float(hp_before[id]):
			damaged += 1
	await wait_seconds(0.25)
	destroyed_by_towers = maxi(0, hp_before.size() - game.get_active_enemy_count())
	expect(damaged + destroyed_by_towers > 0, "%s: Türme greifen Gegner an (%d beschädigt, %d zerstört)" % [level_id, damaged, destroyed_by_towers])
	await capture("%s_%s_angriff.png" % [prefix, level_id])
	# Gezielter Abschuss eines lebenden Gegners zählt als Kill.
	var target: Enemy = null
	for e in game.get_active_enemies():
		if is_instance_valid(e) and e.is_alive():
			target = e
			break
	expect(target != null, "%s: lebender Gegner für Abschuss vorhanden" % level_id)
	if target != null:
		var deaths_before := game._battle_enemy_deaths
		target.take_damage(target.health + 500.0)
		await wait_frames(2)
		expect(not target.is_alive() and game._battle_enemy_deaths > deaths_before, "%s: Gegner besiegt und Tod registriert" % level_id)
	# Durchbruch: Gegner erreicht das Ziel, Leben sinken, WaveManager wird informiert.
	game.towers_root.process_mode = Node.PROCESS_MODE_DISABLED
	var lives_before := game.economy.lives
	var runner := game.spawn_enemy("scout", 1, 1.0, 1.6, 0, str(order[0]))
	expect(runner != null, "%s: Durchbruch-Testgegner gespawnt" % level_id)
	if runner != null:
		var rlen := map.get_route_length(str(order[0]))
		runner.progress = rlen - 0.10
		await wait_seconds(0.60)
		expect(game.economy.lives < lives_before, "%s: Gegner durchbricht bis zum Ziel, Leben sinken (%d -> %d)" % [level_id, lives_before, game.economy.lives])
	game.towers_root.process_mode = Node.PROCESS_MODE_INHERIT
	await _clear_enemies()

	# --- Echte Welle 1 bis zum Abschluss --------------------------------------
	game.towers_root.process_mode = Node.PROCESS_MODE_DISABLED
	var wave_started := game.start_wave()
	expect(wave_started and game.wave_manager.current_wave == 1, "%s: Welle 1 startet" % level_id)
	game.wave_manager.advance(200.0)
	await wait_frames(3)
	var wave1_total := game.wave_manager.get_total_to_spawn()
	expect(game.wave_manager.get_spawned_count() == wave1_total and game.get_active_enemy_count() == wave1_total, "%s: Welle 1 spawnt alle %d Gegner" % [level_id, wave1_total])
	await set_camera(0.0, deg_to_rad(48.0), 36.0, Vector3(-1.5, 0.0, 0.3), 58.0)
	await wait_seconds(0.20)
	await capture("%s_%s_welle1.png" % [prefix, level_id])
	await _clear_enemies()
	await wait_seconds(0.35)
	expect(not game.wave_manager.is_wave_active() and game.wave_manager.current_wave == 1 and not game.is_game_over(), "%s: Welle 1 abgeschlossen, kein Spielende" % level_id)

	# --- Finale Welle 10 mit Boss, Sieg ---------------------------------------
	game.wave_manager.current_wave = game.wave_manager.total_waves() - 1
	expect(game.start_wave() and game.wave_manager.current_wave == game.wave_manager.total_waves(), "%s: finale Welle startet" % level_id)
	game.wave_manager.advance(600.0)
	await wait_frames(4)
	var final_total := game.wave_manager.get_total_to_spawn()
	expect(game.get_active_enemy_count() == final_total, "%s: finale Welle spawnt alle %d Gegner" % [level_id, final_total])
	var boss: Enemy = null
	for e in game.get_active_enemies():
		if is_instance_valid(e) and e.is_alive() and e.is_boss():
			boss = e
			break
	expect(boss != null, "%s: AT-AT-Boss in Welle 10 vorhanden" % level_id)
	if boss != null:
		boss.take_damage(1.0)
		await wait_frames(3)
		expect(game.hud._boss_bar != null and game.hud._boss_bar.visible, "%s: Boss-Leiste sichtbar" % level_id)
		var bf := boss.global_position
		await set_camera(deg_to_rad(32.0), deg_to_rad(13.0), 11.5, Vector3(bf.x, 0.8, bf.z), 58.0)
		await wait_seconds(0.20)
		await capture("%s_%s_boss.png" % [prefix, level_id])
	await _clear_enemies()
	await wait_seconds(0.45)
	expect(game.is_game_over() and game.is_victory(), "%s: Sieg nach finaler Welle" % level_id)
	expect(game.hud.is_end_overlay_visible(), "%s: Sieg-Overlay sichtbar" % level_id)
	await capture("%s_%s_sieg.png" % [prefix, level_id])
	game.towers_root.process_mode = Node.PROCESS_MODE_INHERIT

	# --- Neustart -------------------------------------------------------------
	game._on_restart_pressed()
	game.camera.snap_to_gameplay()
	game.camera.complete_transition()
	await wait_frames(5)
	await wait_seconds(0.15)
	expect(not game.is_game_over() and game.get_current_level_id() == level_id, "%s: Neustart startet das Level neu" % level_id)
	expect(game.wave_manager.current_wave == 0 and game.get_active_enemy_count() == 0 and game.towers_root.get_child_count() == 0, "%s: Neustart leert Wellen, Gegner und Türme" % level_id)
	expect(not game.hud.is_end_overlay_visible(), "%s: End-Overlay nach Neustart ausgeblendet" % level_id)
	await capture("%s_%s_neustart.png" % [prefix, level_id])

	# --- Niederlage durch Basisdurchbruch -------------------------------------
	game.towers_root.process_mode = Node.PROCESS_MODE_DISABLED
	game.economy.lives = 1
	var leaker := game.spawn_enemy("stormtrooper", 1, 1.0, 1.5, 0, str(order[0]))
	expect(leaker != null, "%s: Niederlage-Testgegner gespawnt" % level_id)
	if leaker != null:
		leaker.progress = map.get_route_length(str(order[0])) - 0.08
		await wait_seconds(0.65)
	expect(game.economy.lives == 0 and game.is_game_over() and not game.is_victory(), "%s: Niederlage bei null Leben" % level_id)
	expect(game.hud.is_end_overlay_visible(), "%s: Niederlage-Overlay sichtbar" % level_id)
	await capture("%s_%s_niederlage.png" % [prefix, level_id])
	game.towers_root.process_mode = Node.PROCESS_MODE_INHERIT

	# Aufräumen für nächstes Level.
	game.start_new_game(level_id)
	await wait_frames(2)
	return "%s %s routen=%d gegner=%d türme=%d wellen=10" % [prefix, level_id, order.size(), spawned.size(), placed]


func _cave_views(start: Vector3) -> void:
	# Alle Höhlenansichten nutzen exakte, von der Gameplay-Fokusbegrenzung
	# entkoppelte QA-Kameraposen (nur Kamera-State, keine Spieländerung).
	# Vorne (Blick in die Öffnung).
	await _set_fixed_camera(deg_to_rad(82.0), deg_to_rad(9.0), 12.5, Vector3(-19.4, 2.2, start.z), 58.0, true)
	await capture("L01_echo_base_hoehleneingang_vorne.png")
	# Hinten (Rückseite des Berges als geschlossene Fels-/Schneemaske).
	await _set_fixed_camera(deg_to_rad(-90.0), deg_to_rad(14.0), 20.0, Vector3(-21.0, 4.5, start.z), 58.0, true)
	await capture("L01_echo_base_hoehleneingang_hinten.png")
	# Hinten schräg oben.
	await _set_fixed_camera(deg_to_rad(-118.0), deg_to_rad(28.0), 21.0, Vector3(-21.5, 4.5, start.z), 58.0, true)
	await capture("L01_echo_base_hoehleneingang_hinten_oben.png")
	# Linke und rechte Flanke.
	await _set_fixed_camera(deg_to_rad(160.0), deg_to_rad(16.0), 15.0, Vector3(-19.5, 2.4, start.z), 58.0, true)
	await capture("L01_echo_base_hoehleneingang_seite_links.png")
	await _set_fixed_camera(deg_to_rad(20.0), deg_to_rad(16.0), 15.0, Vector3(-19.5, 2.4, start.z), 58.0, true)
	await capture("L01_echo_base_hoehleneingang_seite_rechts.png")
	# Draufsicht.
	await _set_fixed_camera(deg_to_rad(90.0), deg_to_rad(72.0), 21.0, Vector3(-19.5, 1.0, start.z), 58.0, true)
	await capture("L01_echo_base_hoehleneingang_oben.png")
	# Innen: Kamera dicht vor der Öffnung, Blick in die Passage mit Spawnpunkt.
	await _set_fixed_camera(deg_to_rad(90.0), deg_to_rad(5.0), 5.2, Vector3(-19.8, 2.0, start.z), 62.0, true)
	await capture("L01_echo_base_hoehleneingang_innen.png")
	# Echte Innenansicht: Kamera in der Passage, Blick zum hellen Ausgang.
	await _set_fixed_camera(deg_to_rad(-90.0), deg_to_rad(0.02), 2.9, Vector3(-17.6, 1.9, start.z), 68.0, true)
	await capture("L01_echo_base_hoehleneingang_innen_rueck.png")
	_release_fixed_camera()


## Exakte QA-Kamerapose ohne Fokusbegrenzung/Glättung des Gameplay-Rigs.
## bypass_height umgeht nur die Terrain-Höhenaufschlagung für Tunnel-/Rückseiten.
func _set_fixed_camera(yaw: float, pitch: float, distance: float, focus: Vector3, fov: float, bypass_height: bool) -> void:
	var cam := game.camera
	if not _fixed_active:
		_fixed_active = true
		_fixed_hp = cam._height_probe
	cam.set_process(false)
	cam._height_probe = Callable() if bypass_height else _fixed_hp
	cam._set_state({"yaw": yaw, "pitch": pitch, "distance": distance, "focus": focus, "fov": fov})
	cam._set_targets_from_current()
	cam._apply_transform()
	await wait_frames(3)


func _release_fixed_camera() -> void:
	if not _fixed_active:
		return
	var cam := game.camera
	cam._height_probe = _fixed_hp
	cam.set_process(true)
	_fixed_active = false


# --- Helfer -----------------------------------------------------------------

func _clear_enemies() -> void:
	for e in game.get_active_enemies():
		if is_instance_valid(e) and e.is_alive():
			e.take_damage(e.health + 1.0e9)
	await wait_frames(3)


func _place_adaptive_towers(count: int) -> int:
	var types: Array[String] = ["clone_trooper", "clone_heavy", "ahsoka", "anakin", "clone_trooper", "clone_heavy"]
	game.economy.earn(5000)
	var placed := 0
	var x := -15.0
	while x <= 11.0 and placed < count:
		var z := -11.0
		while z <= 11.0 and placed < count:
			var p := Vector2(x, z)
			if game.can_place_at(p) and game.place_tower_at(p, types[placed % types.size()]):
				placed += 1
			z += 2.0
		x += 2.0
	return placed


func _place_tower_near_enemy(spawned: Array, order: Array) -> void:
	# Setzt einen Turm in Reichweite des ersten Sturmtrupplers, damit der
	# Angriffsnachweis nicht von zufälligen Bauplätzen abhängt.
	var target: Enemy = null
	for entry in spawned:
		if str(entry["type"]) == "stormtrooper":
			var e: Enemy = entry["enemy"]
			if is_instance_valid(e) and e.is_alive():
				target = e
				break
	if target == null:
		return
	var origin := Vector2(target.global_position.x, target.global_position.z)
	game.economy.earn(1000)
	for radius in [1.7, 2.2, 2.8, 3.4]:
		for k in 10:
			var p := origin + Vector2.from_angle(float(k) * TAU / 10.0) * float(radius)
			if game.can_place_at(p) and game.place_tower_at(p, "clone_trooper"):
				return
