class_name AudioManager
extends Node
## Zentrales Soundsystem von Star Fight.
##
## - Feste Pools (6 UI-, 24 Welt-, 8 Loop- und 2 Musikstimmen) statt Nodes je Sound.
## - Begrenzung gleichzeitiger Sounds, Prioritäten, Cooldowns, Anti-Wiederholung,
##   Zufallsvarianten und räumliche 3D-Quellen mit Entfernungsabfall.
## - Musik mit Crossfade zwischen den Zuständen (Menü, Kampagne, ruhig, Kampf, Boss,
##   Sieg, Niederlage) und Ducking bei wichtigen Ereignissen.
## - Umgebungsschichten (Wind, Böen, Schneesturm, Tiefe, Weltraum) plus 3D-Quellen
##   der Echo Base; Böen/Schneesturm folgen Kamera und Schneefall-Einstellung.
## - UI-Automatik: Hover/Klick an BaseButtons, Dropdowns, Schieberegler und Kippschalter.
##
## Zeitsteuerung für Fades/Ducking/Delayed-Sounds nutzt Time.get_ticks_msec(), damit
## sie auch bei Engine.time_scale = 0 (Pause) weiterlaufen.

signal music_changed(state: String)

static var instance: AudioManager = null

const WORLD_VOICES := 24
const LOOP_VOICES := 8
const UI_VOICES := 6
const MUSIC_VOICES := 2
const MAX_DELAYED := 48
const DUCK_RAMP_DOWN_MS := 120
const DUCK_RAMP_UP_SEC := 0.38
const DUCK_AMBIENCE_SCALE := 0.55
const AMBIENCE_TAU_SEC := 0.7
const SNOW_FACTORS := {"off": 0.25, "low": 0.6, "normal": 1.0, "high": 1.45}

# --- Pool-Verwaltung ---
var _ui_players: Array = []
var _ui_meta: Array = []
var _world_players: Array = []
var _world_meta: Array = []
var _loop_players: Array = []
var _loop_meta: Array = []
var _loop_active: Dictionary = {}
var _music_players: Array = []
var _music_fades: Array = []

var _stream_cache: Dictionary = {}
var _last_played: Dictionary = {}
var _last_variant: Dictionary = {}

# --- Ereignisse / Zeit ---
var _delayed: Array = []
var _last_fx_ms: int = 0

# --- Musik ---
var _music_state: String = ""
var _music_active: int = -1

# --- Ducking ---
var _duck_active: bool = false
var _duck_peak_db: float = 0.0
var _duck_started_ms: int = 0
var _duck_until_ms: int = 0
var _duck_current_db: float = 0.0
var _duck_applied_db: float = 0.0
var _duck_effects: Array = []

# --- Umgebung ---
var _amb_players: Dictionary = {}
var _amb_emitters: Dictionary = {}
var _amb_levels: Dictionary = {}
var _amb_targets: Dictionary = {}
var _amb_state: String = "off"
var _amb_ice_timer_ms: float = 0.0
var _amb_ice_next_ms: float = 9000.0
var _snow_factor: float = 1.0
var _camera_factor: float = 1.0

# --- UI-Automatik ---
var _hooks_installed: bool = false

# --- Statistik (auch für Tests und QA) ---
var played_counts: Dictionary = {}
var skipped_counts: Dictionary = {}
var total_played: int = 0
var total_skipped: int = 0
var total_stolen: int = 0


func _enter_tree() -> void:
	instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	GameSettings.ensure_audio_buses()
	_last_fx_ms = Time.get_ticks_msec()
	_setup_duck_effects()
	_build_ui_pool()
	_build_world_pool()
	_build_loop_pool()
	_build_music_players()
	_build_ambience_players()
	_install_ui_hooks()
	set_process(false)


func _exit_tree() -> void:
	if _hooks_installed and is_inside_tree():
		var tree := get_tree()
		if tree != null and tree.node_added.is_connected(_on_node_added):
			tree.node_added.disconnect(_on_node_added)
	_hooks_installed = false
	_delayed.clear()
	_stop_all_players()
	if instance == self:
		instance = null


## Öffentliche Freigabe aller Quellen und Stream-Referenzen (z. B. vor dem Beenden der Anwendung).
func stop_all_sources() -> void:
	_delayed.clear()
	_loop_active.clear()
	_stop_all_players()
	_duck_current_db = 0.0
	_duck_active = false
	_duck_applied_db = 0.0
	for amp in _duck_effects:
		if amp is AudioEffectAmplify:
			(amp as AudioEffectAmplify).volume_db = 0.0


func _stop_all_players() -> void:
	for p in _ui_players:
		var p2 := p as AudioStreamPlayer
		p2.stop()
		p2.stream = null
	for p in _world_players:
		var w := p as AudioStreamPlayer3D
		w.stop()
		w.stream = null
	for p in _loop_players:
		var l := p as AudioStreamPlayer3D
		l.stop()
		l.stream = null
	_loop_meta.clear()
	for p in _music_players:
		var m := p as AudioStreamPlayer
		m.stop()
		m.stream = null
	_music_active = -1
	_music_state = ""
	for layer in _amb_players:
		var a := _amb_players[layer] as AudioStreamPlayer
		a.stop()
		a.stream = null
	for key in _amb_emitters:
		var e := _amb_emitters[key] as AudioStreamPlayer3D
		e.stop()
		e.stream = null
	_stream_cache.clear()


# =============================================================================
# Aufbau
# =============================================================================

func _setup_duck_effects() -> void:
	_duck_effects.clear()
	for bus_name in ["Music", "Ambience"]:
		var idx := AudioServer.get_bus_index(bus_name)
		var amp: AudioEffectAmplify = null
		if idx >= 0:
			for i in AudioServer.get_bus_effect_count(idx):
				var fx := AudioServer.get_bus_effect(idx, i)
				if fx is AudioEffectAmplify:
					amp = fx as AudioEffectAmplify
					break
		_duck_effects.append(amp)


func _build_ui_pool() -> void:
	for i in UI_VOICES:
		var p := AudioStreamPlayer.new()
		p.name = "UIVoice%d" % i
		p.bus = "UI"
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_ui_players.append(p)
		_ui_meta.append({})


func _make_3d_player(node_name: String, bus: String) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.name = node_name
	p.bus = bus
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.max_db = 0.0
	p.panning_strength = 0.5
	p.attenuation_filter_cutoff_hz = 9000.0
	p.attenuation_filter_db = -9.0
	p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	add_child(p)
	return p


func _build_world_pool() -> void:
	for i in WORLD_VOICES:
		_world_players.append(_make_3d_player("WorldVoice%d" % i, "Weapons"))
		_world_meta.append({})


func _build_loop_pool() -> void:
	for i in LOOP_VOICES:
		_loop_players.append(_make_3d_player("LoopVoice%d" % i, "Units"))
		_loop_meta.append({})


func _build_music_players() -> void:
	for i in MUSIC_VOICES:
		var p := AudioStreamPlayer.new()
		p.name = "MusicVoice%d" % i
		p.bus = "Music"
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		p.volume_db = -80.0
		add_child(p)
		_music_players.append(p)
		_music_fades.append({})


func _build_ambience_players() -> void:
	for layer in AudioDefs.ambience_layers():
		var def: Dictionary = AudioDefs.ambience_layers()[layer]
		var stream := _get_stream(str(def["stream"]), true)
		var p := AudioStreamPlayer.new()
		p.name = "Ambience_%s" % str(layer)
		p.bus = str(def["bus"])
		p.stream = stream
		p.volume_db = -80.0
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_amb_players[layer] = p
		_amb_levels[layer] = 0.0
		_amb_targets[layer] = 0.0
	for key in AudioDefs.ambience_emitters():
		var edef: Dictionary = AudioDefs.ambience_emitters()[key]
		var ep := _make_3d_player("AmbienceEmitter_%s" % str(key), str(edef["bus"]))
		ep.stream = _get_stream(str(edef["stream"]), true)
		ep.volume_db = float(edef["volume_db"])
		ep.unit_size = float(edef["unit_size"])
		ep.max_distance = float(edef["max_distance"])
		ep.position = edef["position"] as Vector3
		_amb_emitters[key] = ep


func _get_stream(path: String, loop: bool) -> AudioStream:
	var key: String = path + ("|loop" if loop else "")
	if _stream_cache.has(key):
		return _stream_cache[key] as AudioStream
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is AudioStream:
			stream = res as AudioStream
	if stream != null and loop:
		if stream is AudioStreamWAV:
			var wav := (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
			stream = wav
		elif stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		elif stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = true
	_stream_cache[key] = stream
	return stream


# =============================================================================
# Einzel-Sounds
# =============================================================================

## Spielt ein Ereignis. position (Vector3) nutzt eine räumliche 3D-Stimme, sofern das
## Ereignis räumlich definiert ist; sonst (oder ohne Position) läuft es 2D über den Bus.
## opts: volume_db (Zusatz), pitch (Faktor), spatial (false erzwingt 2D).
func play(event: String, position: Variant = null, opts: Dictionary = {}) -> bool:
	var defs: Dictionary = AudioDefs.events()
	if not defs.has(event):
		return false
	var def: Dictionary = defs[event]
	var now := Time.get_ticks_msec()
	var cd := int(def["cooldown_ms"])
	if cd > 0 and not bool(opts.get("ignore_cooldown", false)):
		var last := int(_last_played.get(event, -1000000))
		if now - last < cd:
			_skip(event)
			return false
	var spatial: bool = bool(def["spatial"]) and position is Vector3
	if opts.has("spatial") and opts["spatial"] == false:
		spatial = false
	if spatial:
		return _play_world(event, def, position as Vector3, opts, now)
	return _play_ui(event, def, opts, now)


## Plant ein Ereignis mit Verzögerung (Echtzeit, auch bei Pause) ein.
func play_delayed(event: String, position: Variant = null, delay_ms: int = 0, opts: Dictionary = {}) -> bool:
	if delay_ms <= 0:
		return play(event, position, opts)
	if _delayed.size() >= MAX_DELAYED:
		_skip(event)
		return false
	_delayed.append({
		"event": event, "position": position,
		"due_ms": Time.get_ticks_msec() + delay_ms, "opts": opts.duplicate(),
	})
	set_process(true)
	return true


func _skip(event: String) -> void:
	skipped_counts[event] = int(skipped_counts.get(event, 0)) + 1
	total_skipped += 1


func _note_played(event: String, def: Dictionary) -> void:
	var now := Time.get_ticks_msec()
	_last_played[event] = now
	played_counts[event] = int(played_counts.get(event, 0)) + 1
	total_played += 1
	var duck_db := float(def["duck_db"])
	if duck_db < 0.0:
		duck(duck_db, float(def["duck_ms"]) / 1000.0)


func _pick_stream(event: String, def: Dictionary) -> AudioStream:
	var streams: Array = def["streams"]
	var count := streams.size()
	if count <= 0:
		return null
	var idx := randi() % count
	if count > 1:
		var prev := int(_last_variant.get(event, -1))
		if idx == prev:
			idx = (idx + 1 + (randi() % (count - 1))) % count
	_last_variant[event] = idx
	return _get_stream(str(streams[idx]), false)


## Wählt eine Stimme: gleiche Ereignisse werden auf max_instances begrenzt (älteste
## weicht), freie Stimmen zuerst, sonst wird nur eine Stimme mit niedrigerer oder
## gleicher Priorität verdrängt. Höher priorisierte Sounds werden nie verdrängt.
func _pick_voice(players: Array, meta: Array, def: Dictionary, event: String) -> Dictionary:
	var max_inst := maxi(1, int(def["max_instances"]))
	var same_count := 0
	var oldest_same := -1
	var oldest_same_ms := 0x7fffffff
	var free_idx := -1
	var lowest_idx := -1
	var lowest_prio := 0x7fffffff
	var lowest_ms := 0x7fffffff
	for i in players.size():
		var p: Node = players[i] as Node
		var playing := false
		if p is AudioStreamPlayer:
			playing = (p as AudioStreamPlayer).playing
		elif p is AudioStreamPlayer3D:
			playing = (p as AudioStreamPlayer3D).playing
		if not playing:
			if free_idx < 0:
				free_idx = i
			continue
		var m: Dictionary = meta[i]
		var started := int(m.get("started_ms", 0))
		if str(m.get("event", "")) == event:
			same_count += 1
			if started < oldest_same_ms:
				oldest_same_ms = started
				oldest_same = i
		var prio := int(m.get("priority", 0))
		if prio < lowest_prio or (prio == lowest_prio and started < lowest_ms):
			lowest_prio = prio
			lowest_ms = started
			lowest_idx = i
	if same_count >= max_inst and oldest_same >= 0:
		return {"index": oldest_same, "stole": true}
	if free_idx >= 0:
		return {"index": free_idx, "stole": false}
	if lowest_idx >= 0 and lowest_prio <= int(def["priority"]):
		return {"index": lowest_idx, "stole": true}
	return {"index": -1, "stole": false}


func _play_ui(event: String, def: Dictionary, opts: Dictionary, now: int) -> bool:
	var stream := _pick_stream(event, def)
	if stream == null:
		_skip(event)
		return false
	var pick := _pick_voice(_ui_players, _ui_meta, def, event)
	var idx := int(pick["index"])
	if idx < 0:
		_skip(event)
		return false
	if bool(pick["stole"]):
		total_stolen += 1
	var p := _ui_players[idx] as AudioStreamPlayer
	p.stream = stream
	p.bus = str(def["bus"])
	p.volume_db = float(def["volume_db"]) + float(opts.get("volume_db", 0.0))
	p.pitch_scale = randf_range(float(def["pitch_min"]), float(def["pitch_max"])) * float(opts.get("pitch", 1.0))
	p.play()
	_ui_meta[idx] = {"event": event, "priority": int(def["priority"]), "started_ms": now}
	_note_played(event, def)
	return true


func _play_world(event: String, def: Dictionary, position: Vector3, opts: Dictionary, now: int) -> bool:
	var stream := _pick_stream(event, def)
	if stream == null:
		_skip(event)
		return false
	var pick := _pick_voice(_world_players, _world_meta, def, event)
	var idx := int(pick["index"])
	if idx < 0:
		_skip(event)
		return false
	if bool(pick["stole"]):
		total_stolen += 1
	var p := _world_players[idx] as AudioStreamPlayer3D
	p.stream = stream
	p.bus = str(def["bus"])
	p.volume_db = float(def["volume_db"]) + float(opts.get("volume_db", 0.0))
	p.pitch_scale = randf_range(float(def["pitch_min"]), float(def["pitch_max"])) * float(opts.get("pitch", 1.0))
	p.unit_size = float(def["unit_size"])
	p.max_distance = float(def["max_distance"])
	p.global_position = position
	p.play()
	_world_meta[idx] = {"event": event, "priority": int(def["priority"]), "started_ms": now}
	_note_played(event, def)
	return true


# =============================================================================
# Ducking
# =============================================================================

## Senkt Musik und Umgebung kurzzeitig um db (negativ) für seconds ab 0.
## Stärkere Absenkungen haben Vorrang; laufende Absenkungen werden verlängert.
func duck(db: float, seconds: float) -> void:
	if db >= 0.0 or seconds <= 0.0:
		return
	var now := Time.get_ticks_msec()
	var until := now + int(seconds * 1000.0)
	if not _duck_active or db <= _duck_peak_db:
		_duck_peak_db = db
		_duck_started_ms = now
		_duck_until_ms = until
		_duck_active = true
	else:
		_duck_until_ms = maxi(_duck_until_ms, until)
	set_process(true)


func is_ducked() -> bool:
	return _duck_active


func get_duck_db() -> float:
	return _duck_current_db


func _process_duck(now: int, dt_s: float) -> void:
	var target := 0.0
	if _duck_active:
		if now >= _duck_until_ms:
			_duck_active = false
		elif now - _duck_started_ms < DUCK_RAMP_DOWN_MS:
			target = _duck_peak_db * (float(now - _duck_started_ms) / float(DUCK_RAMP_DOWN_MS))
		else:
			target = _duck_peak_db
	var down_rate: float = absf(_duck_peak_db) / (float(DUCK_RAMP_DOWN_MS) / 1000.0)
	if _duck_current_db < target:
		_duck_current_db = minf(target, _duck_current_db + down_rate * dt_s)
	elif _duck_current_db > target:
		if target < 0.0:
			# Noch auf dem Weg zur Absenkung (Rampenziel ist negativer als der aktuelle Pegel).
			_duck_current_db = maxf(target, _duck_current_db - down_rate * dt_s)
		else:
			var up_rate: float = maxf(absf(_duck_peak_db), 3.0) / DUCK_RAMP_UP_SEC
			_duck_current_db = maxf(target, _duck_current_db - up_rate * dt_s)
	if not _duck_active and _duck_current_db > -0.01:
		_duck_current_db = 0.0
	if absf(_duck_current_db - _duck_applied_db) > 0.02 or (not _duck_active and _duck_current_db == 0.0 and _duck_applied_db != 0.0):
		_duck_applied_db = _duck_current_db
		for i in _duck_effects.size():
			var amp := _duck_effects[i] as AudioEffectAmplify
			if amp != null:
				amp.volume_db = _duck_current_db if i == 0 else _duck_current_db * DUCK_AMBIENCE_SCALE


# =============================================================================
# Musik
# =============================================================================

func _default_music_fade(from_state: String, to_state: String) -> int:
	if to_state == "boss":
		return 900
	if to_state == "victory" or to_state == "defeat":
		return 700
	if to_state == "menu":
		return 1500
	if from_state == "boss":
		return 1200
	if from_state == "menu" or from_state == "campaign" or from_state == "victory" or from_state == "defeat":
		return 1600
	return 1400


## Wechselt mit Crossfade zum Musikzustand (menu, campaign, calm, combat, boss,
## victory, defeat). Ein bereits laufender Zustand wird nicht neu gestartet.
func play_music(state: String, fade_ms: int = -1) -> bool:
	var defs: Dictionary = AudioDefs.music()
	if not defs.has(state):
		return false
	if state == _music_state and _music_active >= 0:
		return false
	var def: Dictionary = defs[state]
	var stream := _get_stream(str(def["stream"]), bool(def["loop"]))
	if stream == null:
		return false
	var fade: int = fade_ms if fade_ms >= 0 else _default_music_fade(_music_state, state)
	var next_idx := 0 if _music_active < 0 else 1 - _music_active
	var target_gain: float = db_to_linear(float(def["volume_db"]))
	var old_idx := _music_active
	if old_idx >= 0 and old_idx != next_idx:
		var old := _music_players[old_idx] as AudioStreamPlayer
		if old.playing:
			_start_music_fade(old_idx, db_to_linear(old.volume_db), 0.0, fade, true)
	var p := _music_players[next_idx] as AudioStreamPlayer
	p.stop()
	p.stream = stream
	p.bus = str(def["bus"])
	p.pitch_scale = 1.0
	p.volume_db = -80.0
	p.play()
	_start_music_fade(next_idx, 0.0, target_gain, mini(fade, 1100), false)
	_music_active = next_idx
	_music_state = state
	music_changed.emit(state)
	set_process(true)
	return true


func stop_music(fade_ms: int = 500) -> void:
	if _music_active >= 0:
		var p := _music_players[_music_active] as AudioStreamPlayer
		if p.playing:
			_start_music_fade(_music_active, db_to_linear(p.volume_db), 0.0, maxi(fade_ms, 50), true)
	_music_active = -1
	_music_state = ""
	music_changed.emit("")
	set_process(true)


func get_music_state() -> String:
	return _music_state


func is_music_playing(state: String = "") -> bool:
	if _music_active < 0:
		return false
	if not state.is_empty() and state != _music_state:
		return false
	return (_music_players[_music_active] as AudioStreamPlayer).playing


func get_music_player() -> AudioStreamPlayer:
	if _music_active < 0:
		return null
	return _music_players[_music_active] as AudioStreamPlayer


func _start_music_fade(index: int, from_gain: float, to_gain: float, dur_ms: int, stop_at_end: bool) -> void:
	_music_fades[index] = {
		"from": from_gain, "to": to_gain, "start_ms": Time.get_ticks_msec(),
		"dur_ms": maxi(dur_ms, 1), "stop": stop_at_end,
	}


func _process_music_fades(now: int) -> void:
	for i in _music_fades.size():
		var f: Dictionary = _music_fades[i]
		if f.is_empty():
			continue
		var dur := float(f["dur_ms"])
		var t := clampf(float(now - int(f["start_ms"])) / dur, 0.0, 1.0)
		var g: float = lerpf(float(f["from"]), float(f["to"]), t)
		var p := _music_players[i] as AudioStreamPlayer
		p.volume_db = linear_to_db(maxf(g, 0.0001))
		if t >= 1.0:
			if bool(f["stop"]) and p.playing:
				p.stop()
			_music_fades[i] = {}


# =============================================================================
# Endlos-Schleifen (Lichtschwert-Brummen, Motoren)
# =============================================================================

## Startet eine räumliche Schleife unter key (z. B. "tower_123"). Bereits vorhandene
## Schlüssel werden nur an die neue Position bewegt.
func acquire_loop(key: String, event: String, position: Vector3, opts: Dictionary = {}) -> bool:
	var defs: Dictionary = AudioDefs.loops()
	if not defs.has(event):
		return false
	if _loop_active.has(key):
		update_loop(key, position, float(opts.get("pitch", 1.0)), float(opts.get("volume_offset_db", 0.0)))
		return true
	var idx := -1
	for i in _loop_players.size():
		if not (_loop_players[i] as AudioStreamPlayer3D).playing:
			idx = i
			break
	if idx < 0:
		_skip(event)
		return false
	var def: Dictionary = defs[event]
	var stream := _get_stream(str(def["stream"]), true)
	if stream == null:
		return false
	var p := _loop_players[idx] as AudioStreamPlayer3D
	p.stream = stream
	p.bus = str(def["bus"])
	p.volume_db = float(def["volume_db"]) + float(opts.get("volume_offset_db", 0.0))
	p.pitch_scale = clampf(float(opts.get("pitch", 1.0)), 0.5, 2.0)
	p.unit_size = float(def["unit_size"])
	p.max_distance = float(def["max_distance"])
	p.global_position = position
	p.play()
	_loop_meta[idx] = {"key": key, "event": event, "base_volume_db": float(def["volume_db"])}
	_loop_active[key] = idx
	played_counts[event] = int(played_counts.get(event, 0)) + 1
	return true


func update_loop(key: String, position: Vector3, pitch: float = 1.0, volume_offset_db: float = 0.0) -> void:
	if not _loop_active.has(key):
		return
	var idx := int(_loop_active[key])
	var p := _loop_players[idx] as AudioStreamPlayer3D
	if p.global_position.distance_squared_to(position) > 0.0001:
		p.global_position = position
	var clamped_pitch := clampf(pitch, 0.5, 2.0)
	if not is_equal_approx(p.pitch_scale, clamped_pitch):
		p.pitch_scale = clamped_pitch
	var meta: Dictionary = _loop_meta[idx]
	var v := float(meta.get("base_volume_db", 0.0)) + volume_offset_db
	if absf(p.volume_db - v) > 0.05:
		p.volume_db = v


func release_loop(key: String) -> void:
	if not _loop_active.has(key):
		return
	var idx := int(_loop_active[key])
	(_loop_players[idx] as AudioStreamPlayer3D).stop()
	_loop_meta[idx] = {}
	_loop_active.erase(key)


func release_loops_with_prefix(prefix: String) -> void:
	var keys: Array = []
	for key in _loop_active:
		if str(key).begins_with(prefix):
			keys.append(key)
	for key in keys:
		release_loop(str(key))


func release_all_loops() -> void:
	for key in _loop_active.keys():
		release_loop(str(key))


func has_loop(key: String) -> bool:
	return _loop_active.has(key)


func get_loop_count() -> int:
	return _loop_active.size()


func get_loop_event(key: String) -> String:
	if not _loop_active.has(key):
		return ""
	return str((_loop_meta[int(_loop_active[key])] as Dictionary).get("event", ""))


# =============================================================================
# Umgebung
# =============================================================================

## Schaltet die Umgebungskulisse: "menu" (Weltraum), "gameplay" (Hoth),
## "hq" (Hangar/Stuetzpunkt mit leisen Technik- und Schiffsbetten) oder "off".
func set_ambience_state(state: String) -> void:
	if state != "menu" and state != "gameplay" and state != "hq" and state != "off":
		return
	_amb_state = state
	_recompute_ambience_targets()
	for layer in _amb_players:
		var p := _amb_players[layer] as AudioStreamPlayer
		if state != "off" and float(_amb_targets.get(layer, 0.0)) > 0.001 and not p.playing:
			p.volume_db = -80.0
			p.play()
	if state == "gameplay":
		for key in _amb_emitters:
			var ep := _amb_emitters[key] as AudioStreamPlayer3D
			if not ep.playing:
				ep.play()
		_amb_ice_timer_ms = 0.0
		_amb_ice_next_ms = randf_range(7000.0, 13000.0)
	else:
		for key in _amb_emitters:
			var ep2 := _amb_emitters[key] as AudioStreamPlayer3D
			if ep2.playing:
				ep2.stop()
	set_process(true)


func get_ambience_state() -> String:
	return _amb_state


## Aktuelle Mischung einer Umgebungsschicht (linear, 0..1) – für Tests/Diagnose.
func get_ambience_level(layer: String) -> float:
	return float(_amb_levels.get(layer, 0.0))


func get_ambience_target(layer: String) -> float:
	return float(_amb_targets.get(layer, 0.0))


func get_ambience_playing_count() -> int:
	var n := 0
	for layer in _amb_players:
		if (_amb_players[layer] as AudioStreamPlayer).playing:
			n += 1
	for key in _amb_emitters:
		if (_amb_emitters[key] as AudioStreamPlayer3D).playing:
			n += 1
	return n


## Schneefall-Einstellung (off/low/normal/high) steuert die Schneesturm-Schicht.
func set_snow_level(snow: String) -> void:
	_snow_factor = float(SNOW_FACTORS.get(snow, 1.0))
	if _amb_state == "gameplay":
		_recompute_ambience_targets()


## Kameraposition: höhere/weitere Kamera hebt Windböen und Schneesturm leicht an.
func update_camera(cam_position: Vector3) -> void:
	var dist := Vector2(cam_position.x, cam_position.z).length()
	var factor := clampf(0.72 + (dist - 26.0) * 0.012 + maxf(0.0, cam_position.y - 30.0) * 0.005, 0.5, 1.3)
	if absf(factor - _camera_factor) > 0.02:
		_camera_factor = factor
		if _amb_state == "gameplay":
			_recompute_ambience_targets()


func _recompute_ambience_targets() -> void:
	var layer_defs: Dictionary = AudioDefs.ambience_layers()
	var targets := {}
	for layer in layer_defs:
		var def: Dictionary = layer_defs[layer]
		var base := float(def.get(_amb_state, 0.0))
		if _amb_state == "gameplay":
			match str(layer):
				"wind_gust":
					base *= _camera_factor
				"blizzard":
					base *= _snow_factor * _camera_factor
		targets[layer] = base
	_amb_targets = targets


func _process_ambience(dt_s: float) -> void:
	var layer_defs: Dictionary = AudioDefs.ambience_layers()
	for layer in _amb_players:
		var p := _amb_players[layer] as AudioStreamPlayer
		var target := float(_amb_targets.get(layer, 0.0))
		var cur := float(_amb_levels.get(layer, 0.0))
		var base_db := float((layer_defs[layer] as Dictionary)["volume_db"])
		if not p.playing and target > 0.001:
			p.play()
		if cur <= 0.0015 and target <= 0.001:
			if cur != 0.0:
				_amb_levels[layer] = 0.0
			if p.playing:
				p.stop()
			continue
		var k := 1.0 - exp(-dt_s / AMBIENCE_TAU_SEC)
		cur = lerpf(cur, target, k)
		if absf(cur - target) < 0.002:
			cur = target
		_amb_levels[layer] = cur
		var db := base_db + linear_to_db(maxf(cur, 0.0001))
		if absf(p.volume_db - db) > 0.05:
			p.volume_db = db
	if _amb_state == "gameplay":
		_amb_ice_timer_ms += dt_s * 1000.0
		if _amb_ice_timer_ms >= _amb_ice_next_ms:
			_amb_ice_timer_ms = 0.0
			_amb_ice_next_ms = randf_range(8000.0, 18000.0)
			play("amb_ice_creak", Vector3(randf_range(-11.0, 11.0), 0.3, randf_range(-7.0, 7.0)))


# =============================================================================
# Prozess (nur aktiv, solange Fades, Ducking, Verzögerungen oder Umgebung laufen)
# =============================================================================

func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	var dt_s := clampf(float(now - _last_fx_ms) / 1000.0, 0.0, 0.25)
	_last_fx_ms = now
	if not _delayed.is_empty():
		var i := 0
		while i < _delayed.size():
			var d: Dictionary = _delayed[i]
			if now >= int(d["due_ms"]):
				_delayed.remove_at(i)
				play(str(d["event"]), d["position"], d["opts"] as Dictionary)
			else:
				i += 1
	_process_music_fades(now)
	_process_duck(now, dt_s)
	_process_ambience(dt_s)
	if not _needs_process():
		set_process(false)


func _needs_process() -> bool:
	if not _delayed.is_empty():
		return true
	for f in _music_fades:
		if not (f as Dictionary).is_empty():
			return true
	if _duck_active or absf(_duck_current_db) > 0.001:
		return true
	if _amb_state == "gameplay":
		return true
	for layer in _amb_levels:
		if absf(float(_amb_levels[layer]) - float(_amb_targets.get(layer, 0.0))) > 0.001:
			return true
	return false


# =============================================================================
# UI-Automatik
# =============================================================================

func _install_ui_hooks() -> void:
	if _hooks_installed or not is_inside_tree():
		return
	var tree := get_tree()
	if tree != null and not tree.node_added.is_connected(_on_node_added):
		tree.node_added.connect(_on_node_added)
	_hooks_installed = true
	if tree != null:
		_scan_tree(tree.root)


func _scan_tree(node: Node) -> void:
	_attach_control(node)
	for child in node.get_children():
		_scan_tree(child)


func _on_node_added(node: Node) -> void:
	_attach_control(node)


func _attach_control(node: Node) -> void:
	if node is BaseButton:
		var btn := node as BaseButton
		if btn.has_meta("eb_sfx_auto"):
			return
		btn.set_meta("eb_sfx_auto", true)
		btn.mouse_entered.connect(_on_control_hover.bind(btn))
		btn.pressed.connect(_on_control_pressed.bind(btn))
		if btn is OptionButton:
			var popup := (btn as OptionButton).get_popup()
			if popup != null:
				popup.about_to_popup.connect(_on_option_popup)
	elif node is HSlider:
		var slider := node as HSlider
		if slider.has_meta("eb_sfx_auto"):
			return
		slider.set_meta("eb_sfx_auto", true)
		slider.value_changed.connect(_on_slider_value_changed)
	elif node is SwitchButton:
		var sw := node as SwitchButton
		if sw.has_meta("eb_sfx_auto"):
			return
		sw.set_meta("eb_sfx_auto", true)
		sw.mouse_entered.connect(_on_switch_hover.bind(sw))
		sw.toggled.connect(_on_switch_toggled)


func _on_control_hover(btn: BaseButton) -> void:
	if not is_instance_valid(btn) or btn.disabled or not btn.is_visible_in_tree():
		return
	play("ui_hover")


func _on_control_pressed(btn: BaseButton) -> void:
	if not is_instance_valid(btn) or btn.disabled:
		return
	var ev := "ui_click"
	if btn.has_meta("eb_sfx_press"):
		ev = str(btn.get_meta("eb_sfx_press"))
		# Leerer Wert: Der Knopf spielt seinen Druck-Sound selbst (z. B. Skill-Knoten:
		# ui_confirm bei Erfolg, ui_error bei fehlenden Punkten) – kein doppelter Klick.
		if ev.is_empty():
			return
	play(ev)


func _on_option_popup() -> void:
	play("ui_dropdown")


func _on_slider_value_changed(_value: float) -> void:
	play("ui_slider")


func _on_switch_hover(sw: SwitchButton) -> void:
	if not is_instance_valid(sw) or not sw.is_visible_in_tree():
		return
	play("ui_hover")


func _on_switch_toggled(_pressed: bool) -> void:
	play("ui_toggle")


# =============================================================================
# Statische Helfer (No-op ohne Manager, z. B. in Tests einzelner Panels)
# =============================================================================

static func play_ui(event: String) -> bool:
	if instance == null or not is_instance_valid(instance):
		return false
	return instance.play(event)


static func play_event(event: String, position: Variant = null, opts: Dictionary = {}) -> bool:
	if instance == null or not is_instance_valid(instance):
		return false
	return instance.play(event, position, opts)


static func duck_mix(db: float, seconds: float) -> void:
	if instance == null or not is_instance_valid(instance):
		return
	instance.duck(db, seconds)


static func switch_music(state: String, fade_ms: int = -1) -> bool:
	if instance == null or not is_instance_valid(instance):
		return false
	return instance.play_music(state, fade_ms)


# =============================================================================
# Diagnose / Tests
# =============================================================================

func get_played_count(event: String) -> int:
	return int(played_counts.get(event, 0))


func get_skipped_count(event: String) -> int:
	return int(skipped_counts.get(event, 0))


func get_active_voice_count() -> int:
	var n := 0
	for p in _ui_players:
		if (p as AudioStreamPlayer).playing:
			n += 1
	for p in _world_players:
		if (p as AudioStreamPlayer3D).playing:
			n += 1
	return n


func get_active_event_count(event: String) -> int:
	var n := 0
	for m in _ui_meta:
		var e := str((m as Dictionary).get("event", ""))
		if e == event:
			n += 1
	for m in _world_meta:
		if str((m as Dictionary).get("event", "")) == event:
			n += 1
	return n


func get_world_players() -> Array:
	return _world_players


func get_ui_players() -> Array:
	return _ui_players


func get_loop_players() -> Array:
	return _loop_players


func get_delayed_count() -> int:
	return _delayed.size()


func reset_stats() -> void:
	played_counts.clear()
	skipped_counts.clear()
	total_played = 0
	total_skipped = 0
	total_stolen = 0
	_last_played.clear()
