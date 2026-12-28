extends TestCase
## Tests der Gegnermodelle und Gegneranimationen (Teilschritt 4.2): Originaldaten,
## prozedurale 3D-Modelle, Größen und Lebensbalken, Idle-/Bewegungs-/Treffer-/Todesanimation,
## Pfadbewegung (PathFollow3D), Kollision/Unangreifbarkeit, Pooling und Boss-Leiste.

const ENEMY_SCENE := preload("res://scenes/enemies/enemy_basic.tscn")
const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_enemy_models_settings.cfg"

const EXPECTED := {
	"stormtrooper": {"name": "Sturmtruppler", "hp": 34.0, "speed": 46.0, "reward": 12, "radius": 11.0, "armor": 0.0, "boss": false, "leak": 1},
	"scout": {"name": "Schneespäher", "hp": 24.0, "speed": 76.0, "reward": 11, "radius": 9.0, "armor": 0.0, "boss": false, "leak": 1},
	"shield_bearer": {"name": "Schildträger", "hp": 95.0, "speed": 34.0, "reward": 24, "radius": 13.0, "armor": 2.0, "boss": false, "leak": 1},
	"technician": {"name": "Feldtechniker", "hp": 58.0, "speed": 40.0, "reward": 22, "radius": 11.0, "armor": 1.0, "boss": false, "leak": 1},
	"atSt": {"name": "AT-ST", "hp": 150.0, "speed": 30.0, "reward": 35, "radius": 17.0, "armor": 3.0, "boss": false, "leak": 1},
	"atAt": {"name": "AT-AT", "hp": 3600.0, "speed": 15.0, "reward": 300, "radius": 30.0, "armor": 6.0, "boss": true, "leak": 20},
}

var _path: Path3D
var _game: Game = null
var _extra: Array[Node] = []


func before_each() -> void:
	_path = Path3D.new()
	var curve := Curve3D.new()
	curve.add_point(Vector3(0, 0, 0))
	curve.add_point(Vector3(0, 0, 30))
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


## Erzeugt einen konfigurierten Gegner auf dem Testpfad (an Position 0).
func _make_enemy(type: String, variant: int = 0, do_activate: bool = true) -> Enemy:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	enemy.configure(type, variant)
	_path.add_child(enemy)
	enemy.set_physics_process(false)
	if do_activate:
		enemy.activate()
	return enemy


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


# --- Originaldaten ---------------------------------------------------------------

func test_configure_uses_exact_original_enemy_data() -> void:
	# Sechs Gegnertypen: die drei Originale plus Späher, Schildträger und Techniker (Phase 1).
	check_eq(GameData.enemy_count(), 6, "drei Original-Gegnertypen plus drei neue Gegnertypen")
	check_eq(GameData.enemy_types(), ["stormtrooper", "scout", "shield_bearer", "technician", "atSt", "atAt"] as Array[String])
	for type in GameData.enemy_types():
		var exp: Dictionary = EXPECTED[type]
		var enemy := _make_enemy(type, 0, false)
		check_eq(enemy.get_type(), type)
		check_eq(enemy.get_display_name(), str(exp["name"]))
		check_almost_eq(enemy.base_health, float(exp["hp"]), 0.001, "Lebenspunkte " + type)
		check_almost_eq(enemy.base_speed, GameData.px(float(exp["speed"])), 0.0001, "Geschwindigkeit " + type)
		check_eq(enemy.reward, int(exp["reward"]))
		check_almost_eq(enemy.radius, GameData.px(float(exp["radius"])), 0.0001, "Radius " + type)
		check_almost_eq(enemy.get_armor(), float(exp["armor"]), 0.001, "Panzerung " + type)
		check_eq(enemy.is_boss(), bool(exp["boss"]))
		enemy.activate()
		check_almost_eq(enemy.max_health, float(exp["hp"]), 0.001)
		check_almost_eq(enemy.health, float(exp["hp"]), 0.001)
		check_almost_eq(enemy.move_speed, GameData.px(float(exp["speed"])), 0.0001)
		check_eq(enemy.damage_to_base, int(exp["leak"]), "Durchbruchsschaden " + type)


func test_legacy_defaults_and_unknown_type_stay_unchanged() -> void:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	_path.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.activate()
	check_almost_eq(enemy.max_health, 60.0)
	check_almost_eq(enemy.move_speed, 2.2)
	check_eq(enemy.reward, 12)
	check(not enemy.get_visual().has_model(), "ohne configure() bleibt der alte Prototyp")
	enemy.configure("unbekannt")
	check_eq(enemy.get_type(), "")
	check_almost_eq(enemy.base_health, 60.0)


# --- Modelle und Größen -----------------------------------------------------------

func test_each_type_builds_a_detailed_distinct_model() -> void:
	var required := {
		"stormtrooper": ["Torso", "Head", "ArmL", "ArmR", "LegL", "KneeL", "LegR", "KneeR"],
		"scout": ["Torso", "Head", "ArmL", "ArmR", "LegL", "KneeL", "LegR", "KneeR"],
		"shield_bearer": ["Torso", "Head", "ArmL", "ArmR", "LegL", "KneeL", "LegR", "KneeR", "Shield"],
		"technician": ["Torso", "Head", "ArmL", "ArmR", "LegL", "KneeL", "LegR", "KneeR"],
		"atSt": ["Cockpit", "LegL", "ShinL", "LegR", "ShinR"],
		"atAt": ["Body", "Head", "LegFL", "ShinFL", "LegFR", "ShinFR", "LegBL", "ShinBL", "LegBR", "ShinBR"],
	}
	var glow_parts := {
		"stormtrooper": ["Torso"],
		"scout": ["Head", "Torso"],
		"shield_bearer": ["Head", "Shield", "Torso"],
		"technician": ["Head", "Torso"],
		"atSt": ["Cockpit"],
		"atAt": ["Body", "Head"],
	}
	var triangles: Dictionary = {}
	var model_names: Dictionary = {}
	for type in GameData.enemy_types():
		var enemy := _make_enemy(type)
		var vis := enemy.get_visual()
		check_not_null(vis)
		check(vis.has_model(), "Modell für %s gebaut" % type)
		var model_name := EnemyModels.model_name_for(type, 0, "hoth_arctic")
		check(not model_name.is_empty() and not model_names.has(model_name), "%s hat ein eigenes Hoth-Modell (%s)" % [type, model_name])
		model_names[model_name] = type
		check_eq(vis.get_animation_state(), "idle")
		var names := vis.get_part_names()
		for part_name in required[type]:
			check(names.has(part_name), "%s hat Teil %s" % [type, part_name])
			var part := vis.get_part(part_name)
			check_not_null(part.get_node_or_null("Solid"), "%s/%s hat Festkörper-Mesh" % [type, part_name])
		for part_name in glow_parts[type]:
			check_not_null(vis.get_part(part_name).get_node_or_null("Glow"), "%s/%s hat Leucht-Mesh" % [type, part_name])
		triangles[type] = vis.get_triangle_count()
		check(int(triangles[type]) > 1200, "%s ist kein primitives Platzhaltermodell (%d Dreiecke)" % [type, int(triangles[type])])
		check_null(vis.get_node_or_null("SnowKick"), "%s: kein Schneestaub-Knoten mehr" % type)
		var particle_nodes := 0
		for child in vis.get_children():
			if child is CPUParticles3D or child is GPUParticles3D:
				particle_nodes += 1
		check_eq(particle_nodes, 0, "%s hat keine Partikelwolke unter den Füßen" % type)
		# Kollisionsradius und Lebensbalken kommen aus denselben Modelldaten.
		check_almost_eq(enemy.radius, GameData.px(float(EXPECTED[type]["radius"])), 0.0001)
		check(enemy.get_visual().get_model_radius() <= enemy.radius + 0.2, "Modellradius passt zum Kollisionsradius")
	check_eq(model_names.size(), 6, "sechs unterschiedliche Hoth-Modelle")
	check(EnemyModels.model_name_for("stormtrooper", 1, "hoth_arctic") != EnemyModels.model_name_for("stormtrooper", 0, "hoth_arctic"), "Kommandant hat ein eigenes Modell")
	check_eq(int(EnemyModels.cache_size()) >= 6, true, "Modelle sind zwischengespeichert (alle sechs Typen)")
	EnemyModels.get_spec("stormtrooper", 1)
	check_eq(int(EnemyModels.cache_size()) >= 7, true, "Kommandanten-Variante hat einen eigenen Cache-Eintrag")
	check_eq(EnemyModels.get_spec("atAt")["triangles"], triangles["atAt"], "zweiter Aufruf nutzt den Cache")


func test_model_sizes_and_health_bars_match_game_data() -> void:
	# Modellmaße und Lebensbalken je Gegnertyp (inkl. Späher, Schildträger, Feldtechniker).
	var stats := {
		"stormtrooper": {"h": [1.70, 2.00], "r": [0.35, 0.50], "bar": 2.08, "scale": 0.82},
		"scout": {"h": [1.70, 2.00], "r": [0.35, 0.50], "bar": 2.06, "scale": 0.78},
		"shield_bearer": {"h": [1.90, 2.25], "r": [0.50, 0.75], "bar": 2.36, "scale": 1.0},
		"technician": {"h": [1.75, 2.05], "r": [0.38, 0.55], "bar": 2.12, "scale": 0.86},
		"atSt": {"h": [2.20, 2.80], "r": [0.60, 0.90], "bar": 2.98, "scale": 1.15},
		"atAt": {"h": [3.10, 3.60], "r": [1.00, 1.50], "bar": 3.75, "scale": 1.70},
	}
	var heights: Dictionary = {}
	var radii: Dictionary = {}
	for type in GameData.enemy_types():
		var enemy := _make_enemy(type)
		var vis := enemy.get_visual()
		var exp: Dictionary = stats[type]
		var h := vis.get_model_height()
		var r := vis.get_model_radius()
		check(h >= float(exp["h"][0]) and h <= float(exp["h"][1]), "%s Höhe %.2f m" % [type, h])
		check(r >= float(exp["r"][0]) and r <= float(exp["r"][1]), "%s Grundradius %.2f m" % [type, r])
		heights[type] = h
		radii[type] = r
		check_almost_eq(enemy.health_bar_height, float(exp["bar"]), 0.001)
		check(enemy.health_bar_height > h + 0.1, "Lebensbalken liegt über dem Modell")
		var bar := enemy.get_node("HealthBar") as Node3D
		check_almost_eq(bar.scale.x, float(exp["scale"]), 0.001)
		enemy.take_damage(1.0)
		check(bar.visible, "verletzter Gegner zeigt seinen Lebensbalken")
		check(bar.global_position.y >= enemy.global_position.y + h, "Balken sitzt über der Modellhöhe")
	# Größenordnung nach Rolle: Infanterie kleiner als der massige Schildträger, Fahrzeuge darüber.
	check(float(heights["shield_bearer"]) > float(heights["stormtrooper"]), "Schildträger überragt Sturmtruppler")
	check(float(heights["shield_bearer"]) > float(heights["scout"]), "Schildträger überragt Schneespäher")
	check(float(radii["shield_bearer"]) > float(radii["stormtrooper"]), "Schildträger ist breiter als Sturmtruppler")
	check(float(heights["atSt"]) > float(heights["shield_bearer"]), "AT-ST überragt Infanterie")
	check(float(heights["atAt"]) > float(heights["atSt"]), "AT-AT überragt AT-ST")
	check(float(radii["atAt"]) > float(radii["atSt"]) and float(radii["atSt"]) > float(radii["shield_bearer"]), "Grundradien wachsen mit der Rolle")


# --- Animationen -----------------------------------------------------------------

func test_idle_animation_is_alive_and_type_specific() -> void:
	for type in GameData.enemy_types():
		var enemy := _make_enemy(type)
		var vis := enemy.get_visual()
		var scan_part_name := "Head"
		if type == "atSt":
			scan_part_name = "Cockpit"
		elif type == "stormtrooper":
			scan_part_name = "Head"
		vis.advance(0.2, 0.0, false)
		check_eq(vis.get_animation_state(), "idle")
		var scan_part := vis.get_part(scan_part_name)
		var scan_a := scan_part.rotation.y
		var root := vis.get_root_node()
		vis.advance(1.6, 0.0, false)
		check_eq(vis.get_animation_state(), "idle")
		check(absf(scan_part.rotation.y - scan_a) > 0.02, "%s: Kopf/Wanne scannt in Idle" % type)
		check(absf(root.position.y) < 0.03, "%s: Idle bleibt am Boden" % type)
		var leg_name := "LegL"
		if type == "atAt":
			leg_name = "LegFL"
		check_almost_eq(vis.get_part(leg_name).rotation.x, 0.0, 0.001, "Beine ruhen in Idle")


func test_walk_animation_moves_limbs_with_type_specific_gait() -> void:
	var rates: Array[float] = []
	var rate_by_type: Dictionary = {}
	for type in GameData.enemy_types():
		var enemy := _make_enemy(type)
		var vis := enemy.get_visual()
		var leg_a_name := "LegL"
		var leg_b_name := "LegR"
		var knee_name := "KneeL"
		if type == "atSt":
			knee_name = "ShinL"
		elif type == "atAt":
			leg_a_name = "LegFL"
			leg_b_name = "LegFR"
			knee_name = "ShinFL"
		var leg_a := vis.get_part(leg_a_name)
		var leg_b := vis.get_part(leg_b_name)
		var knee := vis.get_part(knee_name)
		var min_a := 999.0
		var max_a := -999.0
		var min_knee := 999.0
		var max_body_roll := 0.0
		for i in 90:
			vis.advance(1.0 / 60.0, enemy.move_speed, true)
			min_a = minf(min_a, leg_a.rotation.x)
			max_a = maxf(max_a, leg_a.rotation.x)
			min_knee = minf(min_knee, knee.rotation.x)
			if type == "atAt":
				max_body_roll = maxf(max_body_roll, absf(vis.get_part("Body").rotation.z))
		check_eq(vis.get_animation_state(), "move")
		check(vis.get_walk_phase() > 1.0, "Schrittphase läuft weiter")
		check(max_a - min_a > 0.25, "%s: Beine schwingen (%.2f rad)" % [type, max_a - min_a])
		check(min_knee < -0.05, "%s: Knie/Schienbein beugt sich" % type)
		check(absf(leg_a.rotation.x + leg_b.rotation.x) < 0.02, "%s: Gegenbeine schwingen gegenphasig" % type)
		if type == "atAt":
			check(absf(leg_a.rotation.x - vis.get_part("LegBR").rotation.x) < 0.02, "AT-AT: diagonales Beinpaar gleichphasig")
			check(max_body_roll > 0.005, "AT-AT: Rumpf wankt beim Gehen")
		rates.append(vis.get_stride_rate())
		rate_by_type[type] = vis.get_stride_rate()
		# Zurück in Idle: Beine ruhen.
		vis.advance(1.5, 0.0, false)
		check_eq(vis.get_animation_state(), "idle")
		check(absf(leg_a.rotation.x) < 0.01, "%s: Bein kehrt in Ruheposition zurück" % type)
	check(rates.size() == 6)
	check(float(rate_by_type["stormtrooper"]) > float(rate_by_type["atSt"]) and float(rate_by_type["atSt"]) > float(rate_by_type["atAt"]), "Schrittfrequenz: Truppler schneller als AT-ST, AT-ST schneller als AT-AT")
	check(float(rate_by_type["scout"]) > float(rate_by_type["stormtrooper"]), "Schrittfrequenz: Schneespäher schreitet am schnellsten")
	check(float(rate_by_type["shield_bearer"]) < float(rate_by_type["stormtrooper"]), "Schrittfrequenz: Schildträger stampft schwerer")


func test_movement_along_path_uses_pathfollow_and_animates() -> void:
	_start_game()
	var enemy := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0)
	check(enemy is PathFollow3D)
	check_eq(enemy.get_parent(), _game.map.path, "Gegner bleibt im PathFollow3D-Pfadsystem")
	check_eq(enemy.get_type(), "stormtrooper")
	enemy.set_physics_process(false)
	var curve := _game.map.path.curve
	check_almost_eq(enemy.progress, 0.0, 0.001)
	var speed := enemy.move_speed
	check_almost_eq(speed, GameData.px(46.0), 0.0001, "Originalspeed 46 px/s = 1,725 m/s")
	enemy.advance(2.0)
	check_almost_eq(enemy.progress, speed * 2.0, 0.001, "Fortschritt entlang des Pfades")
	var expected := curve.sample_baked(enemy.progress)
	check(enemy.global_position.distance_to(expected) < 0.05, "Position folgt der Pfadkurve")
	check(enemy.global_position.distance_to(Vector3.ZERO) > 3.0, "Gegner hat sich wirklich bewegt")
	check_eq(enemy.get_visual().get_animation_state(), "move")
	check(enemy.get_visual().get_walk_phase() > 1.0, "Laufanimation läuft während der Bewegung")
	# Bewegungsrichtung folgt der Pfadtangente.
	var tangent := curve.sample_baked_with_rotation(enemy.progress).basis.z
	check(tangent.length() > 0.5, "Pfadtangente gültig")


func test_enemy_models_use_detailed_armor_materials() -> void:
	for type in ["stormtrooper", "atSt", "atAt"]:
		var enemy := _make_enemy(type)
		var vis := enemy.get_visual()
		var solid := vis.find_child("Solid", true, false) as MeshInstance3D
		check_not_null(solid, "%s hat ein Panzer-Mesh" % type)
		var mat := solid.material_override as ShaderMaterial
		check(mat != null and mat.shader.resource_path.ends_with("hardsurface.gdshader"), "%s nutzt das Low-Poly-Panzerungsmaterial" % type)
		check(float(mat.get_shader_parameter("facet_tint")) > 0.1, "%s hat Facettentöne (Low-Poly-Malstil)" % type)
		check(float(mat.get_shader_parameter("facet_edge")) > 0.2, "%s hat harte Facettenkanten" % type)
		check(float(mat.get_shader_parameter("micro_amount")) < 0.2, "%s ist körnungsfrei (Low-Poly)" % type)
		if type == "stormtrooper":
			check_almost_eq(float(mat.get_shader_parameter("panel_scale")), 0.0, 0.001, "Sturmtruppler: keine feine Plattenstruktur auf der Rüstung")
		else:
			check(float(mat.get_shader_parameter("panel_scale")) > 0.5, "%s hat grobe Panzerplatten mit harten Fugen" % type)
		check(float(mat.get_shader_parameter("snow_amount")) > 0.2, "%s bekommt Schnee auf Oberseiten" % type)


func test_hit_reaction_flashes_and_recovers() -> void:
	var enemy := _make_enemy("stormtrooper")
	var vis := enemy.get_visual()
	vis.advance(0.05, 0.0, false)
	check_almost_eq(vis.get_solid_emission_energy(), 0.0, 0.001, "kein Leuchten im Ruhezustand")
	enemy.take_damage(5.0)
	check(enemy.is_alive())
	check_almost_eq(enemy.health, 29.0, 0.001)
	check_eq(vis.get_animation_state(), "hit")
	check(vis.is_hit_reacting())
	vis.advance(0.03, 0.0, false)
	var root := vis.get_root_node()
	check(vis.get_solid_emission_energy() > 0.05, "Treffer lässt den Panzer aufleuchten")
	check(root.position.z > 0.01, "Treffer drückt den Gegner zurück")
	check(root.scale.x > 1.005 and root.scale.y < 0.998, "Treffer staucht das Modell kurz")
	check(vis.get_glow_multiplier() > 0.95, "Leuchtteile blitzen mit")
	vis.advance(0.30, 0.0, false)
	check(not vis.is_hit_reacting())
	check_eq(vis.get_animation_state(), "idle")
	check_almost_eq(vis.get_solid_emission_energy(), 0.0, 0.001, "Blitz klingt ab")
	check(absf(root.position.z) < 0.003, "Rückstoß kehrt zurück")
	check(absf(root.scale.x - 1.0) < 0.003, "Stauchung löst sich")
	# Auch die schweren Läufer reagieren mit Blitz und Kick.
	for type in ["atSt", "atAt"]:
		var heavy := _make_enemy(type)
		var hvis := heavy.get_visual()
		hvis.advance(0.05, 0.0, false)
		heavy.take_damage(1.0)
		check_eq(hvis.get_animation_state(), "hit")
		hvis.advance(0.02, 0.0, false)
		check(hvis.get_solid_emission_energy() > 0.02, "%s blitzt bei Treffer" % type)
		check(hvis.get_root_node().rotation.x > 0.005, "%s wird kurz angestoßen" % type)
		hvis.advance(0.3, 0.0, false)
		check_eq(hvis.get_animation_state(), "idle")


# --- Tod, Kollision und Pooling ---------------------------------------------------

func test_death_animation_per_type_plays_and_finishes() -> void:
	var durations: Array[float] = []
	var durations_by_type: Dictionary = {}
	for type in GameData.enemy_types():
		var enemy := _make_enemy(type)
		var vis := enemy.get_visual()
		var died_count := [0]
		var finished_count := [0]
		enemy.died.connect(func(_e: Enemy) -> void: died_count[0] += 1)
		enemy.death_finished.connect(func(_e: Enemy) -> void: finished_count[0] += 1)
		var origin := enemy.global_position + Vector3(0.0, 0.8, 0.0)
		check_eq(Targeting.select_first([enemy], origin, 20.0), enemy, "lebender Gegner ist anvisierbar")
		vis.advance(0.05, 0.0, false)
		enemy.take_damage(100000.0)
		check_eq(died_count[0], 1, "%s: Tod löst died sofort aus" % type)
		check(not enemy.is_alive())
		check(enemy.is_dying(), "%s: Todesanimation läuft" % type)
		check_eq(vis.get_animation_state(), "death")
		check_eq(finished_count[0], 0)
		check_eq(Targeting.select_first([enemy], origin, 20.0), null, "sterbender Gegner ist kein Ziel mehr")
		var duration := enemy.get_death_duration()
		check(duration > 0.3)
		check_almost_eq(duration, vis.get_death_duration(), 0.001)
		durations.append(duration)
		durations_by_type[type] = duration
		var progress_before := enemy.progress
		enemy.take_damage(5.0)
		check_eq(died_count[0], 1, "kein zweiter Tod")
		check_almost_eq(enemy.health, 0.0, 0.001)
		enemy.advance(duration * 0.45)
		check_eq(vis.get_animation_state(), "death")
		check_almost_eq(vis.get_death_progress(), 0.45, 0.02)
		check_eq(finished_count[0], 0, "Animation noch nicht beendet")
		check(enemy.is_dying())
		check_almost_eq(enemy.progress, progress_before, 0.001, "sterbender Gegner bewegt sich nicht weiter")
		var root := vis.get_root_node()
		match type:
			"stormtrooper":
				check(root.rotation.x > 0.3, "Sturmtruppler fällt nach hinten")
				check(vis.get_part("LegL").rotation.x > 0.05, "Beine knicken ein")
			"scout":
				check(root.rotation.x > 0.3, "Schneespäher stürzt nach vorn")
				check(vis.get_part("KneeL").rotation.x < -0.1, "Knie knickt beim Sturz ein")
			"shield_bearer":
				check(root.rotation.x < -0.15, "Schildträger fällt nach hinten")
				check(vis.get_part("Shield") != null, "Schild bleibt beim Sturz am Träger")
			"technician":
				check(root.rotation.x > 0.3, "Feldtechniker fällt nach hinten")
				check(vis.get_part("ArmR").rotation.x < 0.0 or vis.get_part("Head").rotation.x < 0.0, "Werkzeugarm und Kopf sacken ab")
			"atSt":
				check(absf(root.rotation.z) > 0.1, "AT-ST kippt zur Seite")
				check(root.position.y < -0.05, "AT-ST sackt ab")
				check(absf(vis.get_part("Cockpit").rotation.x) > 0.03, "Cockpit kippt nach vorn")
			_:
				# atAt (Boss): Rütteln in der ersten Phase, danach schwerer Kollaps.
				check(absf(root.rotation.z) > 0.008, "AT-AT-Boss kippt beim Kollaps zur Seite")
				check(root.position.y < -0.01, "AT-AT-Boss sackt beim Kollaps ab")
		enemy.advance(duration * 0.6)
		check_eq(finished_count[0], 1, "%s: death_finished nach Animationsende" % type)
		check_eq(died_count[0], 1)
		check(not enemy.is_dying())
		check(not enemy.visible)
		check_eq(vis.get_animation_state(), "idle", "Modell wird für Pool-Nutzung zurückgesetzt")
		check_almost_eq(vis.get_root_node().position.length(), 0.0, 0.001)
		enemy.advance(1.0)
		check_eq(finished_count[0], 1, "death_finished nur einmal")
	check(durations.size() == 6)
	check(float(durations_by_type["stormtrooper"]) < float(durations_by_type["atSt"]) and float(durations_by_type["atSt"]) < float(durations_by_type["atAt"]), "Todesdauer: Truppler < AT-ST < AT-AT")
	check(float(durations_by_type["scout"]) < float(durations_by_type["stormtrooper"]), "Späher-Tod ist am kürzesten")
	check_almost_eq(float(durations_by_type["atAt"]), EnemyVisual.BOSS_DEATH_DURATION, 0.001, "Boss-Zerstörung dauert 2,2 s")


func test_pooling_reuses_enemy_nodes_after_death_animation() -> void:
	_start_game()
	_game.start_wave()
	_game.wave_manager.advance(0.0)
	var enemies := _game.get_active_enemies()
	check_eq(enemies.size(), 1)
	if enemies.is_empty():
		return
	var enemy := enemies[0]
	var created := _game.get_enemy_pool_created_count()
	check_eq(created, 16, "Startpool mit 16 Gegnern")
	var credits_before := _game.economy.resources
	enemy.take_damage(100000.0)
	check_eq(_game.economy.resources, credits_before + 12, "Belohnung sofort bei Tod")
	check_eq(_game.get_active_enemy_count(), 0)
	check(enemy.is_dying())
	check_eq(enemy.get_parent(), _game.map.path, "sterbender Gegner bleibt bis Animationsende im Pfad")
	check_eq(_game.get_enemy_pool_active_count(), 1)
	enemy.advance(enemy.get_death_duration() + 0.1)
	check(not enemy.is_dying())
	check_null(enemy.get_parent(), "nach der Todesanimation zurück in den Pool")
	check_eq(_game.get_enemy_pool_active_count(), 0)
	check(_game.get_enemy_pool_available_count() >= 16)
	var again := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0)
	check_eq(_game.get_enemy_pool_created_count(), created, "Pool erzeugt keinen neuen Knoten")
	check(again.is_alive())
	check(again.visible)
	check_almost_eq(again.health, 34.0, 0.001)
	check_almost_eq(again.progress, 0.0, 0.001)
	var vis := again.get_visual()
	check_eq(vis.get_animation_state(), "idle")
	check_almost_eq(vis.get_root_node().position.length(), 0.0, 0.001)
	check_almost_eq(vis.get_solid_emission_energy(), 0.0, 0.001)


func test_pooled_enemy_can_switch_type_and_rebuilds_model() -> void:
	var enemy := _make_enemy("stormtrooper")
	var vis := enemy.get_visual()
	check(vis.get_part_names().has("Torso"))
	var torso_mesh: Mesh = vis.get_part("Torso").get_node("Solid").mesh
	enemy.take_damage(100000.0)
	enemy.advance(1.0)
	check(not enemy.is_dying())
	enemy.configure("atSt")
	enemy.activate(1.0, 1.0)
	check_almost_eq(enemy.base_health, 150.0, 0.001)
	check_almost_eq(enemy.get_armor(), 3.0, 0.001)
	check(vis.get_part_names().has("Cockpit"), "AT-ST-Modell ersetzt das Truppler-Modell")
	check(not vis.get_part_names().has("Torso"))
	check(not vis.get_part_names().has("ArmL"))
	check_almost_eq(vis.get_health_bar_y(), 2.98, 0.001)
	enemy.deactivate()
	enemy.configure("atAt")
	enemy.activate(1.0, 1.0)
	check(enemy.is_boss())
	check_almost_eq(enemy.max_health, 3600.0, 0.001)
	check(vis.get_part_names().has("Body"))
	check(vis.get_part_names().has("LegFL"))
	check_almost_eq(vis.get_health_bar_y(), 3.75, 0.001)
	enemy.deactivate()
	enemy.configure("stormtrooper", 0)
	enemy.activate()
	check(vis.get_part_names().has("Torso"))
	check(vis.get_part("Torso").get_node("Solid").mesh == torso_mesh, "Mesh kommt aus dem Modell-Cache")


# --- Integration im Spiel ---------------------------------------------------------

func test_game_spawns_configured_stormtroopers_with_commander_variant() -> void:
	_start_game()
	check(_game.wave_manager.uses_definitions(), "Originalwellen (Teilschritt 4.3) sind im Spiel aktiv")
	_game.start_wave()
	_game.wave_manager.advance(0.0)
	var enemies := _game.get_active_enemies()
	check_eq(enemies.size(), 1)
	if enemies.is_empty():
		return
	var first := enemies[0]
	first.set_physics_process(false)
	check_eq(first.get_type(), "stormtrooper")
	check_eq(first.get_display_name(), "Sturmtruppler")
	check_almost_eq(first.base_health, 34.0, 0.001)
	check_almost_eq(first.health, 34.0, 0.001)
	check_almost_eq(first.move_speed, GameData.px(46.0), 0.0001)
	check_eq(first.reward, 12)
	check(first.get_visual().has_model(), "echtes Sturmtruppler-Modell im laufenden Spiel")
	check_eq(first.get_variant(), 0, "erster Truppler ist normal")
	var spawned: Array[Enemy] = []
	for i in 4:
		var extra := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0)
		extra.set_physics_process(false)
		spawned.append(extra)
	var variants: Array[int] = []
	for extra in spawned:
		variants.append(extra.get_variant())
	check_eq(variants, [0, 0, 0, 1] as Array[int], "jeder fünfte Sturmtruppler ist Kommandant")
	var commander := spawned[3]
	var mesh_normal: Mesh = first.get_visual().get_part("Torso").get_node("Solid").mesh
	var mesh_commander: Mesh = commander.get_visual().get_part("Torso").get_node("Solid").mesh
	check(mesh_normal != mesh_commander, "Kommandant hat eigenes Schulterstück-Modell")


func test_boss_bar_follows_atat_health_and_hides_on_death() -> void:
	_start_game()
	check(not _game.hud.is_boss_bar_visible(), "ohne Boss keine Leiste")
	_game.wave_manager.enemy_type_spawn_requested.emit(10, "atAt")
	var enemies := _game.get_active_enemies()
	check_eq(enemies.size(), 1)
	if enemies.is_empty():
		return
	var boss := enemies[0]
	boss.set_physics_process(false)
	check_eq(boss.get_type(), "atAt")
	check(boss.is_boss())
	check_almost_eq(boss.health, 3600.0, 0.001, "Boss wird nicht skaliert")
	check_almost_eq(boss.get_armor(), 6.0, 0.001)
	check_eq(boss.damage_to_base, 20)
	check(_game.hud.is_boss_bar_visible(), "Boss-Leiste erscheint mit dem AT-AT")
	check_eq(_game.hud.get_boss_title_text(), "AT-AT  ·  3600 / 3600")
	check_almost_eq(_game.hud.get_boss_ratio(), 1.0, 0.001)
	boss.take_damage(600.0)
	check_eq(_game.hud.get_boss_title_text(), "AT-AT  ·  3000 / 3600")
	check_almost_eq(_game.hud.get_boss_ratio(), 3000.0 / 3600.0, 0.002)
	_game.wave_manager.enemy_type_spawn_requested.emit(5, "atSt")
	enemies = _game.get_active_enemies()
	check_eq(enemies.size(), 2)
	var walker: Enemy = null
	for e in enemies:
		if e.get_type() == "atSt":
			walker = e
	check_not_null(walker)
	if walker != null:
		walker.set_physics_process(false)
		check_almost_eq(walker.health, 180.0, 0.001, "AT-ST in Welle 5: 150 LP × 1,2")
		check_almost_eq(walker.get_armor(), 3.0, 0.001)
		walker.take_damage(20.0)
		check_eq(_game.hud.get_boss_title_text(), "AT-AT  ·  3000 / 3600", "AT-ST-Treffer ändert die Boss-Leiste nicht")
	check(_game.hud.is_boss_bar_visible())
	boss.take_damage(100000.0)
	check(not _game.hud.is_boss_bar_visible(), "Boss-Leiste verschwindet beim Tod des AT-AT")
	check(boss.is_dying(), "AT-AT spielt seine Todesanimation")
	check_eq(_game.get_active_enemy_count(), 1)
	check_almost_eq(boss.get_death_duration(), EnemyVisual.BOSS_DEATH_DURATION, 0.001, "Boss-Zerstörung dauert 2,2 s")
	boss.advance(boss.get_death_duration() + 0.05)
	check(not boss.is_dying())
	check_eq(_game.hud.is_boss_bar_visible(), false)
	_game.start_new_game()
	check(not _game.hud.is_boss_bar_visible())
	check_eq(_game.get_active_enemy_count(), 0)
	check_eq(_game.get_enemy_pool_active_count(), 0)
