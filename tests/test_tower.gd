extends TestCase
## Tests for enemy targeting and automatic tower attacks.

const ENEMY_SCENE := preload("res://scenes/enemies/enemy_basic.tscn")
const TOWER_SCENE := preload("res://scenes/towers/tower_basic.tscn")

var _path: Path3D
var _tower: Tower


func before_each() -> void:
	_path = Path3D.new()
	var curve := Curve3D.new()
	curve.add_point(Vector3(0, 0, 0))
	curve.add_point(Vector3(0, 0, 30))
	_path.curve = curve
	root.add_child(_path)
	_tower = TOWER_SCENE.instantiate() as Tower
	root.add_child(_tower)
	_tower.position = Vector3(0, 0, 2)
	_tower.set_physics_process(false)


func after_each() -> void:
	root.remove_child(_tower)
	_tower.free()
	root.remove_child(_path)
	_path.free()


func _spawn_enemy_at(z: float) -> Enemy:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	_path.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.activate()
	enemy.progress = z
	return enemy


func test_targeting_selects_furthest_enemy_in_range() -> void:
	var near := _spawn_enemy_at(4.0)
	var far := _spawn_enemy_at(6.0)
	_spawn_enemy_at(8.0)  # out of range (tower range 5.2, distance 6)
	var target := _tower.find_target()
	check_not_null(target)
	check(target == far, "tower should prefer the enemy furthest along the path")
	check(near.is_alive())


func test_targeting_moves_on_after_current_target_dies() -> void:
	var near := _spawn_enemy_at(4.0)
	var far := _spawn_enemy_at(6.0)
	check(_tower.find_target() == far)
	far.take_damage(1000.0)
	var target := _tower.find_target()
	check(target == near, "dead enemies must be ignored")
	near.take_damage(1000.0)
	check_null(_tower.find_target(), "no living enemy in range should give no target")


func test_targeting_helper_ignores_null_entries() -> void:
	var near := _spawn_enemy_at(4.0)
	var candidates: Array = [null, near, null]
	var target := Targeting.select_first(candidates, _tower.global_position, _tower.attack_range)
	check(target == near)
	check_null(Targeting.select_first([], _tower.global_position, _tower.attack_range))


func test_tower_fires_at_configured_rate() -> void:
	var enemy := _spawn_enemy_at(4.0)
	var shots: Array[Dictionary] = []
	_tower.fire_requested.connect(
		func(origin: Vector3, target: Enemy, dmg: float) -> void:
			shots.append({"origin": origin, "target": target, "damage": dmg})
	)
	for i in 180:  # 3 seconds at 60 Hz
		_tower.advance(1.0 / 60.0)
	check_eq(shots.size(), 4, "1.2 shots per second over 3 seconds")
	check(shots[0]["target"] == enemy)
	check_almost_eq(shots[0]["damage"], 20.0)
	var origin: Vector3 = shots[0]["origin"]
	check(origin.y > 1.0, "projectile should start at the turret muzzle")
	check(origin.distance_to(_tower.global_position) < 2.5, "muzzle should be close to the tower")


func test_tower_does_not_fire_without_target() -> void:
	var fired := [0]
	_tower.fire_requested.connect(func(_o: Vector3, _t: Enemy, _d: float) -> void: fired[0] += 1)
	for i in 120:
		_tower.advance(1.0 / 60.0)
	check_eq(fired[0], 0)
	check_null(_tower.get_target())


func test_tower_stops_firing_when_target_leaves_range() -> void:
	var enemy := _spawn_enemy_at(4.0)
	var fired := [0]
	_tower.fire_requested.connect(func(_o: Vector3, _t: Enemy, _d: float) -> void: fired[0] += 1)
	for i in 60:
		_tower.advance(1.0 / 60.0)
	check_eq(fired[0], 2, "two shots within the first second")
	enemy.progress = 14.0  # moved out of range
	for i in 180:
		_tower.advance(1.0 / 60.0)
	check_eq(fired[0], 2, "no shots after the target left the range")
	check_null(_tower.get_target())


func test_tower_acquires_new_target_after_current_dies() -> void:
	var near := _spawn_enemy_at(4.0)
	var far := _spawn_enemy_at(6.0)
	var targets: Array[Enemy] = []
	_tower.fire_requested.connect(func(_o: Vector3, target: Enemy, _d: float) -> void: targets.append(target))
	_tower.advance(1.0 / 60.0)
	check_eq(targets.size(), 1)
	check(targets[0] == far)
	far.take_damage(1000.0)
	for i in 70:  # more than one second: cooldown and think interval expire
		_tower.advance(1.0 / 60.0)
	check(_tower.get_target() == near, "tower should switch to the next valid enemy")
	check_eq(targets.size(), 2)
	check(targets[1] == near)
