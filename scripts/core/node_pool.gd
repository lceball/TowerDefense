class_name NodePool
extends RefCounted
## Reusable pool for nodes. Acquired nodes are added to the parent, released nodes are
## removed from the tree and kept for the next acquire call.

var created_count: int = 0

var _factory: Callable
var _parent: Node
var _available: Array[Node] = []
var _active: Array[Node] = []


func _init(factory: Callable, parent: Node, initial_size: int = 0) -> void:
	_factory = factory
	_parent = parent
	for i in initial_size:
		_available.append(_create_node())


func acquire() -> Node:
	var node: Node
	if _available.is_empty():
		node = _create_node()
	else:
		node = _available.pop_back()
	_active.append(node)
	_parent.add_child(node)
	return node


func release(node: Node) -> void:
	var index := _active.find(node)
	if index == -1:
		return
	_active.remove_at(index)
	if node.get_parent() == _parent:
		_parent.remove_child(node)
	_available.append(node)


func active_count() -> int:
	return _active.size()


func available_count() -> int:
	return _available.size()


func active_nodes() -> Array[Node]:
	return _active.duplicate()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		# Idle nodes are not in the scene tree, so nobody else can free them.
		for node in _available:
			if is_instance_valid(node) and node.get_parent() == null:
				node.free()
		_available.clear()


func _create_node() -> Node:
	var node: Node = _factory.call()
	created_count += 1
	return node
