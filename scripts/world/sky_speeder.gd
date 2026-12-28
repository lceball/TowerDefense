class_name SkySpeeder
extends Node3D
const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
## Snowspeeder im Low-Poly-Stil, der weit über Hoth seine Runde dreht (Atmosphäre,
## keine Spielmechanik): facettierter Rumpf mit spitzer Nase und Luftansaugern,
## verglaster Kanzel mit Rahmen, zwei gepfeilten Flügeln mit orangefarbenen Streifen,
## Luftbremsen, facettierten Kanonen, Harpunen-Kanone und Zwillings-Triebwerken.

@export var orbit_center := Vector3(0.0, 0.0, -14.0)
@export var orbit_radius_x := 30.0
@export var orbit_radius_z := 15.0
@export var altitude := 15.5
@export var angular_speed := 0.16
@export var phase := 0.0
@export var bob_amount := 1.1

var _time := 0.0


func _ready() -> void:
	_build()
	_update_pose()


func _process(delta: float) -> void:
	_time += delta
	_update_pose()


## Rumpfabschnitt zwischen zwei Querschnitten (Low-Poly-Loft in der YZ-Ebene).
## cx verschiebt den Abschnitt seitlich (z. B. für Flügelspitzen-Pods und Kanonengehäuse).
static func _loft(st: SurfaceTool, z0: float, w0: float, top0: float, bot0: float, z1: float, w1: float, top1: float, bot1: float, col_top: Color, col_side: Color, col_bot: Color, cap_front: bool = false, cap_back: bool = false, cx: float = 0.0) -> void:
	HothGeometry.add_quad(st, Vector3(cx - w0, top0, z0), Vector3(cx + w0, top0, z0), Vector3(cx + w1, top1, z1), Vector3(cx - w1, top1, z1), col_top, Vector3(0.0, 1.0, 0.0))
	HothGeometry.add_quad(st, Vector3(cx - w0, bot0, z0), Vector3(cx - w1, bot1, z1), Vector3(cx + w1, bot1, z1), Vector3(cx + w0, bot0, z0), col_bot, Vector3(0.0, -1.0, 0.0))
	HothGeometry.add_quad(st, Vector3(cx - w0, bot0, z0), Vector3(cx - w0, top0, z0), Vector3(cx - w1, top1, z1), Vector3(cx - w1, bot1, z1), col_side, Vector3(-1.0, 0.0, 0.0))
	HothGeometry.add_quad(st, Vector3(cx + w0, bot0, z0), Vector3(cx + w1, bot1, z1), Vector3(cx + w1, top1, z1), Vector3(cx + w0, top0, z0), col_side, Vector3(1.0, 0.0, 0.0))
	if cap_front:
		HothGeometry.add_quad(st, Vector3(cx - w0, bot0, z0), Vector3(cx + w0, bot0, z0), Vector3(cx + w0, top0, z0), Vector3(cx - w0, top0, z0), col_side, Vector3(0.0, 0.0, -1.0))
	if cap_back:
		HothGeometry.add_quad(st, Vector3(cx - w1, bot1, z1), Vector3(cx - w1, top1, z1), Vector3(cx + w1, top1, z1), Vector3(cx + w1, bot1, z1), col_side, Vector3(0.0, 0.0, 1.0))


func _add_mesh(node_name: String, st: SurfaceTool, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = HothGeometry.commit(st, mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _build() -> void:
	# Ein Low-Poly-Material; die Farben kommen aus den Vertexfarben (Facetten-Malstil).
	var paint := SurfaceLibrary.create("speeder_lp", {
		"base_color": Color(1.0, 1.0, 1.0), "metallic_base": 0.24, "roughness_base": 0.56,
		"snow_amount": 0.0, "frost": 0.20, "grime": 0.14,
		"facet_tint": 0.22, "facet_edge": 0.34, "facet_chip": 0.06,
	})
	var body := Color(0.80, 0.84, 0.89)
	var body_top := Color(0.90, 0.93, 0.96)
	var body_side := Color(0.68, 0.73, 0.81)
	var belly := Color(0.42, 0.48, 0.57)
	var dark := Color(0.22, 0.27, 0.35)
	var deep := Color(0.13, 0.17, 0.24)
	var metal := Color(0.38, 0.43, 0.51)
	var orange := Color(0.90, 0.46, 0.18)
	var glass_top := Color(0.16, 0.30, 0.46)
	var glass_side := Color(0.08, 0.16, 0.28)
	var axis_z := Basis(Vector3(1.0, 0.0, 0.0), PI * 0.5)

	# --- Rumpf (Nase zeigt in -Z-Richtung) ------------------------------------------
	var fus := HothGeometry.begin()
	_loft(fus, -1.46, 0.06, -0.02, -0.07, -1.12, 0.24, 0.085, -0.125, body_top, body, belly, true, false)
	_loft(fus, -1.12, 0.24, 0.085, -0.125, -0.52, 0.37, 0.17, -0.165, body_top, body, belly)
	_loft(fus, -0.52, 0.37, 0.17, -0.165, 0.30, 0.43, 0.225, -0.175, body_top, body, belly)
	_loft(fus, 0.30, 0.43, 0.225, -0.175, 0.92, 0.40, 0.20, -0.145, body_top, body_side, belly)
	_loft(fus, 0.92, 0.40, 0.20, -0.145, 1.14, 0.29, 0.13, -0.10, body_side, body_side, belly, false, true)
	# Seitliche Luftansauger und Rumpfschienen.
	for sx in [-1.0, 1.0]:
		var s: float = float(sx)
		HothGeometry.add_box(fus, Vector3(s * 0.395, 0.02, -0.20), Vector3(0.11, 0.14, 0.38), dark)
		HothGeometry.add_box(fus, Vector3(s * 0.445, 0.02, -0.36), Vector3(0.05, 0.10, 0.06), body_side)
		HothGeometry.add_box(fus, Vector3(s * 0.25, -0.185, 0.72), Vector3(0.09, 0.05, 0.48), dark)
		HothGeometry.add_box(fus, Vector3(s * 0.20, -0.135, -0.48), Vector3(0.06, 0.09, 0.32), dark)
		HothGeometry.add_box(fus, Vector3(s * 0.455, 0.09, 0.36), Vector3(0.06, 0.16, 0.52), body_side)
	# Kanzelrahmen (Seitenholme und Bügel).
	for sx in [-1.0, 1.0]:
		HothGeometry.add_box(fus, Vector3(float(sx) * 0.225, 0.27, -0.18), Vector3(0.045, 0.05, 0.86), body_top)
	HothGeometry.add_box(fus, Vector3(0.0, 0.35, -0.37), Vector3(0.34, 0.035, 0.05), body_top)
	HothGeometry.add_box(fus, Vector3(0.0, 0.362, -0.10), Vector3(0.40, 0.035, 0.05), body_top)
	HothGeometry.add_box(fus, Vector3(0.0, 0.292, 0.20), Vector3(0.30, 0.035, 0.05), body_top)
	_add_mesh("Fuselage", fus, paint)

	# --- Kanzel (facettiertes Glas) --------------------------------------------------
	var can := HothGeometry.begin()
	_loft(can, -0.66, 0.07, 0.20, 0.15, -0.34, 0.215, 0.34, 0.14, glass_top, glass_side, glass_side, true, false)
	_loft(can, -0.34, 0.215, 0.34, 0.14, 0.06, 0.235, 0.355, 0.14, glass_top, glass_side, glass_side)
	_loft(can, 0.06, 0.235, 0.355, 0.14, 0.26, 0.15, 0.25, 0.15, glass_top, glass_side, glass_side, false, true)
	_add_mesh("Canopy", can, paint)

	# --- Flügel: gepfeilte Facettenflächen mit Spitzen-Pod und Kanone ---------------
	var wing_top := func(x: float, z: float) -> float:
		var ax := clampf((absf(x) - 0.30) / 1.14, 0.0, 1.0)
		var z_le := lerpf(-0.50, -0.24, ax)
		var z_te := lerpf(0.66, 0.44, ax)
		return lerpf(lerpf(0.095, 0.141, ax), lerpf(0.075, 0.121, ax), clampf((z - z_le) / (z_te - z_le), 0.0, 1.0))
	var wing_bottom := func(x: float, z: float) -> float:
		var ax := clampf((absf(x) - 0.30) / 1.14, 0.0, 1.0)
		var z_le := lerpf(-0.50, -0.24, ax)
		var z_te := lerpf(0.66, 0.44, ax)
		return lerpf(lerpf(0.015, 0.089, ax), lerpf(-0.005, 0.069, ax), clampf((z - z_le) / (z_te - z_le), 0.0, 1.0))

	var wings := HothGeometry.begin()
	for sx in [-1.0, 1.0]:
		var s2: float = float(sx)
		var r_le := Vector3(s2 * 0.30, 0.055, -0.50)
		var r_te := Vector3(s2 * 0.30, 0.035, 0.66)
		var t_le := Vector3(s2 * 1.44, 0.115, -0.24)
		var t_te := Vector3(s2 * 1.44, 0.095, 0.44)
		var hr := 0.040
		var ht := 0.026
		# Ober- und Unterseite
		HothGeometry.add_quad(wings, r_le + Vector3(0.0, hr, 0.0), r_te + Vector3(0.0, hr, 0.0), t_te + Vector3(0.0, ht, 0.0), t_le + Vector3(0.0, ht, 0.0), body_top, Vector3(0.0, 1.0, 0.0))
		HothGeometry.add_quad(wings, r_le - Vector3(0.0, hr, 0.0), t_le - Vector3(0.0, ht, 0.0), t_te - Vector3(0.0, ht, 0.0), r_te - Vector3(0.0, hr, 0.0), body_side, Vector3(0.0, -1.0, 0.0))
		# Vorderkante, Hinterkante, Spitze und Wurzel
		HothGeometry.add_quad(wings, r_le - Vector3(0.0, hr, 0.0), r_le + Vector3(0.0, hr, 0.0), t_le + Vector3(0.0, ht, 0.0), t_le - Vector3(0.0, ht, 0.0), dark, Vector3(0.0, 0.0, -1.0))
		HothGeometry.add_quad(wings, r_te - Vector3(0.0, hr, 0.0), t_te - Vector3(0.0, ht, 0.0), t_te + Vector3(0.0, ht, 0.0), r_te + Vector3(0.0, hr, 0.0), body_side, Vector3(0.0, 0.0, 1.0))
		HothGeometry.add_quad(wings, t_le - Vector3(0.0, ht, 0.0), t_le + Vector3(0.0, ht, 0.0), t_te + Vector3(0.0, ht, 0.0), t_te - Vector3(0.0, ht, 0.0), body_side, Vector3(s2, 0.0, 0.0))
		HothGeometry.add_quad(wings, r_le - Vector3(0.0, hr, 0.0), r_te - Vector3(0.0, hr, 0.0), r_te + Vector3(0.0, hr, 0.0), r_le + Vector3(0.0, hr, 0.0), body_side, Vector3(-s2, 0.0, 0.0))
		# Flügelspitzen-Pod als facettierter Loft (verjüngt vorn und hinten) mit oranger Kappe.
		var px := s2 * 1.43
		_loft(wings, -0.34, 0.045, 0.140, 0.090, -0.26, 0.075, 0.168, 0.062, body_side, dark, dark, false, false, px)
		_loft(wings, -0.26, 0.075, 0.168, 0.062, -0.10, 0.085, 0.178, 0.052, body_top, dark, dark, false, false, px)
		_loft(wings, -0.10, 0.085, 0.178, 0.052, 0.20, 0.085, 0.176, 0.054, body_top, dark, dark, false, false, px)
		_loft(wings, 0.20, 0.085, 0.176, 0.054, 0.34, 0.045, 0.145, 0.085, body_side, dark, dark, false, true, px)
		_loft(wings, -0.42, 0.026, 0.130, 0.100, -0.34, 0.046, 0.142, 0.088, orange, orange, orange, true, false, px)
		# Kanonenbehälter als facettierter Loft mit Lauf und Mündungsring.
		var gx := s2 * 1.33
		_loft(wings, -0.60, 0.030, 0.122, 0.078, -0.50, 0.048, 0.148, 0.052, body_side, body_side, dark, true, false, gx)
		_loft(wings, -0.50, 0.048, 0.148, 0.052, -0.34, 0.062, 0.160, 0.042, body_side, body_side, dark, false, false, gx)
		_loft(wings, -0.34, 0.062, 0.160, 0.042, -0.26, 0.055, 0.152, 0.050, body_side, body_side, dark, false, true, gx)
		HothGeometry.add_cyl(wings, Vector3(s2 * 1.33, 0.10, -0.86), 0.028, 0.042, 0.62, 6, dark, axis_z)
		HothGeometry.add_cyl(wings, Vector3(s2 * 1.33, 0.10, -1.19), 0.046, 0.050, 0.07, 6, metal, axis_z)
	_add_mesh("Wings", wings, paint)

	# --- Orange Markierungen (Nase, Flügeloberseite, Flügelunterseite) ---------------
	var stripes := HothGeometry.begin()
	HothGeometry.add_quad(stripes, Vector3(-0.244, 0.098, -1.10), Vector3(0.244, 0.098, -1.10), Vector3(0.30, 0.135, -0.84), Vector3(-0.30, 0.135, -0.84), orange, Vector3(0.0, 1.0, 0.0))
	for sx in [-1.0, 1.0]:
		var s3: float = float(sx)
		var xa := s3 * 0.62
		var xb := s3 * 1.22
		var za := -0.13
		var zb := 0.11
		# Oberseite (leicht über der Fläche)
		HothGeometry.add_quad(stripes,
			Vector3(xa, float(wing_top.call(xa, za)) + 0.014, za), Vector3(xa, float(wing_top.call(xa, zb)) + 0.014, zb),
			Vector3(xb, float(wing_top.call(xb, zb)) + 0.014, zb), Vector3(xb, float(wing_top.call(xb, za)) + 0.014, za),
			orange, Vector3(0.0, 1.0, 0.0))
		# Unterseite (leicht unter der Fläche)
		HothGeometry.add_quad(stripes,
			Vector3(xa, float(wing_bottom.call(xa, za)) - 0.014, za), Vector3(xb, float(wing_bottom.call(xb, za)) - 0.014, za),
			Vector3(xb, float(wing_bottom.call(xb, zb)) - 0.014, zb), Vector3(xa, float(wing_bottom.call(xa, zb)) - 0.014, zb),
			orange, Vector3(0.0, -1.0, 0.0))
	_add_mesh("Stripes", stripes, paint)

	# --- Luftbremsen (hochgestellte Klappen mit Scharnier) ---------------------------
	var brakes := HothGeometry.begin()
	for sx in [-1.0, 1.0]:
		var s4: float = float(sx)
		HothGeometry.add_box(brakes, Vector3(s4 * 0.94, 0.135, 0.36), Vector3(0.48, 0.045, 0.05), body_side)
		HothGeometry.add_box_basis(brakes, Vector3(s4 * 0.94, 0.205, 0.47), Vector3(0.44, 0.025, 0.24), dark, Basis(Vector3(1.0, 0.0, 0.0), deg_to_rad(-34.0)))
		# Kühlrippen auf der Klappe
		HothGeometry.add_box_basis(brakes, Vector3(s4 * 0.94, 0.212, 0.47), Vector3(0.06, 0.035, 0.25), metal, Basis(Vector3(1.0, 0.0, 0.0), deg_to_rad(-34.0)))
	_add_mesh("AirBrakes", brakes, paint)

	# --- Zwillings-Triebwerke, Harpunen-Kanone und Heckdetails ------------------------
	var eng := HothGeometry.begin()
	for sx in [-1.0, 1.0]:
		var s5: float = float(sx)
		HothGeometry.add_cyl(eng, Vector3(s5 * 0.18, 0.03, 0.99), 0.12, 0.15, 0.44, 8, metal, axis_z)
		HothGeometry.add_cyl(eng, Vector3(s5 * 0.18, 0.03, 1.19), 0.145, 0.155, 0.06, 8, dark, axis_z)
		HothGeometry.add_cyl(eng, Vector3(s5 * 0.18, 0.03, 1.225), 0.10, 0.125, 0.04, 8, deep, axis_z)
		HothGeometry.add_box(eng, Vector3(s5 * 0.18, 0.115, 0.78), Vector3(0.05, 0.05, 0.30), dark)
	# Harpunen-Kanone auf dem Heck
	HothGeometry.add_cyl(eng, Vector3(0.0, 0.215, 0.72), 0.09, 0.12, 0.18, 8, metal)
	HothGeometry.add_box(eng, Vector3(0.0, 0.215, 0.72), Vector3(0.24, 0.05, 0.16), dark)
	HothGeometry.add_cyl(eng, Vector3(0.0, 0.225, 0.96), 0.035, 0.05, 0.44, 6, dark, axis_z)
	HothGeometry.add_cyl(eng, Vector3(0.0, 0.225, 1.19), 0.055, 0.04, 0.08, 6, metal, axis_z)
	_add_mesh("EnginesBlock", eng, paint)

	# --- Triebwerksleuchten ----------------------------------------------------------
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.66, 0.36)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.60, 0.32)
	glow.emission_energy_multiplier = 2.4
	glow.roughness = 0.4
	glow.disable_fog = true
	for sx in [-1.0, 1.0]:
		var s6: float = float(sx)
		var mi := MeshInstance3D.new()
		mi.name = "EngineGlow%+.0f" % s6
		mi.mesh = HothGeometry.build_icosphere_mesh(0.075, 1)
		mi.material_override = glow
		mi.position = Vector3(s6 * 0.18, 0.03, 1.28)
		mi.scale = Vector3(1.0, 1.0, 1.9)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _update_pose() -> void:
	var angle := phase + _time * angular_speed
	var pos := orbit_center + Vector3(
		cos(angle) * orbit_radius_x,
		altitude + sin(angle * 2.0 + phase) * bob_amount,
		sin(angle) * orbit_radius_z
	)
	var vel := Vector3(
		-sin(angle) * orbit_radius_x * angular_speed,
		cos(angle * 2.0 + phase) * 2.0 * angular_speed * bob_amount,
		cos(angle) * orbit_radius_z * angular_speed
	)
	global_position = pos
	var dir := vel.normalized()
	if dir.length_squared() > 0.5:
		var target := pos + dir
		if pos.distance_to(target) > 0.01:
			look_at(target, Vector3.UP)
			rotate_object_local(Vector3.FORWARD, 0.38 * signf(angular_speed))
			rotate_object_local(Vector3.RIGHT, 0.12)


func get_current_speed() -> float:
	return angular_speed
