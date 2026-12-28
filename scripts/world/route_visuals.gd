class_name RouteVisuals
extends Node3D
## Visuals der Nebenrouten – getrennt vom bestehenden PathVisual des Hauptwegs.
##
## Jede Nebenroute baut ihre Fahrbahn über RouteRoadBuilder nach ihrem eigenen
## Stil (RouteStyleData): eigenes Oberflächenprofil, Breite, Randlinien, Markierungen
## und Schneewälle. Die Fahrbahn reicht über Anschlussstücke in die Start- und
## Endportale (RouteTerminals). Laternen oder Leuchtpfosten entlang der Strecke gibt es nicht.
##
## Bedrohungsanzeige: Früher lagen drei große, flache Leuchtringe (AlertRing*)
## über den Wegen. Diese Ringe waren reine Dekoration ohne Gameplay-Funktion und
## wirkten wie Fremdkörper. Ersetzt wurden sie durch straßenintegrierte
## Bedrohungsbänder: gestrichelte Leuchtkanten entlang beider Fahrbahnränder und
## Pfeilspitzen (Chevrons) auf der Fahrbahn, die in Fahrtrichtung zeigen. Sie
## pulsieren in der Routen-/Bedrohungsfarbe, solange die Route für die nächste
## Welle Gegner führt, und sind im Ruhezustand vollständig ausgeblendet.
## Die Bedrohungs-API (set_alert, is_alert_visible, get_alert_count,
## clear_alerts) bleibt unverändert.

const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
const ROAD_SHADER := preload("res://shaders/hoth_road.gdshader")
const ALERT_MATERIAL_KEY := "__threat_alert__"
const EDGE_Y := 0.050
const CHEVRON_Y := 0.066
const EDGE_WIDTH := 0.060
const EDGE_GAP := 0.56
const CHEVRON_FRACTIONS := [0.12, 0.31, 0.50, 0.69, 0.88]

var _route_nodes: Dictionary = {}
var _alert_indicator_nodes: Dictionary = {}
var _alert_materials: Dictionary = {}
var _alert_phases: Dictionary = {}
var _alert_counts: Dictionary = {}
var _time: float = 0.0
var _alert_templates: Dictionary = {}


func build(world: HothWorld) -> void:
	for route_id in RouteData.ORDER:
		if route_id == RouteData.MAIN:
			# Hauptweg: Fahrbahn bleibt im PathVisual, nur Bedrohungsanzeige ergänzen.
			_build_main_alerts(world)
		else:
			_build_route(world, route_id)


func _process(delta: float) -> void:
	_time += delta
	for route_id in _alert_materials:
		var alert_mat: StandardMaterial3D = _alert_materials[route_id]
		var count := int(_alert_counts.get(route_id, 0))
		if count <= 0:
			continue
		var phase: float = float(_alert_phases.get(route_id, 0.0))
		var template: Dictionary = _alert_templates.get(route_id, {})
		var base_alpha := float(template.get("alpha", 0.5))
		var pulse := 0.72 + 0.28 * sin(_time * 4.2 + phase)
		var col: Color = template.get("color", Color.WHITE)
		alert_mat.albedo_color = Color(col.r, col.g, col.b, clampf(base_alpha * pulse, 0.0, 1.0))
		alert_mat.emission = col
		alert_mat.emission_energy_multiplier = 1.4 + 1.3 * pulse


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

	# Straßenintegrierte Bedrohungsanzeige (im Ruhezustand unsichtbar).
	var half := float(style.get("half_width", 0.86))
	_add_threat_indicators(root, route_id, pts, half, color)


## Bedrohungsanzeige für den Hauptweg (bestehende Fahrbahn bleibt unverändert).
func _build_main_alerts(world: HothWorld) -> void:
	var pts: Array[Vector2] = world.route_centerline_2d(RouteData.MAIN)
	if pts.size() < 2:
		return
	var root := Node3D.new()
	root.name = "RouteMainAlerts"
	add_child(root)
	_route_nodes[RouteData.MAIN] = root
	var style := RouteStyleData.get_style("echo_ice")
	var half := float(style.get("half_width", 0.86))
	_add_threat_indicators(root, RouteData.MAIN, pts, half, RouteData.route_color(RouteData.MAIN))


func _new_alert_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(1.0, 1.0, 1.0, 0.0)
	mat.disable_receive_shadows = true
	mat.disable_fog = true
	return mat


## Erzeugt gestrichelte Randbänder plus richtungsweisende Chevrons entlang der
## Fahrbahn. Keine Kreise, keine flächigen Ringe; alles liegt direkt am Weg.
func _add_threat_indicators(root: Node3D, route_id: String, pts: Array[Vector2], half: float, color: Color) -> void:
	var node := Node3D.new()
	node.name = "ThreatIndicators"
	root.add_child(node)
	var edge_st := HothGeometry.begin()
	var chevron_st := HothGeometry.begin()
	var edge_offset := half + 0.10
	# Gestrichelte Leuchtkanten auf beiden Fahrbahnrändern.
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var seg := b - a
		var length := seg.length()
		if length < 0.05:
			continue
		var dir := seg / length
		var n := Vector2(-dir.y, dir.x)
		var d := 0.0
		while d + EDGE_GAP <= length + 0.001:
			var d1 := d + EDGE_GAP * 0.62
			var p0 := a + dir * d
			var p1 := a + dir * minf(d1, length)
			if d1 <= length:
				for side in [-1.0, 1.0]:
					var off: Vector2 = n * float(side) * edge_offset
					var q0 := p0 + off
					var q1 := p1 + off
					var side_n := Vector2(-dir.y, dir.x) * float(side) * EDGE_WIDTH
					HothGeometry.add_quad(edge_st,
						Vector3(q0.x - side_n.x, EDGE_Y, q0.y - side_n.y),
						Vector3(q1.x - side_n.x, EDGE_Y, q1.y - side_n.y),
						Vector3(q1.x + side_n.x, EDGE_Y, q1.y + side_n.y),
						Vector3(q0.x + side_n.x, EDGE_Y, q0.y + side_n.y),
						Color.WHITE, Vector3.UP)
			d += EDGE_GAP
	# Richtungspfeile auf der Fahrbahn: klare, flaechige Doppel-Chevrons mit
	# sauberer Spitze, die in Fahrtrichtung zeigen.
	var half_w := minf(0.54, half * 0.62)
	for raw_frac in CHEVRON_FRACTIONS:
		var sample := _sample_polyline(pts, float(raw_frac))
		var pos: Vector2 = sample["pos"]
		var dir: Vector2 = sample["dir"]
		for chev in 2:
			var scale_f := 1.0 - 0.16 * float(chev)
			var tip := pos + dir * (0.20 - 0.34 * float(chev)) * scale_f
			RouteRoadBuilder.add_chevron(chevron_st, tip, dir, half_w * scale_f, 0.50 * scale_f, 0.13 * scale_f, CHEVRON_Y, Color.WHITE)

	var mat := _new_alert_material()
	var edge_mesh := HothGeometry.commit(edge_st)
	if edge_mesh != null and edge_mesh.get_surface_count() > 0:
		var edge_mi := MeshInstance3D.new()
		edge_mi.name = "ThreatEdges"
		edge_mi.mesh = edge_mesh
		edge_mi.material_override = mat
		edge_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		edge_mi.visible = false
		node.add_child(edge_mi)
	var chev_mesh := HothGeometry.commit(chevron_st)
	if chev_mesh != null and chev_mesh.get_surface_count() > 0:
		var chev_mi := MeshInstance3D.new()
		chev_mi.name = "ThreatChevrons"
		chev_mi.mesh = chev_mesh
		chev_mi.material_override = mat
		chev_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chev_mi.visible = false
		node.add_child(chev_mi)
	_alert_indicator_nodes[route_id] = node
	_alert_materials[route_id] = mat
	_alert_phases[route_id] = float(RouteData.ORDER.find(route_id)) * 1.1
	_alert_counts[route_id] = 0
	_alert_templates[route_id] = {"color": color, "alpha": 0.5}


func _sample_polyline(pts: Array[Vector2], frac: float) -> Dictionary:
	var total := 0.0
	for i in range(1, pts.size()):
		total += pts[i].distance_to(pts[i - 1])
	var target := clampf(frac, 0.0, 1.0) * total
	var acc := 0.0
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var b := pts[i]
		var seg := b - a
		var length := seg.length()
		if length < 0.0001:
			continue
		if acc + length >= target:
			return {"pos": a.lerp(b, clampf((target - acc) / length, 0.0, 1.0)), "dir": seg / length}
		acc += length
	var last := pts.size() - 1
	return {"pos": pts[last], "dir": (pts[last] - pts[last - 1]).normalized()}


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
	var visible_now := count > 0
	_alert_counts[route_id] = maxi(0, count) if visible_now else 0
	var alpha := 0.0
	if visible_now:
		match str(threat.get("label", "")):
			"hoch":
				alpha = 0.82
			"mittel":
				alpha = 0.60
			_:
				alpha = 0.38
	_alert_templates[route_id] = {"color": tcolor, "alpha": alpha}
	var node := _alert_indicator_nodes.get(route_id) as Node3D
	if node != null:
		node.visible = visible_now
		for child in node.get_children():
			if child is MeshInstance3D:
				(child as MeshInstance3D).visible = visible_now
	var mat := _alert_materials.get(route_id) as StandardMaterial3D
	if mat != null:
		mat.albedo_color = Color(tcolor.r, tcolor.g, tcolor.b, alpha)
		mat.emission = tcolor
		mat.emission_energy_multiplier = 1.6


func is_alert_visible(route_id: String) -> bool:
	return int(_alert_counts.get(route_id, 0)) > 0


## Gegnerzahl der zuletzt gesetzten Routenwarnung (0 = keine Warnung).
func get_alert_count(route_id: String) -> int:
	return int(_alert_counts.get(route_id, 0))


func clear_alerts() -> void:
	for route_id in _alert_counts:
		set_alert(str(route_id), 0)
