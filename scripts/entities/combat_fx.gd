class_name CombatFX
extends Node3D
## Verwaltet alle gepoolten Kampfeffekte an einer Stelle. Es werden nur feste Poolgrößen
## angelegt (keine Knoten zur Laufzeit) und nur aktive Effekte weiterbewegt; ohne aktive
## Effekte ist _process abgeschaltet. Effekte laufen in Spielzeit (delta), also auch mit
## Zeitregler 1x-4x und Pause.

const EXPLOSION_POOL_SIZE := 24
const HIT_POOL_SIZE := 28
const SCORCH_POOL_SIZE := 10
const TEXT_POOL_SIZE := 24
## Kurze Blitzlichter für Explosionen (fester Pool, keine Schatten): sie färben Schnee,
## Gegner und Türme für einen Moment im Explosionslicht.
const LIGHT_POOL_SIZE := 4

const COLOR_ARTILLERY := Color(1.0, 0.482, 0.290)
const COLOR_BLASTER_HIT := Color(1.0, 0.890, 0.478)
const COLOR_ION_HIT := Color(0.345, 0.780, 1.0)

var explosions_played: int = 0
var hits_played: int = 0
var deaths_played: int = 0
var boss_bursts_scheduled: int = 0
var scorches_played: int = 0
var reward_texts_played: int = 0
var damage_texts_played: int = 0

## Partikelqualität (nur Optik): Faktor aus der Einstellung „Partikelqualität“.
var _particle_factor: float = 1.0
var _particle_level: String = "high"

var _built: bool = false
var _explosions: Array[FXExplosion] = []
var _explosion_cursor: int = 0
var _hits: Array[FXHit] = []
var _hit_cursor: int = 0
var _scorches: Array[FXScorch] = []
var _scorch_cursor: int = 0
var _texts: Array[Dictionary] = []
var _text_cursor: int = 0
var _scheduled: Array[Dictionary] = []
var _last_explosion: FXExplosion = null
var _last_hit: FXHit = null
var _death_kinds_played: Array[String] = []
var _lights: Array[OmniLight3D] = []
var _light_cursor: int = 0
## Zustand je Blitzlicht: time (alter in s), life (Dauer in s), energy (Startstärke).
var _light_states: Array[Dictionary] = []


func _ready() -> void:
	_ensure_built()
	set_process(false)


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	for i in EXPLOSION_POOL_SIZE:
		var fx := FXExplosion.new()
		fx.name = "Explosion%d" % i
		add_child(fx)
		_explosions.append(fx)
	for i in HIT_POOL_SIZE:
		var hit := FXHit.new()
		hit.name = "Hit%d" % i
		add_child(hit)
		_hits.append(hit)
	for i in SCORCH_POOL_SIZE:
		var scorch := FXScorch.new()
		scorch.name = "Scorch%d" % i
		add_child(scorch)
		_scorches.append(scorch)
	for i in TEXT_POOL_SIZE:
		var label := Label3D.new()
		label.name = "RewardText%d" % i
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 64
		label.pixel_size = 0.0068
		label.outline_size = 16
		label.outline_modulate = Color(0.07, 0.11, 0.17, 0.9)
		label.modulate = Color(1.0, 0.89, 0.478, 1.0)
		label.shaded = false
		label.no_depth_test = true
		label.visible = false
		add_child(label)
		_texts.append({"label": label, "time": 0.0, "duration": 0.0, "active": false, "base": Vector3.ZERO, "color": Color(1.0, 0.89, 0.478, 1.0), "rise": 0.62, "scale": 0.65, "kind": "reward"})
	for i in LIGHT_POOL_SIZE:
		var light := OmniLight3D.new()
		light.name = "FlashLight%d" % i
		light.light_energy = 0.0
		light.omni_range = 4.0
		light.omni_attenuation = 1.4
		light.light_specular = 0.4
		light.shadow_enabled = false
		light.visible = false
		add_child(light)
		_lights.append(light)
		_light_states.append({"time": 0.0, "life": 0.0, "energy": 0.0})
	_apply_particle_factor()


## Übernimmt die Partikelqualität (low/medium/high/ultra) für alle gepoolten Effekte.
func set_particle_quality(level: String) -> void:
	_particle_level = level if level in GameSettings.PARTICLE_LEVELS else "high"
	_particle_factor = GameSettings.particle_factor(_particle_level)
	if _built:
		_apply_particle_factor()


func _apply_particle_factor() -> void:
	for fx in _explosions:
		fx.set_particle_scale(_particle_factor)
	for hit in _hits:
		hit.set_particle_scale(_particle_factor)


func get_particle_level() -> String:
	return _particle_level


func get_particle_factor() -> float:
	return _particle_factor


func _process(delta: float) -> void:
	advance(delta)


# --- Auslöser ------------------------------------------------------------------

## Artillerieexplosion am Einschlagpunkt: Feuerball im Flächenschadenradius und Brandfleck.
func play_artillery_explosion(pos: Vector3, splash_radius: float) -> void:
	_ensure_built()
	_spawn_explosion(pos, splash_radius, COLOR_ARTILLERY, "artillery", GameData.ARTILLERY_FX_DURATION, 0.18)
	_spawn_scorch(pos, splash_radius * GameData.SCORCH_RADIUS_FACTOR, GameData.SCORCH_DURATION)
	scorches_played += 1
	_update_processing()


## Einschlag eines geworfenen Lichtschwerts: kurzer Leuchtblitz im Flächenschadenradius,
## ohne Brandfleck (die Klinge verbrennt den Schnee nicht wie eine Granate).
func play_sabre_explosion(pos: Vector3, splash_radius: float, color: Color) -> void:
	_ensure_built()
	_spawn_explosion(pos, maxf(splash_radius, 0.6), color, "sabre", 0.32, 0.85)
	_update_processing()


func play_hit(pos: Vector3, ion: bool = false, size: float = 1.0, color: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
	_ensure_built()
	var hit := _hits[_hit_cursor]
	_hit_cursor = (_hit_cursor + 1) % _hits.size()
	hit.play(pos, ion, size, color)
	_last_hit = hit
	hits_played += 1
	_update_processing()


## Todeseffekte je Gegnertyp. Die Originalwerte (Radius, Farbe, Dauer) kommen aus GameData.
## Der AT-AT erhält zusätzlich eine Kette aus vier versetzten Sekundärexplosionen entlang
## des Rumpfes; der AT-ST eine kleinere Nachexplosion.
func play_death(enemy: Enemy) -> Dictionary:
	_ensure_built()
	if enemy == null:
		return {}
	var type := enemy.get_type()
	var fx := GameData.enemy_death_fx(type if not type.is_empty() else "stormtrooper")
	var ground := enemy.global_position
	var basis := enemy.global_transform.basis.orthonormalized()
	var radius := float(fx["radius"])
	var color: Color = fx["color"]
	var duration := float(fx["duration"])
	var kind := str(fx["kind"])
	var body_y := 0.72
	var secondary: Array = []
	match kind:
		"atst":
			body_y = 1.25
			secondary = [
				{"time": 0.07, "offset": Vector3(0.12, 1.15, 0.18), "radius": 0.95, "duration": 0.36, "body_y": 1.1},
			]
		"boss":
			body_y = 1.65
			secondary = [
				{"time": 0.08, "offset": Vector3(0.16, 1.9, -1.65), "radius": 1.55, "duration": 0.46, "body_y": 1.5},
				{"time": 0.20, "offset": Vector3(-0.14, 2.2, -0.45), "radius": 1.95, "duration": 0.50, "body_y": 1.6},
				{"time": 0.32, "offset": Vector3(0.20, 1.5, 0.95), "radius": 1.50, "duration": 0.46, "body_y": 1.2},
				{"time": 0.45, "offset": Vector3(-0.10, 1.0, 1.95), "radius": 1.35, "duration": 0.44, "body_y": 0.9},
			]
		_:
			body_y = 0.72
	_spawn_explosion(ground, radius, color, kind, duration, body_y)
	for entry in secondary:
		var offset_world: Vector3 = basis * (entry["offset"] as Vector3)
		_scheduled.append({
			"time": float(entry["time"]),
			"pos": ground + offset_world,
			"radius": float(entry["radius"]),
			"color": color.lightened(0.06),
			"kind": "atst",
			"duration": float(entry["duration"]),
			"body_y": float(entry["body_y"]),
		})
		boss_bursts_scheduled += 1
	deaths_played += 1
	_death_kinds_played.append(kind)
	_update_processing()
	return fx


## Aufsteigender Belohnungstext (Original: '+12', Dauer 0,9 s, Farbe #ffe37a).
func play_reward(pos: Vector3, text: String) -> void:
	_ensure_built()
	# Mehrere Abschüsse dicht beieinander (Flächenschaden): Texte treppenförmig nach oben
	# versetzen, damit die Belohnungen lesbar bleiben und nicht übereinander liegen.
	var lift := 0.0
	for other in _texts:
		if bool(other["active"]):
			var base: Vector3 = other["base"]
			if absf(base.x - pos.x) < 3.0 and absf(base.z - pos.z) < 2.0:
				lift += 0.46
	if lift > 0.0:
		pos = Vector3(pos.x, pos.y + lift, pos.z)
	var entry: Dictionary = _texts[_text_cursor]
	_text_cursor = (_text_cursor + 1) % _texts.size()
	entry["time"] = 0.0
	entry["duration"] = GameData.REWARD_TEXT_DURATION
	entry["active"] = true
	entry["base"] = pos
	var label: Label3D = entry["label"]
	entry["color"] = Color(1.0, 0.89, 0.478, 1.0)
	entry["rise"] = 0.62
	entry["scale"] = 0.65
	entry["kind"] = "reward"
	label.font_size = 64
	label.pixel_size = 0.0068
	label.text = text
	label.position = pos
	label.modulate = Color(1.0, 0.89, 0.478, 1.0)
	label.scale = Vector3.ONE * 0.65
	label.visible = true
	reward_texts_played += 1
	_update_processing()


## Schadenszahl bei einem Treffer: reine Anzeige, ändert weder Schaden noch Trefferlogik.
func play_damage_number(pos: Vector3, amount: float, color: Color = Color(1.0, 0.97, 0.9, 1.0), critical: bool = false) -> void:
	_ensure_built()
	var value := int(round(amount))
	if value <= 0:
		return
	var entry: Dictionary = _texts[_text_cursor]
	_text_cursor = (_text_cursor + 1) % _texts.size()
	entry["time"] = 0.0
	entry["duration"] = 0.62
	entry["active"] = true
	entry["base"] = pos
	entry["color"] = color
	entry["rise"] = 0.55
	entry["scale"] = 0.55
	entry["kind"] = "damage"
	var label: Label3D = entry["label"]
	label.font_size = 54
	label.pixel_size = 0.0060
	label.text = ("%d!" if critical else "%d") % value
	label.position = pos
	label.modulate = color
	label.scale = Vector3.ONE * 0.55
	label.visible = true
	damage_texts_played += 1
	_update_processing()


func _spawn_explosion(pos: Vector3, radius: float, color: Color, kind: String, duration: float, body_y: float) -> FXExplosion:
	if _lights.is_empty():
		_ensure_built()
	var fx := _explosions[_explosion_cursor]
	_explosion_cursor = (_explosion_cursor + 1) % _explosions.size()
	fx.play(pos, radius, color, kind, duration, body_y)
	_flash_light(pos + Vector3(0.0, 0.45, 0.0), radius, color, duration)
	_last_explosion = fx
	explosions_played += 1
	return fx


## Zündet das nächste freie Blitzlicht: kurzer, weicher Lichtblitz im Explosionsradius.
func _flash_light(pos: Vector3, radius: float, color: Color, duration: float) -> void:
	if _lights.is_empty():
		return
	var light := _lights[_light_cursor]
	var state: Dictionary = _light_states[_light_cursor]
	_light_cursor = (_light_cursor + 1) % _lights.size()
	light.position = pos
	light.light_color = color.lerp(Color(1.0, 0.86, 0.66), 0.35)
	light.omni_range = clampf(radius * 3.0 + 1.8, 2.4, 8.0)
	state["time"] = 0.0
	state["life"] = clampf(duration * 0.7, 0.22, 0.6)
	state["energy"] = clampf(0.8 + radius * 0.55, 0.8, 2.6)
	light.light_energy = float(state["energy"])
	light.visible = true


func _spawn_scorch(pos: Vector3, radius: float, duration: float) -> void:
	var scorch := _scorches[_scorch_cursor]
	_scorch_cursor = (_scorch_cursor + 1) % _scorches.size()
	scorch.play(pos, radius, duration)


# --- Fortschritt ---------------------------------------------------------------

## Bewegt alle aktiven Effekte und startet fällige Nachexplosionen. Öffentlich für Tests.
func advance(delta: float) -> void:
	_ensure_built()
	if delta <= 0.0:
		return
	var any_active := false
	if not _scheduled.is_empty():
		var i := 0
		while i < _scheduled.size():
			var entry: Dictionary = _scheduled[i]
			entry["time"] = float(entry["time"]) - delta
			if float(entry["time"]) <= 0.0:
				_spawn_explosion(entry["pos"], float(entry["radius"]), entry["color"], str(entry["kind"]), float(entry["duration"]), float(entry["body_y"]))
				_scheduled.remove_at(i)
			else:
				i += 1
	for fx in _explosions:
		if fx.is_active():
			fx.advance(delta)
			if fx.is_active():
				any_active = true
	for hit in _hits:
		if hit.is_active():
			hit.advance(delta)
			if hit.is_active():
				any_active = true
	for scorch in _scorches:
		if scorch.is_active():
			scorch.advance(delta)
			if scorch.is_active():
				any_active = true
	for i in _lights.size():
		var state: Dictionary = _light_states[i]
		var life := float(state["life"])
		if life <= 0.0:
			continue
		var lt := float(state["time"]) + delta
		state["time"] = lt
		var light := _lights[i]
		if lt >= life:
			state["life"] = 0.0
			light.light_energy = 0.0
			light.visible = false
			continue
		any_active = true
		var lk := 1.0 - lt / life
		light.light_energy = float(state["energy"]) * lk * lk
	for entry in _texts:
		if not bool(entry["active"]):
			continue
		entry["time"] = float(entry["time"]) + delta
		var dur := float(entry["duration"])
		var t := float(entry["time"])
		var label: Label3D = entry["label"]
		if t >= dur:
			entry["active"] = false
			label.visible = false
			continue
		any_active = true
		var k := clampf(t / maxf(dur, 0.01), 0.0, 1.0)
		var base: Vector3 = entry["base"]
		var rise := float(entry.get("rise", 0.62))
		var start_scale := float(entry.get("scale", 0.65))
		var col: Color = entry.get("color", Color(1.0, 0.89, 0.478, 1.0))
		label.position = base + Vector3(0.0, rise * k, 0.0)
		label.modulate = Color(col.r, col.g, col.b, 1.0 - k * k)
		label.scale = Vector3.ONE * (start_scale + (1.0 - start_scale) * smoothstep(0.0, 0.25, k))
	if not _scheduled.is_empty():
		any_active = true
	if not any_active:
		set_process(false)


func _update_processing() -> void:
	var should_process := has_active_effects()
	set_process(should_process)


# --- Aufräumen und Abfragen ------------------------------------------------------

## Stoppt alle Effekte sofort (z. B. bei Neustart, Niederlage oder Rückkehr ins Menü).
func clear_all() -> void:
	_ensure_built()
	_scheduled.clear()
	for fx in _explosions:
		fx.stop()
	for hit in _hits:
		hit.stop()
	for scorch in _scorches:
		scorch.stop()
	for entry in _texts:
		entry["active"] = false
		(entry["label"] as Label3D).visible = false
	for i in _lights.size():
		_light_states[i]["life"] = 0.0
		_lights[i].light_energy = 0.0
		_lights[i].visible = false
	_last_explosion = null
	_last_hit = null
	set_process(false)


func has_active_effects() -> bool:
	if not _scheduled.is_empty():
		return true
	for state in _light_states:
		if float(state["life"]) > 0.0:
			return true
	for fx in _explosions:
		if fx.is_active():
			return true
	for hit in _hits:
		if hit.is_active():
			return true
	for scorch in _scorches:
		if scorch.is_active():
			return true
	for entry in _texts:
		if bool(entry["active"]):
			return true
	return false


func active_explosion_count() -> int:
	var count := 0
	for fx in _explosions:
		if fx.is_active():
			count += 1
	return count


func active_hit_count() -> int:
	var count := 0
	for hit in _hits:
		if hit.is_active():
			count += 1
	return count


func active_scorch_count() -> int:
	var count := 0
	for scorch in _scorches:
		if scorch.is_active():
			count += 1
	return count


func active_text_count() -> int:
	var count := 0
	for entry in _texts:
		if bool(entry["active"]):
			count += 1
	return count


func scheduled_count() -> int:
	return _scheduled.size()


func get_last_explosion() -> FXExplosion:
	return _last_explosion


func get_light_pool_size() -> int:
	return _lights.size()


func active_light_count() -> int:
	var count := 0
	for state in _light_states:
		if float(state["life"]) > 0.0:
			count += 1
	return count


func get_last_hit() -> FXHit:
	return _last_hit


func get_death_kinds_played() -> Array[String]:
	return _death_kinds_played.duplicate()


func get_text_at(index: int) -> Label3D:
	if index < 0 or index >= _texts.size():
		return null
	return _texts[index]["label"] as Label3D