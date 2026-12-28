class_name PlanetProjection
extends Node3D
## Projizierte 3D-Planetenkugel als Hologramm (Hoth + zwei Platzhalterwelten).
##
## Aufbau: PlanetProjection (Pivot/Mittelpunkt)
##  - Orientation (Basis aus PlanetRotationController) = Rotationsrahmen des INNEREN Planeten
##      - Surface (flach schattiertes Low-Poly-Ikosaeder mit Stil-Relief + Vertexfarben)
##      - Clouds (Wolkenschleier, liegt auf der Oberflaeche und dreht mit)
##      - Markers (nur Hoth): die sechs Missionsmarker, exakt radial auf der Oberflaeche
##      - MissionRoute: holografischer Kampagnenweg zwischen den Markern
##  - HoloShell (kamera-zugewandt, dreht NICHT mit dem inneren Planeten): die transparente
##    Hologramm-Blase um den Planeten
##      - Atmosphere (additiver Fresnel-Saum) / HoloGrid (ausgeblendet)
##  - OrbitRings (OrbitRingA / OrbitRingB / ActivateRing): kamera-zugewandter
##    Halo-Ring um die Planetenscheibe. Die Ringe liegen immer kreisfoermig
##    ausserhalb der Oberflaeche und sind nicht an die Planetendrehung gekoppelt;
##    dadurch wandert bei keiner Maus-Drehung ein Punkt ueber den Planeten.
## Drei Stile: "ice" (Hoth), "desert" (System 02), "verdant" (System 03).

const SURFACE_RADIUS := 1.0
const GRID_RADIUS := 1.034
const CLOUD_RADIUS := 1.058
## Knapp ueber der Oberflaeche: der Atmosphaerenschein liegt als schmaler Saum am
## Planetenrand statt als grosser transparenter Ballon um die Kugel.
const ATMO_RADIUS := 1.085
const MAX_PITCH := PlanetRotationController.MAX_PITCH
const MARKER_SCENE := preload("res://scenes/galaxy/mission_marker.tscn")
const SURFACE_SHADER := preload("res://shaders/galaxy_planet.gdshader")

var planet_id := ""
var profile: Dictionary = {}
var markers: Dictionary = {}
var marker_order: Array[String] = []
var controller: PlanetRotationController = null
var mission_route: PlanetMissionRoute = null

var _orientation: Node3D
var _markers_root: Node3D
var _holo_shell: Node3D
var _rings_root: Node3D
var _surface: MeshInstance3D
var _grid: MeshInstance3D
var _clouds: MeshInstance3D
var _atmo: MeshInstance3D
var _ring_nodes: Array[MeshInstance3D] = []
var _activate_ring: MeshInstance3D
var _surface_mat: ShaderMaterial
var _ring_mat: StandardMaterial3D
var _activate_mat: StandardMaterial3D
var _grid_mat: ShaderMaterial
var _cloud_mat: ShaderMaterial
var _atmo_mat: ShaderMaterial
var _built := false
var _time := 0.0
var _seed_v := 11.0
var _style := "ice"
var _energy := 1.0
var _focus := 1.0
var _reveal := 0.0
var _marker_reveal := 0.0
var _idle_spin := false
var _dragging := false
var _idle_speed := 0.038
var _applied_basis := Basis.IDENTITY
var _view_basis := Basis.IDENTITY


func _ready() -> void:
	if not _built:
		_build()


## Konfiguriert den Planeten anhand eines Profils aus GalaxyPlanetData.planet_profile().
func configure(p_planet_id: String, p_profile: Dictionary) -> void:
	planet_id = p_planet_id
	profile = p_profile.duplicate(true)
	_seed_v = float(profile.get("seed", 11))
	_style = str(profile.get("style", "ice"))
	if not _built:
		_build()
	if controller == null:
		controller = PlanetRotationController.new(
			float(profile.get("yaw_offset", 0.0)),
			float(profile.get("pitch_offset", 0.0)),
			float(profile.get("roll_offset", 0.0)))
	_rebuild_surface()
	_build_markers()
	reset_orientation()
	_apply_palette_to_materials()


func _build() -> void:
	if _built:
		return
	_built = true
	_orientation = Node3D.new()
	_orientation.name = "Orientation"
	add_child(_orientation)
	# Eigene Gruppe fuer die sechs Missionsmarker: identische Basis wie Orientation
	# (kein eigener Versatz, keine eigene Drehung). So haengen alle Marker sichtbar
	# am Rotationsrahmen des inneren Planeten, nicht an einer Huelle.
	_markers_root = Node3D.new()
	_markers_root.name = "Markers"
	_orientation.add_child(_markers_root)
	mission_route = PlanetMissionRoute.new()
	mission_route.name = "MissionRoute"
	_orientation.add_child(mission_route)
	# Transparente Hologramm-Blase: eigene Schicht, kamera-zugewandt wie die Halo-Ringe.
	# Sie umgibt den Planeten, dreht aber nicht mit dem inneren Planeten mit und
	# traegt keine Marker.
	_holo_shell = Node3D.new()
	_holo_shell.name = "HoloShell"
	add_child(_holo_shell)

	_surface_mat = ShaderMaterial.new()
	_surface_mat.shader = SURFACE_SHADER

	_surface = MeshInstance3D.new()
	_surface.name = "Surface"
	_surface.material_override = _surface_mat
	_surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_orientation.add_child(_surface)

	_grid_mat = ShaderMaterial.new()
	_grid_mat.shader = preload("res://shaders/galaxy_holo_grid.gdshader")
	_grid = _make_shell("HoloGrid", GRID_RADIUS, 3, _grid_mat, _holo_shell)
	# Das flaechendeckende Raster wirkte visuell wie Risse und wurde entfernt;
	# holografische Tiefe liefern Atmosphaere, Wolkenbaender, Ringe und Projektion.
	_grid.visible = false

	_cloud_mat = ShaderMaterial.new()
	_cloud_mat.shader = preload("res://shaders/galaxy_clouds.gdshader")
	# Wolken liegen auf der Oberflaeche und drehen mit dem inneren Planeten.
	_clouds = _make_shell("Clouds", CLOUD_RADIUS, 3, _cloud_mat, _orientation)

	_atmo_mat = ShaderMaterial.new()
	_atmo_mat.shader = preload("res://shaders/galaxy_atmosphere.gdshader")
	_atmo = _make_shell("Atmosphere", ATMO_RADIUS, 3, _atmo_mat, _holo_shell)

	# Projektionsringe: segmentierte, additiv leuchtende Halo-Ringe. Sie werden in
	# _apply_rotation kamera-zugewandt ausgerichtet (Kreis um die Planetenscheibe)
	# und drehen weder eigenstaendig noch mit dem Planeten mit.
	_rings_root = Node3D.new()
	_rings_root.name = "OrbitRings"
	add_child(_rings_root)
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ring_mat.albedo_color = Color(0.32, 0.76, 1.0, 0.0)
	_ring_mat.disable_receive_shadows = true
	var ring_a := _make_orbit_ring("OrbitRingA", 1.26, 1.282, 36, 4, _ring_mat)
	var ring_b := _make_orbit_ring("OrbitRingB", 1.40, 1.416, 40, 5, _ring_mat)
	_ring_nodes = [ring_a, ring_b]

	_activate_mat = StandardMaterial3D.new()
	_activate_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_activate_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_activate_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_activate_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_activate_mat.albedo_color = Color(0.62, 0.90, 1.0, 0.0)
	_activate_mat.disable_receive_shadows = true
	_activate_ring = _make_orbit_ring("ActivateRing", 1.52, 1.532, 40, 2, _activate_mat)


## Holografische Hülle: facettierte Ikosaeder-Kugel im selben Facettenraster wie die
## Planetenoberfläche (subdivisions 3 = 1280 Dreiecke).
func _make_shell(node_name: String, radius: float, subdivisions: int, mat: Material, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = HothGeometry.build_icosphere_mesh(radius, subdivisions)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _make_orbit_ring(node_name: String, r_inner: float, r_outer: float, segments: int, skip_every: int, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = HothGeometry.build_ring_mesh(r_inner, r_outer, segments, 0.0, skip_every)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rings_root.add_child(mi)
	return mi


# --- Oberflaeche -----------------------------------------------------------

func _rebuild_surface() -> void:
	_surface.mesh = _build_surface_mesh()
	_apply_palette_to_materials()


func _build_surface_mesh() -> ArrayMesh:
	var subdivisions := clampi(int(profile.get("subdivisions", 4)), 2, 5)
	var tris: Array = HothGeometry.icosphere_triangles(subdivisions)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var count := tris.size() / 3
	verts.resize(count * 3)
	normals.resize(count * 3)
	colors.resize(count * 3)
	var w := 0
	for t in count:
		var a: Vector3 = tris[t * 3]
		var b: Vector3 = tris[t * 3 + 1]
		var c: Vector3 = tris[t * 3 + 2]
		var centroid := ((a + b + c) / 3.0).normalized()
		var h := _relief_at(centroid)
		var col := _surface_color(centroid, h)
		# Reliefhoehe PRO ECKE (nicht pro Dreieck), damit benachbarte Dreiecke an den
		# gemeinsamen Kanten exakt zusammenpassen und keine Spalten entstehen.
		var da := a.normalized()
		var db := b.normalized()
		var dc := c.normalized()
		var va := da * (SURFACE_RADIUS + _relief_at(da))
		var vb := db * (SURFACE_RADIUS + _relief_at(db))
		var vc := dc * (SURFACE_RADIUS + _relief_at(dc))
		var n := (vb - va).cross(vc - va).normalized()
		if n.dot(centroid) < 0.0:
			n = -n
		# Godot zeichnet die Vorderseite im Uhrzeigersinn (siehe HothGeometry.add_tri).
		# icosphere_triangles liefert Dreiecke gegen den Uhrzeigersinn von aussen:
		# mit cull_back wird sonst die Vorderseite verworfen und die Oberflaeche ist
		# nur von innen (Rueckseite) sichtbar. Dann laeuft die sichtbare
		# Planetenoberflaeche optisch entgegen den Markern und der Route.
		if (vb - va).cross(vc - va).dot(centroid) > 0.0:
			var tv := vb
			vb = vc
			vc = tv
		verts[w] = va
		verts[w + 1] = vb
		verts[w + 2] = vc
		normals[w] = n
		normals[w + 1] = n
		normals[w + 2] = n
		colors[w] = col
		colors[w + 1] = col
		colors[w + 2] = col
		w += 3
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _apply_palette_to_materials() -> void:
	# Licht schraeg von links oben: die Tagseite liegt links, rechts laeuft eine
	# weiche Schattenzone um die Kugel, damit die Facetten plastisch wirken.
	var light_dir := Vector3(-0.72, 0.50, 0.44).normalized()
	for mat in [_grid_mat, _cloud_mat, _atmo_mat]:
		if mat != null:
			mat.set_shader_parameter("light_dir", light_dir)
	var pal: Dictionary = profile.get("palette", {})
	var look: Dictionary = profile.get("look", {})
	var atmo_col := Color(0.42, 0.76, 1.0)
	var grid_col := Color(0.44, 0.86, 1.0)
	var cloud_col := Color(0.90, 0.95, 1.0)
	var ring_col := Color(0.36, 0.78, 1.0)
	var rim_strength := 0.62
	var spec_strength := 0.46
	match _style:
		"desert":
			atmo_col = look.get("atmo", Color(1.0, 0.62, 0.30))
			grid_col = look.get("grid", Color(1.0, 0.78, 0.46))
			cloud_col = look.get("cloud", Color(0.98, 0.82, 0.58))
			ring_col = look.get("ring", Color(1.0, 0.70, 0.36))
			_cloud_mat.set_shader_parameter("swirl_scale", 0.82)
			_cloud_mat.set_shader_parameter("coverage", 0.24)
			rim_strength = 0.44
			spec_strength = 0.10
		"verdant":
			atmo_col = look.get("atmo", Color(0.24, 0.92, 0.78))
			grid_col = look.get("grid", Color(0.42, 0.95, 0.82))
			cloud_col = look.get("cloud", Color(0.86, 0.97, 0.95))
			ring_col = look.get("ring", Color(0.30, 0.92, 0.78))
			_cloud_mat.set_shader_parameter("swirl_scale", 1.18)
			_cloud_mat.set_shader_parameter("coverage", 0.16)
			rim_strength = 0.50
			spec_strength = 0.34
		_:
			var ice: Color = pal.get("ice", Color(0.42, 0.68, 0.95))
			var snow: Color = pal.get("snow", Color(0.86, 0.91, 0.97))
			atmo_col = ice.lerp(Color(0.35, 0.72, 1.0), 0.55)
			grid_col = ice.lerp(Color(0.46, 0.90, 1.0), 0.68)
			cloud_col = snow.lerp(Color(0.92, 0.96, 1.0), 0.5)
			ring_col = Color(0.38, 0.80, 1.0)
			_cloud_mat.set_shader_parameter("swirl_scale", 1.0)
			_cloud_mat.set_shader_parameter("coverage", 0.14)
			rim_strength = 0.62
			spec_strength = 0.46
	_cloud_mat.set_shader_parameter("cloud_color", cloud_col)
	_atmo_mat.set_shader_parameter("rim_color", atmo_col)
	_grid_mat.set_shader_parameter("color", grid_col)
	_surface_mat.set_shader_parameter("rim_color", atmo_col)
	_surface_mat.set_shader_parameter("spec_strength", spec_strength)
	_surface_mat.set_meta("rim_strength", rim_strength)
	# Die Eiswelt hat sehr helles Schnee-Albedo. Seit die Oberflaeche von vorn
	# gezeichnet wird (Wicklung in _build_surface_mesh), trifft sie das Tageslicht
	# der Vorderseite; ohne diese Belichtung laufen die Schneefelder weiss zu und
	# die Facetten verlieren ihren Kontrast. Wueste/Ozean bleiben unveraendert.
	_surface_mat.set_meta("exposure", 0.78 if _style == "ice" else 1.0)
	_ring_mat.albedo_color = Color(ring_col.r, ring_col.g, ring_col.b, _ring_mat.albedo_color.a)
	_ring_mat.set_meta("base_color", ring_col)
	_activate_mat.set_meta("base_color", atmo_col.lerp(Color(0.80, 0.94, 1.0), 0.45))
	_apply_visuals()


## Kontinuierliche Reliefhoehe (Einheitskugel, ohne Radius). Marker nutzen denselben Wert.
func _relief_at(dir: Vector3) -> float:
	match _style:
		"desert":
			return _relief_desert(dir)
		"verdant":
			return _relief_verdant(dir)
		_:
			return _relief_ice(dir)


func _relief_ice(dir: Vector3) -> float:
	var s := _seed_v
	var d := dir.normalized()
	var base := sin(d.x * 3.4 + s * 0.7) * sin(d.y * 3.0 + s * 0.3) * sin(d.z * 3.9 + s * 1.1)
	base += 0.55 * sin(d.x * 7.1 - s * 0.4 + d.z * 1.8) * sin(d.y * 6.3 + s * 0.9) * sin(d.z * 7.7 - s * 0.8)
	base += 0.26 * sin(d.x * 13.7 + s * 1.4) * sin(d.y * 15.1 - s * 0.5) * sin(d.z * 12.9 + s * 0.2)
	base /= 1.55
	var ridge_src := sin(d.x * 5.6 + s * 1.9 + d.y * 2.1) * sin(d.z * 5.1 - s * 0.7 + d.x * 1.3)
	ridge_src += 0.4 * sin(d.y * 9.7 + s * 2.6) * sin(d.x * 8.3 - d.z * 2.2)
	var ridge := pow(clampf(1.0 - absf(ridge_src * 0.82), 0.0, 1.0), 3.0)
	var lat := absf(d.y)
	var polar_soft := 1.0 - smoothstep(0.74, 0.95, lat) * 0.55
	var h := (base * 0.026 + ridge * 0.046 * polar_soft) - 0.017
	return clampf(h, -0.058, 0.054)


func _relief_desert(dir: Vector3) -> float:
	var s := _seed_v
	var d := dir.normalized()
	# Weite Dünenfelder (glatte, gerichtete Wellen) ...
	var warp := sin(d.x * 3.1 + s * 0.5) * 0.55 + sin(d.z * 2.7 - s * 0.3) * 0.45
	var dune := sin((d.x * 4.6 + d.z * 3.2) * 2.2 + warp * 2.6) * 0.5 + 0.5
	# ... und schroffe Canyon-/Tafelbergzüge.
	var ridge_src := sin(d.x * 5.2 - s * 0.7 + d.y * 2.2) * sin(d.z * 4.7 + s * 0.9 + d.x * 1.1)
	ridge_src += 0.42 * sin(d.y * 8.9 + s * 1.7) * sin(d.x * 7.3 - d.z * 2.4)
	var mesa := pow(clampf(absf(ridge_src) * 1.12, 0.0, 1.0), 2.4)
	var basin := sin(d.x * 3.6 + s) * sin(d.z * 3.4 - s * 0.4) * sin(d.y * 2.8 + s * 0.2)
	var lat := absf(d.y)
	var polar_soft := 1.0 - smoothstep(0.80, 0.97, lat) * 0.4
	var h := (dune - 0.5) * 0.020 + (mesa - 0.28) * 0.060 * polar_soft - basin * 0.016 - 0.010
	return clampf(h, -0.058, 0.054)


func _relief_verdant(dir: Vector3) -> float:
	var s := _seed_v
	var d := dir.normalized()
	# Organische Landmassen aus mehreren verschobenen Schwingungen (Kontinente/Inseln).
	var cont := sin(d.x * 2.3 + s * 0.4 + sin(d.y * 2.8) * 0.5)
	cont += 0.65 * sin(d.z * 2.7 - s * 0.6 + d.x * 1.4)
	cont += 0.42 * sin(d.y * 4.9 + s * 0.8 + d.z * 2.3)
	cont += 0.22 * sin(d.x * 9.1 - s * 0.2) * sin(d.z * 8.3 + d.y * 3.1)
	var land := smoothstep(-0.08, 0.42, cont)
	var hills := sin(d.x * 8.7 + s) * sin(d.y * 9.3 - s * 0.5) * sin(d.z * 10.1 + s * 0.9)
	var ridge := pow(clampf(1.0 - absf(sin(d.x * 5.1 + d.y * 2.4 + s) * sin(d.z * 4.7 - d.x * 1.3)), 0.0, 1.0), 3.0)
	var h := -0.050 + land * 0.066 + land * (hills * 0.020 + ridge * 0.036)
	return clampf(h, -0.058, 0.052)


func _surface_color(dir: Vector3, h: float) -> Color:
	match _style:
		"desert":
			return _color_desert(dir, h)
		"verdant":
			return _color_verdant(dir, h)
		_:
			return _color_ice(dir, h)


func _color_ice(dir: Vector3, h: float) -> Color:
	var pal: Dictionary = profile.get("palette", {})
	# Eiswelt: helle Schneefelder mit kuehlen Schatten, leuchtende Gletscherbecken,
	# dunkle Gletschertiefen und slate-blaue Hochgrate. Die Kampagnenpalette gibt
	# den Grundton, die Hologramm-Fassung hebt Kontrast und Leuchtkraft.
	var snow: Color = (pal.get("snow", Color(0.86, 0.91, 0.97)) as Color).lerp(Color(0.92, 0.96, 1.0), 0.45)
	var snow_shade: Color = (pal.get("snow_shade", Color(0.56, 0.68, 0.84)) as Color).lerp(Color(0.40, 0.57, 0.85), 0.45)
	var ice: Color = (pal.get("ice", Color(0.42, 0.68, 0.95)) as Color).lerp(Color(0.16, 0.50, 0.94), 0.55)
	var ice_deep: Color = (pal.get("ice_deep", Color(0.10, 0.24, 0.48)) as Color).lerp(Color(0.02, 0.10, 0.36), 0.50)
	var rock: Color = (pal.get("rock", Color(0.30, 0.36, 0.48)) as Color).lerp(Color(0.16, 0.22, 0.38), 0.50)
	var d := dir.normalized()
	var s := _seed_v
	var mottling := 0.5 + 0.5 * sin(d.x * 9.3 + s) * sin(d.y * 8.1 - s * 0.6) * sin(d.z * 10.7 + s * 1.2)
	var drift := 0.5 + 0.5 * sin(d.x * 4.7 - s * 0.9 + d.z * 3.1) * sin(d.y * 5.9 + s * 1.3)
	# Schneefelder: helles Blauweiss, in Mulden kuehlere Schatten.
	var col := snow.lerp(snow_shade, clampf(drift * 0.58 + (mottling - 0.5) * 0.42, 0.0, 0.95))
	col = col.lerp(Color(0.95, 0.98, 1.0), smoothstep(0.58, 0.95, mottling) * 0.50)
	# Gletscherbecken (leuchtend blau) und sehr tiefe Becken (dunkles Eis).
	var basin := clampf((-h - 0.006) / 0.022, 0.0, 1.0)
	col = col.lerp(ice, smoothstep(0.0, 1.0, basin) * 0.92)
	col = col.lerp(ice_deep, clampf((-h - 0.024) / 0.020, 0.0, 1.0) * 0.85)
	# Hochgrate: dunkles Gestein mit Schneeanteil.
	var ridge := clampf((h - 0.016) / 0.024, 0.0, 1.0)
	var rock_mix := smoothstep(0.0, 1.0, ridge) * (0.72 + 0.24 * (1.0 - mottling))
	col = col.lerp(rock, rock_mix)
	# Polkappen: helles, blaeuliches Weiss.
	var cap := smoothstep(0.80, 0.95, absf(d.y))
	col = col.lerp(Color(0.93, 0.97, 1.0), cap * 0.62)
	var jitter := (_hash(Vector3(d.x * 91.7, d.y * 73.3, d.z * 67.1)) - 0.5) * 0.02
	return Color(clampf(col.r + jitter, 0.0, 1.0), clampf(col.g + jitter, 0.0, 1.0), clampf(col.b + jitter * 0.8, 0.0, 1.0), 1.0)


func _color_desert(dir: Vector3, h: float) -> Color:
	var pal: Dictionary = profile.get("palette", {})
	var sand: Color = pal.get("sand", Color(0.86, 0.67, 0.42))
	var sand_hi: Color = pal.get("sand_hi", Color(0.96, 0.82, 0.56))
	var ochre: Color = pal.get("ochre", Color(0.62, 0.40, 0.22))
	var rust: Color = pal.get("rust", Color(0.38, 0.22, 0.14))
	var basalt: Color = pal.get("basalt", Color(0.17, 0.12, 0.11))
	var cap: Color = pal.get("cap", Color(0.95, 0.86, 0.72))
	var d := dir.normalized()
	var s := _seed_v
	var dune := 0.5 + 0.5 * sin((d.x * 4.6 + d.z * 3.2) * 2.2 + (sin(d.x * 3.1 + s * 0.5) * 0.55 + sin(d.z * 2.7 - s * 0.3) * 0.45) * 2.6)
	var mott := 0.5 + 0.5 * sin(d.x * 8.1 + s) * sin(d.z * 7.3 - s * 0.4) * sin(d.y * 6.7 + s * 0.8)
	var col := sand.lerp(ochre, clampf((dune - 0.32) * 0.90 + (mott - 0.5) * 0.34, 0.0, 0.84))
	col = col.lerp(sand_hi, smoothstep(0.62, 0.96, dune) * 0.82)
	# Tiefe Becken: dunkler Basalt / Rost.
	col = col.lerp(rust, clampf((-h - 0.012) / 0.024, 0.0, 1.0) * 0.50)
	col = col.lerp(basalt, clampf((-h - 0.030) / 0.022, 0.0, 1.0) * 0.84)
	# Tafelberge / Grate: roetlicher Fels mit hellem Sandfirst.
	var mesa := clampf((h - 0.012) / 0.026, 0.0, 1.0)
	col = col.lerp(rust, smoothstep(0.0, 1.0, mesa) * 0.74)
	col = col.lerp(sand_hi, smoothstep(0.70, 1.0, mesa) * 0.46)
	var polar := smoothstep(0.86, 0.98, absf(d.y))
	col = col.lerp(cap, polar * 0.50)
	var jitter := (_hash(Vector3(d.x * 87.1, d.y * 79.3, d.z * 63.7)) - 0.5) * 0.04
	return Color(clampf(col.r + jitter, 0.0, 1.0), clampf(col.g + jitter * 0.85, 0.0, 1.0), clampf(col.b + jitter * 0.6, 0.0, 1.0), 1.0)


func _color_verdant(dir: Vector3, h: float) -> Color:
	var pal: Dictionary = profile.get("palette", {})
	var ocean_deep: Color = pal.get("ocean_deep", Color(0.02, 0.13, 0.18))
	var ocean: Color = pal.get("ocean", Color(0.04, 0.28, 0.34))
	var shallow: Color = pal.get("shallow", Color(0.08, 0.48, 0.48))
	var land_dark: Color = pal.get("land_dark", Color(0.05, 0.23, 0.15))
	var land: Color = pal.get("land", Color(0.10, 0.36, 0.20))
	var highland: Color = pal.get("highland", Color(0.36, 0.40, 0.22))
	var ice: Color = pal.get("ice", Color(0.82, 0.93, 0.92))
	var d := dir.normalized()
	var s := _seed_v
	var mott := 0.5 + 0.5 * sin(d.x * 9.7 + s) * sin(d.z * 8.9 - s * 0.5) * sin(d.y * 7.3 + s * 0.9)
	var col := ocean_deep
	var depth_t := clampf((h + 0.050) / 0.040, 0.0, 1.0)
	col = col.lerp(ocean.lerp(Color(0.04, 0.34, 0.44), 0.35), depth_t)
	# Flachwasserzone am Kuestensaum.
	var coast := smoothstep(-0.034, -0.010, h) * (1.0 - smoothstep(-0.006, 0.010, h))
	col = col.lerp(shallow.lerp(Color(0.20, 0.72, 0.62), 0.40), coast * 0.90)
	# Landmassen: dunkle Waelder, helle Vegetation, Hochland.
	var land_t := smoothstep(-0.010, 0.020, h)
	var green := land_dark.lerp(land.lerp(Color(0.16, 0.50, 0.24), 0.35), clampf((h + 0.010) / 0.045 + (mott - 0.5) * 0.35, 0.0, 1.0))
	col = col.lerp(green, land_t)
	col = col.lerp(highland, smoothstep(0.022, 0.046, h) * 0.70)
	# Feiner heller Kuestenschimmer.
	var shore := (1.0 - smoothstep(0.0, 0.008, absf(h + 0.022))) * 0.32
	col = col.lerp(Color(0.50, 0.88, 0.80), shore)
	var polar := smoothstep(0.88, 0.99, absf(d.y))
	col = col.lerp(ice, polar * 0.78)
	var jitter := (_hash(Vector3(d.x * 89.1, d.y * 71.7, d.z * 69.3)) - 0.5) * 0.045
	return Color(clampf(col.r + jitter, 0.0, 1.0), clampf(col.g + jitter, 0.0, 1.0), clampf(col.b + jitter, 0.0, 1.0), 1.0)


func _hash(v: Vector3) -> float:
	var x := sin(v.x * 12.98 + v.y * 78.23 + v.z * 37.71) * 43758.5453
	return x - floorf(x)


# --- Marker ---------------------------------------------------------------

func _build_markers() -> void:
	var host: Node3D = _markers_root if _markers_root != null else _orientation
	for child in host.get_children():
		if child is MissionMarker:
			host.remove_child(child)
			child.queue_free()
	markers.clear()
	marker_order.clear()
	var defs := GalaxyPlanetData.markers_for(planet_id)
	for i in defs.size():
		var def: Dictionary = defs[i]
		var level_id := str(def.get("level_id", ""))
		var dir: Vector3 = def.get("surface_dir", Vector3.ZERO)
		var marker: MissionMarker = MARKER_SCENE.instantiate()
		host.add_child(marker)
		var r := SURFACE_RADIUS + _relief_at(dir) + 0.005
		marker.transform = Transform3D(_surface_basis(dir), dir.normalized() * r)
		var md := GalaxyPlanetData.mission_details(planet_id, level_id)
		marker.configure(md, i)
		markers[level_id] = marker
		marker_order.append(level_id)
	if mission_route != null:
		mission_route.configure(self)


## Rechtshaendige Basis mit lokaler +Y-Achse entlang der Oberflaechennormale.
func _surface_basis(dir: Vector3) -> Basis:
	var up := dir.normalized()
	var ref := Vector3.UP if absf(up.y) < 0.94 else Vector3.RIGHT
	var x := up.cross(ref).normalized()
	var z := x.cross(up).normalized()
	return Basis(x, up, z)


func refresh_markers(progress: CampaignProgress = null) -> void:
	for i in marker_order.size():
		var level_id := marker_order[i]
		var marker: MissionMarker = markers.get(level_id)
		if marker == null:
			continue
		marker.configure(GalaxyPlanetData.mission_details(planet_id, level_id, progress), i)
	if mission_route != null:
		mission_route.refresh_progress(progress)


func get_mission_route() -> PlanetMissionRoute:
	return mission_route


func get_marker(level_id: String) -> MissionMarker:
	return markers.get(level_id) as MissionMarker


## Oberflaechenradius (Welt-Einheiten bei Skalierung 1) in einer lokalen Richtung.
func surface_radius_for_dir(local_dir: Vector3) -> float:
	return SURFACE_RADIUS + _relief_at(local_dir.normalized())


func set_marker_focus(selected_level_id: String, hovered_level_id: String) -> void:
	for level_id in marker_order:
		var marker: MissionMarker = markers.get(level_id)
		if marker == null:
			continue
		marker.set_selected(level_id == selected_level_id)
		marker.set_hovered(level_id == hovered_level_id and level_id != selected_level_id)


## Fortschritt der gestaffelten Markereinblendung (0..1) fuer Marker an Index i.
func marker_reveal_for(index: int) -> float:
	var start := 0.14 + float(index) * 0.10
	return clampf((_marker_reveal - start) / 0.22, 0.0, 1.0)


# --- Steuerung / Darstellung ---------------------------------------------

func reset_orientation() -> void:
	if not _built or controller == null:
		return
	controller.reset()
	_apply_rotation()


## Rahmt die Nutzerdrehung auf die aktuelle Kameraansicht (Bild-Hochachse/
## Bild-Rechtsachse), damit alle Planeten identisch und natuerlich reagieren.
## Die Halo-Ringe werden dabei mit der Kamera ausgerichtet.
func set_view_basis(view_basis: Basis) -> void:
	if not _built or controller == null:
		return
	_view_basis = view_basis.orthonormalized()
	controller.set_view_basis(_view_basis)
	_apply_rotation()


func rotate_view(yaw_delta: float, pitch_delta: float) -> void:
	if not _built or controller == null:
		return
	controller.apply_delta(yaw_delta, pitch_delta)
	_apply_rotation()


## Setzt die aktuelle Ausrichtung direkt (Rueckkehr in die Ausgangslage, Tests).
func set_orientation(yaw_value: float, pitch_value: float) -> void:
	if not _built or controller == null:
		return
	controller.set_angles(yaw_value, pitch_value)
	_apply_rotation()


func yaw() -> float:
	return controller.yaw if controller != null else 0.0


func pitch() -> float:
	return controller.pitch if controller != null else 0.0


## Absolute Neigung inklusive Ruhelage (fuer Tests/QA).
func absolute_pitch() -> float:
	return float(profile.get("pitch_offset", 0.0)) + pitch()


func release_inertia(rad_per_second: Vector2, reduce_motion: bool = false) -> void:
	if controller == null:
		return
	controller.release_with_velocity(rad_per_second, reduce_motion)


func advance_rotation(delta: float) -> void:
	if not _built or controller == null:
		return
	if _dragging:
		return
	# Idle-Spin bewegt nur den Planeten selbst; die Halo-Ringe bleiben als
	# kamera-zugewandter Kranz fest um die Scheibe (siehe _apply_rotation).
	var changed := false
	if _idle_spin and _reveal > 0.15 and _marker_reveal < 0.05 and not is_zero_approx(_idle_speed):
		controller.apply_delta(_idle_speed * delta * _reveal, 0.0)
		changed = true
	if controller.advance(delta):
		changed = true
	if changed:
		_apply_rotation()


func _apply_rotation() -> void:
	if _orientation == null or controller == null:
		return
	var b := controller.basis()
	_orientation.basis = b
	if _rings_root != null:
		# Halo-Ringe zeigen immer zur Kamera: Kreis in der Bildebene um den
		# Planetenmittelpunkt, unabhaengig von der Planetendrehung. _rings_root
		# haengt direkt am Planeten-Pivot (ohne Rotation), daher genuegt die
		# Kamera-Basis als lokale Ringbasis.
		_rings_root.transform = Transform3D(_halo_world_basis(), Vector3.ZERO)
	if _holo_shell != null:
		# Die transparente Blase bleibt wie die Halo-Ringe ruhig um die Scheibe liegen
		# und dreht nicht mit dem inneren Planeten mit.
		_holo_shell.transform = Transform3D(_halo_world_basis(), Vector3.ZERO)
	_applied_basis = b


## Welt-Basis der Halo-Ebene: lokale X-Achse = Bild-rechts, lokale Y-Achse
## (Ringnormale) von der Kamera weg, lokale Z-Achse = Bild-hoch.
func _halo_world_basis() -> Basis:
	var x := _view_basis.x.normalized()
	var y := (-_view_basis.z).normalized()
	var z := _view_basis.y.normalized()
	return Basis(x, y, z).orthonormalized()


func set_dragging(value: bool) -> void:
	_dragging = value


func set_idle_rotation(enabled: bool) -> void:
	_idle_spin = enabled


func set_energy(value: float) -> void:
	_energy = clampf(value, 0.0, 2.0)
	_apply_visuals()


## 0 = kleiner Nebenplanet, 1 = aktiver fokussierter Planet.
func set_focus(value: float) -> void:
	_focus = clampf(value, 0.0, 1.0)
	_apply_visuals()


func set_reveal(value: float) -> void:
	_reveal = clampf(value, 0.0, 1.0)
	visible = _reveal > 0.005
	_apply_visuals()


func set_marker_reveal(value: float) -> void:
	_marker_reveal = clampf(value, 0.0, 1.0)
	# Der holografische Weg erscheint und verschwindet gemeinsam mit den Markern.
	if mission_route != null:
		mission_route.set_route_reveal(_marker_reveal)


## Verbindet die Marker mit dem aktuellen Kamerablick: Marker auf der Rueckseite werden
## weich ausgeblendet. Liefert je Level-ID die Sichtbarkeitsdaten fuer Picking/Connector.
func update_marker_views(camera: Camera3D) -> Dictionary:
	var out: Dictionary = {}
	if not _built or camera == null:
		return out
	for i in marker_order.size():
		var level_id := marker_order[i]
		var marker: MissionMarker = markers.get(level_id)
		if marker == null:
			continue
		var anchor := marker.anchor_world()
		var normal := marker.outward_normal_world()
		var to_cam := camera.global_position - anchor
		var dist := maxf(to_cam.length(), 0.001)
		to_cam /= dist
		var facing := normal.dot(to_cam)
		var fade := smoothstep(0.0, 0.24, facing)
		if facing <= 0.0:
			fade = 0.0
		var reveal := marker_reveal_for(i)
		marker.apply_view(fade, reveal)
		out[level_id] = {"facing": facing, "fade": fade, "reveal": reveal, "anchor": anchor, "normal": normal}
	return out


func _process(delta: float) -> void:
	if not _built or not is_visible_in_tree():
		return
	_time += delta
	advance_rotation(delta)


func _apply_visuals() -> void:
	if not _built:
		return
	var e := _energy
	var rv := _reveal
	var f := _focus
	# Aktiver Planet: kraeftigere Atmosphaere, dezente Wolken; Nebenplaneten ruhiger.
	# (Das flaechendeckende Holo-Raster bleibt ausgeblendet, siehe _build.)
	_grid_mat.set_shader_parameter("strength", 0.0)
	_cloud_mat.set_shader_parameter("opacity", (0.085 + 0.20 * f + 0.075 * e) * rv)
	_atmo_mat.set_shader_parameter("strength", clampf((0.42 + 0.34 * f + 0.16 * e) * rv, 0.0, 1.0))
	var base_rim := float(_surface_mat.get_meta("rim_strength", 0.6))
	_surface_mat.set_shader_parameter("rim_strength", base_rim * (0.55 + 0.22 * e + 0.25 * f) * (0.25 + 0.75 * rv))
	_surface_mat.set_shader_parameter("glow", (0.02 + 0.05 * e + 0.035 * f) * rv)
	var exposure := float(_surface_mat.get_meta("exposure", 1.0))
	_surface_mat.set_shader_parameter("brightness", (0.64 + 0.20 * e + 0.18 * f) * (0.25 + 0.75 * rv) * exposure)
	var base_ring: Color = _ring_mat.get_meta("base_color", Color(0.36, 0.78, 1.0))
	_ring_mat.albedo_color = Color(base_ring.r, base_ring.g, base_ring.b, clampf((0.08 + 0.20 * f + 0.08 * e) * rv, 0.0, 0.48))
	if _activate_ring != null:
		var act_col: Color = _activate_mat.get_meta("base_color", Color(0.62, 0.90, 1.0))
		_activate_mat.albedo_color = Color(act_col.r, act_col.g, act_col.b, clampf((0.05 + 0.26 * f) * rv * smoothstep(0.0, 0.5, e), 0.0, 0.50))
		_activate_ring.visible = _focus > 0.04 and rv > 0.05
