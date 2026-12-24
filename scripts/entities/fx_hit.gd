class_name FXHit
extends Node3D
## Gepoolter Treffereffekt: kurzer Leuchtblitz, expandierender Ring und Funken.
## Farbe: gelb für Blaster (#ffe37a), cyan für Ionen (#58c7ff) – wie im Original.

const DURATION := 0.24
const SPARK_LIFETIME := 0.34

var _active: bool = false
var _time: float = 0.0
var _ion: bool = false
var _size: float = 1.0
## Partikelqualität (nur Optik): skaliert die Funkenmenge.
var _particle_scale: float = 1.0

var _flash: MeshInstance3D = null
var _flash_mat: StandardMaterial3D = null
var _ring: MeshInstance3D = null
var _ring_mat: StandardMaterial3D = null
var _sparks: CPUParticles3D = null


func _init() -> void:
	name = "Hit"
	_flash_mat = FXUtil.glow_material(Color(1.0, 0.9, 0.55, 0.0), true, false)
	_flash = MeshInstance3D.new()
	_flash.name = "Flash"
	_flash.mesh = FXUtil.particle_sphere(0.5, null, 12, 6)
	_flash.material_override = _flash_mat
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash.visible = false
	add_child(_flash)

	_ring_mat = FXUtil.glow_material(Color(1.0, 0.89, 0.48, 0.0), true, false)
	_ring = MeshInstance3D.new()
	_ring.name = "Ring"
	_ring.mesh = HothGeometry.build_ring_mesh(0.78, 1.0, 24)
	_ring.material_override = _ring_mat
	_ring.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)

	_sparks = CPUParticles3D.new()
	_sparks.name = "Sparks"
	_sparks.emitting = false
	_sparks.one_shot = true
	_sparks.amount = 9
	_sparks.lifetime = SPARK_LIFETIME
	_sparks.explosiveness = 0.95
	_sparks.randomness = 0.5
	_sparks.local_coords = false
	_sparks.direction = Vector3.UP
	_sparks.spread = 180.0
	_sparks.gravity = Vector3(0.0, -5.0, 0.0)
	_sparks.initial_velocity_min = 1.6
	_sparks.initial_velocity_max = 4.4
	_sparks.damping_min = 1.5
	_sparks.damping_max = 3.0
	_sparks.scale_amount_min = 0.45
	_sparks.scale_amount_max = 0.9
	_sparks.scale_amount_curve = FXUtil.curve([[0.0, 1.0], [1.0, 0.0]])
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sparks.emission_sphere_radius = 0.12
	_sparks.mesh = FXUtil.particle_quad(0.11, true)
	_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sparks)
	visible = false
	set_process(false)


## Setzt den Partikel-Faktor (0.4 … 1.25) aus der Einstellung „Partikelqualität“.
func set_particle_scale(factor: float) -> void:
	_particle_scale = clampf(factor, 0.1, 2.0)


## Spielt einen Treffer an pos ab. ion = true für cyanfarbene Ionenenergie.
## color_override mit Alpha > 0 ersetzt die Farbe (z. B. für Lichtschwerttreffer).
func play(pos: Vector3, ion: bool = false, size: float = 1.0, color_override: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
	global_position = pos
	_ion = ion
	_size = clampf(size, 0.6, 2.2)
	_time = 0.0
	_active = true
	visible = true
	var col := Color(0.345, 0.780, 1.0) if ion else Color(1.0, 0.890, 0.478)
	if color_override.a > 0.0:
		col = color_override
	_flash_mat.albedo_color = Color(col.r, col.g, col.b, 0.95)
	_ring_mat.albedo_color = Color(col.r, col.g, col.b, 0.9)
	_sparks.color_ramp = FXUtil.gradient([
		[0.0, Color(1.0, 1.0, 1.0, 1.0)],
		[0.35, Color(col.r, col.g, col.b, 0.95)],
		[1.0, Color(col.r * 0.6, col.g * 0.7, col.b, 0.0)],
	])
	_sparks.amount = maxi(1, int(round(float(14 if ion else 9) * _particle_scale)))
	_sparks.restart()
	_sparks.emitting = true
	_apply()


func advance(delta: float) -> void:
	if not _active:
		return
	_time += delta
	if _time >= DURATION:
		_active = false
		visible = false
		return
	_apply()


func _apply() -> void:
	var k := clampf(_time / DURATION, 0.0, 1.0)
	var fade := 1.0 - k
	# Heller Kern, schnell kleiner werdend.
	var fs := _size * (0.24 + 0.42 * pow(1.0 - k, 1.6))
	_flash.scale = Vector3.ONE * fs
	_flash_mat.albedo_color.a = pow(fade, 1.5) * 0.95
	# Ring wächst und verblasst (bei Ionen etwas größer und länger sichtbar).
	var ring_scale := _size * (0.35 if _ion else 0.28) * (0.5 + 1.6 * (1.0 - pow(fade, 2.0)))
	_ring.scale = Vector3(ring_scale, 1.0, ring_scale)
	_ring_mat.albedo_color.a = pow(fade, 1.2) * 0.85
	_ring.rotation.z = _time * 5.0


func is_active() -> bool:
	return _active


func is_ion_hit() -> bool:
	return _ion


func stop() -> void:
	_active = false
	_time = 0.0
	visible = false
	_sparks.emitting = false
