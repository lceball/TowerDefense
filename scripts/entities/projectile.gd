class_name Projectile
extends Node3D
## Gepooltes Projektil mit drei Typen (Original: spiel.js fireTower):
## - blaster: zielsuchender gelber Leuchtbolzen, Schaden nach Panzerung.
## - ion: zielsuchende cyanfarbene Energiekugel mit Ring; verlangsamt beim Treffer und
##   multipliziert den Schaden mit dem Ionenbonus, bevor die Panzerung abzieht.
## - artillery: Granate auf einer Bogenbahn zur vorhergesagten Zielposition, Zielmarkierung
##   am Boden; beim Einschlag meldet sie exploded() für den Flächenschaden (Game).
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
var _level: int = 1
var _tower: Tower = null
var _age: float = 0.0

# Artillerie: Bogenflug von der Mündung zum Zielpunkt.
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
var _shell: Node3D = null
var _shell_trail: CPUParticles3D = null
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
	_level = 1
	_tower = null
	global_position = origin
	_show_kind()


## Startet einen Schuss mit Typ und Zusatzwerten (aus Game über fire_typed).
## options: kind, speed, level, ion_bonus, slow, slow_duration, splash, land_pos,
## travel_time, tower.
func launch_shot(origin: Vector3, target: Enemy, damage: float, default_speed: float, options: Dictionary) -> void:
	_ensure_visual()
	_begin()
	var kind := str(options.get("kind", "blaster"))
	if kind != "ion" and kind != "artillery":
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
	_tower = options.get("tower") as Tower
	_ballistic = _kind == "artillery"
	_arc_height = GameData.px(GameData.ARTILLERY_ARC_HEIGHT_PX)
	global_position = origin
	_start_pos = origin
	if _ballistic:
		_target = null
		_land_pos = options.get("land_pos", origin)
		_travel_time = maxf(0.1, float(options.get("travel_time", 0.5)))
		_travel = 0.0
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


func is_artillery() -> bool:
	return _kind == "artillery"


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

	# Artillerie: dunkle Granate mit Glut und Leuchtspur.
	_shell = Node3D.new()
	_shell.name = "ArtilleryShell"
	add_child(_shell)
	var shell_mat := StandardMaterial3D.new()
	shell_mat.albedo_color = Color(0.17, 0.16, 0.15)
	shell_mat.metallic = 0.55
	shell_mat.roughness = 0.42
	var shell_body := MeshInstance3D.new()
	shell_body.mesh = sphere
	shell_body.material_override = shell_mat
	shell_body.scale = Vector3(0.15, 0.15, 0.22)
	shell_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shell.add_child(shell_body)
	var band_mat := FXUtil.glow_material(Color(1.0, 0.60, 0.25, 0.95), true, false)
	var band := MeshInstance3D.new()
	band.name = "ShellGlow"
	band.mesh = HothGeometry.build_ring_mesh(0.80, 1.0, 14)
	band.material_override = band_mat
	band.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	band.scale = Vector3(0.19, 0.35, 0.19)
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shell.add_child(band)
	var shell_glow_mat := FXUtil.glow_material(Color(1.0, 0.55, 0.24, 0.5), true, false)
	var halo := MeshInstance3D.new()
	halo.name = "ShellHalo"
	halo.mesh = sphere
	halo.material_override = shell_glow_mat
	halo.scale = Vector3.ONE * 0.30
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shell.add_child(halo)
	_shell_trail = CPUParticles3D.new()
	_shell_trail.name = "Trail"
	_shell_trail.emitting = false
	_shell_trail.amount = 16
	_shell_trail.lifetime = 0.38
	_shell_trail.explosiveness = 0.0
	_shell_trail.randomness = 0.4
	_shell_trail.local_coords = false
	_shell_trail.direction = Vector3.UP
	_shell_trail.spread = 60.0
	_shell_trail.gravity = Vector3(0.0, 0.4, 0.0)
	_shell_trail.initial_velocity_min = 0.1
	_shell_trail.initial_velocity_max = 0.5
	_shell_trail.scale_amount_min = 0.25
	_shell_trail.scale_amount_max = 0.55
	_shell_trail.scale_amount_curve = FXUtil.curve([[0.0, 1.0], [1.0, 0.0]])
	_shell_trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_shell_trail.emission_sphere_radius = 0.06
	_shell_trail.mesh = FXUtil.particle_quad(0.24, true)
	_shell_trail.color_ramp = FXUtil.gradient([
		[0.0, Color(1.0, 0.82, 0.48, 0.9)],
		[0.4, Color(1.0, 0.52, 0.22, 0.65)],
		[1.0, Color(0.5, 0.2, 0.1, 0.0)],
	])
	_shell_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shell.add_child(_shell_trail)

	# Zielmarkierung am Boden: pulsierender Leuchtring mit Fläche (Original: render.js drawShot).
	_marker = Node3D.new()
	_marker.name = "TargetMarker"
	_marker.top_level = true
	_marker.visible = false
	add_child(_marker)
	_marker_fill_mat = FXUtil.glow_material(Color(1.0, 0.482, 0.290, 0.16), true, false)
	var fill := MeshInstance3D.new()
	fill.name = "Fill"
	fill.mesh = HothGeometry.build_disc_mesh(20, 0.0)
	fill.material_override = _marker_fill_mat
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.add_child(fill)
	_marker_ring_mat = FXUtil.glow_material(Color(1.0, 0.482, 0.290, 0.90), true, false)
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	ring.mesh = HothGeometry.build_ring_mesh(0.82, 1.0, 24)
	ring.material_override = _marker_ring_mat
	ring.position = Vector3(0.0, 0.01, 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.add_child(ring)
	_bolt.visible = false
	_ion.visible = false
	_shell.visible = false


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
	# Artillerie: Granate wächst leicht mit der Stufe (Mörser / schwerer Mörser).
	var shell_k := 1.0 + 0.12 * level_k
	_shell.scale = Vector3.ONE * shell_k
	_marker.scale = Vector3.ONE * 0.42


func _show_kind() -> void:
	_bolt.visible = _kind == "blaster"
	_ion.visible = _kind == "ion"
	_shell.visible = _kind == "artillery"
	_marker.visible = _ballistic
	if _shell_trail != null:
		_shell_trail.emitting = _ballistic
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


func _animate_marker() -> void:
	if _marker == null:
		return
	var pulse := 1.0 + 0.12 * sin(_age * 18.0)
	_marker.scale = Vector3.ONE * 0.42 * pulse
	_marker_ring_mat.albedo_color = Color(1.0, 0.482, 0.290, 0.85)
	_marker_fill_mat.albedo_color = Color(1.0, 0.482, 0.290, 0.16)
