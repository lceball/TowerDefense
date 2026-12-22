class_name BuildSpot
extends StaticBody3D
## A free building pad on the map. The player selects it with a mouse click and
## the game places a tower on it. Collision layer 1 makes it clickable by the camera ray.

var spot_index: int = 0
var tower: Tower = null

var _highlight: MeshInstance3D


func _ready() -> void:
	_highlight = get_node_or_null("Highlight") as MeshInstance3D
	set_highlighted(false)


func is_occupied() -> bool:
	return tower != null and is_instance_valid(tower)


func occupy(tower_node: Tower) -> void:
	tower = tower_node
	set_highlighted(false)


func set_highlighted(enabled: bool) -> void:
	if _highlight != null:
		# Auf einem belegten Platz zeigt der Turm selbst seinen Auswahlring.
		_highlight.visible = enabled and not is_occupied()


## Gibt den Bauplatz für eine neue Schlacht wieder frei.
func release() -> void:
	tower = null
	set_highlighted(false)


func get_display_name() -> String:
	return "Bauplatz %d" % (spot_index + 1)
