class_name LevelBaseSites
extends Node3D
## Eigenstaendige Verteidigungszentralen fuer Level 2-6. Sie ersetzen optisch die
## klassische Echo Base (die nur noch in Level 1 sichtbar ist) und sitzen an
## derselben Basisposition mit Blick zur ankommenden Fahrbahn (lokale +Z-Richtung).
##
## Jedes Level besitzt einen eigenen Bauwerkstyp:
##   whiteout_canyon   -> Canyon-Aussenposten (Betonbunker in den Fels gebaut)
##   frozen_lake       -> Seeforschungsstation (runde Habitatkapsel auf Stelzen)
##   abandoned_iceworks-> Turbinen-Kraftwerk (Generatorhalle, Kessel, Kamine)
##   shattered_ridge   -> Berg-Signalredoute (Steinbastion mit Radar und Fahne)
##   glacier_fortress  -> Frost-Reaktorgatehouse (Reaktortrommel mit Eiskruste)
##
## Zusaetzlich rotieren Radar-/Windanzeiger und pulsieren die Leuchtkoerper.

const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
## Rueckt das Bauwerk hinter die Endtore, damit die Portale frei vor der Basis stehen.
const MODEL_SHIFT := Vector3(0.0, 0.0, -1.55)

var _glow_mats: Array[Dictionary] = []
var _rotors: Array[Dictionary] = []
var _time: float = 0.0


func build(world: HothWorld, level_key: String) -> void:
	position = world.get_level_def().get("base_position", HothWorld.ECHO_BASE_POSITION)
	rotation = Vector3(0.0, -PI * 0.5, 0.0)
	var accent: Color = world.get_level_def().get("theme", {}).get("accent", Color(0.42, 0.86, 1.0))
	var t := _new_tools(accent)
	match level_key:
		"whiteout_canyon": _base_canyon(t)
		"frozen_lake": _base_lake(t)
		"abandoned_iceworks": _base_iceworks(t)
		"shattered_ridge": _base_ridge(t)
		"glacier_fortress": _base_fortress(t)
		_: _base_canyon(t)
	_flush(t)
	set_meta("base_level", level_key)
	set_meta("base_site_style", level_key)


func _process(delta: float) -> void:
	_time += delta
	for entry in _glow_mats:
		var mat: StandardMaterial3D = entry["material"]
		var base_energy: float = entry["energy"]
		var phase: float = entry["phase"]
		mat.emission_energy_multiplier = base_energy + 0.35 * sin(_time * 2.2 + phase)
	for rotor in _rotors:
		var node: Node3D = rotor["node"]
		node.rotation.y += float(rotor["speed"]) * delta


# --- Werkzeuge ---------------------------------------------------------------------------

func _new_tools(accent: Color) -> Dictionary:
	# Gemeinsame Low-Poly-Werkstoffe (Facetten-Malstil, keine Plattenraster/Körnung).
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
	var accent_mat := _glow(accent, 2.2)
	var warn_mat := _glow(Color(1.0, 0.62, 0.26), 2.2)
	var cool_mat := _glow(Color(0.42, 0.86, 1.0), 2.2)
	var warm_mat := _glow(Color(1.0, 0.78, 0.46), 2.0)
	_glow_mats = [
		{"material": accent_mat, "energy": 2.2, "phase": 0.0},
		{"material": warn_mat, "energy": 2.2, "phase": 1.1},
		{"material": cool_mat, "energy": 2.2, "phase": 2.2},
		{"material": warm_mat, "energy": 2.0, "phase": 3.0},
	]
	var mats := {
		"rock": rock, "metal": metal, "dark": dark, "wood": wood, "snow": snow, "ice": ice,
		"accent": accent_mat, "warn": warn_mat, "cool": cool_mat, "warm": warm_mat,
	}
	var st := {}
	for key in mats:
		st[key] = HothGeometry.begin()
	return {"st": st, "n": {}, "mats": mats}


func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	mat.disable_receive_shadows = true
	return mat


func _flush(t: Dictionary) -> void:
	var order := ["rock", "metal", "dark", "wood", "snow", "ice", "accent", "warn", "cool", "warm"]
	for key in order:
		if int((t["n"] as Dictionary).get(key, 0)) <= 0:
			continue
		var mesh: ArrayMesh = HothGeometry.commit(t["st"][key])
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Base" + key.capitalize()
		mi.mesh = mesh
		mi.material_override = t["mats"][key]
		mi.position = MODEL_SHIFT
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if key in ["accent", "warn", "cool", "warm"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)


func _box(t: Dictionary, key: String, center: Vector3, size: Vector3, color: Color, basis: Basis = Basis.IDENTITY) -> void:
	# Abgeschrägte Baukörper: jede Kante bricht in eigene Facetten (44 statt 12 Dreiecke).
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
	_cyl(t, key, base + Vector3(0.0, h * 0.5, 0.0), 0.03, r, h, 6, color, basis)


func _crate(t: Dictionary, center: Vector3, size: Vector3, color: Color, yaw: float = 0.0) -> void:
	var basis := Basis(Vector3.UP, yaw)
	_box(t, "wood", center, size, color, basis)
	_box(t, "dark", center + Vector3(0.0, size.y * 0.5 - 0.02, 0.0), Vector3(size.x * 1.02, 0.05, size.z * 1.02), color.darkened(0.35), basis)
	_box(t, "snow", center + Vector3(0.0, size.y * 0.5 + 0.045, 0.0), Vector3(size.x * 0.96, 0.09, size.z * 0.96), Color(0.90, 0.94, 0.99), basis)


func _barrel(t: Dictionary, pos: Vector3, r: float, h: float, color: Color) -> void:
	_cyl(t, "metal", pos + Vector3(0.0, h * 0.5, 0.0), r * 0.94, r, h, 8, color)
	_cyl(t, "dark", pos + Vector3(0.0, h * 0.30, 0.0), r * 1.01, r * 1.01, 0.07, 8, color.darkened(0.35))
	_cyl(t, "dark", pos + Vector3(0.0, h * 0.72, 0.0), r * 1.01, r * 1.01, 0.07, 8, color.darkened(0.35))


## Kleiner, langsam drehender Radar-/Windanzeiger als eigenes MeshInstance3D.
func _add_rotor(pos: Vector3, speed: float, size: float, color: Color, kind: String = "dish") -> void:
	var st := HothGeometry.begin()
	if kind == "turbine":
		HothGeometry.add_cyl(st, Vector3(0.0, 0.0, 0.0), 0.10, 0.14, 0.34, 8, color, Basis(Vector3.RIGHT, PI * 0.5))
		for i in 3:
			var a := TAU * float(i) / 3.0
			HothGeometry.add_box_basis(st, Vector3(cos(a) * 0.62, sin(a) * 0.62, 0.10), Vector3(0.16, 1.15, 0.05), color, Basis(Vector3.BACK, a - PI * 0.5))
	else:
		HothGeometry.add_box_basis(st, Vector3(0.0, 0.0, 0.12), Vector3(size * 2.0, 0.14, 0.12), color)
		HothGeometry.add_sphere(st, Vector3(0.0, 0.0, 0.30), size * 0.85, color, 8, 4, Basis(Vector3.RIGHT, PI * 0.5), Vector3(1.0, 0.36, 1.0))
		HothGeometry.add_cyl(st, Vector3(0.0, 0.0, 0.34), 0.035, 0.035, 0.42, 6, color, Basis(Vector3.RIGHT, PI * 0.5))
	var mi := MeshInstance3D.new()
	mi.name = "BaseRotor"
	mi.mesh = HothGeometry.commit(st)
	mi.material_override = SurfaceLibrary.create("metal_lp", {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": false,
		"snow_amount": 0.40, "frost": 0.26, "metallic_base": 0.40, "roughness_base": 0.50, "facet_chip": 0.06,
	})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var pivot := Node3D.new()
	pivot.name = "BaseRotorPivot"
	pivot.position = pos + MODEL_SHIFT
	add_child(pivot)
	pivot.add_child(mi)
	_rotors.append({"node": pivot, "speed": speed})


# --- Level 2: Whiteout Canyon – Canyon-Aussenposten ---------------------------------------

func _base_canyon(t: Dictionary) -> void:
	var concrete := Color(0.48, 0.44, 0.40)
	var concrete_l := Color(0.62, 0.57, 0.50)
	var concrete_d := Color(0.27, 0.26, 0.27)
	var rock := Color(0.43, 0.39, 0.36)
	# Felsunterbau und geböschter Bunkerkörper.
	_box(t, "rock", Vector3(0.0, 0.42, -0.85), Vector3(5.60, 0.84, 4.40), rock.darkened(0.08))
	_box(t, "metal", Vector3(0.0, 1.72, -0.95), Vector3(5.00, 2.60, 3.70), concrete)
	_box(t, "metal", Vector3(0.0, 0.62, -0.70), Vector3(5.30, 0.62, 4.10), concrete_d.lightened(0.08))
	# Geböschte Flanken.
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "metal", Vector3(side * 2.42, 1.25, -0.70), Vector3(1.10, 2.10, 4.20), concrete_d.lightened(0.10), Basis(Vector3.BACK, side * 0.32))
		_box(t, "rock", Vector3(side * 3.20, 1.10, -1.25), Vector3(1.50, 2.20, 3.30), rock, Basis(Vector3.UP, side * 0.18))
		_spire(t, "rock", Vector3(side * 3.05, 0.0, 1.05), 0.95, 4.60, rock.lightened(0.06), 0.0, side * 0.10)
		_blob(t, "snow", Vector3(side * 2.45, 2.82, -0.65), Vector3(1.10, 0.32, 1.90), Color(0.90, 0.94, 0.99))
		# Scharten mit warmem Licht.
		for sy_v in [1.55, 2.20]:
			var sy := float(sy_v)
			_box(t, "dark", Vector3(side * 1.62, sy, 0.92), Vector3(1.15, 0.24, 0.08), concrete_d)
			_box(t, "warn", Vector3(side * 1.62, sy, 0.97), Vector3(0.94, 0.10, 0.04), Color.WHITE)
	# Schwerer Türrahmen und Stahltor an der Front (lokale +Z).
	_box(t, "metal", Vector3(0.0, 1.55, 0.92), Vector3(3.40, 3.10, 0.44), concrete_l)
	_box(t, "dark", Vector3(0.0, 1.48, 1.16), Vector3(2.30, 2.72, 0.10), concrete_d)
	_box(t, "metal", Vector3(0.0, 1.42, 1.21), Vector3(2.08, 2.46, 0.10), Color(0.34, 0.38, 0.43))
	for k in 3:
		_box(t, "dark", Vector3(0.0, 0.58 + float(k) * 0.82, 1.27), Vector3(1.96, 0.07, 0.05), concrete_d)
	_box(t, "warn", Vector3(0.0, 2.38, 1.28), Vector3(1.60, 0.09, 0.04), Color.WHITE)
	for k in 8:
		var hx := (float(k) + 0.5) / 8.0 * 2.04 - 1.02
		_box(t, "metal", Vector3(hx, 0.42, 1.28), Vector3(0.22, 0.16, 0.05), Color(1.0, 0.74, 0.22) if k % 2 == 0 else concrete_d)
	# Dachterrasse mit Sandsack-/Schneewall und Radar.
	_box(t, "metal", Vector3(0.0, 3.12, -0.95), Vector3(4.60, 0.34, 3.30), concrete_l)
	_box(t, "dark", Vector3(0.0, 3.34, -0.95), Vector3(4.20, 0.14, 2.95), concrete_d)
	_blob(t, "snow", Vector3(0.0, 3.50, -1.10), Vector3(2.55, 0.34, 1.85), Color(0.90, 0.94, 0.99))
	for k in 5:
		_blob(t, "snow", Vector3(-1.8 + float(k) * 0.9, 3.55, 0.42), Vector3(0.48, 0.26, 0.34), Color(0.90, 0.94, 0.99))
	_cyl(t, "metal", Vector3(-1.15, 4.25, -0.85), 0.10, 0.14, 1.50, 8, concrete_d)
	_add_rotor(Vector3(-1.15, 5.05, -0.72), 0.55, 0.55, concrete_l, "dish")
	_cyl(t, "metal", Vector3(1.25, 4.95, -1.25), 0.035, 0.06, 3.10, 6, concrete_d)
	for k in 3:
		_box(t, "metal", Vector3(1.25, 4.55 + float(k) * 0.52, -1.25), Vector3(0.84 - 0.16 * float(k), 0.05, 0.08), concrete_l, Basis(Vector3.UP, 0.35 * float(k)))
	_box(t, "warn", Vector3(1.25, 6.56, -1.25), Vector3(0.11, 0.11, 0.11), Color.WHITE)
	# Vorplatz: Kisten, Fässer, Schneewall.
	_crate(t, Vector3(-2.45, 0.34, 1.35), Vector3(0.78, 0.68, 0.80), Color(0.44, 0.35, 0.26), 0.2)
	_crate(t, Vector3(-2.40, 0.96, 1.35), Vector3(0.62, 0.52, 0.64), Color(0.50, 0.40, 0.30), -0.15)
	_barrel(t, Vector3(2.42, 0.0, 1.42), 0.25, 0.67, Color(0.32, 0.40, 0.46))
	_blob(t, "snow", Vector3(2.75, 0.22, 1.55), Vector3(1.10, 0.48, 0.75), Color(0.90, 0.94, 0.99))
	_blob(t, "snow", Vector3(-3.10, 0.18, 1.65), Vector3(1.20, 0.44, 0.80), Color(0.90, 0.94, 0.99))


# --- Level 3: Frozen Lake – Seeforschungsstation -----------------------------------------

func _base_lake(t: Dictionary) -> void:
	var white := Color(0.78, 0.86, 0.93)
	var panel := Color(0.34, 0.50, 0.66)
	var orange := Color(0.92, 0.52, 0.28)
	var dark := Color(0.20, 0.27, 0.35)
	# Stelzenplattform ueber dem Eis.
	_box(t, "metal", Vector3(0.0, 0.95, -0.95), Vector3(4.80, 0.26, 4.30), panel)
	_box(t, "dark", Vector3(0.0, 0.74, -0.95), Vector3(4.60, 0.20, 4.10), dark)
	for lx_v in [-1.9, 1.9]:
		for lz_v in [0.7, -1.1, -2.6]:
			_cyl(t, "metal", Vector3(float(lx_v), 0.46, float(lz_v)), 0.12, 0.17, 0.92, 7, dark)
			_cyl(t, "dark", Vector3(float(lx_v), 0.06, float(lz_v)), 0.30, 0.36, 0.12, 8, panel)
	# Runde Habitatkapsel (Hauptmodul) mit Kuppeldach.
	# Zehneckige Facettenkapsel mit grob facettiertem Kuppeldach.
	_cyl(t, "metal", Vector3(0.0, 2.42, -1.05), 1.62, 1.72, 2.55, 10, white)
	_cyl(t, "metal", Vector3(0.0, 2.22, -1.05), 1.76, 1.76, 0.24, 10, orange)
	_cyl(t, "metal", Vector3(0.0, 3.72, -1.05), 1.52, 1.62, 0.24, 10, panel)
	_sphere(t, "metal", Vector3(0.0, 3.86, -1.05), 1.52, Color(0.70, 0.80, 0.88), 10, 5, Basis.IDENTITY, Vector3(1.0, 0.55, 1.0))
	_blob(t, "snow", Vector3(0.0, 4.72, -1.05), Vector3(1.28, 0.24, 1.28), Color(0.92, 0.96, 1.0), 8, 4)
	# Ringfenster / Portholes rundum.
	for i in 9:
		var a := TAU * float(i) / 9.0
		if sin(a) > 0.55:
			continue
		var px := cos(a) * 1.66
		var pz := -1.05 + sin(a) * 1.66
		_cyl(t, "dark", Vector3(px, 3.05, pz), 0.22, 0.22, 0.10, 8, panel, Basis(Vector3.RIGHT, PI * 0.5) if absf(sin(a)) > 0.7 else Basis(Vector3.BACK, PI * 0.70))
		_cyl(t, "cool", Vector3(px, 3.05, pz), 0.15, 0.15, 0.12, 8, Color.WHITE, Basis(Vector3.RIGHT, PI * 0.5) if absf(sin(a)) > 0.7 else Basis(Vector3.BACK, PI * 0.70))
	# Eingangsluke vorn zur Fahrbahn.
	_box(t, "metal", Vector3(0.0, 1.85, 0.66), Vector3(1.80, 1.74, 0.70), white)
	_box(t, "dark", Vector3(0.0, 1.78, 1.02), Vector3(1.38, 1.52, 0.10), panel)
	_cyl(t, "metal", Vector3(0.0, 1.86, 1.09), 0.46, 0.46, 0.10, 12, Color(0.40, 0.56, 0.70), Basis(Vector3.RIGHT, PI * 0.5))
	_cyl(t, "cool", Vector3(0.0, 1.86, 1.14), 0.30, 0.30, 0.06, 12, Color.WHITE, Basis(Vector3.RIGHT, PI * 0.5))
	_box(t, "warm", Vector3(0.0, 2.64, 1.06), Vector3(1.40, 0.10, 0.05), Color.WHITE)
	# Rampe/Stufen vom Eis zur Luke.
	for k in 3:
		_box(t, "metal", Vector3(0.0, 0.16 + float(k) * 0.34, 2.20 - float(k) * 0.38), Vector3(1.70, 0.16, 0.52), panel)
	# Seitliches Labor-/Tankmodul links.
	_cyl(t, "metal", Vector3(-2.55, 2.15, -0.85), 0.72, 0.78, 2.20, 8, white)
	_sphere(t, "metal", Vector3(-2.55, 3.20, -0.85), 0.72, panel, 8, 4, Basis.IDENTITY, Vector3(1.0, 0.5, 1.0))
	_blob(t, "snow", Vector3(-2.55, 3.58, -0.85), Vector3(0.62, 0.18, 0.62), Color.WHITE, 8, 4)
	_cyl(t, "metal", Vector3(-2.55, 1.95, -0.85), 0.82, 0.82, 0.20, 8, orange)
	_pipe(t, "metal", Vector3(-2.55, 2.85, -0.50), Vector3(-1.55, 2.85, -0.55), 0.14, panel)
	# Sonnensegel rechts + Windturbine.
	_cyl(t, "metal", Vector3(2.45, 2.30, -1.10), 0.06, 0.09, 2.55, 6, panel)
	_box(t, "dark", Vector3(2.95, 3.62, -0.95), Vector3(2.30, 0.07, 1.40), Color(0.14, 0.24, 0.44), Basis(Vector3.RIGHT, -0.40) * Basis(Vector3.UP, 0.28))
	_box(t, "metal", Vector3(2.45, 3.55, -1.10), Vector3(0.12, 0.12, 1.35), panel)
	_cyl(t, "metal", Vector3(2.55, 4.55, -1.25), 0.04, 0.05, 1.70, 6, dark)
	_add_rotor(Vector3(2.55, 5.35, -1.15), 1.35, 0.5, white, "turbine")
	# Wetterfahne und Funkantenne.
	_cyl(t, "metal", Vector3(1.15, 5.15, -1.75), 0.035, 0.055, 2.70, 6, dark)
	for k in 2:
		_box(t, "metal", Vector3(1.15, 5.55 + float(k) * 0.55, -1.75), Vector3(0.86 - 0.22 * float(k), 0.05, 0.08), white, Basis(Vector3.UP, 0.4 * float(k)))
	_box(t, "cool", Vector3(1.15, 6.54, -1.75), Vector3(0.11, 0.11, 0.11), Color.WHITE)
	# Bojen und Kisten am Rand.
	_cyl(t, "metal", Vector3(2.85, 0.42, 1.35), 0.22, 0.30, 0.84, 9, orange)
	_cyl(t, "dark", Vector3(2.85, 0.86, 1.35), 0.24, 0.24, 0.10, 9, dark)
	_crate(t, Vector3(-2.85, 0.34, 1.30), Vector3(0.76, 0.68, 0.78), Color(0.46, 0.42, 0.36), 0.25)
	_blob(t, "snow", Vector3(0.0, 0.12, 1.95), Vector3(2.20, 0.18, 0.85), Color(0.90, 0.95, 1.0))


# --- Level 4: Abandoned Iceworks – Turbinen-Kraftwerk ------------------------------------

func _base_iceworks(t: Dictionary) -> void:
	var steel := Color(0.42, 0.50, 0.58)
	var dark := Color(0.20, 0.25, 0.32)
	var rust := Color(0.58, 0.36, 0.25)
	var copper := Color(0.54, 0.40, 0.28)
	# Betonsockel und Turbinenhalle.
	_box(t, "metal", Vector3(0.0, 0.32, -0.95), Vector3(5.20, 0.64, 4.30), Color(0.40, 0.42, 0.44))
	_box(t, "dark", Vector3(0.0, 0.70, -0.95), Vector3(5.00, 0.12, 4.10), dark)
	_box(t, "metal", Vector3(0.0, 2.15, -1.25), Vector3(4.60, 2.80, 3.30), Color(0.44, 0.51, 0.59))
	# Sägezahndach.
	var roof_w := 4.90
	for i in 3:
		var tx := -roof_w * 0.5 + (float(i) + 0.5) * roof_w / 3.0
		_box(t, "metal", Vector3(tx, 3.92, -1.25), Vector3(roof_w * 0.36, 0.16, 3.50), steel, Basis(Vector3.BACK, 0.42))
		_box(t, "metal", Vector3(tx - roof_w * 0.165, 3.88, -1.25), Vector3(0.20, 1.10, 3.35), Color(0.36, 0.44, 0.52))
		_box(t, "warm", Vector3(tx - roof_w * 0.165, 3.92, 0.44), Vector3(0.14, 0.52, 0.05), Color.WHITE)
		_blob(t, "snow", Vector3(tx, 4.14, -1.25), Vector3(roof_w * 0.15, 0.13, 1.50), Color(0.90, 0.94, 0.99))
	# Großer liegender Turbinenkessel vorn sichtbar, mit glühenden Ringen.
	_cyl(t, "metal", Vector3(0.0, 2.55, -0.10), 0.92, 0.98, 3.30, 14, Color(0.48, 0.54, 0.60), Basis(Vector3.BACK, PI * 0.5))
	for sx_v in [-1.15, 0.0, 1.15]:
		_cyl(t, "dark", Vector3(float(sx_v), 2.55, -0.10), 1.04, 1.04, 0.22, 14, dark, Basis(Vector3.BACK, PI * 0.5))
		_cyl(t, "cool", Vector3(float(sx_v), 2.55, -0.10), 1.055, 1.055, 0.08, 14, Color(0.36, 0.86, 0.82), Basis(Vector3.BACK, PI * 0.5))
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_cyl(t, "metal", Vector3(side * 1.78, 2.55, -0.10), 0.70, 0.94, 0.28, 14, steel, Basis(Vector3.BACK, PI * 0.5))
		_cyl(t, "dark", Vector3(side * 1.94, 2.55, -0.10), 0.36, 0.56, 0.18, 12, dark, Basis(Vector3.BACK, PI * 0.5))
		_pipe(t, "metal", Vector3(side * 1.25, 2.55, 0.86), Vector3(side * 2.30, 2.55, 1.25), 0.20, copper)
		_pipe(t, "metal", Vector3(side * 2.30, 2.55, 1.25), Vector3(side * 2.30, 0.85, 1.25), 0.20, copper)
		# Schornsteine.
		_cyl(t, "metal", Vector3(side * 2.05, 4.85, -2.35), 0.34, 0.42, 4.20, 9, rust)
		_cyl(t, "dark", Vector3(side * 2.05, 6.98, -2.35), 0.46, 0.46, 0.24, 9, dark)
		_cyl(t, "warn", Vector3(side * 2.05, 7.12, -2.35), 0.30, 0.30, 0.06, 9, Color.WHITE)
		# Lüftungsschächte / Transformatoren seitlich.
		for k in 3:
			_box(t, "metal", Vector3(side * 2.70, 1.45 + float(k) * 0.42, 0.75), Vector3(0.70, 0.14, 1.15), dark if k % 2 == 0 else steel)
		_box(t, "dark", Vector3(side * 2.42, 1.40, 0.78), Vector3(0.42, 1.50, 1.20), dark)
		_box(t, "cool", Vector3(side * 2.42, 1.85, 1.40), Vector3(0.30, 0.64, 0.05), Color.WHITE)
	# Hallentor / Schleuse vorn.
	_box(t, "metal", Vector3(0.0, 1.55, 0.62), Vector3(2.30, 3.10, 0.50), steel)
	_box(t, "dark", Vector3(0.0, 1.48, 0.89), Vector3(1.86, 2.72, 0.10), dark)
	_box(t, "metal", Vector3(0.0, 1.42, 0.95), Vector3(1.64, 2.46, 0.10), Color(0.36, 0.42, 0.48))
	for k in 4:
		_box(t, "dark", Vector3(0.0, 0.55 + float(k) * 0.60, 1.01), Vector3(1.54, 0.06, 0.05), dark)
	_box(t, "warn", Vector3(0.0, 2.36, 1.02), Vector3(1.26, 0.09, 0.04), Color.WHITE)
	for k in 8:
		var hx := (float(k) + 0.5) / 8.0 * 2.30 - 1.15
		_box(t, "metal", Vector3(hx, 0.42, 0.88), Vector3(0.24, 0.16, 0.05), Color(1.0, 0.76, 0.26) if k % 2 == 0 else dark)
	# Frachtkisten, Fässer, Schneewehen.
	_crate(t, Vector3(-2.85, 0.34, 1.55), Vector3(0.82, 0.68, 0.84), Color(0.46, 0.38, 0.28), 0.2)
	_barrel(t, Vector3(2.85, 0.0, 1.65), 0.26, 0.70, Color(0.32, 0.48, 0.52))
	_barrel(t, Vector3(3.38, 0.0, 1.50), 0.25, 0.66, Color(0.60, 0.36, 0.24))
	_blob(t, "snow", Vector3(-3.25, 0.18, 1.85), Vector3(1.10, 0.42, 0.72), Color(0.90, 0.94, 0.99))


# --- Level 5: Shattered Ridge – Berg-Signalredoute ---------------------------------------

func _base_ridge(t: Dictionary) -> void:
	var stone := Color(0.42, 0.45, 0.52)
	var stone_l := Color(0.56, 0.58, 0.63)
	var stone_d := Color(0.22, 0.26, 0.34)
	var rock := Color(0.38, 0.40, 0.46)
	# Felssockel mit Spornen.
	_cyl(t, "rock", Vector3(0.0, 0.55, -0.95), 2.55, 2.95, 1.10, 10, rock, Basis.IDENTITY)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_spire(t, "rock", Vector3(side * 3.05, 0.0, -1.15), 1.05, 4.60, rock.lightened(0.05), 0.0, side * 0.05)
		_spire(t, "rock", Vector3(side * 2.35, 0.4, 1.15), 0.72, 3.20, rock.darkened(0.06), 0.0, side * 0.12)
		_blob(t, "snow", Vector3(side * 2.65, 3.30, -1.15), Vector3(0.75, 0.22, 0.85), Color(0.90, 0.94, 0.99))
	# Achteckige Steinbastion.
	_cyl(t, "metal", Vector3(0.0, 1.25, -0.95), 2.20, 2.40, 0.60, 10, stone_d)
	_cyl(t, "metal", Vector3(0.0, 3.05, -0.95), 1.85, 2.08, 3.20, 10, stone)
	_cyl(t, "dark", Vector3(0.0, 2.05, -0.95), 2.04, 2.04, 0.22, 10, stone_d)
	_cyl(t, "dark", Vector3(0.0, 4.35, -0.95), 1.82, 1.82, 0.24, 10, stone_d)
	# Auskragende Wehrplattform mit Zinnen.
	_cyl(t, "metal", Vector3(0.0, 4.92, -0.95), 2.28, 2.05, 0.46, 10, stone_l)
	for k in 10:
		var a := TAU * float(k) / 10.0
		_box(t, "metal", Vector3(cos(a) * 2.02, 5.48, -0.95 + sin(a) * 2.02), Vector3(0.60, 0.62, 0.46), stone_l, Basis(Vector3.UP, -a + PI * 0.5))
	_blob(t, "snow", Vector3(0.0, 5.28, -0.95), Vector3(1.75, 0.20, 1.75), Color(0.90, 0.94, 0.99), 10, 4)
	# Scharten mit kühlem Licht rundum.
	for i in 5:
		var a2 := -PI * 0.5 + (float(i) - 2.0) * 0.48
		var px := cos(a2) * 2.02
		var pz := -0.95 + sin(a2) * 2.02
		_box(t, "dark", Vector3(px, 3.30, pz), Vector3(0.72, 0.26, 0.14), stone_d, Basis(Vector3.UP, -a2 + PI * 0.5))
		_box(t, "cool", Vector3(px * 1.02, 3.30, -0.95 + (pz + 0.95) * 1.02), Vector3(0.54, 0.10, 0.14), Color.WHITE, Basis(Vector3.UP, -a2 + PI * 0.5))
	# Stahltor vorn.
	_box(t, "metal", Vector3(0.0, 1.85, 0.70), Vector3(2.45, 2.75, 0.62), stone_l)
	_box(t, "dark", Vector3(0.0, 1.80, 1.02), Vector3(1.82, 2.40, 0.10), stone_d)
	_box(t, "metal", Vector3(0.0, 1.74, 1.08), Vector3(1.60, 2.16, 0.10), Color(0.34, 0.38, 0.46))
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "dark", Vector3(side * 0.38, 1.74, 1.14), Vector3(0.08, 2.04, 0.05), stone_d)
		_box(t, "metal", Vector3(side * 0.52, 1.55, 1.16), Vector3(0.14, 0.36, 0.06), stone_l)
	_box(t, "cool", Vector3(0.0, 2.48, 1.14), Vector3(1.30, 0.08, 0.04), Color.WHITE)
	for k in 8:
		var hx := (float(k) + 0.5) / 8.0 * 2.20 - 1.10
		_box(t, "metal", Vector3(hx, 0.52, 1.02), Vector3(0.24, 0.16, 0.05), Color(1.0, 0.76, 0.26) if k % 2 == 0 else stone_d)
	# Radar-Kuppel, drehende Schüssel, Antennenmast und Flagge.
	_cyl(t, "metal", Vector3(-0.75, 5.72, -1.25), 0.42, 0.50, 0.62, 8, stone_d)
	_sphere(t, "metal", Vector3(-0.75, 6.22, -1.25), 0.62, stone_l, 10, 6, Basis.IDENTITY, Vector3(1.0, 0.76, 1.0))
	_add_rotor(Vector3(-0.75, 7.10, -1.25), 0.72, 0.52, stone_l, "dish")
	_cyl(t, "metal", Vector3(-0.75, 7.20, -1.25), 0.045, 0.07, 0.95, 6, stone_d)
	_cyl(t, "metal", Vector3(1.05, 6.55, -1.65), 0.045, 0.07, 3.10, 6, stone_d)
	for k in 3:
		_box(t, "metal", Vector3(1.05, 6.55 + float(k) * 0.45, -1.65), Vector3(0.84 - 0.16 * float(k), 0.05, 0.08), stone_l, Basis(Vector3.UP, 0.35 * float(k)))
	_box(t, "warn", Vector3(1.05, 8.12, -1.65), Vector3(0.12, 0.12, 0.12), Color.WHITE)
	_box(t, "accent", Vector3(1.52, 7.78, -1.65), Vector3(0.80, 0.48, 0.05), Color(0.84, 0.90, 1.0))
	# Vorplatz: Kisten, Fässer, Schnee.
	_crate(t, Vector3(-2.35, 0.34, 1.55), Vector3(0.76, 0.68, 0.80), Color(0.44, 0.36, 0.26), 0.2)
	_barrel(t, Vector3(2.35, 0.0, 1.65), 0.25, 0.67, Color(0.34, 0.42, 0.50))
	_blob(t, "snow", Vector3(2.55, 0.20, 1.75), Vector3(1.20, 0.46, 0.82), Color(0.90, 0.94, 0.99))


# --- Level 6: Glacier Fortress – Frost-Reaktorgatehouse ----------------------------------

func _base_fortress(t: Dictionary) -> void:
	var stone := Color(0.38, 0.45, 0.56)
	var stone_l := Color(0.50, 0.57, 0.68)
	var dark := Color(0.20, 0.25, 0.35)
	var ice := Color(0.34, 0.58, 0.82)
	var ice_l := Color(0.58, 0.82, 0.96)
	# Gepanzerter Sockel mit geböschten Strebepfeilern.
	_cyl(t, "metal", Vector3(0.0, 0.65, -0.95), 2.45, 2.75, 1.30, 12, dark)
	_cyl(t, "metal", Vector3(0.0, 2.75, -0.95), 1.85, 2.15, 3.00, 14, stone)
	_cyl(t, "metal", Vector3(0.0, 2.15, -0.95), 2.13, 2.13, 0.24, 14, stone_l)
	_cyl(t, "metal", Vector3(0.0, 3.55, -0.95), 2.02, 2.02, 0.24, 14, stone_l)
	# Glühende Reaktorbänder.
	_cyl(t, "warn", Vector3(0.0, 2.86, -0.95), 2.165, 2.165, 0.10, 14, Color.WHITE)
	_cyl(t, "warn", Vector3(0.0, 4.18, -0.95), 2.03, 2.03, 0.10, 14, Color.WHITE)
	_cyl(t, "cool", Vector3(0.0, 1.40, -0.95), 2.72, 2.72, 0.10, 12, Color.WHITE)
	# Strebepfeiler rundum + Eiskruste.
	for k in 6:
		var a := -PI * 0.5 + (float(k) - 2.5) * 0.55
		var bx := cos(a) * 2.28
		var bz := -0.95 + sin(a) * 2.28
		_box(t, "metal", Vector3(bx, 1.95, bz), Vector3(0.58, 2.50, 0.82), stone_l, Basis(Vector3.UP, -a + PI * 0.5))
		if k % 2 == 0:
			_spire(t, "ice", Vector3(cos(a) * 2.85, 0.0, -0.95 + sin(a) * 2.85), 0.48, 3.40, ice_l, 0.0, cos(a) * 0.14)
	# Zinnenkranz und Turmspitze.
	_cyl(t, "metal", Vector3(0.0, 4.55, -0.95), 2.30, 2.05, 0.42, 12, stone_l)
	for k in 10:
		var a2 := TAU * float(k) / 10.0
		_box(t, "metal", Vector3(cos(a2) * 2.02, 5.05, -0.95 + sin(a2) * 2.02), Vector3(0.62, 0.56, 0.46), stone_l, Basis(Vector3.UP, -a2 + PI * 0.5))
	_cyl(t, "metal", Vector3(0.0, 5.60, -0.95), 1.25, 1.62, 1.20, 12, stone)
	_cyl(t, "dark", Vector3(0.0, 6.22, -0.95), 1.40, 1.40, 0.22, 12, dark)
	_cyl(t, "metal", Vector3(0.0, 7.20, -0.95), 0.10, 1.18, 1.78, 12, Color(0.24, 0.31, 0.42))
	_spire(t, "ice", Vector3(0.0, 7.95, -0.95), 0.36, 1.50, ice_l, 0.0, 0.0)
	_box(t, "warn", Vector3(0.0, 9.52, -0.95), Vector3(0.14, 0.14, 0.14), Color.WHITE)
	_blob(t, "snow", Vector3(0.0, 5.90, -1.35), Vector3(1.28, 0.26, 1.05), Color(0.90, 0.94, 0.99), 10, 4)
	# Gepanzertes Blasttor vorn.
	_box(t, "metal", Vector3(0.0, 1.80, 0.62), Vector3(3.10, 3.20, 0.80), stone_l)
	_box(t, "dark", Vector3(0.0, 1.78, 1.04), Vector3(2.34, 2.86, 0.12), dark)
	_box(t, "metal", Vector3(0.0, 1.70, 1.11), Vector3(2.10, 2.58, 0.10), Color(0.32, 0.39, 0.50))
	_box(t, "dark", Vector3(0.0, 1.70, 1.17), Vector3(0.12, 2.52, 0.07), dark)
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		_box(t, "dark", Vector3(side * 0.50, 1.70, 1.17), Vector3(0.14, 2.46, 0.07), stone_l, Basis(Vector3.BACK, side * 0.55))
		_box(t, "warn", Vector3(side * 1.22, 2.10, 1.10), Vector3(0.14, 1.10, 0.08), Color.WHITE)
		_box(t, "warn", Vector3(side * 1.22, 0.85, 1.10), Vector3(0.14, 0.66, 0.08), Color.WHITE)
	for k in 10:
		var hx := (float(k) + 0.5) / 10.0 * 2.20 - 1.10
		_box(t, "metal", Vector3(hx, 0.40, 1.14), Vector3(0.22, 0.16, 0.05), Color(1.0, 0.76, 0.26) if k % 2 == 0 else dark)
	_box(t, "warn", Vector3(0.0, 3.04, 1.10), Vector3(1.76, 0.10, 0.05), Color.WHITE)
	# Eiszapfen am Torhaus.
	for k in 9:
		var ix := -1.90 + float(k) * 0.475
		var il := 0.42 + 0.26 * float(k % 3)
		_cyl(t, "ice", Vector3(ix, 3.46 - il * 0.5, 0.96), 0.085, 0.012, il, 5, ice_l)
	# Kisten, Fässer und Schneewehen.
	_crate(t, Vector3(-2.75, 0.34, 1.50), Vector3(0.82, 0.68, 0.84), Color(0.44, 0.36, 0.28), 0.2)
	_crate(t, Vector3(-2.70, 0.96, 1.50), Vector3(0.64, 0.54, 0.66), Color(0.50, 0.40, 0.30), -0.15)
	_barrel(t, Vector3(2.75, 0.0, 1.60), 0.25, 0.68, Color(0.32, 0.42, 0.52))
	_blob(t, "snow", Vector3(2.95, 0.20, 1.75), Vector3(1.25, 0.46, 0.82), Color(0.90, 0.94, 0.99))
	_blob(t, "snow", Vector3(-3.20, 0.16, 1.80), Vector3(1.05, 0.40, 0.72), Color(0.90, 0.94, 0.99))
