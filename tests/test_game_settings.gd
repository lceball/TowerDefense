extends TestCase
## Tests für das Einstellungsmodell (Originalwerte, Speichern/Laden, Anwenden).

var _files_to_remove: Array[String] = []


func after_each() -> void:
	var cleanup := GameSettings.new()
	cleanup.apply_sound_preview(GameSettings.defaults()["sound"])
	GameSettings.release_actions()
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
	check_eq(data["graphics"]["shadows"], "high")
	check_eq(data["graphics"]["ssao"], false, "SSAO ist standardmäßig aus (Leistung)")
	check_eq(data["graphics"]["glow"], true)
	check_eq(data["sound"]["master"], 80)
	check_eq(data["sound"]["music"], 45)
	check_eq(data["sound"]["effects"], 80)
	check_eq(data["sound"]["mute"], false)
	check_eq(data["keys"].size(), 16)
	check_eq(data["keys"]["clone_trooper"], KEY_1)
	check_eq(data["keys"]["clone_heavy"], KEY_2)
	check_eq(data["keys"]["ahsoka"], KEY_3)
	check_eq(data["keys"]["anakin"], KEY_4)
	check_eq(data["keys"]["upgrade"], KEY_U)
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
	check_eq(data["gameplay"]["camera_sensitivity"], 100)
	check_eq(data["gameplay"]["camera_inertia"], true)
	check_eq(data["gameplay"]["auto_start_new"], false)
	check_eq(data["gameplay"]["pause_on_blur"], true)
	check_eq(data["gameplay"]["show_all_hp"], false)
	check_eq(GameSettings.ACTIONS.size(), 16)
	check_eq(GameSettings.ACTIONS[0]["id"], "clone_trooper")
	check_eq(GameSettings.ACTIONS[1]["id"], "clone_heavy")
	check_eq(GameSettings.ACTIONS[2]["id"], "ahsoka")
	check_eq(GameSettings.ACTIONS[3]["id"], "anakin")


func test_option_lists_match_original() -> void:
	check_eq(GameSettings.RESOLUTIONS, ["1280x720", "1360x860", "1440x900", "1600x900", "1920x1080", "2560x1440"])
	check_eq(GameSettings.DISPLAY_MODES, ["window", "borderless", "full"])
	check_eq(GameSettings.QUALITY_LEVELS, ["high", "medium", "low"])
	check_eq(GameSettings.FPS_LIMITS, [0, 30, 60, 120])
	check_eq(GameSettings.SNOW_LEVELS, ["off", "low", "normal", "high"])
	check_eq(GameSettings.AA_LEVELS, ["off", "fxaa", "msaa2", "msaa4"])
	check_eq(GameSettings.SCALING_LEVELS, [0.5, 0.65, 0.8, 1.0])
	check_eq(GameSettings.SHADOW_LEVELS, ["off", "low", "medium", "high"])


func test_sanitize_clamps_and_replaces_invalid_values() -> void:
	var raw := {
		"graphics": {"resolution": "999x1", "display_mode": "borderless", "quality": "ultra", "fps_limit": 144, "snow": "high",
			"vsync": "nein", "aa": "bloom", "scaling": 0.73, "shadows": "ultra", "ssao": "ja", "glow": 0},
		"sound": {"master": 250, "music": -5, "effects": 33, "mute": "ja"},
		"keys": {"clone_trooper": KEY_1, "clone_heavy": KEY_1},
		"gameplay": {"camera_sensitivity": 142, "camera_inertia": false, "pause_on_blur": false},
	}
	var clean := GameSettings.sanitize(raw)
	check_eq(clean["graphics"]["resolution"], "1360x860")
	check_eq(clean["graphics"]["display_mode"], "borderless")
	check_eq(clean["graphics"]["quality"], "high")
	check_eq(clean["graphics"]["fps_limit"], 0)
	check_eq(clean["graphics"]["snow"], "high")
	check_eq(clean["graphics"]["vsync"], false, "V-Sync akzeptiert auch Textwerte")
	check_eq(clean["graphics"]["aa"], "fxaa", "unbekannte Kantenglüttung fällt auf den Standard zurück")
	check_eq(clean["graphics"]["scaling"], 0.8, "3D-Auflösung rastet auf die nächste Stufe (0,73 -> 0,8)")
	check_eq(clean["graphics"]["shadows"], "high")
	check_eq(clean["graphics"]["ssao"], true)
	check_eq(clean["graphics"]["glow"], false)
	# Alter Spielstand ohne Einzeloptionen übernimmt die Voreinstellung der Qualitätsstufe.
	var old_save := GameSettings.sanitize({"graphics": {"quality": "medium"}})
	check_eq(old_save["graphics"]["quality"], "medium")
	check_eq(old_save["graphics"]["aa"], "fxaa")
	check_eq(old_save["graphics"]["scaling"], 0.8)
	check_eq(old_save["graphics"]["shadows"], "medium")
	check_eq(clean["sound"]["master"], 100)
	check_eq(clean["sound"]["music"], 0)
	check_eq(clean["sound"]["effects"], 33)
	check_eq(clean["sound"]["mute"], true)
	check_eq(clean["keys"]["clone_trooper"], KEY_1)
	check_eq(clean["keys"]["clone_heavy"], KEY_2, "doppelte Tasten verwerfen die ganze Belegung")
	# Alte Spielstände mit den entfernten Prototyp-Türmen fallen auf die Standardbelegung zurück.
	var old_keys := GameSettings.sanitize({"keys": {"blaster": KEY_1, "ion": KEY_2, "artillery": KEY_3}})
	check_eq(old_keys["keys"]["clone_trooper"], KEY_1)
	check_eq(old_keys["keys"]["ahsoka"], KEY_3)
	check_eq(old_keys["keys"]["anakin"], KEY_4)
	check(not old_keys["keys"].has("blaster"))
	check_eq(clean["keys"]["wave"], KEY_SPACE)
	check_eq(clean["gameplay"]["camera_sensitivity"], 140)
	check_eq(clean["gameplay"]["camera_inertia"], false)
	check_eq(clean["gameplay"]["pause_on_blur"], false)
	check_eq(clean["gameplay"]["auto_start_new"], false)
	check_eq(clean["gameplay"]["show_all_hp"], false)
	var valid_keys: Dictionary = GameSettings.defaults()["keys"].duplicate()
	valid_keys["wave"] = KEY_W
	check_eq(GameSettings.sanitize({"keys": valid_keys})["keys"]["wave"], KEY_W)


func test_save_and_load_round_trip() -> void:
	var settings := _new_settings("user://test_settings_roundtrip.cfg")
	var next := GameSettings.defaults()
	next["graphics"]["quality"] = "medium"
	next["graphics"]["snow"] = "low"
	next["sound"]["music"] = 10
	next["keys"]["wave"] = KEY_W
	next["gameplay"]["auto_start_new"] = true
	next["gameplay"]["camera_sensitivity"] = 140
	check(settings.save_to_disk(), "Speichern muss die Standardwerte schreiben")
	settings.apply(next, true)
	var loaded := _new_settings("user://test_settings_other.cfg")
	loaded.storage_path = "user://test_settings_roundtrip.cfg"
	loaded.load_from_disk()
	check_eq(loaded.data["graphics"]["quality"], "medium")
	check_eq(loaded.data["graphics"]["snow"], "low")
	check_eq(loaded.data["sound"]["music"], 10)
	check_eq(loaded.data["keys"]["wave"], KEY_W)
	check_eq(loaded.data["gameplay"]["auto_start_new"], true)
	check_eq(loaded.data["gameplay"]["camera_sensitivity"], 140)


func test_load_without_file_keeps_defaults() -> void:
	var settings := _new_settings("user://test_settings_missing.cfg")
	settings.data["graphics"]["quality"] = "low"
	settings.load_from_disk()
	check_eq(settings.data["graphics"]["quality"], "high")
	check_eq(settings.data["sound"]["master"], 80)


func test_apply_sets_audio_buses_input_map_and_emits_changed() -> void:
	var settings := _new_settings("user://test_settings_apply.cfg")
	GameSettings.ensure_audio_buses()
	var change_count: Array = [0]
	settings.changed.connect(func() -> void: change_count[0] += 1)
	var next := GameSettings.defaults()
	next["graphics"]["fps_limit"] = 60
	next["sound"]["master"] = 50
	next["sound"]["music"] = 25
	next["sound"]["effects"] = 75
	next["sound"]["mute"] = true
	next["keys"]["wave"] = KEY_W
	settings.apply(next)
	check_eq(Engine.max_fps, 60)
	check_eq(change_count[0], 1)
	check(InputMap.has_action("eb_wave"), "Aktion für Welle muss angelegt sein")
	check_eq(InputMap.action_get_events("eb_wave").size(), 1)
	check_eq((InputMap.action_get_events("eb_wave")[0] as InputEventKey).keycode, KEY_W)
	check_eq(InputMap.action_get_events("eb_upgrade").size(), 1)
	var master := AudioServer.get_bus_index("Master")
	check(AudioServer.is_bus_mute(master), "Master muss stumm sein")
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(master)), 0.5, 0.02)
	var music := AudioServer.get_bus_index("Music")
	var sfx := AudioServer.get_bus_index("SFX")
	check(music >= 0 and sfx >= 0, "Music- und SFX-Busse müssen existieren")
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(music)), 0.25, 0.02)
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(sfx)), 0.75, 0.02)
	check(FileAccess.file_exists(settings.storage_path), "Apply soll speichern")
	check_almost_eq(settings.get_bus_volume_percent("Music"), 25.0, 1.0, "Bus-Wert bleibt auch bei stummem Master lesbar")


func test_named_buses_are_created_once() -> void:
	GameSettings.ensure_audio_buses()
	var music_count := 0
	for i in AudioServer.bus_count:
		if AudioServer.get_bus_name(i) == "Music":
			music_count += 1
	GameSettings.ensure_audio_buses()
	var after_count := 0
	for i in AudioServer.bus_count:
		if AudioServer.get_bus_name(i) == "Music":
			after_count += 1
	check_eq(music_count, 1)
	check_eq(after_count, 1)


func test_snow_counts_follow_level_and_quality() -> void:
	check_eq(GameSettings.snow_flake_count("off", "high"), 0)
	check_eq(GameSettings.snow_flake_count("low", "high"), 55)
	check_eq(GameSettings.snow_flake_count("normal", "high"), 130)
	check_eq(GameSettings.snow_flake_count("high", "high"), 220)
	check_eq(GameSettings.snow_flake_count("normal", "medium"), 104)
	check_eq(GameSettings.snow_flake_count("high", "low"), 121)
	check_eq(GameSettings.snow_flake_count("off", "low"), 0)
	var preset_high := GameSettings.quality_preset("high")
	var preset_medium := GameSettings.quality_preset("medium")
	var preset_low := GameSettings.quality_preset("low")
	check_eq(preset_high["aa"], "fxaa", "Hoch nutzt günstiges FXAA statt teurem MSAA")
	check_eq(preset_high["scaling"], 1.0)
	check_eq(preset_high["shadows"], "high")
	check_eq(preset_high["ssao"], false)
	check_eq(preset_high["glow"], true)
	check_eq(preset_medium["aa"], "fxaa")
	check_eq(preset_medium["scaling"], 0.8)
	check_eq(preset_medium["shadows"], "medium")
	check_eq(preset_low["aa"], "off")
	check_eq(preset_low["scaling"], 0.65)
	check_eq(preset_low["shadows"], "off")
	check_eq(preset_low["glow"], true)
	check_eq(GameSettings.snow_flake_count("normal", "custom"), 130, "Benutzerdefiniert nutzt den vollen Schneefaktor")


func test_graphics_presets_custom_and_effective_values() -> void:
	var g: Dictionary = GameSettings.defaults()["graphics"]
	check_eq(GameSettings.preset_matches(g), "high")
	GameSettings.apply_quality_preset(g, "low")
	check_eq(g["quality"], "low")
	check_eq(g["aa"], "off")
	check_eq(g["scaling"], 0.65)
	check_eq(g["shadows"], "off")
	check_eq(GameSettings.preset_matches(g), "low")
	# Einzeloption ändern -> benutzerdefiniert.
	g["ssao"] = true
	check_eq(GameSettings.preset_matches(g), "custom")
	g["quality"] = GameSettings.preset_matches(g)
	var eff := GameSettings.effective_graphics(g)
	check(eff["ssao"] == true, "Bei Benutzerdefiniert wirken die Einzeloptionen")
	check_eq(eff["aa"], "off")
	check_eq(eff["shadows"], "off")
	# Eine Voreinstellung ist wieder maßgeblich, sobald sie gewählt ist.
	g["quality"] = "high"
	var eff_high := GameSettings.effective_graphics(g)
	check_eq(eff_high["aa"], "fxaa")
	check_eq(eff_high["scaling"], 1.0)
	check(eff_high["ssao"] == false)
	check(GameSettings.effective_graphics({"quality": "custom", "aa": "msaa4", "scaling": 0.5, "shadows": "medium", "ssao": true, "glow": false})["aa"] == "msaa4")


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
	var conflict := GameSettings.find_key_conflict(keys, "clone_heavy", KEY_U)
	check_eq(conflict.get("id", ""), "upgrade")
	check_eq(conflict.get("label", ""), "Turm verbessern")
	check(GameSettings.find_key_conflict(keys, "upgrade", KEY_U).is_empty(), "eigene Taste ist kein Konflikt")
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
