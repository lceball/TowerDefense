class_name PrototypeMap
extends Node3D
## First playable map. The enemy path is defined once in WAYPOINTS and feeds both
## the native Path3D curve (for PathFollow3D) and the visible placeholder tiles.

const PATH_Y := 0.08
const PATH_WIDTH := 1.8
const PATH_TILE_HEIGHT := 0.08
const PATH_COLOR := Color(0.72, 0.63, 0.48, 1.0)
const WAYPOINTS: Array[Vector3] = [
	Vector3(-15.5, PATH_Y, -3.5),
	Vector3(-7.0, PATH_Y, -3.5),
	Vector3(-7.0, PATH_Y, 3.5),
	Vector3(0.0, PATH_Y, 3.5),
	Vector3(0.0, PATH_Y, -3.5),
	Vector3(7.0, PATH_Y, -3.5),
	Vector3(7.0, PATH_Y, 3.5),
	Vector3(13.2, PATH_Y, 3.5),
]

@onready var path: Path3D = $Path
@onready var path_visual: Node3D = $PathVisual
@onready var spots_root: Node3D = $Spots
@onready var base_core: Node3D = $Base/Core

var build_spots: Array[BuildSpot] = []


func _ready() -> void:
	_collect_build_spots()
	_build_path_curve()
	_build_path_visual()


func _process(delta: float) -> void:
	if base_core != null:
		base_core.rotate_y(delta * 0.7)


func get_spawn_position() -> Vector3:
	return WAYPOINTS[0]


func _collect_build_spots() -> void:
	build_spots.clear()
	for child in spots_root.get_children():
		var spot := child as BuildSpot
		if spot != null:
			spot.spot_index = build_spots.size()
			build_spots.append(spot)


func _build_path_curve() -> void:
	var curve := Curve3D.new()
	for point in WAYPOINTS:
		curve.add_point(point)
	path.curve = curve


func _build_path_visual() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = PATH_COLOR
	material.roughness = 0.95
	for i in WAYPOINTS.size() - 1:
		var from := WAYPOINTS[i]
		var to := WAYPOINTS[i + 1]
		var size: Vector3
		if absf(to.x - from.x) >= absf(to.z - from.z):
			size = Vector3(absf(to.x - from.x) + PATH_WIDTH, PATH_TILE_HEIGHT, PATH_WIDTH)
		else:
			size = Vector3(PATH_WIDTH, PATH_TILE_HEIGHT, absf(to.z - from.z) + PATH_WIDTH)
		var mesh := BoxMesh.new()
		mesh.size = size
		mesh.material = material
		var tile := MeshInstance3D.new()
		tile.mesh = mesh
		tile.position = Vector3((from.x + to.x) * 0.5, PATH_TILE_HEIGHT * 0.5, (from.z + to.z) * 0.5)
		path_visual.add_child(tile)
