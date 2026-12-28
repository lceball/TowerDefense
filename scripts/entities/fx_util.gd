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


static var _soft_dot: GradientTexture2D = null


## Weicher runder Lichtpunkt (weiß, radialer Alpha-Abfall) für Billboards: additive
## Funken und Leuchtquads verlieren ihre harten Quadratkanten.
static func soft_dot_texture() -> GradientTexture2D:
	if _soft_dot != null:
		return _soft_dot
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.32, 0.72, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.62), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	_soft_dot = tex
	return tex


## Unbeschattetes Material mit Alpha (MIX) oder additivem Leuchten (ADD).
## Additive Energien bekommen einen HDR-Faktor, damit sie über die Glow-Schwelle
## (1,42) steigen und einen weichen Schein werfen.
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
	if additive:
		m.albedo_color = Color(color.r * 1.55, color.g * 1.55, color.b * 1.55, color.a)
	else:
		m.albedo_color = color
	return m


## Partikel-Quad (billboard) mit Leucht- oder Rauchmaterial und weichem Lichtpunkt.
static func particle_quad(size: float, additive: bool, color: Color = Color.WHITE) -> QuadMesh:
	var mat := glow_material(color, additive, true)
	mat.albedo_texture = soft_dot_texture()
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = mat
	return quad


## Kugel-Mesh für Partikel (Rauch, Glut, Funken, Feuerball) als facettierter
## Ikosaeder (Low-Poly). subdivisions 0 = 20, 1 = 80, 2 = 320 Dreiecke.
static func particle_sphere(radius: float, material: Material, subdivisions: int = 0) -> ArrayMesh:
	return HothGeometry.build_icosphere_mesh(radius, subdivisions, material)
