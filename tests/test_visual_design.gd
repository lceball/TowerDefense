extends TestCase
## Prüfungen für das zentrale Designsystem und die Low-Poly-Neugestaltung:
## Ikosaeder-Facetten, Eisplanet/Mond, Himmel-Shader, Kampagnen-Planetenbilder,
## Farbpalette und sichtbare Upgrade-Details aller vier Einheiten.

const GEO := preload("res://scripts/world/hoth_geometry.gd")
const STYLE := preload("res://scripts/world/visual_style.gd")
const BACKDROP_SCRIPT := preload("res://scripts/world/space_backdrop.gd")
const CAMPAIGN_SCRIPT := preload("res://scripts/ui/galaxy_preview_art.gd")
const TOWER_SCENE := preload("res://scenes/towers/tower_basic.tscn")
const SETTINGS_PATH := "user://test_visual_design_settings.cfg"

var _backdrop = null


func before_each() -> void:
	OS.set_environment("EB_SETTINGS_PATH", SETTINGS_PATH)
	if FileAccess.file_exists(SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))


func after_each() -> void:
	_backdrop = null
	if FileAccess.file_exists(SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))
	OS.set_environment("EB_SETTINGS_PATH", "")


func _edge_key(a: Vector3, b: Vector3) -> String:
	var ka := "%.3f,%.3f,%.3f" % [a.x, a.y, a.z]
	var kb := "%.3f,%.3f,%.3f" % [b.x, b.y, b.z]
	if ka < kb:
		return ka + "|" + kb
	return kb + "|" + ka


func _head_vertex_count(tower: Tower) -> int:
	var total := 0
	var stack: Array[Node] = [tower.get_visual().get_head()]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is ArrayMesh:
			var arrays := ((n as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)
			if arrays.size() > Mesh.ARRAY_VERTEX:
				total += (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for c in n.get_children():
			stack.append(c)
	return total


func test_icosphere_is_closed_uniform_and_low_poly() -> void:
	var base := GEO.icosphere_triangles(0)
	check_eq(base.size(), 20 * 3, "Ikosaeder-Basis hat 20 Dreiecke")
	var tris := GEO.icosphere_triangles(2)
	check_eq(tris.size(), 320 * 3, "Unterteilung 2 hat 320 Dreiecke")
	var edges := {}
	var min_area := 1.0e9
	var max_area := 0.0
	for i in range(0, tris.size(), 3):
		var a: Vector3 = tris[i]
		var b: Vector3 = tris[i + 1]
		var c: Vector3 = tris[i + 2]
		for v in [a, b, c]:
			check_almost_eq((v as Vector3).length(), 1.0, 0.0001, "Eckpunkte liegen auf der Einheitskugel")
		var cross := (b - a).cross(c - a)
		var area := cross.length() * 0.5
		min_area = minf(min_area, area)
		max_area = maxf(max_area, area)
		check(cross.dot(a + b + c) > 0.0, "Dreiecke sind von außen gegen den Uhrzeigersinn gewickelt")
		for pair in [[a, b], [b, c], [c, a]]:
			var k := _edge_key(pair[0], pair[1])
			edges[k] = int(edges.get(k, 0)) + 1
	var open_edges := 0
	var non_manifold := 0
	for k in edges:
		if int(edges[k]) == 1:
			open_edges += 1
		elif int(edges[k]) != 2:
			non_manifold += 1
	check_eq(open_edges, 0, "geschlossene Kugel ohne offene Kanten")
	check_eq(non_manifold, 0, "jede Kante gehört zu genau zwei Dreiecken")
	check(min_area > 0.003, "gleichmäßig große Facetten, keine Splitter (%.4f)" % min_area)
	check(max_area < min_area * 4.0, "Facetten unterscheiden sich nicht extrem (%.4f .. %.4f)" % [min_area, max_area])


func test_icosphere_mesh_has_flat_facet_normals() -> void:
	var st := GEO.begin()
	GEO.add_icosphere(st, Vector3(0.0, 1.0, 0.0), 2.0, Color.WHITE, 1)
	var mesh := GEO.commit(st)
	var arrays := mesh.surface_get_arrays(0)
	var verts := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var normals := arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
	check_eq(verts.size(), 80 * 3, "Unterteilung 1: 80 Dreiecke mit je drei eigenen Ecken")
	var center := Vector3(0.0, 1.0, 0.0)
	var flat_facets := 0
	for t in range(0, verts.size(), 3):
		check_eq(normals[t], normals[t + 1], "flache Normale je Dreieck")
		check_eq(normals[t + 1], normals[t + 2])
		# Godot-Frontflaechen laufen im Uhrzeigersinn von aussen → Frontnormale = (c-a)x(b-a).
		var face_n := (verts[t + 2] - verts[t]).cross(verts[t + 1] - verts[t]).normalized()
		check(normals[t].dot(face_n) > 0.999, "Normale ist die Flaechennormale des Dreiecks")
		check((verts[t + 1] - verts[t]).cross(verts[t + 2] - verts[t]).dot(normals[t]) < 0.0, "Wicklung: Vorderseite im Uhrzeigersinn")
		check(normals[t].dot(verts[t] - center) > 0.0, "Normale zeigt nach aussen")
		# Eine echte Facette: die Normale weicht von der Kugelradialen ab.
		if normals[t].dot((verts[t] - center).normalized()) < 0.999:
			flat_facets += 1
	check_eq(flat_facets, 80, "alle 80 Dreiecke sind sichtbar flache Facetten")


func test_planet_and_moon_use_faceted_icosphere() -> void:
	_backdrop = BACKDROP_SCRIPT.new()
	root.add_child(_backdrop)
	var planet: MeshInstance3D = _backdrop.get_planet()
	check_not_null(planet, "Eisplanet vorhanden")
	var planet_mesh := planet.mesh as ArrayMesh
	check_not_null(planet_mesh)
	var pverts := planet_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	check_eq(pverts.size(), 1280 * 3, "Planet: 1280 gleichmäßige Dreiecksfacetten")
	for i in pverts.size():
		check_almost_eq(pverts[i].length(), 1.0, 0.001, "Planeten-Ecken liegen auf der Einheitskugel")
	var moon := _backdrop.get_node_or_null("Moon") as MeshInstance3D
	check_not_null(moon, "Mond vorhanden")
	var mverts := (moon.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	check_eq(mverts.size(), 320 * 3, "Mond: 320 Dreiecksfacetten")
	var mat := planet.material_override as ShaderMaterial
	check(mat != null and mat.shader.resource_path.ends_with("space_planet.gdshader"))
	check((mat.get_shader_parameter("light_dir") as Vector3).length() > 0.5, "Planet hat eine Lichtrichtung")
	root.remove_child(_backdrop)
	_backdrop.free()
	_backdrop = null


func test_hoth_sky_uses_soft_gradient_and_sheet_nebula() -> void:
	var src := FileAccess.get_file_as_string("res://shaders/hoth_sky.gdshader")
	check(src.contains("smoothstep(0.080, 0.190, h)"), "Himmelsverlauf nutzt weiche Farbstufen")
	check(not src.contains("zenith_color, step(0.62, h)"), "keine harte Zenit-Kante mehr")
	check(src.contains("sheet_a") and src.contains("sheet_b"), "Weltraum-Nebel in klaren Flachstufen")
	check(src.contains("float star_layer"), "Sternenschichten vorhanden")
	check(not src.contains("/ 6.2831853 + 0.5, dir.y * 1.4"), "keine gestreckte Sternprojektion")


func test_planet_shader_builds_facets_from_geometry() -> void:
	var src := FileAccess.get_file_as_string("res://shaders/space_planet.gdshader")
	check(src.contains("floor(fn * 400.0 + 0.5)"), "Facetten-Kennung aus der Facetten-Normale")
	check(src.contains("smoothstep(-0.20, 0.28, ndl)"), "Tag-/Nacht-Übergang über die Facetten-Normalen")
	check(src.contains("uniform float ice_amount"), "Eismenge bleibt als Parameter erhalten")
	check(src.contains("uniform float cloud_amount"), "Wolkenmenge bleibt als Parameter erhalten")


func test_campaign_planet_icons_are_faceted_low_poly() -> void:
	var hoth := CAMPAIGN_SCRIPT.planet_texture("ice", 11)
	var img := hoth.get_image()
	check_eq(img.get_width(), 120)
	check_eq(img.get_height(), 120)
	check_almost_eq(img.get_pixel(1, 1).a, 0.0, 0.01, "Ecken sind transparent")
	check(img.get_pixel(60, 60).a > 0.99, "Planet ist in der Mitte deckend")
	var counts := {}
	for y in range(0, 120, 2):
		for x in range(0, 120, 2):
			var c := img.get_pixel(x, y)
			if c.a > 0.9:
				counts[c.to_rgba32()] = true
	check(counts.size() >= 24, "viele feste Facettentöne statt Pixelmuster (%d)" % counts.size())
	var tatooine := CAMPAIGN_SCRIPT.planet_texture("desert", 23)
	var mustafar := CAMPAIGN_SCRIPT.planet_texture("lava", 53)
	check(hoth.get_image().get_pixel(45, 60) != tatooine.get_image().get_pixel(45, 60), "Planeten unterscheiden sich")
	check(hoth.get_image().get_pixel(45, 60) != mustafar.get_image().get_pixel(45, 60), "Vulkanplanet unterscheidet sich")


func test_visual_style_defines_binding_palette() -> void:
	var p: Dictionary = STYLE.palette()
	for key in ["ice_light", "ice_mid", "ice_deep", "snow_white", "snow_shadow", "steel", "gunmetal",
			"energy_amber", "energy_cyan", "clone_blue", "clone_orange",
			"hull_imperial", "hull_republic", "faction_red", "faction_gold", "ui_ink", "ui_accent"]:
		check(p.has(key), "Palette enthält %s" % key)
	for key in ["ice_light", "ice_mid", "snow_white", "snow_shadow"]:
		check(STYLE.is_cool_ice(p[key] as Color), "%s ist ein kühler Eis-/Schneeton" % key)
	check(p["sabre_ahsoka"] != p["sabre_anakin"], "Ahsoka und Anakin haben unterschiedliche Klingenfarben")
	check(p["clone_blue"] != p["clone_orange"], "Die Klonkrieger tragen unterschiedliche Truppfarben")
	check_eq(p["ui_ink"], UIStyle.BG, "UI-Tinte entspricht UIStyle")
	check_eq(p["ui_accent"], UIStyle.ACCENT, "UI-Akzent entspricht UIStyle")
	check_eq(p["ui_credits"], UIStyle.CREDITS, "Credits-Farbe entspricht UIStyle")
	check(int(STYLE.POLY_BUDGET["planet"]) >= 1400, "Planeten-Budget deckt den Eisplaneten ab")


func _assert_flat_facets(mesh: ArrayMesh, label: String) -> int:
	var arrays := mesh.surface_get_arrays(0)
	var verts := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var normals := arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
	check_not_null(arrays[Mesh.ARRAY_COLOR], "%s: Vertexfarben vorhanden" % label)
	check_eq(verts.size() % 3, 0, "%s: Dreiecksliste" % label)
	for t in range(0, verts.size(), 3):
		check_eq(normals[t], normals[t + 1], "%s: flache Normale je Dreieck" % label)
		check_eq(normals[t + 1], normals[t + 2], "%s: flache Normale je Dreieck" % label)
		var face_n := (verts[t + 2] - verts[t]).cross(verts[t + 1] - verts[t])
		check(face_n.length_squared() > 0.0000001, "%s: keine entartete Facette" % label)
		check(normals[t].dot(face_n.normalized()) > 0.999, "%s: Normale ist die Flaechennormale" % label)
	return verts.size() / 3


func test_art_direction_defines_low_poly_rules_and_budgets() -> void:
	check(STYLE.ART_DIRECTION.contains("Low-Poly"), "Stilrichtung ist Premium Stylized Low-Poly Sci-Fi")
	for key in ["characters", "enemies", "buildings", "landscape", "deco", "main_menu", "hologram", "materials"]:
		check(STYLE.STYLE_RULES.has(key) and str(STYLE.STYLE_RULES[key]).length() > 40, "Stilregel %s ist verbindlich definiert" % key)
	check(STYLE.FLAT_SHADING_RULES.has("method") and str(STYLE.FLAT_SHADING_RULES["method"]).contains("SurfaceTool"), "Flat-Shading-Regeln nennen SurfaceTool/Per-Face-Normalen")
	for key in ["character", "walker", "boss", "capital_ship", "prop", "deco_small", "deco_prop", "emplacement", "building", "projector", "hologram", "planet", "background_prop"]:
		check(STYLE.POLY_BUDGET.has(key) and int(STYLE.POLY_BUDGET[key]) > 0, "Polygonbudget %s definiert" % key)
	check(int(STYLE.POLY_BUDGET["deco_small"]) < int(STYLE.POLY_BUDGET["deco_prop"]), "kleine Deko bleibt sparsamer als mittlere Props")
	check(int(STYLE.POLY_BUDGET["prop"]) < int(STYLE.POLY_BUDGET["character"]), "Figuren haben mehr Budget als einzelne Props")
	check(int(STYLE.POLY_BUDGET["character"]) < int(STYLE.POLY_BUDGET["boss"]), "Bosse haben das größte Figurenbudget")
	for key in ["structure", "metal", "wood", "snow", "ice", "holo_metal", "hull_sd", "hull_venator", "hull_stripe", "fighter", "speeder", "armor_clone", "armor_trooper", "armor_walker", "cloth_jedi", "skin", "figure_metal"]:
		check(STYLE.MATERIAL_TYPES.has(key), "Materialtyp %s definiert" % key)
	var mats: Dictionary = STYLE.MATERIAL_TYPES
	for key in ["structure", "metal", "wood", "snow", "ice", "holo_metal", "hull_sd", "hull_venator", "hull_stripe", "fighter", "speeder"]:
		var preset := str(mats[key]["preset"])
		var mat := SurfaceLibrary.create(preset)
		check(mat != null, "Materialtyp %s verweist auf ein gueltiges Preset" % key)
		if mat != null:
			check(mat.shader != null and mat.shader.resource_path.ends_with("hardsurface.gdshader"), "Preset %s nutzt den Facetten-Oberflaechen-Shader" % preset)
			check(float(mat.get_shader_parameter("facet_tint")) >= 0.10, "Preset %s hat Facettentoene" % preset)
			check(float(mat.get_shader_parameter("facet_edge")) >= 0.18, "Preset %s hat Facettenkanten" % preset)
			check(float(mat.get_shader_parameter("bump_height")) <= 0.001, "Preset %s ohne starke Bump-/Normalwirkung" % preset)
			check(float(mat.get_shader_parameter("panel_scale")) <= 0.70, "Preset %s mit grobem oder ohne Plattenraster" % preset)


func test_low_poly_geometry_helpers_create_faceted_parts() -> void:
	var chamfer := GEO.begin()
	GEO.add_chamfer_box_basis(chamfer, Vector3.ZERO, Vector3(2.0, 1.0, 1.5), Color(0.6, 0.7, 0.8))
	var chamfer_mesh := GEO.commit(chamfer)
	var chamfer_tris := _assert_flat_facets(chamfer_mesh, "Chamfer-Quader")
	check_eq(chamfer_tris, 44, "abgeschraegter Quader hat 44 Dreiecke")
	var chunk := GEO.begin()
	GEO.add_rock_chunk_basis(chunk, Vector3.ZERO, Vector3(2.0, 1.4, 1.8), Color(0.4, 0.5, 0.6))
	var chunk_mesh := GEO.commit(chunk)
	check_eq(_assert_flat_facets(chunk_mesh, "Felsblock"), 12, "unregelmaessiger Felsblock hat 12 Dreiecke")
	var crag := GEO.begin()
	GEO.add_crag(crag, Vector3.ZERO, 1.2, 3.4, Color(0.45, 0.56, 0.7), 6, 2.0)
	var crag_mesh := GEO.commit(crag)
	var crag_tris := _assert_flat_facets(crag_mesh, "Felsspitze")
	check(crag_tris >= 30 and crag_tris <= int(STYLE.POLY_BUDGET["prop"]), "Crag bleibt im Prop-Budget (%d Dreiecke)" % crag_tris)
	# Der Crag muss eine echte Spitze besitzen (hoechster Punkt deutlich ueber dem Sockel).
	var crag_verts := crag_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var max_y := -99.0
	for v in crag_verts:
		max_y = maxf(max_y, v.y)
	check(max_y >= 3.0, "Felsspitze laeuft nach oben zu (%.2f)" % max_y)
	var drift_mesh := GEO.build_snow_drift_mesh()
	var drift_tris := _assert_flat_facets(drift_mesh, "Schneewehe")
	check_eq(drift_tris, 18, "Schneewehe hat 18 facettierte Dreiecke")
	var drift_verts := drift_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var drift_max_y := -99.0
	var drift_min_y := 99.0
	for v in drift_verts:
		drift_max_y = maxf(drift_max_y, v.y)
		drift_min_y = minf(drift_min_y, v.y)
	check(drift_max_y > 0.8 and drift_min_y > -0.01, "Schneewehe ist ein flacher Dünenrücken auf dem Boden (%.2f..%.2f)" % [drift_min_y, drift_max_y])


func test_skill_tree_milestones_add_visible_geometry_for_every_unit() -> void:
	# Die früheren Ausbau-Stufen 2/3 sind jetzt Capstone- (Knotenstufe 4) und
	# Meister-Meilensteine (Knotenstufe 5) im Skill Tree; ohne Skills bleibt die Basisausführung.
	for type in GameData.tower_types():
		var counts: Array[int] = []
		for target_tier in [1, 2, 3]:
			var tower := TOWER_SCENE.instantiate() as Tower
			tower.configure(type)
			root.add_child(tower)
			tower.set_physics_process(false)
			if target_tier >= 2:
				tower.add_xp(100000.0)
				var unlocked := 0
				for id in SkillTrees.node_ids(type):
					if tower.visual_tier() >= target_tier:
						break
					if unlocked >= 5:
						break
					if tower.unlock_skill(id):
						unlocked += 1
				check_eq(tower.visual_tier(), target_tier, "%s: Skill-Meilenstein %d erreicht" % [type, target_tier])
			counts.append(_head_vertex_count(tower))
			root.remove_child(tower)
			tower.free()
		check(counts[1] > counts[0], "%s: Capstone-Knoten ergänzt sichtbare Ausrüstung (%d → %d)" % [type, counts[0], counts[1]])
		check(counts[2] > counts[1], "%s: Meister-Knoten ergänzt sichtbare Ausrüstung (%d → %d)" % [type, counts[1], counts[2]])
