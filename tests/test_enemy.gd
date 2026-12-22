extends TestCase
## Tests for enemy movement along the path, damage and pooled reuse.

const ENEMY_SCENE := preload("res://scenes/enemies/enemy_basic.tscn")

var _path: Path3D
var _enemy: Enemy


func before_each() -> void:
	_path = Path3D.new()
	var curve := Curve3D.new()
	curve.add_point(Vector3(0, 0, 0))
	curve.add_point(Vector3(0, 0, 10))
	_path.curve = curve
	root.add_child(_path)
	_enemy = ENEMY_SCENE.instantiate() as Enemy
	_path.add_child(_enemy)
	_enemy.set_physics_process(false)
	_enemy.activate()


func after_each() -> void:
	root.remove_child(_path)
	_path.free()


func test_activate_sets_full_health_and_speed() -> void:
	check_eq(_enemy.health, 60.0)
	check_eq(_enemy.max_health, 60.0)
	check_almost_eq(_enemy.move_speed, 2.2)
	check(_enemy.is_alive(), "enemy should be alive after activate")
	check_almost_eq(_enemy.progress, 0.0)
	check(_enemy.is_in_group("enemies"), "enemy must be in the enemies group for targeting")


func test_advance_moves_along_path() -> void:
	_enemy.advance(1.0)
	check_almost_eq(_enemy.progress, 2.2, 0.01)
	_enemy.advance(1.0)
	check_almost_eq(_enemy.progress, 4.4, 0.01)
	check_almost_eq(_enemy.global_position.z, 4.4, 0.05)


func test_reaches_goal_at_path_end_and_emits_once() -> void:
	var reached := [0]
	_enemy.reached_goal.connect(func(_enemy_ref: Enemy) -> void: reached[0] += 1)
	_enemy.advance(10.0)
	check_eq(reached[0], 1)
	check(not _enemy.is_alive(), "enemy should be inactive after reaching the goal")
	check_almost_eq(_enemy.progress, 10.0, 0.01)
	_enemy.advance(10.0)
	check_eq(reached[0], 1, "reached_goal must fire only once")


func test_take_damage_reduces_health_and_dies_at_zero() -> void:
	var died: Array[Enemy] = []
	_enemy.died.connect(func(enemy_ref: Enemy) -> void: died.append(enemy_ref))
	_enemy.take_damage(20.0)
	check_eq(_enemy.health, 40.0)
	check(_enemy.is_alive())
	check_eq(died.size(), 0)
	_enemy.take_damage(40.0)
	check_eq(_enemy.health, 0.0)
	check(not _enemy.is_alive())
	check_eq(died.size(), 1)
	check(died[0] == _enemy)
	_enemy.take_damage(10.0)
	check_eq(_enemy.health, 0.0, "dead enemies must ignore further damage")
	check_eq(died.size(), 1, "died must fire only once")
	check_eq(_enemy.reward, 12)
	check_eq(_enemy.damage_to_base, 1)


func test_dead_enemy_stops_moving() -> void:
	_enemy.advance(1.0)
	var progress_before: float = _enemy.progress
	_enemy.take_damage(100.0)
	_enemy.advance(1.0)
	check_almost_eq(_enemy.progress, progress_before)


func test_enemy_at_goal_deals_damage_once() -> void:
	var reached := [0]
	_enemy.reached_goal.connect(func(_enemy_ref: Enemy) -> void: reached[0] += 1)
	_enemy.advance(10.0)
	_enemy.take_damage(5.0)
	check_eq(_enemy.health, 60.0, "enemy at the goal should be inactive")
	check_eq(reached[0], 1)


func test_activate_applies_multipliers_and_resets_for_reuse() -> void:
	_enemy.activate(1.5, 1.2)
	check_almost_eq(_enemy.max_health, 90.0)
	check_almost_eq(_enemy.health, 90.0)
	check_almost_eq(_enemy.move_speed, 2.64)
	_enemy.advance(1.0)
	_enemy.take_damage(30.0)
	_enemy.deactivate()
	check(not _enemy.is_alive())
	_enemy.activate()
	check_almost_eq(_enemy.health, 60.0)
	check_almost_eq(_enemy.max_health, 60.0)
	check_almost_eq(_enemy.move_speed, 2.2)
	check_almost_eq(_enemy.progress, 0.0)
	check(_enemy.is_alive())
