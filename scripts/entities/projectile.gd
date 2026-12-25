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
var _vs_armored: float = 0.0
var _vs_boss: float = 0.0
var _special: bool = false
var _nova: bool = false
var _stun: float = 0.0
var _execute_pct: float = 0.0
## Eröffnungsbonus gegen Gegner mit vollem Leben (z. B. Kopfschuss, Eröffnungshieb).
var _opening_pct: float = 0.0
## Jagdbonus gegen gebremste Gegner (z. B. Wirbeljäger, Schwächenjäger).
var _vs_slowed_pct: float = 0.0
## Merkt sich vor dem Einschlag, ob das Ziel markiert war (501st "Kettenaufschaltung").
var _hit_marked: bool = false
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
	_vs_armored = 0.0
	_vs_boss = 0.0
	_special = false
	_nova = false
	_stun = 0.0
	_execute_pct = 0.0
	_opening_pct = 0.0
	_vs_slowed_pct = 0.0
	_level = 1
	_tower = null
	global_position = origin
	_apply_visual_sizes()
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
	_vs_armored = float(options.get("vs_armored", 0.0))
	_vs_boss = float(options.get("vs_boss", 0.0))
	_special = bool(options.get("special", false))
	_nova = bool(options.get("nova", false))
	_stun = float(options.get("stun", 0.0))
	_execute_pct = clampf(float(options.get("execute_pct", 0.0)), 0.0, 1.0)
	_opening_pct = clampf(float(options.get("opening_pct", 0.0)), 0.0, 1.0)
	_vs_slowed_pct = clampf(float(options.get("vs_slowed_pct", 0.0)), 0.0, 1.0)
	_hit_marked = false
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
		# Vor dem Schaden merken: ein tödlicher Treffer entfernt die Markierung.
		_hit_marked = struck.is_marked()
		# Gebremst-Status vor der eigenen Bremse des Schusses erfassen (Jagdbonus).
		var was_slowed := struck.get_slow_factor() < 0.999
		if _slow_factor > 0.0 and _slow_duration > 0.0:
			struck.apply_slow(_slow_factor, _slow_duration)
		if _stun > 0.0 and struck.is_alive():
			struck.stun(_stun)
		var scaled := _damage
		if _vs_armored > 0.0 and struck.get_armor() > 0.0:
			scaled *= 1.0 + _vs_armored
		if _vs_boss > 0.0 and struck.is_boss():
			scaled *= 1.0 + _vs_boss
		# Finisher (Meisterfähigkeit): Bonusschaden gegen geschwächte Gegner.
		if _execute_pct > 0.0 and struck.health / maxf(struck.max_health, 1.0) <= SkillTrees.EXECUTE_THRESHOLD:
			scaled *= 1.0 + _execute_pct
		# Eröffnungsbonus gegen Gegner mit vollem Leben (z. B. Kopfschuss).
		if _opening_pct > 0.0 and struck.health >= struck.max_health - 0.001:
			scaled *= 1.0 + _opening_pct
		# Jagdbonus gegen Gegner, die schon vor diesem Schuss gebremst waren.
		if _vs_slowed_pct > 0.0 and was_slowed:
			scaled *= 1.0 + _vs_slowed_pct
		# Rüstungsdurchdringung: ein Teil der Panzerung wird umgangen (0 = wie bisher).
		var armor := struck.get_armor() * (1.0 - _armor_pierce)
		var applied := GameData.hit_damage(scaled, armor, _ion_bonus)
		var dealt: float = struck.take_damage(applied)
		_active = false
		hit.emit(struck, dealt)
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


func get_vs_armored() -> float:
	return _vs_armored


func get_vs_boss() -> float:
	return _vs_boss


## True, wenn der Schuss als Spezialangriff (Volltreffer/Feuerstoß/schwerer Angriff) fliegt.
func is_special() -> bool:
	return _special


## True, wenn dieser Schuss eine Schockwelle (nova) am Ziel auslöst.
func is_nova() -> bool:
	return _nova


## Betäubungsdauer beim Einschlag in Sekunden (0 = keine Betäubung).
func get_stun() -> float:
	return _stun


## Finisher-Bonus gegen geschwächte Gegner (0 = keiner).
func get_execute_pct() -> float:
	return _execute_pct


func get_opening_pct() -> float:
	return _opening_pct


func get_vs_slowed_pct() -> float:
	return _vs_slowed_pct


## True, wenn das Ziel beim Einschlag markiert war (auch wenn es am Treffer stirbt).
func was_target_marked() -> bool:
	return _hit_marked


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
	# Low-Poly-Bausteine: facettierte Kugeln und Kristallformen statt glatter Kugeln.
	var orb_outer := _build_orb_mesh(10, 5)
	var orb_mid := _build_orb_mesh(8, 4)
	var orb_core := _build_orb_mesh(6, 2)
	var orb_halo := _build_orb_mesh(10, 5)
	# Blaster: facettierter Energie-Kristall (6-kant außen, 4-kant Kern).
	_bolt = Node3D.new()
	_bolt.name = "BlasterBolt"
	add_child(_bolt)
	_bolt_glow_mat = FXUtil.glow_material(Color(1.0, 0.82, 0.34, 0.62), true, false)
	_bolt_glow = MeshInstance3D.new()
	_bolt_glow.mesh = _build_bolt_mesh(6)
	_bolt_glow.material_override = _bolt_glow_mat
	_bolt_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolt.add_child(_bolt_glow)
	var core_mat := FXUtil.glow_material(Color(1.0, 0.97, 0.82, 0.98), true, false)
	_bolt_core = MeshInstance3D.new()
	_bolt_core.mesh = _build_bolt_mesh(4)
	_bolt_core.material_override = core_mat
	_bolt_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolt.add_child(_bolt_core)

	# Ion: cyanfarbene Energiekugel mit pulsierendem Ring.
	_ion = Node3D.new()
	_ion.name = "IonOrb"
	add_child(_ion)
	_ion_glow_mat = FXUtil.glow_material(Color(0.25, 0.70, 1.0, 0.58), true, false)
	var ion_glow := MeshInstance3D.new()
	ion_glow.mesh = orb_outer
	ion_glow.material_override = _ion_glow_mat
	ion_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ion.add_child(ion_glow)
	var ion_mid_mat := FXUtil.glow_material(Color(0.45, 0.85, 1.0, 0.92), true, false)
	var ion_mid := MeshInstance3D.new()
	ion_mid.name = "IonMid"
	ion_mid.mesh = orb_mid
	ion_mid.material_override = ion_mid_mat
	ion_mid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ion_mid.scale = Vector3.ONE * 0.55
	_ion.add_child(ion_mid)
	var ion_white_mat := FXUtil.glow_material(Color(0.92, 0.99, 1.0, 1.0), true, false)
	var ion_white := MeshInstance3D.new()
	ion_white.name = "IonCore"
	ion_white.mesh = orb_core
	ion_white.material_override = ion_white_mat
	ion_white.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ion_white.scale = Vector3.ONE * 0.26
	_ion.add_child(ion_white)
	_ion_ring_mat = FXUtil.glow_material(Color(0.60, 0.90, 1.0, 0.85), true, false)
	_ion_ring = MeshInstance3D.new()
	_ion_ring.name = "IonRing"
	_ion_ring.mesh = _build_ion_ring_mesh()
	_ion_ring.material_override = _ion_ring_mat
	_ion_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ion_ring.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	_ion.add_child(_ion_ring)

	# Geworfenes Lichtschwert: metallener Griff, leuchtende Klinge mit Schein und Wischspur.
	_sabre = Node3D.new()
	_sabre.name = "SabreThrow"
	add_child(_sabre)
	var hilt_mat := SurfaceLibrary.create("trooper", {
		"base_color": Color.WHITE, "roughness_base": 0.32, "metallic_base": 0.85,
		"panel_scale": 6.0, "panel_strength": 0.45, "snow_amount": 0.0, "frost": 0.0,
		"ground_grime": 0.0, "grime": 0.15, "wear": 0.22, "sparkle": 0.0,
	})
	var hilt := MeshInstance3D.new()
	hilt.name = "Hilt"
	hilt.mesh = _build_hilt_mesh()
	hilt.material_override = hilt_mat
	hilt.rotation = Vector3(0.0, 0.0, PI * 0.5)
	hilt.position = Vector3(-0.53, 0.0, 0.0)
	hilt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sabre.add_child(hilt)
	_sabre_blade_mat = FXUtil.glow_material(Color(1.0, 0.98, 0.92, 1.0), true, false)
	var blade := MeshInstance3D.new()
	blade.name = "Blade"
	blade.mesh = _build_blade_mesh(0.024, 0.86, 0.12, 6)
	blade.material_override = _sabre_blade_mat
	blade.rotation = Vector3(0.0, 0.0, PI * 0.5)
	blade.position = Vector3(0.02, 0.0, 0.0)
	blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sabre.add_child(blade)
	_sabre_glow_mat = FXUtil.glow_material(Color(0.4, 0.8, 1.0, 0.42), true, false)
	var glow := MeshInstance3D.new()
	glow.name = "BladeGlow"
	glow.mesh = _build_blade_mesh(0.062, 0.94, 0.14, 6)
	glow.material_override = _sabre_glow_mat
	glow.rotation = Vector3(0.0, 0.0, PI * 0.5)
	glow.position = Vector3(0.02, 0.0, 0.0)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sabre.add_child(glow)
	_sabre_halo_mat = FXUtil.glow_material(Color(0.4, 0.8, 1.0, 0.20), true, false)
	var halo := MeshInstance3D.new()
	halo.name = "SabreHalo"
	halo.mesh = orb_halo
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
	fill.mesh = HothGeometry.build_disc_mesh(8, 0.0)
	fill.material_override = _marker_fill_mat
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.add_child(fill)
	_marker_ring_mat = FXUtil.glow_material(Color(0.35, 0.70, 1.0, 0.90), true, false)
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	ring.mesh = _build_marker_ring_mesh()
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


# --- Low-Poly-Mesh-Bausteine (weiße Vertexfarbe, Material färbt) -----------------

## Facettierter Energie-Bolzen entlang Z: Spindel aus mehreren Ringen mit harten
## Kanten und Spitzen (Profil: [z, radius] von Heck zu Spitze).
static func _build_bolt_mesh(sides: int) -> ArrayMesh:
	var st := HothGeometry.begin()
	var profile: Array = [[0.50, 0.0], [0.30, 0.62], [0.06, 1.0], [-0.22, 0.66], [-0.50, 0.0]]
	for i in profile.size() - 1:
		var za: float = profile[i][0]
		var ra: float = profile[i][1]
		var zb: float = profile[i + 1][0]
		var rb: float = profile[i + 1][1]
		for s in sides:
			var a0 := TAU * float(s) / float(sides)
			var a1 := TAU * float(s + 1) / float(sides)
			var am := (a0 + a1) * 0.5
			var out := Vector3(cos(am), sin(am), 0.0)
			var pa0 := Vector3(cos(a0) * ra, sin(a0) * ra, za)
			var pa1 := Vector3(cos(a1) * ra, sin(a1) * ra, za)
			var pb0 := Vector3(cos(a0) * rb, sin(a0) * rb, zb)
			var pb1 := Vector3(cos(a1) * rb, sin(a1) * rb, zb)
			if ra <= 0.0001:
				HothGeometry.add_tri(st, pa0, pb0, pb1, Color.WHITE, out)
			elif rb <= 0.0001:
				HothGeometry.add_tri(st, pa0, pa1, pb0, Color.WHITE, out)
			else:
				HothGeometry.add_tri(st, pa0, pa1, pb1, Color.WHITE, out)
				HothGeometry.add_tri(st, pa0, pb1, pb0, Color.WHITE, out)
	return HothGeometry.commit(st)


## Facettierte Kugel (Einheitsradius) für Leuchtkerne und Schein.
static func _build_orb_mesh(segments: int, rings: int) -> ArrayMesh:
	var st := HothGeometry.begin()
	HothGeometry.add_sphere(st, Vector3.ZERO, 1.0, Color.WHITE, segments, rings)
	return HothGeometry.commit(st)


## Ionen-Ring: schräg gestellter 12-eck-Ring mit vier facettierten Energiespitzen.
static func _build_ion_ring_mesh() -> ArrayMesh:
	var st := HothGeometry.begin()
	var segments := 12
	var r_in := 0.72
	var r_out := 1.0
	for s in segments:
		var a0 := TAU * float(s) / float(segments)
		var a1 := TAU * float(s + 1) / float(segments)
		var p00 := Vector3(cos(a0) * r_in, -0.05, sin(a0) * r_in)
		var p01 := Vector3(cos(a1) * r_in, -0.05, sin(a1) * r_in)
		var p10 := Vector3(cos(a0) * r_out, 0.05, sin(a0) * r_out)
		var p11 := Vector3(cos(a1) * r_out, 0.05, sin(a1) * r_out)
		HothGeometry.add_tri(st, p00, p01, p11, Color.WHITE, Vector3.UP)
		HothGeometry.add_tri(st, p00, p11, p10, Color.WHITE, Vector3.UP)
	for k in 4:
		var a := TAU * float(k) / 4.0 + TAU * 0.125
		var yb := Vector3(cos(a), 0.0, sin(a))
		var zb := Vector3.UP
		var basis := Basis(yb.cross(zb), yb, zb)
		HothGeometry.add_cyl(st, yb * 1.04, 0.0, 0.085, 0.26, 4, Color.WHITE, basis, false, true)
	return HothGeometry.commit(st)


## Klinge entlang der lokalen Y-Achse: Basis oben (+Y), facettierter Schaft und
## scharfe Spitze unten (-Y).
static func _build_blade_mesh(radius: float, length: float, tip_len: float, sides: int) -> ArrayMesh:
	var st := HothGeometry.begin()
	var hh := length * 0.5
	var body_h := length - tip_len
	HothGeometry.add_cyl(st, Vector3(0.0, tip_len * 0.5, 0.0), radius * 1.06, radius * 0.80, body_h, sides, Color.WHITE)
	HothGeometry.add_cyl(st, Vector3(0.0, -hh + tip_len * 0.5, 0.0), radius * 0.80, 0.0, tip_len, sides, Color.WHITE, Basis.IDENTITY, false, false)
	HothGeometry.add_cyl(st, Vector3(0.0, hh - 0.012, 0.0), radius * 1.12, radius * 1.24, 0.024, sides, Color.WHITE)
	return HothGeometry.commit(st)


## Lichtschwert-Griff: facettierter Strahler, geriffelter Silberkörper, goldener
## Knauf und Aktivierungsknopf (Vertexfarben in sRGB).
static func _build_hilt_mesh() -> ArrayMesh:
	var st := HothGeometry.begin()
	var silver := Color(0.84, 0.87, 0.92)
	var dark := Color(0.30, 0.32, 0.38)
	var gold := Color(0.95, 0.76, 0.36)
	var emitter_col := Color(0.20, 0.22, 0.26)
	# Strahler unten (-Y): dunkler Schacht mit goldener Ringschulter.
	HothGeometry.add_cyl(st, Vector3(0.0, -0.107, 0.0), 0.030, 0.024, 0.026, 8, emitter_col)
	HothGeometry.add_cyl(st, Vector3(0.0, -0.080, 0.0), 0.038, 0.038, 0.022, 8, gold)
	# Griffkörper aus Silber mit drei dunklen Rillenringen.
	HothGeometry.add_cyl(st, Vector3(0.0, -0.008, 0.0), 0.028, 0.028, 0.122, 8, silver)
	for i in 3:
		HothGeometry.add_cyl(st, Vector3(0.0, -0.042 + 0.034 * float(i), 0.0), 0.0325, 0.0325, 0.014, 8, dark)
	# Knauf: silberner Hals und goldene Kappe.
	HothGeometry.add_cyl(st, Vector3(0.0, 0.070, 0.0), 0.031, 0.029, 0.034, 8, silver)
	HothGeometry.add_cyl(st, Vector3(0.0, 0.100, 0.0), 0.037, 0.031, 0.026, 8, gold)
	# Aktivierungsknopf als kleine Quader an der Seite.
	HothGeometry.add_box(st, Vector3(0.032, -0.006, 0.0), Vector3(0.018, 0.044, 0.024), gold)
	HothGeometry.add_box(st, Vector3(0.0, -0.006, 0.032), Vector3(0.022, 0.030, 0.014), dark)
	return HothGeometry.commit(st)


## Zielmarkierung: 16-eck-Ring mit vier Markierungsspitzen nach innen.
static func _build_marker_ring_mesh() -> ArrayMesh:
	var st := HothGeometry.begin()
	var segments := 16
	for s in segments:
		var a0 := TAU * float(s) / float(segments)
		var a1 := TAU * float(s + 1) / float(segments)
		var p0 := Vector3(cos(a0), 0.0, sin(a0))
		var p1 := Vector3(cos(a1), 0.0, sin(a1))
		HothGeometry.add_quad(st, p0, p1, p1 * 0.82, p0 * 0.82, Color.WHITE, Vector3.UP)
	for k in 4:
		var a := TAU * float(k) / 4.0
		var dir := Vector3(cos(a), 0.0, sin(a))
		var side := Vector3(-dir.z, 0.0, dir.x)
		HothGeometry.add_tri(st, dir * 0.82 + side * 0.07, dir * 0.82 - side * 0.07, dir * 0.58, Color.WHITE, Vector3.UP)
	return HothGeometry.commit(st)
