class_name RouteTerminals
extends Node3D
## Themenbezogene Start- und Endportale je Route. Jede Route hat einen eigenen
## Start- (Höhle, Tunnel, Werktstor, Festungstor, Schützengraben ...) und einen
## eigenen Endtyp (Bunker, Schleuse, Rolltor, Festungstor ...). Die Portale stehen
## exakt auf dem ersten/letzten Wegpunkt, sind entlang der ersten/letzten
## Fahrtrichtung ausgerichtet und öffnen sich zur Fahrbahn hin; die Fahrbahn-
## Anschlussstücke reichen in die Portale hinein.

const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")

const ROCK_KINDS := {
	"canyon_tunnel": {
		"open_h": 3.15, "pillar_w": 1.55, "pillar_depth": 1.85, "ice": 0.30,
		"rock_a": Color(0.45, 0.44, 0.44), "rock_b": Color(0.60, 0.57, 0.53), "accent_key": "warn", "lanterns": true,
	},
	"canyon_bunker": {
		"open_h": 3.05, "pillar_w": 1.5, "pillar_depth": 1.8, "ice": 0.25,
		"rock_a": Color(0.43, 0.42, 0.43), "rock_b": Color(0.58, 0.55, 0.52), "accent_key": "warn",
		"door": true, "door_h": 2.65, "door_style": "blast", "hazard": true, "door_col": Color(0.36, 0.42, 0.48), "lanterns": true,
	},
	"ice_crevice": {
		"open_h": 2.75, "pillar_w": 1.05, "pillar_depth": 1.55, "ice": 0.88,
		"rock_a": Color(0.30, 0.42, 0.55), "rock_b": Color(0.46, 0.58, 0.70), "accent_key": "cool",
	},
	"ice_arch": {
		"open_h": 3.5, "pillar_w": 1.38, "pillar_depth": 1.65, "ice": 1.0,
		"rock_a": Color(0.28, 0.44, 0.62), "rock_b": Color(0.48, 0.68, 0.84), "accent_key": "cool",
	},
	"lake_base_gate": {
		"open_h": 3.35, "pillar_w": 1.32, "pillar_depth": 1.65, "ice": 0.92,
		"rock_a": Color(0.28, 0.44, 0.62), "rock_b": Color(0.46, 0.66, 0.82), "accent_key": "cool",
		"door": true, "door_h": 2.8, "door_style": "porthole", "door_col": Color(0.32, 0.45, 0.58), "hazard": false,
	},
	"ridge_pass_arch": {
		"open_h": 3.35, "pillar_w": 1.45, "pillar_depth": 1.75, "ice": 0.32,
		"rock_a": Color(0.42, 0.43, 0.47), "rock_b": Color(0.58, 0.57, 0.56), "accent_key": "warn", "banners": true, "lanterns": true,
	},
	"ice_cave": {
		"open_h": 3.65, "pillar_w": 1.38, "pillar_depth": 1.75, "ice": 1.0,
		"rock_a": Color(0.25, 0.40, 0.58), "rock_b": Color(0.42, 0.62, 0.80), "accent_key": "cool",
	},
	"rock_tunnel": {
		"open_h": 2.85, "pillar_w": 1.28, "pillar_depth": 1.65, "ice": 0.16,
		"rock_a": Color(0.30, 0.27, 0.33), "rock_b": Color(0.44, 0.40, 0.48), "accent_key": "warn", "lanterns": true,
	},
	"ridge_north_door": {
		"open_h": 3.25, "pillar_w": 1.32, "pillar_depth": 1.65, "ice": 0.78,
		"rock_a": Color(0.28, 0.40, 0.55), "rock_b": Color(0.44, 0.58, 0.72), "accent_key": "cool",
		"door": true, "door_h": 2.62, "door_style": "roller", "door_col": Color(0.33, 0.43, 0.54), "hazard": true,
	},
	"ridge_south_sally": {
		"open_h": 2.95, "pillar_w": 1.28, "pillar_depth": 1.65, "ice": 0.22,
		"rock_a": Color(0.30, 0.27, 0.35), "rock_b": Color(0.44, 0.40, 0.50), "accent_key": "accent",
		"door": true, "door_h": 2.45, "door_style": "sally", "door_col": Color(0.33, 0.36, 0.44), "hazard": true,
	},
	"glacier_cave": {
		"open_h": 4.25, "pillar_w": 1.75, "pillar_depth": 2.05, "ice": 1.0,
		"rock_a": Color(0.22, 0.37, 0.55), "rock_b": Color(0.40, 0.62, 0.82), "accent_key": "cool", "tall": true,
	},
	"glacier_sally": {
		"open_h": 3.45, "pillar_w": 1.42, "pillar_depth": 1.75, "ice": 0.90,
		"rock_a": Color(0.24, 0.38, 0.56), "rock_b": Color(0.42, 0.62, 0.80), "accent_key": "cool",
		"door": true, "door_h": 2.82, "door_style": "blast", "door_col": Color(0.30, 0.39, 0.50), "hazard": true,
	},
}

const TECH_KINDS := {
	"lake_station_gate": {
		"pillar_style": "concrete", "pillar_w": 0.90, "pillar_h": 3.15, "pillar_depth": 1.05, "lintel_h": 0.50,
		"roof": "flat", "antenna": true, "hazard": false, "accent_key": "warn",
		"base_col": Color(0.46, 0.53, 0.61), "trim_col": Color(0.24, 0.31, 0.40),
	},
	"south_outpost_gate": {
		"pillar_style": "concrete", "pillar_w": 0.88, "pillar_h": 3.05, "pillar_depth": 1.05, "lintel_h": 0.48,
		"roof": "flat", "antenna": true, "flags": true, "accent_key": "accent",
		"door": true, "door_h": 2.52, "door_style": "hatch", "door_col": Color(0.35, 0.43, 0.55), "hazard": false,
		"base_col": Color(0.44, 0.51, 0.60), "trim_col": Color(0.23, 0.30, 0.40),
	},
	"factory_gate": {
		"pillar_style": "metal", "pillar_w": 0.95, "pillar_h": 3.85, "pillar_depth": 1.25, "lintel_h": 0.78,
		"roof": "industrial", "pipes": true, "hazard": true, "accent_key": "accent",
		"base_col": Color(0.42, 0.49, 0.58), "trim_col": Color(0.22, 0.28, 0.36),
	},
	"factory_main_gate": {
		"pillar_style": "metal", "pillar_w": 0.98, "pillar_h": 3.9, "pillar_depth": 1.3, "lintel_h": 0.86,
		"roof": "industrial", "pipes": true, "hazard": true, "accent_key": "accent",
		"door": true, "door_h": 3.28, "door_style": "double", "door_col": Color(0.36, 0.43, 0.52),
		"base_col": Color(0.42, 0.49, 0.58), "trim_col": Color(0.22, 0.28, 0.36),
	},
	"service_tunnel": {
		"pillar_style": "metal", "pillar_w": 0.72, "pillar_h": 2.92, "pillar_depth": 1.12, "lintel_h": 0.50,
		"roof": "pipes", "pipes": true, "hazard": false, "accent_key": "accent",
		"base_col": Color(0.36, 0.46, 0.48), "trim_col": Color(0.19, 0.27, 0.29),
	},
	"loading_dock": {
		"pillar_style": "metal", "pillar_w": 0.76, "pillar_h": 3.05, "pillar_depth": 1.15, "lintel_h": 0.54,
		"roof": "canopy", "pipes": true, "hazard": true, "accent_key": "accent",
		"door": true, "door_h": 2.55, "door_style": "roller", "door_col": Color(0.34, 0.43, 0.47),
		"base_col": Color(0.36, 0.46, 0.48), "trim_col": Color(0.19, 0.27, 0.29),
	},
	"container_gate": {
		"pillar_style": "container", "pillar_w": 1.05, "pillar_h": 3.15, "pillar_depth": 1.65, "lintel_h": 0.55,
		"roof": "flat", "hazard": true, "accent_key": "accent",
		"container_cols": [Color(0.66, 0.36, 0.24), Color(0.28, 0.46, 0.62)],
		"base_col": Color(0.46, 0.42, 0.40), "trim_col": Color(0.24, 0.22, 0.24),
	},
	"cargo_shutter": {
		"pillar_style": "container", "pillar_w": 1.05, "pillar_h": 3.05, "pillar_depth": 1.6, "lintel_h": 0.52,
		"roof": "canopy", "hazard": true, "accent_key": "accent",
		"container_cols": [Color(0.28, 0.46, 0.62), Color(0.66, 0.36, 0.24)],
		"door": true, "door_h": 2.55, "door_style": "shutter", "door_col": Color(0.44, 0.36, 0.32),
		"base_col": Color(0.46, 0.42, 0.40), "trim_col": Color(0.24, 0.22, 0.24),
	},
	"fortress_gate": {
		"pillar_style": "fortress", "pillar_w": 1.5, "pillar_h": 4.45, "pillar_depth": 2.2, "lintel_h": 1.0,
		"roof": "fortress", "hazard": true, "accent_key": "accent",
		"base_col": Color(0.40, 0.47, 0.57), "trim_col": Color(0.20, 0.26, 0.35),
	},
	"fortress_blast_gate": {
		"pillar_style": "fortress", "pillar_w": 1.52, "pillar_h": 4.45, "pillar_depth": 2.2, "lintel_h": 1.0,
		"roof": "fortress", "hazard": true, "accent_key": "accent",
		"door": true, "door_h": 3.42, "door_style": "blast", "door_col": Color(0.33, 0.40, 0.50),
		"base_col": Color(0.40, 0.47, 0.57), "trim_col": Color(0.20, 0.26, 0.35),
	},
	"snow_trench": {
		"pillar_style": "concrete", "pillar_w": 0.90, "pillar_h": 2.95, "pillar_depth": 1.08, "lintel_h": 0.46,
		"roof": "trench", "snow_walls": true, "accent_key": "accent",
		"base_col": Color(0.47, 0.53, 0.63), "trim_col": Color(0.23, 0.29, 0.39),
	},
	"basin_sally": {
		"pillar_style": "concrete", "pillar_w": 0.90, "pillar_h": 3.0, "pillar_depth": 1.08, "lintel_h": 0.48,
		"roof": "flat", "snow_walls": true, "flags": true, "accent_key": "accent",
		"door": true, "door_h": 2.46, "door_style": "sally", "door_col": Color(0.35, 0.38, 0.50), "hazard": true,
		"base_col": Color(0.45, 0.51, 0.61), "trim_col": Color(0.23, 0.29, 0.40),
	},
	"north_service_hatch": {
		"pillar_style": "metal", "pillar_w": 0.72, "pillar_h": 2.84, "pillar_depth": 1.0, "lintel_h": 0.45,
		"roof": "flat", "antenna": true, "hazard": false, "accent_key": "accent",
		"door": true, "door_h": 2.36, "door_style": "hatch", "door_col": Color(0.34, 0.44, 0.52),
		"base_col": Color(0.36, 0.46, 0.53), "trim_col": Color(0.20, 0.27, 0.34),
	},
}


func build(world: HothWorld) -> void:
	# Stil- und Portaldaten kommen direkt aus der Leveldefinition, damit der Aufbau
	# auch beim ersten Weltstart (über HothWorld._ready) schon vollständig ist.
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
	var half := float(style.get("half_width", 0.86))
	var tools := _new_tools(color)
	if ROCK_KINDS.has(kind):
		_build_rock(tools, half, ROCK_KINDS[kind], is_start)
	elif TECH_KINDS.has(kind):
		_build_tech(tools, half, TECH_KINDS[kind], is_start)
	else:
		# Fallback: schlichter Felsbogen.
		_build_rock(tools, half, ROCK_KINDS["canyon_tunnel"], is_start)
	_flush(node, tools)


# --- Werkzeuge und Materialien ---------------------------------------------------------

func _new_tools(route_color: Color) -> Dictionary:
	var rock := SurfaceLibrary.create("rock", {
		"use_vertex_color": true, "vertex_color_srgb": false, "world_space": false,
		"snow_amount": 0.85, "frost": 0.40, "strata": 0.24, "panel_scale": 0.0, "detail_scale": 0.8,
	})
	var metal := SurfaceLibrary.create("base_metal", {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": false,
		"panel_scale": 0.45, "panel_strength": 0.75, "snow_amount": 0.68, "frost": 0.36,
		"metallic_base": 0.32, "roughness_base": 0.56, "ground_grime": 0.42, "grime_height": 0.5,
	})
	var dark := SurfaceLibrary.create("base_metal", {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": false,
		"panel_scale": 0.30, "snow_amount": 0.42, "frost": 0.28, "metallic_base": 0.45, "roughness_base": 0.5,
	})
	var snow := SurfaceLibrary.colored("snow", Color(0.86, 0.92, 0.985), {"self_light": 0.04})
	var ice := SurfaceLibrary.create("base_metal", {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": false,
		"panel_scale": 0.0, "snow_amount": 0.25, "frost": 0.55, "metallic_base": 0.12,
		"roughness_base": 0.22, "bump_height": 0.004,
	})
	var void_mat := StandardMaterial3D.new()
	void_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	void_mat.albedo_color = Color(0.014, 0.020, 0.032)
	void_mat.disable_receive_shadows = true
	var mats := {
		"rock": rock, "metal": metal, "dark": dark, "snow": snow, "ice": ice, "void": void_mat,
		"accent": _glow_material(route_color),
		"warn": _glow_material(Color(1.0, 0.64, 0.24)),
		"cool": _glow_material(Color(0.42, 0.86, 1.0)),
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
	mat.emission_energy_multiplier = 2.3
	mat.disable_receive_shadows = true
	return mat


func _flush(node: Node3D, tools: Dictionary) -> void:
	var order := ["rock", "metal", "dark", "snow", "ice", "void", "accent", "warn", "cool"]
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
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if key in ["void", "accent", "warn", "cool"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		node.add_child(mi)


func _box(t: Dictionary, key: String, center: Vector3, size: Vector3, color: Color, basis: Basis = Basis.IDENTITY) -> void:
	HothGeometry.add_box_basis(t["st"][key], center, size, color, basis)
	t["n"][key] = int((t["n"] as Dictionary).get(key, 0)) + 1


func _cyl(t: Dictionary, key: String, center: Vector3, r_top: float, r_bot: float, height: float, sides: int, color: Color, basis: Basis = Basis.IDENTITY) -> void:
	HothGeometry.add_cyl(t["st"][key], center, r_top, r_bot, height, sides, color, basis)
	t["n"][key] = int((t["n"] as Dictionary).get(key, 0)) + 1


func _sphere(t: Dictionary, key: String, center: Vector3, radius: float, color: Color, segments: int = 8, rings: int = 5, basis: Basis = Basis.IDENTITY, squash: Vector3 = Vector3.ONE) -> void:
	HothGeometry.add_sphere(t["st"][key], center, radius, color, segments, rings, basis, squash)
	t["n"][key] = int((t["n"] as Dictionary).get(key, 0)) + 1


# --- Fels-/Eisportale -------------------------------------------------------------------

func _build_rock(t: Dictionary, half: float, p: Dictionary, is_start: bool) -> void:
	var open_h := float(p.get("open_h", 3.0))
	var pw := float(p.get("pillar_w", 1.45))
	var pd := float(p.get("pillar_depth", 1.7))
	var ice_amt := float(p.get("ice", 0.3))
	var rock_a: Color = p.get("rock_a", Color(0.44, 0.46, 0.50))
	var rock_b: Color = p.get("rock_b", Color(0.58, 0.58, 0.58))
	var accent_key := str(p.get("accent_key", "accent"))
	var ice_col := Color(0.72, 0.90, 0.99) if ice_amt < 0.6 else Color(0.56, 0.84, 0.98)
	var inner := half + 0.40
	var px := inner + pw * 0.5
	var tall := bool(p.get("tall", false))
	var ph := 3.25 if not tall else 4.05
	var face := 1.0 if is_start else -1.0

	for side in [-1.0, 1.0]:
		# Drei gestapelte Felsblöcke je Seite, leicht versetzt und gedreht.
		var fracs := [0.34, 0.36, 0.30]
		var acc := 0.0
		for layer in 3:
			var lh: float = ph * float(fracs[layer])
			var lw := pw * (1.12 - 0.11 * float(layer))
			var ld := pd * (1.08 - 0.10 * float(layer))
			var jitter_x := (0.06 if side > 0.0 else -0.06) * float(layer)
			var jitter_z := (0.05 * float(layer)) * (1.0 if layer % 2 == 0 else -1.0)
			var col := rock_a if layer != 1 else rock_b
			if layer == 2:
				col = rock_a.lightened(0.08) if ice_amt < 0.8 else rock_b.lightened(0.06)
			var basis := Basis(Vector3.UP, (0.10 if side > 0.0 else -0.10) * float(layer + 1))
			if ice_amt >= 0.8 and layer >= 1:
				# Eisportale: obere Blöcke als große Eisquadern.
				_box(t, "ice", Vector3(side * (px + jitter_x), acc + lh * 0.5, jitter_z), Vector3(lw * 0.94, lh * 1.02, ld * 0.92), ice_col.lightened(0.05 * float(layer)), basis)
			else:
				_box(t, "rock", Vector3(side * (px + jitter_x), acc + lh * 0.5, jitter_z), Vector3(lw, lh * 1.04, ld), col, basis)
			acc += lh
		# Seitlicher Stützfels / Flanke.
		_box(t, "rock", Vector3(side * (px + pw * 0.72), 0.82, -pd * 0.42), Vector3(pw * 0.82, 1.62, pd * 0.72), rock_a.darkened(0.08), Basis(Vector3.UP, side * 0.16))
		# Schneehaube auf dem Pfeiler.
		_sphere(t, "snow", Vector3(side * px, ph + 0.06, 0.0), pw * 0.50, Color(0.90, 0.94, 0.99), 9, 5, Basis.IDENTITY, Vector3(1.0, 0.24, 0.92))
		# Eiszacken auf dem Pfeiler.
		var shard_h := 1.55 if tall else 1.15
		_cyl(t, "ice", Vector3(side * (px - 0.28), ph + shard_h * 0.5, -0.10), 0.025, 0.20, shard_h, 5, ice_col, Basis(Vector3.BACK, -side * 0.12))
		_cyl(t, "ice", Vector3(side * (px + 0.32), ph + shard_h * 0.34, 0.16), 0.02, 0.15, shard_h * 0.68, 5, ice_col.lightened(0.08), Basis(Vector3.BACK, -side * 0.22))
		# Leuchtkristall / Laterne an der Innenflanke.
		if bool(p.get("lanterns", false)):
			_box(t, "dark", Vector3(side * (inner + 0.14), 1.72, face * (pd * 0.5 + 0.04)), Vector3(0.16, 0.28, 0.16), Color(0.20, 0.24, 0.30), Basis.IDENTITY)
			_sphere(t, accent_key, Vector3(side * (inner + 0.14), 1.92, face * (pd * 0.5 + 0.08)), 0.105, Color.WHITE, 8, 5)
		# Glow-Kristall am Torfuß.
		_sphere(t, accent_key, Vector3(side * (inner + 0.16), 0.72, face * (pd * 0.5 + 0.02)), 0.095, Color.WHITE, 7, 4)
		# Eissäule direkt an der Öffnung (nur bei starken Eisvarianten).
		if ice_amt >= 0.8:
			var col_h := ph * 0.94
			_cyl(t, "ice", Vector3(side * (inner + 0.24), 0.10 + col_h * 0.5, pd * 0.36), 0.13, 0.24, col_h, 6, ice_col, Basis(Vector3.BACK, side * 0.05))

	# Sturz: drei schwere Blöcke + Scheitelstein.
	var lh_total := 0.78 if not tall else 0.95
	var lintel_y := ph + lh_total * 0.5
	var total_w := 2.0 * (px + pw * 0.5) + 0.5
	var cols := [-0.32, 0.0, 0.32]
	for i in cols.size():
		var cx := float(cols[i]) * total_w
		var bw := total_w * 0.40
		var bh := lh_total * (0.92 if i != 1 else 1.05)
		var bz := 0.06 * float(i - 1)
		var key := "ice" if (ice_amt >= 0.8 and i == 1) else "rock"
		var col := rock_b if i != 1 else rock_a.lightened(0.06)
		if key == "ice":
			col = ice_col
		_box(t, key, Vector3(cx, ph + bh * 0.5, bz), Vector3(bw, bh, pd * 0.92), col, Basis(Vector3.UP, float(i - 1) * 0.05))
	# Scheitelblock + Schneehaube auf dem Sturz.
	_box(t, "rock", Vector3(0.0, ph + lh_total + 0.16, 0.0), Vector3(total_w * 0.42, 0.34, pd * 0.74), rock_b.lightened(0.05))
	_box(t, "snow", Vector3(0.0, ph + lh_total + 0.37, 0.0), Vector3(total_w * 0.66, 0.15, pd * 0.72), Color(0.90, 0.94, 0.99))
	for side in [-1.0, 1.0]:
		_sphere(t, "snow", Vector3(side * total_w * 0.34, ph + lh_total + 0.08, 0.0), pw * 0.42, Color(0.90, 0.94, 0.99), 8, 4, Basis.IDENTITY, Vector3(1.0, 0.22, 0.9))
	# Eiszacken auf dem Sturz.
	var spike_n := 4 if tall else 3
	for i in spike_n:
		var sx := (float(i) / float(maxi(1, spike_n - 1)) - 0.5) * total_w * 0.62
		var sh := (1.35 if tall else 0.95) * (0.75 + 0.35 * float((i * 3) % 2))
		_cyl(t, "ice", Vector3(sx, ph + lh_total + 0.45 + sh * 0.5, -0.08 * float(i % 2)), 0.02, 0.17, sh, 5, ice_col.lightened(0.06), Basis(Vector3.BACK, 0.10 * float(i - 1)))
	# Banner / Fahnen an Felsentoren (Gratpass).
	if bool(p.get("banners", false)):
		for side in [-1.0, 1.0]:
			var bx: float = side * total_w * 0.30
			_cyl(t, "metal", Vector3(bx, ph + lh_total + 0.95, face * (pd * 0.5 + 0.02)), 0.03, 0.04, 1.9, 6, Color(0.46, 0.52, 0.60))
			_box(t, accent_key, Vector3(bx + side * 0.20, ph + lh_total + 1.42, face * (pd * 0.5 + 0.06)), Vector3(0.38, 0.50, 0.03), Color(0.98, 0.66, 0.30))
			_sphere(t, "warn", Vector3(bx, ph + lh_total + 1.94, face * (pd * 0.5 + 0.02)), 0.075, Color.WHITE, 7, 4)

	if is_start:
		_tunnel_shell(t, half, ph, accent_key)
	else:
		var door_h := float(p.get("door_h", 2.6))
		door_h = minf(door_h, ph - 0.20)
		var door_col: Color = p.get("door_col", Color(0.36, 0.42, 0.48))
		_door_panel(t, inner, door_h, 0.42, door_col, rock_a.darkened(0.35), accent_key, bool(p.get("hazard", false)), str(p.get("door_style", "blast")))


# --- Technische / Festungsportale -------------------------------------------------------

func _build_tech(t: Dictionary, half: float, p: Dictionary, is_start: bool) -> void:
	var style := str(p.get("pillar_style", "metal"))
	var pw := float(p.get("pillar_w", 0.85))
	var ph := float(p.get("pillar_h", 3.5))
	var pd := float(p.get("pillar_depth", 1.15))
	var lh := float(p.get("lintel_h", 0.55))
	var base_col: Color = p.get("base_col", Color(0.42, 0.49, 0.58))
	var trim_col: Color = p.get("trim_col", Color(0.22, 0.28, 0.36))
	var accent_key := str(p.get("accent_key", "accent"))
	var hazard := bool(p.get("hazard", false))
	var inner := half + 0.42
	var px := inner + pw * 0.5
	var face := 1.0 if is_start else -1.0
	var roof := str(p.get("roof", "flat"))

	for side in [-1.0, 1.0]:
		match style:
			"container":
				var cols: Array = p.get("container_cols", [Color(0.66, 0.36, 0.24), Color(0.28, 0.46, 0.62)])
				var ch := ph * 0.50
				for stack in 2:
					var ccol: Color = cols[(stack + (0 if side > 0.0 else 1)) % cols.size()]
					var cx: float = side * px
					var cy := 0.12 + ch * (float(stack) + 0.5)
					_box(t, "metal", Vector3(cx, cy, 0.0), Vector3(pw * 1.08, ch * 0.94, pd * 1.25), ccol, Basis(Vector3.UP, (0.05 if side > 0.0 else -0.05) * float(stack)))
					# Container-Rippen und Ecken.
					for rib in 3:
						var rz := (float(rib) - 1.0) * pd * 0.34
						_box(t, "dark", Vector3(cx, cy, face * (pd * 0.625 + 0.01)), Vector3(pw * 0.86, ch * 0.72, 0.05), ccol.darkened(0.28))
						_box(t, "dark", Vector3(cx, cy + ch * 0.42, rz), Vector3(pw * 1.10, 0.09, 0.10), ccol.darkened(0.40))
					_box(t, "snow", Vector3(cx, cy + ch * 0.50, 0.0), Vector3(pw * 1.12, 0.13, pd * 1.28), Color(0.90, 0.94, 0.98))
				# Zusatzcontainer schräg dahinter.
				_box(t, "metal", Vector3(side * (px + pw * 0.55), ch * 0.62, -pd * 0.75), Vector3(pw * 0.95, ch * 0.95, pd * 1.0), cols[0].darkened(0.10), Basis(Vector3.UP, side * 0.22))
				_box(t, "snow", Vector3(side * (px + pw * 0.55), ch * 1.12, -pd * 0.75), Vector3(pw * 0.98, 0.12, pd * 1.0), Color(0.88, 0.92, 0.97), Basis(Vector3.UP, side * 0.22))
			"fortress":
				# Massige gestufte Festungspfeiler mit Zinnen und Leuchtband.
				_box(t, "metal", Vector3(side * px, 0.35, 0.0), Vector3(pw * 1.12, 0.70, pd * 1.08), trim_col)
				_box(t, "metal", Vector3(side * px, 0.70 + (ph - 0.70) * 0.5, 0.0), Vector3(pw, ph - 0.70, pd), base_col)
				_box(t, "dark", Vector3(side * px, ph * 0.64, face * (pd * 0.5 + 0.015)), Vector3(pw * 0.72, 0.16, 0.06), trim_col)
				_box(t, accent_key, Vector3(side * px, ph * 0.74, face * (pd * 0.5 + 0.05)), Vector3(pw * 0.64, 0.07, 0.045), Color.WHITE)
				_box(t, "metal", Vector3(side * px, ph * 0.84, face * (pd * 0.5 + 0.015)), Vector3(pw * 0.72, 0.12, 0.06), trim_col)
				# Schulterturm dahinter + Zinnen.
				_box(t, "metal", Vector3(side * (px + pw * 0.35), 0.70 + (ph * 0.62) * 0.5, -pd * 0.42), Vector3(pw * 0.78, ph * 0.62, pd * 0.72), base_col.darkened(0.06))
				for m in 2:
					_box(t, "metal", Vector3(side * (px + pw * (0.12 + 0.44 * float(m))), ph * 1.04 + 0.18, -pd * 0.42), Vector3(pw * 0.28, 0.42, pd * 0.68), base_col.lightened(0.05))
				_sphere(t, "snow", Vector3(side * px, ph + 0.05, 0.0), pw * 0.52, Color(0.90, 0.94, 0.99), 9, 5, Basis.IDENTITY, Vector3(1.0, 0.22, 0.92))
				_sphere(t, "snow", Vector3(side * (px + pw * 0.35), ph * 0.62 + 0.72, -pd * 0.42), pw * 0.44, Color(0.88, 0.92, 0.98), 8, 4, Basis.IDENTITY, Vector3(1.0, 0.22, 0.9))
			"concrete":
				_box(t, "metal", Vector3(side * px, 0.28, 0.0), Vector3(pw * 1.10, 0.56, pd * 1.10), trim_col)
				_box(t, "metal", Vector3(side * px, 0.56 + (ph - 0.56) * 0.5, 0.0), Vector3(pw, ph - 0.56, pd), base_col)
				# Betonfugen + kleines Fensterband mit Leuchte.
				for seam in 2:
					_box(t, "dark", Vector3(side * px, 0.95 + float(seam) * 0.95, face * (pd * 0.5 + 0.012)), Vector3(pw * 0.92, 0.05, 0.035), trim_col)
				_box(t, "dark", Vector3(side * px, ph * 0.66, face * (pd * 0.5 + 0.015)), Vector3(pw * 0.56, 0.34, 0.06), Color(0.14, 0.20, 0.27))
				_box(t, accent_key, Vector3(side * px, ph * 0.66, face * (pd * 0.5 + 0.052)), Vector3(pw * 0.42, 0.10, 0.04), Color.WHITE)
				_sphere(t, "snow", Vector3(side * px, ph + 0.06, 0.0), pw * 0.54, Color(0.90, 0.94, 0.99), 9, 5, Basis.IDENTITY, Vector3(1.0, 0.24, 0.92))
			_:
				# Stahlpfeiler mit dunklem Sockel, Platten und Schneehaube.
				_box(t, "dark", Vector3(side * px, 0.22, 0.0), Vector3(pw * 1.10, 0.44, pd * 1.08), trim_col)
				_box(t, "metal", Vector3(side * px, 0.44 + (ph - 0.44) * 0.5, 0.0), Vector3(pw, ph - 0.44, pd), base_col)
				_box(t, "dark", Vector3(side * px, ph * 0.52, face * (pd * 0.5 + 0.015)), Vector3(pw * 0.76, 0.07, 0.05), trim_col)
				_box(t, "dark", Vector3(side * (px + pw * 0.30 * side), 0.44 + (ph - 0.44) * 0.5, face * (pd * 0.5 + 0.015)), Vector3(pw * 0.12, ph * 0.78, 0.05), trim_col)
				_box(t, accent_key, Vector3(side * px, ph * 0.74, face * (pd * 0.5 + 0.05)), Vector3(pw * 0.56, 0.07, 0.045), Color.WHITE)
				_sphere(t, "snow", Vector3(side * px, ph + 0.05, 0.0), pw * 0.54, Color(0.90, 0.94, 0.99), 9, 5, Basis.IDENTITY, Vector3(1.0, 0.22, 0.92))
		# Gefahrenstreifen an der Innenflanke (sichtbare Vorderseite).
		if hazard:
			for k in 4:
				var hcol := Color(1.0, 0.74, 0.22) if k % 2 == 0 else Color(0.14, 0.15, 0.18)
				_box(t, "metal", Vector3(side * (inner + 0.30), 0.42 + float(k) * 0.42, face * (pd * 0.5 + 0.04)), Vector3(0.34, 0.24, 0.05), hcol, Basis(Vector3.BACK, 0.0))

	# Sturz / Torhaus.
	var lintel_w := 2.0 * px + pw + 0.55
	var lintel_d := pd * 1.08
	var lintel_col := trim_col if roof in ["industrial", "fortress", "pipes"] else base_col
	_box(t, "metal", Vector3(0.0, ph + lh * 0.5, 0.0), Vector3(lintel_w, lh, lintel_d), lintel_col)
	_box(t, "snow", Vector3(0.0, ph + lh + 0.08, 0.0), Vector3(lintel_w * 0.92, 0.16, lintel_d * 0.92), Color(0.90, 0.94, 0.99))
	# Leuchtband auf der sichtbaren Sturzseite.
	_box(t, accent_key, Vector3(0.0, ph + lh * 0.48, face * (lintel_d * 0.5 + 0.03)), Vector3(2.0 * inner * 0.80, 0.08, 0.05), Color.WHITE)
	for side in [-1.0, 1.0]:
		_sphere(t, accent_key, Vector3(side * (inner + pw * 0.55), ph + lh * 0.52, face * (lintel_d * 0.5 + 0.05)), 0.085, Color.WHITE, 8, 5)

	# Dachdetails je Variante.
	match roof:
		"industrial":
			_box(t, "dark", Vector3(0.0, ph + lh + 0.36, 0.0), Vector3(lintel_w * 0.52, 0.42, lintel_d * 0.72), trim_col)
			for side in [-1.0, 1.0]:
				_cyl(t, "metal", Vector3(side * lintel_w * 0.31, ph + lh + 0.42, 0.0), 0.18, 0.18, 0.36, 8, base_col.lightened(0.10))
				_sphere(t, "warn", Vector3(side * lintel_w * 0.31, ph + lh + 0.66, 0.0), 0.09, Color.WHITE, 7, 4)
			_box(t, "snow", Vector3(0.0, ph + lh + 0.60, 0.0), Vector3(lintel_w * 0.42, 0.12, lintel_d * 0.60), Color(0.90, 0.94, 0.99))
		"fortress":
			for m in 4:
				var mx := (float(m) - 1.5) * lintel_w * 0.20
				_box(t, "metal", Vector3(mx, ph + lh + 0.30, 0.0), Vector3(lintel_w * 0.11, 0.44, lintel_d * 0.72), base_col.lightened(0.05))
				_box(t, "snow", Vector3(mx, ph + lh + 0.54, 0.0), Vector3(lintel_w * 0.12, 0.10, lintel_d * 0.74), Color(0.90, 0.94, 0.99))
			# Wappenblock in der Mitte.
			_box(t, "dark", Vector3(0.0, ph + lh + 0.30, face * (lintel_d * 0.5 + 0.02)), Vector3(lintel_w * 0.24, 0.52, 0.12), trim_col)
			_sphere(t, accent_key, Vector3(0.0, ph + lh + 0.34, face * (lintel_d * 0.5 + 0.11)), 0.145, Color.WHITE, 8, 4, Basis.IDENTITY, Vector3(1.0, 1.0, 0.55))
		"pipes":
			_cyl(t, "metal", Vector3(0.0, ph + lh + 0.28, 0.0), 0.26, 0.26, lintel_w * 0.94, 10, base_col.darkened(0.06), Basis(Vector3.BACK, PI * 0.5))
			for side in [-1.0, 1.0]:
				_cyl(t, "metal", Vector3(side * (px + pw * 0.80), ph * 0.55, -pd * 0.28), 0.13, 0.13, ph * 1.08, 8, base_col.darkened(0.10))
				_cyl(t, "dark", Vector3(side * (px + pw * 0.80), ph * 0.78, -pd * 0.28), 0.16, 0.16, 0.14, 8, trim_col)
				_sphere(t, accent_key, Vector3(side * (inner + 0.16), ph * 0.42, face * (pd * 0.5 + 0.08)), 0.08, Color.WHITE, 7, 4)
		"canopy":
			var cy := ph + lh + 0.06
			var cz := face * (pd * 0.5 + 0.55)
			_box(t, "metal", Vector3(0.0, cy + 0.12, cz), Vector3(lintel_w * 0.98, 0.16, pd * 0.5 + 1.35), lintel_col.lightened(0.08))
			_box(t, "snow", Vector3(0.0, cy + 0.24, cz), Vector3(lintel_w * 0.92, 0.12, pd * 0.5 + 1.25), Color(0.90, 0.94, 0.99))
			for side in [-1.0, 1.0]:
				_cyl(t, "metal", Vector3(side * (inner + pw * 0.55), (cy + 0.12) * 0.5, face * (pd * 0.5 + 0.92)), 0.055, 0.07, cy + 0.12, 6, trim_col)
			_box(t, accent_key, Vector3(0.0, ph + lh - 0.05, face * (pd * 0.5 + 0.55)), Vector3(inner * 0.85, 0.07, 0.24), Color.WHITE)
		"trench":
			# Niedriger Betonbunker-Aufsatz + Schneewall-Schutz.
			_box(t, "metal", Vector3(0.0, ph + lh + 0.18, -0.15), Vector3(lintel_w * 0.72, 0.34, lintel_d * 0.80), base_col.darkened(0.08))
			_box(t, "snow", Vector3(0.0, ph + lh + 0.38, -0.15), Vector3(lintel_w * 0.70, 0.14, lintel_d * 0.78), Color(0.90, 0.94, 0.99))
			_cyl(t, "metal", Vector3(lintel_w * 0.22, ph + lh + 0.66, -0.30), 0.045, 0.06, 1.0, 6, trim_col)
			_sphere(t, "warn", Vector3(lintel_w * 0.22, ph + lh + 1.20, -0.30), 0.085, Color.WHITE, 7, 4)
		_:
			_box(t, "dark", Vector3(lintel_w * 0.18, ph + lh + 0.28, 0.0), Vector3(lintel_w * 0.30, 0.24, lintel_d * 0.56), trim_col)
			_sphere(t, "warn", Vector3(-lintel_w * 0.30, ph + lh + 0.26, face * 0.15), 0.08, Color.WHITE, 7, 4)

	if bool(p.get("pipes", false)) and roof != "pipes":
		_cyl(t, "metal", Vector3(0.0, ph + lh + 0.26, -pd * 0.32), 0.15, 0.15, lintel_w * 0.98, 8, base_col.darkened(0.12), Basis(Vector3.BACK, PI * 0.5))
		for side in [-1.0, 1.0]:
			_cyl(t, "metal", Vector3(side * (px + pw * 0.82), ph * 0.50, -pd * 0.30), 0.10, 0.10, ph * 1.0, 8, base_col.darkened(0.10))
			_cyl(t, "dark", Vector3(side * (px + pw * 0.82), ph * 0.72, -pd * 0.30), 0.13, 0.13, 0.12, 8, trim_col)

	if bool(p.get("antenna", false)):
		var ax := px + pw * 0.30
		_cyl(t, "metal", Vector3(ax, ph + lh + 1.25, -0.15), 0.035, 0.055, 2.2, 6, Color(0.48, 0.54, 0.62))
		_box(t, "metal", Vector3(ax, ph + lh + 1.72, -0.15), Vector3(0.52, 0.05, 0.08), Color(0.58, 0.64, 0.72), Basis(Vector3.UP, 0.35))
		_sphere(t, "warn", Vector3(ax, ph + lh + 2.38, -0.15), 0.085, Color.WHITE, 7, 4)

	if bool(p.get("flags", false)):
		for side in [-1.0, 1.0]:
			var fx: float = side * lintel_w * 0.36
			_cyl(t, "metal", Vector3(fx, ph + lh + 0.72, face * (lintel_d * 0.42)), 0.025, 0.035, 1.4, 6, Color(0.46, 0.52, 0.60))
			_box(t, accent_key, Vector3(fx + side * 0.17, ph + lh + 1.18, face * (lintel_d * 0.42 + 0.02)), Vector3(0.32, 0.36, 0.03), Color(0.96, 0.92, 0.98))

	if bool(p.get("snow_walls", false)):
		for side in [-1.0, 1.0]:
			for i in 4:
				var d := 0.95 + float(i) * 1.05
				var wz := face * (pd * 0.5 + d)
				var w := 0.95 - float(i) * 0.07
				var wh := 0.92 - float(i) * 0.10
				_box(t, "snow", Vector3(side * (inner + 0.92 + float(i) * 0.10), wh * 0.5, wz), Vector3(w, wh, 0.98), Color(0.88, 0.92, 0.98), Basis(Vector3.UP, side * 0.10 * float(i % 2)))
				# Warnpfosten mit kleiner Fahne.
				if i % 2 == 0:
					_cyl(t, "metal", Vector3(side * (inner + 0.60), 0.42, wz), 0.028, 0.04, 0.84, 6, Color(0.42, 0.46, 0.52))
					_box(t, accent_key, Vector3(side * (inner + 0.60) + side * 0.12, 0.80, wz), Vector3(0.22, 0.16, 0.025), Color(0.98, 0.78, 0.36))
		# Schneewehe vor dem Bunker.
		_sphere(t, "snow", Vector3(0.0, 0.08, face * (pd * 0.5 + 0.6)), inner * 0.9, Color(0.88, 0.92, 0.98), 10, 4, Basis.IDENTITY, Vector3(1.5, 0.14, 0.45))

	if is_start:
		_tunnel_shell(t, half, ph, accent_key)
	else:
		var door_h := float(p.get("door_h", 2.6))
		door_h = minf(door_h, ph - 0.18)
		var door_col: Color = p.get("door_col", Color(0.36, 0.42, 0.50))
		_door_panel(t, inner, door_h, 0.22, door_col, base_col.darkened(0.28), accent_key, hazard, str(p.get("door_style", "roller")))


## Dunkler, nach hinten führender Tunnelmund für Startportale.
func _tunnel_shell(t: Dictionary, half: float, height: float, accent_key: String) -> void:
	var hw := half + 0.04
	for side in [-1.0, 1.0]:
		_box(t, "void", Vector3(side * hw, height * 0.5 + 0.05, -1.25), Vector3(0.10, height + 0.1, 2.05), Color.WHITE)
		# Dunkle Fels-/Stahlwand außen hinter dem Portal.
		_box(t, "dark", Vector3(side * (hw + 0.20), height * 0.5, -1.30), Vector3(0.26, height + 0.3, 2.15), Color(0.10, 0.13, 0.17))
	_box(t, "void", Vector3(0.0, height + 0.02, -1.25), Vector3(2.0 * hw + 0.2, 0.10, 2.05), Color.WHITE)
	_box(t, "dark", Vector3(0.0, height + 0.22, -1.30), Vector3(2.0 * hw + 0.7, 0.30, 2.15), Color(0.10, 0.13, 0.17))
	_box(t, "void", Vector3(0.0, height * 0.5 + 0.05, -2.34), Vector3(2.0 * hw + 0.2, height + 0.2, 0.12), Color.WHITE)
	_box(t, "void", Vector3(0.0, 0.012, -1.25), Vector3(2.0 * hw + 0.2, 0.02, 2.05), Color.WHITE)
	# Kleine Leuchtmarke am Tunnelmund.
	for side in [-1.0, 1.0]:
		_sphere(t, accent_key, Vector3(side * (half + 0.18), height * 0.62, 0.05), 0.075, Color.WHITE, 7, 4)


## Metalltor im Portal (Endportale). Die sichtbare Front zeigt in -Z-Richtung.
func _door_panel(t: Dictionary, inner: float, door_h: float, z: float, base_col: Color, frame_col: Color, accent_key: String, hazard: bool, door_style: String) -> void:
	var w := 2.0 * (inner + 0.06)
	var y0 := 0.12
	var center_y := y0 + door_h * 0.5
	var face_z := z - 0.095
	# Rahmen und Schwelle.
	_box(t, "dark", Vector3(0.0, center_y, z + 0.12), Vector3(w + 0.34, door_h + 0.24, 0.20), frame_col)
	_box(t, "metal", Vector3(0.0, center_y, z), Vector3(w, door_h, 0.16), base_col)
	_box(t, "dark", Vector3(0.0, 0.09, z - 0.12), Vector3(w + 0.20, 0.18, 0.30), Color(0.16, 0.19, 0.24))
	for side in [-1.0, 1.0]:
		_box(t, "metal", Vector3(side * (inner - 0.02), center_y, face_z), Vector3(0.14, door_h, 0.05), frame_col.lightened(0.08))
		_box(t, "metal", Vector3(side * (inner - 0.55), center_y + door_h * 0.38, face_z + 0.01), Vector3(0.13, 0.24, 0.05), frame_col.lightened(0.18))
	# Horizontale Rippen.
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
	# Stil-Extras.
	match door_style:
		"double":
			_box(t, "dark", Vector3(0.0, center_y, face_z - 0.02), Vector3(0.09, door_h * 0.98, 0.05), frame_col.darkened(0.15))
			for side in [-1.0, 1.0]:
				_box(t, "dark", Vector3(side * 0.34, center_y - door_h * 0.05, face_z - 0.03), Vector3(0.08, 0.42, 0.06), Color(0.12, 0.15, 0.19))
		"roller":
			for side in [-1.0, 1.0]:
				_box(t, "metal", Vector3(side * (inner - 0.10), center_y, face_z - 0.02), Vector3(0.12, door_h * 0.98, 0.06), frame_col)
			_box(t, "dark", Vector3(0.0, y0 + 0.14, face_z - 0.02), Vector3(w * 0.92, 0.24, 0.06), frame_col.darkened(0.1))
		"shutter":
			_box(t, "dark", Vector3(0.0, y0 + 0.12, face_z - 0.02), Vector3(w * 0.94, 0.22, 0.06), frame_col.darkened(0.12))
			for side in [-1.0, 1.0]:
				_box(t, "dark", Vector3(side * (w * 0.5 - 0.16), y0 + 0.32, face_z - 0.015), Vector3(0.14, 0.34, 0.06), Color(0.16, 0.18, 0.22))
		"blast":
			for side in [-1.0, 1.0]:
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
	# Leuchtstreifen + Schloss.
	_box(t, accent_key, Vector3(0.0, y0 + door_h * 0.80, face_z - 0.02), Vector3(w * 0.78, 0.07, 0.045), Color.WHITE)
	_box(t, "dark", Vector3(0.0, y0 + door_h * 0.56, face_z - 0.02), Vector3(0.20, 0.20, 0.055), Color(0.12, 0.15, 0.19))
	_box(t, accent_key, Vector3(0.0, y0 + door_h * 0.56, face_z - 0.05), Vector3(0.08, 0.08, 0.03), Color.WHITE)
	if hazard:
		var blocks := 9
		for k in blocks:
			var bx := (float(k) + 0.5) / float(blocks) * w * 0.9 - w * 0.45
			var hcol := Color(1.0, 0.74, 0.22) if k % 2 == 0 else Color(0.14, 0.15, 0.18)
			_box(t, "metal", Vector3(bx, y0 + 0.22, face_z - 0.025), Vector3(w * 0.9 / float(blocks), 0.16, 0.05), hcol)
