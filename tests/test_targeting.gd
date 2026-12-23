extends TestCase
## Tests for the targeting helpers, including the minimum range (Jedi melee reach).

const ENEMY_SCENE := preload("res://scenes/enemies/enemy_basic.tscn")

var _path: Path3D


func before_each() -> void:
	_path = Path3D.new()
	var curve := Curve3D.new()
	curve.add_point(Vector3(0, 0, 0))
	curve.add_point(Vector3(0, 0, 30))
	_path.curve = curve
	root.add_child(_path)


func after_each() -> void:
	root.remove_child(_path)
	_path.free()


func _spawn_enemy_at(distance: float) -> Enemy:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	_path.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.activate()
	enemy.progress = distance
	return enemy


func test_min_range_excludes_enemies_that_are_too_close() -> void:
	var near := _spawn_enemy_at(3.0)
	var far := _spawn_enemy_at(8.0)
	var origin := Vector3.ZERO
	check(Targeting.select_first([near, far], origin, 10.0, 5.0) == far, "near enemy is inside the minimum range")
	check(not Targeting.is_in_range(near, origin, 10.0, 5.0))
	check(Targeting.is_in_range(far, origin, 10.0, 5.0))


func test_min_range_zero_keeps_the_original_first_target_choice() -> void:
	var near := _spawn_enemy_at(3.0)
	var far := _spawn_enemy_at(8.0)
	check(Targeting.select_first([near, far], Vector3.ZERO, 10.0) == far)
	check(Targeting.select_first([near, far], Vector3.ZERO, 10.0, 0.0) == far)
	check(Targeting.is_in_range(near, Vector3.ZERO, 10.0))


func test_enemy_within_min_range_alone_gives_no_target() -> void:
	var near := _spawn_enemy_at(3.0)
	check_null(Targeting.select_first([near], Vector3.ZERO, 10.0, 5.0))
	check(Targeting.select_first([near], Vector3.ZERO, 10.0, 2.0) == near, "2 m minimum allows a 3 m target")


func test_range_limit_and_invalid_entries() -> void:
	var near := _spawn_enemy_at(4.0)
	var outside := _spawn_enemy_at(12.0)
	check_null(Targeting.select_first([outside], Vector3.ZERO, 10.0, 0.0), "outside the maximum range")
	check_null(Targeting.select_first([null, near, null], Vector3.ZERO, 2.0, 0.0), "target is outside the range")
	check_null(Targeting.select_first([], Vector3.ZERO, 10.0))
	check(not Targeting.is_in_range(null, Vector3.ZERO, 10.0))
	outside.take_damage(1000.0)
	check_null(Targeting.select_first([outside], Vector3.ZERO, 20.0), "dead enemies must be ignored")
	check(not Targeting.is_in_range(outside, Vector3.ZERO, 20.0))


func test_height_does_not_matter_for_range_checks() -> void:
	var near := _spawn_enemy_at(4.0)
	var raised_origin := Vector3(0.0, 20.0, 0.0)
	check(Targeting.is_in_range(near, raised_origin, 5.0), "range is measured on the ground plane")
	check(Targeting.select_first([near], raised_origin, 5.0) == near)
