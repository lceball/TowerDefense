class_name PlanetMissionRoute
extends Node3D
## Holografischer Kampagnenweg auf der Hoth-Oberflaeche.
##
## Verbindet die sechs Missionsmarker in CampaignData-Reihenfolge mit fuenf
## Grosskreisbogen (Slerp auf der Einheitskugel). Jeder Stuetzpunkt liegt auf
## demselben Reliefradius wie die Marker plus einer kleinen Abhebung; die
## Wegbaender sind Kinder der Planeten-Orientation und rotieren mit der Kugel.
## Rueckseitige Segmente werden vom Tiefentest der Oberflaeche verdeckt.
##
## Jedes Segment besitzt ein eigenes ShaderMaterial. Abgeschlossene Abschnitte
## leuchten gruen, der naechste spielbare Abschnitt warm, gesperrte Abschnitte
## blau und dezent. Der Shader bewegt Energieimpulse entlang der UV-Laengsachse.

const ROUTE_SHADER := preload("res://shaders/galaxy_route.gdshader")
const SAMPLES_PER_SEGMENT := 26
const ROUTE_LIFT := 0.020
const HALF_WIDTH := 0.019
const SEGMENT_COLORS := {
	"locked": Color(0.62, 0.78, 1.0),
	"available": Color(1.0, 0.58, 0.14),
	"completed": Color(0.22, 1.0, 0.62),
}
const SEGMENT_ENERGY := {
	"locked": 0.72,
	"available": 0.92,
	"completed": 1.0,
}

var _planet: PlanetProjection = null
var _segments: Array[Dictionary] = []
var _route_root: Node3D = null
var _reveal := 1.0


func configure(planet: PlanetProjection) -> void:
	_planet = planet
	name = "MissionRoute"
	if _route_root != null:
		remove_child(_route_root)
		_route_root.queue_free()
	_route_root = Node3D.new()
	_route_root.name = "RouteSegments"
	add_child(_route_root)
	_segments.clear()
	if _planet == null:
		return
	var order := _planet.marker_order
	if order.size() < 2:
		return
	for i in range(order.size() - 1):
		var from_id := order[i]
		var to_id := order[i + 1]
		var a := _planet.get_marker(from_id)
		var b := _planet.get_marker(to_id)
		if a == null or b == null:
			continue
		var dir_a := a.position.normalized()
		var dir_b := b.position.normalized()
		var mesh := _build_segment_mesh(dir_a, dir_b)
		if mesh == null:
			continue
		var mat := ShaderMaterial.new()
		mat.shader = ROUTE_SHADER
		mat.set_shader_parameter("route_color", SEGMENT_COLORS["locked"])
		mat.set_shader_parameter("energy", SEGMENT_ENERGY["locked"])
		mat.set_shader_parameter("flow_speed", 0.52)
		mat.set_shader_parameter("pulse_scale", 3.8)
		mat.set_shader_parameter("pulse_strength", 0.72)
		mat.set_shader_parameter("time_offset", float(i) * 0.17)
		var mi := MeshInstance3D.new()
		mi.name = "Segment_%d_%s_to_%s" % [i, from_id, to_id]
		mi.mesh = mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("from_level", from_id)
		mi.set_meta("to_level", to_id)
		mi.set_meta("segment_index", i)
		_route_root.add_child(mi)
		_segments.append({
			"index": i, "from": from_id, "to": to_id, "node": mi, "material": mat,
			"state": "locked", "dir_a": dir_a, "dir_b": dir_b,
		})
	refresh_progress(null)


## Aktualisiert Farbe und Intensitaet anhand des Kampagnenfortschritts.
func refresh_progress(progress: CampaignProgress = null) -> void:
	var tracker := progress if progress != null else CampaignProgress.new()
	for entry in _segments:
		var from_id := str(entry["from"])
		var unlocked := tracker.is_unlocked(GalaxyPlanetData.PLANET_ID, from_id)
		var completed := tracker.is_completed(GalaxyPlanetData.PLANET_ID, from_id)
		var state := "locked"
		if completed:
			state = "completed"
		elif unlocked:
			state = "available"
		entry["state"] = state
		# Ein abgeschlossener Pfad bleibt kraeftig; der aktuell spielbare Weg
		# pulsiert etwas staerker als die gesperrte Zukunft.
		var energy := float(SEGMENT_ENERGY[state])
		if state == "available":
			energy *= 1.0 + 0.06 * sin(float(entry["index"]) * 1.3)
		entry["energy"] = energy
		_apply_segment(entry)
	visible = _reveal > 0.004


## Blendet den Weg gemeinsam mit den Missionsmarkern ein/aus (0..1).
func set_route_reveal(value: float) -> void:
	_reveal = clampf(value, 0.0, 1.0)
	visible = _reveal > 0.004
	for entry in _segments:
		_apply_segment(entry)


func _apply_segment(entry: Dictionary) -> void:
	var mat: ShaderMaterial = entry["material"]
	var state := str(entry.get("state", "locked"))
	mat.set_shader_parameter("route_color", SEGMENT_COLORS.get(state, SEGMENT_COLORS["locked"]))
	mat.set_shader_parameter("energy", float(entry.get("energy", 1.0)) * _reveal)


func segment_count() -> int:
	return _segments.size()


func segment_state(index: int) -> String:
	if index < 0 or index >= _segments.size():
		return ""
	return str(_segments[index].get("state", ""))


func segment_color(index: int) -> Color:
	return SEGMENT_COLORS.get(segment_state(index), SEGMENT_COLORS["locked"]) as Color


func get_segment_node(index: int) -> MeshInstance3D:
	if index < 0 or index >= _segments.size():
		return null
	return _segments[index].get("node") as MeshInstance3D


func get_segment_material(index: int) -> ShaderMaterial:
	if index < 0 or index >= _segments.size():
		return null
	return _segments[index].get("material") as ShaderMaterial


## Weltpositionen der Segment-Mittellinie (fuer Tests/QA); rotieren mit dem Planeten.
func segment_points_world(index: int, count: int = 9) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if _planet == null or index < 0 or index >= _segments.size():
		return out
	var entry: Dictionary = _segments[index]
	var dir_a: Vector3 = entry["dir_a"]
	var dir_b: Vector3 = entry["dir_b"]
	for i in count:
		var t := float(i) / float(maxi(1, count - 1))
		var dir := dir_a.slerp(dir_b, t).normalized()
		var local_r := _planet.surface_radius_for_dir(dir) + ROUTE_LIFT
		out.append(_planet.to_global(_planet._orientation.transform * (dir * local_r)))
	return out


func _surface_radius(dir: Vector3) -> float:
	return _planet.surface_radius_for_dir(dir) + ROUTE_LIFT


func _build_segment_mesh(dir_a: Vector3, dir_b: Vector3) -> ArrayMesh:
	if _planet == null:
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centers: Array[Vector3] = []
	var tangents: Array[Vector3] = []
	var dists: Array[float] = []
	var acc := 0.0
	var prev := Vector3.ZERO
	for i in SAMPLES_PER_SEGMENT + 1:
		var t := float(i) / float(SAMPLES_PER_SEGMENT)
		var dir := dir_a.slerp(dir_b, t).normalized()
		var p := dir * _surface_radius(dir)
		if i > 0:
			acc += p.distance_to(prev)
		prev = p
		centers.append(p)
		dists.append(acc)
		# Tangente entlang der Kurve, Projektion in die lokale Tanentialebene.
		var next_t := minf(1.0, t + 0.015)
		var prev_t := maxf(0.0, t - 0.015)
		var nd := dir_a.slerp(dir_b, next_t).normalized()
		var pd := dir_a.slerp(dir_b, prev_t).normalized()
		var tan := (nd - pd).normalized()
		var tangent := tan - dir * tan.dot(dir)
		if tangent.length_squared() < 0.000001:
			tangent = dir.cross(Vector3.UP)
		tangents.append(tangent.normalized())
	var total_len := maxf(acc, 0.0001)
	for i in SAMPLES_PER_SEGMENT:
		var p0 := centers[i]
		var p1 := centers[i + 1]
		var n0 := p0.normalized()
		var n1 := p1.normalized()
		var s0 := n0.cross(tangents[i]).normalized() * HALF_WIDTH
		var s1 := n1.cross(tangents[i + 1]).normalized() * HALF_WIDTH
		# Leichte zusaetzliche Abhebung der Bandkanten, damit das Band nicht im Relief verschwindet.
		var l0 := p0 + n0 * 0.004
		var l1 := p1 + n1 * 0.004
		var u0 := dists[i] / total_len * 1.0 + float(_segments.size()) * 0.0
		var u1 := dists[i + 1] / total_len * 1.0
		var v0 := Vector2(u0 * 2.4, 0.0)
		var v1 := Vector2(u1 * 2.4, 0.0)
		var col_edge := Color(1, 1, 1, 0.55)
		var col_mid := Color(1, 1, 1, 1.0)
		_quad(st, l0 - s0, l0 + s0, l1 + s1, l1 - s1, v0 + Vector2(0, 0), v0 + Vector2(0, 1), v1 + Vector2(0, 1), v1 + Vector2(0, 0), col_edge, col_edge, col_mid, col_mid, n0)
		# Innenliegende helle Kernlinie.
		var core0 := n0.cross(tangents[i]).normalized() * (HALF_WIDTH * 0.34)
		var core1 := n1.cross(tangents[i + 1]).normalized() * (HALF_WIDTH * 0.34)
		var c0 := Color(1, 1, 1, 1.0)
		_quad(st, l0 - core0, l0 + core0, l1 + core1, l1 - core1, v0 + Vector2(0, 0.24), v0 + Vector2(0, 0.76), v1 + Vector2(0, 0.76), v1 + Vector2(0, 0.24), c0, c0, c0, c0, n0)
	# Kleine Wegmarkierungen (Doppel-Chevron) bei 22 %, 50 % und 78 % der Strecke.
	for frac in [0.22, 0.50, 0.78]:
		var dir := dir_a.slerp(dir_b, float(frac)).normalized()
		var nd := dir_a.slerp(dir_b, minf(1.0, float(frac) + 0.02)).normalized()
		var pd := dir_a.slerp(dir_b, maxf(0.0, float(frac) - 0.02)).normalized()
		var tan: Vector3 = nd - pd
		tan = (tan - dir * tan.dot(dir)).normalized()
		var side := dir.cross(tan).normalized()
		var base_p := dir * (_surface_radius(dir) + 0.006)
		var boost := Color(1, 1, 1, 1.55)
		for wing in [-1.0, 1.0]:
			var arm_dir := (tan * 0.72 + side * float(wing) * 0.56).normalized()
			var arm_side := dir.cross(arm_dir).normalized()
			var a := base_p - arm_dir * 0.030
			var b := base_p + arm_dir * 0.034
			var w := 0.0065
			var u_a := float(frac) * 2.4
			var u_b := u_a + 0.02
			_quad(st, a - arm_side * w, a + arm_side * w, b + arm_side * w, b - arm_side * w, Vector2(u_a, 0.25), Vector2(u_a, 0.75), Vector2(u_b, 0.75), Vector2(u_b, 0.25), boost, boost, boost, boost, dir)
	st.generate_tangents()
	var mesh := st.commit()
	if mesh == null or mesh.get_surface_count() == 0:
		return null
	return mesh


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, ca: Color, cb: Color, cc: Color, cd: Color, normal_hint: Vector3) -> void:
	st.set_normal(normal_hint)
	st.set_color(ca)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_color(cb)
	st.set_uv(ub)
	st.add_vertex(b)
	st.set_color(cc)
	st.set_uv(uc)
	st.add_vertex(c)
	st.set_color(ca)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_color(cc)
	st.set_uv(uc)
	st.add_vertex(c)
	st.set_color(cd)
	st.set_uv(ud)
	st.add_vertex(d)
