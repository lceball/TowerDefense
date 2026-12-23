class_name Projectile
extends Node3D
const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
## Gepooltes Projektil mit drei Typen:
## - blaster: zielsuchender gelber Leuchtbolzen, Schaden nach Panzerung.
## - ion: zielsuchende cyanfarbene Energiekugel mit Ring; verlangsamt beim Treffer und
##   multipliziert den Schaden mit dem Ionenbonus, bevor die Panzerung abzieht.
## - sabre: geworfenes Lichtschwert der Jedi auf einer flachen Bogenbahn zur vorhergesagten
##   Zielposition, Zielmarkierung am Boden; beim Einschlag meldet es exploded() für den
##   Flächenschaden (Game).
## Einmalige Schadensanwendung: take_damage() ignoriert sterbende Gegner, hit/exploded
## feuern genau einmal, danach wird das Projektil über expired() in den Pool zurückgegeben.

signal hit(target: Enemy, damage: float)
signal exploded(projectile: Projectile, position: Vector3)
signal expired(projectile: Projectile)

@export var hit_radius: float = 0.2

var _target: Enemy = null
var _damage: float = 0.0
var _speed: float = 25.0
var _active: bool = false
var _kind: String = "blaster"
var _ion_bonus: float = 0.0
var _slow_factor: float = 0.0
var _slow_duration: float = 0.0
var _splash: float = 0.0
var _armor_pierce: float = 0.0
var _sabre_color: Color = Color(0.35, 0.70, 1.0)
var _level: int = 1
var _tower: Tower = null
var _age: float = 0.0

# Geworfenes Lichtschwert: Bogenflug von der Hand zum Zielpunkt.
var _ballistic: bool = false
var _start_pos: Vector3 = Vector3.ZERO
var _land_pos: Vector3 = Vector3.ZERO
var _travel: float = 0.0
var _travel_time: float = 0.5
var _arc_height: float = 2.325

# Darstellung (einmal je Pool-Instanz gebaut, je Typ umgeschaltet).
var _visual_built: bool = false
var _bolt: Node3D = null
var _bolt_glow: MeshInstance3D = null
var _bolt_core: MeshInstance3D = null
var _bolt_glow_mat: StandardMaterial3D = null
var _ion: Node3D = null
var _ion_glow_mat: StandardMaterial3D = null
var _ion_ring: MeshInstance3D = null
var _ion_ring_mat: StandardMaterial3D = null
var _sabre: Node3D = null
var _sabre_blade_mat: StandardMaterial3D = null
var _sabre_glow_mat: StandardMaterial3D = null
var _sabre_halo_mat: StandardMaterial3D = null
var _sabre_trail: CPUParticles3D = null
var _marker: Node3D = null
var _marker_ring_mat: StandardMaterial3D = null
var _marker_fill_mat: StandardMaterial3D = null


func _ready() -> void:
	_ensure_visual()
	set_physics_process(false)
	visible = false


## Alte Schnittstelle (Schritt 1/2): zielsuchender Blasterbolzen mit direkter Wirkung.
func launch(origin: Vector3, target: Enemy, damage: float, speed: float) -> void:
	_ensure_visual()
	_begin()
	_kind = "blaster"
	_ballistic = false
	_target = target
	_damage = damage
	_speed = speed
	_ion_bonus = 0.0
	_slow_factor = 0.0
	_slow_duration = 0.0
	_splash = 0.0
	_armor_pierce = 0.0
	_level = 1
	_tower = null
	global_position = origin
	_show_kind()


## Startet einen Schuss mit Typ und Zusatzwerten (aus Game über fire_typed).
## options: kind, speed, level, ion_bonus, slow, slow_duration, splash, land_pos,
## travel_time, armor_pierce, sabre_color, tower.
func launch_shot(origin: Vector3, target: Enemy, damage: float, default_speed: float, options: Dictionary) -> void:
	_ensure_visual()
	_begin()
	var kind := str(options.get("kind", "blaster"))
	if kind != "ion" and kind != "sabre":
		kind = "blaster"
	_kind = kind
	_target = target
	_damage = damage
	_speed = float(options.get("speed", default_speed))
	_level = clampi(int(options.get("level", 1)), 1, 3)
	_ion_bonus = float(options.get("ion_bonus", 0.0))
	_slow_factor = float(options.get("slow", 0.0))
	_slow_duration = float(options.get("slow_duration", 0.0))
	_splash = float(options.get("splash", 0.0))
	_armor_pierce = clampf(float(options.get("armor_pierce", 0.0)), 0.0, 1.0)
	_tower = options.get("tower") as Tower
	_ballistic = _kind == "sabre"
	_arc_height = minf(GameData.px(GameData.ARTILLERY_ARC_HEIGHT_PX), 1.05)
	global_position = origin
	_start_pos = origin
	if _ballistic:
		_target = null
		_land_pos = options.get("land_pos", origin)
		_travel_time = maxf(0.1, float(options.get("travel_time", 0.5)))
		_travel = 0.0
		_tint_sabre(options.get("sabre_color", Color(0.35, 0.70, 1.0)))
		_marker.global_position = Vector3(_land_pos.x, _land_pos.y + 0.10, _land_pos.z)
	_apply_visual_sizes()
	_show_kind()


func _begin() -> void:
	_active = true
	_age = 0.0
	visible = true
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	advance(delta)


## Bewegt das Projektil. Öffentlich, damit Tests es direkt antreiben können.
func advance(delta: float) -> void:
	if not _active:
		return
	_age += delta
	if _ballistic:
		advance_ballistic(delta)
		return
	if _target == null or not is_instance_valid(_target) or not _target.is_alive():
		_expire()
		return
	var aim_point := _target.global_position + Vector3(0.0, aim_height(_target), 0.0)
	var to_target := aim_point - global_position
	var distance := to_target.length()
	var step := _speed * delta
	var reach := maxf(hit_radius, _target.get_radius() * 0.65)
	if distance <= step + reach or distance < 0.0001:
		global_position = aim_point
		var struck := _target
		if _slow_factor > 0.0 and _slow_duration > 0.0:
			struck.apply_slow(_slow_factor, _slow_duration)
		var applied := GameData.hit_damage(_damage, struck.get_armor(), _ion_bonus)
		struck.take_damage(applied)
		_active = false
		hit.emit(struck, applied)
		_finish()
		return
	global_position += to_target / distance * step
	_orient_toward(to_target)
	_animate_visual()


func advance_ballistic(delta: float) -> void:
	_travel += delta
	var k := clampf(_travel / _travel_time, 0.0, 1.0)
	var pos := _start_pos.lerp(_land_pos, k)
	pos.y += sin(k * PI) * _arc_height
	global_position = pos
	_animate_marker()
	if _kind == "sabre":
		_animate_visual()
	if _travel >= _travel_time:
		global_position = _land_pos
		_active = false
		var impact := _land_pos
		exploded.emit(self, impact)
		_finish()


func _finish() -> void:
	_target = null
	_tower = null
	set_physics_process(false)
	visible = false
	expired.emit(self)


func is_active() -> bool:
	return _active


## Bricht das Projektil ohne Treffer ab (z. B. beim Zurücksetzen der Schlacht).
func cancel() -> void:
	if not _active:
		return
	_active = false
	_finish()


func _expire() -> void:
	if not _active:
		return
	_active = false
	_finish()


# --- Abfragen ------------------------------------------------------------------

func get_kind() -> String:
	return _kind


func is_sabre() -> bool:
	return _kind == "sabre"


func get_armor_pierce() -> float:
	return _armor_pierce


func get_sabre_color() -> Color:
	return _sabre_color


func get_target() -> Enemy:
	return _target


func get_damage() -> float:
	return _damage


func get_ion_bonus() -> float:
	return _ion_bonus


func get_slow_factor() -> float:
	return _slow_factor


func get_slow_duration() -> float:
	return _slow_duration


func get_splash() -> float:
	return _splash


func get_level() -> int:
	return _level


func get_tower() -> Tower:
	return _tower


func get_speed() -> float:
	return _speed


func get_land_position() -> Vector3:
	return _land_pos


func get_travel_time() -> float:
	return _travel_time


## Trefferhöhe am Gegnermodell (Prototyp: 0,75 m wie bisher).
static func aim_height(enemy: Enemy) -> float:
	if enemy == null:
		return 0.75
	if enemy.get_type().is_empty():
		return 0.75
	return clampf(enemy.health_bar_height * 0.47, 0.55, 2.0)


# --- Darstellung ---------------------------------------------------------------

func _ensure_visual() -> void:
	if _visual_built:
		return
	_visual_built = true
	var sphere := FXUtil.particle_sphere(1.0, null, 12, 6)
	# Blaster: gestreckter Leuchtbolzen mit hellem Kern.
	_bolt = Node3D.new()
	_bolt.name = "BlasterBolt"
	add_child(_bolt)
	_bolt_glow_mat = FXUtil.glow_material(Color(1.0, 0.82, 0.34, 0.62), true, false)
	_bolt_glow = MeshInstance3D.new()
	_bolt_glow.mesh = sphere
	_bolt_glow.material_override = _bolt_glow_mat
	_bolt_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolt.add_child(_bolt_glow)
	var core_mat := FXUtil.glow_material(Color(1.0, 0.97, 0.82, 0.98), true, false)
	_bolt_core = MeshInstance3D.new()
	_bolt_core.mesh = sphere
	_bolt_core.material_override = core_mat
	_bolt_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolt.add_child(_bolt_core)

	# Ion: cyanfarbene Energiekugel mit pulsierendem Ring.
	_ion = Node3D.new()
	_ion.name = "IonOrb"
	add_child(_ion)
	_ion_glow_mat = FXUtil.glow_material(Color(0.25, 0.70, 1.0, 0.58), true, false)
	var ion_glow := MeshInstance3D.new()
	ion_glow.mesh = sphere
	ion_glow.material_override = _ion_glow_mat
	ion_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ion.add_child(ion_glow)
	var ion_mid_mat := FXUtil.glow_material(Color(0.45, 0.85, 1.0, 0.92), true, false)
	var ion_mid := MeshInstance3D.new()
	ion_mid.name = "IonMid"
	ion_mid.mesh = sphere
	ion_mid.material_override = ion_mid_mat
	ion_mid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ion_mid.scale = Vector3.ONE * 0.55
	_ion.add_child(ion_mid)
	var ion_white_mat := FXUtil.glow_material(Color(0.92, 0.99, 1.0, 1.0), true, false)
	var ion_white := MeshInstance3D.new()
	ion_white.name = "IonCore"
	ion_white.mesh = sphere
	ion_white.material_override = ion_white_mat
	ion_white.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ion_white.scale = Vector3.ONE * 0.26
	_ion.add_child(ion_white)
	_ion_ring_mat = FXUtil.glow_material(Color(0.60, 0.90, 1.0, 0.85), true, false)
	_ion_ring = MeshInstance3D.new()
	_ion_ring.name = "IonRing"
	_ion_ring.mesh = HothGeometry.build_ring_mesh(0.72, 1.0, 22)
	_ion_ring.material_override = _ion_ring_mat
	_ion_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ion_ring.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	_ion.add_child(_ion_ring)

	# Geworfenes Lichtschwert: metallener Griff, leuchtende Klinge mit Schein und Wischspur.
	_sabre = Node3D.new()
	_sabre.name = "SabreThrow"
	add_child(_sabre)
	var hilt_mat := SurfaceLibrary.create("trooper", {"base_color": Color(0.74, 0.77, 0.82), "roughness_base": 0.32, "metallic_base": 0.85})
	var hilt := MeshInstance3D.new()
	hilt.name = "Hilt"
	var hilt_mesh := CylinderMesh.new()
	hilt_mesh.top_radius = 0.028
	hilt_mesh.bottom_radius = 0.034
	hilt_mesh.height = 0.24
	hilt_mesh.radial_segments = 10
	hilt_mesh.rings = 1
	hilt.mesh = hilt_mesh
	hilt.material_override = hilt_mat
	hilt.rotation = Vector3(0.0, 0.0, PI * 0.5)
	hilt.position = Vector3(-0.40, 0.0, 0.0)
	hilt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sabre.add_child(hilt)
	_sabre_blade_mat = FXUtil.glow_material(Color(1.0, 0.98, 0.92, 1.0), true, false)
	var blade := MeshInstance3D.new()
	blade.name = "Blade"
	var blade_mesh := CylinderMesh.new()
	blade_mesh.top_radius = 0.024
	blade_mesh.bottom_radius = 0.024
	blade_mesh.height = 0.86
	blade_mesh.radial_segments = 8
	blade_mesh.rings = 1
	blade.mesh = blade_mesh
	blade.material_override = _sabre_blade_mat
	blade.rotation = Vector3(0.0, 0.0, PI * 0.5)
	blade.position = Vector3(0.02, 0.0, 0.0)
	blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sabre.add_child(blade)
	_sabre_glow_mat = FXUtil.glow_material(Color(0.4, 0.8, 1.0, 0.42), true, false)
	var glow := MeshInstance3D.new()
	glow.name = "BladeGlow"
	var glow_mesh := CylinderMesh.new()
	glow_mesh.top_radius = 0.062
	glow_mesh.bottom_radius = 0.062
	glow_mesh.height = 0.94
	glow_mesh.radial_segments = 8
	glow_mesh.rings = 1
	glow.mesh = glow_mesh
	glow.material_override = _sabre_glow_mat
	glow.rotation = Vector3(0.0, 0.0, PI * 0.5)
	glow.position = Vector3(0.02, 0.0, 0.0)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sabre.add_child(glow)
	_sabre_halo_mat = FXUtil.glow_material(Color(0.4, 0.8, 1.0, 0.20), true, false)
	var halo := MeshInstance3D.new()
	halo.name = "SabreHalo"
	halo.mesh = sphere
	halo.material_override = _sabre_halo_mat
	halo.scale = Vector3(1.25, 0.36, 0.36)
	halo.position = Vector3(0.02, 0.0, 0.0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sabre.add_child(halo)
	_sabre_trail = CPUParticles3D.new()
	_sabre_trail.name = "Trail"
	_sabre_trail.emitting = false
	_sabre_trail.amount = 18
	_sabre_trail.lifetime = 0.30
	_sabre_trail.explosiveness = 0.0
	_sabre_trail.randomness = 0.4
	_sabre_trail.local_coords = false
	_sabre_trail.direction = Vector3.UP
	_sabre_trail.spread = 70.0
	_sabre_trail.gravity = Vector3(0.0, 0.15, 0.0)
	_sabre_trail.initial_velocity_min = 0.05
	_sabre_trail.initial_velocity_max = 0.35
	_sabre_trail.scale_amount_min = 0.22
	_sabre_trail.scale_amount_max = 0.50
	_sabre_trail.scale_amount_curve = FXUtil.curve([[0.0, 1.0], [1.0, 0.0]])
	_sabre_trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sabre_trail.emission_sphere_radius = 0.12
	_sabre_trail.mesh = FXUtil.particle_quad(0.22, true)
	_sabre_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sabre.add_child(_sabre_trail)

	# Zielmarkierung am Boden: pulsierender Leuchtring mit Fläche (Original: render.js drawShot).
	_marker = Node3D.new()
	_marker.name = "TargetMarker"
	_marker.top_level = true
	_marker.visible = false
	add_child(_marker)
	_marker_fill_mat = FXUtil.glow_material(Color(0.35, 0.70, 1.0, 0.16), true, false)
	var fill := MeshInstance3D.new()
	fill.name = "Fill"
	fill.mesh = HothGeometry.build_disc_mesh(20, 0.0)
	fill.material_override = _marker_fill_mat
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.add_child(fill)
	_marker_ring_mat = FXUtil.glow_material(Color(0.35, 0.70, 1.0, 0.90), true, false)
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	ring.mesh = HothGeometry.build_ring_mesh(0.82, 1.0, 24)
	ring.material_override = _marker_ring_mat
	ring.position = Vector3(0.0, 0.01, 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.add_child(ring)
	_bolt.visible = false
	_ion.visible = false
	_sabre.visible = false
	_marker.visible = false


func _apply_visual_sizes() -> void:
	var level_k := float(_level - 1)
	# Blaster: Radius 2,4 + 1,1 je Stufe (alte Pixel) -> Meter.
	var r := GameData.px(2.4 + level_k * 1.1)
	_bolt_glow.scale = Vector3(r * 1.9, r * 1.9, 0.55 + 0.07 * level_k)
	_bolt_core.scale = Vector3(r * 0.82, r * 0.82, 0.32 + 0.04 * level_k)
	# Ion: Radius 4 + 1,1 je Stufe.
	var ri := GameData.px(4.0 + level_k * 1.1)
	_ion.scale = Vector3.ONE * (ri * 1.75)
	_ion_ring.scale = Vector3.ONE * 1.55
	# Geworfenes Lichtschwert: Klinge wächst leicht mit der Stufe.
	var sabre_k := 1.0 + 0.12 * level_k
	_sabre.scale = Vector3.ONE * sabre_k
	_marker.scale = Vector3.ONE * 0.42


func _show_kind() -> void:
	_bolt.visible = _kind == "blaster"
	_ion.visible = _kind == "ion"
	_sabre.visible = _kind == "sabre"
	_marker.visible = _ballistic
	if _sabre_trail != null:
		_sabre_trail.emitting = _ballistic
	if _ballistic:
		_marker.global_position = Vector3(_land_pos.x, _land_pos.y + 0.10, _land_pos.z)
		_animate_marker()
	elif _kind == "ion":
		_ion_ring.scale = Vector3.ONE * 1.55


func _orient_toward(direction: Vector3) -> void:
	var horizontal := Vector3(direction.x, 0.0, direction.z)
	if horizontal.length_squared() > 0.0001:
		var look := direction
		if absf(look.normalized().dot(Vector3.UP)) > 0.98:
			return
		look_at(global_position + look, Vector3.UP)


func _animate_visual() -> void:
	if _kind == "ion":
		var pulse := 0.5 + 0.5 * sin(_age * 24.0)
		_ion_ring.scale = Vector3.ONE * (1.42 + 0.26 * pulse)
		_ion_ring.rotation.z = _age * 7.0
		_ion_ring_mat.albedo_color = Color(0.60, 0.90, 1.0, 0.62 + 0.30 * pulse)
		_ion_glow_mat.albedo_color = Color(0.25, 0.70, 1.0, 0.50 + 0.16 * pulse)
	elif _kind == "blaster":
		_bolt_glow_mat.albedo_color = Color(1.0, 0.82, 0.34, 0.55 + 0.12 * sin(_age * 40.0))
	elif _kind == "sabre":
		# Klinge kreiselt um die Hochachse wie ein geworfener Helikopter-Schlag.
		_sabre.rotation.y = _age * 26.0
		_sabre.rotation.z = 0.16 * sin(_age * 11.0)
		var glow := 0.40 + 0.10 * sin(_age * 30.0)
		_sabre_glow_mat.albedo_color = Color(_sabre_color.r, _sabre_color.g, _sabre_color.b, glow)


func _tint_sabre(color: Color) -> void:
	_sabre_color = color
	if _sabre_blade_mat == null:
		return
	_sabre_blade_mat.albedo_color = Color(1.0, 1.0, 1.0).lerp(color, 0.25)
	_sabre_glow_mat.albedo_color = Color(color.r, color.g, color.b, 0.42)
	_sabre_halo_mat.albedo_color = Color(color.r, color.g, color.b, 0.18)
	_marker_ring_mat.albedo_color = Color(color.r, color.g, color.b, 0.90)
	_marker_fill_mat.albedo_color = Color(color.r, color.g, color.b, 0.16)
	if _sabre_trail != null:
		_sabre_trail.color_ramp = FXUtil.gradient([
			[0.0, Color(1.0, 1.0, 1.0, 0.85).lerp(color, 0.5)],
			[0.35, Color(color.r, color.g, color.b, 0.6)],
			[1.0, Color(color.r, color.g, color.b, 0.0)],
		])


func _animate_marker() -> void:
	if _marker == null:
		return
	var pulse := 1.0 + 0.12 * sin(_age * 18.0)
	_marker.scale = Vector3.ONE * 0.42 * pulse
	_marker_ring_mat.albedo_color = Color(_sabre_color.r, _sabre_color.g, _sabre_color.b, 0.85)
	_marker_fill_mat.albedo_color = Color(_sabre_color.r, _sabre_color.g, _sabre_color.b, 0.16)
