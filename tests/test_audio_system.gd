extends TestCase
## Tests des Soundsystems: Audio-Definitionen und -Dateien, feste Stimmenpools,
## Cooldowns, Varianten, Prioritäten, Ducking, Musik-Crossfade, Endlos-Schleifen,
## Umgebungsmischung, UI-Automatik sowie die Verknüpfung der Gameplay-Ereignisse
## (Türme, Waffen, Treffer, Gegner, Boss, Wellen, Sieg/Niederlage, Neustart, Einstellungen).

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_audio_system.cfg"
const AUDIO_CATEGORIES: Array[String] = ["ui", "events", "weapons", "enemies", "ambience", "music"]

var _game: Game = null
var _holder: Node3D = null
var _audio: AudioManager = null


func before_each() -> void:
	_cleanup()


func after_each() -> void:
	_cleanup()


func _cleanup() -> void:
	if _game != null and is_instance_valid(_game):
		root.remove_child(_game)
		_game.free()
	_game = null
	if _holder != null and is_instance_valid(_holder):
		root.remove_child(_holder)
		_holder.free()
	_holder = null
	_audio = null
	Engine.time_scale = 1.0
	Engine.max_fps = 0
	GameSettings.release_actions()
	var cleanup := GameSettings.new()
	cleanup.apply_sound_preview(GameSettings.defaults()["sound"])
	_remove_test_settings()
	OS.set_environment("EB_SETTINGS_PATH", "")


func _remove_test_settings() -> void:
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))


## Echte Wartezeit über Prozessframes (SceneTreeTimer kann im Headless-Skriptmodus
## verfrüht auslösen; Time.get_ticks_msec() ist die verlässliche Uhr).
func _sleep(seconds: float) -> void:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < int(round(seconds * 1000.0)):
		await tree.process_frame


func _make_audio() -> AudioManager:
	GameSettings.ensure_audio_buses()
	_holder = Node3D.new()
	root.add_child(_holder)
	_audio = AudioManager.new()
	_holder.add_child(_audio)
	return _audio


func _make_game() -> Game:
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
	_remove_test_settings()
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)
	return _game


func _begin_battle() -> void:
	_game.start_new_game()
	_game.main_menu.close_instant()


func _first_playing_3d(players: Array) -> AudioStreamPlayer3D:
	for p in players:
		var p3 := p as AudioStreamPlayer3D
		if p3 != null and p3.playing:
			return p3
	return null


func _first_playing_2d(players: Array) -> AudioStreamPlayer:
	for p in players:
		var p2 := p as AudioStreamPlayer
		if p2 != null and p2.playing:
			return p2
	return null


func _amplify_db(bus_index: int) -> float:
	for i in AudioServer.get_bus_effect_count(bus_index):
		var fx := AudioServer.get_bus_effect(bus_index, i)
		if fx is AudioEffectAmplify:
			return (fx as AudioEffectAmplify).volume_db
	return 0.0


func _place(point: Vector2, type: String) -> Tower:
	check(_game.place_tower_at(point, type), "Turm %s bei %s muss baubar sein" % [type, str(point)])
	var towers := _game.get_node("Towers")
	var tower := towers.get_child(towers.get_child_count() - 1) as Tower
	# Automatisches Feuern für deterministische Tests abschalten (reine Audio-Prüfung).
	tower.set_physics_process(false)
	return tower


func _step_attempts(event: String) -> int:
	return _game.audio.get_played_count(event) + _game.audio.get_skipped_count(event)


# =============================================================================
# Definitionen, Dateien, Busse
# =============================================================================

func test_all_audio_files_exist_load_and_are_routed() -> void:
	var defs := AudioDefs.events()
	check(defs.size() >= 45, "Ereignistabelle deckt alle Kategorien ab (%d Ereignisse)" % defs.size())
	var referenced := {}
	for id in defs:
		var def: Dictionary = defs[id]
		var streams: Array = def["streams"]
		check(streams.size() >= 1, "%s hat mindestens eine Datei" % str(id))
		check(AudioDefs.MIX_BUSES.has(str(def["bus"])), "%s nutzt einen gültigen Bus (%s)" % [str(id), str(def["bus"])])
		check(int(def["priority"]) >= 1 and int(def["priority"]) <= 10, "%s hat Priorität 1–10" % str(id))
		check(int(def["max_instances"]) >= 1, "%s begrenzt gleichzeitige Stimmen" % str(id))
		for path in streams:
			var key := str(path)
			referenced[key] = true
			check(ResourceLoader.exists(key), "Datei existiert: %s" % key)
			var res: Resource = load(key)
			check(res is AudioStream, "Datei lädt als AudioStream: %s" % key)
			if res is AudioStream:
				check((res as AudioStream).get_length() > 0.04, "Stream hat Spielzeit: %s" % key)
	for event_id in AudioDefs.loops():
		var ldef: Dictionary = AudioDefs.loops()[event_id]
		referenced[str(ldef["stream"])] = true
		check(ResourceLoader.exists(str(ldef["stream"])), "Loop-Datei existiert: %s" % str(ldef["stream"]))
		check(AudioDefs.MIX_BUSES.has(str(ldef["bus"])), "Loop %s nutzt gültigen Bus" % str(event_id))
	for state in AudioDefs.music():
		var mdef: Dictionary = AudioDefs.music()[state]
		referenced[str(mdef["stream"])] = true
		check(ResourceLoader.exists(str(mdef["stream"])), "Musikdatei existiert: %s" % str(mdef["stream"]))
	for layer in AudioDefs.ambience_layers():
		var adef: Dictionary = AudioDefs.ambience_layers()[layer]
		referenced[str(adef["stream"])] = true
		check(ResourceLoader.exists(str(adef["stream"])), "Umgebungsdatei existiert: %s" % str(adef["stream"]))
	for emitter in AudioDefs.ambience_emitters():
		var edef: Dictionary = AudioDefs.ambience_emitters()[emitter]
		referenced[str(edef["stream"])] = true
		check(ResourceLoader.exists(str(edef["stream"])), "Emitter-Datei existiert: %s" % str(edef["stream"]))
	# Jede WAV-Datei auf der Platte ist im Soundsystem registriert (keine Waisen, keine Lücken).
	var on_disk := {}
	for cat in AUDIO_CATEGORIES:
		var dir := DirAccess.open("res://assets/audio/" + cat)
		check_not_null(dir, "Ordner assets/audio/%s fehlt" % cat)
		if dir != null:
			for file_name in dir.get_files():
				if file_name.ends_with(".wav"):
					on_disk["res://assets/audio/%s/%s" % [cat, file_name]] = true
	check_eq(on_disk.size(), 109, "109 prozedural erzeugte WAV-Dateien")
	check_eq(referenced.size(), 109, "alle 109 Dateien sind registriert")
	for key in referenced:
		check(on_disk.has(key), "registrierte Datei fehlt auf der Platte: %s" % str(key))


func test_audio_manager_pools_and_buses() -> void:
	var audio := _make_audio()
	check_eq(AudioManager.instance, audio)
	check_eq(audio.get_ui_players().size(), 6, "fester UI-Pool")
	check_eq(audio.get_world_players().size(), 24, "fester 3D-Pool")
	check_eq(audio.get_loop_players().size(), 8, "fester Loop-Pool")
	check_eq(audio._music_players.size(), 2, "zwei Musikstimmen für Crossfade")
	check_eq(audio.get_child_count(), 48, "feste, kleine Knotenzahl (6 UI + 24 Welt + 8 Loop + 2 Musik + 5 Umgebung + 3 Emitter)")
	check_eq(audio.get_active_voice_count(), 0)
	check_eq(audio.get_music_state(), "")
	check_eq(audio.get_loop_count(), 0)
	for bus_name in GameSettings.AUDIO_BUSES:
		var idx := AudioServer.get_bus_index(bus_name)
		check(idx >= 0, "Bus %s wird angelegt" % bus_name)
		if idx >= 0:
			check_eq(AudioServer.get_bus_send(idx), "Master", "Bus %s sendet an Master" % bus_name)
	var master := AudioServer.get_bus_index("Master")
	var has_limiter := false
	for i in AudioServer.get_bus_effect_count(master):
		if AudioServer.get_bus_effect(master, i).get_class().find("Limiter") >= 0:
			has_limiter = true
	check(has_limiter, "Master trägt einen Begrenzer gegen Übersteuerung")
	check_eq(audio._duck_effects.size(), 2)
	check_not_null(audio._duck_effects[0])
	check_not_null(audio._duck_effects[1])


# =============================================================================
# Wiedergabe, Cooldown, Varianten, Prioritäten, Ducking
# =============================================================================

func test_play_routes_to_bus_position_and_cooldown() -> void:
	var audio := _make_audio()
	check(audio.play("blaster_shot", Vector3(1.0, 2.0, 3.0)), "räumlicher Schuss startet")
	var p := _first_playing_3d(audio.get_world_players())
	check_not_null(p)
	if p != null:
		check_eq(p.bus, "Weapons")
		check(p.global_position.distance_to(Vector3(1.0, 2.0, 3.0)) < 0.01, "3D-Quelle sitzt an der Mündung")
		check_almost_eq(p.volume_db, -6.0, 0.01)
		check(p.unit_size > 0.0 and p.max_distance > p.unit_size, "Entfernungsabfall konfiguriert")
		check_eq(p.attenuation_model, AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE)
	check_eq(audio.get_played_count("blaster_shot"), 1)
	check(not audio.play("blaster_shot", Vector3(2.0, 2.0, 2.0)), "Cooldown verhindert Dauerfeuer-Geknister")
	check_eq(audio.get_skipped_count("blaster_shot"), 1)
	check(audio.play("ui_click"), "UI-Klick startet")
	var up := _first_playing_2d(audio.get_ui_players())
	check_not_null(up)
	if up != null:
		check_eq(up.bus, "UI")
	check(not audio.play("gibt_es_nicht"), "unbekanntes Ereignis wird ignoriert")
	check_eq(audio.get_active_voice_count(), 2)
	# Ohne Position läuft auch ein räumlich definiertes Ereignis 2D (z. B. Stinger).
	check(audio.play("step_snow"), "Ereignis ohne Position nutzt den 2D-Pool")
	check_eq(audio.get_world_players().filter(func(n: Variant) -> bool: return (n as AudioStreamPlayer3D).playing).size(), 1)


func test_random_variants_never_repeat_directly() -> void:
	var audio := _make_audio()
	var def: Dictionary = AudioDefs.events()["step_snow"]
	var prev := -1
	for i in 24:
		var stream := audio._pick_stream("step_snow", def)
		check_not_null(stream)
		var cur := int(audio._last_variant["step_snow"])
		check(cur >= 0 and cur < 4)
		check(cur != prev, "Zufallsvariante wiederholt sich nicht direkt")
		prev = cur
	# Einzeldatei-Ereignisse liefern immer dieselbe Variante.
	var def_ui: Dictionary = AudioDefs.events()["ui_click"]
	check_not_null(audio._pick_stream("ui_click", def_ui))
	check_eq(int(audio._last_variant["ui_click"]), 0)


func test_delayed_sound_and_ducking_curve() -> void:
	var audio := _make_audio()
	check(audio.play_delayed("ui_test", null, 90))
	check_eq(audio.get_delayed_count(), 1)
	check_eq(audio.get_played_count("ui_test"), 0)
	await _sleep(0.16)
	check_eq(audio.get_delayed_count(), 0, "verzögerter Sound wurde abgespielt")
	check_eq(audio.get_played_count("ui_test"), 1)
	var music_bus := AudioServer.get_bus_index("Music")
	var amb_bus := AudioServer.get_bus_index("Ambience")
	var music_base := AudioServer.get_bus_volume_db(music_bus)
	var amb_base := AudioServer.get_bus_volume_db(amb_bus)
	check_almost_eq(_amplify_db(music_bus), 0.0, 0.001)
	audio.duck(-6.0, 0.35)
	check(audio.is_ducked())
	await _sleep(0.2)
	check(audio.is_ducked(), "Ducking hält für die angeforderte Dauer")
	check(audio.get_duck_db() < -5.5, "Ducking erreicht den Zielwert")
	check(_amplify_db(music_bus) < -5.5, "Musik wird abgesenkt")
	check(_amplify_db(amb_bus) < -3.0 and _amplify_db(amb_bus) > -3.6, "Umgebung wird schwächer abgesenkt")
	check_almost_eq(AudioServer.get_bus_volume_db(music_bus), music_base, 0.01, "Reglerwert des Musik-Busses bleibt unverändert")
	check_almost_eq(AudioServer.get_bus_volume_db(amb_bus), amb_base, 0.01)
	await _sleep(0.8)
	check(not audio.is_ducked(), "Ducking endet von selbst")
	check_almost_eq(audio.get_duck_db(), 0.0, 0.001)
	check_almost_eq(_amplify_db(music_bus), 0.0, 0.001, "Musik kehrt auf Normalpegel zurück")
	check_almost_eq(_amplify_db(amb_bus), 0.0, 0.001)
	# Ein Ereignis mit Ducking (Boss erscheint) löst das Ducking automatisch aus.
	audio.play("event_boss_appear")
	check(audio.is_ducked(), "wichtiges Ereignis duckt Musik und Umgebung")


func test_priority_protection_and_instance_limits() -> void:
	var audio := _make_audio()
	for i in 6:
		check(audio.play("step_snow", Vector3(float(i), 0.0, 0.0), {"ignore_cooldown": true}))
	check_eq(audio.get_played_count("step_snow"), 6)
	check(audio.get_active_event_count("step_snow") <= 4, "max_instances begrenzt gleiche Ereignisse")
	check_eq(audio.total_stolen, 2, "älteste gleiche Stimmen weichen")
	var busy := 0
	for p in audio.get_world_players():
		if (p as AudioStreamPlayer3D).playing:
			busy += 1
	check_eq(busy, 4)
	# Welt-Pool mit 24 unterschiedlichen räumlichen Ereignissen hoher Priorität füllen.
	var defs := AudioDefs.events()
	var fill_events: Array[String] = []
	for id in defs:
		var d: Dictionary = defs[id]
		if bool(d["spatial"]) and int(d["priority"]) >= 5:
			fill_events.append(str(id))
	fill_events.sort_custom(func(a: String, b: String) -> bool: return int(defs[a]["priority"]) > int(defs[b]["priority"]))
	check(fill_events.size() >= 24, "genug räumliche Ereignisse für den Pooltest (%d)" % fill_events.size())
	for p in audio.get_world_players():
		(p as AudioStreamPlayer3D).stop()
	for p in audio.get_ui_players():
		(p as AudioStreamPlayer).stop()
	audio.reset_stats()
	for i in 24:
		check(audio.play(fill_events[i], Vector3(float(i), 0.0, 0.0), {"ignore_cooldown": true}), "Füllereignis %s" % fill_events[i])
	check_eq(audio.get_active_voice_count(), 24, "alle 24 Weltstimmen belegt")
	var played_before := audio.get_played_count("step_snow")
	check(not audio.play("step_snow", Vector3(5.0, 0.0, 0.0), {"ignore_cooldown": true}), "niedrige Priorität verdrängt keinen laufenden Sound")
	check_eq(audio.get_played_count("step_snow"), played_before)
	check_eq(audio.total_stolen, 0)
	var arty_before := audio.get_active_event_count("explosion_artillery")
	check(audio.play("explosion_artillery", Vector3(5.0, 0.0, 0.0), {"ignore_cooldown": true}), "hohe Priorität verdrängt eine niedrigere")
	check_eq(audio.total_stolen, 1)
	check_eq(audio.get_active_event_count("explosion_artillery"), arty_before + 1)
	# Priorität 9 verdrängt niedrigere Stimmen, lässt die Priorität-10-Stimme aber unangetastet.
	var stolen_before_high := audio.total_stolen
	check(audio.play("step_atat", Vector3(1.0, 0.0, 0.0), {"ignore_cooldown": true}), "Priorität 9 verdrängt niedrigere Stimmen")
	check_eq(audio.total_stolen, stolen_before_high + 1)
	check_eq(audio.get_active_event_count("explosion_artillery"), arty_before + 1, "Priorität-10-Stimme bleibt unangetastet")


# =============================================================================
# Musik
# =============================================================================

func test_music_crossfade_loops_and_oneshots() -> void:
	var audio := _make_audio()
	check(audio.play_music("menu"), "Menümusik startet")
	check_eq(audio.get_music_state(), "menu")
	check(audio.is_music_playing("menu"))
	check(not audio.play_music("menu"), "laufender Zustand startet nicht neu")
	check(not audio.play_music("gibt_es_nicht"))
	var first := audio.get_music_player()
	check_not_null(first)
	if first != null:
		check_eq(first.bus, "Music")
		check(first.playing)
		check_almost_eq(first.volume_db, -80.0, 1.0, "Crossfade beginnt leise")
		var menu_stream := first.stream as AudioStreamWAV
		check_not_null(menu_stream, "Menümusik ist eine WAV-Datei")
		if menu_stream != null:
			check_eq(menu_stream.loop_mode, AudioStreamWAV.LOOP_FORWARD, "Menümusik ist loopfähig")
			check(menu_stream.loop_end > 0)
	await _sleep(0.25)
	if first != null:
		check(first.volume_db > -24.0 and first.volume_db < -3.0, "Einblendung steigt gleichmäßig (%f dB)" % first.volume_db)
	# Wechsel Menü → Kampf mit kurzem Crossfade: beide Stimmen laufen kurz parallel.
	check(audio.play_music("combat", 250))
	check_eq(audio.get_music_state(), "combat")
	var second := audio.get_music_player()
	check_not_null(second)
	check(second != first, "zweite Musikstimme übernimmt")
	if second != null and first != null:
		check(second.playing and first.playing, "Crossfade läuft parallel")
		var combat_stream := second.stream as AudioStreamWAV
		check_not_null(combat_stream)
		if combat_stream != null:
			check_eq(combat_stream.loop_mode, AudioStreamWAV.LOOP_FORWARD, "Kampfmusik ist loopfähig")
		await _sleep(0.42)
		check(not first.playing, "alte Stimme stoppt nach dem Crossfade")
		check(second.playing)
		check_almost_eq(second.volume_db, -1.5, 0.15, "Kampfmusik erreicht ihren Zielpegel")
	# Bosswechsel: schnellerer Crossfade, anderer Zustand.
	check(audio.play_music("boss"))
	check_eq(audio.get_music_state(), "boss")
	await _sleep(1.1)
	check(audio.is_music_playing("boss"))
	if second != null:
		check(not second.playing, "Kampfstimme ist nach dem Boss-Crossfade aus")
	# Sieg: einmalige Fanfare ohne Loop.
	check(audio.play_music("victory", 120))
	check_eq(audio.get_music_state(), "victory")
	var victory_stream := audio.get_music_player().stream as AudioStreamWAV
	check_not_null(victory_stream)
	if victory_stream != null:
		check_eq(victory_stream.loop_mode, AudioStreamWAV.LOOP_DISABLED, "Siegesmusik ist kein Loop")
	await _sleep(0.2)
	audio.stop_music(120)
	check_eq(audio.get_music_state(), "")
	check_null(audio.get_music_player())
	await _sleep(0.3)
	for p in audio._music_players:
		check(not (p as AudioStreamPlayer).playing, "nach stop_music läuft keine Stimme mehr")


# =============================================================================
# Endlos-Schleifen
# =============================================================================

func test_loop_pool_acquire_update_release() -> void:
	var audio := _make_audio()
	for i in 8:
		var ev := "sabre_hum_ahsoka" if i < 4 else "enemy_motor_atst"
		check(audio.acquire_loop("k%d" % i, ev, Vector3(float(i), 0.0, 0.0)), "Loop %d startet" % i)
	check_eq(audio.get_loop_count(), 8)
	check(not audio.acquire_loop("k8", "sabre_hum_ahsoka", Vector3.ZERO), "Loop-Pool ist auf 8 Stimmen begrenzt")
	check_eq(audio.get_skipped_count("sabre_hum_ahsoka"), 1)
	check(audio.has_loop("k0"))
	check_eq(audio.get_loop_event("k0"), "sabre_hum_ahsoka")
	var p0 := audio.get_loop_players()[0] as AudioStreamPlayer3D
	check_not_null(p0)
	if p0 != null:
		check(p0.playing)
		check_eq(p0.bus, "Units")
		check_almost_eq(p0.volume_db, -15.0, 0.01)
		var hum := p0.stream as AudioStreamWAV
		check_not_null(hum)
		if hum != null:
			check_eq(hum.loop_mode, AudioStreamWAV.LOOP_FORWARD, "Lichtschwert-Brummen ist eine nahtlose Schleife")
		audio.update_loop("k0", Vector3(9.0, 1.0, 2.0), 1.2, -3.0)
		check(p0.global_position.distance_to(Vector3(9.0, 1.0, 2.0)) < 0.01, "Loop folgt der Position")
		check_almost_eq(p0.pitch_scale, 1.2, 0.001)
		check_almost_eq(p0.volume_db, -18.0, 0.01)
		check(audio.acquire_loop("k0", "sabre_hum_ahsoka", Vector3(10.0, 0.0, 0.0)), "vorhandener Schlüssel belegt keine neue Stimme")
		check_eq(audio.get_loop_count(), 8)
		audio.release_loop("k0")
		check(not audio.has_loop("k0"))
		check(not p0.playing, "Freigabe stoppt die Quelle")
		check_eq(audio.get_loop_count(), 7)
	check(audio.acquire_loop("k0", "enemy_motor_atst", Vector3.ZERO))
	audio.release_loops_with_prefix("k")
	check_eq(audio.get_loop_count(), 0, "Präfix-Freigabe räumt alle Schlüssel auf")
	check(audio.acquire_loop("tower_1", "sabre_hum_anakin", Vector3.ONE))
	check(audio.acquire_loop("enemy_1", "enemy_motor_atat", Vector3(1.0, 0.0, 1.0)))
	audio.release_loops_with_prefix("tower_")
	check_eq(audio.get_loop_count(), 1)
	check(audio.has_loop("enemy_1"))
	audio.release_all_loops()
	check_eq(audio.get_loop_count(), 0)
	for p in audio.get_loop_players():
		check(not (p as AudioStreamPlayer3D).playing)


# =============================================================================
# Umgebung
# =============================================================================

func test_ambience_states_snow_and_camera() -> void:
	var audio := _make_audio()
	audio.set_ambience_state("menu")
	check_eq(audio.get_ambience_state(), "menu")
	check_almost_eq(audio.get_ambience_target("space"), 1.0, 0.001)
	check_almost_eq(audio.get_ambience_target("wind_calm"), 0.0, 0.001)
	await _sleep(0.9)
	check(audio.get_ambience_level("space") > 0.6, "Weltraum-Bett blendet im Menü ein")
	check_almost_eq(audio.get_ambience_level("wind_calm"), 0.0, 0.001)
	audio.set_ambience_state("gameplay")
	check_eq(audio.get_ambience_state(), "gameplay")
	check_almost_eq(audio.get_ambience_target("wind_calm"), 1.0, 0.001)
	check_almost_eq(audio.get_ambience_target("space"), 0.0, 0.001)
	audio.set_snow_level("high")
	var high_target := audio.get_ambience_target("blizzard")
	audio.set_snow_level("off")
	var off_target := audio.get_ambience_target("blizzard")
	check(high_target > off_target * 3.0, "Schneesturm folgt der Schneefall-Einstellung")
	audio.set_snow_level("normal")
	audio.update_camera(Vector3(0.0, 12.0, 26.0))
	var near_target := audio.get_ambience_target("wind_gust")
	audio.update_camera(Vector3(0.0, 46.0, 42.0))
	var far_target := audio.get_ambience_target("wind_gust")
	check(far_target > near_target + 0.05, "Windböen nehmen mit Kameraposition/Entfernung zu")
	var emitters_playing := 0
	for ep in audio._amb_emitters.values():
		if (ep as AudioStreamPlayer3D).playing:
			emitters_playing += 1
	check_eq(emitters_playing, 3, "Generator, Radar und fernes Schiff laufen im Gameplay")
	await _sleep(0.3)
	check(audio.get_ambience_level("wind_calm") > 0.05, "Wind setzt im Gameplay ein")
	check(audio.get_ambience_level("wind_gust") > 0.0)
	check(audio.play("amb_ice_creak", Vector3(1.0, 0.3, 1.0)), "Eis-Knacken ist als räumliches Ereignis spielbar")
	check_eq(audio.get_played_count("amb_ice_creak"), 1)
	audio.set_ambience_state("menu")
	emitters_playing = 0
	for ep in audio._amb_emitters.values():
		if (ep as AudioStreamPlayer3D).playing:
			emitters_playing += 1
	check_eq(emitters_playing, 0, "Emitter enden außerhalb des Gameplays")
	audio.set_ambience_state("off")
	check_almost_eq(audio.get_ambience_target("space"), 0.0, 0.001)
	check_almost_eq(audio.get_ambience_target("deep"), 0.0, 0.001)
	check_almost_eq(audio.get_ambience_target("wind_calm"), 0.0, 0.001)


# =============================================================================
# UI-Automatik
# =============================================================================

func test_ui_hooks_play_hover_click_slider_dropdown_toggle() -> void:
	var audio := _make_audio()
	var box := VBoxContainer.new()
	_holder.add_child(box)
	var btn := Button.new()
	btn.text = "Test"
	box.add_child(btn)
	btn.mouse_entered.emit()
	check_eq(audio.get_played_count("ui_hover"), 1)
	btn.pressed.emit()
	check_eq(audio.get_played_count("ui_click"), 1)
	var slider := HSlider.new()
	box.add_child(slider)
	slider.value = 5.0
	check_eq(audio.get_played_count("ui_slider"), 1)
	var select := OptionButton.new()
	select.add_item("A")
	box.add_child(select)
	select.get_popup().about_to_popup.emit()
	check_eq(audio.get_played_count("ui_dropdown"), 1)
	var sw := SwitchButton.new()
	box.add_child(sw)
	sw.mouse_entered.emit()
	sw.toggle()
	check_eq(audio.get_played_count("ui_toggle"), 1)
	check_eq(audio.get_played_count("ui_hover"), 1)
	var disabled_btn := Button.new()
	disabled_btn.disabled = true
	box.add_child(disabled_btn)
	disabled_btn.mouse_entered.emit()
	check_eq(audio.get_played_count("ui_hover"), 1, "deaktivierte Buttons bleiben still")
	# Vom Manager erzeugte Pools bleiben dabei in fester Größe.
	check_eq(audio.get_ui_players().size(), 6)


# =============================================================================
# Integration mit dem Spiel
# =============================================================================

func test_game_menu_campaign_battle_music_and_ambience() -> void:
	_make_game()
	var audio := _game.audio
	check_not_null(audio, "Game erzeugt den AudioManager")
	if audio == null:
		return
	check_eq(AudioManager.instance, audio)
	check_eq(audio.get_music_state(), "menu")
	check(audio.is_music_playing("menu"))
	check_eq(audio.get_ambience_state(), "menu")
	check_almost_eq(audio.get_ambience_target("space"), 1.0, 0.001)
	_game._open_campaign()
	check_eq(audio.get_music_state(), "campaign")
	check_eq(audio.get_played_count("ui_open"), 1)
	_game._on_campaign_back()
	check_eq(audio.get_music_state(), "menu")
	check_eq(audio.get_played_count("ui_back"), 1)
	_game.start_new_game()
	_game.main_menu.close_instant()
	check_eq(audio.get_music_state(), "calm", "ruhige Gameplay-Musik vor der ersten Welle")
	check_eq(audio.get_ambience_state(), "gameplay")
	check_eq(audio.get_played_count("ui_start"), 1)
	check_almost_eq(audio.get_ambience_target("wind_calm"), 1.0, 0.001)
	var emitters := 0
	for ep in audio._amb_emitters.values():
		if (ep as AudioStreamPlayer3D).playing:
			emitters += 1
	check_eq(emitters, 3)
	check(_game.start_wave(), "Welle 1 startet")
	check_eq(audio.get_played_count("event_wave_start"), 1)
	check_eq(audio.get_music_state(), "combat", "Kampfmusik bei laufender Welle")


func test_game_tower_build_skill_sell_and_error_sounds() -> void:
	_make_game()
	_begin_battle()
	var audio := _game.audio
	check_not_null(audio)
	if audio == null:
		return
	_game.economy.earn(3000)
	check_eq(audio.get_played_count("ui_credits_gain") >= 1, true, "Credits erhalten spielt einen leisen Ton")
	var tower := _place(Vector2(-15.0, 2.0), "ahsoka")
	check_eq(audio.get_played_count("event_build_tower"), 1)
	check_eq(audio.get_played_count("sabre_ignite_ahsoka"), 1, "Lichtschwert zündet beim Bau")
	check_eq(audio.get_played_count("ui_credits_spend") >= 1, true, "Credits ausgeben spielt einen Ton")
	check_eq(audio.get_loop_count(), 1)
	var key := "tower_%d" % tower.get_instance_id()
	check(audio.has_loop(key))
	check_eq(audio.get_loop_event(key), "sabre_hum_ahsoka")
	_game.set_selected_tower(tower)
	check_eq(audio.get_played_count("ui_select"), 1, "Turm auswählen")
	# Kein Upgrade-Knopf mehr: Der Lichtschwertwurf kommt aus dem Skill Tree.
	tower.add_xp(60.0)
	check(_game.open_skill_tree(tower), "Skill Tree öffnet sich")
	_game.get_skill_tree_panel().unlock_requested.emit("ahsoka_b1")
	check(tower.get_progress().has_skill("ahsoka_b1"), "Lichtschwertwurf als Skill freigeschaltet")
	check_eq(audio.get_played_count("ui_open"), 1, "Skill Tree öffnet mit Ton")
	check_eq(audio.get_played_count("ui_confirm"), 1, "Skill-Freischaltung spielt Bestätigungston")
	_game.close_skill_tree()
	check_eq(audio.get_played_count("ui_close"), 1, "Skill Tree schließt mit Ton")
	check_eq(audio.get_played_count("event_tower_upgrade"), 0, "altes Upgrade-Ereignis wird nicht mehr ausgelöst")
	check_eq(_step_attempts("sabre_ignite_ahsoka"), 1, "kein erneutes Zünden durch den Skill")
	check_eq(audio.get_loop_count(), 1, "Brummen läuft nach dem Skill weiter")
	_game._on_sell_pressed()
	check_eq(audio.get_played_count("event_tower_sell"), 1)
	check_eq(audio.get_played_count("sabre_retract_ahsoka"), 1, "Lichtschwert deaktiviert beim Verkauf")
	check_eq(audio.get_loop_count(), 0, "Brummen endet beim Verkauf")
	# Ungültiger Bauplatz (Echo Base): Fehlerton.
	check(not _game.place_tower_at(Vector2(16.0, 3.0), "clone_trooper"))
	check_eq(audio.get_played_count("ui_error"), 1, "Fehlermeldung bei ungültigem Bauplatz")
	# Klon-Soldat: Bau-Sound, aber kein Lichtschwert-Brummen.
	var clone := _place(Vector2(-15.5, -1.75), "clone_trooper")
	check_eq(clone.get_type(), "clone_trooper")
	check_eq(_step_attempts("event_build_tower"), 2, "Bau-Sound wird auch beim zweiten Turm ausgelöst (Cooldown nur bei Sofort-Wiederholung)")
	check_eq(audio.get_loop_count(), 0)
	# Anakin: eigenes Brummen.
	var anakin := _place(Vector2(-4.0, -3.0), "anakin")
	check_eq(anakin.get_type(), "anakin")
	check_eq(audio.get_loop_event("tower_%d" % anakin.get_instance_id()), "sabre_hum_anakin")
	check_eq(audio.get_played_count("sabre_ignite_anakin"), 1)


func test_game_weapon_and_hit_sound_hooks() -> void:
	_make_game()
	_begin_battle()
	var audio := _game.audio
	check_not_null(audio)
	if audio == null:
		return
	_game.economy.earn(3000)
	var origin := Vector3(-10.0, 1.2, 0.0)
	var target := _game.spawn_enemy("stormtrooper", 1)
	# Klon-Soldat: Blaster
	var trooper_tower := _place(Vector2(-15.0, 2.0), "clone_trooper")
	_game._on_tower_fired(origin, target, 5.0, trooper_tower)
	check_eq(audio.get_played_count("blaster_shot"), 1, "Blasterschuss klingt beim Schuss")
	check_eq(audio.get_played_count("ion_shot"), 0)
	var p_blaster := _game.projectile_pool.fire_typed(origin, target, 5.0, {"kind": "blaster", "level": 1, "tower": trooper_tower, "speed": 300.0})
	check_not_null(p_blaster)
	if p_blaster != null:
		_game._on_projectile_hit(p_blaster, target, 5.0)
	check_eq(audio.get_played_count("hit_blaster_trooper"), 1, "Blastertreffer auf Sturmtruppler")
	# Schwerer Klon: Ionenschuss + schwere Entladung
	var heavy_tower := _place(Vector2(-15.5, -1.75), "clone_heavy")
	_game._on_tower_fired(origin, target, 5.0, heavy_tower)
	check_eq(audio.get_played_count("ion_shot"), 1, "Ionenschuss")
	check_eq(audio.get_played_count("blaster_heavy_shot"), 1, "schwere Entladung als zweite Klangschicht")
	var p_ion := _game.projectile_pool.fire_typed(origin, target, 5.0, {"kind": "ion", "level": 1, "tower": heavy_tower, "speed": 300.0, "ion_bonus": 0.5, "slow": 0.5, "slow_duration": 1.0})
	check_not_null(p_ion)
	if p_ion != null:
		_game._on_projectile_hit(p_ion, target, 5.0)
	check_eq(audio.get_played_count("hit_ion"), 1, "Ionentladung beim Treffer")
	# Treffer auf Walkern
	var walker := _game.spawn_enemy("atSt", 1)
	var p_atst := _game.projectile_pool.fire_typed(origin, walker, 5.0, {"kind": "blaster", "level": 1, "tower": trooper_tower, "speed": 300.0})
	check_not_null(p_atst)
	if p_atst != null:
		_game._on_projectile_hit(p_atst, walker, 5.0)
	check_eq(audio.get_played_count("hit_blaster_atst"), 1, "Treffer auf AT-ST")
	var boss := _game.spawn_enemy("atAt", 1)
	var p_atat := _game.projectile_pool.fire_typed(origin, boss, 5.0, {"kind": "blaster", "level": 1, "tower": trooper_tower, "speed": 300.0})
	check_not_null(p_atat)
	if p_atat != null:
		_game._on_projectile_hit(p_atat, boss, 5.0)
	check_eq(audio.get_played_count("hit_blaster_atat"), 1, "Treffer auf AT-AT")
	# Explosionen: Lichtschwertwurf und Artillerie-Einschlag
	var jedi_tower := _place(Vector2(-4.0, -3.0), "ahsoka")
	var p_sabre := _game.projectile_pool.fire_typed(origin, target, 20.0, {"kind": "sabre", "level": 2, "tower": jedi_tower, "speed": 300.0, "splash": 2.0, "armor_pierce": 0.6, "sabre_color": Color(0.72, 1.0, 0.4), "land_pos": Vector3(2.0, 0.0, 2.0), "travel_time": 0.3})
	check_not_null(p_sabre)
	if p_sabre != null:
		_game._on_projectile_exploded(p_sabre, Vector3(2.0, 0.0, 2.0))
	check_eq(audio.get_played_count("explosion_sabre"), 1, "Lichtschwert-Einschlag")
	var p_art := _game.projectile_pool.fire_typed(origin, target, 10.0, {"kind": "blaster", "level": 1, "tower": trooper_tower, "speed": 300.0})
	check_not_null(p_art)
	if p_art != null:
		_game._on_projectile_exploded(p_art, Vector3(4.0, 0.0, 4.0))
	check_eq(audio.get_played_count("explosion_artillery"), 1, "schwerer Artillerie-Einschlag")


func test_game_jedi_swings_throws_and_footsteps_are_synced() -> void:
	_make_game()
	_begin_battle()
	var audio := _game.audio
	check_not_null(audio)
	if audio == null:
		return
	_game.economy.earn(3000)
	# Boss als robustes Ziel für die Nahkampfprüfung (überlebt alle Hiebe).
	var boss := _game.spawn_enemy("atAt", 1)
	var ahsoka_tower := _place(Vector2(-15.0, 2.0), "ahsoka")
	ahsoka_tower.position = boss.global_position + Vector3(1.2, 0.0, 0.0)
	_game._on_tower_fired(Vector3.ZERO, boss, 1.0, ahsoka_tower)
	check_eq(audio.get_played_count("sabre_swing_ahsoka"), 1, "Ahsokas Hieb klingt mit dem Schlag")
	check_eq(audio.get_played_count("hit_sabre"), 1, "Treffer klingt beim Aufprall")
	# Anakin: Hieb setzt zeitversetzt ein (80 ms), nicht sofort.
	var anakin_tower := _place(Vector2(-15.5, -1.75), "anakin")
	anakin_tower.position = boss.global_position + Vector3(-1.2, 0.0, 0.0)
	_game._on_tower_fired(Vector3.ZERO, boss, 1.0, anakin_tower)
	check_eq(_step_attempts("hit_sabre"), 2, "auch Anakins Treffer klingt (Cooldown nur bei Sofort-Wiederholung)")
	check_eq(audio.get_played_count("sabre_swing_anakin"), 0)
	check(audio.get_delayed_count() >= 1, "Anakins Hieb ist eingeplant")
	# Ahsoka wirft aus der Distanz, sobald der Skill Lichtschwertwurf freigeschaltet ist.
	var ahsoka2 := _place(Vector2(-4.0, -3.0), "ahsoka")
	ahsoka2.add_xp(60.0)
	check(ahsoka2.unlock_skill("ahsoka_b1"), "Lichtschwertwurf freischalten")
	ahsoka2.position = boss.global_position + Vector3(6.0, 0.0, 0.0)
	_game._on_tower_fired(Vector3.ZERO, boss, 1.0, ahsoka2)
	check_eq(audio.get_played_count("sabre_throw_ahsoka"), 1, "Lichtschwertwurf über den Skill Tree")
	# Schritte: Sturmtruppler (4 Varianten), AT-ST, AT-AT – an Fußkontakte gekoppelt.
	var trooper := _game.spawn_enemy("stormtrooper", 1)
	var before_snow := _step_attempts("step_snow")
	for i in 20:
		trooper.advance(0.05)
	check_eq(_step_attempts("step_snow") - before_snow, 3, "Sturmtruppler: 3 Fußkontakte in 1 s Gangphase")
	check(audio.get_played_count("step_snow") >= 1, "Schritt im Schnee wird hörbar")
	check_eq(audio.get_world_players().filter(func(n: Variant) -> bool: return (n as AudioStreamPlayer3D).playing and (n as AudioStreamPlayer3D).bus == "Enemies").size() >= 1, true)
	var atst := _game.spawn_enemy("atSt", 1)
	var atst_key := "enemy_%d" % atst.get_instance_id()
	check(audio.has_loop(atst_key), "AT-ST erhält Motor-Schleife")
	check_eq(audio.get_loop_event(atst_key), "enemy_motor_atst")
	var before_atst := _step_attempts("step_atst")
	for i in 20:
		atst.advance(0.05)
	check_eq(_step_attempts("step_atst") - before_atst, 2, "AT-ST: 2 schwere Schritte in 1 s")
	check(audio.get_played_count("step_atst") >= 1)
	var atat := _game.spawn_enemy("atAt", 1)
	var atat_key := "enemy_%d" % atat.get_instance_id()
	check(audio.has_loop(atat_key))
	check_eq(audio.get_loop_event(atat_key), "enemy_motor_atat")
	var before_atat := _step_attempts("step_atat")
	for i in 40:
		atat.advance(0.05)
	check_eq(_step_attempts("step_atat") - before_atat, 2, "AT-AT: 2 sehr schwere Schritte in 2 s")
	check(audio.get_played_count("step_atat") >= 1)
	await _sleep(0.22)
	check_eq(audio.get_played_count("sabre_swing_anakin"), 1, "Anakins Hieb wurde nach 80 ms nachgeholt")


func test_game_enemy_death_breach_and_boss_events() -> void:
	_make_game()
	_begin_battle()
	var audio := _game.audio
	check_not_null(audio)
	if audio == null:
		return
	# Sturmtruppler: Explosion sofort, Todessound leicht versetzt.
	var trooper := _game.spawn_enemy("stormtrooper", 1)
	trooper.take_damage(100000.0)
	check_eq(audio.get_played_count("explosion_trooper"), 1, "Explosion beim Tod")
	check_eq(audio.get_played_count("enemy_death_trooper"), 0)
	await _sleep(0.12)
	check_eq(audio.get_played_count("enemy_death_trooper"), 1, "Todessound während der Todesanimation")
	# AT-ST: Motor-Schleife, Explosion und Zusammenbruch.
	var atst := _game.spawn_enemy("atSt", 1)
	var atst_key := "enemy_%d" % atst.get_instance_id()
	check(audio.has_loop(atst_key))
	atst.take_damage(1000000.0)
	check(not audio.has_loop(atst_key), "Motor endet mit dem Tod")
	check_eq(audio.get_played_count("explosion_atst"), 1)
	await _sleep(0.16)
	check_eq(audio.get_played_count("enemy_death_atst"), 1)
	# AT-AT-Boss: Erscheinen, Bossmusik, Schadensstufen, mehrstufige Explosion.
	var boss := _game.spawn_enemy("atAt", 10, 1.0, 1.0)
	var boss_key := "enemy_%d" % boss.get_instance_id()
	check(audio.has_loop(boss_key), "AT-AT erhält tiefe Motor-Schleife")
	check_eq(audio.get_loop_event(boss_key), "enemy_motor_atat")
	check_eq(audio.get_music_state(), "boss", "Bosskampf-Musik beim Erscheinen")
	check_eq(audio.get_played_count("event_boss_appear"), 1, "Boss erscheint-Stinger")
	var hp := boss.max_health
	boss.take_damage(hp * 0.3)
	check_eq(_step_attempts("event_boss_damage"), 1, "Boss verliert viel Lebensenergie (unter 75 %)")
	check_eq(audio.get_played_count("event_boss_damage"), 1)
	boss.take_damage(hp * 0.1)
	check_eq(_step_attempts("event_boss_damage"), 1, "gleiche Schadensstufe löst nicht erneut aus")
	boss.take_damage(hp * 0.2)
	check_eq(_step_attempts("event_boss_damage"), 2, "nächste Stufe (unter 50 %)")
	boss.take_damage(hp * 0.35)
	check_eq(_step_attempts("event_boss_damage"), 3, "nächste Stufe (unter 25 %)")
	boss.take_damage(hp)
	check_eq(audio.get_played_count("enemy_death_atat"), 1, "mehrstufige AT-AT-Explosion beim Tod")
	check(not audio.has_loop(boss_key), "Boss-Motor endet mit dem Tod")
	check_eq(audio.get_music_state(), "calm", "nach dem Boss zurück zur ruhigen Musik")
	check_eq(audio.get_loop_count(), 0)
	# Gegner durchbricht die Verteidigung (Echo Base).
	var runner := _game.spawn_enemy("stormtrooper", 1)
	var lives_before := _game.economy.lives
	var damage := runner.damage_to_base
	runner.progress = runner.get_path_length() - 0.01
	runner.advance(0.5)
	check_eq(audio.get_played_count("event_base_breach"), 1, "Basisdurchbruch wird akustisch hervorgehoben")
	check_eq(_game.economy.lives, lives_before - damage)
	# AT-ST am Ziel: Motor endet auch beim Durchbruch.
	var walker := _game.spawn_enemy("atSt", 1)
	var walker_key := "enemy_%d" % walker.get_instance_id()
	check(audio.has_loop(walker_key))
	walker.progress = walker.get_path_length() - 0.01
	walker.advance(0.5)
	check(not audio.has_loop(walker_key), "Motor endet beim Erreichen der Basis")


func test_game_pause_settings_victory_defeat_restart_audio() -> void:
	_make_game()
	_begin_battle()
	var audio := _game.audio
	check_not_null(audio)
	if audio == null:
		return
	_game.open_pause_menu()
	check_eq(audio.get_played_count("ui_pause"), 1)
	_game.close_pause_menu()
	check_eq(audio.get_played_count("ui_resume"), 1)
	_game.open_settings()
	check_eq(audio.get_played_count("ui_settings_open"), 1)
	var panel := _game.settings_panel
	panel.select_tab("sound")
	panel.get_sound_test_button().pressed.emit()
	check_eq(audio.get_played_count("ui_test"), 1, "Test-Sound-Knopf spielt den Testton")
	panel.press_cancel()
	check_eq(audio.get_played_count("ui_back"), 1)
	# Niederlage
	_game._finish_battle(false)
	check_eq(audio.get_played_count("event_defeat"), 1)
	check_eq(audio.get_music_state(), "defeat")
	var defeat_player := audio.get_music_player()
	check_not_null(defeat_player)
	if defeat_player != null:
		var defeat_stream := defeat_player.stream as AudioStreamWAV
		check_not_null(defeat_stream)
		if defeat_stream != null:
			check_eq(defeat_stream.loop_mode, AudioStreamWAV.LOOP_DISABLED, "Niederlagenmusik ist einmalig")
	# Neustart aus dem End-Overlay
	var restart_before := audio.get_played_count("ui_restart")
	_game._on_restart_pressed()
	check_eq(audio.get_played_count("ui_restart"), restart_before + 1, "Neustart-Sound")
	check(not _game.is_game_over())
	check_eq(audio.get_music_state(), "calm", "nach Neustart beginnt ruhige Gameplay-Musik")
	check_eq(audio.get_ambience_state(), "gameplay")
	# Sieg
	_game._finish_battle(true)
	check_eq(audio.get_played_count("event_victory"), 1)
	check_eq(audio.get_music_state(), "victory")
	# Zurück ins Hauptmenü
	_game._return_to_menu()
	check_eq(audio.get_music_state(), "menu")
	check_eq(audio.get_ambience_state(), "menu")
	check_eq(audio.get_loop_count(), 0)


func test_mass_battle_respects_voice_and_instance_limits() -> void:
	_make_game()
	_begin_battle()
	var audio := _game.audio
	check_not_null(audio)
	if audio == null:
		return
	_game.economy.earn(5000)
	# Stoßweise viele Schüsse, Schritte und Explosionen in einem Frame.
	for i in 120:
		audio.play("blaster_shot", Vector3(float(i % 20) - 10.0, 1.0, float(i % 7) - 3.0), {"ignore_cooldown": true})
		audio.play("step_snow", Vector3(float(i % 10), 0.0, float(i % 5)), {"ignore_cooldown": true})
		if i % 10 == 0:
			audio.play("explosion_atst", Vector3(float(i % 9), 0.0, 0.0), {"ignore_cooldown": true})
	check(audio.get_active_event_count("blaster_shot") <= 8, "Blasterschüsse auf 8 gleichzeitige Stimmen begrenzt")
	check(audio.get_active_event_count("step_snow") <= 4, "Schneeschritte auf 4 begrenzt")
	check(audio.get_active_event_count("explosion_atst") <= 3, "AT-ST-Explosionen auf 3 begrenzt")
	check(audio.get_active_voice_count() <= 30, "Welt-Pool (24) plus UI-Pool (6) nie überschritten")
	check_eq(audio.get_world_players().size(), 24)
	check_eq(audio.get_ui_players().size(), 6)
	check_eq(audio.get_child_count(), 48, "Knotenzahl bleibt auch bei Massenschlachten konstant")
	# Echte Schlacht mit mehreren Türmen und einer Welle.
	for p in [Vector2(-15.0, 2.0), Vector2(-15.5, -1.75), Vector2(-4.0, -3.0)]:
		check(_game.place_tower_at(p, "clone_trooper"), "Turm bei %s" % str(p))
	check(_game.start_wave())
	check_eq(audio.get_music_state(), "combat")
	await _sleep(0.9)
	check(audio.get_active_voice_count() <= 30, "Stimmenbegrenzung gilt auch im laufenden Gefecht")
	check_eq(audio.get_world_players().size(), 24)
	check(_game.audio.get_played_count("event_wave_start") == 1)
	# Aufräumen: alle Quellen werden korrekt freigegeben.
	_game._return_to_menu()
	check_eq(audio.get_loop_count(), 0)
	check_eq(audio.get_delayed_count(), 0)


func test_control_press_meta_can_delegate_or_replace_the_click_sound() -> void:
	var audio := _make_audio()
	var box := VBoxContainer.new()
	_holder.add_child(box)
	var silent_btn := Button.new()
	silent_btn.set_meta("eb_sfx_press", "")
	box.add_child(silent_btn)
	silent_btn.pressed.emit()
	check_eq(audio.get_played_count("ui_click"), 0, "leerer Meta-Wert unterdrückt den automatischen Klick-Sound")
	check_eq(audio.get_played_count("ui_confirm"), 0)
	silent_btn.mouse_entered.emit()
	check_eq(audio.get_played_count("ui_hover"), 1, "Hover-Sound bleibt automatisch")
	var custom_btn := Button.new()
	custom_btn.set_meta("eb_sfx_press", "ui_confirm")
	box.add_child(custom_btn)
	custom_btn.pressed.emit()
	check_eq(audio.get_played_count("ui_confirm"), 1, "Meta-Wert ersetzt den Klick-Sound")
	check_eq(audio.get_played_count("ui_click"), 0)


func test_skill_node_press_plays_exactly_one_feedback_sound() -> void:
	_make_game()
	_begin_battle()
	var audio := _game.audio
	check_not_null(audio)
	if audio == null:
		return
	_game.economy.earn(3000)
	var tower := _place(Vector2(-15.0, 2.0), "ahsoka")
	tower.add_xp(60.0)
	_game.set_selected_tower(tower)
	check(_game.open_skill_tree(tower), "Skill Tree öffnet sich")
	# Levelaufstieg spielt selbst ui_confirm (40-ms-Cooldown): wie ein Mensch kurz warten.
	await _sleep(0.08)
	var panel := _game.skill_tree_panel
	var btn := panel.get_node_button("ahsoka_a1")
	check_not_null(btn)
	if btn == null:
		return
	var before_click := audio.get_played_count("ui_click")
	var before_confirm := audio.get_played_count("ui_confirm")
	btn.pressed.emit()
	check(tower.get_progress().has_skill("ahsoka_a1"), "Knoten wird freigeschaltet")
	check_eq(audio.get_played_count("ui_confirm"), before_confirm + 1, "genau ein Bestätigungston bei Erfolg")
	check_eq(audio.get_played_count("ui_click"), before_click, "kein zusätzlicher Klick-Sound bei Erfolg")
	var btn2 := panel.get_node_button("ahsoka_a2")
	check_not_null(btn2)
	if btn2 == null:
		return
	var before_click2 := audio.get_played_count("ui_click")
	var before_confirm2 := audio.get_played_count("ui_confirm")
	var before_error := audio.get_played_count("ui_error")
	btn2.pressed.emit()
	check(not tower.get_progress().has_skill("ahsoka_a2"), "ohne Punkte bleibt der Knoten gesperrt")
	check_eq(audio.get_played_count("ui_error"), before_error + 1, "Fehlschlag spielt genau einen Fehlerton")
	check_eq(audio.get_played_count("ui_confirm"), before_confirm2, "kein Bestätigungston bei Fehlschlag")
	check_eq(audio.get_played_count("ui_click"), before_click2, "kein zusätzlicher Klick-Sound bei Fehlschlag")
	_game.close_skill_tree()
