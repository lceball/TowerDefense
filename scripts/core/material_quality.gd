class_name MaterialQuality
extends RefCounted
## Wendet die Texturfilterqualität auf alle Standard-Materialien (BaseMaterial3D) der Szene
## an. ShaderMaterial-Sampler haben feste Filter-Hinweise im Shader und bleiben unberührt;
## Texturdateien selbst werden nie verändert.

## Setzt den Filter auf alle erreichbaren BaseMaterial3D-Materialien unter root_node.
## Liefert die Anzahl der angefassten Materialflächen (für Tests/Doku).
static func apply_texture_filter(root_node: Node, level: String) -> int:
	if root_node == null:
		return 0
	var filter: BaseMaterial3D.TextureFilter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	match level:
		"bilinear":
			filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		"aniso":
			filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _visit(root_node, filter)


## Setzt das Oberflächenmuster (Shader-Parameter "detail") aller Materialien mit Detail-Uniform
## (hardsurface, hoth_snow, hoth_ice; MeshInstance3D, MultiMeshInstance3D, GPUParticles3D)
## unter root_node. "high" = volle Muster, "low" = schneller Malstil ohne Kacheln, Fugen,
## Abnutzung, Schmutz, Frost, Funken und zweite Rauschstufe im Gelände (Farben, Schneekappen
## und Grundformen bleiben). Liefert die Anzahl der angefassten Materialflächen.
static func apply_surface_detail(root_node: Node, level: String) -> int:
	if root_node == null:
		return 0
	return _visit_surface_detail(root_node, 1.0 if level == "high" else 0.0)


static func _visit_surface_detail(node: Node, value: float) -> int:
	var count := 0
	var meshes: Array[Mesh] = []
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if _set_surface_detail(mi.material_override, value):
			count += 1
		meshes.append(mi.mesh)
	elif node is MultiMeshInstance3D:
		var mmi := node as MultiMeshInstance3D
		if mmi.multimesh != null:
			meshes.append(mmi.multimesh.mesh)
	elif node is GPUParticles3D:
		var gp := node as GPUParticles3D
		if gp.draw_pass_1 is Mesh:
			meshes.append(gp.draw_pass_1 as Mesh)
		if _set_surface_detail(gp.material_override, value):
			count += 1
	for mesh in meshes:
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			if _set_surface_detail(mesh.surface_get_material(i), value):
				count += 1
	for child in node.get_children():
		count += _visit_surface_detail(child, value)
	return count


static func _set_surface_detail(mat: Material, value: float) -> bool:
	var sm := mat as ShaderMaterial
	if sm == null or sm.shader == null:
		return false
	var path := sm.shader.resource_path
	if not (path.contains("hardsurface") or path.contains("hoth_snow") or path.contains("hoth_ice")):
		return false
	sm.set_shader_parameter("detail", value)
	return true


static func _visit(node: Node, filter: BaseMaterial3D.TextureFilter) -> int:
	var count := 0
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var override := mi.material_override
		if override is BaseMaterial3D:
			(override as BaseMaterial3D).texture_filter = filter
			count += 1
		var mesh := mi.mesh
		if mesh != null:
			for i in mesh.get_surface_count():
				var mat := mesh.surface_get_material(i)
				if mat is BaseMaterial3D:
					(mat as BaseMaterial3D).texture_filter = filter
					count += 1
	for child in node.get_children():
		count += _visit(child, filter)
	return count
