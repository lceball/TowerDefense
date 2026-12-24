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
