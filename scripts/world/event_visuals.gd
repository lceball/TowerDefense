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
	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = 0.42
	beam_mesh.bottom_radius = 0.62
	beam_mesh.height = SUPPLY_HOVER_HEIGHT - 0.35
	beam_mesh.radial_segments = 14
	beam_mesh.rings = 2
	_supply_beam.mesh = beam_mesh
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

	# Low-Poly-Versorgungsshuttle (Rumpf, Cockpit, Flügel, Triebwerke, Landestützen).
	var ship := Node3D.new()
	ship.name = "SupplyShuttle"
	var hull_st := HothGeometry.begin()
	var hull_col := Color(0.62, 0.70, 0.78)
	var hull_dark := Color(0.30, 0.37, 0.46)
	var accent_col := Color(1.0, 0.64, 0.26)
	# Rumpf (längs X): zwei abgeschrägte Kästen.
	HothGeometry.add_box(hull_st, Vector3(0.0, 0.0, 0.0), Vector3(2.5, 0.72, 1.25), hull_col)
	HothGeometry.add_box(hull_st, Vector3(1.42, -0.02, 0.0), Vector3(0.9, 0.50, 0.92), hull_dark)
	# Cockpitkanzel vorn.
	HothGeometry.add_box(hull_st, Vector3(0.82, 0.40, 0.0), Vector3(0.90, 0.36, 0.78), Color(0.36, 0.62, 0.82))
	# Flügel links/rechts (leicht gepfeilt).
	for side in [-1.0, 1.0]:
		var wing_basis := Basis(Vector3.UP, float(side) * 0.22)
		HothGeometry.add_box_basis(hull_st, Vector3(-0.35, 0.10, float(side) * 1.28), Vector3(1.55, 0.12, 1.55), hull_col, wing_basis)
		HothGeometry.add_box_basis(hull_st, Vector3(-0.95, 0.22, float(side) * 1.85), Vector3(0.40, 0.30, 0.55), accent_col, wing_basis)
		# Landestützen.
		HothGeometry.add_cyl(hull_st, Vector3(0.45, -0.52, float(side) * 0.62), 0.07, 0.07, 0.42, 6, hull_dark)
		HothGeometry.add_box(hull_st, Vector3(0.45, -0.74, float(side) * 0.62), Vector3(0.36, 0.08, 0.22), hull_dark)
		# Triebwerksgondeln hinten.
		HothGeometry.add_cyl(hull_st, Vector3(-1.42, 0.02, float(side) * 0.78), 0.26, 0.30, 0.85, 8, hull_dark, Basis(Vector3.BACK, PI * 0.5))
	# Heckflosse.
	HothGeometry.add_box(hull_st, Vector3(-1.15, 0.58, 0.0), Vector3(0.55, 0.62, 0.14), hull_col)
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
	var disc_mesh := CylinderMesh.new()
	disc_mesh.top_radius = _ice_radius
	disc_mesh.bottom_radius = _ice_radius
	disc_mesh.height = 0.02
	disc_mesh.radial_segments = 36
	disc_mesh.rings = 1
	disc.mesh = disc_mesh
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
