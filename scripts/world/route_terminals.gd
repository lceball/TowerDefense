class_name RouteTerminals
extends Node3D
## Levelspezifische Start- und Endobjekte je Route.
##
## Jede Route besitzt ein eigenstaendiges Bauwerk, das zur Umgebung des Levels passt:
## Felsspalte, Eisspalt, Eisbogen, Uferstation, Fabrikhalle, Rohrportal,
## Containerstapel, Bergtor, Eishoehle, Stollenmundloch, Festungstor, Gletschervault
## bzw. Canyon-Aussenposten, Relaisstation, Habitat, Wetterhuette, Turbinenhalle,
## Laderampe, Lagerhaus, Bergredoute, Blockhaus, Felsenschleuse, Reaktortor,
## Gletscherschleuse und Schneebecken-Bunker.
##
## Die Objekte stehen exakt auf dem ersten/letzten Wegpunkt, sind entlang der
## Fahrtrichtung ausgerichtet und halten die Durchgangsbreite (half + 0.42) frei.
## Laternen oder Leuchtpfosten entlang der Strecke gibt es nicht; Licht sitzt
## ausschliesslich integriert in Tueren, Fenstern und Bauwerken.

const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")

const LANDMARK_FAMILIES := {
	"canyon_tunnel": "cliff_fissure", "ice_crevice": "ice_cleft", "ice_arch": "ice_arch",
	"lake_station_gate": "shore_station", "factory_gate": "factory_hall", "service_tunnel": "pipe_culvert",
	"container_gate": "container_stack", "ridge_pass_arch": "crag_gate", "ice_cave": "ice_cavern",
	"rock_tunnel": "mine_adit", "fortress_gate": "fortress_gatehouse", "glacier_cave": "glacier_vault",
	"snow_trench": "snow_trench",
	"canyon_bunker": "canyon_outpost", "north_service_hatch": "power_relay",
	"lake_base_gate": "lake_habitat", "south_outpost_gate": "weather_hut",
	"factory_main_gate": "turbine_hall", "loading_dock": "loading_bay",
	"cargo_shutter": "container_warehouse", "ridge_base_gate": "ridge_redoubt",
	"ridge_north_door": "blockhouse", "ridge_south_sally": "rock_sally",
	"fortress_blast_gate": "reactor_gate", "glacier_sally": "glacier_sally",
	"basin_sally": "basin_bunker",
}


func build(world: HothWorld) -> void:
	# Stil- und Portaldaten kommen direkt aus der Leveldefinition, damit der Aufbau
	# auch beim ersten Weltstart (ueber HothWorld._ready) schon vollstaendig ist.
	var level_routes: Dictionary = HothLevels.get_level(world.level_id).get("routes", {})
	for rid in RouteData.ORDER:
		var def: Dictionary = level_routes.get(rid, {})
		var wps: Array[Vector3] = world.get_route_waypoints(rid)
		if wps.size() < 2:
			continue
		var style := RouteStyleData.get_style(str(def.get("road_style", "echo_ice")))
		var color := RouteData.route_color(rid)
		var start_kind := str(def.get("start_kind", ""))
		var end_kind := str(def.get("end_kind", ""))
		if start_kind == "glacier_gate":
			# Level 1 nutzt die bestehenden Toranlagen (GlacierGate/HangarGate).
			pass
		else:
			var start2 := Vector2(wps[0].x, wps[0].z)
			var dir_s := (Vector2(wps[1].x, wps[1].z) - start2).normalized()
			_add_terminal("StartTerminal_" + rid, start2, dir_s, style, color, start_kind, true, rid)
		if end_kind == "hangar_gate":
			pass
		else:
			var end2 := Vector2(wps[wps.size() - 1].x, wps[wps.size() - 1].z)
			var prev2 := Vector2(wps[wps.size() - 2].x, wps[wps.size() - 2].z)
			var dir_e := (end2 - prev2).normalized()
			_add_terminal("EndTerminal_" + rid, end2, dir_e, style, color, end_kind, false, rid)


func _add_terminal(node_name: String, pos: Vector2, dir: Vector2, style: Dictionary, color: Color, kind: String, is_start: bool, route_id: String) -> void:
	var node := Node3D.new()
	node.name = node_name
	add_child(node)
	node.position = Vector3(pos.x, 0.0, pos.y)
	node.rotation = Vector3(0.0, atan2(dir.x, dir.y), 0.0)
	node.set_meta("terminal_kind", kind)
	node.set_meta("terminal_role", "start" if is_start else "end")
	node.set_meta("route_id", route_id)
	node.set_meta("road_style", RouteStyleData.style_key_of_route(route_id))
	node.set_meta("landmark_family", str(LANDMARK_FAMILIES.get(kind, "fallback")))
	var half := float(style.get("half_width", 0.86))
	var tools := _new_tools(color)
	_build_landmark(tools, half, kind)
	_flush(node, tools)


func _build_landmark(t: Dictionary, half: float, kind: String) -> void:
	match kind:
		"canyon_tunnel": _lm_canyon_tunnel(t, half)
		"ice_crevice": _lm_ice_crevice(t, half)
		"ice_arch": _lm_ice_arch(t, half)
		"lake_station_gate": _lm_lake_station_gate(t, half)
		"factory_gate": _lm_factory_gate(t, half)
		"service_tunnel": _lm_service_tunnel(t, half)
		"container_gate": _lm_container_gate(t, half)
		"ridge_pass_arch": _lm_ridge_pass_arch(t, half)
		"ice_cave": _lm_ice_cave(t, half)
		"rock_tunnel": _lm_rock_tunnel(t, half)
		"fortress_gate": _lm_fortress_gate(t, half)
		"glacier_cave": _lm_glacier_cave(t, half)
		"snow_trench": _lm_snow_trench(t, half)
		"canyon_bunker": _lm_canyon_bunker(t, half)
		"north_service_hatch": _lm_north_service_hatch(t, half)
		"lake_base_gate": _lm_lake_base_gate(t, half)
		"south_outpost_gate": _lm_south_outpost_gate(t, half)
		"factory_main_gate": _lm_factory_main_gate(t, half)
		"loading_dock": _lm_loading_dock(t, half)
		"cargo_shutter": _lm_cargo_shutter(t, half)
		"ridge_base_gate": _lm_ridge_base_gate(t, half)
		"ridge_north_door": _lm_ridge_north_door(t, half)
		"ridge_south_sally": _lm_ridge_south_sally(t, half)
		"fortress_blast_gate": _lm_fortress_blast_gate(t, half)
		"glacier_sally": _lm_glacier_sally(t, half)
		"basin_sally": _lm_basin_sally(t, half)
		_:
			_lm_canyon_tunnel(t, half)


# --- Werkzeuge und Materialien ---------------------------------------------------------

func _new_tools(route_color: Color) -> Dictionary:
	# Low-Poly-Werkstoffe wie bei Basen und Level-Deko: Facetten, harte Kanten,
	# Schnee auf Oberseiten, keine Plattenraster oder Körnung.
	var rock := SurfaceLibrary.create("rock", {
		"use_vertex_color": true, "vertex_color_srgb": false, "world_space": false,
		"snow_amount": 0.82, "frost": 0.34, "strata": 0.08, "panel_scale": 0.0, "detail_scale": 0.5,
		"bump_height": 0.0, "micro_amount": 0.02, "tint_variation": 0.08, "sparkle": 0.12,
		"facet_tint": 0.24, "facet_edge": 0.28, "facet_chip": 0.0,
	})
	var metal := SurfaceLibrary.create("metal_lp", {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": false,
		"snow_amount": 0.56, "frost": 0.28, "metallic_base": 0.28, "roughness_base": 0.58,
		"ground_grime": 0.36, "grime_height": 0.55, "facet_chip": 0.12,
	})
	var dark := SurfaceLibrary.create("metal_lp", {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": false,
		"snow_amount": 0.38, "frost": 0.24, "metallic_base": 0.34, "roughness_base": 0.54,
		"facet_chip": 0.08,
	})
	var wood := SurfaceLibrary.create("wood_lp", {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": false,
		"snow_amount": 0.42, "frost": 0.24,
	})
	var snow := SurfaceLibrary.create("snow_lp", {"base_color": Color(0.86, 0.92, 0.985), "self_light": 0.05})
	var ice := SurfaceLibrary.create("ice_lp", {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": false,
		"snow_amount": 0.16, "frost": 0.32, "metallic_base": 0.06, "roughness_base": 0.24,
	})
	var void_mat := StandardMaterial3D.new()
	void_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	void_mat.albedo_color = Color(0.014, 0.020, 0.032)
	void_mat.disable_receive_shadows = true
	var mats := {
		"rock": rock, "metal": metal, "dark": dark, "wood": wood, "snow": snow, "ice": ice, "void": void_mat,
		"accent": _glow_material(route_color),
		"warn": _glow_material(Color(1.0, 0.62, 0.26)),
		"cool": _glow_material(Color(0.42, 0.86, 1.0)),
		"warm": _glow_material(Color(1.0, 0.78, 0.46)),
	}
	var st := {}
	for key in mats:
		st[key] = HothGeometry.begin()
	return {"st": st, "n": {}, "mats": mats}


func _glow_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.1
	mat.disable_receive_shadows = true
	return mat


func _flush(node: Node3D, tools: Dictionary) -> void:
	var order := ["rock", "metal", "dark", "wood", "snow", "ice", "void", "accent", "warn", "cool", "warm"]
	for key in order:
		if int((tools["n"] as Dictionary).get(key, 0)) <= 0:
			continue
		var st: SurfaceTool = tools["st"][key]
		var mesh := HothGeometry.commit(st)
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Term" + key.capitalize()
		mi.mesh = mesh
		mi.material_override = tools["mats"][key]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if key in ["void", "accent", "warn", "cool", "warm"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		node.add_child(mi)


func _box(t: Dictionary, key: String, center: Vector3, size: Vector3, color: Color, basis: Basis = Basis.IDENTITY) -> void:
	# Abgeschrägte Baukörper für Tore, Mauern, Landmarken und Kisten.
	HothGeometry.add_chamfer_box_basis(t["st"][key], center, size, color, basis)
	t["n"][key] = int((t["n"] as Dictionary).get(key, 0)) + 1


func _cyl(t: Dictionary, key: String, center: Vector3, r_top: float, r_bot: float, height: float, sides: int, color: Color, basis: Basis = Basis.IDENTITY) -> void:
	HothGeometry.add_cyl(t["st"][key], center, r_top, r_bot, height, sides, color, basis)
	t["n"][key] = int((t["n"] as Dictionary).get(key, 0)) + 1


func _sphere(t: Dictionary, key: String, center: Vector3, radius: float, color: Color, segments: int = 8, rings: int = 5, basis: Basis = Basis.IDENTITY, squash: Vector3 = Vector3.ONE) -> void:
	HothGeometry.add_sphere(t["st"][key], center, radius, color, segments, rings, basis, squash)
	t["n"][key] = int((t["n"] as Dictionary).get(key, 0)) + 1


func _blob(t: Dictionary, key: String, center: Vector3, radii: Vector3, color: Color, segments: int = 10, rings: int = 5) -> void:
	_sphere(t, key, center, 1.0, color, segments, rings, Basis.IDENTITY, radii)


func _pipe(t: Dictionary, key: String, a: Vector3, b: Vector3, r: float, color: Color, sides: int = 7) -> void:
	var span := b - a
	var length := span.length()
	if length < 0.01:
		return
	var dir := span / length
	var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
	var x_axis := up.cross(dir).normalized()
	var z_axis := x_axis.cross(dir).normalized()
	_cyl(t, key, (a + b) * 0.5, r, r, length, sides, color, Basis(x_axis, dir, z_axis))


func _spire(t: Dictionary, key: String, base: Vector3, r: float, h: float, color: Color, lx: float = 0.0, lz: float = 0.0) -> void:
	var basis := Basis(Vector3.RIGHT, lx) * Basis(Vector3.BACK, lz)
	_cyl(t, key, base + Vector3(0.0, h * 0.5, 0.0), 0.035, r, h, 6, color, basis)


func _icicles(t: Dictionary, x0: float, x1: float, y: float, z: float, count: int, max_len: float, color: Color, seed_value: int = 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 97 + 13
	for i in count:
		var f := (float(i) + 0.5) / float(maxi(1, count))
		var x := lerpf(x0, x1, f) + rng.randf_range(-0.08, 0.08)
		var length := max_len * rng.randf_range(0.5, 1.0)
		_cyl(t, "ice", Vector3(x, y - length * 0.5, z + rng.randf_range(-0.08, 0.08)), 0.085, 0.012, length, 5, color, Basis(Vector3.UP, rng.randf_range(0.0, TAU)))


func _crate(t: Dictionary, center: Vector3, size: Vector3, color: Color, yaw: float = 0.0) -> void:
	var basis := Basis(Vector3.UP, yaw)
	_box(t, "wood", center, size, color, basis)
	_box(t, "dark", center + basis * Vector3(0.0, size.y * 0.5 - 0.02, 0.0), Vector3(size.x * 1.02, 0.05, size.z * 1.02), color.darkened(0.35), basis)
	_box(t, "snow", center + Vector3(0.0, size.y * 0.5 + 0.045, 0.0), Vector3(size.x * 0.96, 0.09, size.z * 0.96), Color(0.90, 0.94, 0.99), basis)


func _barrel(t: Dictionary, pos: Vector3, r: float, h: float, color: Color) -> void:
	_cyl(t, "metal", pos + Vector3(0.0, h * 0.5, 0.0), r * 0.94, r, h, 8, color)
	_cyl(t, "dark", pos + Vector3(0.0, h * 0.30, 0.0), r * 1.01, r * 1.01, 0.07, 8, color.darkened(0.35))
	_cyl(t, "dark", pos + Vector3(0.0, h * 0.72, 0.0), r * 1.01, r * 1.01, 0.07, 8, color.darkened(0.35))
	_cyl(t, "metal", pos + Vector3(0.0, h + 0.01, 0.0), r * 0.90, r * 0.90, 0.03, 8, color.lightened(0.10))


# --- Startbauwerke ---------------------------------------------------------------------

## L2 Hauptroute: enge Felsspalte mit hohen, geschichteten Klippenwaenden.
func _lm_canyon_tunnel(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var cols := [Color(0.36, 0.34, 0.33), Color(0.51, 0.45, 0.39), Color(0.43, 0.39, 0.36)]
	var layer_h := [1.55, 1.50, 1.35, 1.05]
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		var acc := 0.0
		for layer in 4:
			var lh: float = layer_h[layer]
			var lw: float = 2.05 - 0.14 * float(layer)
			var ld: float = 2.55 - 0.18 * float(layer)
			var jx: float = side * (inner + lw * 0.5 + 0.06 + 0.10 * float(layer))
			var jz: float = -0.25 - 0.16 * float(layer) + (0.12 if layer % 2 == 0 else -0.08)
			var col: Color = cols[(layer + (0 if side < 0.0 else 1)) % 3]
			_box(t, "rock", Vector3(jx, acc + lh * 0.5, jz), Vector3(lw, lh * 1.04, ld), col, Basis(Vector3.UP, side * (0.06 + 0.04 * float(layer))))
			acc += lh
		_spire(t, "rock", Vector3(side * (inner + 2.80), 0.0, -1.30), 1.15, 6.5, cols[0].lightened(0.07), 0.0, -side * 0.05)
		_spire(t, "rock", Vector3(side * (inner + 1.95), 0.3, -2.20), 0.90, 5.6, cols[1], 0.0, side * 0.04)
		_blob(t, "snow", Vector3(side * (inner + 1.05), acc + 0.02, -0.55), Vector3(1.10, 0.28, 1.15), Color(0.88, 0.93, 0.99))
		_box(t, "rock", Vector3(side * (inner + 0.74), 0.38, 0.55), Vector3(0.85, 0.76, 0.95), cols[2], Basis(Vector3.UP, side * 0.35))
		_box(t, "rock", Vector3(side * (inner + 1.38), 0.26, 0.95), Vector3(0.60, 0.52, 0.65), cols[1], Basis(Vector3.UP, side * -0.20))
	var top := 5.40
	_box(t, "rock", Vector3(-0.15, top - 0.05, -0.35), Vector3(2.0 * (inner + 2.35), 0.85, 2.05), cols[1], Basis(Vector3.BACK, 0.055))
	_box(t, "rock", Vector3(0.45, top + 0.62, -0.80), Vector3(3.40, 0.72, 1.75), cols[0].lightened(0.08), Basis(Vector3.BACK, -0.08))
	_blob(t, "snow", Vector3(0.0, top + 0.42, -0.35), Vector3(2.4, 0.20, 1.10), Color(0.90, 0.94, 0.99))
	_icicles(t, -inner * 0.86, inner * 0.86, top - 0.45, 0.50, 6, 0.72, Color(0.72, 0.88, 0.98), 4)
	_tunnel_shell(t, half, 3.60, "warn", "rock", cols[1], cols[0])


## L2 Nordroute: schmaler, leuchtend blauer Eisspalt mit geneigten Eiszacken.
func _lm_ice_crevice(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var ice_d := Color(0.26, 0.46, 0.68)
	var ice := Color(0.42, 0.68, 0.88)
	var ice_l := Color(0.64, 0.86, 0.97)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_spire(t, "ice", Vector3(side * (inner + 0.78), 0.0, 0.15), 0.62, 5.4, ice, 0.0, side * 0.15)
		_spire(t, "ice", Vector3(side * (inner + 1.42), 0.0, -0.35), 0.78, 6.2, ice_d.lightened(0.06), 0.0, side * 0.08)
		_spire(t, "ice", Vector3(side * (inner + 0.98), 0.0, 0.95), 0.42, 3.9, ice_l, 0.0, side * 0.22)
		_spire(t, "ice", Vector3(side * (inner + 1.85), 0.0, -1.05), 0.86, 4.8, ice_d, 0.0, -side * 0.05)
		_box(t, "ice", Vector3(side * (inner + 1.12), 0.55, -0.15), Vector3(1.15, 1.10, 1.90), ice.lightened(0.05), Basis(Vector3.UP, side * 0.10))
		_blob(t, "snow", Vector3(side * (inner + 1.25), 0.14, 0.35), Vector3(0.68, 0.22, 0.78), Color(0.90, 0.95, 1.0))
	_box(t, "ice", Vector3(0.0, 5.25, -0.20), Vector3(2.0 * (inner + 1.45), 0.78, 1.75), ice, Basis(Vector3.BACK, -0.07))
	_box(t, "ice", Vector3(0.45, 5.85, -0.72), Vector3(2.50, 0.50, 1.25), ice_l, Basis(Vector3.BACK, 0.12))
	_blob(t, "snow", Vector3(-0.20, 6.14, -0.65), Vector3(1.25, 0.18, 0.64), Color(0.92, 0.96, 1.0))
	_icicles(t, -inner * 0.86, inner * 0.86, 5.00, 0.55, 6, 0.82, ice_l, 12)
	_tunnel_shell(t, half, 3.60, "cool", "rock", ice, ice_d)


## L3 Hauptroute: zerbrochener Eisbogen aus großen, schraeg gestellten Eisquadern.
func _lm_ice_arch(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var ice := Color(0.44, 0.70, 0.90)
	var ice_l := Color(0.66, 0.87, 0.98)
	var ice_d := Color(0.28, 0.52, 0.74)
	var spring_y := 2.75
	var rx := inner + 1.05
	var ry := 1.75
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "ice", Vector3(side * rx, 0.72, -0.25), Vector3(1.30, 1.44, 1.95), ice, Basis(Vector3.UP, side * 0.06))
		_box(t, "ice", Vector3(side * rx, 1.98, -0.20), Vector3(1.22, 1.10, 1.90), ice_l, Basis(Vector3.UP, side * -0.05))
		_spire(t, "ice", Vector3(side * (rx + 1.25), 0.0, -0.85), 0.82, 4.9, ice_d.lightened(0.07), 0.0, side * 0.07)
		_spire(t, "ice", Vector3(side * (rx + 1.95), 0.0, 0.25), 0.48, 3.4, ice_l, 0.0, side * 0.16)
		_blob(t, "snow", Vector3(side * (rx + 0.95), 0.16, 0.35), Vector3(0.85, 0.26, 0.75), Color(0.92, 0.96, 1.0))
	for i in 7:
		var a := PI - (float(i) + 0.5) / 7.0 * PI
		var cx := cos(a) * rx
		var cy := spring_y + sin(a) * ry
		var col := ice_l if i % 2 == 0 else ice
		_box(t, "ice", Vector3(cx, cy, -0.25), Vector3(1.22, 0.92, 1.95), col, Basis(Vector3.BACK, a + PI * 0.5))
	_spire(t, "ice", Vector3(-0.55, spring_y + ry + 0.30, -0.60), 0.72, 2.6, ice_l, 0.0, -0.10)
	_spire(t, "ice", Vector3(0.70, spring_y + ry - 0.05, -0.55), 0.62, 3.0, ice, 0.0, 0.14)
	_blob(t, "snow", Vector3(0.0, spring_y + ry + 0.62, -0.40), Vector3(2.30, 0.30, 1.05), Color(0.92, 0.96, 1.0))
	_icicles(t, -inner * 0.86, inner * 0.86, spring_y + ry - 0.42, 0.42, 8, 0.66, ice_l, 18)
	_cyl(t, "ice", Vector3(inner + 2.55, 3.1, 0.35), 0.30, 0.46, 6.2, 7, Color(0.68, 0.88, 0.98), Basis(Vector3.BACK, -0.05))
	_tunnel_shell(t, half, 3.70, "cool", "rock", ice, ice_d)


## L3 Nordroute: Forschungsstation am Ufer auf Stelzen mit verglastem Steg ueber der Fahrbahn.
func _lm_lake_station_gate(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 3.55
	var white := Color(0.76, 0.84, 0.92)
	var panel := Color(0.34, 0.50, 0.65)
	var orange := Color(0.92, 0.52, 0.28)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		var cx := side * (inner + 1.62)
		for px_v in [-0.85, 0.85]:
			for pz_v in [-0.9, 0.9]:
				_cyl(t, "dark", Vector3(cx + float(px_v), 0.55, -0.30 + float(pz_v)), 0.10, 0.13, 1.10, 6, Color(0.25, 0.31, 0.39))
		_box(t, "metal", Vector3(cx, 1.62, -0.30), Vector3(2.15, 1.25, 2.45), white, Basis(Vector3.UP, side * -0.04))
		_box(t, "metal", Vector3(cx, 1.27, -0.30), Vector3(2.22, 0.26, 2.52), panel, Basis(Vector3.UP, side * -0.04))
		_cyl(t, "metal", Vector3(cx, 2.25, -0.30), 1.10, 1.10, 2.60, 10, Color(0.62, 0.73, 0.83), Basis(Vector3.RIGHT, PI * 0.5))
		_cyl(t, "metal", Vector3(cx, 2.25, 0.62), 1.14, 1.14, 0.22, 10, orange, Basis(Vector3.RIGHT, PI * 0.5))
		_blob(t, "snow", Vector3(cx, 3.20, -0.30), Vector3(0.72, 0.22, 1.05), Color(0.90, 0.95, 1.0))
		for w in 2:
			var wx: float = cx + (float(w) - 0.5) * 0.80
			_box(t, "dark", Vector3(wx, 1.82, 0.925), Vector3(0.62, 0.44, 0.05), panel)
			_box(t, "warm", Vector3(wx, 1.82, 0.945), Vector3(0.50, 0.32, 0.05), Color.WHITE)
		_cyl(t, "dark", Vector3(cx, 1.05, 0.93), 0.12, 0.12, 0.06, 8, panel, Basis(Vector3.RIGHT, PI * 0.5))
	# Verglaster Steg ueber der Fahrbahn (lichte Hoehe bleibt frei).
	_box(t, "metal", Vector3(0.0, open_h + 0.48, -0.05), Vector3(2.0 * (inner + 1.05), 0.82, 1.15), white)
	_box(t, "metal", Vector3(0.0, open_h + 0.12, -0.05), Vector3(2.0 * (inner + 1.05), 0.20, 1.22), panel)
	_box(t, "dark", Vector3(0.0, open_h + 0.52, 0.54), Vector3(2.0 * inner * 0.90, 0.34, 0.05), panel)
	_box(t, "warm", Vector3(0.0, open_h + 0.52, 0.575), Vector3(2.0 * inner * 0.84, 0.22, 0.05), Color.WHITE)
	_blob(t, "snow", Vector3(0.0, open_h + 0.95, -0.05), Vector3(1.55, 0.15, 0.62), Color(0.90, 0.95, 1.0))
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "dark", Vector3(side * (inner + 0.26), open_h + 0.04, 0.34), Vector3(0.12, 0.32, 0.12), panel)
	# Antenne links, Solarflügel rechts.
	_cyl(t, "metal", Vector3(-(inner + 1.62), 3.95, -0.60), 0.03, 0.055, 2.0, 6, Color(0.50, 0.58, 0.66))
	_box(t, "metal", Vector3(-(inner + 1.62), 4.55, -0.60), Vector3(0.62, 0.05, 0.08), Color(0.60, 0.67, 0.75), Basis(Vector3.UP, 0.35))
	_box(t, "warn", Vector3(-(inner + 1.62), 4.98, -0.60), Vector3(0.10, 0.10, 0.10), Color.WHITE)
	_box(t, "dark", Vector3(inner + 1.62, 3.55, -0.45), Vector3(1.30, 0.06, 1.05), Color(0.14, 0.24, 0.42), Basis(Vector3.RIGHT, -0.35))
	_cyl(t, "metal", Vector3(inner + 1.62, 3.46, -0.45), 0.04, 0.05, 0.55, 6, panel)
	_tunnel_shell(t, half, 3.45, "warn", "tech", white, panel)


## L4 Hauptroute: Fabrikhalle mit Sägezahndach, Stahlrahmen und Förderbrücke.
func _lm_factory_gate(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 3.80
	var steel := Color(0.42, 0.50, 0.60)
	var dark := Color(0.20, 0.26, 0.34)
	var rust := Color(0.58, 0.36, 0.24)
	var wall := Color(0.46, 0.54, 0.64)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		var wx := side * (inner + 1.85)
		_box(t, "metal", Vector3(wx, 2.25, -0.55), Vector3(2.70, 4.50, 0.95), wall)
		for rib in 5:
			_box(t, "dark", Vector3(wx - 1.05 + float(rib) * 0.52, 2.25, -0.06), Vector3(0.07, 4.30, 0.06), Color(0.30, 0.38, 0.48))
		_box(t, "dark", Vector3(wx, 3.38, -0.06), Vector3(1.90, 0.52, 0.06), dark)
		_box(t, "warm", Vector3(wx, 3.38, -0.09), Vector3(1.70, 0.34, 0.05), Color.WHITE)
		_box(t, "dark", Vector3(wx, 2.75, -0.07), Vector3(1.90, 0.08, 0.07), dark)
		_box(t, "metal", Vector3(side * (inner + 3.25), 2.0, -0.35), Vector3(0.45, 4.0, 0.80), dark)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "metal", Vector3(side * (inner + 0.17), open_h * 0.5, 0.12), Vector3(0.34, open_h, 0.62), steel)
		_box(t, "dark", Vector3(side * (inner + 0.17), 0.35, 0.44), Vector3(0.44, 0.70, 0.08), dark)
	_box(t, "metal", Vector3(0.0, open_h + 0.20, 0.12), Vector3(2.0 * (inner + 0.36), 0.42, 0.62), steel)
	_cyl(t, "metal", Vector3(0.0, open_h + 0.43, 0.30), 0.22, 0.22, 2.0 * inner * 0.94, 10, dark, Basis(Vector3.BACK, PI * 0.5))
	for i in 10:
		var hx := (float(i) + 0.5) / 10.0 * 2.0 * inner * 0.86 - inner * 0.86
		_box(t, "metal", Vector3(hx, open_h + 0.20, 0.44), Vector3(2.0 * inner * 0.86 / 10.0, 0.16, 0.04), Color(1.0, 0.76, 0.24) if i % 2 == 0 else dark)
	# Sägezahndach.
	var roof_w := 2.0 * (inner + 3.30)
	for i in 4:
		var tx := -roof_w * 0.5 + (float(i) + 0.5) * roof_w * 0.25
		_box(t, "metal", Vector3(tx, 5.08, -0.45), Vector3(roof_w * 0.27, 0.16, 2.40), Color(0.36, 0.44, 0.54), Basis(Vector3.BACK, 0.42))
		_box(t, "metal", Vector3(tx - roof_w * 0.125, 5.02, -0.45), Vector3(0.18, 0.78, 2.30), Color(0.44, 0.52, 0.62))
		_box(t, "cool", Vector3(tx - roof_w * 0.125, 5.05, 0.715), Vector3(0.12, 0.42, 0.05), Color.WHITE)
		_blob(t, "snow", Vector3(tx, 5.26, -0.45), Vector3(roof_w * 0.115, 0.12, 1.05), Color(0.90, 0.94, 0.99))
	# Förderbrücke mit Haken.
	_box(t, "metal", Vector3(0.0, open_h + 1.35, 0.95), Vector3(2.0 * (inner + 1.60), 0.24, 0.40), rust)
	_cyl(t, "dark", Vector3(0.0, open_h + 0.86, 0.95), 0.025, 0.025, 0.85, 5, dark)
	_sphere(t, "dark", Vector3(0.0, open_h + 0.42, 0.95), 0.11, dark, 6, 4)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_cyl(t, "metal", Vector3(side * (inner + 3.10), 5.50, -1.30), 0.24, 0.30, 3.40, 8, rust)
		_cyl(t, "dark", Vector3(side * (inner + 3.10), 7.24, -1.30), 0.32, 0.32, 0.20, 8, dark)
	_tunnel_shell(t, half, open_h, "warm", "tech", steel, dark)


## L4 Nordroute: großes corrodiertes Rohrportal in einer Beton-Stirnwand.
func _lm_service_tunnel(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 3.65
	var concrete := Color(0.50, 0.54, 0.56)
	var concrete_d := Color(0.34, 0.38, 0.42)
	var rust := Color(0.52, 0.34, 0.24)
	var teal := Color(0.22, 0.40, 0.42)
	_box(t, "metal", Vector3(0.0, open_h + 0.48, -0.20), Vector3(2.0 * (inner + 2.30), 0.96, 1.10), concrete)
	_blob(t, "snow", Vector3(0.0, open_h + 1.04, -0.20), Vector3(1.55, 0.19, 0.56), Color(0.90, 0.94, 0.99))
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "metal", Vector3(side * (inner + 1.62), 1.85, -0.10), Vector3(2.35, 3.70, 1.00), concrete, Basis(Vector3.UP, side * -0.12))
		_box(t, "metal", Vector3(side * (inner + 1.62), 0.36, 0.30), Vector3(2.45, 0.72, 0.20), concrete_d, Basis(Vector3.UP, side * -0.12))
		_box(t, "dark", Vector3(side * (inner + 0.74), 1.82, 0.42), Vector3(0.18, 3.60, 0.28), concrete_d)
	_box(t, "metal", Vector3(0.0, open_h + 0.18, 0.20), Vector3(2.0 * (inner + 0.70), 0.36, 0.74), concrete_d)
	# Rohrbogen-Segmente (corrodiert) um den oberen Mund.
	var arc_r := inner + 0.42
	var seg_len := 0.86
	for i in 5:
		var a := PI * (0.16 + 0.68 * (float(i) + 0.5) / 5.0)
		var px := cos(a) * arc_r
		var py := open_h + 0.06 + sin(a) * 0.78
		_cyl(t, "metal", Vector3(px, py, 0.26), 0.28, 0.28, seg_len, 8, rust, Basis(Vector3.BACK, a))
	# Rohrleitungen und Ventilräder.
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_cyl(t, "metal", Vector3(side * (inner + 2.15), 1.95, 0.20), 0.20, 0.24, 3.9, 8, rust)
		_cyl(t, "dark", Vector3(side * (inner + 2.15), 2.75, 0.20), 0.27, 0.27, 0.14, 8, concrete_d)
		_pipe(t, "metal", Vector3(side * (inner + 2.15), 3.85, 0.20), Vector3(side * (inner + 1.10), 3.85, 0.20), 0.15, rust)
	for k in 2:
		var vy := 1.55 + 0.70 * float(k)
		_cyl(t, "dark", Vector3(inner + 1.55, vy, 0.445), 0.34, 0.34, 0.08, 10, rust, Basis(Vector3.RIGHT, PI * 0.5))
		_cyl(t, "metal", Vector3(inner + 1.55, vy, 0.49), 0.08, 0.08, 0.08, 6, concrete_d, Basis(Vector3.RIGHT, PI * 0.5))
		for sp in 3:
			var ang := TAU * float(sp) / 3.0
			_box(t, "metal", Vector3(inner + 1.55 + cos(ang) * 0.17, vy + sin(ang) * 0.17, 0.49), Vector3(0.34, 0.05, 0.05), rust, Basis(Vector3.BACK, ang))
	# Abflussgerinne (flach, mittig unter der Fahrbahn).
	_box(t, "dark", Vector3(0.0, 0.021, 0.80), Vector3(2.0 * inner * 0.90, 0.02, 1.40), teal)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_cyl(t, "dark", Vector3(side * (inner + 0.95), 0.42, 0.62), 0.15, 0.19, 0.84, 7, teal)
	_tunnel_shell(t, half, open_h, "cool", "tech", concrete_d, teal.darkened(0.25))


## L4 Südroute: gestapelte Frachtcontainer bilden eine Passage unter einem Brückencontainer.
func _lm_container_gate(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 3.55
	var cols := [Color(0.72, 0.38, 0.24), Color(0.24, 0.46, 0.62), Color(0.30, 0.52, 0.44), Color(0.72, 0.60, 0.28)]
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		var cxi := inner + 0.78
		for stack in 2:
			var ccol: Color = cols[(stack + (0 if side < 0.0 else 1)) % cols.size()]
			var cy := 0.09 + 1.40 * (float(stack) + 0.5)
			_box(t, "metal", Vector3(side * cxi, cy, -0.35), Vector3(1.46, 1.32, 2.75), ccol)
			for k in 3:
				_box(t, "dark", Vector3(side * cxi - 0.42 + float(k) * 0.42, cy, 1.04), Vector3(0.07, 1.10, 0.05), ccol.darkened(0.26))
			_box(t, "dark", Vector3(side * (cxi + 0.71), cy, -0.35), Vector3(0.06, 1.28, 2.72), ccol.darkened(0.25))
			_box(t, "dark", Vector3(side * cxi, cy + 0.62, -0.35), Vector3(1.48, 0.06, 2.77), ccol.darkened(0.32))
			_box(t, "snow", Vector3(side * cxi, cy + 0.70, -0.35), Vector3(1.48, 0.10, 2.78), Color(0.88, 0.93, 0.98))
		var back_col: Color = cols[2 if side > 0.0 else 3]
		_box(t, "metal", Vector3(side * (cxi + 1.28), 0.76, -1.55), Vector3(1.40, 1.30, 2.60), back_col, Basis(Vector3.UP, side * 0.10))
		_box(t, "snow", Vector3(side * (cxi + 1.28), 1.46, -1.55), Vector3(1.44, 0.10, 2.64), Color(0.88, 0.93, 0.98), Basis(Vector3.UP, side * 0.10))
	var bridge_y := open_h + 0.95
	var bridge_w := 2.0 * (inner + 1.50)
	_box(t, "metal", Vector3(0.0, bridge_y, -0.35), Vector3(bridge_w, 1.34, 1.42), cols[3])
	for rib in 9:
		var rx := -bridge_w * 0.5 + (float(rib) + 0.5) / 9.0 * bridge_w
		_box(t, "dark", Vector3(rx, bridge_y, 0.37), Vector3(0.10, 1.15, 0.05), cols[3].darkened(0.25))
		_box(t, "dark", Vector3(rx, bridge_y + 0.68, 0.0), Vector3(0.14, 0.06, 1.44), cols[3].darkened(0.35))
	_box(t, "snow", Vector3(0.0, bridge_y + 0.73, -0.35), Vector3(bridge_w + 0.04, 0.11, 1.46), Color(0.88, 0.93, 0.98))
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "metal", Vector3(side * bridge_w * 0.25, bridge_y, 0.40), Vector3(bridge_w * 0.46, 1.18, 0.05), cols[3].lightened(0.06))
		_box(t, "dark", Vector3(side * bridge_w * 0.25, bridge_y - 0.10, 0.44), Vector3(0.05, 0.72, 0.04), Color(0.20, 0.22, 0.24))
		_box(t, "dark", Vector3(side * 0.10, bridge_y, 0.41), Vector3(0.07, 1.26, 0.05), cols[3].darkened(0.40))
	_crate(t, Vector3(-(inner + 2.55), 0.34, 0.78), Vector3(0.72, 0.66, 0.72), Color(0.46, 0.40, 0.34), 0.3)
	_barrel(t, Vector3(inner + 2.62, 0.0, 0.86), 0.25, 0.66, Color(0.30, 0.50, 0.58))
	_barrel(t, Vector3(inner + 1.75, 0.0, 1.02), 0.23, 0.62, Color(0.62, 0.38, 0.24))
	_tunnel_shell(t, half, open_h, "warn", "tech", Color(0.42, 0.46, 0.50), Color(0.24, 0.28, 0.33))


## L5 Hauptroute: hohes Steintor zwischen zwei schlanken Felsspitzen mit Bannern.
func _lm_ridge_pass_arch(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 3.60
	var rock := Color(0.42, 0.43, 0.47)
	var rock_l := Color(0.56, 0.55, 0.53)
	var stone := Color(0.50, 0.52, 0.56)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_spire(t, "rock", Vector3(side * (inner + 1.08), 0.0, -0.35), 1.05, 6.4, rock, 0.0, side * 0.05)
		_spire(t, "rock", Vector3(side * (inner + 1.98), 0.0, -1.25), 1.35, 5.6, rock.darkened(0.10), 0.0, -side * 0.05)
		_spire(t, "rock", Vector3(side * (inner + 0.74), 1.9, 0.25), 0.42, 3.0, rock_l, 0.0, side * 0.10)
		_box(t, "rock", Vector3(side * (inner + 0.72), 1.35, -0.25), Vector3(1.15, 2.70, 1.75), rock_l, Basis(Vector3.UP, side * 0.05))
		_blob(t, "snow", Vector3(side * (inner + 1.05), 6.28, -0.35), Vector3(0.65, 0.20, 0.75), Color(0.90, 0.94, 0.99))
	_box(t, "rock", Vector3(0.0, open_h + 0.55, -0.25), Vector3(2.0 * (inner + 1.35), 1.10, 1.95), stone)
	_box(t, "rock", Vector3(0.0, open_h + 1.22, -0.25), Vector3(2.0 * (inner + 0.42), 0.34, 1.55), rock_l)
	_box(t, "rock", Vector3(0.0, open_h + 0.50, 0.78), Vector3(0.95, 1.20, 0.24), rock_l)
	_sphere(t, "accent", Vector3(0.0, open_h + 0.54, 0.93), 0.16, Color.WHITE, 8, 4, Basis.IDENTITY, Vector3(1.0, 1.0, 0.4))
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		var bx := side * (inner + 0.56)
		_cyl(t, "metal", Vector3(bx, open_h + 0.05, 0.86), 0.035, 0.045, 1.10, 6, Color(0.46, 0.52, 0.60))
		_box(t, "warn", Vector3(bx + side * 0.06, open_h - 0.62, 0.88), Vector3(0.46, 0.92, 0.04), Color(0.92, 0.55, 0.28), Basis(Vector3.BACK, side * 0.05))
		_box(t, "dark", Vector3(bx + side * 0.06, open_h - 0.62, 0.905), Vector3(0.11, 0.54, 0.03), Color(0.24, 0.30, 0.40))
	_icicles(t, -inner * 0.86, inner * 0.86, open_h - 0.02, 0.66, 7, 0.50, Color(0.74, 0.90, 0.98), 21)
	_blob(t, "snow", Vector3(0.0, open_h + 1.42, -0.25), Vector3(1.50, 0.16, 0.75), Color(0.90, 0.94, 0.99))
	_tunnel_shell(t, half, open_h, "warn", "rock", rock_l, rock)


## L5 Nordroute: organische blaue Eishöhle mit Gewölbe, Eiszapfen und Eiswasserfall.
func _lm_ice_cave(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 3.75
	var ice := Color(0.40, 0.66, 0.88)
	var ice_l := Color(0.62, 0.84, 0.97)
	var ice_d := Color(0.28, 0.50, 0.74)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_blob(t, "ice", Vector3(side * (inner + 2.08), 1.95, -0.90), Vector3(1.95, 2.60, 2.40), ice, 10, 6)
		_blob(t, "ice", Vector3(side * (inner + 3.10), 1.25, -1.30), Vector3(2.00, 2.15, 2.20), ice_d.lightened(0.06), 8, 5)
		_spire(t, "ice", Vector3(side * (inner + 2.55), 1.60, 0.10), 0.55, 3.60, ice_l, 0.0, side * 0.13)
		_box(t, "rock", Vector3(side * (inner + 1.10), 0.40, 0.35), Vector3(1.40, 0.80, 1.50), Color(0.36, 0.40, 0.46), Basis(Vector3.UP, side * 0.2))
	_blob(t, "ice", Vector3(0.0, open_h + 1.75, -1.05), Vector3(4.60, 1.85, 2.60), ice, 12, 6)
	_blob(t, "ice", Vector3(-0.60, open_h + 2.45, -1.45), Vector3(3.20, 1.45, 2.00), ice_l, 10, 5)
	_blob(t, "snow", Vector3(0.40, open_h + 3.05, -1.35), Vector3(3.60, 0.55, 2.00), Color(0.90, 0.95, 1.0), 10, 5)
	_icicles(t, -inner * 0.90, inner * 0.90, open_h + 0.12, 0.52, 9, 0.90, ice_l, 33)
	_cyl(t, "ice", Vector3(inner + 2.70, 3.0, 0.55), 0.32, 0.52, 6.0, 7, Color(0.70, 0.88, 0.99), Basis(Vector3.BACK, -0.04))
	for k in 3:
		_spire(t, "ice", Vector3(inner + 2.50 + 0.18 * float(k), 1.9, 0.70), 0.18, 2.4, Color(0.78, 0.92, 1.0), 0.0, 0.06)
	_blob(t, "snow", Vector3(-(inner + 1.70), 0.08, 0.80), Vector3(1.40, 0.22, 0.80), Color(0.88, 0.93, 0.99))
	_tunnel_shell(t, half, open_h, "cool", "rock", ice, ice_d)


## L5 Südroute: Stollenmundloch mit Holz-/Stahlrahmen, Grubenbahn und Lore.
func _lm_rock_tunnel(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 3.60
	var rock := Color(0.32, 0.28, 0.34)
	var rock_l := Color(0.46, 0.41, 0.47)
	var wood := Color(0.42, 0.30, 0.20)
	var wood_d := Color(0.28, 0.20, 0.14)
	var steel := Color(0.46, 0.50, 0.56)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		for layer in 2:
			_box(t, "rock", Vector3(side * (inner + 0.85 + 0.12 * float(layer)), 0.85 + 1.75 * float(layer), -0.35 - 0.15 * float(layer)), Vector3(1.90 - 0.20 * float(layer), 1.70, 2.10), rock if layer == 0 else rock_l, Basis(Vector3.UP, side * (0.08 + 0.06 * float(layer))))
		_spire(t, "rock", Vector3(side * (inner + 1.90), 1.6, -1.20), 0.85, 4.4, rock_l, 0.0, side * 0.06)
	_box(t, "rock", Vector3(0.0, open_h + 1.05, -0.55), Vector3(2.0 * (inner + 1.65), 1.35, 1.90), rock, Basis(Vector3.BACK, 0.03))
	_blob(t, "snow", Vector3(0.0, open_h + 1.78, -0.55), Vector3(1.35, 0.24, 0.82), Color(0.90, 0.94, 0.99))
	for frame in 2:
		var fz := 0.25 - float(frame) * 0.78
		var wcol := wood if frame == 0 else wood_d
		for side_v in [-1.0, 1.0]:
			var side := float(side_v)
			_box(t, "wood", Vector3(side * (inner + 0.20), open_h * 0.5, fz), Vector3(0.30, open_h, 0.36), wcol)
			_box(t, "dark", Vector3(side * (inner + 0.20), 0.28, fz), Vector3(0.42, 0.56, 0.46), Color(0.24, 0.22, 0.24))
			_box(t, "metal", Vector3(side * (inner + 0.20), open_h - 0.06, fz + 0.20), Vector3(0.42, 0.24, 0.08), steel)
		_box(t, "wood", Vector3(0.0, open_h + 0.16, fz), Vector3(2.0 * (inner + 0.52), 0.32, 0.40), wcol)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "wood", Vector3(side * (inner + 0.66), 1.55, 0.28), Vector3(0.22, 3.10, 0.22), wood_d, Basis(Vector3.BACK, side * 0.42))
	for i in 7:
		_box(t, "wood", Vector3(-inner * 0.86 + float(i) * inner * 0.287, open_h + 0.42, 0.16), Vector3(0.34, 0.12, 1.10), wood.lightened(0.05 + 0.03 * float(i % 2)), Basis(Vector3.UP, 0.04 * float(i - 3)))
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "metal", Vector3(side * 0.46, 0.036, 0.60), Vector3(0.075, 0.05, 4.60), steel)
	for i in 7:
		_box(t, "wood", Vector3(0.0, 0.026, -1.20 + float(i) * 0.62), Vector3(1.24, 0.05, 0.14), wood_d)
	var cart_x := -(inner + 1.30)
	_box(t, "metal", Vector3(cart_x, 0.62, 0.65), Vector3(1.05, 0.72, 1.45), Color(0.50, 0.32, 0.22), Basis(Vector3.UP, 0.12))
	_box(t, "dark", Vector3(cart_x, 0.84, 0.65), Vector3(0.90, 0.24, 1.30), Color(0.14, 0.12, 0.12))
	for i in 3:
		_sphere(t, "rock", Vector3(cart_x - 0.2 + 0.2 * float(i), 1.02, 0.45 + 0.2 * float(i % 2)), 0.22, rock_l, 6, 4)
	for wz_v in [-0.35, 0.35]:
		for wx_v in [-0.44, 0.44]:
			_cyl(t, "dark", Vector3(cart_x + float(wx_v), 0.28, 0.65 + float(wz_v)), 0.17, 0.17, 0.10, 8, Color(0.16, 0.18, 0.22), Basis(Vector3.BACK, PI * 0.5))
	_crate(t, Vector3(inner + 1.30, 0.34, 0.72), Vector3(0.76, 0.68, 0.78), Color(0.44, 0.34, 0.24), -0.2)
	_barrel(t, Vector3(inner + 2.18, 0.0, 0.55), 0.24, 0.62, Color(0.36, 0.38, 0.42))
	_box(t, "wood", Vector3(0.0, open_h + 0.16, 0.46), Vector3(0.82, 0.30, 0.06), wood_d)
	_box(t, "warn", Vector3(0.0, open_h + 0.16, 0.495), Vector3(0.52, 0.12, 0.03), Color.WHITE)
	_tunnel_shell(t, half, open_h, "warn", "rock", rock_l, rock)


## L6 Hauptroute: gewaltiges Festungstorhaus mit runden Türmen, Zinnen und Fallgitter.
func _lm_fortress_gate(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 4.50
	var stone := Color(0.40, 0.47, 0.57)
	var stone_l := Color(0.50, 0.57, 0.66)
	var stone_d := Color(0.22, 0.28, 0.37)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		var tx := side * (inner + 1.62)
		_cyl(t, "metal", Vector3(tx, 0.85, -0.45), 1.25, 1.48, 1.70, 10, stone_d)
		_cyl(t, "metal", Vector3(tx, 3.55, -0.45), 1.18, 1.28, 4.10, 10, stone)
		_cyl(t, "dark", Vector3(tx, 2.35, -0.45), 1.24, 1.24, 0.20, 10, stone_d)
		_cyl(t, "dark", Vector3(tx, 4.95, -0.45), 1.30, 1.30, 0.28, 10, stone_d)
		_cyl(t, "metal", Vector3(tx, 6.15, -0.45), 1.42, 1.30, 0.42, 10, stone_l)
		for k in 8:
			var a := TAU * float(k) / 8.0
			_box(t, "metal", Vector3(tx + cos(a) * 1.20, 6.62, -0.45 + sin(a) * 1.20), Vector3(0.52, 0.56, 0.44), stone_l, Basis(Vector3.UP, -a + PI * 0.5))
		_cyl(t, "metal", Vector3(tx, 7.65, -0.45), 0.06, 1.22, 1.75, 10, Color(0.24, 0.31, 0.42))
		_sphere(t, "snow", Vector3(tx, 8.50, -0.45), 0.16, Color.WHITE, 7, 4)
		for wy_v in [3.0, 4.3]:
			var wy := float(wy_v)
			_box(t, "dark", Vector3(tx + side * 0.10, wy, 0.655), Vector3(0.26, 0.62, 0.06), stone_d)
			_box(t, "warn", Vector3(tx + side * 0.10, wy, 0.675), Vector3(0.14, 0.48, 0.08), Color.WHITE)
		_spire(t, "ice", Vector3(tx + side * 0.95, 0.0, 0.45), 0.38, 2.40, Color(0.60, 0.84, 0.97), 0.0, side * 0.14)
	_box(t, "metal", Vector3(0.0, open_h + 1.15, -0.35), Vector3(2.0 * (inner + 1.62), 2.30, 1.55), stone)
	_box(t, "dark", Vector3(0.0, open_h - 0.05, -0.35), Vector3(2.0 * (inner + 0.55), 0.42, 1.65), stone_d)
	for i in 5:
		var mx := (float(i) - 2.0) * (inner + 0.55) * 0.46
		_box(t, "metal", Vector3(mx, open_h + 2.52, -0.35), Vector3(0.62, 0.54, 1.45), stone_l)
		_blob(t, "snow", Vector3(mx, open_h + 2.84, -0.35), Vector3(0.36, 0.10, 0.65), Color(0.90, 0.94, 0.99))
	for i in 7:
		var gx := -inner * 0.82 + float(i) * inner * 0.273
		_box(t, "dark", Vector3(gx, open_h + 0.02, 0.42), Vector3(0.13, 0.40, 0.13), stone_d)
		_cyl(t, "dark", Vector3(gx, open_h - 0.23, 0.42), 0.02, 0.085, 0.20, 5, stone_d)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "warn", Vector3(side * inner * 0.56, open_h + 1.28, 0.44), Vector3(0.58, 1.35, 0.05), Color(0.92, 0.50, 0.26))
		_box(t, "dark", Vector3(side * inner * 0.56, open_h + 1.28, 0.47), Vector3(0.16, 0.72, 0.04), stone_d)
	_box(t, "accent", Vector3(0.0, open_h + 1.42, 0.48), Vector3(0.48, 0.48, 0.06), Color.WHITE)
	_box(t, "dark", Vector3(0.0, open_h + 1.42, 0.52), Vector3(0.20, 0.20, 0.05), stone_d)
	_icicles(t, -inner * 0.85, inner * 0.85, open_h - 0.26, 0.55, 8, 0.42, Color(0.72, 0.88, 0.98), 44)
	_blob(t, "snow", Vector3(0.0, open_h + 2.30, -0.35), Vector3(1.50, 0.14, 0.72), Color(0.90, 0.94, 0.99))
	_tunnel_shell(t, half, open_h, "warn", "fortress", stone_l, stone)


## L6 Nordroute: gigantischer Gletschervault mit Eisstützen, Eisbogen und Eiszapfen-Orgel.
func _lm_glacier_cave(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 4.50
	var ice := Color(0.30, 0.54, 0.80)
	var ice_l := Color(0.50, 0.78, 0.95)
	var ice_d := Color(0.20, 0.40, 0.66)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		for k in 3:
			_cyl(t, "ice", Vector3(side * (inner + 1.25 + 0.38 * float(k)), 3.2, -0.55 - 0.25 * float(k)), 0.55, 0.95, 6.40, 7, ice if k != 1 else ice_l.darkened(0.08), Basis(Vector3.BACK, side * 0.05))
		_box(t, "ice", Vector3(side * (inner + 1.35), 0.55, 0.15), Vector3(1.90, 1.10, 2.20), ice_d.lightened(0.08), Basis(Vector3.UP, side * 0.08))
		_spire(t, "ice", Vector3(side * (inner + 2.60), 2.20, -0.20), 0.62, 4.80, ice_l, 0.0, side * 0.12)
		_spire(t, "ice", Vector3(side * (inner + 1.78), 5.20, -0.90), 0.52, 3.40, ice_l.lightened(0.08), 0.0, -side * 0.08)
	var spring_y := open_h + 0.25
	var ry := 1.55
	var rx := inner + 1.0
	for i in 7:
		var a := PI - (float(i) + 0.5) / 7.0 * PI
		var cx := cos(a) * rx
		var cy := spring_y + sin(a) * ry
		_box(t, "ice", Vector3(cx, cy, -0.35), Vector3(1.45, 1.05, 2.15), ice_l if i % 2 == 0 else ice, Basis(Vector3.BACK, a + PI * 0.5))
	_spire(t, "ice", Vector3(-0.60, spring_y + ry + 0.40, -0.90), 0.85, 3.00, ice_l, 0.0, -0.08)
	_spire(t, "ice", Vector3(0.75, spring_y + ry - 0.10, -0.80), 0.72, 3.60, ice, 0.0, 0.12)
	_blob(t, "snow", Vector3(0.0, spring_y + ry + 0.85, -0.75), Vector3(2.70, 0.55, 1.30), Color(0.90, 0.95, 1.0))
	_icicles(t, -inner * 0.88, inner * 0.88, open_h + 0.05, 0.35, 11, 1.10, ice_l, 55)
	_cyl(t, "ice", Vector3(-(inner + 2.60), 2.30, 0.45), 0.34, 0.62, 4.90, 7, Color(0.62, 0.86, 0.98), Basis(Vector3.BACK, 0.05))
	for k in 3:
		_spire(t, "ice", Vector3(-(inner + 2.20 - 0.22 * float(k)), 3.6 - 0.3 * float(k), 0.55), 0.20, 1.50, ice_l.lightened(0.08), 0.0, 0.10)
	_tunnel_shell(t, half, open_h, "cool", "rock", ice, ice_d)


## L6 Südroute: niedriger, in Schnee gegrabener Schützengraben mit Betonrahmen und Duckboards.
func _lm_snow_trench(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 3.60
	var concrete := Color(0.50, 0.55, 0.62)
	var concrete_d := Color(0.32, 0.37, 0.45)
	var wood := Color(0.42, 0.31, 0.22)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "metal", Vector3(side * (inner + 0.32), open_h * 0.5, -0.35), Vector3(0.52, open_h, 2.50), concrete)
		_box(t, "dark", Vector3(side * (inner + 0.60), open_h * 0.5, -0.35), Vector3(0.10, open_h * 0.82, 2.40), concrete_d)
		_box(t, "metal", Vector3(side * (inner + 0.32), open_h + 0.10, -0.35), Vector3(0.72, 0.40, 2.70), concrete_d)
		for k in 4:
			var sz := 1.10 + float(k) * 1.20
			var sr := 1.25 - float(k) * 0.16
			_blob(t, "snow", Vector3(side * (inner + 1.25 + 0.10 * float(k)), 0.16, sz), Vector3(sr, 0.92 - 0.10 * float(k), 1.35), Color(0.88, 0.93, 0.99))
			_box(t, "wood", Vector3(side * (inner + 0.48), 0.72 - 0.06 * float(k), sz), Vector3(0.16, 1.15 - 0.10 * float(k), 0.28), wood, Basis(Vector3.BACK, side * 0.05))
	_box(t, "metal", Vector3(0.0, open_h + 0.36, -0.35), Vector3(2.0 * (inner + 0.95), 0.44, 2.55), concrete)
	_box(t, "snow", Vector3(0.0, open_h + 0.64, -0.25), Vector3(2.0 * (inner + 1.15), 0.22, 2.65), Color(0.90, 0.94, 0.99))
	_blob(t, "snow", Vector3(0.0, open_h + 0.52, 0.75), Vector3(2.30, 0.42, 0.75), Color(0.90, 0.94, 0.99))
	_cyl(t, "metal", Vector3(-(inner + 0.65), open_h + 0.95, -0.55), 0.42, 0.48, 0.62, 8, concrete)
	_cyl(t, "dark", Vector3(-(inner + 0.65), open_h + 1.28, -0.55), 0.44, 0.44, 0.12, 8, concrete_d)
	_blob(t, "snow", Vector3(-(inner + 0.65), open_h + 1.38, -0.55), Vector3(0.36, 0.14, 0.36), Color.WHITE, 8, 4)
	_box(t, "warn", Vector3(-(inner + 0.65), open_h + 1.06, -0.08), Vector3(0.42, 0.08, 0.06), Color.WHITE)
	_cyl(t, "metal", Vector3(inner + 0.70, open_h + 1.25, -0.65), 0.025, 0.045, 1.60, 6, concrete_d)
	for k in 4:
		_box(t, "wood", Vector3(0.0, 0.036, 0.90 - float(k) * 0.55), Vector3(1.80, 0.05, 0.34), wood.darkened(0.12))
	_blob(t, "snow", Vector3(-(inner + 2.10), 0.10, 1.60), Vector3(1.50, 0.28, 0.90), Color(0.88, 0.93, 0.99))
	_tunnel_shell(t, half, open_h, "warn", "tech", concrete, concrete_d)


# --- Zielbauwerke ----------------------------------------------------------------------

## L2 Hauptroute: niedriger Canyon-Außenposten mit geböschten Betonwangen, Radar und Scharten.
func _lm_canyon_bunker(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 3.50
	var concrete := Color(0.46, 0.44, 0.43)
	var concrete_l := Color(0.60, 0.56, 0.52)
	var concrete_d := Color(0.28, 0.28, 0.30)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "metal", Vector3(side * (inner + 0.85), open_h * 0.5, -0.10), Vector3(1.35, open_h + 0.40, 2.30), concrete, Basis(Vector3.UP, side * 0.04))
		_box(t, "metal", Vector3(side * (inner + 1.68), 1.25, -0.20), Vector3(0.95, 2.50, 2.60), concrete_d.lightened(0.08), Basis(Vector3.BACK, side * 0.26))
		_box(t, "dark", Vector3(side * (inner + 0.88), 2.35, 1.065), Vector3(0.86, 0.24, 0.07), concrete_d)
		_box(t, "warn", Vector3(side * (inner + 0.88), 2.35, 1.10), Vector3(0.68, 0.10, 0.04), Color.WHITE)
		_spire(t, "rock", Vector3(side * (inner + 2.48), 0.0, -0.60), 0.95, 4.40, Color(0.42, 0.40, 0.39), 0.0, side * 0.06)
		_box(t, "rock", Vector3(side * (inner + 1.85), 0.55, 0.55), Vector3(1.40, 1.10, 1.60), Color(0.40, 0.38, 0.37), Basis(Vector3.UP, side * 0.3))
	_box(t, "metal", Vector3(0.0, open_h + 0.28, -0.05), Vector3(2.0 * (inner + 1.55), 0.62, 2.45), concrete_l)
	_box(t, "dark", Vector3(0.0, open_h + 0.02, 1.15), Vector3(2.0 * (inner + 0.55), 0.16, 0.10), concrete_d)
	_blob(t, "snow", Vector3(0.0, open_h + 0.72, -0.15), Vector3(2.60, 0.34, 1.05), Color(0.90, 0.94, 0.99))
	_cyl(t, "metal", Vector3(-(inner + 0.70), open_h + 1.45, -0.55), 0.045, 0.07, 1.30, 6, concrete_d)
	_cyl(t, "metal", Vector3(-(inner + 0.70), open_h + 2.02, -0.48), 0.44, 0.10, 0.22, 10, concrete_l, Basis(Vector3.RIGHT, 0.55))
	_cyl(t, "metal", Vector3(inner + 0.55, open_h + 1.35, -0.75), 0.03, 0.05, 1.80, 6, concrete_d)
	_box(t, "metal", Vector3(inner + 0.55, open_h + 1.90, -0.75), Vector3(0.58, 0.05, 0.08), concrete_l, Basis(Vector3.UP, 0.4))
	_barrel(t, Vector3(-(inner + 1.38), 0.0, 0.85), 0.24, 0.64, Color(0.30, 0.38, 0.46))
	_barrel(t, Vector3(-(inner + 1.94), 0.0, 0.70), 0.24, 0.64, Color(0.34, 0.42, 0.50))
	_door_panel(t, inner, 2.85, 0.26, Color(0.36, 0.40, 0.45), concrete_d, "warn", true, "blast")
	_build_end_enclosure(t, half, open_h, "warn", "rock", concrete_l, concrete)


## L2 Nordroute: Relais-/Transformatorenstation mit großem Tank, Rohren und Druckanzeigen.
func _lm_north_service_hatch(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 3.50
	var steel := Color(0.36, 0.48, 0.52)
	var dark := Color(0.18, 0.26, 0.28)
	var accent := Color(0.36, 0.86, 0.82)
	var copper := Color(0.54, 0.42, 0.30)
	# Achteckige Facetten statt 12-Eck-Rundungen.
	_cyl(t, "metal", Vector3(inner + 1.28, 2.05, -0.35), 0.92, 1.00, 4.10, 8, Color(0.38, 0.50, 0.54))
	_cyl(t, "dark", Vector3(inner + 1.28, 1.10, -0.35), 1.04, 1.04, 0.24, 8, dark)
	_cyl(t, "dark", Vector3(inner + 1.28, 3.10, -0.35), 1.04, 1.04, 0.24, 8, dark)
	_sphere(t, "metal", Vector3(inner + 1.28, 4.10, -0.35), 0.98, steel, 8, 4, Basis.IDENTITY, Vector3(1.0, 0.45, 1.0))
	_cyl(t, "cool", Vector3(inner + 1.28, 1.95, -0.35), 1.015, 1.015, 0.10, 8, accent)
	_cyl(t, "cool", Vector3(inner + 1.28, 2.38, -0.35), 1.015, 1.015, 0.10, 8, accent)
	_blob(t, "snow", Vector3(inner + 1.28, 4.50, -0.35), Vector3(0.75, 0.20, 0.75), Color(0.90, 0.94, 0.99), 8, 4)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "metal", Vector3(side * (inner + 0.35), open_h * 0.5, -0.20), Vector3(0.62, open_h, 2.00), steel)
		_box(t, "dark", Vector3(side * (inner + 0.66), open_h * 0.5, -0.20), Vector3(0.08, open_h * 0.88, 1.90), dark)
	_box(t, "metal", Vector3(0.0, open_h + 0.28, -0.20), Vector3(2.0 * (inner + 0.72), 0.56, 2.10), steel)
	_blob(t, "snow", Vector3(0.0, open_h + 0.60, -0.20), Vector3(1.85, 0.20, 0.92), Color(0.90, 0.94, 0.99))
	_cyl(t, "metal", Vector3(-(inner + 1.28), 2.00, -0.25), 0.34, 0.38, 4.00, 10, copper)
	_cyl(t, "dark", Vector3(-(inner + 1.28), 2.75, -0.25), 0.41, 0.41, 0.18, 10, dark)
	_pipe(t, "metal", Vector3(-(inner + 1.28), 3.90, -0.25), Vector3(-(inner + 0.58), 3.90, 0.10), 0.16, copper)
	_pipe(t, "metal", Vector3(-(inner + 0.58), 3.90, 0.10), Vector3(-(inner + 0.58), open_h + 1.40, 0.10), 0.16, copper)
	_cyl(t, "metal", Vector3(inner + 2.30, 1.40, 0.35), 0.16, 0.20, 2.60, 8, steel)
	for k in 2:
		var py := 1.50 + 0.60 * float(k)
		_cyl(t, "dark", Vector3(-(inner + 0.50), py, 0.86), 0.16, 0.16, 0.07, 10, dark, Basis(Vector3.RIGHT, PI * 0.5))
		_cyl(t, "cool", Vector3(-(inner + 0.50), py, 0.90), 0.10, 0.10, 0.04, 10, accent, Basis(Vector3.RIGHT, PI * 0.5))
	_crate(t, Vector3(-(inner + 2.15), 0.32, 0.75), Vector3(0.68, 0.62, 0.72), Color(0.40, 0.42, 0.40), 0.2)
	_door_panel(t, inner, 2.85, 0.26, Color(0.30, 0.42, 0.46), dark, "cool", false, "hatch")
	_build_end_enclosure(t, half, open_h, "cool", "tech", steel, dark)


## L3 Hauptroute: rundes Ufer-Habitat mit Kuppel, Portholes, Sonnensegel und Landesteg.
func _lm_lake_base_gate(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 4.30
	var white := Color(0.76, 0.84, 0.92)
	var panel := Color(0.34, 0.50, 0.65)
	var orange := Color(0.92, 0.52, 0.28)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_cyl(t, "metal", Vector3(side * (inner + 1.45), 1.85, -0.15), 0.72, 0.82, 3.30, 8, white)
		_cyl(t, "metal", Vector3(side * (inner + 1.45), 2.25, -0.15), 0.85, 0.85, 0.22, 8, orange)
		_sphere(t, "metal", Vector3(side * (inner + 1.45), 3.55, -0.15), 0.74, panel, 8, 4, Basis.IDENTITY, Vector3(1.0, 0.5, 1.0))
		_blob(t, "snow", Vector3(side * (inner + 1.45), 3.88, -0.15), Vector3(0.62, 0.19, 0.62), Color.WHITE, 8, 4)
		_cyl(t, "dark", Vector3(side * (inner + 1.45), 0.16, -0.15), 0.70, 0.78, 0.32, 8, panel)
		_box(t, "metal", Vector3(side * (inner + 0.62), 0.09, 0.15), Vector3(0.34, 0.16, 2.40), panel)
	# Achteckige Torröhre über der Öffnung (klar sichtbare Facetten).
	_cyl(t, "metal", Vector3(0.0, open_h + 0.15, -0.10), 1.05, 1.05, 2.0 * (inner + 1.10), 8, white, Basis(Vector3.BACK, PI * 0.5))
	_cyl(t, "metal", Vector3(-inner * 0.70, open_h + 0.15, -0.10), 1.10, 1.10, 0.22, 8, orange, Basis(Vector3.BACK, PI * 0.5))
	_cyl(t, "metal", Vector3(inner * 0.70, open_h + 0.15, -0.10), 1.10, 1.10, 0.22, 8, orange, Basis(Vector3.BACK, PI * 0.50))
	for i in 5:
		var ang := lerpf(-0.9, 0.9, float(i) / 4.0)
		var px := sin(ang) * (inner + 0.15)
		var py := open_h + 0.15 + cos(ang) * 0.62
		_cyl(t, "dark", Vector3(px, py, -1.18), 0.17, 0.17, 0.10, 8, panel, Basis(Vector3.RIGHT, PI * 0.5))
		_cyl(t, "cool", Vector3(px, py, -1.24), 0.115, 0.115, 0.06, 8, Color.WHITE, Basis(Vector3.RIGHT, PI * 0.5))
	# Kuppel hinter/über dem Tor (grob facettierte Low-Poly-Kuppel).
	_sphere(t, "metal", Vector3(0.0, open_h + 0.60, 1.05), 0.48, white, 10, 5, Basis.IDENTITY, Vector3(3.30, 2.60, 1.65))
	_blob(t, "snow", Vector3(0.0, open_h + 2.12, 0.95), Vector3(1.28, 0.32, 0.98), Color(0.92, 0.96, 1.0), 8, 4)
	# Sonnensegel links, Antennenmast rechts.
	_cyl(t, "metal", Vector3(-(inner + 2.10), 3.10, 0.25), 0.05, 0.08, 2.20, 6, panel)
	_box(t, "dark", Vector3(-(inner + 2.55), 4.35, 0.35), Vector3(2.20, 0.07, 1.35), Color(0.14, 0.24, 0.44), Basis(Vector3.RIGHT, -0.42) * Basis(Vector3.UP, 0.3))
	_cyl(t, "metal", Vector3(inner + 2.15, 4.60, 0.20), 0.035, 0.06, 3.00, 6, panel)
	_box(t, "metal", Vector3(inner + 2.15, 5.55, 0.20), Vector3(0.62, 0.05, 0.08), white, Basis(Vector3.UP, 0.5))
	_box(t, "cool", Vector3(inner + 2.15, 6.08, 0.20), Vector3(0.11, 0.11, 0.11), Color.WHITE)
	_door_panel(t, inner, 3.05, 0.26, Color(0.30, 0.44, 0.58), panel, "cool", false, "porthole")
	_build_end_enclosure(t, half, open_h, "cool", "tech", white, panel)


## L3 Südroute: Wetterhütte mit Giebeldach, warmem Fenster, Schornstein und Funkmast.
func _lm_south_outpost_gate(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 3.50
	var wall := Color(0.50, 0.42, 0.34)
	var wall_d := Color(0.30, 0.24, 0.20)
	var roof := Color(0.34, 0.42, 0.52)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "wood", Vector3(side * (inner + 0.78), open_h * 0.5, -0.12), Vector3(1.25, open_h, 2.00), wall)
		for k in 4:
			_box(t, "dark", Vector3(side * (inner + 0.78), 0.55 + 0.82 * float(k), 0.885), Vector3(1.22, 0.06, 0.05), wall_d)
		_box(t, "dark", Vector3(side * (inner + 0.78), 2.15, 0.90), Vector3(0.84, 0.62, 0.06), wall_d)
		_box(t, "warm", Vector3(side * (inner + 0.78), 2.15, 0.935), Vector3(0.68, 0.46, 0.05), Color.WHITE)
		_box(t, "dark", Vector3(side * (inner + 0.78), 2.15, 0.96), Vector3(0.05, 0.46, 0.03), wall_d)
		_box(t, "dark", Vector3(side * (inner + 0.78), 2.15, 0.96), Vector3(0.68, 0.05, 0.03), wall_d)
		_box(t, "metal", Vector3(side * (inner + 0.50), open_h + 1.05, -0.05), Vector3(2.0 * (inner + 1.80) * 0.52, 0.16, 2.50), roof, Basis(Vector3.BACK, -side * 0.42))
	_box(t, "wood", Vector3(0.0, open_h + 0.22, -0.12), Vector3(2.0 * (inner + 1.42), 0.46, 2.10), wall_d.lightened(0.12))
	_box(t, "wood", Vector3(0.0, open_h + 0.72, 0.88), Vector3(0.22, 0.60, 0.10), wall_d)
	_blob(t, "snow", Vector3(0.0, open_h + 1.66, -0.05), Vector3(1.15, 0.22, 1.15), Color(0.90, 0.94, 0.99))
	_cyl(t, "metal", Vector3(-(inner + 1.25), open_h + 1.50, -0.55), 0.20, 0.24, 1.90, 8, Color(0.38, 0.36, 0.36))
	_cyl(t, "dark", Vector3(-(inner + 1.25), open_h + 2.46, -0.55), 0.28, 0.28, 0.14, 8, wall_d)
	_blob(t, "snow", Vector3(-(inner + 1.25), open_h + 2.58, -0.55), Vector3(0.26, 0.10, 0.26), Color.WHITE, 8, 4)
	_cyl(t, "metal", Vector3(inner + 1.55, open_h + 1.45, -0.35), 0.035, 0.06, 2.60, 6, Color(0.46, 0.50, 0.56))
	for k in 2:
		_box(t, "metal", Vector3(inner + 1.55, open_h + 2.20 + 0.42 * float(k), -0.35), Vector3(0.62 - 0.15 * float(k), 0.045, 0.07), Color(0.56, 0.62, 0.70), Basis(Vector3.UP, 0.3 * float(k)))
	_box(t, "warn", Vector3(inner + 1.55, open_h + 2.80, -0.35), Vector3(0.10, 0.10, 0.10), Color.WHITE)
	_crate(t, Vector3(-(inner + 0.95), 0.34, 0.95), Vector3(0.74, 0.68, 0.76), Color(0.44, 0.35, 0.26), 0.25)
	_barrel(t, Vector3(inner + 0.98, 0.0, 1.02), 0.24, 0.62, Color(0.36, 0.42, 0.48))
	_blob(t, "snow", Vector3(inner + 1.65, 0.10, 0.75), Vector3(1.10, 0.24, 0.72), Color(0.90, 0.94, 0.99))
	_door_panel(t, inner, 2.90, 0.26, Color(0.36, 0.43, 0.52), wall_d, "accent", false, "hatch")
	_build_end_enclosure(t, half, open_h, "accent", "tech", wall, wall_d)


## L4 Hauptroute: Turbinenhalle mit Sägezahndach, Reaktorkern-Relief, Kühltürmen und Rohrbrücke.
func _lm_factory_main_gate(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 3.80
	var steel := Color(0.42, 0.48, 0.56)
	var dark := Color(0.20, 0.25, 0.32)
	var rust := Color(0.56, 0.36, 0.26)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "metal", Vector3(side * (inner + 1.55), 2.35, -0.15), Vector3(2.35, 4.70, 2.10), Color(0.46, 0.53, 0.62))
		for rib in 5:
			_box(t, "dark", Vector3(side * (inner + 0.55 + float(rib) * 0.50), 2.35, 0.915), Vector3(0.06, 4.50, 0.05), Color(0.30, 0.37, 0.46))
		_box(t, "dark", Vector3(side * (inner + 1.55), 3.35, 0.95), Vector3(1.50, 0.42, 0.06), dark)
		_box(t, "warn", Vector3(side * (inner + 1.55), 3.35, 0.99), Vector3(1.25, 0.24, 0.04), Color.WHITE)
		_box(t, "metal", Vector3(side * (inner + 2.75), 1.25, -0.20), Vector3(0.55, 2.50, 2.30), dark, Basis(Vector3.BACK, side * 0.10))
	_box(t, "metal", Vector3(0.0, open_h + 0.42, -0.10), Vector3(2.0 * (inner + 1.35), 0.84, 2.20), steel)
	_cyl(t, "dark", Vector3(0.0, open_h + 0.44, 1.02), 0.52, 0.52, 0.16, 14, dark, Basis(Vector3.RIGHT, PI * 0.5))
	_cyl(t, "warn", Vector3(0.0, open_h + 0.44, 1.10), 0.36, 0.36, 0.08, 14, Color.WHITE, Basis(Vector3.RIGHT, PI * 0.5))
	for k in 6:
		var a := TAU * float(k) / 6.0
		_box(t, "metal", Vector3(cos(a) * 0.30, open_h + 0.44 + sin(a) * 0.30, 1.13), Vector3(0.10, 0.32, 0.05), steel, Basis(Vector3.BACK, a))
	for i in 8:
		var hx := (float(i) + 0.5) / 8.0 * 2.0 * inner * 0.84 - inner * 0.84
		_box(t, "metal", Vector3(hx, open_h + 0.80, 1.0), Vector3(2.0 * inner * 0.84 / 8.0, 0.14, 0.05), Color(1.0, 0.76, 0.28) if i % 2 == 0 else dark)
	var roof_w := 2.0 * (inner + 2.75)
	for i in 3:
		var tx := -roof_w * 0.5 + (float(i) + 0.5) * roof_w / 3.0
		_box(t, "metal", Vector3(tx, 5.15, -0.35), Vector3(roof_w * 0.36, 0.16, 2.60), Color(0.36, 0.44, 0.54), Basis(Vector3.BACK, 0.40))
		_box(t, "metal", Vector3(tx - roof_w * 0.165, 5.12, -0.35), Vector3(0.20, 1.04, 2.50), Color(0.44, 0.52, 0.62))
		_box(t, "warm", Vector3(tx - roof_w * 0.165, 5.16, 0.915), Vector3(0.14, 0.48, 0.05), Color.WHITE)
		_blob(t, "snow", Vector3(tx, 5.36, -0.35), Vector3(roof_w * 0.15, 0.12, 1.10), Color(0.90, 0.94, 0.99))
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_cyl(t, "metal", Vector3(side * (inner + 2.35), 5.40, -1.25), 0.26, 0.34, 3.80, 8, rust)
		_cyl(t, "dark", Vector3(side * (inner + 2.35), 7.35, -1.25), 0.36, 0.36, 0.22, 8, dark)
		_cyl(t, "metal", Vector3(side * (inner + 3.15), 2.10, 0.60), 0.55, 0.70, 4.20, 10, Color(0.36, 0.44, 0.52))
		_cyl(t, "dark", Vector3(side * (inner + 3.15), 4.25, 0.60), 0.62, 0.62, 0.16, 10, dark)
		_cyl(t, "cool", Vector3(side * (inner + 3.15), 2.10, 0.60), 0.715, 0.715, 0.12, 10, Color(0.36, 0.86, 0.82))
		_blob(t, "snow", Vector3(side * (inner + 3.15), 4.42, 0.60), Vector3(0.46, 0.14, 0.46), Color(0.90, 0.94, 0.99))
	_pipe(t, "metal", Vector3(-(inner + 2.2), open_h + 1.25, 0.45), Vector3(inner + 2.2, open_h + 1.25, 0.45), 0.16, steel)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_cyl(t, "dark", Vector3(side * inner * 0.7, open_h + 1.25, 0.45), 0.20, 0.20, 0.16, 8, dark, Basis(Vector3.BACK, PI * 0.5))
	_door_panel(t, inner, 3.25, 0.26, Color(0.36, 0.43, 0.52), dark, "accent", true, "double")
	_build_end_enclosure(t, half, open_h, "accent", "tech", steel, dark)


## L4 Nordroute: überdachte Laderampe mit Containern, Kranausleger und Ladebühne.
func _lm_loading_dock(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 3.60
	var steel := Color(0.40, 0.46, 0.52)
	var dark := Color(0.19, 0.24, 0.29)
	var rust := Color(0.56, 0.38, 0.28)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "metal", Vector3(side * (inner + 1.15), open_h * 0.5 + 0.15, 0.0), Vector3(1.95, open_h + 0.30, 2.00), Color(0.44, 0.50, 0.56))
		_box(t, "dark", Vector3(side * (inner + 0.36), open_h * 0.5 + 0.15, 0.95), Vector3(0.30, open_h, 0.14), dark)
		var ccol := Color(0.70, 0.38, 0.25) if side < 0.0 else Color(0.25, 0.45, 0.58)
		_box(t, "metal", Vector3(side * (inner + 2.18), 0.78, 0.35), Vector3(1.30, 1.42, 2.50), ccol, Basis(Vector3.UP, side * 0.08))
		_box(t, "metal", Vector3(side * (inner + 2.18), 2.02, 0.35), Vector3(1.30, 1.10, 2.20), ccol.lightened(0.08), Basis(Vector3.UP, -side * 0.05))
		_box(t, "dark", Vector3(side * (inner + 2.18), 1.45, 0.35), Vector3(1.34, 0.07, 2.50), dark)
		_box(t, "snow", Vector3(side * (inner + 2.18), 2.62, 0.35), Vector3(1.34, 0.12, 2.25), Color(0.88, 0.93, 0.98))
	var cy := open_h + 0.62
	_box(t, "metal", Vector3(0.0, cy, 0.55), Vector3(2.0 * (inner + 2.35), 0.18, 3.30), steel)
	_box(t, "dark", Vector3(0.0, cy - 0.12, 0.55), Vector3(2.0 * (inner + 2.20), 0.10, 3.10), dark)
	_blob(t, "snow", Vector3(0.0, cy + 0.14, 0.55), Vector3(3.20, 0.16, 1.50), Color(0.90, 0.94, 0.99))
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_cyl(t, "metal", Vector3(side * (inner + 1.75), cy * 0.5, 1.95), 0.075, 0.095, cy, 7, dark)
		_box(t, "metal", Vector3(side * (inner + 1.75), cy - 0.05, 1.95), Vector3(0.26, 0.16, 0.26), steel)
		_box(t, "metal", Vector3(side * (inner + 0.72), 0.14, 1.35), Vector3(1.00, 0.28, 1.40), Color(0.44, 0.46, 0.48))
		_box(t, "dark", Vector3(side * (inner + 0.72), 0.12, 2.05), Vector3(1.02, 0.24, 0.12), rust)
	_cyl(t, "metal", Vector3(-(inner + 1.90), cy + 0.25, 0.20), 0.10, 0.14, 2.00, 7, steel)
	_box(t, "metal", Vector3(-(inner + 0.20), cy + 1.25, 0.20), Vector3(2.2 * inner + 2.4, 0.20, 0.22), rust, Basis(Vector3.BACK, 0.10))
	_box(t, "metal", Vector3(inner + 0.45, cy + 1.08, 0.20), Vector3(0.20, 0.98, 0.20), dark)
	_cyl(t, "dark", Vector3(inner + 0.45, cy + 0.35, 0.20), 0.025, 0.025, 0.60, 5, dark)
	_sphere(t, "dark", Vector3(inner + 0.45, cy + 0.02, 0.20), 0.10, dark, 6, 4)
	_crate(t, Vector3(-(inner + 0.72), 0.62, 1.25), Vector3(0.86, 0.70, 0.86), Color(0.46, 0.38, 0.28), 0.18)
	_crate(t, Vector3(-(inner + 0.70), 1.26, 1.25), Vector3(0.68, 0.56, 0.68), Color(0.52, 0.42, 0.30), -0.12)
	_barrel(t, Vector3(inner + 0.78, 0.28, 1.32), 0.25, 0.68, Color(0.30, 0.46, 0.52))
	_door_panel(t, inner, 3.00, 0.26, Color(0.36, 0.43, 0.46), dark, "accent", true, "roller")
	_build_end_enclosure(t, half, open_h, "accent", "tech", steel, dark)


## L4 Südroute: Container-Lagerhaus mit Rolltor, Brückencontainer und Hebeschlingen.
func _lm_cargo_shutter(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 3.55
	var dark := Color(0.22, 0.24, 0.26)
	var steel := Color(0.48, 0.42, 0.36)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		var col := Color(0.28, 0.46, 0.62) if side < 0.0 else Color(0.68, 0.38, 0.25)
		_box(t, "metal", Vector3(side * (inner + 0.85), 1.75, -0.10), Vector3(1.60, 3.50, 2.10), col)
		_box(t, "metal", Vector3(side * (inner + 0.85), 0.42, -0.10), Vector3(1.64, 0.84, 2.14), col.darkened(0.22))
		for rib in 5:
			_box(t, "dark", Vector3(side * (inner + 0.85), 0.55 + 0.62 * float(rib), 0.96), Vector3(1.42, 0.075, 0.05), col.darkened(0.30))
		for k in 2:
			_box(t, "dark", Vector3(side * (inner + 0.85) - 0.42 + 0.84 * float(k), 1.75, 0.98), Vector3(0.08, 3.30, 0.05), col.darkened(0.34))
	_box(t, "metal", Vector3(0.0, open_h + 0.72, -0.15), Vector3(2.0 * (inner + 1.70), 1.36, 2.05), Color(0.72, 0.60, 0.28))
	for rib in 8:
		var rx := -inner * 0.86 + float(rib) * inner * 0.246
		_box(t, "dark", Vector3(rx, open_h + 0.72, 0.895), Vector3(0.09, 1.20, 0.05), Color(0.48, 0.40, 0.20))
	_box(t, "snow", Vector3(0.0, open_h + 1.46, -0.15), Vector3(2.0 * (inner + 1.72), 0.12, 2.08), Color(0.88, 0.93, 0.98))
	_box(t, "metal", Vector3(0.0, open_h + 0.04, 0.20), Vector3(2.0 * (inner + 0.30), 0.28, 1.90), dark)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_cyl(t, "dark", Vector3(side * inner * 0.62, open_h + 0.42, 0.95), 0.03, 0.03, 0.86, 5, dark)
		_sphere(t, "dark", Vector3(side * inner * 0.62, open_h + 0.06, 0.95), 0.09, dark, 6, 4)
	for i in 2:
		_barrel(t, Vector3(-(inner + 1.25 + 0.55 * float(i)), 0.0, 0.98), 0.24, 0.66, Color(0.34, 0.50, 0.56) if i == 0 else Color(0.58, 0.36, 0.24))
	_crate(t, Vector3(inner + 1.35, 0.36, 1.02), Vector3(0.80, 0.72, 0.80), Color(0.48, 0.40, 0.30), -0.15)
	_door_panel(t, inner, 3.05, 0.26, Color(0.46, 0.38, 0.32), dark, "accent", true, "shutter")
	_build_end_enclosure(t, half, open_h, "accent", "tech", steel, dark)


## L5 Hauptroute: Bergredoute mit Stufendach, Radar-Kuppel, Stahltür und Fahne.
func _lm_ridge_base_gate(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 3.70
	var stone := Color(0.42, 0.44, 0.50)
	var stone_l := Color(0.54, 0.56, 0.60)
	var dark := Color(0.22, 0.25, 0.32)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "rock", Vector3(side * (inner + 1.15), 0.85, -0.05), Vector3(1.85, 1.70, 2.50), Color(0.40, 0.41, 0.46))
		_box(t, "metal", Vector3(side * (inner + 0.98), open_h * 0.5 + 0.15, -0.05), Vector3(1.25, open_h + 0.30, 2.20), stone)
		for sy_v in [2.15, 2.95]:
			var sy := float(sy_v)
			_box(t, "dark", Vector3(side * (inner + 0.98), sy, 1.065), Vector3(0.72, 0.18, 0.06), dark)
			_box(t, "cool", Vector3(side * (inner + 0.98), sy, 1.10), Vector3(0.56, 0.08, 0.04), Color.WHITE)
		_spire(t, "rock", Vector3(side * (inner + 2.55), 0.0, -0.75), 0.90, 5.20, Color(0.38, 0.40, 0.46), 0.0, side * 0.05)
	_box(t, "metal", Vector3(0.0, open_h + 0.35, -0.05), Vector3(2.0 * (inner + 1.70), 0.70, 2.40), stone_l)
	_box(t, "metal", Vector3(0.0, open_h + 0.86, -0.25), Vector3(2.0 * (inner + 1.15), 0.38, 1.90), stone)
	_blob(t, "snow", Vector3(0.0, open_h + 1.10, -0.25), Vector3(2.40, 0.24, 1.00), Color(0.90, 0.94, 0.99))
	_cyl(t, "metal", Vector3(-(inner + 0.72), open_h + 1.35, -0.45), 0.34, 0.42, 0.62, 8, dark)
	_sphere(t, "metal", Vector3(-(inner + 0.72), open_h + 1.86, -0.45), 0.50, stone_l, 8, 4, Basis.IDENTITY, Vector3(1.0, 0.72, 1.0))
	_cyl(t, "metal", Vector3(-(inner + 0.72), open_h + 2.52, -0.45), 0.03, 0.045, 1.20, 6, dark)
	_box(t, "warn", Vector3(-(inner + 0.72), open_h + 3.15, -0.45), Vector3(0.10, 0.10, 0.10), Color.WHITE)
	_cyl(t, "metal", Vector3(inner + 0.52, open_h + 1.95, -0.55), 0.035, 0.055, 2.60, 6, Color(0.46, 0.52, 0.60))
	_box(t, "accent", Vector3(inner + 0.86, open_h + 2.95, -0.55), Vector3(0.62, 0.40, 0.04), Color(0.86, 0.90, 0.98))
	_door_panel(t, inner, 3.05, 0.26, Color(0.34, 0.38, 0.46), dark, "cool", true, "double")
	_build_end_enclosure(t, half, open_h, "cool", "rock", stone_l, stone)


## L5 Nordroute: flaches Beton-Blockhaus mit Überdach, Lüftungsschacht und Antenne.
func _lm_ridge_north_door(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 3.60
	var concrete := Color(0.44, 0.48, 0.55)
	var concrete_l := Color(0.56, 0.59, 0.65)
	var dark := Color(0.22, 0.26, 0.33)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "metal", Vector3(side * (inner + 1.02), open_h * 0.5, -0.15), Vector3(1.45, open_h, 2.30), concrete, Basis(Vector3.UP, side * 0.03))
		_box(t, "dark", Vector3(side * (inner + 0.72), 1.65, 1.03), Vector3(0.80, 0.16, 0.06), dark)
		_box(t, "cool", Vector3(side * (inner + 0.72), 1.65, 1.07), Vector3(0.62, 0.07, 0.04), Color.WHITE)
		_box(t, "dark", Vector3(side * (inner + 1.05), 0.42, 1.04), Vector3(1.30, 0.50, 0.20), dark)
		_spire(t, "rock", Vector3(side * (inner + 2.00), 0.0, -0.90), 0.62, 3.20, Color(0.38, 0.40, 0.46), 0.0, side * 0.07)
	_box(t, "metal", Vector3(0.0, open_h + 0.42, 0.10), Vector3(2.0 * (inner + 1.85), 0.48, 3.00), concrete_l)
	_box(t, "dark", Vector3(0.0, open_h + 0.16, 1.55), Vector3(2.0 * (inner + 1.60), 0.14, 0.12), dark)
	_blob(t, "snow", Vector3(0.0, open_h + 0.74, 0.05), Vector3(2.80, 0.26, 1.45), Color(0.90, 0.94, 0.99))
	_box(t, "dark", Vector3(-(inner + 0.88), open_h + 0.98, -0.45), Vector3(0.72, 0.56, 0.82), dark)
	_cyl(t, "metal", Vector3(-(inner + 0.88), open_h + 1.38, -0.45), 0.18, 0.22, 0.24, 8, concrete_l)
	_cyl(t, "metal", Vector3(inner + 0.72, open_h + 1.55, -0.55), 0.03, 0.05, 1.90, 6, dark)
	_box(t, "metal", Vector3(inner + 0.72, open_h + 2.05, -0.55), Vector3(0.56, 0.05, 0.08), concrete_l, Basis(Vector3.UP, 0.35))
	_blob(t, "snow", Vector3(inner + 1.75, 0.12, 0.65), Vector3(1.25, 0.28, 0.82), Color(0.90, 0.94, 0.99))
	_door_panel(t, inner, 2.95, 0.26, Color(0.32, 0.38, 0.46), dark, "cool", true, "blast")
	_build_end_enclosure(t, half, open_h, "cool", "tech", concrete_l, concrete)


## L5 Südroute: schmale Felsenschleuse zwischen zwei schrägen Felsflügeln mit Rohrleitungen.
func _lm_ridge_south_sally(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 3.55
	var rock := Color(0.36, 0.33, 0.42)
	var rock_l := Color(0.48, 0.44, 0.54)
	var steel := Color(0.34, 0.37, 0.45)
	var dark := Color(0.18, 0.20, 0.27)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "rock", Vector3(side * (inner + 1.05), 1.55, -0.20), Vector3(1.90, 3.10, 2.50), rock, Basis(Vector3.BACK, side * 0.16) * Basis(Vector3.UP, side * 0.12))
		_box(t, "rock", Vector3(side * (inner + 1.45), 3.05, -0.55), Vector3(1.55, 1.55, 2.00), rock_l, Basis(Vector3.BACK, side * 0.26))
		_spire(t, "rock", Vector3(side * (inner + 1.15), 2.90, -0.55), 0.72, 2.90, rock_l, 0.0, side * 0.16)
		_blob(t, "snow", Vector3(side * (inner + 1.15), 4.75, -0.35), Vector3(0.72, 0.22, 0.85), Color(0.90, 0.94, 0.99))
		_cyl(t, "metal", Vector3(side * (inner + 0.48), 1.45, 0.90), 0.11, 0.11, 2.90, 7, Color(0.34, 0.38, 0.44))
		_cyl(t, "dark", Vector3(side * (inner + 0.48), 2.65, 0.90), 0.15, 0.15, 0.12, 7, dark)
		_cyl(t, "warn", Vector3(side * (inner + 0.48), 2.45, 0.92), 0.12, 0.12, 0.07, 7, Color.WHITE)
	_box(t, "metal", Vector3(0.0, open_h + 0.32, -0.10), Vector3(2.0 * (inner + 1.50), 0.62, 2.30), steel)
	_box(t, "dark", Vector3(0.0, open_h + 0.02, 1.02), Vector3(2.0 * (inner + 0.60), 0.14, 0.12), dark)
	_blob(t, "snow", Vector3(0.0, open_h + 0.80, -0.25), Vector3(2.10, 0.30, 0.95), Color(0.90, 0.94, 0.99))
	_box(t, "accent", Vector3(0.0, open_h + 0.36, 1.07), Vector3(1.30, 0.12, 0.05), Color.WHITE)
	for k in 4:
		_cyl(t, "metal", Vector3(-(inner + 0.98), 0.55 + 0.42 * float(k), 0.98), 0.022, 0.022, 0.56, 5, Color(0.46, 0.50, 0.56), Basis(Vector3.BACK, PI * 0.5))
	_door_panel(t, inner, 2.95, 0.26, Color(0.30, 0.33, 0.42), dark, "accent", true, "sally")
	_build_end_enclosure(t, half, open_h, "accent", "rock", rock_l, rock)


## L6 Hauptroute: gepanzerter Reaktortor-Bunker mit Flankentürmen, Reaktorkern und Zinnen.
func _lm_fortress_blast_gate(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 4.35
	var stone := Color(0.38, 0.45, 0.56)
	var stone_l := Color(0.49, 0.56, 0.67)
	var dark := Color(0.20, 0.25, 0.35)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		var tx := side * (inner + 1.72)
		_cyl(t, "metal", Vector3(tx, 1.15, -0.45), 1.28, 1.62, 2.30, 8, dark)
		_cyl(t, "metal", Vector3(tx, 3.75, -0.45), 1.26, 1.36, 3.00, 8, stone)
		_cyl(t, "dark", Vector3(tx, 5.30, -0.45), 1.42, 1.42, 0.30, 8, dark)
		for k in 6:
			var a := TAU * float(k) / 6.0 + PI / 6.0
			_box(t, "metal", Vector3(tx + cos(a) * 1.18, 5.72, -0.45 + sin(a) * 1.18), Vector3(0.66, 0.56, 0.52), stone_l, Basis(Vector3.UP, -a + PI * 0.5))
		for gy_v in [2.8, 3.9]:
			var gy := float(gy_v)
			_box(t, "dark", Vector3(tx + side * 0.05, gy, 0.70), Vector3(0.30, 0.70, 0.08), dark)
			_box(t, "warn", Vector3(tx + side * 0.05, gy, 0.73), Vector3(0.16, 0.52, 0.08), Color.WHITE)
		_spire(t, "ice", Vector3(tx + side * 1.10, 0.0, 0.42), 0.42, 2.80, Color(0.58, 0.82, 0.96), 0.0, side * 0.15)
	_box(t, "metal", Vector3(0.0, open_h + 0.98, -0.35), Vector3(2.0 * (inner + 1.72), 1.96, 2.00), stone)
	_box(t, "dark", Vector3(0.0, open_h + 0.16, 0.72), Vector3(2.0 * (inner + 0.86), 0.36, 0.12), dark)
	_cyl(t, "dark", Vector3(0.0, open_h + 1.15, 0.68), 0.62, 0.62, 0.22, 14, dark, Basis(Vector3.RIGHT, PI * 0.5))
	_cyl(t, "warn", Vector3(0.0, open_h + 1.15, 0.80), 0.42, 0.42, 0.10, 14, Color.WHITE, Basis(Vector3.RIGHT, PI * 0.5))
	_cyl(t, "metal", Vector3(0.0, open_h + 1.15, 0.86), 0.16, 0.16, 0.10, 10, stone_l, Basis(Vector3.RIGHT, PI * 0.5))
	for k in 8:
		var a2 := TAU * float(k) / 8.0
		_box(t, "metal", Vector3(cos(a2) * 1.42, open_h + 1.15, 0.76), Vector3(0.46, 0.52, 0.14), stone_l, Basis(Vector3.UP, -a2))
	for i in 5:
		var mx := (float(i) - 2.0) * (inner + 0.75) * 0.44
		_box(t, "metal", Vector3(mx, open_h + 2.26, -0.35), Vector3(0.72, 0.56, 1.70), stone_l)
		_blob(t, "snow", Vector3(mx, open_h + 2.58, -0.35), Vector3(0.40, 0.10, 0.80), Color(0.90, 0.94, 0.99))
	_blob(t, "snow", Vector3(0.0, open_h + 2.02, -0.35), Vector3(1.80, 0.16, 0.90), Color(0.90, 0.94, 0.99))
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "warn", Vector3(side * inner * 0.62, open_h + 0.90, 0.74), Vector3(0.52, 1.16, 0.05), Color(0.92, 0.48, 0.24))
		_box(t, "accent", Vector3(side * inner * 0.62, open_h + 0.90, 0.78), Vector3(0.16, 0.56, 0.04), stone_l)
		_cyl(t, "dark", Vector3(side * (inner + 0.20), open_h + 0.28, 0.76), 0.035, 0.035, 0.72, 5, dark)
	_door_panel(t, inner, 3.50, 0.26, Color(0.32, 0.39, 0.50), dark, "warn", true, "blast")
	_build_end_enclosure(t, half, open_h, "warn", "fortress", stone_l, stone)


## L6 Nordroute: vereiste Festungsschleuse mit gotischem Eisbogen, Rundtürmen und Eiskristallen.
func _lm_glacier_sally(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 3.95
	var ice := Color(0.34, 0.58, 0.82)
	var ice_l := Color(0.56, 0.80, 0.95)
	var stone := Color(0.36, 0.45, 0.58)
	var dark := Color(0.20, 0.27, 0.38)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "metal", Vector3(side * (inner + 1.05), open_h * 0.5, -0.25), Vector3(1.55, open_h, 2.20), stone)
		_cyl(t, "ice", Vector3(side * (inner + 0.82), 1.95, 0.72), 0.34, 0.46, 3.90, 7, ice)
		_spire(t, "ice", Vector3(side * (inner + 1.55), 0.40, 0.35), 0.50, 3.90, ice_l, 0.0, side * 0.10)
		_spire(t, "ice", Vector3(side * (inner + 1.95), 1.50, -0.65), 0.55, 3.20, ice_l.lightened(0.06), 0.0, -side * 0.08)
		_cyl(t, "metal", Vector3(side * (inner + 1.62), 4.20, -0.55), 0.82, 0.95, 2.50, 10, stone)
		_cyl(t, "dark", Vector3(side * (inner + 1.62), 5.52, -0.55), 0.98, 0.98, 0.22, 10, dark)
		_cyl(t, "ice", Vector3(side * (inner + 1.62), 5.94, -0.55), 0.08, 0.92, 0.88, 10, ice_l)
		_blob(t, "snow", Vector3(side * (inner + 1.62), 6.40, -0.55), Vector3(0.30, 0.10, 0.30), Color.WHITE, 8, 4)
	for i in 5:
		var a := PI * (0.16 + 0.68 * (float(i) + 0.5) / 5.0)
		var bx := cos(a) * (inner + 0.45)
		var by := open_h + 0.05 + sin(a) * 0.85
		_box(t, "ice", Vector3(bx, by, -0.05), Vector3(1.25, 0.72, 2.05), ice_l if i % 2 == 0 else ice, Basis(Vector3.BACK, a + PI * 0.5))
	_box(t, "metal", Vector3(0.0, open_h + 0.34, -0.15), Vector3(2.0 * (inner + 1.25), 0.68, 2.10), stone)
	_icicles(t, -inner * 0.86, inner * 0.86, open_h - 0.02, 0.45, 8, 0.55, ice_l, 66)
	_blob(t, "snow", Vector3(0.0, open_h + 0.82, -0.25), Vector3(2.20, 0.28, 0.92), Color(0.90, 0.94, 0.99))
	_box(t, "accent", Vector3(0.0, open_h + 0.38, 0.92), Vector3(0.56, 0.48, 0.06), Color(0.72, 0.90, 1.0))
	_box(t, "dark", Vector3(0.0, open_h + 0.38, 0.96), Vector3(0.22, 0.22, 0.05), stone)
	_door_panel(t, inner, 3.15, 0.26, Color(0.30, 0.40, 0.52), dark, "cool", true, "blast")
	_build_end_enclosure(t, half, open_h, "cool", "fortress", stone, dark)


## L6 Südroute: im Schneebecken halb begrabener Betonbunker mit Periskop, Radar und Fahne.
func _lm_basin_sally(t: Dictionary, half: float) -> void:
	var inner := half + 0.42
	var open_h := 3.75
	var concrete := Color(0.48, 0.54, 0.64)
	var concrete_l := Color(0.60, 0.65, 0.74)
	var dark := Color(0.22, 0.27, 0.37)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "metal", Vector3(side * (inner + 1.65), 1.05, -0.25), Vector3(2.55, 2.10, 2.90), concrete, Basis(Vector3.BACK, side * 0.12))
		_box(t, "metal", Vector3(side * (inner + 0.72), open_h * 0.5 + 0.05, -0.15), Vector3(1.15, open_h + 0.10, 2.20), concrete_l, Basis(Vector3.UP, side * 0.03))
		_box(t, "dark", Vector3(side * (inner + 0.74), 2.35, 0.98), Vector3(0.82, 0.24, 0.08), dark)
		_box(t, "accent", Vector3(side * (inner + 0.74), 2.35, 1.03), Vector3(0.64, 0.10, 0.04), Color.WHITE)
	_box(t, "metal", Vector3(0.0, open_h + 0.26, -0.10), Vector3(2.0 * (inner + 1.75), 0.52, 2.55), concrete_l)
	_box(t, "rock", Vector3(0.0, open_h + 0.86, -0.35), Vector3(2.0 * (inner + 1.20), 0.62, 1.85), concrete.darkened(0.08))
	_box(t, "metal", Vector3(0.0, 3.28, 0.26), Vector3(2.0 * (inner + 0.20), 0.34, 0.30), concrete_l)
	_blob(t, "snow", Vector3(0.0, open_h + 1.22, -0.20), Vector3(2.90, 0.42, 1.35), Color(0.90, 0.94, 0.99))
	_blob(t, "snow", Vector3(-(inner + 1.85), 0.42, 0.55), Vector3(1.55, 0.95, 1.25), Color(0.90, 0.94, 0.99))
	_blob(t, "snow", Vector3(inner + 1.95, 0.38, 0.50), Vector3(1.55, 0.92, 1.25), Color(0.90, 0.94, 0.99))
	_blob(t, "snow", Vector3(0.0, 0.12, 1.25), Vector3(2.20, 0.16, 0.55), Color(0.90, 0.94, 0.99))
	_cyl(t, "dark", Vector3(-(inner + 0.85), open_h + 1.25, -0.45), 0.10, 0.14, 0.90, 8, dark)
	_box(t, "metal", Vector3(-(inner + 0.85), open_h + 1.76, -0.45), Vector3(0.24, 0.18, 0.42), concrete_l)
	_cyl(t, "metal", Vector3(inner + 0.70, open_h + 1.45, -0.55), 0.03, 0.05, 1.90, 6, dark)
	_cyl(t, "metal", Vector3(inner + 0.70, open_h + 2.22, -0.55), 0.42, 0.10, 0.22, 10, concrete_l, Basis(Vector3.RIGHT, 0.52))
	_cyl(t, "metal", Vector3(inner + 1.42, open_h + 1.25, -0.50), 0.03, 0.05, 2.20, 6, concrete_l)
	_box(t, "accent", Vector3(inner + 1.68, open_h + 2.12, -0.50), Vector3(0.52, 0.36, 0.04), Color(0.78, 0.62, 1.0))
	_door_panel(t, inner, 2.95, 0.26, Color(0.36, 0.39, 0.50), dark, "accent", true, "sally")
	_build_end_enclosure(t, half, open_h, "accent", "tech", concrete_l, concrete)


# --- Geschlossene Hüllen und Türen -----------------------------------------------------

## Geschlossener Tunnelmund mit räumlicher Tiefe für Startportale. Die Öffnung ist
## exakt so breit/hoch wie das Portal (half + 0.42), damit alle Gegnergrößen passen.
## shell_style: "rock", "tech" oder "fortress".
func _tunnel_shell(t: Dictionary, half: float, height: float, accent_key: String, shell_style: String = "rock", col_a: Color = Color(0.36, 0.46, 0.60), col_b: Color = Color(0.27, 0.35, 0.47)) -> void:
	var hw := half + 0.42
	var tun_len := 4.6
	var mid_z := -tun_len * 0.5
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "void", Vector3(side * (hw + 0.05), height * 0.5 + 0.04, mid_z), Vector3(0.12, height + 0.12, tun_len), Color.WHITE)
		for k in 3:
			var lz := -0.9 - float(k) * 1.20
			_box(t, accent_key, Vector3(side * (hw - 0.02), height * 0.62, lz), Vector3(0.045, 0.10, 0.42), Color.WHITE)
	_box(t, "void", Vector3(0.0, height + 0.06, mid_z), Vector3(2.0 * hw + 0.26, 0.14, tun_len), Color.WHITE)
	_box(t, "void", Vector3(0.0, 0.016, mid_z), Vector3(2.0 * hw + 0.24, 0.04, tun_len), Color.WHITE)
	_box(t, "void", Vector3(0.0, height * 0.5 + 0.04, -tun_len - 0.06), Vector3(2.0 * hw + 0.36, height + 0.20, 0.18), Color.WHITE)
	var outer_half := hw + 1.35
	var outer_y := height + 1.25
	if shell_style == "rock":
		for side_v in [-1.0, 1.0]:
			var side := float(side_v)
			_box(t, "rock", Vector3(side * (hw + 0.74), outer_y * 0.5, mid_z - 0.15), Vector3(1.45, outer_y, tun_len + 1.30), col_b.darkened(0.06), Basis(Vector3.UP, side * 0.04))
			_box(t, "rock", Vector3(side * (hw + 1.15), outer_y * 0.62, mid_z - 0.55), Vector3(1.30, outer_y * 0.90, tun_len * 0.62), col_a.darkened(0.10), Basis(Vector3.UP, side * -0.08))
			_box(t, "rock", Vector3(side * (hw + 0.70), outer_y * 0.86, -tun_len + 0.35), Vector3(1.70, outer_y * 0.45, 1.90), col_a, Basis(Vector3.UP, side * 0.10))
			_blob(t, "snow", Vector3(side * (hw + 0.74), outer_y + 0.04, mid_z), Vector3(1.56, 0.31, tun_len * 0.50), Color(0.88, 0.93, 0.99))
		_box(t, "rock", Vector3(0.0, outer_y + 0.24, mid_z - 0.25), Vector3(2.0 * outer_half - 0.50, 0.85, tun_len + 0.95), col_a.lightened(0.05), Basis(Vector3.UP, 0.03))
		_box(t, "rock", Vector3(-0.35, outer_y + 0.92, mid_z - 0.55), Vector3(2.0 * outer_half - 1.80, 0.78, tun_len * 0.68), col_b.lightened(0.04), Basis(Vector3.UP, -0.05))
		_box(t, "rock", Vector3(0.0, outer_y * 0.5, -tun_len - 0.92), Vector3(2.0 * outer_half, outer_y, 1.55), col_b.darkened(0.04), Basis(Vector3.UP, 0.02))
		_box(t, "rock", Vector3(0.40, outer_y + 0.45, -tun_len - 1.05), Vector3(2.0 * outer_half - 0.70, outer_y * 0.50, 1.25), col_a, Basis(Vector3.UP, -0.06))
		_blob(t, "snow", Vector3(0.0, outer_y + 0.72, mid_z - 0.25), Vector3(outer_half * 0.95, 0.34, tun_len * 0.54), Color(0.88, 0.93, 0.99), 12, 5)
		_blob(t, "snow", Vector3(-0.20, outer_y + 1.32, mid_z - 0.55), Vector3(outer_half * 0.65, 0.26, tun_len * 0.36), Color(0.90, 0.94, 0.99))
	else:
		for side_v in [-1.0, 1.0]:
			var side := float(side_v)
			_box(t, "metal", Vector3(side * (hw + 0.72), outer_y * 0.5, mid_z - 0.10), Vector3(1.40, outer_y, tun_len + 0.90), col_b)
			_box(t, "dark", Vector3(side * (hw + 0.72), 0.36, mid_z - 0.10), Vector3(1.46, 0.72, tun_len + 0.96), col_b.darkened(0.25))
			_box(t, "dark", Vector3(side * (hw + 1.44), outer_y * 0.40, mid_z - 0.10), Vector3(0.10, 0.16, tun_len * 0.70), col_a.lightened(0.10))
			_box(t, "snow", Vector3(side * (hw + 0.72), outer_y + 0.06, mid_z - 0.10), Vector3(1.42, 0.16, tun_len + 0.84), Color(0.90, 0.94, 0.99))
		_box(t, "metal", Vector3(0.0, outer_y + 0.20, mid_z - 0.10), Vector3(2.0 * outer_half, 0.82, tun_len + 0.95), col_a.darkened(0.10))
		_box(t, "dark", Vector3(0.0, outer_y + 0.56, mid_z - 0.10), Vector3(2.0 * outer_half - 0.80, 0.22, tun_len * 0.64), col_b)
		_box(t, "snow", Vector3(0.0, outer_y + 0.68, mid_z - 0.10), Vector3(2.0 * outer_half - 0.30, 0.16, tun_len + 0.72), Color(0.90, 0.94, 0.99))
		_box(t, "metal", Vector3(0.0, outer_y * 0.5, -tun_len - 0.78), Vector3(2.0 * outer_half, outer_y, 1.20), col_b.darkened(0.08))
		_box(t, "dark", Vector3(-outer_half * 0.42, outer_y + 0.98, -tun_len + 0.25), Vector3(outer_half * 0.38, 0.80, tun_len * 0.55), col_b)
		_cyl(t, "metal", Vector3(outer_half * 0.46, outer_y + 0.92, -tun_len + 0.30), 0.20, 0.20, 1.20, 8, col_a)
		_cyl(t, "dark", Vector3(outer_half * 0.46, outer_y + 1.54, -tun_len + 0.30), 0.25, 0.25, 0.14, 8, col_b)


## Schließt den Bereich hinter einem Zielportal (Tür + Gebäude-/Felsmasse).
func _build_end_enclosure(t: Dictionary, half: float, height: float, accent_key: String, shell_style: String, col_a: Color, col_b: Color) -> void:
	var hw := half + 0.42
	var outer_half := hw + 1.35
	var outer_y := height + 1.20
	var z0 := 0.46
	var depth := 3.40
	if shell_style == "rock":
		for side_v in [-1.0, 1.0]:
			var side := float(side_v)
			_box(t, "rock", Vector3(side * (hw + 0.72), outer_y * 0.5, z0 + depth * 0.5), Vector3(1.45, outer_y, depth), col_b.darkened(0.06), Basis(Vector3.UP, side * 0.04))
			_box(t, "rock", Vector3(side * (hw + 0.92), outer_y * 0.40, z0 + depth * 0.55), Vector3(1.20, outer_y * 0.82, depth * 0.80), col_a.darkened(0.08), Basis(Vector3.UP, side * -0.07))
			_blob(t, "snow", Vector3(side * (hw + 0.72), outer_y + 0.05, z0 + depth * 0.5), Vector3(1.54, 0.30, depth * 0.50), Color(0.88, 0.93, 0.99))
		_box(t, "rock", Vector3(0.0, outer_y + 0.18, z0 + depth * 0.5), Vector3(2.0 * outer_half - 0.30, 0.80, depth + 0.20), col_a.lightened(0.04))
		_box(t, "rock", Vector3(0.25, outer_y + 0.82, z0 + depth * 0.42), Vector3(2.0 * outer_half - 1.60, 0.74, depth * 0.72), col_b.lightened(0.04))
		_blob(t, "snow", Vector3(0.0, outer_y + 0.66, z0 + depth * 0.5), Vector3(outer_half * 0.93, 0.32, depth * 0.50), Color(0.90, 0.94, 0.99), 12, 5)
	else:
		for side_v in [-1.0, 1.0]:
			var side := float(side_v)
			_box(t, "metal", Vector3(side * (hw + 0.70), outer_y * 0.5, z0 + depth * 0.5), Vector3(1.40, outer_y, depth), col_b)
			_box(t, "dark", Vector3(side * (hw + 0.70), 0.36, z0 + depth * 0.5), Vector3(1.46, 0.72, depth + 0.06), col_b.darkened(0.25))
			_box(t, "snow", Vector3(side * (hw + 0.70), outer_y + 0.06, z0 + depth * 0.5), Vector3(1.42, 0.16, depth + 0.04), Color(0.90, 0.94, 0.99))
		_box(t, "metal", Vector3(0.0, outer_y + 0.18, z0 + depth * 0.5), Vector3(2.0 * outer_half, 0.80, depth + 0.16), col_a.darkened(0.10))
		_box(t, "dark", Vector3(0.0, outer_y + 0.52, z0 + depth * 0.5), Vector3(2.0 * outer_half - 0.80, 0.22, depth * 0.66), col_b)
		_box(t, "snow", Vector3(0.0, outer_y + 0.66, z0 + depth * 0.5), Vector3(2.0 * outer_half - 0.30, 0.16, depth + 0.04), Color(0.90, 0.94, 0.99))
		_box(t, "metal", Vector3(0.0, outer_y * 0.5, z0 + depth - 0.15), Vector3(2.0 * outer_half, outer_y, 0.40), col_b.darkened(0.10))
		_box(t, "dark", Vector3(-outer_half * 0.42, outer_y + 0.92, z0 + depth * 0.48), Vector3(outer_half * 0.40, 0.74, depth * 0.55), col_b)
		_cyl(t, "metal", Vector3(outer_half * 0.46, outer_y + 0.92, z0 + depth * 0.52), 0.20, 0.20, 1.20, 8, col_a)
		_cyl(t, "dark", Vector3(outer_half * 0.46, outer_y + 1.54, z0 + depth * 0.52), 0.25, 0.25, 0.14, 8, col_b)
	# Schwellennahe Rückwand direkt hinter der Tür, schließt Restspalte.
	_box(t, "dark", Vector3(0.0, height * 0.5, z0 + 0.45), Vector3(2.0 * hw + 0.20, height + 0.20, 0.80), col_b.darkened(0.20))


## Metalltor im Portal (Endportale). Die sichtbare Front zeigt in -Z-Richtung.
func _door_panel(t: Dictionary, inner: float, door_h: float, z: float, base_col: Color, frame_col: Color, accent_key: String, hazard: bool, door_style: String) -> void:
	var w := 2.0 * (inner + 0.06)
	var y0 := 0.12
	var center_y := y0 + door_h * 0.5
	var face_z := z - 0.095
	_box(t, "dark", Vector3(0.0, center_y, z + 0.12), Vector3(w + 0.34, door_h + 0.24, 0.20), frame_col)
	_box(t, "metal", Vector3(0.0, center_y, z), Vector3(w, door_h, 0.16), base_col)
	_box(t, "dark", Vector3(0.0, 0.09, z - 0.12), Vector3(w + 0.20, 0.18, 0.30), Color(0.16, 0.19, 0.24))
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "metal", Vector3(side * (inner - 0.02), center_y, face_z), Vector3(0.14, door_h, 0.05), frame_col.lightened(0.08))
		_box(t, "metal", Vector3(side * (inner - 0.55), center_y + door_h * 0.38, face_z + 0.01), Vector3(0.13, 0.24, 0.05), frame_col.lightened(0.18))
	var ribs := 5
	match door_style:
		"hatch":
			ribs = 3
		"shutter":
			ribs = 4
		"double":
			ribs = 4
		"blast":
			ribs = 2
		"sally":
			ribs = 3
	for i in ribs:
		var ry := y0 + door_h * (float(i) + 0.5) / float(ribs)
		_box(t, "dark", Vector3(0.0, ry, face_z), Vector3(w * 0.95, 0.06, 0.045), frame_col.lightened(0.10))
	match door_style:
		"double":
			_box(t, "dark", Vector3(0.0, center_y, face_z - 0.02), Vector3(0.09, door_h * 0.98, 0.05), frame_col.darkened(0.15))
			for side_v in [-1.0, 1.0]:
				var side := float(side_v)
				_box(t, "dark", Vector3(side * 0.34, center_y - door_h * 0.05, face_z - 0.03), Vector3(0.08, 0.42, 0.06), Color(0.12, 0.15, 0.19))
		"roller":
			for side_v in [-1.0, 1.0]:
				var side := float(side_v)
				_box(t, "metal", Vector3(side * (inner - 0.10), center_y, face_z - 0.02), Vector3(0.12, door_h * 0.98, 0.06), frame_col)
			_box(t, "dark", Vector3(0.0, y0 + 0.14, face_z - 0.02), Vector3(w * 0.92, 0.24, 0.06), frame_col.darkened(0.1))
		"shutter":
			_box(t, "dark", Vector3(0.0, y0 + 0.12, face_z - 0.02), Vector3(w * 0.94, 0.22, 0.06), frame_col.darkened(0.12))
			for side_v in [-1.0, 1.0]:
				var side := float(side_v)
				_box(t, "dark", Vector3(side * (w * 0.5 - 0.16), y0 + 0.32, face_z - 0.015), Vector3(0.14, 0.34, 0.06), Color(0.16, 0.18, 0.22))
		"blast":
			for side_v in [-1.0, 1.0]:
				var side := float(side_v)
				_box(t, "dark", Vector3(side * inner * 0.42, center_y, face_z - 0.02), Vector3(0.15, door_h * 0.92, 0.06), frame_col.lightened(0.12), Basis(Vector3.BACK, side * 0.62))
				for k in 3:
					_sphere(t, "metal", Vector3(side * inner * 0.72, y0 + 0.28 + float(k) * door_h * 0.30, face_z - 0.03), 0.055, Color(0.62, 0.68, 0.76), 6, 4)
			_box(t, "dark", Vector3(0.0, center_y, face_z - 0.02), Vector3(0.20, door_h * 0.98, 0.07), frame_col)
		"sally":
			_box(t, "dark", Vector3(0.0, y0 + door_h * 0.46, face_z - 0.02), Vector3(w * 0.56, 0.10, 0.05), Color(0.08, 0.10, 0.13))
			_box(t, accent_key, Vector3(0.0, y0 + door_h * 0.46, face_z - 0.05), Vector3(w * 0.48, 0.045, 0.035), Color.WHITE)
		"porthole":
			_cyl(t, "dark", Vector3(0.0, y0 + door_h * 0.62, face_z - 0.02), 0.22, 0.22, 0.07, 12, frame_col.darkened(0.1), Basis(Vector3.RIGHT, PI * 0.5))
			_cyl(t, accent_key, Vector3(0.0, y0 + door_h * 0.62, face_z - 0.055), 0.16, 0.16, 0.045, 12, Color.WHITE, Basis(Vector3.RIGHT, PI * 0.5))
		"hatch":
			_cyl(t, "dark", Vector3(0.0, y0 + door_h * 0.60, face_z - 0.02), 0.16, 0.16, 0.07, 10, frame_col.darkened(0.12), Basis(Vector3.RIGHT, PI * 0.5))
			_sphere(t, accent_key, Vector3(0.0, y0 + door_h * 0.60, face_z - 0.06), 0.085, Color.WHITE, 7, 4)
	_box(t, accent_key, Vector3(0.0, y0 + door_h * 0.80, face_z - 0.02), Vector3(w * 0.78, 0.07, 0.045), Color.WHITE)
	_box(t, "dark", Vector3(0.0, y0 + door_h * 0.56, face_z - 0.02), Vector3(0.20, 0.20, 0.055), Color(0.12, 0.15, 0.19))
	_box(t, accent_key, Vector3(0.0, y0 + door_h * 0.56, face_z - 0.05), Vector3(0.08, 0.08, 0.03), Color.WHITE)
	if hazard:
		var blocks := 9
		for k in blocks:
			var bx := (float(k) + 0.5) / float(blocks) * w * 0.9 - w * 0.45
			var hcol := Color(1.0, 0.74, 0.22) if k % 2 == 0 else Color(0.14, 0.15, 0.18)
			_box(t, "metal", Vector3(bx, y0 + 0.22, face_z - 0.025), Vector3(w * 0.9 / float(blocks), 0.16, 0.05), hcol)
