extends TestCase
## Tests for the generic node pool used for enemies and projectiles.

var _holder: Node3D


func before_each() -> void:
	_holder = Node3D.new()
	root.add_child(_holder)


func after_each() -> void:
	root.remove_child(_holder)
	_holder.free()


func _make_pool(initial := 0) -> NodePool:
	var factory := func() -> Node:
		return Node3D.new()
	return NodePool.new(factory, _holder, initial)


func test_prewarm_creates_idle_nodes() -> void:
	var pool := _make_pool(3)
	check_eq(pool.available_count(), 3)
	check_eq(pool.active_count(), 0)
	check_eq(pool.created_count, 3)
	check_eq(_holder.get_child_count(), 0)


func test_acquire_adds_node_to_parent() -> void:
	var pool := _make_pool(2)
	var node: Node = pool.acquire()
	check_not_null(node)
	check_eq(node.get_parent(), _holder)
	check_eq(pool.active_count(), 1)
	check_eq(pool.available_count(), 1)


func test_release_removes_node_from_parent_and_reuses_it() -> void:
	var pool := _make_pool(1)
	var first: Node = pool.acquire()
	pool.release(first)
	check_eq(first.get_parent(), null)
	check_eq(pool.active_count(), 0)
	check_eq(pool.available_count(), 1)
	var second: Node = pool.acquire()
	check(second == first, "pool should hand out the same instance again")


func test_pool_grows_when_empty() -> void:
	var pool := _make_pool(0)
	var first: Node = pool.acquire()
	var second: Node = pool.acquire()
	check(first != second, "two active nodes must be different instances")
	check_eq(pool.created_count, 2)
	check_eq(pool.active_count(), 2)
	pool.release(first)
	pool.release(second)
	check_eq(pool.available_count(), 2)


func test_double_release_is_ignored() -> void:
	var pool := _make_pool(1)
	var node: Node = pool.acquire()
	pool.release(node)
	pool.release(node)
	check_eq(pool.available_count(), 1)
	check_eq(pool.active_count(), 0)
	var again: Node = pool.acquire()
	check(again == node)
	check_eq(pool.active_count(), 1)


func test_release_of_foreign_node_is_ignored() -> void:
	var pool := _make_pool(1)
	var foreign := Node3D.new()
	_holder.add_child(foreign)
	pool.release(foreign)
	check_eq(pool.available_count(), 1)
	check_eq(pool.active_count(), 0)
	check_eq(foreign.get_parent(), _holder)
