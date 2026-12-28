class_name EventVisuals
extends Node3D
## Welt-Visuals für dynamische Ereignisse (Phase 2): Versorgungsshuttle (fliegt ein,
## schwebt über dem Landefeld, fliegt wieder aus) und instabile Eisfläche (leuchtendes
## Eisfeld mit Ringen und Eiskristallen auf der Route). Beide werden nur bei Bedarf
## gebaut und danach wieder ausgeblendet – keine dauerhaften Hindernisse, keine
## Änderung an Pfaden oder Kollisionen.

const SUPPLY_PAD := Vector3(-3.5, 0.0, 0.0)
const SUPPLY_APPROACH := Vector3(-25.0, 13.0, 16.0)
const SUPPLY_HOVER_HEIGHT := 2.7
const SUPPLY_IN_TIME := 1.5
const SUPPLY_OUT_TIME := 1.2

var _supply_node: Node3D = null
var _supply_beam: MeshInstance3D = null
var _supply_pad_ring: MeshInstance3D = null
var _supply_state: String = "idle"
var _supply_time: float = 0.0
var _supply_hold: float = 0.0
var _supply_travel: float = 0.0

var _ice_node: Node3D = null
var _ice_disc_mat: StandardMaterial3D = null
var _ice_ring_mat: StandardMaterial3D = null
var _ice_center := Vector2.ZERO
var _ice_radius: float = 3.2
var _ice_time: float = 0.0
var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	_update_supply(delta)
	_update_ice(delta)


func reset() -> void:
	_supply_state = "idle"
	_supply_time = 0.0
	_supply_hold = 0.0
	_supply_travel = 0.0
	if _supply_node != null:
		_supply_node.visible = false
	if _supply_beam != null:
		_supply_beam.visible = false
	if _supply_pad_ring != null:
		_supply_pad_ring.visible = false
	_ice_node = null
	_ice_disc_mat = null
	_ice_ring_mat = null
	_ice_center = Vector2.ZERO
	_ice_time = 0.0


# --- Versorgungsschiff ---------------------------------------------------------------

## Startet den Anflug; `duration` ist die gesamte Wirkdauer des Ereignisses. Das Shuttle
## bleibt bis kurz vor Ende über dem Landefeld und fliegt dann aus dem Bild.
func play_supply(duration: float) -> void:
	_ensure_supply_nodes()
	_supply_state = "in"
	_supply_time = 0.0
	_supply_travel = 0.0
	_supply_hold = maxf(0.0, duration - SUPPLY_IN_TIME - SUPPLY_OUT_TIME)
	_supply_node.visible = true
	_supply_node.position = SUPPLY_APPROACH
	_supply_node.scale = Vector3.ONE * 1.15
	_supply_node.rotation = Vector3(0.0, -0.5, 0.22)
	_supply_beam.visible = false
	_supply_pad_ring.visible = true


func stop_supply(instant: bool = false) -> void:
	if _supply_node == null:
		_supply_state = "idle"
		return
	if instant:
		_supply_state = "idle"
		_supply_node.visible = false
		_supply_beam.visible = false
		_supply_pad_ring.visible = false
	elif _supply_state != "idle" and _supply_state != "out":
		_supply_state = "out"
		_supply_travel = 0.0


func is_supply_active() -> bool:
	return _supply_state != "idle" and _supply_node != null and _supply_node.visible


func get_supply_state() -> String:
	return _supply_state


func get_supply_ship_node() -> Node3D:
	return _supply_node


func _update_supply(delta: float) -> void:
	if _supply_node == null or _supply_state == "idle":
		return
	_supply_time += delta
	match _supply_state:
		"in":
			_supply_travel += delta
			var t := clampf(_supply_travel / SUPPLY_IN_TIME, 0.0, 1.0)
			var eased := 1.0 - pow(1.0 - t, 3.0)
			var target := SUPPLY_PAD + Vector3(0.0, SUPPLY_HOVER_HEIGHT, 0.0)
			_supply_node.position = SUPPLY_APPROACH.lerp(target, eased)
			_supply_node.rotation.z = lerpf(0.22, 0.0, eased)
			_supply_node.rotation.y = lerpf(-0.5, 0.0, eased)
			_supply_beam.visible = t > 0.72
			_supply_beam.scale = Vector3(1.0, maxf(0.05, eased), 1.0)
			if t >= 1.0:
				_supply_state = "hold"
				_supply_travel = 0.0
		"hold":
			_supply_travel += delta
			var bob := 0.12 * sin(_supply_time * 2.2)
			_supply_node.position = SUPPLY_PAD + Vector3(0.0, SUPPLY_HOVER_HEIGHT + bob, 0.0)
			_supply_node.rotation.y = 0.05 * sin(_supply_time * 1.3)
			_supply_beam.visible = true
			_supply_beam.scale = Vector3(1.0, 1.0, 1.0)
			if _supply_travel >= _supply_hold:
				_supply_state = "out"
				_supply_travel = 0.0
		"out":
			_supply_travel += delta
			var t2 := clampf(_supply_travel / SUPPLY_OUT_TIME, 0.0, 1.0)
			var eased2 := t2 * t2
			var start := SUPPLY_PAD + Vector3(0.0, SUPPLY_HOVER_HEIGHT, 0.0)
			_supply_node.position = start.lerp(SUPPLY_APPROACH + Vector3(6.0, 6.0, 4.0), eased2)
			_supply_node.rotation.z = lerpf(0.0, -0.28, eased2)
			_supply_beam.visible = false
			if t2 >= 1.0:
				_supply_state = "idle"
				_supply_node.visible = false
				_supply_pad_ring.visible = false


func _ensure_supply_nodes() -> void:
	if _supply_node != null:
		return
	# Landefeld-Markierung (nur sichtbar, solange das Ereignis läuft).
	_supply_pad_ring = MeshInstance3D.new()
	_supply_pad_ring.name = "SupplyPadRing"
	_supply_pad_ring.mesh = HothGeometry.build_ring_mesh(0.80, 1.0, 36, 0.0, 0)
	var pad_mat := StandardMaterial3D.new()
	pad_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pad_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pad_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pad_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pad_mat.albedo_color = Color(1.0, 0.82, 0.36, 0.75)
	pad_mat.disable_receive_shadows = true
	_supply_pad_ring.material_override = pad_mat
	_supply_pad_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_supply_pad_ring.scale = Vector3(1.55, 1.0, 1.55)
	_supply_pad_ring.position = SUPPLY_PAD + Vector3(0.0, 0.985, 0.0)
	_supply_pad_ring.visible = false
	add_child(_supply_pad_ring)

	# Sammelstrahl (additiv, vom Shuttle zum Landefeld).
	_supply_beam = MeshInstance3D.new()
	_supply_beam.name = "SupplyBeam"
	_supply_beam.mesh = HothGeometry.build_cyl_mesh(0.42, 0.62, SUPPLY_HOVER_HEIGHT - 0.35, 10)
	var beam_mat := StandardMaterial3D.new()
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_mat.albedo_color = Color(1.0, 0.80, 0.38, 0.22)
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mat.disable_receive_shadows = true
	_supply_beam.material_override = beam_mat
	_supply_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_supply_beam.position = SUPPLY_PAD + Vector3(0.0, (SUPPLY_HOVER_HEIGHT - 0.35) * 0.5 + 0.05, 0.0)
	_supply_beam.visible = false
	add_child(_supply_beam)

	# Low-Poly-Versorgungsshuttle: verjüngter Facettenrumpf, Glasanzel, Keilflügel,
	# facettierte Spitzen-Pods, Sechskant-Gondeln, Keil-Heckflosse und Landestützen.
	var ship := Node3D.new()
	ship.name = "SupplyShuttle"
	var hull_st := HothGeometry.begin()
	var hull_col := Color(0.62, 0.70, 0.78)
	var hull_top := Color(0.74, 0.80, 0.86)
	var hull_dark := Color(0.30, 0.37, 0.46)
	var accent_col := Color(1.0, 0.64, 0.26)
	var glass_col := Color(0.36, 0.62, 0.82)
	# Rumpf (längs X): von der Nase bis zum Heck verjüngte Facettenschalen.
	_shuttle_loft_x(hull_st, 2.00, 0.16, 0.02, -0.08, 1.55, 0.46, 0.30, -0.24, hull_top, hull_col, hull_dark, true, false)
	_shuttle_loft_x(hull_st, 1.55, 0.46, 0.30, -0.24, 0.85, 0.58, 0.40, -0.34, hull_top, hull_col, hull_dark)
	_shuttle_loft_x(hull_st, 0.85, 0.58, 0.40, -0.34, -0.30, 0.66, 0.38, -0.36, hull_top, hull_col, hull_dark)
	_shuttle_loft_x(hull_st, -0.30, 0.66, 0.38, -0.36, -1.05, 0.54, 0.32, -0.30, hull_col, hull_col, hull_dark)
	_shuttle_loft_x(hull_st, -1.05, 0.54, 0.32, -0.30, -1.55, 0.34, 0.22, -0.18, hull_dark, hull_dark, hull_dark, false, true)
	# Cockpitkanzel vorn: facettiertes Glas, in die Rumpfoberseite eingelassen.
	_shuttle_loft_x(hull_st, 1.50, 0.20, 0.36, 0.20, 1.18, 0.34, 0.55, 0.24, glass_col, glass_col, glass_col, true, false)
	_shuttle_loft_x(hull_st, 1.18, 0.34, 0.55, 0.24, 0.72, 0.40, 0.58, 0.28, glass_col, glass_col, glass_col)
	_shuttle_loft_x(hull_st, 0.72, 0.40, 0.58, 0.28, 0.52, 0.30, 0.42, 0.30, glass_col, glass_col, glass_col, false, true)
	for side in [-1.0, 1.0]:
		var s: float = float(side)
		# Gepfeilte Keilflügel mit leichter V-Stellung.
		_shuttle_wing(hull_st, s, hull_top, hull_col, hull_dark)
		# Flügelspitzen-Pod (orange, facettiert, vorn und hinten verjüngt).
		_shuttle_loft_x(hull_st, -1.05, 0.07, 0.31, 0.23, -0.85, 0.17, 0.46, 0.12, accent_col, accent_col, hull_dark, true, false, s * 2.02)
		_shuttle_loft_x(hull_st, -0.85, 0.17, 0.46, 0.12, -0.25, 0.17, 0.46, 0.12, accent_col, accent_col, hull_dark, false, false, s * 2.02)
		_shuttle_loft_x(hull_st, -0.25, 0.17, 0.46, 0.12, -0.05, 0.06, 0.34, 0.22, accent_col, accent_col, hull_dark, false, true, s * 2.02)
		# Landestützen mit facettiertem Fuß.
		HothGeometry.add_cyl(hull_st, Vector3(0.45, -0.52, s * 0.62), 0.07, 0.08, 0.42, 6, hull_dark)
		HothGeometry.add_cyl(hull_st, Vector3(0.45, -0.745, s * 0.62), 0.24, 0.25, 0.09, 6, hull_dark, Basis.from_scale(Vector3(0.80, 1.0, 0.52)))
		# Triebwerksgondeln hinten (Sechskant-Facetten).
		HothGeometry.add_cyl(hull_st, Vector3(-1.42, 0.02, s * 0.78), 0.26, 0.30, 0.85, 6, hull_dark, Basis(Vector3.BACK, PI * 0.5))
	# Heckflosse als Keil.
	_shuttle_tail_fin(hull_st, hull_col, hull_dark)
	var hull_mi := MeshInstance3D.new()
	hull_mi.name = "Hull"
	hull_mi.mesh = HothGeometry.commit(hull_st)
	var hull_mat := StandardMaterial3D.new()
	hull_mat.vertex_color_use_as_albedo = true
	hull_mat.roughness = 0.45
	hull_mat.metallic = 0.35
	hull_mi.material_override = hull_mat
	hull_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	ship.add_child(hull_mi)
	# Leuchtende Triebwerke.
	var glow_st := HothGeometry.begin()
	for side in [-1.0, 1.0]:
		HothGeometry.add_cyl(glow_st, Vector3(-1.87, 0.02, float(side) * 0.78), 0.02, 0.22, 0.22, 8, Color.WHITE, Basis(Vector3.BACK, -PI * 0.5))
	var glow_mi := MeshInstance3D.new()
	glow_mi.name = "Engines"
	glow_mi.mesh = HothGeometry.commit(glow_st)
	var glow_mat := StandardMaterial3D.new()
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.albedo_color = Color(0.55, 0.85, 1.0)
	glow_mat.emission_enabled = true
	glow_mat.emission = Color(0.50, 0.82, 1.0)
	glow_mat.emission_energy_multiplier = 3.0
	glow_mi.material_override = glow_mat
	glow_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ship.add_child(glow_mi)
	ship.visible = false
	add_child(ship)
	_supply_node = ship


# --- Instabile Eisfläche ---------------------------------------------------------------

## Zeigt das Eisfeld an der festen Zone (Mittelpunkt + Radius) auf der Route.
func play_ice(zone: Dictionary, radius: float) -> void:
	stop_ice()
	var center: Vector2 = zone.get("center", Vector2.ZERO)
	_ice_center = center
	_ice_radius = maxf(1.5, radius)
	_ice_time = 0.0
	var root := Node3D.new()
	root.name = "IceInstabilityZone"
	root.position = Vector3(center.x, 0.0, center.y)
	add_child(root)
	_ice_node = root

	# Leuchtende Eisdecke (flache Scheibe über der Fahrbahn, leicht transparent).
	var disc := MeshInstance3D.new()
	disc.name = "IceField"
	disc.mesh = HothGeometry.build_cyl_mesh(_ice_radius, _ice_radius, 0.02, 12)
	_ice_disc_mat = StandardMaterial3D.new()
	_ice_disc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ice_disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ice_disc_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ice_disc_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ice_disc_mat.albedo_color = Color(0.42, 0.80, 1.0, 0.30)
	_ice_disc_mat.disable_receive_shadows = true
	disc.material_override = _ice_disc_mat
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.position = Vector3(0.0, 0.055, 0.0)
	root.add_child(disc)

	# Zwei konzentrische Leuchtringe als klare Begrenzung.
	var ring_st := HothGeometry.begin()
	_ice_ring_mat = StandardMaterial3D.new()
	_ice_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ice_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ice_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ice_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ice_ring_mat.albedo_color = Color(0.55, 0.90, 1.0, 0.85)
	_ice_ring_mat.disable_receive_shadows = true
	for ring_def in [[0.93, 1.0], [0.55, 0.62]]:
		var ring := MeshInstance3D.new()
		ring.mesh = HothGeometry.build_ring_mesh(float(ring_def[0]), float(ring_def[1]), 40, 0.0, 0)
		ring.material_override = _ice_ring_mat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.scale = Vector3(_ice_radius, 1.0, _ice_radius)
		ring.position = Vector3(0.0, 0.075, 0.0)
		root.add_child(ring)

	# Aufsteigende Eiskristalle im Feld (deutlich sichtbar, rein visuell).
	var crystal_st := HothGeometry.begin()
	var crystal_mat := StandardMaterial3D.new()
	crystal_mat.albedo_color = Color(0.62, 0.88, 1.0)
	crystal_mat.emission_enabled = true
	crystal_mat.emission = Color(0.40, 0.78, 1.0)
	crystal_mat.emission_energy_multiplier = 1.5
	crystal_mat.roughness = 0.2
	var rng := RandomNumberGenerator.new()
	rng.seed = 7719
	for i in 9:
		var ang := TAU * float(i) / 9.0 + rng.randf_range(-0.18, 0.18)
		var dist := _ice_radius * rng.randf_range(0.42, 0.82)
		var cpos := Vector3(cos(ang) * dist, 0.0, sin(ang) * dist)
		var h := rng.randf_range(0.55, 1.15)
		var tilt := Basis(Vector3.RIGHT, rng.randf_range(-0.22, 0.22)) * Basis(Vector3.BACK, rng.randf_range(-0.22, 0.22))
		HothGeometry.add_cyl(crystal_st, cpos + Vector3(0.0, h * 0.42, 0.0), 0.03, rng.randf_range(0.10, 0.17), h, 5, Color.WHITE, tilt)
	var crystals := MeshInstance3D.new()
	crystals.name = "IceCrystals"
	crystals.mesh = HothGeometry.commit(crystal_st)
	crystals.material_override = crystal_mat
	crystals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(crystals)


func stop_ice() -> void:
	if _ice_node != null and is_instance_valid(_ice_node):
		_ice_node.queue_free()
	_ice_node = null
	_ice_disc_mat = null
	_ice_ring_mat = null
	_ice_time = 0.0


func is_ice_active() -> bool:
	return _ice_node != null and is_instance_valid(_ice_node)


func get_ice_center() -> Vector2:
	return _ice_center


func get_ice_radius() -> float:
	return _ice_radius


func _update_ice(delta: float) -> void:
	if not is_ice_active():
		return
	_ice_time += delta
	if _ice_disc_mat != null:
		_ice_disc_mat.albedo_color = Color(0.42, 0.80, 1.0, 0.24 + 0.10 * sin(_ice_time * 3.4))
	if _ice_ring_mat != null:
		_ice_ring_mat.albedo_color = Color(0.55, 0.90, 1.0, 0.70 + 0.25 * sin(_ice_time * 4.2))


# --- Low-Poly-Bausteine des Versorgungsshuttles --------------------------------------

## Rumpfabschnitt entlang X zwischen zwei rechteckigen Querschnitten (Breite entlang Z,
## Höhe entlang Y) mit flachen Facetten. cz verschiebt den Abschnitt seitlich.
static func _shuttle_loft_x(st: SurfaceTool, x0: float, hw0: float, top0: float, bot0: float, x1: float, hw1: float, top1: float, bot1: float, col_top: Color, col_side: Color, col_bot: Color, cap_front: bool = false, cap_back: bool = false, cz: float = 0.0) -> void:
	HothGeometry.add_quad(st, Vector3(x0, top0, cz - hw0), Vector3(x0, top0, cz + hw0), Vector3(x1, top1, cz + hw1), Vector3(x1, top1, cz - hw1), col_top, Vector3(0.0, 1.0, 0.0))
	HothGeometry.add_quad(st, Vector3(x0, bot0, cz - hw0), Vector3(x1, bot1, cz - hw1), Vector3(x1, bot1, cz + hw1), Vector3(x0, bot0, cz + hw0), col_bot, Vector3(0.0, -1.0, 0.0))
	HothGeometry.add_quad(st, Vector3(x0, bot0, cz - hw0), Vector3(x0, top0, cz - hw0), Vector3(x1, top1, cz - hw1), Vector3(x1, bot1, cz - hw1), col_side, Vector3(0.0, 0.0, -1.0))
	HothGeometry.add_quad(st, Vector3(x0, bot0, cz + hw0), Vector3(x1, bot1, cz + hw1), Vector3(x1, top1, cz + hw1), Vector3(x0, top0, cz + hw0), col_side, Vector3(0.0, 0.0, 1.0))
	# Deckel zeigen immer nach außen – unabhängig davon, ob der Abschnitt vorwärts oder
	# rückwärts läuft (Rumpf Nase->Heck, Pods Heck->Spitze).
	if cap_front:
		HothGeometry.add_quad(st, Vector3(x0, bot0, cz - hw0), Vector3(x0, bot0, cz + hw0), Vector3(x0, top0, cz + hw0), Vector3(x0, top0, cz - hw0), col_side, Vector3(-1.0 if x0 < x1 else 1.0, 0.0, 0.0))
	if cap_back:
		HothGeometry.add_quad(st, Vector3(x1, bot1, cz - hw1), Vector3(x1, top1, cz - hw1), Vector3(x1, top1, cz + hw1), Vector3(x1, bot1, cz + hw1), col_side, Vector3(1.0 if x1 > x0 else -1.0, 0.0, 0.0))


## Gepfeilter Keilflügel: breite Wurzel am Rumpf, verjüngte Spitze, leichte V-Stellung.
static func _shuttle_wing(st: SurfaceTool, s: float, col_top: Color, col_side: Color, col_bot: Color) -> void:
	var r_le_t := Vector3(0.55, 0.12, s * 0.48)
	var r_te_t := Vector3(-0.85, 0.12, s * 0.48)
	var t_le_t := Vector3(-0.05, 0.265, s * 2.20)
	var t_te_t := Vector3(-0.70, 0.265, s * 2.20)
	var r_le_b := Vector3(0.55, -0.02, s * 0.48)
	var r_te_b := Vector3(-0.85, -0.02, s * 0.48)
	var t_le_b := Vector3(-0.05, 0.175, s * 2.20)
	var t_te_b := Vector3(-0.70, 0.175, s * 2.20)
	HothGeometry.add_quad(st, r_le_t, r_te_t, t_te_t, t_le_t, col_top, Vector3(0.0, 1.0, 0.0))
	HothGeometry.add_quad(st, r_le_b, r_te_b, t_te_b, t_le_b, col_bot, Vector3(0.0, -1.0, 0.0))
	HothGeometry.add_quad(st, r_le_b, r_le_t, t_le_t, t_le_b, col_side, Vector3(1.0, 0.0, 0.0))
	HothGeometry.add_quad(st, r_te_b, r_te_t, t_te_t, t_te_b, col_side, Vector3(-1.0, 0.0, 0.0))
	HothGeometry.add_quad(st, r_le_b, r_le_t, r_te_t, r_te_b, col_side, Vector3(0.0, 0.0, -s))
	HothGeometry.add_quad(st, t_le_b, t_te_b, t_te_t, t_le_t, col_side, Vector3(0.0, 0.0, s))


## Keilförmige Heckflosse (breite Wurzel im Rumpf, dünne schräge Spitze).
static func _shuttle_tail_fin(st: SurfaceTool, col: Color, col_dark: Color) -> void:
	var fr_b_l := Vector3(-0.80, 0.32, -0.075)
	var fr_b_r := Vector3(-0.80, 0.32, 0.075)
	var rr_b_l := Vector3(-1.45, 0.28, -0.075)
	var rr_b_r := Vector3(-1.45, 0.28, 0.075)
	var fr_t_l := Vector3(-1.06, 0.92, -0.035)
	var fr_t_r := Vector3(-1.06, 0.92, 0.035)
	var rr_t_l := Vector3(-1.36, 0.92, -0.035)
	var rr_t_r := Vector3(-1.36, 0.92, 0.035)
	HothGeometry.add_quad(st, fr_t_l, fr_t_r, rr_t_r, rr_t_l, col, Vector3(0.0, 1.0, 0.0))
	HothGeometry.add_quad(st, fr_b_l, fr_t_l, fr_t_r, fr_b_r, col, Vector3(1.0, 0.4, 0.0))
	HothGeometry.add_quad(st, rr_b_l, rr_t_l, rr_t_r, rr_b_r, col_dark, Vector3(-1.0, 0.4, 0.0))
	HothGeometry.add_quad(st, fr_b_l, rr_b_l, rr_t_l, fr_t_l, col, Vector3(0.0, 0.0, -1.0))
	HothGeometry.add_quad(st, fr_b_r, fr_t_r, rr_t_r, rr_b_r, col, Vector3(0.0, 0.0, 1.0))
