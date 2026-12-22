class_name EnemyVisual
extends Node3D
## Laufzeitdarstellung eines Gegners: baut das prozedurale Modell aus dem Cache von
## EnemyModels auf, hält eigene Materialien (Trefferblitz, Pulsieren), spielt die
## Animationen Idle, Bewegung, Trefferreaktion und Tod und erzeugt Schneestaub.
## Zustände: "idle", "move", "death"; Trefferreaktion überlagert Idle/Bewegung als "hit".

const HIT_DURATION := 0.24
const HIT_FLASH_DURATION := 0.14
const DEATH_DURATIONS := {"stormtrooper": 0.65, "atSt": 1.0, "atAt": 1.55}
const STRIDE_RATES := {"stormtrooper": 9.6, "atSt": 7.6, "atAt": 3.4}

var enemy_type: String = ""
var variant: int = 0

var _spec: Dictionary = {}
var _root: Node3D = null
var _parts: Dictionary = {}
var _rest: Dictionary = {}
var _solid_mat: StandardMaterial3D = null
var _glow_mat: StandardMaterial3D = null
var _base_speed: float = 2.0
var _snow_moving: bool = false
var _snow: CPUParticles3D = null
var _slow_ring: MeshInstance3D = null
var _slow_mat: StandardMaterial3D = null
var _slowed: bool = false

var _state: String = "idle"
var _time: float = 0.0
var _phase: float = 0.0
var _walk_phase: float = 0.0
var _move_blend: float = 0.0
var _speed_ratio: float = 1.0
var _hit_time: float = 0.0
var _flash_time: float = 0.0
var _glow_mult: float = 1.0
var _death_time: float = 0.0
var _death_duration: float = 0.0
var _death_finished: bool = false
var _death_side: float = 1.0


# --- Aufbau -------------------------------------------------------------------

## Baut das Modell für einen Gegnertyp neu auf (nutzt den gemeinsamen Mesh-Cache).
func build(type: String, variant_id: int = 0) -> void:
	var safe_type := type if GameData.is_enemy_type(type) else "stormtrooper"
	var safe_variant := clampi(variant_id, 0, 1)
	if enemy_type == safe_type and variant == safe_variant and _root != null:
		return
	_clear()
	enemy_type = safe_type
	variant = safe_variant
	_spec = EnemyModels.get_spec(enemy_type, safe_variant)
	# Grundtempo einmal je Modellaufbau lesen (vorher je Frame in advance()).
	_base_speed = GameData.px(float(GameData.enemy(enemy_type)["speed"]))
	_create_materials()
	_root = Node3D.new()
	_root.name = "Root"
	add_child(_root)
	for def in _spec["parts"]:
		var part_def: Dictionary = def
		var parent: Node3D = _root
		var parent_name := str(part_def["parent"])
		if parent_name != "" and _parts.has(parent_name):
			parent = _parts[parent_name] as Node3D
		var node := Node3D.new()
		node.name = str(part_def["name"])
		node.position = part_def["pivot"]
		parent.add_child(node)
		_parts[node.name] = node
		_rest[node.name] = part_def["pivot"]
		_add_mesh(node, "Solid", part_def.get("solid"), _solid_mat, true)
		_add_mesh(node, "Glow", part_def.get("glow"), _glow_mat, false)
	_create_snow()
	_create_slow_fx()
	reset()


func _clear() -> void:
	_parts.clear()
	_rest.clear()
	_root = null
	_snow = null
	_slow_ring = null
	_slow_mat = null
	for child in get_children():
		remove_child(child)
		child.free()


func _create_materials() -> void:
	_solid_mat = StandardMaterial3D.new()
	_solid_mat.vertex_color_use_as_albedo = true
	_solid_mat.vertex_color_is_srgb = true
	_solid_mat.metallic = 0.22
	_solid_mat.roughness = 0.52
	_solid_mat.metallic_specular = 0.55
	_solid_mat.rim_enabled = true
	_solid_mat.rim = 0.22
	_solid_mat.rim_tint = 0.35
	_solid_mat.emission_enabled = false
	_glow_mat = StandardMaterial3D.new()
	_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_mat.vertex_color_use_as_albedo = true
	_glow_mat.vertex_color_is_srgb = true
	_glow_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)


func _add_mesh(parent: Node3D, node_name: String, mesh: Variant, material: Material, casts_shadow: bool) -> void:
	if mesh == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh as ArrayMesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _create_snow() -> void:
	_snow = CPUParticles3D.new()
	_snow.name = "SnowKick"
	_snow.emitting = false
	_snow.amount = int(_spec.get("snow_amount", 6))
	_snow.lifetime = 0.55
	_snow.local_coords = true
	_snow.position = _spec.get("snow_pos", Vector3(0.0, 0.05, 0.25))
	_snow.direction = Vector3(0.0, 1.0, 0.0)
	_snow.spread = 38.0
	_snow.gravity = Vector3(0.0, -2.4, 0.0)
	_snow.initial_velocity_min = 0.35
	_snow.initial_velocity_max = 0.95
	_snow.damping_min = 0.6
	_snow.damping_max = 1.2
	_snow.scale_amount_min = 0.05
	_snow.scale_amount_max = 0.15
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_snow.emission_sphere_radius = float(_spec.get("snow_radius", 0.12))
	var puff := SphereMesh.new()
	puff.radius = 1.0
	puff.height = 2.0
	puff.radial_segments = 6
	puff.rings = 3
	var puff_mat := StandardMaterial3D.new()
	puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff_mat.vertex_color_use_as_albedo = true
	puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff_mat.albedo_color = Color(0.94, 0.97, 1.0, 1.0)
	puff.material = puff_mat
	_snow.mesh = puff
	_snow.color = Color(0.94, 0.97, 1.0, 0.72)
	add_child(_snow)


## Zeigt einen pulsing Eisring am Boden, solange der Gegner verlangsamt ist.
func _create_slow_fx() -> void:
	_slow_mat = StandardMaterial3D.new()
	_slow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_slow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_slow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_slow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_slow_mat.disable_receive_shadows = true
	_slow_mat.albedo_color = Color(0.35, 0.78, 1.0, 0.0)
	_slow_ring = MeshInstance3D.new()
	_slow_ring.name = "SlowRing"
	_slow_ring.mesh = HothGeometry.build_ring_mesh(0.74, 1.0, 28)
	_slow_ring.material_override = _slow_mat
	_slow_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_slow_ring.visible = false
	add_child(_slow_ring)


## Schaltet den sichtbaren Verlangsamungseffekt ein oder aus (vom Gegner gesteuert).
func set_slowed(active: bool) -> void:
	if _slowed == active:
		return
	_slowed = active
	_update_slow_ring()
	_update_materials()


func _update_slow_ring() -> void:
	if _slow_ring == null:
		return
	var show := _slowed and _state != "death"
	_slow_ring.visible = show
	if not show:
		return
	var radius := maxf(get_model_radius() * 1.55, 0.75)
	var pulse := 0.5 + 0.5 * sin(_time * 5.2 + _phase)
	var sc := radius * (0.94 + 0.10 * pulse)
	_slow_ring.scale = Vector3(sc, 1.0, sc)
	_slow_ring.position = Vector3(0.0, 0.07, 0.0)
	_slow_ring.rotation.y = _time * 1.6 + _phase
	_slow_mat.albedo_color = Color(0.38, 0.80, 1.0, 0.42 + 0.30 * pulse)


## Setzt Modell, Animation und Materialien in den Ausgangszustand (für Pool-Nutzung).
func reset() -> void:
	_state = "idle"
	_time = 0.0
	_phase = float(variant) * 1.37 + float(enemy_type.length()) * 0.53
	_walk_phase = 0.0
	_move_blend = 0.0
	_speed_ratio = 1.0
	_hit_time = 0.0
	_flash_time = 0.0
	_death_time = 0.0
	_death_duration = 0.0
	_death_finished = false
	_death_side = -1.0 if variant % 2 == 1 else 1.0
	_slowed = false
	_snow_moving = false
	if _slow_ring != null:
		_slow_ring.visible = false
	if _root != null:
		_root.position = Vector3.ZERO
		_root.rotation = Vector3.ZERO
		_root.scale = Vector3.ONE
	for part_name in _parts:
		var node: Node3D = _parts[part_name]
		node.position = _rest[part_name]
		node.rotation = Vector3.ZERO
		node.scale = Vector3.ONE
	if _snow != null:
		_snow_moving = false
		_snow.emitting = false
	_update_materials()


# --- Animation ------------------------------------------------------------------

## Trefferreaktion auslösen (bleibt als kurze Überlagerung aktiv).
func play_hit() -> void:
	if _state == "death" or _root == null:
		return
	_hit_time = HIT_DURATION
	_flash_time = HIT_FLASH_DURATION


## Startet die Todesanimation und liefert ihre Dauer in Sekunden.
func play_death() -> float:
	if _root == null:
		return 0.0
	if _state == "death":
		return _death_duration
	_state = "death"
	_death_time = 0.0
	_death_finished = false
	_hit_time = 0.0
	_flash_time = 0.0
	_death_duration = float(DEATH_DURATIONS.get(enemy_type, 0.65))
	if _snow != null:
		_snow_moving = false
		_snow.emitting = false
	_slowed = false
	if _slow_ring != null:
		_slow_ring.visible = false
	_apply_death_pose()
	_update_materials()
	return _death_duration


## Bewegt die Animation weiter. move_speed in m/s; moving = Gegner läuft gerade.
func advance(delta: float, move_speed: float = 0.0, moving: bool = false) -> void:
	if _root == null or delta <= 0.0:
		return
	_time += delta
	_hit_time = maxf(0.0, _hit_time - delta)
	_flash_time = maxf(0.0, _flash_time - delta)
	if _state == "death":
		_death_time += delta
		_apply_death_pose()
		if _death_time >= _death_duration:
			_death_finished = true
		_update_materials()
		return
	_update_slow_ring()
	var is_moving := moving and move_speed > 0.001
	_state = "move" if is_moving else "idle"
	_move_blend = move_toward(_move_blend, 1.0 if is_moving else 0.0, delta * 6.0)
	if is_moving:
		_speed_ratio = clampf(move_speed / maxf(_base_speed, 0.01), 0.35, 1.6)
		_walk_phase += delta * get_stride_rate() * _speed_ratio
	if _snow != null and _snow_moving != is_moving:
		# Property nur bei Zustandswechsel setzen (nicht jeden Frame).
		_snow_moving = is_moving
		_snow.emitting = is_moving
	_apply_locomotion_pose()
	_update_materials()


func _apply_locomotion_pose() -> void:
	var blend := _move_blend
	var ph := _walk_phase
	var breath := sin(_time * 2.1 + _phase)
	_root.position = Vector3.ZERO
	_root.rotation = Vector3.ZERO
	_root.scale = Vector3.ONE
	match enemy_type:
		"atSt":
			_pose_at_st(blend, ph, breath)
		"atAt":
			_pose_at_at(blend, ph, breath)
		_:
			_pose_trooper(blend, ph, breath)
	_apply_hit_pose()


func _pose_trooper(blend: float, ph: float, breath: float) -> void:
	var lean := 0.08 * blend
	_root.position = Vector3(0.0, (absf(sin(ph)) * 0.05 - 0.02) * blend + breath * 0.004 * (1.0 - blend), 0.0)
	_root.rotation = Vector3(-lean, 0.045 * sin(ph) * blend, 0.028 * sin(ph) * blend)
	var swing := sin(ph) * 0.62 * blend
	(_parts["LegL"] as Node3D).rotation.x = swing
	(_parts["LegR"] as Node3D).rotation.x = -swing
	(_parts["KneeL"] as Node3D).rotation.x = -pow(maxf(0.0, cos(ph)), 1.35) * 0.95 * blend
	(_parts["KneeR"] as Node3D).rotation.x = -pow(maxf(0.0, -cos(ph)), 1.35) * 0.95 * blend
	(_parts["ArmL"] as Node3D).rotation.x = -swing * 0.10 + breath * 0.025
	(_parts["ArmR"] as Node3D).rotation.x = swing * 0.07 + breath * 0.025
	var head: Node3D = _parts["Head"]
	head.rotation = Vector3(0.03 * breath - 0.05 * lean, 0.17 * sin(_time * 0.65 + _phase) * (1.0 - 0.8 * blend) + 0.05 * sin(ph) * blend, 0.0)
	var torso: Node3D = _parts["Torso"]
	var torso_rest: Vector3 = _rest["Torso"]
	torso.position = torso_rest + Vector3(0.0, breath * 0.012 * (1.0 - 0.5 * blend), 0.0)


func _pose_at_st(blend: float, ph: float, breath: float) -> void:
	var swing := sin(ph) * 0.34 * blend
	(_parts["LegL"] as Node3D).rotation.x = swing
	(_parts["LegR"] as Node3D).rotation.x = -swing
	(_parts["ShinL"] as Node3D).rotation.x = -pow(maxf(0.0, cos(ph)), 1.25) * 0.44 * blend
	(_parts["ShinR"] as Node3D).rotation.x = -pow(maxf(0.0, -cos(ph)), 1.25) * 0.44 * blend
	var cockpit: Node3D = _parts["Cockpit"]
	var rest_c: Vector3 = _rest["Cockpit"]
	cockpit.position = rest_c + Vector3(0.0, absf(sin(ph)) * 0.065 * blend + breath * 0.012 * (1.0 - blend) + 0.012 * blend, 0.0)
	cockpit.rotation = Vector3(
		0.035 * sin(ph * 2.0) * blend + 0.012 * breath * (1.0 - blend),
		0.24 * sin(_time * 0.55 + _phase) * (1.0 - 0.7 * blend) + 0.05 * sin(_time * 0.9 + _phase) * blend,
		0.06 * sin(ph) * blend + 0.014 * sin(_time * 1.3 + _phase) * (1.0 - blend))


func _pose_at_at(blend: float, ph: float, breath: float) -> void:
	var swing := 0.27 * blend
	var bend_a := pow(maxf(0.0, cos(ph)), 1.3) * 0.36 * blend
	var bend_b := pow(maxf(0.0, -cos(ph)), 1.3) * 0.36 * blend
	_pose_at_at_leg("LegFL", "ShinFL", ph, swing, bend_a)
	_pose_at_at_leg("LegFR", "ShinFR", ph + PI, swing, bend_b)
	_pose_at_at_leg("LegBL", "ShinBL", ph + PI, swing, bend_b)
	_pose_at_at_leg("LegBR", "ShinBR", ph, swing, bend_a)
	var body: Node3D = _parts["Body"]
	var body_rest: Vector3 = _rest["Body"]
	body.position = body_rest + Vector3(0.0, (absf(sin(ph * 2.0)) * 0.03 - 0.012) * blend + breath * 0.014 * (1.0 - blend), 0.0)
	body.rotation = Vector3(
		0.014 * sin(ph * 2.0 + 0.5) * blend + 0.008 * sin(_time * 1.1 + _phase) * (1.0 - blend),
		0.0,
		0.024 * sin(ph) * blend + 0.010 * sin(_time * 0.8 + _phase) * (1.0 - blend))
	var head: Node3D = _parts["Head"]
	var head_rest: Vector3 = _rest["Head"]
	head.position = head_rest + Vector3(0.0, 0.018 * sin(ph * 2.0 + 1.1) * blend + 0.012 * sin(_time * 1.1 + _phase + 0.7) * (1.0 - blend), 0.0)
	head.rotation = Vector3(
		0.035 * sin(ph * 2.0 + 1.3) * blend + 0.03 * breath * (1.0 - blend),
		0.13 * sin(_time * 0.42 + _phase) * (1.0 - 0.8 * blend) + 0.035 * sin(ph) * blend,
		0.0)


func _pose_at_at_leg(leg_name: String, shin_name: String, phase: float, swing: float, bend: float) -> void:
	(_parts[leg_name] as Node3D).rotation = Vector3(sin(phase) * swing, 0.0, 0.0)
	(_parts[shin_name] as Node3D).rotation = Vector3(-bend, 0.0, 0.0)


func _recoil_factor() -> float:
	match enemy_type:
		"atSt":
			return 0.55
		"atAt":
			return 0.30
		_:
			return 1.0


func _apply_hit_pose() -> void:
	if _hit_time <= 0.0:
		return
	var k := clampf(_hit_time / HIT_DURATION, 0.0, 1.0)
	var kick := k * k * _recoil_factor()
	_root.position += Vector3(0.0, 0.0, 0.075 * kick)
	_root.rotation.x += 0.07 * kick
	_root.scale = Vector3(1.0 + 0.05 * kick, 1.0 - 0.055 * kick, 1.0 + 0.05 * kick)


func _apply_death_pose() -> void:
	if _root == null:
		return
	var t := clampf(_death_time / maxf(_death_duration, 0.001), 0.0, 1.0)
	_root.position = Vector3.ZERO
	_root.rotation = Vector3.ZERO
	_root.scale = Vector3.ONE
	match enemy_type:
		"atSt":
			_death_at_st(t)
		"atAt":
			_death_at_at(t)
		_:
			_death_trooper(t)


func _death_trooper(t: float) -> void:
	var fall := smoothstep(0.08, 0.72, t)
	var bounce := sin(clampf((t - 0.66) / 0.34, 0.0, 1.0) * PI) * 0.06
	_root.rotation = Vector3(1.44 * fall + bounce, 0.35 * fall, 0.12 * fall * _death_side)
	_root.position = Vector3(0.0, 0.05 * fall, 0.10 * fall)
	(_parts["LegL"] as Node3D).rotation.x = 0.28 * fall
	(_parts["LegR"] as Node3D).rotation.x = -0.14 * fall
	(_parts["KneeL"] as Node3D).rotation.x = -0.62 * fall
	(_parts["KneeR"] as Node3D).rotation.x = -0.38 * fall
	(_parts["ArmL"] as Node3D).rotation.x = -0.95 * fall
	(_parts["ArmR"] as Node3D).rotation.x = -0.55 * fall
	(_parts["Head"] as Node3D).rotation.x = -0.35 * fall
	(_parts["Torso"] as Node3D).position = _rest["Torso"]


func _death_at_st(t: float) -> void:
	var fall := smoothstep(0.10, 0.74, t)
	var settle := sin(clampf((t - 0.70) / 0.30, 0.0, 1.0) * PI) * 0.05
	var jitter := sin(t * 46.0) * (1.0 - t) * 0.02
	var side := _death_side
	_root.rotation = Vector3(0.10 * fall + 0.03 * jitter, 0.0, side * 0.50 * fall + jitter + side * settle)
	_root.position = Vector3(0.0, -0.26 * fall, 0.0)
	for side_sign: float in [-1.0, 1.0]:
		var leg: Node3D = _parts["LegL" if side_sign < 0.0 else "LegR"]
		var shin: Node3D = _parts["ShinL" if side_sign < 0.0 else "ShinR"]
		leg.rotation = Vector3(0.26 * fall, 0.0, side_sign * 0.32 * fall)
		shin.rotation = Vector3(-0.58 * fall, 0.0, 0.0)
	var cockpit: Node3D = _parts["Cockpit"]
	var rest_c: Vector3 = _rest["Cockpit"]
	cockpit.position = rest_c + Vector3(0.0, -0.15 * fall, 0.0)
	cockpit.rotation = Vector3(0.24 * fall, 0.20 * sin(t * 2.2) * (1.0 - t), side * 0.18 * fall)


func _death_at_at(t: float) -> void:
	var fall := smoothstep(0.15, 0.84, t)
	var settle := sin(clampf((t - 0.80) / 0.20, 0.0, 1.0) * PI) * 0.035
	var groan := sin(t * 24.0) * (1.0 - t) * 0.014
	var side := _death_side
	_root.rotation = Vector3(0.05 * fall, 0.0, side * 0.29 * fall + groan + side * settle)
	_root.position = Vector3(0.0, -0.40 * fall, 0.0)
	for leg_id in ["FL", "FR", "BL", "BR"]:
		var id := str(leg_id)
		var side_sign := -1.0 if (id == "FL" or id == "BL") else 1.0
		var front := id.begins_with("F")
		(_parts["Leg" + id] as Node3D).rotation = Vector3((0.24 if front else -0.16) * fall, 0.0, side_sign * 0.26 * fall)
		(_parts["Shin" + id] as Node3D).rotation = Vector3(-(0.52 if front else 0.30) * fall, 0.0, 0.0)
	var body: Node3D = _parts["Body"]
	var body_rest: Vector3 = _rest["Body"]
	body.position = body_rest + Vector3(0.0, -0.12 * fall, 0.0)
	body.rotation = Vector3(0.09 * fall, 0.0, side * 0.06 * fall)
	var head: Node3D = _parts["Head"]
	var head_rest: Vector3 = _rest["Head"]
	head.position = head_rest + Vector3(0.0, -0.16 * fall, 0.0)
	head.rotation = Vector3(0.32 * fall, side * -0.20 * fall, 0.0)


func _update_materials() -> void:
	var flash := clampf(_flash_time / HIT_FLASH_DURATION, 0.0, 1.0)
	var slow_tint := _slowed and _state != "death"
	if _solid_mat != null:
		_solid_mat.emission_enabled = flash > 0.001 or slow_tint
		if flash > 0.001:
			_solid_mat.emission = Color(0.50, 0.74, 1.0)
			_solid_mat.emission_energy_multiplier = 0.42 * flash + (0.0 if not slow_tint else 0.12)
		elif slow_tint:
			# Eisiger Überzug: dezentes blaues Glühen, das langsam pulsiert (Modellstruktur bleibt sichtbar).
			_solid_mat.emission = Color(0.25, 0.68, 1.0)
			_solid_mat.emission_energy_multiplier = 0.055 + 0.035 * (0.5 + 0.5 * sin(_time * 5.2 + _phase))
	var mult := 0.88 + 0.16 * (0.5 + 0.5 * sin(_time * 2.6 + _phase)) + flash * 0.55
	if _state == "death" and _death_duration > 0.0:
		var t := clampf(_death_time / _death_duration, 0.0, 1.0)
		mult *= (0.55 + 0.45 * absf(sin(_time * 31.0 + _phase))) * (1.0 - 0.55 * t)
	_glow_mult = mult
	if _glow_mat != null:
		_glow_mat.albedo_color = Color(mult, mult, mult, 1.0)


# --- Abfragen (auch für Tests) --------------------------------------------------

func has_model() -> bool:
	return _root != null


func get_animation_state() -> String:
	if _state == "death":
		return "death"
	if _hit_time > 0.0:
		return "hit"
	return _state


func is_hit_reacting() -> bool:
	return _hit_time > 0.0


func is_death_finished() -> bool:
	return _death_finished


func get_death_progress() -> float:
	if _state != "death" or _death_duration <= 0.0:
		return 0.0
	return clampf(_death_time / _death_duration, 0.0, 1.0)


func get_death_duration() -> float:
	return _death_duration


func get_stride_rate() -> float:
	return float(STRIDE_RATES.get(enemy_type, 8.0))


func get_walk_phase() -> float:
	return _walk_phase


func get_model_height() -> float:
	return float(_spec.get("height", 1.8))


func get_model_radius() -> float:
	return float(_spec.get("radius", 0.4))


func get_health_bar_y() -> float:
	return float(_spec.get("bar_y", 2.0))


func get_health_bar_scale() -> float:
	return float(_spec.get("bar_scale", 1.0))


func get_triangle_count() -> int:
	return int(_spec.get("triangles", 0))


func get_part_names() -> Array[String]:
	var names: Array[String] = []
	for part_name in _parts:
		names.append(str(part_name))
	names.sort()
	return names


func get_part(part_name: String) -> Node3D:
	return _parts.get(part_name) as Node3D


func get_root_node() -> Node3D:
	return _root


func get_snow_particles() -> CPUParticles3D:
	return _snow


func is_slow_effect_visible() -> bool:
	return _slow_ring != null and _slow_ring.visible


func get_slow_ring() -> MeshInstance3D:
	return _slow_ring


func get_glow_multiplier() -> float:
	return _glow_mult


func get_solid_emission_energy() -> float:
	if _solid_mat == null or not _solid_mat.emission_enabled:
		return 0.0
	return _solid_mat.emission_energy_multiplier
