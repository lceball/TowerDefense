class_name RouteRoadBuilder
extends RefCounted
## Baut die Fahrbahn einer Route nach ihrem Stil (RouteStyleData): Querschnitt,
## Randlinien, Schneewälle, Markierungen, Pfosten, Eisbrocken. Die Fahrbahn wird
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
## PathVisual (IceRoad, EdgeLine±1, SnowBank±1, GuidePosts, ...), sonst die der
## Nebenrouten (RouteMarkings, RoutePosts, ...).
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
				var hazard_st := HothGeometry.begin()
				var idx := 0
				for s in sample_path(pts, 0.86, 1.0):
					var p: Vector2 = s["pos"]
					var d: Vector2 = s["dir"]
					var n: Vector2 = s["n"]
					var q := p + n * (float(side) * edge_lat)
					var basis := Basis(Vector3.UP, atan2(d.x, d.y))
					var col := edge_col if idx % 2 == 0 else DARK_EDGE
					HothGeometry.add_box_basis(hazard_st, Vector3(q.x, y + 0.047, q.y), Vector3(0.125, 0.013, 0.44), col, basis)
					idx += 1
				mesh = HothGeometry.commit(hazard_st)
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
	_build_posts(parent, pts, style, half, route_color, y)
	if bool(style.get("ice_chunks", false)):
		_build_ice_chunks(parent, pts, half, y)


static func _build_markings(parent: Node3D, pts: Array[Vector2], style: Dictionary, half: float, route_color: Color, y: float, main_visual: bool) -> void:
	var mark_kind := str(style.get("mark_kind", "dash"))
	var mark_col: Color = style.get("mark_color", route_color.lerp(Color.WHITE, 0.3))
	var spacing := float(style.get("mark_spacing", 2.4))
	var inset := float(style.get("mark_inset", 1.0))
	var st := HothGeometry.begin()
	var mark_y := y + 0.058
	match mark_kind:
		"chevron":
			for s in sample_path(pts, spacing, inset):
				var p: Vector2 = s["pos"]
				var d: Vector2 = s["dir"]
				var n: Vector2 = s["n"]
				var yaw := atan2(d.x, d.y)
				for side in [-1.0, 1.0]:
					var q := p + n * (float(side) * 0.20)
					var basis := Basis(Vector3.UP, yaw - float(side) * 0.55)
					HothGeometry.add_box_basis(st, Vector3(q.x, mark_y, q.y), Vector3(0.075, 0.012, 0.56), mark_col, basis)
		"studs":
			for s in sample_path(pts, spacing, inset):
				var p: Vector2 = s["pos"]
				var d: Vector2 = s["dir"]
				var n: Vector2 = s["n"]
				var basis := Basis(Vector3.UP, atan2(d.x, d.y))
				for side in [-1.0, 1.0]:
					var q := p + n * (float(side) * half * 0.42)
					HothGeometry.add_box_basis(st, Vector3(q.x, mark_y, q.y), Vector3(0.13, 0.013, 0.18), mark_col, basis)
		"tracks":
			for side in [-1.0, 1.0]:
				var line := HothGeometry.begin()
				# Zwei durchgehende Fahrspur-Rillen.
				var strip := HothGeometry.build_road_strip(pts, 0.052, float(side) * half * 0.44, y + 0.052)
				_add_mesh(parent, "TrackLine%+.0f" % side, strip, _unshaded(mark_col.darkened(0.35)))
				# Kurze helle Mittelticks.
				for s in sample_path(pts, spacing, inset):
					var p: Vector2 = s["pos"]
					var d: Vector2 = s["dir"]
					HothGeometry.add_box_basis(st, Vector3(p.x, mark_y, p.y), Vector3(0.07, 0.012, 0.42), mark_col, Basis(Vector3.UP, atan2(d.x, d.y)))
				line.clear()
		"hazard":
			var idx := 0
			for s in sample_path(pts, spacing, inset):
				var p: Vector2 = s["pos"]
				var d: Vector2 = s["dir"]
				var n: Vector2 = s["n"]
				var basis := Basis(Vector3.UP, atan2(d.x, d.y))
				for k in 3:
					var along := (float(k) - 1.0) * 0.30
					var q := p + d * along + n * (0.10 if (idx + k) % 2 == 0 else -0.10)
					var col := mark_col if (idx + k) % 2 == 0 else DARK_EDGE
					HothGeometry.add_box_basis(st, Vector3(q.x, mark_y, q.y), Vector3(0.10, 0.013, 0.27), col, basis)
				idx += 1
		_:
			for s in sample_path(pts, spacing, inset):
				var p: Vector2 = s["pos"]
				var d: Vector2 = s["dir"]
				var basis := Basis(Vector3.UP, atan2(d.x, d.y))
				HothGeometry.add_box_basis(st, Vector3(p.x, mark_y, p.y), Vector3(0.068, 0.012, 0.52), mark_col, basis)
	var mesh := HothGeometry.commit(st)
	if mesh != null and mesh.get_surface_count() > 0:
		var node_name := "RoadMarkings" if main_visual else "RouteMarkings"
		_add_mesh(parent, node_name, mesh, _unshaded(mark_col))


static func _build_posts(parent: Node3D, pts: Array[Vector2], style: Dictionary, half: float, route_color: Color, y: float) -> void:
	var kind := str(style.get("post_kind", "route_post"))
	var post_col: Color = style.get("post_color", route_color)
	var spacing := float(style.get("post_spacing", 4.0))
	var lateral := half + 0.98
	var post_st := HothGeometry.begin()
	var glow_st := HothGeometry.begin()
	var rock_st := HothGeometry.begin()
	var ice_st := HothGeometry.begin()
	var metal_st := HothGeometry.begin()
	var cloth_st := HothGeometry.begin()
	var use_post := false
	var use_glow := false
	var use_rock := false
	var use_ice := false
	var use_metal := false
	var use_cloth := false
	var idx := 0
	for s in sample_path(pts, spacing, 2.6):
		var p: Vector2 = s["pos"]
		var d: Vector2 = s["dir"]
		var n: Vector2 = s["n"]
		var side := 1.0 if idx % 2 == 0 else -1.0
		var q := p + n * (side * lateral)
		var yaw := atan2(d.x, d.y)
		match kind:
			"cairn":
				use_rock = true
				var rng := RandomNumberGenerator.new()
				rng.seed = 5000 + idx * 37
				var base_col := Color(0.44, 0.50, 0.60).lerp(Color(0.62, 0.66, 0.74), rng.randf() * 0.5)
				use_glow = true
				HothGeometry.add_box_basis(rock_st, Vector3(q.x, y + 0.15, q.y), Vector3(0.42, 0.30, 0.36), base_col, Basis(Vector3.UP, rng.randf_range(-0.6, 0.6)))
				HothGeometry.add_box_basis(rock_st, Vector3(q.x + 0.03, y + 0.40, q.y - 0.02), Vector3(0.30, 0.24, 0.27), base_col.lightened(0.10), Basis(Vector3.UP, rng.randf_range(-0.7, 0.7)))
				HothGeometry.add_box_basis(rock_st, Vector3(q.x, y + 0.59, q.y), Vector3(0.19, 0.16, 0.18), base_col.lightened(0.18), Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)))
				HothGeometry.add_sphere(glow_st, Vector3(q.x, y + 0.74, q.y), 0.070, post_col, 7, 4)
			"ice_pylon":
				use_ice = true
				var lean := Basis(Vector3.BACK, 0.10 * side) * Basis(Vector3.RIGHT, 0.05)
				use_glow = true
				HothGeometry.add_cyl(ice_st, Vector3(q.x, y + 0.34, q.y), 0.015, 0.115, 0.68, 5, Color(0.66, 0.88, 0.98), lean)
				HothGeometry.add_cyl(ice_st, Vector3(q.x + side * 0.11, y + 0.20, q.y + 0.04), 0.01, 0.065, 0.40, 5, Color(0.74, 0.92, 1.0), Basis(Vector3.BACK, 0.24 * side))
				HothGeometry.add_sphere(glow_st, Vector3(q.x - side * 0.04, y + 0.71, q.y), 0.060, post_col, 7, 4)
			"bollard", "pipe":
				use_metal = true
				var is_pipe := kind == "pipe"
				var r_bot := 0.16 if is_pipe else 0.115
				var r_top := 0.135 if is_pipe else 0.085
				var h := 0.40 if is_pipe else 0.54
				use_glow = true
				HothGeometry.add_cyl(metal_st, Vector3(q.x, y + h * 0.5, q.y), r_top, r_bot, h, 8, Color(0.32, 0.38, 0.46))
				HothGeometry.add_cyl(metal_st, Vector3(q.x, y + h + 0.03, q.y), r_top * 0.92, r_top * 0.92, 0.06, 8, post_col, Basis.IDENTITY)
				HothGeometry.add_sphere(glow_st, Vector3(q.x, y + h + 0.13, q.y), 0.065, post_col, 7, 4)
			"flag":
				use_metal = true
				use_cloth = true
				use_glow = true
				HothGeometry.add_cyl(metal_st, Vector3(q.x, y + 0.46, q.y), 0.024, 0.036, 0.92, 6, Color(0.46, 0.52, 0.60))
				HothGeometry.add_box_basis(cloth_st, Vector3(q.x + side * 0.15, y + 0.76, q.y), Vector3(0.26, 0.17, 0.02), post_col, Basis(Vector3.UP, yaw + 0.25))
				HothGeometry.add_sphere(glow_st, Vector3(q.x, y + 0.96, q.y), 0.055, post_col, 7, 4)
			_:
				use_post = true
				use_glow = true
				HothGeometry.add_cyl(post_st, Vector3(q.x, y + 0.26, q.y), 0.032, 0.052, 0.44, 6, post_col.lerp(Color(0.20, 0.26, 0.34), 0.5))
				HothGeometry.add_cyl(glow_st, Vector3(q.x, y + 0.56, q.y), 0.022, 0.050, 0.07, 6, post_col)
				HothGeometry.add_sphere(glow_st, Vector3(q.x, y + 0.61, q.y), 0.050, post_col, 7, 4)
		idx += 1
	var post_name := "GuidePosts" if kind == "beacon" or kind == "route_post" else "RoutePosts"
	if use_post:
		_add_mesh(parent, post_name, HothGeometry.commit(post_st), SurfaceLibrary.create("post"), true)
	if use_metal:
		_add_mesh(parent, "RoutePostMetal", HothGeometry.commit(metal_st), SurfaceLibrary.create("base_metal", {
			"use_vertex_color": true, "vertex_color_srgb": true, "world_space": false,
			"panel_scale": 0.0, "snow_amount": 0.45, "frost": 0.30, "metallic_base": 0.42, "roughness_base": 0.46,
		}), true)
	if use_rock:
		_add_mesh(parent, "RouteCairns", HothGeometry.commit(rock_st), SurfaceLibrary.create("rock", {
			"use_vertex_color": true, "vertex_color_srgb": false, "world_space": false,
			"snow_amount": 0.80, "frost": 0.35, "strata": 0.20, "panel_scale": 0.0, "detail_scale": 0.8,
		}), true)
	if use_ice:
		_add_mesh(parent, "RouteIcePylons", HothGeometry.commit(ice_st), SurfaceLibrary.create("base_metal", {
			"use_vertex_color": true, "vertex_color_srgb": true, "world_space": false,
			"panel_scale": 0.0, "snow_amount": 0.22, "frost": 0.50, "metallic_base": 0.10, "roughness_base": 0.20, "bump_height": 0.004,
		}), true)
	if use_cloth:
		_add_mesh(parent, "RouteFlags", HothGeometry.commit(cloth_st), SurfaceLibrary.create("base_metal", {
			"use_vertex_color": true, "vertex_color_srgb": true, "world_space": false,
			"panel_scale": 0.0, "snow_amount": 0.35, "frost": 0.25, "metallic_base": 0.05, "roughness_base": 0.62,
		}), true)
	if use_glow:
		var glow_mesh := HothGeometry.commit(glow_st)
		var glow_mat := StandardMaterial3D.new()
		glow_mat.albedo_color = post_col
		glow_mat.emission_enabled = true
		glow_mat.emission = post_col
		glow_mat.emission_energy_multiplier = 2.0
		glow_mat.roughness = 0.4
		_add_mesh(parent, "GuidePostLights" if kind == "beacon" or kind == "route_post" else "RoutePostLights", glow_mesh, glow_mat)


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


static func _unshaded(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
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
