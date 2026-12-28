class_name RouteRoadBuilder
extends RefCounted
## Baut die Fahrbahn einer Route nach ihrem Stil (RouteStyleData): Querschnitt,
## Randlinien, Schneewälle, Markierungen, Eisbrocken. Die Fahrbahn wird
## über kurze Anschlussstücke bis in die Start- und Endportale verlängert, damit
## Straße und Tor nahtlos verbunden sind.

const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
const ROAD_SHADER := preload("res://shaders/hoth_road.gdshader")
const ROAD_DRIFT_SHADER := preload("res://shaders/hoth_road_drift.gdshader")
const STUB_START := 1.75
const STUB_END := 1.45
const DARK_EDGE := Color(0.12, 0.14, 0.18)


## Gerundete Fahrbahnlinie inklusive Anschlussstücken hinter/über die Torpunkte.
static func styled_points(world: HothWorld, route_id: String) -> Array[Vector2]:
	var wps: Array[Vector3] = world.get_route_waypoints(route_id)
	var raw: Array[Vector2] = []
	for w in wps:
		raw.append(Vector2(w.x, w.z))
	if raw.size() < 2:
		return raw
	var start_dir := (raw[1] - raw[0]).normalized()
	var end_dir := (raw[raw.size() - 1] - raw[raw.size() - 2]).normalized()
	var ext: Array[Vector2] = [raw[0] - start_dir * STUB_START]
	ext.append_array(raw)
	ext.append(raw[raw.size() - 1] + end_dir * STUB_END)
	return HothGeometry.round_polyline(ext, HothWorld.ROAD_CORNER_RADIUS, HothWorld.ROAD_ARC_STEPS)


## Baut alle Straßenelemente unter parent. main_visual=true vergibt die Namen des
## PathVisual (IceRoad, EdgeLine±1, SnowBank±1, ...), sonst die der
## Nebenrouten (RouteMarkings, ...). Laternen/Pfosten entlang der Fahrbahn gibt es nicht.
static func build(parent: Node3D, pts: Array[Vector2], style: Dictionary, route_color: Color, main_visual: bool = false, terrain_y: float = 0.0) -> void:
	if pts.size() < 2:
		return
	var half := float(style.get("half_width", 0.86))
	var y := terrain_y

	# Fahrbahn mit Stil-Palette.
	var road_mat := ShaderMaterial.new()
	road_mat.shader = ROAD_SHADER
	road_mat.set_shader_parameter("road_width", half * 2.0)
	var shader_params: Dictionary = style.get("shader", {})
	for key in shader_params:
		road_mat.set_shader_parameter(str(key), shader_params[key])
	_add_mesh(parent, "IceRoad", HothGeometry.build_road_camber(pts, half, y + 0.036, 0.020), road_mat)

	# Windverwehter Schneeschleier nur auf Eisstraßen.
	if main_visual:
		var drift_mat := ShaderMaterial.new()
		drift_mat.shader = ROAD_DRIFT_SHADER
		drift_mat.render_priority = 1
		_add_mesh(parent, "IceSheen", HothGeometry.build_road_strip(pts, half * 0.88, 0.0, y + 0.060), drift_mat)

	# Randlinien nach Stil.
	var edge_col: Color = style.get("edge", Color(0.74, 0.88, 0.99))
	var edge_kind := str(style.get("edge_kind", "solid"))
	var edge_mat := SurfaceLibrary.create("ice_trim", {"base_color": edge_col, "roughness_base": 0.30, "frost": 0.22, "sparkle": 0.30})
	var edge_lat := half - 0.075
	for side in [-1.0, 1.0]:
		var mesh: ArrayMesh
		match edge_kind:
			"dashed":
				mesh = _dashed_edge_mesh(pts, edge_lat, float(side), y + 0.041, 0.11, 0.78, 1.85, 1.1)
			"hazard":
				# Ruhige, flache Warnkante aus schmalen alternierenden Balken.
				var hazard_st := HothGeometry.begin()
				var idx := 0
				for s in sample_path(pts, 1.15, 1.0):
					var p: Vector2 = s["pos"]
					var d: Vector2 = s["dir"]
					var n: Vector2 = s["n"]
					var q := p + n * (float(side) * edge_lat)
					var col := edge_col if idx % 2 == 0 else DARK_EDGE
					add_marking_quad(hazard_st, q, d, 0.085, 0.56, y + 0.047, col)
					idx += 1
				_add_mesh(parent, "EdgeLine%+.0f" % side, HothGeometry.commit(hazard_st), _unshaded(Color.WHITE, true))
				continue
			_:
				mesh = HothGeometry.build_road_strip(pts, 0.042, float(side) * edge_lat, y + 0.041)
		_add_mesh(parent, "EdgeLine%+.0f" % side, mesh, edge_mat)

	# Schneewälle (Stilfarbe; bei Industrie/Schnee niedriger bzw. höher).
	var bank_top: Color = style.get("bank_top", Color(0.80, 0.86, 0.94))
	var bank_side: Color = style.get("bank_side", Color(0.62, 0.72, 0.86))
	var bank_mat := SurfaceLibrary.create("snow_bank")
	for side in [-1.0, 1.0]:
		var bank_mesh := HothGeometry.build_plowed_banks(pts, half, float(side), bank_top, bank_side)
		_add_mesh(parent, "SnowBank%+.0f" % side, bank_mesh, bank_mat, true)

	_build_markings(parent, pts, style, half, route_color, y, main_visual)
	if bool(style.get("ice_chunks", false)):
		_build_ice_chunks(parent, pts, half, y)


## Flaches, quergeschnittenes Markierungsband (Lauffläche) fuer Fahrbahnzeichen.
static func add_marking_quad(st: SurfaceTool, center: Vector2, dir: Vector2, width: float, length: float, y: float, color: Color) -> void:
	var n := Vector2(-dir.y, dir.x) * (width * 0.5)
	var f := dir * (length * 0.5)
	var a := center - f
	var b := center + f
	HothGeometry.add_quad(st,
		Vector3(a.x - n.x, y, a.y - n.y),
		Vector3(b.x - n.x, y, b.y - n.y),
		Vector3(b.x + n.x, y, b.y + n.y),
		Vector3(a.x + n.x, y, a.y + n.y),
		color, Vector3.UP)


## Sauberer, flaechiger Richtungspfeil (V-Form) mit Spitze bei tip, zeigt entlang dir.
## Beide Schenkel treffen sich exakt an der Spitze (keine schraegen Einzelstaebe).
static func add_chevron(st: SurfaceTool, tip: Vector2, dir: Vector2, half_w: float, length: float, thickness: float, y: float, color: Color) -> void:
	var n := Vector2(-dir.y, dir.x)
	var apex := tip + dir * (thickness * 0.35)
	var leg_len := maxf(0.06, length - thickness * 0.35)
	for side in [-1.0, 1.0]:
		var rear := tip - dir * leg_len + n * (float(side) * half_w)
		var seg := rear - apex
		var seg_len := seg.length()
		if seg_len < 0.01:
			continue
		add_marking_quad(st, (apex + rear) * 0.5, seg / seg_len, thickness, seg_len, y, color)


static func _build_markings(parent: Node3D, pts: Array[Vector2], style: Dictionary, half: float, route_color: Color, y: float, main_visual: bool) -> void:
	var mark_kind := str(style.get("mark_kind", "dash"))
	var mark_col: Color = style.get("mark_color", route_color.lerp(Color.WHITE, 0.3))
	var spacing := float(style.get("mark_spacing", 2.4))
	var inset := float(style.get("mark_inset", 1.0))
	var st := HothGeometry.begin()
	var mark_y := y + 0.058
	var use_vertex_colors := false
	match mark_kind:
		"chevron":
			# Klare, flaechige Richtungspfeile, die in Fahrtrichtung zeigen.
			var arrow_half := minf(0.42, half * 0.52)
			for s in sample_path(pts, spacing, inset):
				var p: Vector2 = s["pos"]
				var d: Vector2 = s["dir"]
				add_chevron(st, p, d, arrow_half, 0.50, 0.11, mark_y, mark_col)
		"studs":
			for s in sample_path(pts, spacing, inset):
				var p: Vector2 = s["pos"]
				var d: Vector2 = s["dir"]
				var n: Vector2 = s["n"]
				for side in [-1.0, 1.0]:
					var q := p + n * (float(side) * half * 0.40)
					add_marking_quad(st, q, d, 0.10, 0.17, mark_y, mark_col)
		"tracks":
			for side in [-1.0, 1.0]:
				# Zwei durchgehende Fahrspur-Rillen.
				var strip := HothGeometry.build_road_strip(pts, 0.048, float(side) * half * 0.44, y + 0.052)
				_add_mesh(parent, "TrackLine%+.0f" % side, strip, _unshaded(mark_col.darkened(0.35)))
			# Kurze helle Mittelticks.
			for s in sample_path(pts, spacing, inset):
				var p: Vector2 = s["pos"]
				var d: Vector2 = s["dir"]
				add_marking_quad(st, p, d, 0.065, 0.40, mark_y, mark_col)
		"hazard":
			# Ruhige, durchgehende Mittelspur aus schmalen alternierenden Balken.
			use_vertex_colors = true
			var hazard_idx := 0
			for s in sample_path(pts, spacing, inset):
				var p: Vector2 = s["pos"]
				var d: Vector2 = s["dir"]
				var col := mark_col if hazard_idx % 2 == 0 else DARK_EDGE
				add_marking_quad(st, p, d, 0.13, 0.55, mark_y, col)
				hazard_idx += 1
		_:
			for s in sample_path(pts, spacing, inset):
				var p: Vector2 = s["pos"]
				var d: Vector2 = s["dir"]
				add_marking_quad(st, p, d, 0.075, 0.62, mark_y, mark_col)
	var mesh := HothGeometry.commit(st)
	if mesh != null and mesh.get_surface_count() > 0:
		var node_name := "RoadMarkings" if main_visual else "RouteMarkings"
		_add_mesh(parent, node_name, mesh, _unshaded(Color.WHITE if use_vertex_colors else mark_col, use_vertex_colors))


static func _build_ice_chunks(parent: Node3D, pts: Array[Vector2], half: float, y: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9187
	var chunk_st := HothGeometry.begin()
	var transforms: Array[Transform3D] = []
	for s in sample_path(pts, 1.55, 0.8):
		if rng.randf() < 0.32:
			continue
		var p: Vector2 = s["pos"]
		var n: Vector2 = s["n"]
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var q := p + n * (side * (half + rng.randf_range(0.03, 0.10)))
		var sc := Vector3(rng.randf_range(0.17, 0.32), rng.randf_range(0.06, 0.11), rng.randf_range(0.14, 0.26))
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
		b = b.rotated(Vector3.RIGHT, rng.randf_range(-0.18, 0.18))
		b = b.scaled(sc)
		transforms.append(Transform3D(b, Vector3(q.x, y + 0.030, q.y)))
	# Einfache kantige Brocken als Box-Mesh mit Eis-Material.
	HothGeometry.add_box_basis(chunk_st, Vector3.ZERO, Vector3(1.0, 1.0, 1.0), Color(0.84, 0.93, 1.0))
	var chunk_mesh := HothGeometry.commit(chunk_st)
	if chunk_mesh == null:
		return
	chunk_mesh.surface_set_material(0, SurfaceLibrary.create("ice_chunk", {
		"use_vertex_color": true, "vertex_color_srgb": false, "base_color": Color(0.84, 0.93, 1.0),
		"snow_amount": 0.45, "strata": 0.25, "sparkle": 0.5, "frost": 0.4,
	}))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = chunk_mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "RoadIceChunks"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)


static func _dashed_edge_mesh(pts: Array[Vector2], lateral: float, side: float, y: float, dash_w: float, dash_len: float, spacing: float, inset: float) -> ArrayMesh:
	var st := HothGeometry.begin()
	for s in sample_path(pts, spacing, inset):
		var p: Vector2 = s["pos"]
		var d: Vector2 = s["dir"]
		var n: Vector2 = s["n"]
		var q := p + n * (side * lateral)
		HothGeometry.add_box_basis(st, Vector3(q.x, y, q.y), Vector3(dash_w, 0.012, dash_len), Color.WHITE, Basis(Vector3.UP, atan2(d.x, d.y)))
	return HothGeometry.commit(st)


static func _unshaded(color: Color, vertex_colors: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	if vertex_colors:
		mat.vertex_color_use_as_albedo = true
	mat.disable_receive_shadows = true
	return mat


static func _add_mesh(parent: Node3D, node_name: String, mesh: ArrayMesh, material: Material, cast_shadow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func sample_path(pts: Array[Vector2], spacing: float, inset: float) -> Array[Dictionary]:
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
