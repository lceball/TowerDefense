extends TestCase
## Tests for pooled projectiles: flight, impact, damage and reuse.

const ENEMY_SCENE := preload("res://scenes/enemies/enemy_basic.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectiles/projectile_basic.tscn")

var _path: Path3D
var _pool: ProjectilePool


func before_each() -> void:
	_path = Path3D.new()
	var curve := Curve3D.new()
	curve.add_point(Vector3(0, 0, 0))
	curve.add_point(Vector3(0, 0, 10))
	_path.curve = curve
	root.add_child(_path)
	_pool = ProjectilePool.new()
	_pool.projectile_scene = PROJECTILE_SCENE
	_pool.initial_size = 3
	_pool.projectile_speed = 20.0
	root.add_child(_pool)


func after_each() -> void:
	root.remove_child(_pool)
	_pool.free()
	root.remove_child(_path)
	_path.free()


func _spawn_enemy_at(z: float) -> Enemy:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	_path.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.activate()
	enemy.progress = z
	return enemy


func test_fire_reuses_pooled_projectile() -> void:
	var enemy := _spawn_enemy_at(5.0)
	var first := _pool.fire(Vector3(0, 1, 0), enemy, 10.0)
	check_not_null(first)
	check(first.is_inside_tree(), "an active projectile must be in the scene tree")
	check_eq(_pool.active_count(), 1)
	check_eq(_pool.created_count(), 3, "prewarmed projectiles should be used")
	first.advance(10.0)
	check(not first.is_active(), "projectile should expire after the hit")
	check_eq(_pool.active_count(), 0)
	check_eq(enemy.health, 50.0)

	var second := _pool.fire(Vector3(0, 1, 0), enemy, 10.0)
	check(second == first, "pool should hand out the same projectile again")
	check_eq(_pool.created_count(), 3, "no new projectile should be created")


func test_projectile_hits_target_and_deals_damage() -> void:
	var enemy := _spawn_enemy_at(5.0)
	var projectile := _pool.fire(Vector3(0, 1, 0), enemy, 18.0)
	var hits := [0]
	projectile.hit.connect(func(_target: Enemy, _dmg: float) -> void: hits[0] += 1)
	for i in 30:  # 0.5 s at 20 m/s covers 10 m
		projectile.advance(1.0 / 60.0)
	check_almost_eq(enemy.health, 42.0)
	check_eq(hits[0], 1)
	check(not projectile.is_active())
	check_eq(_pool.active_count(), 0)


func test_projectile_expires_when_target_dies_in_flight() -> void:
	var enemy := _spawn_enemy_at(30.0)
	var projectile := _pool.fire(Vector3(0, 1, 0), enemy, 18.0)
	var expired := [0]
	projectile.expired.connect(func(_p: Projectile) -> void: expired[0] += 1)
	enemy.take_damage(1000.0)
	projectile.advance(1.0 / 60.0)
	check(not projectile.is_active())
	check_eq(expired[0], 1)
	check_eq(_pool.active_count(), 0)
	check_eq(enemy.health, 0.0)


func test_projectile_expires_when_target_is_deactivated() -> void:
	var enemy := _spawn_enemy_at(8.0)
	var projectile := _pool.fire(Vector3(0, 1, 0), enemy, 18.0)
	enemy.advance(10.0)  # reaches the goal and becomes inactive
	projectile.advance(1.0 / 60.0)
	check(not projectile.is_active())
	check_eq(_pool.active_count(), 0)
	check_eq(enemy.health, 60.0)


func test_fire_without_target_returns_null() -> void:
	check_null(_pool.fire(Vector3(0, 1, 0), null, 18.0))
	check_eq(_pool.active_count(), 0)
