class_name FXUtil
extends RefCounted
## Kleine Bauhilfen für die gepoolten Kampfeffekte (Farbverläufe, Kurven, Materialien).


## Baut einen Farbverlauf aus [[offset, Color], ...] (aufsteigend sortiert).
static func gradient(stops: Array) -> Gradient:
	var g := Gradient.new()
	var n := stops.size()
	g.offsets = PackedFloat32Array([float(stops[0][0]), float(stops[n - 1][0])])
	g.colors = PackedColorArray([stops[0][1], stops[n - 1][1]])
	for i in range(1, n - 1):
		g.add_point(float(stops[i][0]), stops[i][1])
	return g


## Baut eine Kurve aus [[time, value], ...].
static func curve(points: Array) -> Curve:
	var c := Curve.new()
	c.min_value = 0.0
	c.max_value = 2.0
	for p in points:
		c.add_point(Vector2(float(p[0]), float(p[1])))
	return c


## Unbeschattetes Material mit Alpha (MIX) oder additivem Leuchten (ADD).
static func glow_material(color: Color, additive: bool = true, billboard: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	if billboard:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
	m.albedo_color = color
	return m


## Partikel-Quad (billboard) mit Leucht- oder Rauchmaterial.
static func particle_quad(size: float, additive: bool, color: Color = Color.WHITE) -> QuadMesh:
	var mat := glow_material(color, additive, true)
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = mat
	return quad


## Kugel-Mesh für Partikel (Rauch, Glut, Funken).
static func particle_sphere(radius: float, material: Material, segments: int = 8, rings: int = 4) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = rings
	mesh.material = material
	return mesh
