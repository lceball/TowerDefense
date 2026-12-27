class_name RouteVisuals
extends Node3D
## Visuals der Nebenrouten – getrennt vom bestehenden PathVisual des Hauptwegs.
##
## Jede Nebenroute baut ihre Fahrbahn über RouteRoadBuilder nach ihrem eigenen
## Stil (RouteStyleData): eigenes Oberflächenprofil, Breite, Randlinien, Markierungen,
## Pfosten und Schneewälle. Die Fahrbahn reicht über Anschlussstücke in die Start-
## und Endportale (RouteTerminals). Dazu kommen Farb-Leuchtfeuer neben den Toren und
## Bedrohungsringe entlang des Wegs. Die Ringe zeigen vor/nach einer Welle die
## gefährdeten Routen; im Ruhezustand sind sie ausgeblendet.

const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
const ROAD_SHADER := preload("res://shaders/hoth_road.gdshader")

var _lights: Array[Dictionary] = []
var _route_nodes: Dictionary = {}
var _alert_rings: Dictionary = {}
var _alert_counts: Dictionary = {}
var _time: float = 0.0


func build(world: HothWorld) -> void:
	for route_id in RouteData.ORDER:
		if route_id == RouteData.MAIN:
			# Hauptweg: nur Bedrohungsringe ergänzen (Fahrbahn bleibt im PathVisual).
			_build_main_alert_rings(world)
		else:
			_build_route(world, route_id)


func _process(delta: float) -> void:
	_time += delta
	for entry in _lights:
		var mat: StandardMaterial3D = entry["material"]
		var phase: float = entry["phase"]
		var base_energy: float = entry["energy"]
		mat.emission_energy_multiplier = base_energy + 0.45 * sin(_time * 2.5 + phase)


func _build_route(world: HothWorld, route_id: String) -> void:
	var def: Dictionary = RouteData.get_route(route_id)
	var color: Color = def.get("color", Color.WHITE)
	var waypoints: Array[Vector3] = world.get_route_waypoints(route_id)
	if waypoints.size() < 2:
		return
	var root := Node3D.new()
	root.name = "Route" + route_id.capitalize()
	add_child(root)
	_route_nodes[route_id] = root

	# Stilisierte Fahrbahn inklusive Anschlussstücken bis in die Tore.
	var style := RouteStyleData.style_of_route(route_id)
	var pts := RouteRoadBuilder.styled_points(world, route_id)
	RouteRoadBuilder.build(root, pts, style, color, false)

	# Farb-Leuchtfeuer neben Einstieg und Zielportal (nicht auf der Fahrbahn).
	var half := float(style.get("half_width", 0.86))
	var side := 1.0 if route_id == RouteData.NORTH else -1.0
	var start2 := Vector2(waypoints[0].x, waypoints[0].z)
	var dir_start := (Vector2(waypoints[1].x, waypoints[1].z) - start2).normalized()
	var n_start := Vector2(-dir_start.y, dir_start.x)
	var entry_pos := start2 + dir_start * 0.35 + n_start * (side * (half + 2.0))
	var beacon := world._make_beacon(Vector3(entry_pos.x, 0.0, entry_pos.y), color, 0.4, _lights)
	beacon.name = "RouteEntryBeacon"
	root.add_child(beacon)
	var end2 := Vector2(waypoints[waypoints.size() - 1].x, waypoints[waypoints.size() - 1].z)
	var prev2 := Vector2(waypoints[waypoints.size() - 2].x, waypoints[waypoints.size() - 2].z)
	var dir_end := (end2 - prev2).normalized()
	var n_end := Vector2(-dir_end.y, dir_end.x)
	var goal_pos := end2 - dir_end * 1.25 + n_end * (side * (half + 2.0))
	var goal_beacon := world._make_beacon(Vector3(goal_pos.x, 0.0, goal_pos.y), color, 1.3, _lights, false)
	goal_beacon.name = "RouteGoalBeacon"
	root.add_child(goal_beacon)

	# Bedrohungsringe entlang des Wegs (im Ruhezustand unsichtbar).
	var pre_merge := waypoints[waypoints.size() - 2]
	_add_alert_rings(root, route_id, [start2, _path_midpoint(pts), Vector2(pre_merge.x, pre_merge.z)], color)


## Bedrohungsringe für den Hauptweg (bestehende Fahrbahn bleibt unverändert).
func _build_main_alert_rings(world: HothWorld) -> void:
	var pts: Array[Vector2] = world.route_centerline_2d(RouteData.MAIN)
	var waypoints: Array[Vector3] = world.get_route_waypoints(RouteData.MAIN)
	if pts.size() < 2 or waypoints.is_empty():
		return
	var root := Node3D.new()
	root.name = "RouteMainAlerts"
	add_child(root)
	_route_nodes[RouteData.MAIN] = root
	var start2 := Vector2(waypoints[0].x, waypoints[0].z)
	var last_wp: Vector3 = waypoints[waypoints.size() - 2] if waypoints.size() >= 2 else waypoints[0]
	_add_alert_rings(root, RouteData.MAIN, [start2, _path_midpoint(pts), Vector2(last_wp.x, last_wp.z)], RouteData.route_color(RouteData.MAIN))


func _add_alert_rings(root: Node3D, route_id: String, ring_positions: Array, color: Color) -> void:
	var rings: Array[MeshInstance3D] = []
	for i in ring_positions.size():
		var rp: Vector2 = ring_positions[i]
		var ring := MeshInstance3D.new()
		ring.name = "AlertRing%d" % i
		ring.mesh = HothGeometry.build_ring_mesh(0.82, 1.0, 32, 0.0, 0)
		var rmat := StandardMaterial3D.new()
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		rmat.albedo_color = Color(color.r, color.g, color.b, 0.0)
		rmat.disable_receive_shadows = true
		ring.material_override = rmat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var radius := 4.6 if i != 1 else 5.2
		ring.scale = Vector3(radius, 1.0, radius)
		ring.position = Vector3(rp.x, 0.985, rp.y)
		ring.visible = false
		root.add_child(ring)
		rings.append(ring)
	_alert_rings[route_id] = rings
	_alert_counts[route_id] = 0


func _path_midpoint(pts: Array[Vector2]) -> Vector2:
	var total := 0.0
	for i in range(1, pts.size()):
		total += pts[i].distance_to(pts[i - 1])
	var target := total * 0.5
	var acc := 0.0
	for i in range(1, pts.size()):
		var seg := pts[i].distance_to(pts[i - 1])
		if acc + seg >= target and seg > 0.0001:
			return pts[i - 1].lerp(pts[i], (target - acc) / seg)
		acc += seg
	return pts[pts.size() / 2]


func _sample_path(pts: Array[Vector2], spacing: float, inset: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var carry := 0.0
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var seg := b - a
		var length := seg.length()
		if length < 0.001:
			continue
		var dir := seg / length
		var n := Vector2(-dir.y, dir.x)
		var t := carry
		var t_min := inset if i == 0 else 0.0
		var t_max := length - (inset if i == pts.size() - 2 else 0.0)
		while t <= t_max:
			if t >= t_min:
				out.append({"pos": a + dir * t, "dir": dir, "n": n})
			t += spacing
		carry = t - length
	return out


func _add_mesh(parent: Node3D, node_name: String, mesh: ArrayMesh, material: Material, cast_shadow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Zeigt die gefährdete Route mit Routenfarbe und Bedrohungsstufe an (0 = aus).
func set_alert(route_id: String, count: int) -> void:
	var def: Dictionary = RouteData.get_route(route_id)
	var color: Color = def.get("color", Color.WHITE)
	var threat: Dictionary = RouteData.threat_for(count)
	var tcolor: Color = threat.get("color", color)
	var rings: Array = _alert_rings.get(route_id, [])
	var visible_now := count > 0
	_alert_counts[route_id] = maxi(0, count) if visible_now else 0
	var alpha := 0.0
	if visible_now:
		match str(threat.get("label", "")):
			"hoch":
				alpha = 0.80
			"mittel":
				alpha = 0.58
			_:
				alpha = 0.36
	for ring in rings:
		var mi := ring as MeshInstance3D
		if mi == null:
			continue
		mi.visible = visible_now
		var mat := mi.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color(tcolor.r, tcolor.g, tcolor.b, alpha)


func is_alert_visible(route_id: String) -> bool:
	var rings: Array = _alert_rings.get(route_id, [])
	for ring in rings:
		if (ring as MeshInstance3D) != null and (ring as MeshInstance3D).visible:
			return true
	return false


## Gegnerzahl der zuletzt gesetzten Routenwarnung (0 = keine Warnung).
func get_alert_count(route_id: String) -> int:
	return int(_alert_counts.get(route_id, 0))


func clear_alerts() -> void:
	for route_id in _alert_rings:
		set_alert(str(route_id), 0)
