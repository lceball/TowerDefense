extends TestCase
## Tests der Multi-Planeten- und Levelarchitektur: zentrale Registrierung (CampaignData),
## Trennung globaler Einheiten / planetenspezifischer Gegner / kosmetischer Varianten,
## Kampagnenfortschritt (CampaignProgress) und strikte Begrenzung auf vorhandene Inhalte
## (nur Hoth mit Echo Base, keine Platzhalter-Planeten oder gesperrten Karten).


func test_only_hoth_with_echo_base_is_registered() -> void:
	check_eq(CampaignData.planet_ids(), ["hoth"] as Array[String], "nur der Eisplanet ist registriert")
	check(CampaignData.has_planet("hoth"))
	check_eq(CampaignData.level_ids_for("hoth"), ["echo_base"] as Array[String], "nur Echo Base ist vorhanden")
	check_eq(CampaignData.DEFAULT_PLANET_ID, "hoth")
	check_eq(CampaignData.DEFAULT_LEVEL_ID, "echo_base")
	check_eq(GameData.enemy_types(), ["stormtrooper", "atSt", "atAt"] as Array[String], "Gegner der Eiswelt unverändert")
	check_eq(GameData.tower_types(), ["clone_trooper", "clone_heavy", "ahsoka", "anakin"] as Array[String], "genau vier globale Einheiten")
	for other in ["tatooine", "dagobah", "bespin", "mustafar", "endor", "eiswind_kamm", "wampa_hoehlen"]:
		check(not CampaignData.has_planet(other), "kein Platzhalter-Planet %s" % other)
		check(CampaignData.levels_for(other).is_empty(), "keine Platzhalter-Level für %s" % other)
		check(CampaignData.get_level("hoth", other).is_empty(), "keine Platzhalter-Karte %s auf Hoth" % other)
		check(CampaignData.get_level("tatooine", other).is_empty())


func test_registry_validates_without_problems() -> void:
	var problems := CampaignData.validate()
	check(problems.is_empty(), "Registrierung ist konsistent: %s" % str(problems))


func test_hoth_profile_has_biome_palette_lighting_and_atmosphere() -> void:
	var hoth := CampaignData.get_planet("hoth")
	check_eq(str(hoth["biome"]), "ice")
	check_eq(str(hoth["weather"]), "snow")
	check_eq(str(hoth["name"]), "Hoth")
	check(str(hoth["subtitle"]).contains("Eiswelt"))
	var palette: Dictionary = hoth["palette"]
	for key in ["snow", "ice", "ice_deep", "rock", "sky_zenith", "fog"]:
		check(palette.has(key), "Palette enthält %s" % key)
		check(palette[key] is Color, "%s ist eine Farbe" % key)
	# Eiswelt-Palette bleibt kühl (Blau mindestens so stark wie Rot).
	var snow: Color = palette["snow"]
	check(snow.b >= snow.r, "Schneefarbe bleibt kühl")
	var lighting: Dictionary = hoth["lighting"]
	check((lighting["sun_direction"] as Vector3).length() > 0.5, "Sonnenrichtung gesetzt")
	check(lighting["sun_color"] is Color and lighting["fill_color"] is Color)
	check(float(lighting["ambient"]) > 0.0)
	var atmosphere: Dictionary = hoth["atmosphere"]
	check(float(atmosphere["fog_density"]) > 0.0)
	check(bool(atmosphere["snowfall"]))
	check(int(atmosphere["snow_flakes"]) == 130, "Schneeflockenzahl wie im Original")


func test_global_units_are_separate_from_planet_enemies_and_cosmetics() -> void:
	check_eq(CampaignData.global_unit_ids(), GameData.tower_types(), "globale Einheiten = die vier Turmtypen")
	check_eq(CampaignData.global_unit_ids().size(), 4)
	check_eq(CampaignData.enemy_types_for("hoth"), GameData.enemy_types(), "Hoth-Gegner sind die drei Originaltypen")
	for type in CampaignData.enemy_types_for("hoth"):
		check(GameData.is_enemy_type(type), "%s ist ein gültiger Gegnertyp" % type)
	check(CampaignData.enemy_types_for("unbekannt").is_empty(), "unbekannter Planet hat keine Gegner")
	# Kosmetische Varianten sind nur vorbereitet: auf Hoth trägt jede Einheit ihr Standarddesign.
	check(CampaignData.cosmetic_theme("hoth").is_empty(), "keine kosmetischen Varianten aktiv")
	for unit_id in CampaignData.global_unit_ids():
		check(CampaignData.unit_cosmetic("hoth", unit_id).is_empty(), "%s: Standarddesign" % unit_id)
	check(CampaignData.unit_cosmetic("hoth", "unbekannt").is_empty())
	check(CampaignData.unit_cosmetic("tatooine", "ahsoka").is_empty())
	check_eq(CampaignData.GLOBAL_STYLE_NAME, "Stylized Low-Poly Sci-Fi", "globaler Stilname")


func test_level_definitions_carry_waves_and_objectives() -> void:
	var def := CampaignData.get_level("hoth", "echo_base")
	check_eq(str(def["name"]), "Echo Base")
	check(int(def["seed"]) == 7)
	check_eq(str(def["biome"]), "ice")
	check_eq(str(def["map"]), "echo_base")
	var waves := CampaignData.waves_for("hoth", "echo_base")
	check_eq(waves.size(), 10, "zehn Originalwellen")
	check_eq(waves, GameData.WAVES, "Wellen kommen unverändert aus den Originaldaten")
	var objective := CampaignData.objective_for("hoth", "echo_base")
	check_eq(str(objective["type"]), "defend_base")
	check_eq(int(objective["lives"]), 20)
	check_eq(int(objective["waves"]), 10)
	check(CampaignData.get_level("hoth", "fehlt").is_empty())
	check(CampaignData.waves_for("hoth", "fehlt").is_empty())
	check(CampaignData.objective_for("hoth", "fehlt").is_empty())


func test_campaign_progress_unlocks_first_level_and_tracks_completion() -> void:
	var progress := CampaignProgress.new()
	check(progress.is_unlocked("hoth", "echo_base"), "erste Karte ist frei")
	check(not progress.is_completed("hoth", "echo_base"))
	check_eq(progress.unlocked_planets(), ["hoth"] as Array[String])
	check_eq(progress.unlocked_levels("hoth"), ["echo_base"] as Array[String])
	check(not progress.is_unlocked("hoth", "gibt_es_nicht"), "unbekanntes Level ist nie frei")
	check(not progress.is_unlocked("tatooine", "echo_base"))
	check(not progress.complete("hoth", "fehlt"), "unbekanntes Level wird nicht vermerkt")
	check(progress.complete("hoth", "echo_base", {"best_wave": 10, "lives_left": 14}))
	check(progress.is_completed("hoth", "echo_base"))
	check_eq(progress.best_wave("hoth", "echo_base"), 10)
	# Erneuter Abschluss mit schlechterem Ergebnis senkt den Bestwert nicht.
	check(progress.complete("hoth", "echo_base", {"best_wave": 6, "lives_left": 3}))
	check_eq(progress.best_wave("hoth", "echo_base"), 10)
	var data := progress.to_dict()
	var restored := CampaignProgress.new()
	restored.from_dict({"levels": {"hoth/echo_base": data["levels"]["hoth/echo_base"], "tatooine/echo_base": {"completed": true}}})
	check(restored.is_completed("hoth", "echo_base"), "Fortschritt übersteht Speichern/Laden")
	check_eq(restored.best_wave("hoth", "echo_base"), 10)
	check(not restored.is_unlocked("tatooine", "echo_base"), "unregistrierte Einträge werden verworfen")
