extends TestCase
## Umfassende Tests des Grafik- und Einstellungs-Overhauls: Jede Option wird auf
## Standardwert, Speichern/Laden, Neustart, Live-Vorschau und echte Engine-Wirkung geprüft.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_overhaul_settings.cfg"

var _game: Game


func before_each() -> void:
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
	_remove_test_settings()
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)


func after_each() -> void:
	root.remove_child(_game)
	_game.free()
	Engine.time_scale = 1.0
	Engine.max_fps = 0
	GameSettings.release_actions()
	GameSettings.apply_aniso_project_setting("8x")
	SurfaceLibrary.detail_level = "high"
	var cleanup := GameSettings.new()
	cleanup.apply_sound_preview(GameSettings.defaults()["sound"])
	_remove_test_settings()
	OS.set_environment("EB_SETTINGS_PATH", "")


func _remove_test_settings() -> void:
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))


func _begin_battle() -> void:
	_game.start_new_game()
	_game.main_menu.close_instant()


func _pick(panel: SettingsPanel, key: String, value: Variant) -> void:
	var select := panel.get_select(key)
	var values: Array = select.get_meta("values")
	var index := values.find(value)
	check(index >= 0, "Auswahl %s enthält %s" % [key, str(value)])
	select.select(index)
	select.item_selected.emit(index)


func _env() -> Environment:
	return (_game.get_node("WorldEnvironment") as HothEnvironment).environment


func _find_basematerial(node: Node) -> BaseMaterial3D:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.material_override is BaseMaterial3D:
			return mi.material_override as BaseMaterial3D
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				var mat := mi.mesh.surface_get_material(i)
				if mat is BaseMaterial3D:
					return mat as BaseMaterial3D
	for child in node.get_children():
		var found := _find_basematerial(child)
		if found != null:
			return found
	return null


func _saved_config() -> ConfigFile:
	var config := ConfigFile.new()
	check_eq(config.load(TEST_SETTINGS_PATH), OK)
	return config


func _changed_value(section: String, key: String) -> Variant:
	match section + "." + key:
		"graphics.resolution":
			return "1920x1080"
		"graphics.display_mode":
			return "borderless"
		"graphics.vsync":
			return false
		"graphics.fps_limit":
			return 60
		"graphics.scaling":
			return 0.77
		"graphics.scaling_mode":
			return "fsr2"
		"graphics.aa":
			return "msaa4"
		"graphics.shadows":
			return "medium"
		"graphics.ssao":
			return "medium"
		"graphics.ssil":
			return "medium"
		"graphics.glow":
			return false
		"graphics.fog":
			return "low"
		"graphics.texture_filter":
			return "aniso"
		"graphics.aniso":
			return "4x"
		"graphics.particles":
			return "medium"
		"graphics.snow":
			return "high"
		"graphics.env_detail":
			return "medium"
		"graphics.decor":
			return "low"
		"graphics.enemy_anim":
			return "minimal"
		"graphics.surface_detail":
			return "low"
		"sound.master":
			return 55
		"sound.music":
			return 15
		"sound.ambience":
			return 40
		"sound.weapons":
			return 50
		"sound.explosions":
			return 60
		"sound.units":
			return 65
		"sound.enemies":
			return 45
		"sound.ui":
			return 35
		"sound.mute":
			return true
		"sound.mute_music":
			return true
		"sound.mute_ambience":
			return true
		"camera.sensitivity":
			return 120
		"camera.inertia":
			return false
		"camera.rotate_speed":
			return 150
		"camera.zoom_speed":
			return 70
		"camera.invert_x":
			return true
		"camera.invert_y":
			return true
		"gameplay.default_speed":
			return 2
		"gameplay.auto_start_new":
			return true
		"gameplay.pause_on_blur":
			return false
		"gameplay.show_all_hp":
			return true
		"gameplay.show_health_bars":
			return false
		"gameplay.show_damage_numbers":
			return false
		"gameplay.screen_shake":
			return false
		"gameplay.show_tooltips":
			return false
		"gameplay.show_hints":
			return false
		"gameplay.confirm_dialogs":
			return false
		"a11y.ui_scale":
			return 115
		"a11y.reduce_motion":
			return true
		"a11y.high_contrast":
			return true
	return null


func test_every_option_saves_and_loads() -> void:
	var sections := ["graphics", "sound", "camera", "gameplay", "a11y"]
	for section in sections:
		var keys: Array = GameSettings.defaults()[section].keys()
		for key in keys:
			if section == "graphics" and key == "quality":
				continue
			var next := GameSettings.defaults()
			if section == "graphics":
				next["graphics"]["quality"] = "custom"
			var value: Variant = _changed_value(section, str(key))
			check_not_null(value, "%s.%s hat einen Testwert" % [section, key])
			next[section][key] = value
			var path := "user://test_overhaul_single.cfg"
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
			var writer := GameSettings.new()
			writer.storage_path = path
			writer.apply(next, true)
			var reader := GameSettings.new()
			reader.storage_path = path
			reader.load_from_disk()
			check_eq(reader.data[section][key], value, "%s.%s bleibt nach Speichern/Laden erhalten" % [section, key])
			if section == "graphics" and key != "quality":
				check_eq(reader.data["graphics"]["quality"], "custom", "%s bleibt bei Benutzerdefiniert" % key)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	# Profil selbst: Speichern/Laden.
	var preset_path := "user://test_overhaul_preset.cfg"
	if FileAccess.file_exists(preset_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(preset_path))
	var preset_next := GameSettings.defaults()
	preset_next["graphics"]["quality"] = "low"
	var preset_writer := GameSettings.new()
	preset_writer.storage_path = preset_path
	preset_writer.apply(preset_next, true)
	var preset_reader := GameSettings.new()
	preset_reader.storage_path = preset_path
	preset_reader.load_from_disk()
	check_eq(preset_reader.data["graphics"]["quality"], "low")
	check_eq(preset_reader.data["graphics"]["scaling"], 0.67)
	check_eq(preset_reader.data["graphics"]["shadows"], "low")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(preset_path))
	# Tastenbelegung: Speichern/Laden.
	GameSettings.release_actions()
	var keys_path := "user://test_overhaul_keys.cfg"
	if FileAccess.file_exists(keys_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(keys_path))
	var keys_next := GameSettings.defaults()
	keys_next["keys"]["wave"] = KEY_W
	keys_next["keys"]["settings"] = KEY_G
	var keys_writer := GameSettings.new()
	keys_writer.storage_path = keys_path
	keys_writer.apply(keys_next, true)
	var keys_reader := GameSettings.new()
	keys_reader.storage_path = keys_path
	keys_reader.load_from_disk()
	check_eq(keys_reader.data["keys"]["wave"], KEY_W)
	check_eq(keys_reader.data["keys"]["settings"], KEY_G)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(keys_path))


func test_every_option_applies_after_restart() -> void:
	# Alle Optionen auf einmal ändern, speichern und ein neues Spiel (Neustart) starten.
	var next := GameSettings.defaults()
	next["graphics"]["quality"] = "custom"
	for key in ["resolution", "display_mode", "vsync", "fps_limit", "scaling", "scaling_mode", "aa", "shadows", "ssao", "ssil", "glow", "fog", "texture_filter", "aniso", "particles", "snow", "env_detail", "decor", "enemy_anim", "surface_detail"]:
		next["graphics"][key] = _changed_value("graphics", key)
	for key in ["master", "music", "ambience", "weapons", "explosions", "units", "enemies", "ui", "mute", "mute_music", "mute_ambience"]:
		next["sound"][key] = _changed_value("sound", key)
	for key in ["sensitivity", "inertia", "rotate_speed", "zoom_speed", "invert_x", "invert_y"]:
		next["camera"][key] = _changed_value("camera", key)
	for key in ["default_speed", "auto_start_new", "pause_on_blur", "show_all_hp", "show_health_bars", "show_damage_numbers", "screen_shake", "show_tooltips", "show_hints", "confirm_dialogs"]:
		next["gameplay"][key] = _changed_value("gameplay", key)
	for key in ["ui_scale", "reduce_motion", "high_contrast"]:
		next["a11y"][key] = _changed_value("a11y", key)
	next["keys"]["wave"] = KEY_W
	_game.settings.apply(next, true)
	check(FileAccess.file_exists(TEST_SETTINGS_PATH))
	# Neustart: neues Game-Objekt liest die Datei und wendet alles an.
	root.remove_child(_game)
	_game.free()
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)
	var g: Dictionary = _game.settings.data["graphics"]
	check_eq(g["resolution"], "1920x1080")
	check_eq(g["display_mode"], "borderless")
	check_eq(g["vsync"], false)
	check_eq(g["fps_limit"], 60)
	check_eq(g["quality"], "custom")
	check_eq(g["aa"], "msaa4")
	check_eq(g["scaling"], 0.77)
	check_eq(g["scaling_mode"], "fsr2")
	check_eq(g["shadows"], "medium")
	check_eq(g["ssao"], "medium")
	check_eq(g["ssil"], "medium")
	check_eq(g["glow"], false)
	check_eq(g["fog"], "low")
	check_eq(g["texture_filter"], "aniso")
	check_eq(g["aniso"], "4x")
	check_eq(g["particles"], "medium")
	check_eq(g["snow"], "high")
	check_eq(g["env_detail"], "medium")
	check_eq(g["decor"], "low")
	check_eq(g["enemy_anim"], "minimal")
	check_eq(g["surface_detail"], "low")
	_begin_battle()
	# Leistungsoptionen nach Neustart: Muster-Detail der Materialien steht auf Niedrig.
	check_eq(SurfaceLibrary.detail_level, "low", "Oberflächenmuster Niedrig nach Neustart aktiv")
	check(_game.get_surface_detail_materials_updated() > 0, "Oberflächenmuster-Materialien umgestellt")
	# Anzeige/Fenster (im Headless-Lauf ohne echten Bildschirm: Bildratenlimit und Daten).
	check_eq(Engine.max_fps, 60, "FPS-Limit wird beim Start angewendet")
	# Anisotropie: Projekteinstellung vor dem Szenenaufbau gesetzt (4× = Index 1).
	check_eq(ProjectSettings.get_setting("rendering/textures/default_filters/anisotropic_filtering_level"), 1)
	# Viewport: AA, Renderauflösung, Skalierungsmodus.
	var vp := _game.get_viewport()
	check_eq(vp.msaa_3d, Viewport.MSAA_4X)
	check_eq(vp.screen_space_aa, Viewport.SCREEN_SPACE_AA_DISABLED, "MSAA und FXAA schließen sich aus")
	check(not vp.use_taa)
	check_almost_eq(vp.scaling_3d_scale, 0.77, 0.001)
	check_eq(vp.scaling_3d_mode, Viewport.SCALING_3D_MODE_FSR2)
	# Schatten, SSAO, Glow, Nebel, Kontrast.
	check(_game.sun.shadow_enabled)
	check_eq(_game.sun.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)
	check_almost_eq(_game.sun.directional_shadow_max_distance, 74.0, 0.1)
	var env := _env()
	check(env.ssao_enabled, "SSAO Mittel ist nach Neustart aktiv")
	check_almost_eq(env.ssao_radius, 1.5, 0.001)
	check_almost_eq(env.ssao_intensity, 1.8, 0.001)
	check(env.ssil_enabled, "SSIL Mittel ist nach Neustart aktiv")
	check_almost_eq(env.ssil_radius, 4.0, 0.001, "SSIL Mittel: Radius")
	check_almost_eq(env.ssil_intensity, 0.9, 0.001, "SSIL Mittel: Intensität")
	check_almost_eq(env.ssil_sharpness, 0.96, 0.001)
	check(not env.glow_enabled, "Glow nach Neustart aus")
	check(env.fog_enabled, "Nebel nach Neustart an")
	check_almost_eq(env.fog_density, 0.0007, 0.00001)
	check_almost_eq(env.adjustment_contrast, 1.24, 0.001, "Erhöhter Kontrast nach Neustart")
	check_almost_eq(env.adjustment_saturation, 1.20, 0.001)
	# Texturfilter: echte BaseMaterial3D in der Szene.
	var mat := _find_basematerial(_game.map)
	check_not_null(mat, "Die Karte nutzt StandardMaterialien")
	if mat != null:
		check_eq(mat.texture_filter, BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC)
	check(_game.get_texture_materials_updated() > 0, "Texturfilter wurde auf Szenenmaterialien angewendet")
	# Partikel, Schnee, Umgebung, Dekoration.
	var fx := _game.get_combat_fx()
	check_eq(fx.get_particle_level(), "medium", "Partikelqualität nach Neustart")
	check_almost_eq(fx.get_particle_factor(), 0.7, 0.001)
	check_eq(_game.settings.data["gameplay"]["show_health_bars"], false, "Lebensbalken aus nach Neustart")
	var restart_enemy := _game.spawn_enemy("stormtrooper", 1)
	restart_enemy.take_damage(1.0)
	check(not restart_enemy.show_health_bar, "Gegner-Lebensbalken nach Neustart ausgeblendet")
	restart_enemy.deactivate()
	check_eq(_game.snow.get_flake_count(), 176, "Viel (220) × Umgebungsdetail Mittel (0,8)")
	var weather := _game.map.get_weather()
	check_eq(weather.get_active_snow_count(), 544, "3D-Schnee Viel (680) × 0,8")
	check_eq(_game.map.get_decor_range_nodes_updated() > 0, true)
	check_almost_eq(_decor_range_of_star_destroyer(), 340.0, 0.1, "Dekorationssichtweite Niedrig: 340 m")
	# Audio-Busse.
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")), "Stummschaltung nach Neustart")
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master"))), 0.55, 0.02)
	check(_game.hud.is_sound_muted(), "HUD zeigt Ton aus nach Neustart")
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))), 0.15, 0.02)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "Musik nach Neustart separat stumm")
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Ambience"))), 0.40, 0.02)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Ambience")), "Umgebung nach Neustart separat stumm")
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Weapons"))), 0.50, 0.02)
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Explosions"))), 0.60, 0.02)
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Units"))), 0.65, 0.02)
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Enemies"))), 0.45, 0.02)
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("UI"))), 0.35, 0.02)
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Events"))), 1.0, 0.02)
	# Kamera.
	var cam := _game.camera
	check_eq(cam.sensitivity, 120.0)
	check(not cam.inertia_enabled)
	check_eq(cam.rotate_speed, 150.0)
	check_eq(cam.zoom_speed, 70.0)
	check(cam.invert_x)
	check(cam.invert_y)
	check(cam.reduce_motion, "Reduzierte Bewegung nach Neustart")
	check(not cam.shake_enabled, "Bildschirmwackeln aus nach Neustart")
	# Barrierefreiheit, HUD, Eingabe.
	check_almost_eq(root.content_scale_factor, 1.15, 0.001, "UI-Skalierung 115 %")
	check(not _game.hud.are_tooltips_shown())
	check_eq(_game.hud.get_card("clone_trooper").tooltip_text, "", "Tooltips nach Neustart ausgeblendet")
	check(not _game.hud.are_hints_shown())
	check_eq(InputMap.action_get_events("eb_wave").size(), 1)
	check_eq((InputMap.action_get_events("eb_wave")[0] as InputEventKey).keycode, KEY_W)
	# Gameplay nach Neustart: Startgeschwindigkeit und Autostart.
	check_eq(_game.get_speed(), 2, "Standard-Spielgeschwindigkeit 2× nach Neustart")
	check_almost_eq(Engine.time_scale, 2.0, 0.0001)
	check(_game.is_autostart(), "Autostart für neue Partien nach Neustart")
	check_eq(_game.economy.resources, 200, "Startcredits unverändert")
	check_eq(_game.economy.lives, 20, "Startleben unverändert")


func _decor_range_of_star_destroyer() -> float:
	var star := _game.map.get_star_destroyer()
	if star == null:
		return -1.0
	var found: GeometryInstance3D = _find_geometry(star)
	return found.visibility_range_end if found != null else -1.0


func _find_geometry(node: Node) -> GeometryInstance3D:
	if node is GeometryInstance3D:
		return node as GeometryInstance3D
	for child in node.get_children():
		var found := _find_geometry(child)
		if found != null:
			return found
	return null


func test_graphics_profiles_apply_engine_settings() -> void:
	_begin_battle()
	var vp := _game.get_viewport()
	var env := _env()
	var expectations := {
		"very_low": {"msaa": Viewport.MSAA_DISABLED, "fxaa": Viewport.SCREEN_SPACE_AA_DISABLED, "taa": false, "scale": 0.5, "shadow_on": false, "ssao": false, "glow": false, "fog": 0.0007, "filter": BaseMaterial3D.TEXTURE_FILTER_LINEAR, "snow": 30, "weather": 83, "decor": 340.0, "particles": 0.4},
		"low": {"msaa": Viewport.MSAA_DISABLED, "fxaa": Viewport.SCREEN_SPACE_AA_DISABLED, "taa": false, "scale": 0.67, "shadow_on": true, "ssao": false, "glow": true, "fog": 0.0009, "filter": BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "snow": 30, "weather": 83, "decor": 340.0, "particles": 0.4},
		"medium": {"msaa": Viewport.MSAA_DISABLED, "fxaa": Viewport.SCREEN_SPACE_AA_FXAA, "taa": false, "scale": 0.85, "shadow_on": true, "ssao": true, "glow": true, "fog": 0.0011, "filter": BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "snow": 104, "weather": 320, "decor": 560.0, "particles": 0.7},
		"high": {"msaa": Viewport.MSAA_DISABLED, "fxaa": Viewport.SCREEN_SPACE_AA_FXAA, "taa": false, "scale": 1.0, "shadow_on": true, "ssao": false, "glow": true, "fog": 0.0011, "filter": BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "snow": 130, "weather": 400, "decor": 0.0, "particles": 1.0},
		"ultra": {"msaa": Viewport.MSAA_4X, "fxaa": Viewport.SCREEN_SPACE_AA_DISABLED, "taa": false, "scale": 1.25, "shadow_on": true, "ssao": true, "glow": true, "fog": 0.0011, "filter": BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC, "snow": 220, "weather": 680, "decor": 0.0, "particles": 1.25},
	}
	for quality in GameSettings.QUALITY_LEVELS:
		var want: Dictionary = expectations[quality]
		_game.open_settings()
		var panel := _game.settings_panel
		_pick(panel, "quality", quality)
		panel.press_apply()
		check_eq(_game.settings.data["graphics"]["quality"], quality, "Profil %s gespeichert" % quality)
		check_eq(vp.msaa_3d, want["msaa"], "%s: MSAA" % quality)
		check_eq(vp.screen_space_aa, want["fxaa"], "%s: FXAA" % quality)
		check_eq(vp.use_taa, want["taa"], "%s: TAA" % quality)
		check_almost_eq(vp.scaling_3d_scale, want["scale"], 0.001, "%s: 3D-Renderauflösung" % quality)
		check_eq(_game.sun.shadow_enabled, want["shadow_on"], "%s: Schatten an/aus" % quality)
		if quality == "very_low":
			check(not _game.sun.shadow_enabled, "Sehr niedrig: Schatten aus")
		elif quality == "low":
			check_eq(_game.sun.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)
			check_almost_eq(_game.sun.directional_shadow_max_distance, 56.0, 0.1)
		elif quality == "medium":
			check_eq(_game.sun.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)
			check_almost_eq(_game.sun.directional_shadow_max_distance, 74.0, 0.1)
		elif quality == "high":
			check_eq(_game.sun.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)
			check_almost_eq(_game.sun.directional_shadow_max_distance, 95.0, 0.1)
			check_almost_eq(_game.sun.shadow_blur, 1.5, 0.001)
		elif quality == "ultra":
			check_eq(_game.sun.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)
			check_almost_eq(_game.sun.directional_shadow_max_distance, 120.0, 0.1)
			check_almost_eq(_game.sun.shadow_blur, 2.0, 0.001, "Ultra nutzt weicheren Schattenfilter")
		check_eq(env.ssao_enabled, want["ssao"], "%s: SSAO" % quality)
		if quality == "medium":
			check_almost_eq(env.ssao_radius, 1.2, 0.001)
			check_almost_eq(env.ssao_intensity, 1.4, 0.001)
		elif quality == "ultra":
			check_almost_eq(env.ssao_radius, 1.7, 0.001)
			check_almost_eq(env.ssao_intensity, 2.1, 0.001)
		var want_ssil := quality == "medium" or quality == "ultra"
		check_eq(env.ssil_enabled, want_ssil, "%s: SSIL" % quality)
		if quality == "medium":
			check_almost_eq(env.ssil_radius, 3.0, 0.001, "Mittel: SSIL Niedrig")
			check_almost_eq(env.ssil_intensity, 0.6, 0.001)
		elif quality == "ultra":
			check_almost_eq(env.ssil_radius, 5.0, 0.001, "Ultra: SSIL Hoch")
			check_almost_eq(env.ssil_intensity, 1.15, 0.001)
		check_eq(env.glow_enabled, want["glow"], "%s: Glow" % quality)
		check(env.fog_enabled)
		check_almost_eq(env.fog_density, want["fog"], 0.00001, "%s: Nebeldichte" % quality)
		var mat := _find_basematerial(_game.map)
		check_not_null(mat)
		if mat != null:
			check_eq(mat.texture_filter, want["filter"], "%s: Texturfilter" % quality)
		check_eq(_game.snow.get_flake_count(), want["snow"], "%s: 2D-Schnee" % quality)
		check_eq(_game.map.get_weather().get_active_snow_count(), want["weather"], "%s: 3D-Schnee" % quality)
		check_almost_eq(_decor_range_of_star_destroyer(), want["decor"], 0.1, "%s: Dekorationssichtweite" % quality)
		check_almost_eq(_game.get_combat_fx().get_particle_factor(), want["particles"], 0.001, "%s: Partikelfaktor" % quality)
		check_almost_eq(env.adjustment_contrast, 1.10, 0.001, "Profile ändern den Kontrast nicht")
	# Im Weltraum-Hauptmenü bleibt die Dekoration unabhängig von der Sichtweite sichtbar.
	_game.open_settings()
	_pick(_game.settings_panel, "quality", "low")
	_game.settings_panel.press_apply()
	_game._return_to_menu()
	check(_game.is_in_menu())
	check_almost_eq(_decor_range_of_star_destroyer(), 0.0, 0.001, "Im Hauptmenü ist der Sternenzerstörer immer sichtbar")
	_begin_battle()
	check_almost_eq(_decor_range_of_star_destroyer(), 340.0, 0.1, "In der Schlacht gilt wieder die Dekorationssichtweite")


func test_live_preview_applies_immediately_and_cancel_restores() -> void:
	_begin_battle()
	var vp := _game.get_viewport()
	var env := _env()
	var baseline_blur: float = _game.sun.shadow_blur
	_game.open_settings()
	var panel := _game.settings_panel
	_pick(panel, "shadows", "ultra")
	check_almost_eq(_game.sun.shadow_blur, 2.0, 0.001, "Schattenqualität wirkt sofort zur Vorschau")
	check_almost_eq(_game.sun.directional_shadow_max_distance, 120.0, 0.1)
	check_eq(_game.settings.data["graphics"]["shadows"], "high", "Vorschau ändert die gespeicherten Werte nicht")
	_pick(panel, "aa", "msaa4")
	check_eq(vp.msaa_3d, Viewport.MSAA_4X, "Kantenglättung wirkt sofort zur Vorschau")
	check_eq(vp.screen_space_aa, Viewport.SCREEN_SPACE_AA_DISABLED)
	_pick(panel, "scaling", 0.59)
	check_almost_eq(vp.scaling_3d_scale, 0.59, 0.001, "Renderauflösung wirkt sofort zur Vorschau")
	_pick(panel, "fps_limit", 90)
	check_eq(Engine.max_fps, 90, "FPS-Limit wirkt sofort zur Vorschau")
	_pick(panel, "ssao", "ultra")
	check(env.ssao_enabled and is_equal_approx(env.ssao_radius, 1.9), "SSAO-Qualität wirkt sofort zur Vorschau")
	_pick(panel, "particles", "low")
	check_eq(_game.get_combat_fx().get_particle_level(), "low", "Partikelqualität wirkt sofort zur Vorschau")
	_pick(panel, "snow", "off")
	check_eq(_game.snow.get_flake_count(), 0, "Schneefall wirkt sofort zur Vorschau")
	_pick(panel, "decor", "low")
	check_almost_eq(_decor_range_of_star_destroyer(), 340.0, 0.1, "Dekorationssichtweite wirkt sofort zur Vorschau")
	panel.press_cancel()
	check(not panel.is_open())
	check_almost_eq(_game.sun.shadow_blur, baseline_blur, 0.001, "Abbrechen stellt Schatten wieder her")
	check_almost_eq(_game.sun.directional_shadow_max_distance, 95.0, 0.1)
	check_eq(vp.msaa_3d, Viewport.MSAA_DISABLED)
	check_eq(vp.screen_space_aa, Viewport.SCREEN_SPACE_AA_FXAA)
	check_almost_eq(vp.scaling_3d_scale, 1.0, 0.001)
	check_eq(Engine.max_fps, 0, "Abbrechen stellt das FPS-Limit wieder her")
	check(not env.ssao_enabled, "Abbrechen schaltet SSAO wieder aus")
	check_eq(_game.get_combat_fx().get_particle_level(), "high")
	check_eq(_game.snow.get_flake_count(), 130)
	check_almost_eq(_decor_range_of_star_destroyer(), 0.0, 0.001)
	check_eq(_game.settings.data["graphics"]["quality"], "high")
	check(not FileAccess.file_exists(TEST_SETTINGS_PATH), "Abbrechen speichert nichts")


func test_display_change_requires_confirmation_with_automatic_revert() -> void:
	_begin_battle()
	var confirm := _game.get_display_confirm()
	check_not_null(confirm)
	check(not confirm.is_open())
	_game.open_settings()
	var panel := _game.settings_panel
	_pick(panel, "display_mode", "full")
	panel.press_apply()
	check(not panel.is_open(), "Einstellungsfenster schließt vor der Bestätigung")
	check(_game.has_pending_display_change(), "Anzeigeänderung wartet auf Bestätigung")
	check(confirm.is_open())
	check(confirm.get_text().contains("Vollbild"), "Bestätigung nennt den neuen Modus")
	check(confirm.get_text().contains("automatische Rückkehr"), "Bestätigung nennt die automatische Rückkehr")
	check_almost_eq(confirm.get_remaining(), 10.0, 0.001, "10 Sekunden Frist")
	check_eq(Engine.time_scale, 0.0, "Schlacht pausiert, solange die Anzeige-Bestätigung offen ist")
	check(_game.is_paused(), "Anzeige-Bestätigung zählt als Pause")
	check(_game.is_display_confirm_open())
	check(not _game.is_paused_for_settings())
	# Hotkeys dürfen den Dialog nicht umgehen: Taste 1 wählt keinen Turm zum Bauen.
	_game._build_type = ""
	var build_key := InputEventKey.new()
	build_key.keycode = KEY_1
	build_key.pressed = true
	_game._unhandled_input(build_key)
	check_eq(_game._build_type, "", "Hotkey 1 baut nicht, während die Anzeige-Bestätigung offen ist")
	check(not FileAccess.file_exists(TEST_SETTINGS_PATH), "Vor der Bestätigung wird nichts gespeichert")
	check_eq(_game.settings.data["graphics"]["display_mode"], "full", "Anzeige ist vorübergehend aktiv")
	# Bestätigen speichert dauerhaft und setzt die Schlacht fort.
	confirm.press_confirm()
	check(not confirm.is_open())
	check(not _game.has_pending_display_change())
	check(not _game.is_paused(), "Nach dem Bestätigen ist die Pause beendet")
	check(not _game.is_display_confirm_open())
	check_eq(Engine.time_scale, 1.0, "Nach dem Bestätigen läuft die Schlacht weiter")
	check(FileAccess.file_exists(TEST_SETTINGS_PATH))
	# Derselbe Hotkey funktioniert wieder, sobald der Dialog geschlossen ist.
	_game._unhandled_input(build_key)
	check_eq(_game._build_type, "clone_trooper", "Hotkey 1 wirkt nach dem Schließen wieder")
	_game._build_type = ""
	_game._refresh_build_state()
	check_eq(_saved_config().get_value("graphics", "values", {}).get("display_mode", ""), "full")
	check_eq(_game.settings.data["graphics"]["display_mode"], "full")

	# Zweite Änderung (Auflösung): ohne Bestätigung automatische Rückkehr nach Ablauf.
	_game.open_settings()
	panel = _game.settings_panel
	var target := "2560x1440" if GameSettings.available_resolutions().has("2560x1440") else str(GameSettings.available_resolutions()[0])
	_pick(panel, "resolution", target)
	panel.press_apply()
	check(confirm.is_open())
	check(confirm.get_text().contains("×"), "Bestätigung nennt die Auflösung")
	check_eq(_game.settings.data["graphics"]["resolution"], target, "Neue Auflösung vorübergehend aktiv")
	check_eq(Engine.time_scale, 0.0, "Auch die Auflösungs-Bestätigung pausiert")
	confirm.advance(4.0)
	check(confirm.is_open(), "vor Ablauf der Frist bleibt die Änderung aktiv")
	check(_game.has_pending_display_change())
	confirm.advance(6.5)
	check(not confirm.is_open(), "nach Ablauf schließt die Bestätigung")
	check(not _game.has_pending_display_change())
	check_eq(_game.settings.data["graphics"]["resolution"], "1360x860", "automatische Rückkehr zur vorherigen Auflösung")
	check_eq(_saved_config().get_value("graphics", "values", {}).get("resolution", ""), "1360x860", "gespeicherte Auflösung bleibt die vorherige")

	# Dritte Änderung: manueller Zurück-Knopf stellt den vorherigen Modus wieder her.
	_game.open_settings()
	panel = _game.settings_panel
	_pick(panel, "display_mode", "borderless")
	panel.press_apply()
	check(confirm.is_open())
	check_eq(_game.settings.data["graphics"]["display_mode"], "borderless")
	confirm.press_revert()
	check(not confirm.is_open())
	check(not _game.has_pending_display_change())
	check_eq(_game.settings.data["graphics"]["display_mode"], "full", "Zurück stellt den vorherigen Modus wieder her")
	check_eq(_saved_config().get_value("graphics", "values", {}).get("display_mode", ""), "full")
	# Nach der Rückkehr lässt sich das Einstellungsfenster wieder normal öffnen.
	_game.open_settings()
	check(_game.settings_panel.is_open())
	_game.settings_panel.press_cancel()


func test_display_reset_and_display_options_without_dialog() -> void:
	_begin_battle()
	_game.open_settings()
	var panel := _game.settings_panel
	_pick(panel, "fps_limit", 60)
	check_eq(Engine.max_fps, 60)
	panel.get_switch("vsync").toggle()
	check(not panel.get_switch("vsync").is_pressed())
	_pick(panel, "fps_limit", 120)
	check_eq(Engine.max_fps, 120)
	# Anzeige-Reset stellt Auflösung, Modus, V-Sync und FPS-Limit im Entwurf zurück.
	panel.press_reset_display()
	check_eq(panel.get_draft()["graphics"]["fps_limit"], 0)
	check_eq(panel.get_draft()["graphics"]["vsync"], true)
	check_eq(panel.get_draft()["graphics"]["resolution"], "1360x860")
	check_eq(panel.get_draft()["graphics"]["display_mode"], "window")
	check_eq(Engine.max_fps, 0, "FPS-Limit wirkt sofort zurück")
	panel.press_apply()
	check(not _game.has_pending_display_change(), "Anzeige entspricht wieder dem Standard -> kein Bestätigungsdialog")
	check(not _game.get_display_confirm().is_open())
	check_eq(Engine.max_fps, 0)
	check_eq(_game.settings.data["graphics"]["vsync"], true)
	check_eq(_game.settings.data["graphics"]["fps_limit"], 0)
	# Jedes FPS-Limit ist wählbar und setzt Engine.max_fps.
	for limit in GameSettings.FPS_LIMITS:
		_game.open_settings()
		_pick(_game.settings_panel, "fps_limit", limit)
		check_eq(Engine.max_fps, limit, "FPS-Limit %d wirkt sofort" % limit)
		_game.settings_panel.press_apply()
		check_eq(Engine.max_fps, limit)
		check_eq(_game.settings.data["graphics"]["fps_limit"], limit)
		check(not _game.get_display_confirm().is_open(), "FPS-Limit braucht keine Anzeige-Bestätigung")
	# V-Sync an/aus wird gespeichert und angewendet (echter DisplayServer nur im Fensterbetrieb).
	_game.open_settings()
	_game.settings_panel.get_switch("vsync").toggle()
	_game.settings_panel.press_apply()
	check_eq(_game.settings.data["graphics"]["vsync"], false)
	check_eq(_saved_config().get_value("graphics", "values", {}).get("vsync", true), false)


func test_antialiasing_modes_are_exclusive() -> void:
	_begin_battle()
	_game.settings.data["graphics"]["quality"] = "custom"
	_game.settings.apply(_game.settings.data, false)
	var vp := _game.get_viewport()
	var cases := {
		"off": [Viewport.MSAA_DISABLED, Viewport.SCREEN_SPACE_AA_DISABLED, false],
		"fxaa": [Viewport.MSAA_DISABLED, Viewport.SCREEN_SPACE_AA_FXAA, false],
		"msaa2": [Viewport.MSAA_2X, Viewport.SCREEN_SPACE_AA_DISABLED, false],
		"msaa4": [Viewport.MSAA_4X, Viewport.SCREEN_SPACE_AA_DISABLED, false],
		"msaa8": [Viewport.MSAA_8X, Viewport.SCREEN_SPACE_AA_DISABLED, false],
		"taa": [Viewport.MSAA_DISABLED, Viewport.SCREEN_SPACE_AA_DISABLED, true],
	}
	for aa in GameSettings.AA_LEVELS:
		var want: Array = cases[aa]
		_game.open_settings()
		_pick(_game.settings_panel, "aa", aa)
		_game.settings_panel.press_apply()
		check_eq(vp.msaa_3d, want[0], "AA %s: MSAA" % aa)
		check_eq(vp.screen_space_aa, want[1], "AA %s: FXAA" % aa)
		check_eq(vp.use_taa, want[2], "AA %s: TAA" % aa)
		var active := 0
		if vp.msaa_3d != Viewport.MSAA_DISABLED:
			active += 1
		if vp.screen_space_aa != Viewport.SCREEN_SPACE_AA_DISABLED:
			active += 1
		if vp.use_taa:
			active += 1
		check(active <= 1, "AA %s: nie zwei Verfahren gleichzeitig" % aa)


func test_rendering_scaling_levels_modes_and_supersampling() -> void:
	_begin_battle()
	_game.settings.data["graphics"]["quality"] = "custom"
	_game.settings.apply(_game.settings.data, false)
	var vp := _game.get_viewport()
	for level in GameSettings.SCALING_LEVELS:
		_game.open_settings()
		_pick(_game.settings_panel, "scaling", level)
		_game.settings_panel.press_apply()
		check_almost_eq(vp.scaling_3d_scale, level, 0.001, "Renderauflösung %s" % str(level))
		check_eq(_game.settings.data["graphics"]["scaling"], level)
	var modes := {"bilinear": Viewport.SCALING_3D_MODE_BILINEAR, "fsr1": Viewport.SCALING_3D_MODE_FSR, "fsr2": Viewport.SCALING_3D_MODE_FSR2}
	for mode in GameSettings.SCALING_MODES:
		_game.open_settings()
		_pick(_game.settings_panel, "scaling_mode", mode)
		_pick(_game.settings_panel, "scaling", 0.67)
		_game.settings_panel.press_apply()
		check_eq(vp.scaling_3d_mode, modes[mode], "Skalierungsmodus %s" % mode)
		check_almost_eq(vp.scaling_3d_scale, 0.67, 0.001)
		check_eq(_game.settings.data["graphics"]["scaling_mode"], mode)
	# Supersampling 125 % und 150 %.
	_game.open_settings()
	_pick(_game.settings_panel, "scaling", 1.5)
	_game.settings_panel.press_apply()
	check_almost_eq(vp.scaling_3d_scale, 1.5, 0.001, "Supersampling 150 %")
	# Die Oberfläche bleibt unabhängig von der 3D-Renderauflösung (eigene content_scale_factor).
	_game.open_settings()
	_pick(_game.settings_panel, "scaling", 0.5)
	_game.settings_panel.press_apply()
	check_almost_eq(root.content_scale_factor, 1.0, 0.001, "3D-Skalierung verändert die UI-Skalierung nicht")
	check_almost_eq(vp.scaling_3d_scale, 0.5, 0.001)


func test_aniso_requires_restart_and_sets_project_setting() -> void:
	_begin_battle()
	_game.open_settings()
	var panel := _game.settings_panel
	panel.select_tab("advanced")
	for value in GameSettings.ANISO_LEVELS:
		var select := panel.get_select("aniso")
		var values: Array = select.get_meta("values")
		check(select.get_item_text(values.find(value)).contains("Neustart"), "Aniso %s ist als Neustart-Option gekennzeichnet" % value)
	# Andere Optionen tragen keine Neustart-Kennzeichnung.
	check(not panel.get_select("shadows").get_item_text(0).contains("Neustart"))
	check(not panel.get_select("ssao").get_item_text(0).contains("Neustart"))
	check(not panel.get_select("texture_filter").get_item_text(0).contains("Neustart"))
	_pick(panel, "aniso", "16x")
	panel.press_apply()
	check_eq(_game.settings.data["graphics"]["aniso"], "16x")
	check_eq(ProjectSettings.get_setting("rendering/textures/default_filters/anisotropic_filtering_level"), 3)
	# Neustart: neues Spiel setzt die Projekteinstellung vor dem Erzeugen der Materialien.
	root.remove_child(_game)
	_game.free()
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)
	check_eq(_game.settings.data["graphics"]["aniso"], "16x")
	check_eq(ProjectSettings.get_setting("rendering/textures/default_filters/anisotropic_filtering_level"), 3, "Aniso 16× nach Neustart")
	_game.open_settings()
	panel = _game.settings_panel
	_pick(panel, "aniso", "2x")
	panel.press_apply()
	check_eq(ProjectSettings.get_setting("rendering/textures/default_filters/anisotropic_filtering_level"), 0)


func test_camera_settings_apply_to_runtime_camera() -> void:
	_begin_battle()
	_game.camera.complete_transition()
	var cam := _game.camera
	check_eq(cam.sensitivity, 100.0)
	# Live-Vorschau: Empfindlichkeit schon beim Schieben, Abbrechen stellt wieder her.
	_game.open_settings()
	var panel := _game.settings_panel
	panel.select_tab("camera")
	panel.get_slider("sensitivity").value = 140.0
	check_eq(cam.sensitivity, 140.0, "Maus-Empfindlichkeit wirkt sofort zur Vorschau")
	check_eq(_game.settings.data["camera"]["sensitivity"], 100, "Vorschau speichert nicht")
	panel.press_cancel()
	check_eq(cam.sensitivity, 100.0, "Abbrechen stellt die Empfindlichkeit wieder her")
	# Übernehmen: alle Kamera-Optionen.
	_game.open_settings()
	panel = _game.settings_panel
	panel.select_tab("camera")
	panel.get_slider("sensitivity").value = 120.0
	panel.get_slider("rotate_speed").value = 150.0
	panel.get_slider("zoom_speed").value = 60.0
	panel.get_switch("inertia").toggle()
	panel.get_switch("invert_x").toggle()
	panel.get_switch("invert_y").toggle()
	panel.press_apply()
	check_eq(cam.sensitivity, 120.0)
	check(not cam.inertia_enabled)
	check_eq(cam.rotate_speed, 150.0)
	check_eq(cam.zoom_speed, 60.0)
	check(cam.invert_x)
	check(cam.invert_y)
	check_eq(_game.settings.data["camera"]["rotate_speed"], 150)
	check_eq(_game.settings.data["camera"]["zoom_speed"], 60)
	# Wirkung: Drag-Rotation mit Invertierung dreht in die Gegenrichtung.
	cam.reset_view()
	cam.begin_drag()
	cam.drag_rotate(Vector2(40.0, 0.0))
	var yaw_inverted := cam.get_target_yaw()
	cam.end_drag()
	cam.reset_view()
	_game.open_settings()
	panel = _game.settings_panel
	panel.select_tab("camera")
	panel.get_switch("invert_x").toggle()
	panel.get_switch("invert_y").toggle()
	panel.press_apply()
	check(not cam.invert_x and not cam.invert_y)
	cam.reset_view()
	cam.begin_drag()
	cam.drag_rotate(Vector2(40.0, 0.0))
	var yaw_normal := cam.get_target_yaw()
	cam.end_drag()
	check(yaw_normal < -0.01, "Ziehen nach rechts dreht ohne Invertierung negativ")
	check(yaw_inverted > 0.01, "Mit invertierter X-Achse dreht Ziehen nach rechts positiv")
	check(yaw_inverted > 0.0 and yaw_normal < 0.0 and not is_equal_approx(yaw_inverted, yaw_normal))
	# Zoomtempo: höherer Wert zoomt pro Schritt stärker.
	cam.reset_view()
	var d0 := cam.get_target_distance()
	cam.zoom_at(Vector2(640.0, 360.0), 3.0)
	var slow_delta := absf(cam.get_target_distance() - d0)
	_game.open_settings()
	panel = _game.settings_panel
	panel.select_tab("camera")
	panel.get_slider("zoom_speed").value = 200.0
	panel.press_apply()
	cam.reset_view()
	cam.zoom_at(Vector2(640.0, 360.0), 3.0)
	var fast_delta := absf(cam.get_target_distance() - d0)
	check(fast_delta > slow_delta * 1.5, "Zoomtempo 200 % zoomt deutlich stärker als 60 %")
	# Rotationsgeschwindigkeit: Drag-Rotation skaliert mit rotate_speed × sensitivity.
	cam.reset_view()
	cam.begin_drag()
	cam.drag_rotate(Vector2(40.0, 0.0))
	var yaw_fast := absf(cam.get_target_yaw())
	cam.end_drag()
	_game.open_settings()
	panel = _game.settings_panel
	panel.select_tab("camera")
	panel.get_slider("rotate_speed").value = 50.0
	panel.get_slider("sensitivity").value = 100.0
	panel.get_slider("zoom_speed").value = 100.0
	panel.press_apply()
	check_eq(cam.rotate_speed, 50.0)
	cam.reset_view()
	cam.begin_drag()
	cam.drag_rotate(Vector2(40.0, 0.0))
	var yaw_slow := absf(cam.get_target_yaw())
	cam.end_drag()
	check(yaw_fast > yaw_slow * 1.5, "Rotationsgeschwindigkeit skaliert die Drag-Rotation")


func test_shake_toggle_and_reduce_motion() -> void:
	_begin_battle()
	var cam := _game.camera
	check(cam.shake_enabled)
	check(not cam.reduce_motion)
	# Standard: Basisverlust löst Bildschirmwackeln aus.
	_game.start_wave()
	_game.wave_manager.advance(0.0)
	var enemies := _game.get_active_enemies()
	check_eq(enemies.size(), 1)
	enemies[0].advance(1000.0)
	check(cam.is_shake_active(), "Basisverlust löst Bildschirmwackeln aus")
	# Bildschirmwackeln aus: kein Wackeln mehr, laufendes wird gestoppt.
	_game.open_settings()
	_game.settings_panel.select_tab("gameplay")
	_game.settings_panel.get_switch("screen_shake").toggle()
	check(not cam.is_shake_active(), "Ausschalten stoppt laufendes Wackeln sofort")
	_game.settings_panel.press_apply()
	check(not cam.shake_enabled)
	check_eq(_game.settings.data["gameplay"]["screen_shake"], false)
	cam.add_shake(0.5, 1.0)
	check(not cam.is_shake_active(), "Bei ausgeschaltetem Wackeln bleibt die Kamera ruhig")
	_game.wave_manager.advance(1000.0)
	enemies = _game.get_active_enemies()
	check(enemies.size() > 0, "Weitere Gegner der Welle sind unterwegs")
	if enemies.size() > 0:
		enemies[0].advance(1000.0)
	check(not cam.is_shake_active(), "Auch Basisverlust wackelt nicht mehr")
	# Wieder an + reduzierte Bewegung: reduziert Bewegung schaltet Wackeln ebenfalls ab.
	_game.open_settings()
	_game.settings_panel.select_tab("gameplay")
	_game.settings_panel.get_switch("screen_shake").toggle()
	_game.settings_panel.press_apply()
	check(cam.shake_enabled)
	_game.open_settings()
	_game.settings_panel.select_tab("a11y")
	_game.settings_panel.get_switch("reduce_motion").toggle()
	_game.settings_panel.press_apply()
	check(cam.reduce_motion)
	check(not cam.shake_enabled, "Reduzierte Bewegung schaltet das Wackeln ab")
	cam.add_shake(0.5, 1.0)
	check(not cam.is_shake_active())
	check_eq(_game.settings.data["a11y"]["reduce_motion"], true)


func test_damage_numbers_toggle_is_display_only() -> void:
	_begin_battle()
	var fx := _game.get_combat_fx()
	check(_game.settings.data["gameplay"]["show_damage_numbers"] == true)
	check_eq(fx.damage_texts_played, 0)
	_game.hud.get_card("clone_trooper").pressed.emit()
	check(_game.place_tower_at(Vector2(-15.5, -1.75), "clone_trooper"), "Turm in Spawnnähe baubar")
	var damage_before := fx.damage_texts_played
	var reward_before := fx.reward_texts_played
	_game.start_wave()
	var start_resources := _game.economy.resources
	var guard := 0
	while _game.economy.resources == start_resources and guard < 600:
		await tree.physics_frame
		guard += 1
	check(guard < 600, "Turm besiegt den Gegner")
	check(fx.damage_texts_played > damage_before, "Mit Anzeige erscheinen Schadenszahlen bei Treffern")
	check(fx.reward_texts_played > reward_before, "Belohnungstexte erscheinen weiterhin")
	check_eq(_game.economy.resources, start_resources + 12, "Belohnung unverändert")
	var saw_damage_label := false
	for i in CombatFX.TEXT_POOL_SIZE:
		var label := fx.get_text_at(i)
		if label != null and label.visible and not label.text.begins_with("+"):
			saw_damage_label = true
	check(saw_damage_label, "Sichtbare Schadenszahl im Textpool")

	# Aus: neue Partie mit deaktivierten Schadenszahlen – Schaden und Belohnung bleiben gleich.
	_game.open_settings()
	_game.settings_panel.select_tab("gameplay")
	_game.settings_panel.get_switch("show_damage_numbers").toggle()
	_game.settings_panel.press_apply()
	check_eq(_game.settings.data["gameplay"]["show_damage_numbers"], false)
	_begin_battle()
	fx = _game.get_combat_fx()
	damage_before = fx.damage_texts_played
	reward_before = fx.reward_texts_played
	_game.hud.get_card("clone_trooper").pressed.emit()
	check(_game.place_tower_at(Vector2(-15.5, -1.75), "clone_trooper"))
	_game.start_wave()
	start_resources = _game.economy.resources
	guard = 0
	while _game.economy.resources == start_resources and guard < 600:
		await tree.physics_frame
		guard += 1
	check(guard < 600, "Turm besiegt den Gegner auch ohne Schadenszahlen")
	check_eq(_game.economy.resources, start_resources + 12, "Belohnung bleibt unverändert")
	check_eq(fx.damage_texts_played, damage_before, "Ohne Anzeige erscheinen keine Schadenszahlen")
	check(fx.reward_texts_played > reward_before, "Belohnungstexte bleiben")
	var gate := 0
	while fx.has_active_effects() and gate < 40:
		fx.advance(0.5)
		gate += 1
	for i in CombatFX.TEXT_POOL_SIZE:
		var label2 := fx.get_text_at(i)
		if label2 != null and label2.visible:
			check(label2.text.begins_with("+"), "Nur Belohnungstexte sichtbar, keine Schadenszahlen")


func test_tooltips_and_hints_toggle_in_hud() -> void:
	_begin_battle()
	var hud := _game.hud
	check(hud.are_tooltips_shown())
	check(hud.are_hints_shown())
	var card := hud.get_card("clone_trooper")
	check(card.tooltip_text.ends_with("Taste 1"), "Standard-Tooltip vorhanden")
	_game.open_settings()
	_game.settings_panel.get_tab_button("gameplay").pressed.emit()
	_game.settings_panel.get_switch("show_tooltips").toggle()
	check_eq(card.tooltip_text, "", "Tooltip verschwindet sofort zur Vorschau")
	_game.settings_panel.get_switch("show_hints").toggle()
	check(not hud.are_hints_shown())
	hud.set_help_visible(true)
	check(not hud.is_help_visible(), "Hilfe bleibt bei ausgeschalteten Hinweisen zu")
	_game.settings_panel.press_apply()
	check_eq(_game.settings.data["gameplay"]["show_tooltips"], false)
	check_eq(_game.settings.data["gameplay"]["show_hints"], false)
	check_eq(card.tooltip_text, "")
	# Wieder an: Tooltip kehrt mit Originaltext zurück, Hilfe öffnet wieder.
	_game.open_settings()
	_game.settings_panel.get_tab_button("gameplay").pressed.emit()
	_game.settings_panel.get_switch("show_tooltips").toggle()
	_game.settings_panel.get_switch("show_hints").toggle()
	_game.settings_panel.press_apply()
	check(hud.are_tooltips_shown())
	check(hud.are_hints_shown())
	check(card.tooltip_text.ends_with("Taste 1"), "Tooltip-Text wird wiederhergestellt")
	hud.set_help_visible(true)
	check(hud.is_help_visible(), "Hilfe lässt sich wieder öffnen")
	hud.set_help_visible(false)


func test_accessibility_ui_scale_and_high_contrast() -> void:
	_begin_battle()
	var window: Window = root
	var env := _env()
	check_almost_eq(window.content_scale_factor, 1.0, 0.001)
	check_almost_eq(env.adjustment_contrast, 1.10, 0.001)
	check_almost_eq(env.adjustment_saturation, 1.12, 0.001)
	_game.open_settings()
	var panel := _game.settings_panel
	panel.select_tab("a11y")
	panel.get_slider("ui_scale").value = 125.0
	check_almost_eq(window.content_scale_factor, 1.25, 0.001, "UI-Skalierung wirkt sofort zur Vorschau")
	panel.get_switch("high_contrast").toggle()
	check_almost_eq(env.adjustment_contrast, 1.24, 0.001, "Kontrast wirkt sofort zur Vorschau")
	check_almost_eq(env.adjustment_saturation, 1.20, 0.001)
	panel.press_cancel()
	check_almost_eq(window.content_scale_factor, 1.0, 0.001, "Abbrechen stellt die UI-Skalierung wieder her")
	check_almost_eq(env.adjustment_contrast, 1.10, 0.001, "Abbrechen stellt den Kontrast wieder her")
	_game.open_settings()
	panel = _game.settings_panel
	panel.select_tab("a11y")
	panel.get_slider("ui_scale").value = 80.0
	panel.get_switch("high_contrast").toggle()
	panel.press_apply()
	check_almost_eq(window.content_scale_factor, 0.8, 0.001, "UI-Skalierung 80 %")
	check_eq(_game.settings.data["a11y"]["ui_scale"], 80)
	check_almost_eq(env.adjustment_contrast, 1.24, 0.001)
	check_eq(_game.settings.data["a11y"]["high_contrast"], true)
	# Zurück auf Standard.
	_game.open_settings()
	panel = _game.settings_panel
	panel.select_tab("a11y")
	panel.get_slider("ui_scale").value = 100.0
	panel.get_switch("high_contrast").toggle()
	panel.press_apply()
	check_almost_eq(window.content_scale_factor, 1.0, 0.001)
	check_almost_eq(env.adjustment_contrast, 1.10, 0.001)


func test_audio_sliders_control_real_buses_and_survive_restart() -> void:
	var master := AudioServer.get_bus_index("Master")
	var music := AudioServer.get_bus_index("Music")
	var ambience := AudioServer.get_bus_index("Ambience")
	var weapons := AudioServer.get_bus_index("Weapons")
	var ui := AudioServer.get_bus_index("UI")
	check(master >= 0 and music >= 0 and ambience >= 0 and weapons >= 0 and ui >= 0)
	_game.start_new_game()
	_game.main_menu.close_instant()
	_game.open_settings()
	var panel := _game.settings_panel
	panel.select_tab("sound")
	check(has_text(panel, "Umgebung"), "Sound-Tab bietet die Umgebungsregler")
	check_not_null(panel.get_sound_test_button())
	check_not_null(_game.audio)
	panel.get_slider("master").value = 40.0
	panel.get_slider("music").value = 20.0
	panel.get_slider("ambience").value = 55.0
	panel.get_slider("weapons").value = 70.0
	panel.get_slider("ui").value = 65.0
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(master)), 0.40, 0.02)
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(music)), 0.20, 0.02)
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(ambience)), 0.55, 0.02)
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(weapons)), 0.70, 0.02)
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(ui)), 0.65, 0.02)
	panel.get_switch("mute_music").toggle()
	check(AudioServer.is_bus_mute(music), "Musik separat stumm zur Vorschau")
	check(not AudioServer.is_bus_mute(ambience))
	panel.get_switch("mute_ambience").toggle()
	check(AudioServer.is_bus_mute(ambience), "Umgebung separat stumm zur Vorschau")
	panel.get_switch("mute").toggle()
	check(AudioServer.is_bus_mute(master))
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(music)), 0.20, 0.02, "Music-Bus behält Wert bei stummem Master")
	panel.press_apply()
	check(FileAccess.file_exists(TEST_SETTINGS_PATH))
	check_eq(_saved_config().get_value("sound", "values", {}).get("master", 0), 40)
	check_eq(_saved_config().get_value("sound", "values", {}).get("mute", false), true)
	check_eq(_saved_config().get_value("sound", "values", {}).get("mute_music", false), true)
	check_eq(_saved_config().get_value("sound", "values", {}).get("mute_ambience", false), true)
	check_eq(_saved_config().get_value("sound", "values", {}).get("weapons", 0), 70)
	# Neustart: neues Spiel lädt und setzt die Busse.
	root.remove_child(_game)
	_game.free()
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")), "Stummschaltung nach Neustart")
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master"))), 0.40, 0.02)
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))), 0.20, 0.02)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "Musik nach Neustart separat stumm")
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Ambience")), "Umgebung nach Neustart separat stumm")
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Weapons"))), 0.70, 0.02)
	check_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("UI"))), 0.65, 0.02)
	check_eq(_game.settings.get_bus_volume_percent("Master"), 0.0, "stummer Master meldet 0 %")
	# HUD-Ton-Knopf spiegelt den geladenen Zustand.
	check(_game.hud.is_sound_muted())


func test_reset_restores_defaults_everywhere_and_custom_switches() -> void:
	_begin_battle()
	_game.open_settings()
	var panel := _game.settings_panel
	_pick(panel, "shadows", "low")
	check_eq(panel.get_draft()["graphics"]["quality"], "custom", "Einzeländerung schaltet auf Benutzerdefiniert")
	_pick(panel, "quality", "ultra")
	check_eq(panel.get_select("quality").selected, 4)
	_pick(panel, "fog", "low")
	check_eq(panel.get_draft()["graphics"]["quality"], "custom")
	panel.press_reset()
	check_eq(panel.get_draft(), GameSettings.defaults(), "Standardwerte stellen den kompletten Entwurf zurück")
	panel.press_apply()
	check_eq(_game.settings.data, GameSettings.defaults(), "Übernehmen speichert die Standardwerte")
	check_eq(_game.settings.data["graphics"]["quality"], "high")
	var vp := _game.get_viewport()
	check_eq(vp.msaa_3d, Viewport.MSAA_DISABLED)
	check_eq(vp.screen_space_aa, Viewport.SCREEN_SPACE_AA_FXAA)
	check_almost_eq(vp.scaling_3d_scale, 1.0, 0.001)
	check_eq(vp.scaling_3d_mode, Viewport.SCALING_3D_MODE_BILINEAR)
	check_eq(_env().ssao_enabled, false)
	check(_env().glow_enabled)
	check_eq(_game.sun.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)
	check_almost_eq(_game.sun.directional_shadow_max_distance, 95.0, 0.1)
	check_eq(_game.snow.get_flake_count(), 130)
	check_eq(_game.get_combat_fx().get_particle_level(), "high")
	check_eq(ProjectSettings.get_setting("rendering/textures/default_filters/anisotropic_filtering_level"), 2, "Aniso zurück auf 8×")
	check_almost_eq(root.content_scale_factor, 1.0, 0.001)
	check_eq(Engine.max_fps, 0)
	check(FileAccess.file_exists(TEST_SETTINGS_PATH))
	var saved: Dictionary = _saved_config().get_value("graphics", "values", {})
	check_eq(saved.get("quality", ""), "high")
	check_eq(saved.get("shadows", ""), "high")


func test_confirm_dialogs_setting_controls_return_question() -> void:
	_begin_battle()
	_game.open_settings()
	var panel := _game.settings_panel
	panel.select_tab("gameplay")
	panel.get_switch("confirm_dialogs").toggle()
	panel.press_apply()
	check_eq(_game.settings.data["gameplay"]["confirm_dialogs"], false)
	_game.open_settings()
	panel = _game.settings_panel
	panel.select_tab("gameplay")
	panel.press_return_to_menu()
	check(not panel.get_confirm().is_open(), "Ohne Bestätigungsdialoge keine Rückfrage")
	check(_game.is_in_menu(), "Führt direkt ins Hauptmenü zurück")
	check_eq(_game.economy.resources, 200)
	# Standard (an): Rückfrage erscheint wieder.
	_game.settings.apply(GameSettings.defaults())
	_begin_battle()
	_game.open_settings()
	panel = _game.settings_panel
	panel.select_tab("gameplay")
	panel.press_return_to_menu()
	check(panel.get_confirm().is_open(), "Mit Bestätigungsdialogen erscheint die Rückfrage")
	panel.get_confirm().press_cancel()
	panel.press_cancel()


func test_gameplay_defaults_and_unchanged_balance_data() -> void:
	# Originaldaten bleiben unangetastet.
	check_eq(GameData.total_waves(), 10, "zehn Originalwellen")
	check_eq(GameData.SPEEDS.size() >= 3, true)
	check_almost_eq(_env().adjustment_contrast, 1.10, 0.001)
	# Ultra-Profil ändert nur Optik, nicht die Ökonomie.
	_game.open_settings()
	_pick(_game.settings_panel, "quality", "ultra")
	_game.settings_panel.press_apply()
	_begin_battle()
	check_eq(_game.economy.resources, 200)
	check_eq(_game.economy.lives, 20)
	check_eq(_game.wave_manager.current_wave, 0)
	check_eq(GameData.total_waves(), 10)
	check_eq(_game.hud.get_wave_value(), "0 / 10")
	# Standard-Spielgeschwindigkeit 3× und Autostart für neue Partien.
	_game.open_settings()
	var panel := _game.settings_panel
	panel.select_tab("gameplay")
	_pick(panel, "default_speed", 3)
	panel.get_switch("auto_start_new").toggle()
	panel.press_apply()
	check_eq(_game.settings.data["gameplay"]["default_speed"], 3)
	_game.start_new_game()
	check_eq(_game.get_speed(), 3, "Neue Partie startet mit 3×")
	check_eq(_game.hud.get_speed(), 3)
	check_almost_eq(Engine.time_scale, 3.0, 0.0001)
	check(_game.is_autostart(), "Autostart für neue Partien")
	check(_game.hud.is_autostart_on())
	check_eq(_game.economy.resources, 200)
	check_eq(_game.economy.lives, 20)
	# Standard 1×: neue Partie startet wieder normal.
	_game.open_settings()
	panel = _game.settings_panel
	panel.select_tab("gameplay")
	_pick(panel, "default_speed", 1)
	panel.get_switch("auto_start_new").toggle()
	panel.press_apply()
	_game.start_new_game()
	check_eq(_game.get_speed(), 1)
	check_almost_eq(Engine.time_scale, 1.0, 0.0001)
	check(not _game.is_autostart())


func _find_hardsurface_material(node: Node) -> ShaderMaterial:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var mats: Array = [mi.material_override]
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				mats.append(mi.mesh.surface_get_material(i))
		for m in mats:
			var sm := m as ShaderMaterial
			if sm != null and sm.shader != null and sm.shader.resource_path.contains("hardsurface"):
				return sm
	for child in node.get_children():
		var found := _find_hardsurface_material(child)
		if found != null:
			return found
	return null


## Leistungsoptionen: "Gegner-Animationen" drosselt nur die Laufpose ferner Gegner (Bewegung
## bleibt gleich, nah an der Kamera volle Animation), "Oberflächenmuster" schaltet das
## Detail des hardsurface-Shaders um; "Hoch" bleibt der bisherige Standard.
func test_performance_options_enemy_anim_and_surface_detail() -> void:
	var next := GameSettings.defaults()
	next["graphics"]["quality"] = "custom"
	next["graphics"]["enemy_anim"] = "minimal"
	next["graphics"]["surface_detail"] = "low"
	_game.settings.apply(next, true)
	_begin_battle()
	check(_game.get_surface_detail_materials_updated() > 0, "Oberflächenmuster wirken auf Szenenmaterialien")
	var mat := _find_hardsurface_material(_game)
	check(mat != null, "Hardsurface-Material in der Szene")
	if mat != null:
		check_almost_eq(float(mat.get_shader_parameter("detail")), 0.0, 0.001, "Niedrig setzt detail = 0")
	var enemy := _game.spawn_enemy("stormtrooper", 1)
	check_eq(enemy.get_anim_lod(), "minimal", "Neue Gegner übernehmen die Animationsstufe")
	# Fern von der Kamera: Laufpose nur jeden 3. Tick, Bewegung bleibt exakt gleich.
	var cam := _game.camera
	cam.global_position = enemy.global_position + Vector3(40.0, 30.0, 40.0)
	var start_progress := enemy.progress
	for i in 6:
		enemy.advance(1.0 / 60.0)
	var far_updates := enemy.get_anim_update_count()
	check_eq(far_updates, 2, "Sparsam: ferne Gegner aktualisieren die Pose nur jeden 3. Tick")
	check_almost_eq(enemy.progress - start_progress, enemy.move_speed * 6.0 / 60.0, 0.001, "Bewegung bleibt unabhängig von der Animationsstufe")
	# Nah an der Kamera: wieder jeder Tick.
	cam.global_position = enemy.global_position + Vector3(0.0, 6.0, 6.0)
	for i in 4:
		enemy.advance(1.0 / 60.0)
	check_eq(enemy.get_anim_update_count() - far_updates, 4, "Nah an der Kamera wird jeder Tick animiert")
	# "Reduziert": jeder 2. Tick in der Ferne.
	cam.global_position = enemy.global_position + Vector3(40.0, 30.0, 40.0)
	enemy.set_anim_lod("reduced")
	var before_reduced := enemy.get_anim_update_count()
	for i in 6:
		enemy.advance(1.0 / 60.0)
	check_eq(enemy.get_anim_update_count() - before_reduced, 3, "Reduziert: ferne Gegner aktualisieren die Pose jeden 2. Tick")
	# Zurück auf Hoch/Voll: Materialien und aktive Gegner werden sofort umgestellt.
	next["graphics"]["enemy_anim"] = "full"
	next["graphics"]["surface_detail"] = "high"
	_game.settings.apply(next, true)
	check_eq(enemy.get_anim_lod(), "full", "Aktive Gegner werden sofort umgestellt")
	if mat != null:
		check_almost_eq(float(mat.get_shader_parameter("detail")), 1.0, 0.001, "Hoch stellt das volle Muster wieder her")
	var before_full := enemy.get_anim_update_count()
	for i in 4:
		enemy.advance(1.0 / 60.0)
	check_eq(enemy.get_anim_update_count() - before_full, 4, "Voll animiert jeden Tick")
	# Profile: Hoch = bisheriges Bild, niedrige Profile sparen.
	check_eq(GameSettings.quality_preset("high")["enemy_anim"], "full")
	check_eq(GameSettings.quality_preset("high")["surface_detail"], "high")
	check_eq(GameSettings.quality_preset("medium")["surface_detail"], "high")
	check_eq(GameSettings.quality_preset("very_low")["enemy_anim"], "minimal")
	check_eq(GameSettings.quality_preset("low")["surface_detail"], "low")
	check_eq(GameSettings.preset_matches(GameSettings.defaults()["graphics"]), "high", "Standard bleibt Profil Hoch")
	# Ungültige Werte werden auf die sicheren Standardwerte bereinigt.
	var broken := GameSettings.defaults()
	broken["graphics"]["enemy_anim"] = "lod"
	broken["graphics"]["surface_detail"] = "ultra"
	var clean := GameSettings.sanitize(broken)
	check_eq(clean["graphics"]["quality"], "high", "Ungültige Leistungswerte setzen das Profil zurück")
	check_eq(clean["graphics"]["enemy_anim"], "full")
	check_eq(clean["graphics"]["surface_detail"], "high")


func test_unused_effects_are_not_offered_as_options() -> void:
	_game.open_settings()
	var panel := _game.settings_panel
	var all_keys: Array = []
	for key in panel._selects.keys():
		all_keys.append(str(key))
	for key in panel._switches.keys():
		all_keys.append(str(key))
	for key in panel._sliders.keys():
		all_keys.append(str(key))
	for forbidden in ["ssr", "volumetric_fog", "volumetric", "dof", "dof_blur", "lod", "motion_blur"]:
		check(not all_keys.has(forbidden), "Nicht verwendeter Effekt %s ist keine Option" % forbidden)
	check(all_keys.has("ssil"), "SSIL ist eine echte Option (Quality-Runde)")
	panel.select_tab("advanced")
	check(has_text(panel, "SSIL"), "SSIL-Option ist beschriftet")
	check(has_text(panel, "SSR") or has_text(panel, "Bildschirmraumreflexionen"), "Hinweis erklärt SSR")
	check(has_text(panel, "volumetrischen Nebel"), "Hinweis erklärt volumetrischen Nebel")
	check(has_text(panel, "Tiefenunschärfe"), "Hinweis erklärt Tiefenunschärfe")
	check(has_text(panel, "LOD"), "Hinweis erklärt fehlendes LOD-System")
	# Jede sichtbare Option ist an ein echtes Steuerelement gebunden.
	check(panel._selects.size() >= 18, "Auswahlfelder vorhanden")
	check(panel._switches.size() >= 12, "Schalter vorhanden")
	check(panel._sliders.size() >= 7, "Regler vorhanden")
	panel.press_cancel()


func _find_shader_material(node: Node, fragment: String) -> ShaderMaterial:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.material_override is ShaderMaterial:
			var sm0 := mi.material_override as ShaderMaterial
			if sm0.shader != null and sm0.shader.resource_path.contains(fragment):
				return sm0
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				var mat := mi.mesh.surface_get_material(i)
				if mat is ShaderMaterial:
					var sm := mat as ShaderMaterial
					if sm.shader != null and sm.shader.resource_path.contains(fragment):
						return sm
	elif node is MultiMeshInstance3D:
		var mmi := node as MultiMeshInstance3D
		if mmi.multimesh != null and mmi.multimesh.mesh != null:
			var mmesh := mmi.multimesh.mesh
			for i in mmesh.get_surface_count():
				var mmat := mmesh.surface_get_material(i)
				if mmat is ShaderMaterial:
					var smm := mmat as ShaderMaterial
					if smm.shader != null and smm.shader.resource_path.contains(fragment):
						return smm
	for child in node.get_children():
		var found := _find_shader_material(child, fragment)
		if found != null:
			return found
	return null


func test_round_ssil_and_health_bar_toggles_live() -> void:
	_begin_battle()
	var env := _env()
	check(not env.ssil_enabled, "SSIL im Standardprofil Hoch aus")
	# SSIL einzeln einschalten.
	_game.open_settings()
	var panel := _game.settings_panel
	_pick(panel, "ssil", "high")
	panel.press_apply()
	check(env.ssil_enabled, "SSIL einzeln einschaltbar")
	check_almost_eq(env.ssil_radius, 5.0, 0.001)
	check_almost_eq(env.ssil_intensity, 1.15, 0.001)
	check_almost_eq(env.ssil_sharpness, 0.98, 0.001)
	check_eq(_game.settings.data["graphics"]["quality"], "custom", "Einzeloption -> Benutzerdefiniert")
	# Stufen wirken auf echte Environment-Werte.
	for level in GameSettings.SSIL_LEVELS:
		_game.open_settings()
		_pick(_game.settings_panel, "ssil", level)
		_game.settings_panel.press_apply()
		check_eq(env.ssil_enabled, level != "off", "SSIL %s" % level)
		if level == "low":
			check_almost_eq(env.ssil_radius, 3.0, 0.001)
			check_almost_eq(env.ssil_intensity, 0.6, 0.001)
		elif level == "medium":
			check_almost_eq(env.ssil_radius, 4.0, 0.001)
			check_almost_eq(env.ssil_intensity, 0.9, 0.001)
		elif level == "high":
			check_almost_eq(env.ssil_radius, 5.0, 0.001)
			check_almost_eq(env.ssil_intensity, 1.15, 0.001)
	_game.open_settings()
	_pick(_game.settings_panel, "ssil", "off")
	_game.settings_panel.press_apply()
	check(not env.ssil_enabled, "SSIL wieder aus")
	# Lebensbalken an/aus wirkt sofort auf aktive und neue Gegner.
	var e := _game.spawn_enemy("stormtrooper", 1)
	e.take_damage(5.0)
	var bar := e.get_node("HealthBar") as Node3D
	check(bar != null)
	check(bar.visible, "Verletzter Gegner zeigt Lebensbalken")
	var e_all := _game.spawn_enemy("stormtrooper", 1)
	check(not (e_all.get_node("HealthBar") as Node3D).visible, "Unverletzter Gegner ohne Balken (Standard)")
	_game.open_settings()
	var bars := _game.settings_panel.get_switch("show_health_bars")
	check(bars.is_pressed())
	bars.toggle()
	_game.settings_panel.press_apply()
	check_eq(_game.settings.data["gameplay"]["show_health_bars"], false)
	check(not e.show_health_bar)
	check(not bar.visible, "Aktiver Gegner: Balken sofort ausgeblendet")
	var e2 := _game.spawn_enemy("stormtrooper", 1)
	check(not e2.show_health_bar, "Neuer Gegner übernimmt die Einstellung")
	e2.take_damage(5.0)
	check(not (e2.get_node("HealthBar") as Node3D).visible)
	# Wieder an: aktive Gegner zeigen ihre Balken erneut.
	_game.open_settings()
	_game.settings_panel.get_switch("show_health_bars").toggle()
	_game.settings_panel.press_apply()
	check(e.show_health_bar and e2.show_health_bar, "Lebensbalken wieder aktiv")
	check(bar.visible, "Verletzter Gegner zeigt Balken wieder")
	check(not (e_all.get_node("HealthBar") as Node3D).visible, "Unverletzter Gegner ohne 'immer an' weiter ohne Balken")
	e.take_damage(1000000.0)
	e2.take_damage(1000000.0)
	e_all.take_damage(1000000.0)


func test_round_terrain_and_ice_surface_detail() -> void:
	_begin_battle()
	var next := GameSettings.defaults()
	next["graphics"]["quality"] = "custom"
	next["graphics"]["surface_detail"] = "low"
	_game.settings.apply(next, false)
	var terrain := _game.map.get_terrain()
	var snow := _find_shader_material(terrain, "hoth_snow")
	check(snow != null, "Schnee-Material des Geländes gefunden")
	if snow != null:
		check_almost_eq(float(snow.get_shader_parameter("detail")), 0.0, 0.001, "Gelände: Niedrig setzt detail = 0")
	var ice := _find_shader_material(terrain, "hoth_ice")
	check(ice != null, "Eis-Material gefunden")
	if ice != null:
		check_almost_eq(float(ice.get_shader_parameter("detail")), 0.0, 0.001, "Eis: Niedrig setzt detail = 0")
	check(_game.get_surface_detail_materials_updated() > 0)
	next["graphics"]["surface_detail"] = "high"
	_game.settings.apply(next, false)
	if snow != null:
		check_almost_eq(float(snow.get_shader_parameter("detail")), 1.0, 0.001, "Gelände: Hoch stellt detail = 1 her")
	if ice != null:
		check_almost_eq(float(ice.get_shader_parameter("detail")), 1.0, 0.001, "Eis: Hoch stellt detail = 1 her")


func test_round_sound_mute_saves_without_window_reset() -> void:
	_begin_battle()
	_game._on_sound_pressed()
	check(_game.settings.is_muted(), "Ton aus")
	var saved: Dictionary = _saved_config().get_value("sound", "values", {})
	check_eq(saved.get("mute", false), true, "Stummschaltung gespeichert")
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")))
	_game._on_sound_pressed()
	check(not _game.settings.is_muted(), "Ton wieder an")
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")))
