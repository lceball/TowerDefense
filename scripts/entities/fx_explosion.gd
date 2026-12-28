class_name FXExplosion
extends Node3D
## Gepoolte, einmalige Explosion: Feuerball (zwei Leuchtkugeln), Schockwellenring am Boden,
## Funken, Rauchwolken, Glut und Trümmer. Größe, Farbe und Art kommen aus dem Original
## (Artillerie: Explosionsradius, Truppler/AT-ST/AT-AT: boom-Effekt) bzw. werden für den
## Boss zu mehreren Explosionen kombiniert (siehe CombatFX).

var _active: bool = false
var _time: float = 0.0
var _duration: float = 0.4
var _total: float = 1.7
var _radius: float = 1.0
var _color: Color = Color(1.0, 0.482, 0.290)
var _kind: String = "artillery"
var _body_y: float = 0.7
var _outer_factor: float = 0.85
var _inner_factor: float = 0.45
var _ring_factor: float = 1.45
var _smoke_gravity_y: float = 0.7
## Partikelqualität (nur Optik): skaliert die Mengen von Funken, Glut, Rauch und Trümmern.
var _particle_scale: float = 1.0

var _core_outer: MeshInstance3D = null
var _core_inner: MeshInstance3D = null
var _mat_outer: StandardMaterial3D = null
var _mat_inner: StandardMaterial3D = null
var _ring: MeshInstance3D = null
var _ring_mat: StandardMaterial3D = null
var _sparks: CPUParticles3D = null
var _embers: CPUParticles3D = null
var _smoke: CPUParticles3D = null
var _debris: CPUParticles3D = null
var _spark_gradient: Gradient = null
var _ember_gradient: Gradient = null
var _smoke_gradient: Gradient = null
var _debris_light: Gradient = null
var _debris_dark: Gradient = null


func _init() -> void:
	name = "Explosion"
	_build_nodes()


func _build_nodes() -> void:
	var sphere := FXUtil.particle_sphere(1.0, null, 1)
	# Feuerbälle als Alpha-Blending (nicht additiv), damit auch überlappende Explosionen
	# (Boss-Kette, Flächenschaden) ihre Orange-/Goldtöne behalten statt weiß auszubrennen.
	_mat_outer = FXUtil.glow_material(Color(1.0, 0.6, 0.3, 0.0), false, false)
	_core_outer = MeshInstance3D.new()
	_core_outer.name = "Fireball"
	_core_outer.mesh = sphere
	_core_outer.material_override = _mat_outer
	_core_outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_core_outer.visible = false
	add_child(_core_outer)

	_mat_inner = FXUtil.glow_material(Color(1.0, 0.93, 0.76, 0.0), false, false)
	_core_inner = MeshInstance3D.new()
	_core_inner.name = "FireballCore"
	_core_inner.mesh = sphere
	_core_inner.material_override = _mat_inner
	_core_inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_core_inner.visible = false
	add_child(_core_inner)

	_ring_mat = FXUtil.glow_material(Color(1.0, 0.7, 0.4, 0.0), true, false)
	_ring = MeshInstance3D.new()
	_ring.name = "Shockwave"
	_ring.mesh = HothGeometry.build_ring_mesh(0.80, 1.0, 32)
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)

	_spark_gradient = FXUtil.gradient([
		[0.0, Color(1.0, 0.98, 0.86, 1.0)],
		[0.35, Color(1.0, 0.76, 0.32, 0.95)],
		[1.0, Color(1.0, 0.32, 0.12, 0.0)],
	])
	_ember_gradient = FXUtil.gradient([
		[0.0, Color(1.0, 0.88, 0.55, 1.0)],
		[0.6, Color(1.0, 0.5, 0.2, 0.85)],
		[1.0, Color(0.55, 0.16, 0.05, 0.0)],
	])
	_smoke_gradient = FXUtil.gradient([
		[0.0, Color(0.60, 0.61, 0.66, 0.52)],
		[0.45, Color(0.44, 0.46, 0.51, 0.34)],
		[1.0, Color(0.30, 0.32, 0.38, 0.0)],
	])
	_debris_light = FXUtil.gradient([
		[0.0, Color(0.96, 0.97, 0.99, 1.0)],
		[1.0, Color(0.62, 0.66, 0.72, 1.0)],
	])
	_debris_dark = FXUtil.gradient([
		[0.0, Color(0.36, 0.39, 0.44, 1.0)],
		[1.0, Color(0.16, 0.18, 0.22, 1.0)],
	])

	_sparks = _make_particles("Sparks", FXUtil.particle_quad(0.17, true), 0.6, 0.92)
	_sparks.spread = 180.0
	_sparks.gravity = Vector3(0.0, -7.5, 0.0)
	_sparks.initial_velocity_min = 2.5
	_sparks.initial_velocity_max = 8.5
	_sparks.damping_min = 1.5
	_sparks.damping_max = 3.5
	_sparks.scale_amount_curve = FXUtil.curve([[0.0, 1.0], [0.7, 0.55], [1.0, 0.0]])
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sparks.color_ramp = _spark_gradient

	_embers = _make_particles("Embers", FXUtil.particle_sphere(0.5, FXUtil.glow_material(Color.WHITE, true, false)), 1.1, 0.85)
	_embers.spread = 65.0
	_embers.gravity = Vector3(0.0, 1.3, 0.0)
	_embers.initial_velocity_min = 1.0
	_embers.initial_velocity_max = 3.8
	_embers.damping_min = 0.8
	_embers.damping_max = 2.0
	_embers.scale_amount_curve = FXUtil.curve([[0.0, 1.0], [1.0, 0.15]])
	_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_embers.color_ramp = _ember_gradient

	_smoke = _make_particles("Smoke", FXUtil.particle_sphere(0.5, FXUtil.glow_material(Color.WHITE, false, false)), 1.4, 0.8)
	_smoke.spread = 75.0
	_smoke.initial_velocity_min = 0.7
	_smoke.initial_velocity_max = 2.4
	_smoke.damping_min = 0.9
	_smoke.damping_max = 1.8
	_smoke.scale_amount_curve = FXUtil.curve([[0.0, 0.32], [0.45, 0.78], [1.0, 1.42]])
	_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_smoke.color_ramp = _smoke_gradient

	_debris = _make_particles("Debris", _make_debris_mesh(), 0.9, 0.95)
	_debris.spread = 72.0
	_debris.gravity = Vector3(0.0, -11.0, 0.0)
	_debris.initial_velocity_min = 3.5
	_debris.initial_velocity_max = 8.5
	_debris.angular_velocity_min = -420.0
	_debris.angular_velocity_max = 420.0
	_debris.scale_amount_curve = FXUtil.curve([[0.0, 1.0], [1.0, 0.75]])
	_debris.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_debris.color_ramp = _debris_dark
	visible = false
	set_process(false)


func _make_debris_mesh() -> Mesh:
	# Facettierter Trümmersplitter (unregelmäßiges Tetraeder-ähnliches Stück)
	# statt eines Quaders: passt zu den Low-Poly-Explosionen.
	var mat := FXUtil.glow_material(Color.WHITE, false, false)
	var st := HothGeometry.begin()
	var pts: Array[Vector3] = [
		Vector3(-0.09, -0.04, -0.05), Vector3(0.10, -0.03, -0.02), Vector3(0.0, 0.07, -0.04),
		Vector3(-0.01, -0.02, 0.08), Vector3(0.04, 0.03, 0.01),
	]
	var center := Vector3(0.0, 0.0, 0.0)
	var faces := [[0, 1, 4], [1, 2, 4], [2, 0, 4], [0, 3, 1], [1, 3, 2], [2, 3, 0]]
	for f in faces:
		var a: Vector3 = pts[int(f[0])]
		var b: Vector3 = pts[int(f[1])]
		var c: Vector3 = pts[int(f[2])]
		HothGeometry.add_tri(st, a, b, c, Color.WHITE, (a + b + c) / 3.0 - center)
	return HothGeometry.commit(st, mat)


func _make_particles(node_name: String, mesh: Mesh, lifetime: float, explosiveness: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = node_name
	p.emitting = false
	p.one_shot = true
	p.amount = 8
	p.lifetime = lifetime
	p.explosiveness = explosiveness
	p.randomness = 0.45
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 70.0
	p.mesh = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


## Setzt den Partikel-Faktor (0.4 … 1.25) aus der Einstellung „Partikelqualität“.
func set_particle_scale(factor: float) -> void:
	_particle_scale = clampf(factor, 0.1, 2.0)


## Startet die Explosion an pos (Bodenpunkt). body_y = Höhe des Feuerballs über dem Boden.
func play(pos: Vector3, radius: float, color: Color, kind: String = "artillery", duration: float = 0.4, body_y: float = 0.7) -> void:
	if is_inside_tree():
		global_position = pos
	else:
		position = pos
	_radius = maxf(radius, 0.15)
	_color = color
	_kind = kind
	_duration = maxf(duration, 0.1)
	_body_y = maxf(body_y, 0.05)
	_time = 0.0
	_active = true
	visible = true
	_configure_kind(kind)
	_core_outer.position = Vector3(0.0, _body_y, 0.0)
	_core_inner.position = Vector3(0.0, _body_y, 0.0)
	_core_outer.visible = true
	_core_inner.visible = true
	_ring.visible = true
	_ring.position = Vector3(0.0, 0.09, 0.0)
	_ring.rotation = Vector3.ZERO
	_ring_mat.albedo_color = Color(_color.r, _color.g, _color.b, 0.9)
	_apply()
	_emit_particles()


func _configure_kind(kind: String) -> void:
	var size_k := 1.0
	_outer_factor = 0.85
	_inner_factor = 0.45
	_ring_factor = 1.45
	_smoke_gravity_y = 0.75
	var sparks := 24
	var spark_life := 0.55
	var spark_min := 3.0
	var spark_max := 8.5
	var embers := 10
	var smoke := 9
	var smoke_life := 1.35
	var smoke_push := 1.0
	var debris := 0
	var debris_light := false
	var debris_min := 3.2
	var debris_max := 7.2
	match kind:
		"trooper":
			size_k = 0.75
			sparks = 14
			spark_life = 0.42
			embers = 4
			smoke = 6
			smoke_life = 1.0
			smoke_push = 0.65
			debris = 12
			debris_light = true
			debris_min = 2.8
			debris_max = 6.4
		"atst":
			size_k = 1.25
			sparks = 38
			spark_life = 0.68
			embers = 18
			smoke = 16
			smoke_life = 1.6
			smoke_push = 1.25
			debris = 24
			debris_min = 3.8
			debris_max = 8.8
		"sabre":
			size_k = 0.8
			_outer_factor = 0.72
			_inner_factor = 0.34
			_ring_factor = 1.20
			sparks = 28
			spark_life = 0.38
			spark_min = 3.4
			spark_max = 8.8
			embers = 6
			smoke = 4
			smoke_life = 0.75
			smoke_push = 0.7
			debris = 0
		"boss":
			size_k = 1.9
			_outer_factor = 0.80
			_inner_factor = 0.36
			_ring_factor = 1.30
			_smoke_gravity_y = 0.9
			sparks = 78
			spark_life = 0.95
			spark_min = 4.0
			spark_max = 12.5
			embers = 42
			smoke = 32
			smoke_life = 2.1
			smoke_push = 1.6
			debris = 46
			debris_min = 4.5
			debris_max = 11.5
		_:
			pass
	# Artillerie: Explosion entspricht dem Flächenschadenradius (Original: r = splash).
	_sparks.amount = maxi(1, int(round(float(sparks) * _particle_scale)))
	_sparks.lifetime = spark_life
	_sparks.initial_velocity_min = spark_min * size_k
	_sparks.initial_velocity_max = spark_max * size_k
	_sparks.scale_amount_min = 0.38 * size_k
	_sparks.scale_amount_max = 1.15 * size_k
	_sparks.emission_sphere_radius = _radius * 0.26
	_sparks.position = Vector3(0.0, _body_y, 0.0)

	_embers.amount = maxi(1, int(round(float(embers) * _particle_scale)))
	_embers.lifetime = 0.9 + 0.45 * size_k
	_embers.scale_amount_min = 0.07 * size_k
	_embers.scale_amount_max = 0.20 * size_k
	_embers.initial_velocity_min = 1.0 * size_k
	_embers.initial_velocity_max = 3.8 * size_k
	_embers.emission_sphere_radius = maxf(_radius * 0.35, 0.4)
	_embers.position = Vector3(0.0, _body_y + 0.15, 0.0)

	_smoke.amount = maxi(1, int(round(float(smoke) * _particle_scale)))
	_smoke.lifetime = smoke_life
	_smoke.gravity = Vector3(0.0, _smoke_gravity_y, 0.0)
	_smoke.initial_velocity_min = 0.8 * smoke_push
	_smoke.initial_velocity_max = 2.6 * smoke_push
	_smoke.scale_amount_min = _radius * 0.42
	_smoke.scale_amount_max = _radius * 0.88
	_smoke.emission_sphere_radius = maxf(_radius * 0.30, 0.3)
	_smoke.position = Vector3(0.0, _body_y + 0.1, 0.0)

	_debris.amount = maxi(1, int(round(float(maxi(debris, 1)) * _particle_scale)))
	_debris.lifetime = 0.75 + 0.25 * size_k
	_debris.scale_amount_min = 0.55 * size_k
	_debris.scale_amount_max = 1.35 * size_k
	_debris.initial_velocity_min = debris_min
	_debris.initial_velocity_max = debris_max
	_debris.emission_sphere_radius = maxf(_radius * 0.20, 0.25)
	_debris.position = Vector3(0.0, _body_y, 0.0)
	_debris.color_ramp = _debris_light if debris_light else _debris_dark
	_debris.emitting = false
	_debris.visible = debris > 0
	_total = _duration + maxf(smoke_life, _debris.lifetime if debris > 0 else 0.0) + 0.15
	_debris_light_used = debris_light


var _debris_light_used: bool = false


func _emit_particles() -> void:
	_sparks.restart()
	_sparks.emitting = true
	_embers.restart()
	_embers.emitting = true
	_smoke.restart()
	_smoke.emitting = true
	if _debris.visible:
		_debris.restart()
		_debris.emitting = true


func advance(delta: float) -> void:
	if not _active:
		return
	_time += delta
	if _time >= _total:
		stop()
		return
	_apply()


func _apply() -> void:
	var c := _color
	var k := clampf(_time / _duration, 0.0, 1.0)
	var ease_out := 1.0 - pow(1.0 - k, 2.4)
	var outer_scale := _radius * (0.28 + 0.72 * ease_out) * _outer_factor
	var inner_scale := _radius * (0.14 + 0.44 * ease_out) * _inner_factor
	_core_outer.scale = Vector3(maxf(outer_scale, 0.02), maxf(outer_scale * 0.92, 0.02), maxf(outer_scale, 0.02))
	_core_inner.scale = Vector3(maxf(inner_scale, 0.02), maxf(inner_scale, 0.02), maxf(inner_scale, 0.02))
	_mat_outer.albedo_color = Color(minf(c.r * 1.0 + 0.06, 1.0), minf(c.g * 0.95 + 0.04, 1.0), minf(c.b * 0.78, 1.0), pow(1.0 - k, 1.55) * 0.80)
	_mat_inner.albedo_color = Color(1.0, 0.93, 0.76, pow(1.0 - k, 2.3) * 0.88)
	if k >= 1.0:
		_core_outer.visible = false
		_core_inner.visible = false
	var rk := clampf(_time / (_duration * 1.25), 0.0, 1.0)
	var ring_scale := _radius * (0.40 + _ring_factor * (1.0 - pow(1.0 - rk, 2.2)))
	_ring.scale = Vector3(maxf(ring_scale, 0.05), 1.0, maxf(ring_scale, 0.05))
	_ring_mat.albedo_color = Color(minf(c.r + 0.15, 1.0), minf(c.g + 0.10, 1.0), minf(c.b + 0.05, 1.0), pow(1.0 - rk, 1.25) * 0.92)
	if rk >= 1.0:
		_ring.visible = false


## Stoppt die Explosion sofort (Ende der Lebenszeit oder clear_all).
func stop() -> void:
	_active = false
	_time = 0.0
	visible = false
	_core_outer.visible = false
	_core_inner.visible = false
	_ring.visible = false
	_sparks.emitting = false
	_embers.emitting = false
	_smoke.emitting = false
	_debris.emitting = false


func is_active() -> bool:
	return _active


func get_kind() -> String:
	return _kind


func get_radius() -> float:
	return _radius


func get_color() -> Color:
	return _color


func has_light_debris() -> bool:
	return _debris_light_used


func get_particles(node_name: String) -> CPUParticles3D:
	match node_name:
		"Sparks":
			return _sparks
		"Embers":
			return _embers
		"Smoke":
			return _smoke
		"Debris":
			return _debris
	return null
