extends TestCase
## Tests der planetenspezifischen Gegnerfraktionen (Kampfsystem-Overhaul, Phase 1):
## Datenvalidierung, Hoth-Fraktion, Modellzuordnung je Gegnertyp, Trennung von Gameplay,
## Darstellung und Planetenzuordnung sowie die vorbereiteten Designrichtungen künftiger Biome.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_enemy_factions_settings.cfg"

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


func test_faction_registry_is_valid_and_only_hoth_is_playable() -> void:
	check(EnemyFactionData.validate_all().is_empty(), "Frauenregister ist konsistent: %s" % str(EnemyFactionData.validate_all()))
	check_eq(EnemyFactionData.faction_ids(), ["hoth_arctic"] as Array[String], "genau eine Fraktion: Hoth")
	check_eq(EnemyFactionData.DEFAULT_FACTION_ID, "hoth_arctic")
	check(not EnemyFactionData.get_faction("hoth_arctic").is_empty())
	check(EnemyFactionData.get_faction("unbekannt").is_empty(), "unbekannte Fraktion liefert keinen Eintrag")
	# Keine neuen Planeten: nur Hoth bleibt spielbar, mit sechs Leveln.
	check_eq(CampaignData.planet_ids(), ["hoth"] as Array[String], "nur der Eisplanet ist registriert")
	check_eq(CampaignData.level_ids_for("hoth"), ["echo_base", "whiteout_canyon", "frozen_lake", "abandoned_iceworks", "shattered_ridge", "glacier_fortress"] as Array[String], "sechs Hoth-Level sind vorhanden")
	for profile_id in EnemyFactionData.FUTURE_BIOME_PROFILES:
		check(not EnemyFactionData.FACTIONS.has(str(profile_id)), "Designrichtung %s ist keine spielbare Fraktion" % str(profile_id))
		check(not CampaignData.has_planet(str(profile_id)), "Designrichtung %s ist kein Level" % str(profile_id))


func test_hoth_faction_defines_every_enemy_with_own_model_and_builder() -> void:
	var faction := EnemyFactionData.faction_for_planet("hoth")
	check_eq(str(faction.get("id", "")), "hoth_arctic", "Hoth nutzt die arktische Garnison")
	check_eq(str(faction.get("biome", "")), "ice")
	check(not str(faction.get("subtitle", "")).is_empty())
	check(not str(faction.get("description", "")).is_empty())
	var roster := EnemyFactionData.roster_for("hoth_arctic")
	for type in GameData.enemy_types():
		check(roster.has(type), "Hoth-Roster enthält %s" % type)
		check(not EnemyFactionData.model_name("hoth_arctic", type, 0).is_empty(), "%s hat ein Hoth-Modell" % type)
		check(not EnemyFactionData.builder_kind("hoth_arctic", type).is_empty(), "%s hat einen Modell-Builder" % type)
	check_eq(roster.size(), 6, "Roster umfasst sechs Gegnertypen")
	# Eigene Builder je Rolle: kein Gegnertyp ist nur ein umgefärbter anderer.
	check_eq(EnemyFactionData.builder_kind("hoth_arctic", "stormtrooper"), "trooper")
	check_eq(EnemyFactionData.builder_kind("hoth_arctic", "scout"), "scout")
	check_eq(EnemyFactionData.builder_kind("hoth_arctic", "shield_bearer"), "shield_bearer")
	check_eq(EnemyFactionData.builder_kind("hoth_arctic", "technician"), "technician")
	check_eq(EnemyFactionData.builder_kind("hoth_arctic", "atSt"), "atSt")
	check_eq(EnemyFactionData.builder_kind("hoth_arctic", "atAt"), "atAt")
	check_eq(str(faction.get("boss", "")), "atAt", "AT-AT ist der Boss der Hoth-Fraktion")
	check_eq(str(faction.get("boss_title", "")), "AT-AT")
	# Sturmtruppler und Kommandant sind getrennte Modellvarianten.
	var variants: Array = (faction["roster"]["stormtrooper"] as Dictionary).get("variants", [])
	check_eq(variants.size(), 2, "Sturmtruppler + Kommandant als zwei Varianten")
	check(str(variants[0]) != str(variants[1]), "Kommandant nutzt ein anderes Modell")
	# Alle Modellnamen (inkl. Kommandant) sind eindeutig.
	var names: Array[String] = []
	for type in GameData.enemy_types():
		names.append(EnemyFactionData.model_name("hoth_arctic", type, 0))
	names.append(EnemyFactionData.model_name("hoth_arctic", "stormtrooper", 1))
	for i in names.size():
		for j in range(i + 1, names.size()):
			check(names[i] != names[j], "Modellnamen %s und %s sind verschieden" % [names[i], names[j]])


func test_hoth_palette_materials_and_effects_are_arctic() -> void:
	var faction := EnemyFactionData.faction_for_planet("hoth")
	var palette := EnemyFactionData.palette_for("hoth_arctic")
	for key in ["armor", "cloth", "gear", "signal", "shield", "repair"]:
		check(palette.has(key), "Palette enthält %s" % key)
		check(palette[key] is Color, "%s ist eine Farbe" % key)
	var armor: Color = palette["armor"]
	var gear: Color = palette["gear"]
	var signal_color: Color = palette["signal"]
	check(armor.b >= armor.r and armor.v > 0.6, "Rüstung ist hell und kühl (Wintertarnung)")
	check(gear.v < armor.v, "Ausrüstung dunkler als die Rüstung")
	check(signal_color.b > signal_color.r, "Signal-/Schildfarbe ist eisblau")
	var effects := EnemyFactionData.effects_for("hoth_arctic")
	for key in ["shot_color", "hit_color", "death_color"]:
		check(effects.get(key) is Color, "Effektfarbe %s vorhanden" % key)
	check_eq(str(effects.get("debris", "")), "snow", "Trümmer-/Todeseffekt ist Schnee")
	check_eq(str(faction.get("material_preset", "")), "trooper")
	check_eq(str(faction.get("walker_preset", "")), "walker")
	check(float((faction.get("material_overrides", {}) as Dictionary).get("snow_amount", 0.0)) > 0.5, "Hoth-Material mit erhöhtem Schneeanteil")
	check(EnemyFactionData.faction_for_planet("tatooine").is_empty(), "kein Planet ohne Fraktionseintrag")
	check(EnemyFactionData.faction_for_planet("unbekannt").is_empty())


func test_future_biome_profiles_prepare_later_planets_without_creating_them() -> void:
	var profiles := EnemyFactionData.FUTURE_BIOME_PROFILES
	for biome in ["desert", "volcanic", "jungle", "industrial"]:
		check(profiles.has(biome), "Designrichtung %s vorbereitet" % biome)
		var p: Dictionary = profiles[biome]
		check(not str(p.get("name", "")).is_empty())
		check(not str(p.get("design", "")).is_empty(), "%s: Designbeschreibung" % biome)
		check((p.get("gear", []) as Array).size() >= 3, "%s: Ausrüstungsliste" % biome)
		var pal: Dictionary = p.get("palette", {})
		for key in ["armor", "cloth", "gear", "signal", "shield"]:
			check(pal.get(key) is Color, "%s: Palettenfarbe %s" % [biome, key])
	# Die Richtungen unterscheiden sich deutlich (nicht dieselbe Palette mit anderem Namen).
	var biomes: Array = profiles.keys()
	for i in biomes.size():
		for j in range(i + 1, biomes.size()):
			var a: Dictionary = profiles[biomes[i]]["palette"]
			var b: Dictionary = profiles[biomes[j]]["palette"]
			check((a["armor"] as Color) != (b["armor"] as Color), "%s und %s haben verschiedene Rüstungsfarben" % [biomes[i], biomes[j]])
	check_eq(profiles.size(), 4, "genau vier vorbereitete Designrichtungen")


func test_gameplay_data_and_visual_profile_are_separate() -> void:
	# Gameplay-Daten enthalten nur Werte/Verhalten, keine Modell- oder Fraktionsangaben.
	for type in GameData.enemy_types():
		var def: Dictionary = GameData.enemy(type)
		for visual_key in ["model", "models", "builder", "variants", "faction", "faction_id", "palette"]:
			check(not def.has(visual_key), "%s: Gameplay-Daten enthalten kein Darstellungsfeld %s" % [type, visual_key])
		check(def.has("hp") and def.has("speed") and def.has("reward") and def.has("radius") and def.has("armor"), "%s: vollständige Kampfwerte" % type)
	# Dieselbe Gameplay-Logik kann mit einem anderen visuellen Profil kombiniert werden:
	# fehlt eine Fraktion, greift das Standardprofil, ohne die Werte zu ändern.
	check_eq(EnemyFactionData.model_name("", "scout", 0), "hoth_snow_scout", "Fallback auf das Standardmodell")
	check_eq(EnemyFactionData.builder_kind("zukunft", "scout"), "scout", "Builder-Fallback je Gegnertyp")
	check_eq(GameData.enemy_behavior("scout"), "scout")
	check_eq(GameData.enemy_behavior("shield_bearer"), "shield")
	check_eq(GameData.enemy_behavior("technician"), "technician")
	check_eq(GameData.enemy_behavior("atSt"), "")
	check(GameData.is_mechanical("atSt") and GameData.is_mechanical("atAt"))
	check(not GameData.is_mechanical("scout") and not GameData.is_mechanical("shield_bearer") and not GameData.is_mechanical("technician"))


func test_game_spawns_hoth_models_for_every_enemy_type() -> void:
	check_eq(_game.get_enemy_faction_id(), "hoth_arctic", "Spiel nutzt die Hoth-Fraktion")
	var seen_models: Dictionary = {}
	for type in GameData.enemy_types():
		var enemy := _game.spawn_enemy(type, 1, 1.0, 1.0, 0)
		enemy.set_physics_process(false)
		check_eq(enemy.get_faction_id(), "hoth_arctic", "%s trägt die Fraktions-ID" % type)
		var vis := enemy.get_visual()
		check(vis.has_model(), "%s: Modell gebaut" % type)
		var expected_model := EnemyFactionData.model_name("hoth_arctic", type, 0)
		check_eq(EnemyModels.model_name_for(type, 0, "hoth_arctic"), expected_model)
		seen_models[expected_model] = true
		if type == "stormtrooper" or type == "atSt" or type == "atAt":
			var arctic_parts := 0
			for part_name in vis.get_part_names():
				if str(part_name).begins_with("Arctic"):
					arctic_parts += 1
			check(arctic_parts >= 2, "%s trägt sichtbares Hoth-Winterkit (%d Teile)" % [type, arctic_parts])
	check_eq(seen_models.size(), 6, "sechs verschiedene Hoth-Modelle im Spiel")
	check(_game.get_active_enemies().size() >= 6)


func test_hoth_visual_identity_is_more_than_recolor() -> void:
	# Unterschiedliche Silhouetten/Bauteile und Dreieckszahlen statt reiner Farbwechsel.
	var triangle_counts: Dictionary = {}
	for type in GameData.enemy_types():
		var enemy := _game.spawn_enemy(type, 1, 1.0, 1.0, 0)
		enemy.set_physics_process(false)
		var vis := enemy.get_visual()
		var tris := vis.get_triangle_count()
		check(tris > 1200, "%s hat ein ausgearbeitetes Modell (%d Dreiecke)" % [type, tris])
		check(not triangle_counts.has(tris), "%s hat eine eigene Geometrie (%d Dreiecke)" % [type, tris])
		triangle_counts[tris] = type
		# Jeder Typ hat eine eigene Teilmenge (Rolle in der Silhouette erkennbar).
		var names := vis.get_part_names()
		if type == "shield_bearer":
			check(names.has("Shield"), "Schildträger trägt ein eigenes Schildmodell")
		else:
			check(not names.has("Shield"), "%s trägt kein Schildmodell" % type)
	# Kommandant: eigenes Modell, eigene Geometrie.
	var trooper := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0, 0)
	var commander := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0, 1)
	trooper.set_physics_process(false)
	commander.set_physics_process(false)
	check_eq(commander.get_variant(), 1)
	check(EnemyModels.model_name_for("stormtrooper", 1, "hoth_arctic") != EnemyModels.model_name_for("stormtrooper", 0, "hoth_arctic"))
	check(commander.get_visual().get_triangle_count() != trooper.get_visual().get_triangle_count(), "Kommandant hat zusätzliche Ausrüstung")
	check_eq(trooper.get_visual().get_triangle_count(), 9536, "Sturmtruppler entspricht dem Hoth-Kit")
	# Hoth-Material: Schnee-/Eisüberzug ist Teil des Materialprofils.
	var spec: Dictionary = EnemyModels.get_spec("stormtrooper", 0, "hoth_arctic")
	check_eq(str(spec.get("faction", "")), "hoth_arctic")
	check(not str(spec.get("model", "")).is_empty())
	check(int(spec.get("triangles", 0)) == trooper.get_visual().get_triangle_count(), "Bauplan und Visual teilen sich die Modellzahlen")
