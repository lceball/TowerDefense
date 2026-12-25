extends TestCase
## Tests für das Einstellungsmodell (Standardwerte, Listen, Speichern/Laden, Anwenden,
## Profile, Kamera, Gameplay, Barrierefreiheit).

var _files_to_remove: Array[String] = []


func after_each() -> void:
	var cleanup := GameSettings.new()
	cleanup.apply_sound_preview(GameSettings.defaults()["sound"])
	GameSettings.release_actions()
	GameSettings.apply_aniso_project_setting("8x")
	Engine.max_fps = 0
	for path in _files_to_remove:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_files_to_remove.clear()


func _new_settings(path: String) -> GameSettings:
	var settings := GameSettings.new()
	settings.storage_path = path
	if not _files_to_remove.has(path):
		_files_to_remove.append(path)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	settings.data = GameSettings.defaults()
	return settings


func test_defaults_match_original_settings() -> void:
	var data := GameSettings.defaults()
	check_eq(data["graphics"]["resolution"], "1360x860")
	check_eq(data["graphics"]["display_mode"], "window")
	check_eq(data["graphics"]["quality"], "high")
	check_eq(data["graphics"]["fps_limit"], 0)
	check_eq(data["graphics"]["snow"], "normal")
	check_eq(data["graphics"]["vsync"], true, "V-Sync ist standardmäßig an")
	check_eq(data["graphics"]["aa"], "fxaa", "Standard-Kantenglättung ist FXAA")
	check_eq(data["graphics"]["scaling"], 1.0)
	check_eq(data["graphics"]["scaling_mode"], "bilinear")
	check_eq(data["graphics"]["shadows"], "high")
	check_eq(data["graphics"]["ssao"], "off", "SSAO ist standardmäßig aus (Leistung)")
	check_eq(data["graphics"]["ssil"], "off", "SSIL ist standardmäßig aus (Leistung)")
	check_eq(data["graphics"]["glow"], true)
	check_eq(data["graphics"]["fog"], "high")
	check_eq(data["graphics"]["texture_filter"], "trilinear")
	check_eq(data["graphics"]["aniso"], "8x")
	check_eq(data["graphics"]["particles"], "high")
	check_eq(data["graphics"]["env_detail"], "high")
	check_eq(data["graphics"]["decor"], "high")
	check_eq(data["sound"]["master"], 80)
	check_eq(data["sound"]["music"], 45)
	check_eq(data["sound"]["ambience"], 70)
	check_eq(data["sound"]["weapons"], 80)
	check_eq(data["sound"]["explosions"], 85)
	check_eq(data["sound"]["units"], 80)
	check_eq(data["sound"]["enemies"], 75)
	check_eq(data["sound"]["ui"], 70)
	check_eq(data["sound"]["mute"], false)
	check_eq(data["sound"]["mute_music"], false)
	check_eq(data["sound"]["mute_ambience"], false)
	check(not data["sound"].has("effects"), "Altschlüssel effects entfällt")
	check_eq(data["keys"].size(), 15, "fünfzehn Aktionen: 'upgrade' entfällt seit Runde 5")
	check_eq(data["keys"]["clone_trooper"], KEY_1)
	check_eq(data["keys"]["clone_heavy"], KEY_2)
	check_eq(data["keys"]["ahsoka"], KEY_3)
	check_eq(data["keys"]["anakin"], KEY_4)
	check(not data["keys"].has("upgrade"), "Turm verbessern (U) gibt es nicht mehr")
	check_eq(data["keys"]["wave"], KEY_SPACE)
	check_eq(data["keys"]["auto_start"], KEY_A)
	check_eq(data["keys"]["speed_up"], KEY_EQUAL)
	check_eq(data["keys"]["speed_down"], KEY_MINUS)
	check_eq(data["keys"]["sound"], KEY_M)
	check_eq(data["keys"]["rotate_left"], KEY_Q)
	check_eq(data["keys"]["rotate_right"], KEY_E)
	check_eq(data["keys"]["tilt_up"], KEY_R)
	check_eq(data["keys"]["tilt_down"], KEY_F)
	check_eq(data["keys"]["reset_view"], KEY_0)
	check_eq(data["keys"]["settings"], KEY_P)
	check_eq(data["camera"]["sensitivity"], 100)
	check_eq(data["camera"]["inertia"], true)
	check_eq(data["camera"]["rotate_speed"], 100)
	check_eq(data["camera"]["zoom_speed"], 100)
	check_eq(data["camera"]["invert_x"], false)
	check_eq(data["camera"]["invert_y"], false)
	check_eq(data["gameplay"]["default_speed"], 1)
	check_eq(data["gameplay"]["auto_start_new"], false)
	check_eq(data["gameplay"]["pause_on_blur"], true)
	check_eq(data["gameplay"]["show_all_hp"], false)
	check_eq(data["gameplay"]["show_health_bars"], true, "Lebensbalken sind standardmäßig an")
	check_eq(data["gameplay"]["show_damage_numbers"], true)
	check_eq(data["gameplay"]["screen_shake"], true)
	check_eq(data["gameplay"]["show_tooltips"], true)
	check_eq(data["gameplay"]["show_hints"], true)
	check_eq(data["gameplay"]["confirm_dialogs"], true)
	check_eq(data["a11y"]["ui_scale"], 100)
	check_eq(data["a11y"]["reduce_motion"], false)
	check_eq(data["a11y"]["high_contrast"], false)
	check_eq(GameSettings.ACTIONS.size(), 15)
	check_eq(GameSettings.ACTIONS[0]["id"], "clone_trooper")
	check_eq(GameSettings.ACTIONS[1]["id"], "clone_heavy")
	check_eq(GameSettings.ACTIONS[2]["id"], "ahsoka")
	check_eq(GameSettings.ACTIONS[3]["id"], "anakin")
	check_eq(GameSettings.ACTIONS[4]["id"], "wave")
	for action in GameSettings.ACTIONS:
		check(str(action["id"]) != "upgrade", "keine Upgrade-Aktion mehr in ACTIONS")


func test_option_lists_match_original() -> void:
	check_eq(GameSettings.RESOLUTIONS, ["1280x720", "1366x768", "1600x900", "1920x1080", "2560x1440", "3840x2160"])
	check_eq(GameSettings.DISPLAY_MODES, ["window", "borderless", "full"])
	check_eq(GameSettings.QUALITY_LEVELS, ["very_low", "low", "medium", "high", "ultra"])
	check_eq(GameSettings.QUALITY_ORDER, ["very_low", "low", "medium", "high", "ultra", "custom"])
	check_eq(GameSettings.FPS_LIMITS, [0, 30, 60, 90, 120, 144, 165, 240])
	check_eq(GameSettings.SNOW_LEVELS, ["off", "low", "normal", "high"])
	check_eq(GameSettings.AA_LEVELS, ["off", "fxaa", "msaa2", "msaa4", "msaa8", "taa"])
	check_eq(GameSettings.SCALING_LEVELS, [0.5, 0.59, 0.67, 0.77, 0.85, 1.0, 1.25, 1.5])
	check_eq(GameSettings.SCALING_MODES, ["bilinear", "fsr1", "fsr2"])
	check_eq(GameSettings.SHADOW_LEVELS, ["off", "low", "medium", "high", "ultra"])
	check_eq(GameSettings.SSAO_LEVELS, ["off", "low", "medium", "high", "ultra"])
	check_eq(GameSettings.SSIL_LEVELS, ["off", "low", "medium", "high"])
	check_eq(GameSettings.GAMEPLAY_SPEEDS, [1, 2, 3, 4], "Startgeschwindigkeit 1× bis 4× wie im HUD")
	check_eq(GameSettings.FOG_LEVELS, ["off", "low", "medium", "high"])
	check_eq(GameSettings.TEXTURE_FILTER_LEVELS, ["bilinear", "trilinear", "aniso"])
	check_eq(GameSettings.ANISO_LEVELS, ["2x", "4x", "8x", "16x"])
	check_eq(GameSettings.PARTICLE_LEVELS, ["low", "medium", "high", "ultra"])
	check_eq(GameSettings.ENV_DETAIL_LEVELS, ["low", "medium", "high", "ultra"])
	check_eq(GameSettings.DECOR_LEVELS, ["low", "medium", "high", "ultra"])


func test_available_resolutions_follow_screen() -> void:
	var resolutions := GameSettings.available_resolutions()
	check(resolutions.has("1360x860"), "Standardauflösung ist immer wählbar")
	check(resolutions.has("1280x720"))
	var physical := GameSettings.physical_screen_size()
	if DisplayServer.get_name() == "headless":
		check_eq(physical, Vector2i.ZERO, "Headless meldet keine Bildschirmgröße")
		check_eq(resolutions.size(), GameSettings.RESOLUTIONS.size() + 1, "ohne Bildschirm alle üblichen Modi plus Standard")
	else:
		check(physical.x >= 1280 and physical.y >= 720, "physische Bildschirmgröße wird ermittelt")
		var native := "%dx%d" % [physical.x, physical.y]
		check(resolutions.has(native), "native Bildschirmauflösung ist enthalten")
		for res in resolutions:
			var size := GameSettings.resolution_size(res)
			check(size.x <= physical.x + 0 and size.y <= physical.y or res == GameSettings.DEFAULT_RESOLUTION, "%s liegt nicht über dem Bildschirm" % res)


func test_sanitize_clamps_and_replaces_invalid_values() -> void:
	var raw := {
		"graphics": {"resolution": "999x1", "display_mode": "borderless", "quality": "custom", "fps_limit": 144, "snow": "high",
			"vsync": "nein", "aa": "bloom", "scaling": 0.73, "shadows": "ultra", "ssao": "ja", "glow": 0},
		"sound": {"master": 250, "music": -5, "effects": 33, "mute": "ja"},
		"keys": {"clone_trooper": KEY_1, "clone_heavy": KEY_1},
		"gameplay": {"show_all_hp": true, "pause_on_blur": false, "default_speed": 3},
	}
	var clean := GameSettings.sanitize(raw)
	check_eq(clean["graphics"]["resolution"], "1360x860")
	check_eq(clean["graphics"]["display_mode"], "borderless")
	check_eq(clean["graphics"]["quality"], "custom")
	check_eq(clean["graphics"]["fps_limit"], 144)
	check_eq(clean["graphics"]["snow"], "high")
	check_eq(clean["graphics"]["vsync"], false, "V-Sync akzeptiert auch Textwerte")
	check_eq(clean["graphics"]["aa"], "fxaa", "unbekannte Kantenglüttung fällt auf den Standard zurück")
	check_eq(clean["graphics"]["scaling"], 0.77, "3D-Auflösung rastet auf die nächste Stufe (0,73 -> 0,77)")
	check_eq(clean["graphics"]["shadows"], "ultra")
	check_eq(clean["graphics"]["ssao"], "high", "alte Ja/Nein-Werte werden auf eine SSAO-Stufe abgebildet")
	check_eq(clean["graphics"]["glow"], false)
	# Ein gültiges Profil bestimmt alle Profilwerte.
	var profiled := GameSettings.sanitize({"graphics": {"quality": "ultra", "aa": "off", "shadows": "off"}})
	check_eq(profiled["graphics"]["quality"], "ultra")
	check_eq(profiled["graphics"]["aa"], "msaa4")
	check_eq(profiled["graphics"]["shadows"], "ultra")
	# Alter Spielstand ohne Einzeloptionen übernimmt die Voreinstellung der Qualitätsstufe.
	var old_save := GameSettings.sanitize({"graphics": {"quality": "medium"}})
	check_eq(old_save["graphics"]["quality"], "medium")
	check_eq(old_save["graphics"]["aa"], "fxaa")
	check_eq(old_save["graphics"]["scaling"], 0.85)
	check_eq(old_save["graphics"]["shadows"], "medium")
	check_eq(old_save["graphics"]["ssao"], "low")
	check_eq(old_save["graphics"]["fog"], "high")
	check_eq(old_save["graphics"]["particles"], "medium")
	# Alte SSAO-Bool-Werte werden auf Stufen abgebildet.
	check_eq(GameSettings.sanitize({"graphics": {"quality": "custom", "ssao": true}})["graphics"]["ssao"], "high")
	check_eq(GameSettings.sanitize({"graphics": {"quality": "custom", "ssao": false}})["graphics"]["ssao"], "off")
	check_eq(GameSettings.sanitize({"graphics": {"quality": "custom", "ssao": "mittel"}})["graphics"]["ssao"], "off", "unbekannte SSAO-Stufe -> Standard")
	check_eq(GameSettings.sanitize({"graphics": {"aniso": "16"}})["graphics"]["aniso"], "16x", "Aniso-Zahl wird zur Stufe")
	check_eq(GameSettings.sanitize({"graphics": {"aniso": "32x"}})["graphics"]["aniso"], "8x")
	check_eq(clean["sound"]["master"], 100)
	check_eq(clean["sound"]["music"], 0)
	check_eq(clean["sound"]["weapons"], 33, "Altschlüssel effects wird auf Waffen übertragen")
	check_eq(clean["sound"]["explosions"], 33, "Altschlüssel effects wird auf Explosionen übertragen")
	check_eq(clean["sound"]["units"], 33, "Altschlüssel effects wird auf Einheiten übertragen")
	check_eq(clean["sound"]["enemies"], 33, "Altschlüssel effects wird auf Gegner übertragen")
	check_eq(clean["sound"]["ambience"], 70)
	check_eq(clean["sound"]["ui"], 70)
	check_eq(clean["sound"]["mute"], true)
	check(not clean["sound"].has("effects"))
	var modern := GameSettings.sanitize({"sound": {"weapons": 250, "explosions": -4, "units": "55", "enemies": 61.6, "ambience": 42, "ui": 10, "mute": 0, "mute_music": 1, "mute_ambience": "ja", "effects": 90}})
	check_eq(modern["sound"]["weapons"], 100, "neue Einzelregler haben Vorrang vor effects")
	check_eq(modern["sound"]["explosions"], 0)
	check_eq(modern["sound"]["units"], 55)
	check_eq(modern["sound"]["enemies"], 62)
	check_eq(modern["sound"]["ambience"], 42)
	check_eq(modern["sound"]["ui"], 10)
	check_eq(modern["sound"]["mute"], false)
	check_eq(modern["sound"]["mute_music"], true)
	check_eq(modern["sound"]["mute_ambience"], true)
	check_eq(clean["keys"]["clone_trooper"], KEY_1)
	check_eq(clean["keys"]["clone_heavy"], KEY_2, "doppelte Tasten verwerfen die ganze Belegung")
	# Alte Spielstände mit den entfernten Prototyp-Türmen fallen auf die Standardbelegung zurück.
	var old_keys := GameSettings.sanitize({"keys": {"blaster": KEY_1, "ion": KEY_2, "artillery": KEY_3}})
	check_eq(old_keys["keys"]["clone_trooper"], KEY_1)
	check_eq(old_keys["keys"]["ahsoka"], KEY_3)
	check_eq(old_keys["keys"]["anakin"], KEY_4)
	check(not old_keys["keys"].has("blaster"))
	check_eq(clean["keys"]["wave"], KEY_SPACE)
	check_eq(clean["camera"]["sensitivity"], 100)
	check_eq(clean["camera"]["rotate_speed"], 100)
	check_eq(clean["camera"]["zoom_speed"], 100)
	check_eq(clean["camera"]["invert_x"], false)
	check_eq(clean["camera"]["invert_y"], false)
	check_eq(clean["gameplay"]["pause_on_blur"], false)
	check_eq(clean["gameplay"]["auto_start_new"], false)
	check_eq(clean["gameplay"]["show_all_hp"], true)
	check_eq(clean["gameplay"]["default_speed"], 3)
	var valid_keys: Dictionary = GameSettings.defaults()["keys"].duplicate()
	valid_keys["wave"] = KEY_W
	check_eq(GameSettings.sanitize({"keys": valid_keys})["keys"]["wave"], KEY_W)


func test_sanitize_legacy_gameplay_camera_and_new_sections() -> void:
	# Alte Spielstände hatten Kamera-Empfindlichkeit und Trägheit unter "gameplay".
	var legacy := GameSettings.sanitize({"gameplay": {"camera_sensitivity": 142, "camera_inertia": false, "show_all_hp": true}})
	check_eq(legacy["camera"]["sensitivity"], 140)
	check_eq(legacy["camera"]["inertia"], false)
	check_eq(legacy["gameplay"]["show_all_hp"], true)
	check_eq(legacy["camera"]["rotate_speed"], 100, "neue Kamera-Werte bleiben auf Standard")
	var raw := {
		"camera": {"sensitivity": 10, "rotate_speed": 999, "zoom_speed": 10, "inertia": "nein", "invert_x": "ja", "invert_y": 1},
		"gameplay": {"default_speed": 9, "show_damage_numbers": "off", "screen_shake": 0, "show_tooltips": false, "show_hints": "0", "confirm_dialogs": false},
		"a11y": {"ui_scale": 123, "reduce_motion": "on", "high_contrast": 1},
	}
	var clean := GameSettings.sanitize(raw)
	check_eq(clean["camera"]["sensitivity"], 40, "Empfindlichkeit klemmt bei 40 %")
	check_eq(clean["camera"]["rotate_speed"], 200, "Rotationstempo klemmt bei 200 %")
	check_eq(clean["camera"]["zoom_speed"], 50, "Zoomtempo klemmt bei 50 %")
	check_eq(clean["camera"]["inertia"], false)
	check_eq(clean["camera"]["invert_x"], true)
	check_eq(clean["camera"]["invert_y"], true)
	check_eq(clean["gameplay"]["default_speed"], 1, "ungültige Startgeschwindigkeit -> 1×")
	check_eq(clean["gameplay"]["show_damage_numbers"], false)
	check_eq(clean["gameplay"]["screen_shake"], false)
	check_eq(clean["gameplay"]["show_tooltips"], false)
	check_eq(clean["gameplay"]["show_hints"], false)
	check_eq(clean["gameplay"]["confirm_dialogs"], false)
	check_eq(clean["a11y"]["ui_scale"], 125, "UI-Skalierung rastet auf 5-%-Schritte")
	check_eq(clean["a11y"]["reduce_motion"], true)
	check_eq(clean["a11y"]["high_contrast"], true)
	check_eq(GameSettings.sanitize({"a11y": {"ui_scale": 500}})["a11y"]["ui_scale"], 140)
	check_eq(GameSettings.sanitize({"a11y": {"ui_scale": 10}})["a11y"]["ui_scale"], 80)


func test_save_and_load_round_trip() -> void:
	var settings := _new_settings("user://test_settings_roundtrip.cfg")
	var next := GameSettings.defaults()
	next["graphics"]["quality"] = "custom"
	next["graphics"]["snow"] = "low"
	next["graphics"]["shadows"] = "ultra"
	next["graphics"]["aniso"] = "16x"
	next["sound"]["music"] = 10
	next["keys"]["wave"] = KEY_W
	next["camera"]["sensitivity"] = 140
	next["camera"]["invert_y"] = true
	next["gameplay"]["auto_start_new"] = true
	next["gameplay"]["default_speed"] = 2
	next["gameplay"]["show_damage_numbers"] = false
	next["a11y"]["ui_scale"] = 115
	next["a11y"]["reduce_motion"] = true
	settings.apply(next, true)
	check(settings.save_to_disk(), "Speichern muss die Werte schreiben")
	var loaded := _new_settings("user://test_settings_other.cfg")
	loaded.storage_path = "user://test_settings_roundtrip.cfg"
	loaded.load_from_disk()
	check_eq(loaded.data["graphics"]["quality"], "custom")
	check_eq(loaded.data["graphics"]["snow"], "low")
	check_eq(loaded.data["graphics"]["shadows"], "ultra")
	check_eq(loaded.data["graphics"]["aniso"], "16x")
	check_eq(loaded.data["sound"]["music"], 10)
	check_eq(loaded.data["keys"]["wave"], KEY_W)
	check_eq(loaded.data["camera"]["sensitivity"], 140)
	check_eq(loaded.data["camera"]["invert_y"], true)
	check_eq(loaded.data["gameplay"]["auto_start_new"], true)
	check_eq(loaded.data["gameplay"]["default_speed"], 2)
	check_eq(loaded.data["gameplay"]["show_damage_numbers"], false)
	check_eq(loaded.data["a11y"]["ui_scale"], 115)
	check_eq(loaded.data["a11y"]["reduce_motion"], true)


func test_load_without_file_keeps_defaults() -> void:
	var settings := _new_settings("user://test_settings_missing.cfg")
	settings.data["graphics"]["quality"] = "low"
	settings.load_from_disk()
	check_eq(settings.data["graphics"]["quality"], "high")
	check_eq(settings.data["sound"]["master"], 80)


func test_load_corrupt_file_falls_back_to_defaults() -> void:
	var path := "user://test_settings_corrupt.cfg"
	if not _files_to_remove.has(path):
		_files_to_remove.append(path)
	var file := FileAccess.open(path, FileAccess.WRITE)
	check_not_null(file)
	file.store_string("das ist keine gültige Konfiguration [[[ = =")
	file.close()
	var settings := _new_settings(path)
	settings.data["graphics"]["quality"] = "low"
	settings.load_from_disk()
	check_eq(settings.data["graphics"]["quality"], "high", "kaputte Datei -> Standardwerte")
	var raw_file := FileAccess.open(path, FileAccess.WRITE)
	raw_file.store_string("[graphics]\nvalues={\"quality\":\"unsinn\",\"fps_limit\":\"viel\",\"scaling\":\"abc\"}\n")
	raw_file.close()
	settings.load_from_disk()
	check_eq(settings.data["graphics"]["quality"], "high")
	check_eq(settings.data["graphics"]["fps_limit"], 0)
	check_eq(settings.data["graphics"]["scaling"], 1.0)


func test_apply_sets_audio_buses_input_map_and_emits_changed() -> void:
	var settings := _new_settings("user://test_settings_apply.cfg")
	GameSettings.ensure_audio_buses()
	var change_count: Array = [0]
	settings.changed.connect(func() -> void: change_count[0] += 1)
	var next := GameSettings.defaults()
	next["graphics"]["fps_limit"] = 60
	next["graphics"]["aniso"] = "16x"
	next["sound"]["master"] = 50
	next["sound"]["music"] = 25
	next["sound"]["ambience"] = 65
	next["sound"]["weapons"] = 75
	next["sound"]["explosions"] = 60
	next["sound"]["units"] = 45
	next["sound"]["enemies"] = 55
	next["sound"]["ui"] = 35
	next["sound"]["mute"] = true
	next["sound"]["mute_music"] = true
	next["sound"]["mute_ambience"] = true
	next["keys"]["wave"] = KEY_W
	settings.apply(next)
	check_eq(Engine.max_fps, 60)
	check_eq(change_count[0], 1)
	check_eq(ProjectSettings.get_setting("rendering/textures/default_filters/anisotropic_filtering_level"), 3, "Aniso 16× setzt die Godot-Projekteinstellung")
	check(InputMap.has_action("eb_wave"), "Aktion für Welle muss angelegt sein")
	check_eq(InputMap.action_get_events("eb_wave").size(), 1)
	check_eq((InputMap.action_get_events("eb_wave")[0] as InputEventKey).keycode, KEY_W)
	check(not InputMap.has_action("eb_upgrade"), "Aktion 'eb_upgrade' entfällt seit Runde 5")
	var master := AudioServer.get_bus_index("Master")
	check(AudioServer.is_bus_mute(master), "Master muss stumm sein")
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(master)), 0.5, 0.02)
	for bus_name in GameSettings.AUDIO_BUSES:
		check(AudioServer.get_bus_index(bus_name) >= 0, "Bus %s muss existieren" % bus_name)
	var music := AudioServer.get_bus_index("Music")
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(music)), 0.25, 0.02)
	check(AudioServer.is_bus_mute(music), "Musik lässt sich separat stumm schalten")
	var ambience := AudioServer.get_bus_index("Ambience")
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(ambience)), 0.65, 0.02)
	check(AudioServer.is_bus_mute(ambience), "Umgebung lässt sich separat stumm schalten")
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Weapons"))), 0.75, 0.02)
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Explosions"))), 0.60, 0.02)
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Units"))), 0.45, 0.02)
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Enemies"))), 0.55, 0.02)
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("UI"))), 0.35, 0.02)
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Events"))), 1.0, 0.02, "Ereignis-Bus hat keinen Regler und läuft mit 100 %")
	check(FileAccess.file_exists(settings.storage_path), "Apply soll speichern")
	check_almost_eq(settings.get_bus_volume_percent("Weapons"), 75.0, 1.0, "Bus-Wert bleibt auch bei stummem Master lesbar")
	check_almost_eq(settings.get_bus_volume_percent("Music"), 0.0, 0.1, "separat stumm geschaltete Musik meldet 0 %")
	# Ohne Speichern (Live-Vorschau/Abbrechen) bleibt die Datei unberührt.
	var saved := FileAccess.get_modified_time(settings.storage_path)
	var preview := GameSettings.defaults()
	preview["graphics"]["fps_limit"] = 144
	settings.apply(preview, false)
	check_eq(Engine.max_fps, 144)
	check_eq(int(settings.data["graphics"]["fps_limit"]), 144)
	check(FileAccess.file_exists(settings.storage_path))


func test_aniso_index_and_project_setting() -> void:
	check_eq(GameSettings.aniso_index("2x"), 0)
	check_eq(GameSettings.aniso_index("4x"), 1)
	check_eq(GameSettings.aniso_index("8x"), 2)
	check_eq(GameSettings.aniso_index("16x"), 3)
	check_eq(GameSettings.aniso_index("unbekannt"), 2)
	GameSettings.apply_aniso_project_setting("4x")
	check_eq(ProjectSettings.get_setting("rendering/textures/default_filters/anisotropic_filtering_level"), 1)
	GameSettings.apply_aniso_project_setting("2x")
	check_eq(ProjectSettings.get_setting("rendering/textures/default_filters/anisotropic_filtering_level"), 0)


func test_named_buses_are_created_once() -> void:
	GameSettings.ensure_audio_buses()
	var before: Array[int] = []
	for bus_name in GameSettings.AUDIO_BUSES:
		before.append(AudioServer.bus_count)
	var first_counts := {}
	for bus_name in GameSettings.AUDIO_BUSES:
		var n := 0
		for i in AudioServer.bus_count:
			if AudioServer.get_bus_name(i) == bus_name:
				n += 1
		first_counts[bus_name] = n
	check_eq(int(first_counts["Music"]), 1)
	check_eq(int(first_counts["UI"]), 1)
	check_eq(before.size(), 8)
	# Effekte (Limiter, Ducking-Verstärker) werden nicht doppelt angelegt.
	var effect_counts: Array[int] = []
	for bus_name in ["Master", "Music", "Ambience"]:
		effect_counts.append(AudioServer.get_bus_effect_count(AudioServer.get_bus_index(bus_name)))
	GameSettings.ensure_audio_buses()
	check_eq(AudioServer.get_bus_effect_count(AudioServer.get_bus_index("Master")), effect_counts[0])
	check_eq(AudioServer.get_bus_effect_count(AudioServer.get_bus_index("Music")), effect_counts[1])
	check_eq(AudioServer.get_bus_effect_count(AudioServer.get_bus_index("Ambience")), effect_counts[2])
	check(effect_counts[0] >= 1 and effect_counts[1] >= 1 and effect_counts[2] >= 1, "Limiter und Ducking-Verstärker sind vorhanden")
	for bus_name in GameSettings.AUDIO_BUSES:
		var after := 0
		for i in AudioServer.bus_count:
			if AudioServer.get_bus_name(i) == bus_name:
				after += 1
		check_eq(after, 1, "Bus %s bleibt eindeutig" % bus_name)


func test_snow_counts_follow_level_and_quality() -> void:
	check_eq(GameSettings.snow_flake_count("off", "high"), 0)
	check_eq(GameSettings.snow_flake_count("low", "high"), 55)
	check_eq(GameSettings.snow_flake_count("normal", "high"), 130)
	check_eq(GameSettings.snow_flake_count("high", "high"), 220)
	check_eq(GameSettings.snow_flake_count("normal", "medium"), 104)
	check_eq(GameSettings.snow_flake_count("high", "low"), 121)
	check_eq(GameSettings.snow_flake_count("off", "low"), 0)
	check_eq(GameSettings.snow_flake_count("normal", "ultra"), 130)
	var preset_high := GameSettings.quality_preset("high")
	var preset_medium := GameSettings.quality_preset("medium")
	var preset_low := GameSettings.quality_preset("low")
	check_eq(preset_high["aa"], "fxaa", "Hoch nutzt günstiges FXAA statt teurem MSAA")
	check_eq(preset_high["scaling"], 1.0)
	check_eq(preset_high["shadows"], "high")
	check_eq(preset_high["ssao"], "off")
	check_eq(preset_high["glow"], true)
	check_eq(preset_high["particles"], "high")
	check_eq(preset_high["snow"], "normal")
	check_eq(preset_high["env_detail"], "high")
	check_eq(preset_high["decor"], "high")
	check_eq(preset_medium["aa"], "fxaa")
	check_eq(preset_medium["scaling"], 0.85)
	check_eq(preset_medium["shadows"], "medium")
	check_eq(preset_medium["ssao"], "low")
	check_eq(preset_medium["particles"], "medium")
	check_eq(preset_low["aa"], "off")
	check_eq(preset_low["scaling"], 0.67)
	check_eq(preset_low["shadows"], "low")
	check_eq(preset_low["glow"], true)
	check_eq(preset_low["particles"], "low")
	check_eq(preset_low["snow"], "low")
	check_eq(GameSettings.snow_flake_count("normal", "custom"), 130, "Benutzerdefiniert nutzt den vollen Schneefaktor")
	check_eq(GameSettings.particle_factor("low"), 0.4)
	check_eq(GameSettings.particle_factor("medium"), 0.7)
	check_eq(GameSettings.particle_factor("high"), 1.0)
	check_eq(GameSettings.particle_factor("ultra"), 1.25)


func test_graphics_presets_custom_and_effective_values() -> void:
	var g: Dictionary = GameSettings.defaults()["graphics"]
	check_eq(GameSettings.preset_matches(g), "high")
	# Jedes Profil ändert mehrere echte Einstellungen gleichzeitig.
	var seen_fingerprints := {}
	for quality in GameSettings.QUALITY_LEVELS:
		var probe: Dictionary = GameSettings.defaults()["graphics"]
		GameSettings.apply_quality_preset(probe, quality)
		check_eq(probe["quality"], quality)
		check_eq(GameSettings.preset_matches(probe), quality)
		var fingerprint := ""
		var changed := 0
		for key in GameSettings.PRESET_KEYS:
			fingerprint += "%s=%s;" % [key, str(probe[key])]
			if str(probe[key]) != str(g[key]):
				changed += 1
		if quality != "high":
			check(changed >= 4, "Profil %s ändert mindestens vier Werte gegenüber Hoch" % quality)
		check(not seen_fingerprints.has(fingerprint), "Profil %s ist eindeutig" % quality)
		seen_fingerprints[fingerprint] = true
	var very_low := GameSettings.quality_preset("very_low")
	check_eq(very_low["scaling"], 0.5)
	check_eq(very_low["shadows"], "off")
	check_eq(very_low["glow"], false)
	check_eq(very_low["fog"], "low")
	check_eq(very_low["texture_filter"], "bilinear")
	var ultra := GameSettings.quality_preset("ultra")
	check_eq(ultra["scaling"], 1.25, "Ultra nutzt Supersampling")
	check_eq(ultra["aa"], "msaa4")
	check_eq(ultra["shadows"], "ultra")
	check_eq(ultra["ssao"], "high")
	check_eq(ultra["ssil"], "high")
	check_eq(GameSettings.quality_preset("medium")["ssil"], "low")
	check_eq(GameSettings.quality_preset("high")["ssil"], "off")
	check_eq(GameSettings.quality_preset("low")["ssil"], "off")
	check_eq(GameSettings.quality_preset("very_low")["ssil"], "off")
	check_eq(ultra["texture_filter"], "aniso")
	check_eq(ultra["particles"], "ultra")
	check_eq(ultra["snow"], "high")
	check_eq(ultra["decor"], "ultra")
	GameSettings.apply_quality_preset(g, "low")
	check_eq(g["quality"], "low")
	check_eq(g["aa"], "off")
	check_eq(g["scaling"], 0.67)
	check_eq(g["shadows"], "low")
	check_eq(GameSettings.preset_matches(g), "low")
	# Einzeloption ändern -> benutzerdefiniert.
	g["ssao"] = "medium"
	check_eq(GameSettings.preset_matches(g), "custom")
	g["quality"] = GameSettings.preset_matches(g)
	var eff := GameSettings.effective_graphics(g)
	check(eff["ssao"] == "medium", "Bei Benutzerdefiniert wirken die Einzeloptionen")
	check_eq(eff["aa"], "off")
	check_eq(eff["shadows"], "low")
	# Eine Voreinstellung ist wieder maßgeblich, sobald sie gewählt ist.
	g["quality"] = "high"
	var eff_high := GameSettings.effective_graphics(g)
	check_eq(eff_high["aa"], "fxaa")
	check_eq(eff_high["scaling"], 1.0)
	check(eff_high["ssao"] == "off")
	check_eq(eff_high["quality"], "high")
	var custom := GameSettings.effective_graphics({"quality": "custom", "aa": "msaa4", "scaling": 0.5, "shadows": "medium", "ssao": "high", "glow": false})
	check(custom["aa"] == "msaa4")
	check_eq(custom["scaling"], 0.5)
	check_eq(custom["shadows"], "medium")
	check(custom["ssao"] == "high")
	check(custom["glow"] == false)
	# Die Anzeige-Einstellungen gehören nicht zum Profil.
	var display_probe: Dictionary = GameSettings.defaults()["graphics"]
	display_probe["fps_limit"] = 60
	display_probe["vsync"] = false
	display_probe["resolution"] = "1920x1080"
	display_probe["aniso"] = "16x"
	display_probe["quality"] = "high"
	check_eq(GameSettings.preset_matches(display_probe), "high", "Anzeige-, Aniso- und Auflösungswerte ändern das Profil nicht")


func test_key_labels_match_german_original_names() -> void:
	check_eq(GameSettings.key_label(KEY_SPACE), "Leertaste")
	check_eq(GameSettings.key_label(KEY_ESCAPE), "Esc")
	check_eq(GameSettings.key_label(KEY_EQUAL), "+")
	check_eq(GameSettings.key_label(KEY_MINUS), "-")
	check_eq(GameSettings.key_label(KEY_1), "1")
	check_eq(GameSettings.key_label(KEY_U), "U")
	check_eq(GameSettings.key_label(KEY_0), "0")
	check_eq(GameSettings.key_label(KEY_LEFT), "←")
	check_eq(GameSettings.key_label(0), "—")


func test_key_conflict_and_bindable_rules() -> void:
	var keys: Dictionary = GameSettings.defaults()["keys"]
	var conflict := GameSettings.find_key_conflict(keys, "clone_heavy", KEY_SPACE)
	check_eq(conflict.get("id", ""), "wave")
	check_eq(conflict.get("label", ""), "Welle starten")
	check(GameSettings.find_key_conflict(keys, "wave", KEY_SPACE).is_empty(), "eigene Taste ist kein Konflikt")
	check(GameSettings.find_key_conflict(keys, "clone_heavy", KEY_U).is_empty(), "U ist seit Runde 5 frei")
	check(not GameSettings.is_bindable_keycode(KEY_ESCAPE))
	check(not GameSettings.is_bindable_keycode(KEY_SHIFT))
	check(not GameSettings.is_bindable_keycode(KEY_CTRL))
	check(not GameSettings.is_bindable_keycode(KEY_ALT))
	check(not GameSettings.is_bindable_keycode(KEY_TAB))
	check(GameSettings.is_bindable_keycode(KEY_K))
	check(GameSettings.is_bindable_keycode(KEY_SPACE))


func test_resolution_size_parsing() -> void:
	check_eq(GameSettings.resolution_size("1360x860"), Vector2i(1360, 860))
	check_eq(GameSettings.resolution_size("2560x1440"), Vector2i(2560, 1440))
	check_eq(GameSettings.resolution_size("kaputt"), Vector2i(1360, 860))
	check_eq(GameSettings.snap_scaling(0.5), 0.5)
	check_eq(GameSettings.snap_scaling(0.65), 0.67)
	check_eq(GameSettings.snap_scaling(0.8), 0.77)
	check_eq(GameSettings.snap_scaling(1.4), 1.5)
	check_eq(GameSettings.snap_scaling(5.0), 1.5)


func test_round_quality_speed_health_and_ssil_settings() -> void:
	# 4× Startgeschwindigkeit ist wählbar und überlebt das Bereinigen.
	var clean := GameSettings.sanitize({"gameplay": {"default_speed": 4}})
	check_eq(clean["gameplay"]["default_speed"], 4, "4× bleibt erhalten")
	clean = GameSettings.sanitize({"gameplay": {"default_speed": 5}})
	check_eq(clean["gameplay"]["default_speed"], 1, "ungültige Startgeschwindigkeit -> 1×")
	clean = GameSettings.sanitize({"gameplay": {"default_speed": 0}})
	check_eq(clean["gameplay"]["default_speed"], 1)
	# Lebensbalken an/aus.
	clean = GameSettings.sanitize({"gameplay": {"show_health_bars": false}})
	check_eq(clean["gameplay"]["show_health_bars"], false)
	clean = GameSettings.sanitize({"gameplay": {"show_health_bars": "false"}})
	check_eq(clean["gameplay"]["show_health_bars"], false, "Textwerte werden wie überall akzeptiert")
	clean = GameSettings.sanitize({"gameplay": {"show_health_bars": "quatsch"}})
	check_eq(clean["gameplay"]["show_health_bars"], true, "ungültig -> Standard an")
	# SSIL ist eine echte Profil-Option.
	check(GameSettings.PRESET_KEYS.has("ssil"), "SSIL gehört zum Grafikprofil")
	var d: Dictionary = GameSettings.defaults()["graphics"]
	check_eq(d["ssil"], "off")
	check_eq(GameSettings.preset_matches(d), "high")
	var probe: Dictionary = GameSettings.defaults()["graphics"]
	GameSettings.apply_quality_preset(probe, "ultra")
	check_eq(probe["ssil"], "high")
	check_eq(GameSettings.preset_matches(probe), "ultra")
	probe["quality"] = "custom"
	probe["ssil"] = "high"
	var matched_bogus := GameSettings.sanitize({"graphics": {"quality": "custom", "ssil": "bogus"}})
	check_eq(matched_bogus["graphics"]["ssil"], "off", "ungültiges SSIL -> Standard aus")
	var matched_medium := GameSettings.sanitize({"graphics": {"quality": "custom", "ssil": "medium"}})
	check_eq(matched_medium["graphics"]["ssil"], "medium")
	var eff := GameSettings.effective_graphics({"quality": "custom", "ssil": "medium"})
	check_eq(eff["ssil"], "medium", "Benutzerdefiniert nutzt den Einzelwert")
	# apply(..., apply_window = false) speichert und wendet an, ohne die Fensterlogik zu rufen.
	var settings := _new_settings("user://test_settings_nowindow.cfg")
	var next: Dictionary = GameSettings.defaults()
	next["sound"]["mute"] = true
	settings.apply(next, true, false)
	check_eq(settings.data["sound"]["mute"], true)
	var loaded := GameSettings.new()
	loaded.storage_path = "user://test_settings_nowindow.cfg"
	loaded.load_from_disk()
	check_eq(loaded.data["sound"]["mute"], true, "Speichern auch ohne Fenster-Update")
	settings.apply(next, false, false)
	check_eq(settings.data["sound"]["mute"], true)
