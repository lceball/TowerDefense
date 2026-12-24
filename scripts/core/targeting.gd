class_name Targeting
extends RefCounted
## Target selection helpers for towers. Kept as pure static functions so they stay
## easy to test and can be extended later (e.g. strongest, nearest, lowest health).


## Gemeinsamer Kandidaten-Cache je Physik-Tick: alle Türme teilen sich die Gruppenabfrage,
## statt bei jeder Zielerfassung (10 Hz je Turm) eine neue Knotenliste zu kopieren.
## Gegner melden Gruppenänderungen über invalidate_cache(); außerhalb von Physik-Ticks
## (Tests, direkte Aufrufe) wird ohne Cache abgefragt.
static var _cache_frame: int = -1
static var _cache_tree: int = 0
static var _cache_group: String = ""
static var _cache_list: Array = []


static func invalidate_cache() -> void:
	_cache_frame = -1
	_cache_list = []


static func candidates(tree: SceneTree, group: String) -> Array:
	if tree == null:
		return []
	if not Engine.is_in_physics_frame():
		return tree.get_nodes_in_group(group)
	var frame := Engine.get_physics_frames()
	var tree_id := tree.get_instance_id()
	if frame != _cache_frame or tree_id != _cache_tree or group != _cache_group or _cache_list.is_empty():
		_cache_frame = frame
		_cache_tree = tree_id
		_cache_group = group
		_cache_list = tree.get_nodes_in_group(group)
	return _cache_list


## Returns the living enemy in range that is furthest along the path ("first" strategy).
## min_range excludes enemies that are closer than that (artillery). 0 disables it.
static func select_first(candidates: Array, origin: Vector3, attack_range: float, min_range: float = 0.0) -> Enemy:
	var best: Enemy = null
	var best_progress := -INF
	var range_squared := attack_range * attack_range
	var min_squared := min_range * min_range
	for entry in candidates:
		if entry == null or not is_instance_valid(entry):
			continue
		var enemy := entry as Enemy
		if enemy == null or not enemy.is_alive():
			continue
		# Fortschritt zuerst prüfen: die meisten Kandidaten scheiden ohne Positionsabfrage aus.
		if enemy.progress <= best_progress:
			continue
		var offset := enemy.global_position - origin
		offset.y = 0.0
		var distance_squared := offset.length_squared()
		if distance_squared > range_squared:
			continue
		if min_squared > 0.0 and distance_squared < min_squared:
			continue
		best_progress = enemy.progress
		best = enemy
	return best


## True when the enemy is alive, inside the attack range and outside the minimum range.
static func is_in_range(enemy: Enemy, origin: Vector3, attack_range: float, min_range: float = 0.0) -> bool:
	if enemy == null or not is_instance_valid(enemy) or not enemy.is_alive():
		return false
	var offset := enemy.global_position - origin
	offset.y = 0.0
	var distance_squared := offset.length_squared()
	if distance_squared > attack_range * attack_range:
		return false
	if min_range > 0.0 and distance_squared < min_range * min_range:
		return false
	return true
