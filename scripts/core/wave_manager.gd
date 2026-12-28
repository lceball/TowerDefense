class_name WaveManager
extends Node
## Drives enemy waves. Both modes use the same completion logic:
## - Wave definitions (set_wave_definitions): the original ten named waves with typed spawn
##   groups. Emits enemy_type_spawn_requested for every spawned enemy.
## - Scaling mode (default, no definitions): simple growing waves of the first Godot
##   prototype. Emits enemy_spawn_requested with health and speed multipliers.

signal wave_started(wave_number: int, enemy_count: int)
signal enemy_spawn_requested(wave_number: int, health_multiplier: float, speed_multiplier: float)
signal enemy_type_spawn_requested(wave_number: int, enemy_type: String)
signal wave_completed(wave_number: int)

@export var base_enemy_count: int = 6
@export var enemies_added_per_wave: int = 2
@export var base_spawn_interval: float = 0.9
@export var minimum_spawn_interval: float = 0.3
@export var interval_reduction_per_wave: float = 0.05
@export var health_growth_per_wave: float = 0.25
@export var speed_growth_per_wave: float = 0.04
@export var max_speed_multiplier: float = 1.5

var current_wave: int = 0

var _active: bool = false
var _to_spawn: int = 0
var _spawned: int = 0
var _alive: int = 0
var _spawn_timer: float = 0.0

# Mode with original wave definitions.
var _definitions: Array = []
var _queue: Array[Dictionary] = []
var _spawn_clock: float = 0.0
## Route des zuletzt gespawnten Gegners (vor enemy_type_spawn_requested gesetzt).
var _last_spawn_route: String = RouteData.DEFAULT_ROUTE
var _queue_order: int = 0


func _physics_process(delta: float) -> void:
	advance(delta)


# --- Wave definitions (original game) ---------------------------------------

## Activates the original named waves. Each entry:
## { "label": String, "spawn": [ { "type": String, "count": int, "interval": float, "delay": float? } ] }.
func set_wave_definitions(definitions: Array) -> void:
	if _active:
		return
	_definitions = definitions
	reset()


func uses_definitions() -> bool:
	return not _definitions.is_empty()


func total_waves() -> int:
	return _definitions.size()


## Label of wave 1..total_waves, or "" when the wave does not exist.
## Routenverteilung einer Welle als { route_id: count } (nur Definitionsmodus).
func route_counts_for_wave(wave_number: int) -> Dictionary:
	var counts := {}
	for rid in RouteData.ORDER:
		counts[rid] = 0
	if not uses_definitions() or wave_number < 1 or wave_number > _definitions.size():
		return counts
	return RouteData.wave_route_counts(_definitions[wave_number - 1])


## Route des zuletzt über enemy_type_spawn_requested gemeldeten Gegners.
func get_last_spawn_route() -> String:
	return _last_spawn_route


func get_wave_label(wave_number: int) -> String:
	if wave_number < 1 or wave_number > _definitions.size():
		return ""
	var definition: Dictionary = _definitions[wave_number - 1]
	return str(definition.get("label", ""))


## Vollständige Wellendefinition 1..total_waves (leer außerhalb); für Wellenvorschau.
func get_wave_definition(wave_number: int) -> Dictionary:
	if wave_number < 1 or wave_number > _definitions.size():
		return {}
	return _definitions[wave_number - 1] as Dictionary


func get_next_wave_label() -> String:
	return get_wave_label(current_wave + 1)


func current_wave_label() -> String:
	return get_wave_label(current_wave)


func has_more_waves() -> bool:
	if uses_definitions():
		return current_wave < _definitions.size()
	return true


# --- Wave scaling (legacy mode) ---------------------------------------------

func enemy_count_for_wave(wave_number: int) -> int:
	if uses_definitions():
		if wave_number < 1 or wave_number > _definitions.size():
			return 0
		var total := 0
		for group in _definitions[wave_number - 1].get("spawn", []):
			total += int(group.get("count", 0))
		return total
	return base_enemy_count + enemies_added_per_wave * maxi(0, wave_number - 1)


func spawn_interval_for_wave(wave_number: int) -> float:
	var interval := base_spawn_interval - interval_reduction_per_wave * maxi(0, wave_number - 1)
	return maxf(minimum_spawn_interval, interval)


func health_multiplier_for_wave(wave_number: int) -> float:
	return 1.0 + health_growth_per_wave * maxi(0, wave_number - 1)


func speed_multiplier_for_wave(wave_number: int) -> float:
	return minf(max_speed_multiplier, 1.0 + speed_growth_per_wave * maxi(0, wave_number - 1))


# --- Wave control -----------------------------------------------------------

func start_next_wave() -> bool:
	if _active:
		return false
	if uses_definitions() and current_wave >= _definitions.size():
		return false
	current_wave += 1
	_active = true
	_to_spawn = enemy_count_for_wave(current_wave)
	_spawned = 0
	_alive = 0
	_spawn_timer = 0.0
	_spawn_clock = 0.0
	_queue.clear()
	_queue_order = 0
	_last_spawn_route = RouteData.DEFAULT_ROUTE
	if uses_definitions():
		_build_spawn_queue(current_wave)
	wave_started.emit(current_wave, _to_spawn)
	return true


func reset() -> void:
	current_wave = 0
	_active = false
	_to_spawn = 0
	_spawned = 0
	_alive = 0
	_spawn_timer = 0.0
	_spawn_clock = 0.0
	_queue.clear()
	_queue_order = 0
	_last_spawn_route = RouteData.DEFAULT_ROUTE


## Stellt den Stand eines sicheren Checkpoints zwischen zwei Wellen her: keine aktive
## Welle, current_wave = Anzahl bereits abgeschlossener Wellen. Der nächste
## start_next_wave()-Aufruf startet genau Welle completed_waves + 1 (keine Doppelwelle).
func restore_completed_waves(completed_waves: int) -> void:
	reset()
	var limit := maxi(0, _definitions.size() - 1) if uses_definitions() else 1000000
	current_wave = clampi(completed_waves, 0, limit)


func abort() -> void:
	_active = false
	_to_spawn = _spawned
	_alive = 0
	_spawn_timer = 0.0
	_queue.clear()


## Fügt einer laufenden Welle zusätzliche Gegnergruppen hinzu (dynamisches Ereignis
## "Feindliche Verstärkung"). Die Gegner laufen über die normale Spawn-Queue und den
## bestehenden Pool; _to_spawn wächst mit, damit Wellenabschluss und Fortschritt stimmen.
## entries: [{ type, count, interval?, delay? }]. Gibt die Anzahl neuer Gegner zurück.
func queue_reinforcements(route: String, entries: Array) -> int:
	if not _active or not uses_definitions():
		return 0
	var route_id := RouteData.normalize(route)
	var added := 0
	for raw_entry in entries:
		if not raw_entry is Dictionary:
			continue
		var entry: Dictionary = raw_entry
		var enemy_type := str(entry.get("type", ""))
		if not GameData.is_enemy_type(enemy_type):
			continue
		var count := int(entry.get("count", 0))
		var interval := float(entry.get("interval", 1.0))
		var delay := float(entry.get("delay", 0.0))
		for i in count:
			_queue.append({"time": _spawn_clock + delay + float(i) * interval, "type": enemy_type, "route": route_id, "order": _queue_order})
			_queue_order += 1
			added += 1
	if added > 0:
		_to_spawn += added
		_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var time_a := float(a["time"])
			var time_b := float(b["time"])
			if not is_equal_approx(time_a, time_b):
				return time_a < time_b
			return int(a["order"]) < int(b["order"])
		)
	return added


func is_wave_active() -> bool:
	return _active


func get_enemies_remaining() -> int:
	return (_to_spawn - _spawned) + _alive


func get_spawned_count() -> int:
	return _spawned


func get_total_to_spawn() -> int:
	return _to_spawn


## Share of the current wave that is already dealt with, 0..1 (original: waveProgress).
func wave_progress() -> float:
	if not _active or _to_spawn <= 0:
		return 0.0
	return clampf(1.0 - float(get_enemies_remaining()) / float(_to_spawn), 0.0, 1.0)


func advance(delta: float) -> void:
	if not _active:
		return
	if uses_definitions():
		_advance_definitions(delta)
	else:
		_advance_scaling(delta)


func notify_enemy_resolved() -> void:
	if not _active or _alive <= 0:
		return
	_alive -= 1
	_check_completion()


func _build_spawn_queue(wave_number: int) -> void:
	var definition: Dictionary = _definitions[wave_number - 1]
	for group in definition.get("spawn", []):
		var enemy_type := str(group.get("type", ""))
		var count := int(group.get("count", 0))
		var interval := float(group.get("interval", 1.0))
		var delay := float(group.get("delay", 0.0))
		for i in count:
			# Route deterministisch je Gruppe: feste "route" oder reihum "routes".
			var route_id := RouteData.route_for_group(group, i)
			_queue.append({"time": delay + float(i) * interval, "type": enemy_type, "route": route_id, "order": _queue_order})
			_queue_order += 1
	_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var time_a := float(a["time"])
		var time_b := float(b["time"])
		if not is_equal_approx(time_a, time_b):
			return time_a < time_b
		return int(a["order"]) < int(b["order"])
	)


func _advance_definitions(delta: float) -> void:
	_spawn_clock += delta
	while not _queue.is_empty() and float(_queue[0]["time"]) <= _spawn_clock:
		var entry: Dictionary = _queue.pop_front()
		_spawned += 1
		_alive += 1
		_last_spawn_route = RouteData.normalize(str(entry.get("route", RouteData.DEFAULT_ROUTE)))
		enemy_type_spawn_requested.emit(current_wave, str(entry["type"]))
	_check_completion()


func _advance_scaling(delta: float) -> void:
	if _spawned < _to_spawn:
		_spawn_timer -= delta
		var interval := spawn_interval_for_wave(current_wave)
		var health_mult := health_multiplier_for_wave(current_wave)
		var speed_mult := speed_multiplier_for_wave(current_wave)
		while _spawn_timer <= 0.0 and _spawned < _to_spawn:
			_spawned += 1
			_alive += 1
			_spawn_timer += interval
			enemy_spawn_requested.emit(current_wave, health_mult, speed_mult)
	_check_completion()


func _check_completion() -> void:
	if _active and _spawned >= _to_spawn and _alive <= 0:
		_active = false
		wave_completed.emit(current_wave)
