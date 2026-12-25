class_name HothWeather
extends Node3D
## Atmosphärische Partikel über Hoth: treibender Schnee in 3D, feiner
## Eiskristallstaub (Glitzer) und niedrige Schneefegen (Bodenwind). Menge folgt den
## Einstellungen "Schneefall" und "Grafikqualität".

const SNOW_BASE := {"off": 0, "low": 150, "normal": 400, "high": 680}

var _snow: GPUParticles3D
var _dust: GPUParticles3D
var _spindrift: GPUParticles3D
var _snow_active := 0
var _dust_active := 0
var _spindrift_active := 0


func _ready() -> void:
	var soft_texture := _make_soft_dot_texture()
	_snow = _make_snow_system(soft_texture)
	_dust = _make_dust_system(soft_texture)
	_spindrift = _make_spindrift_system(soft_texture)
	add_child(_snow)
	add_child(_dust)
	add_child(_spindrift)
	apply_settings("normal", "high")


func _make_soft_dot_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.72),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.width = 32
	tex.height = 32
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	return tex


func _fade_ramp(alpha_peak: float) -> GradientTexture1D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.12, 0.5, 0.86, 1.0])
	gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, alpha_peak),
		Color(1.0, 1.0, 1.0, alpha_peak * 0.8),
		Color(1.0, 1.0, 1.0, alpha_peak),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var tex := GradientTexture1D.new()
	tex.gradient = gradient
	tex.width = 64
	return tex


func _make_snow_system(soft_texture: Texture2D) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.name = "DriftingSnow"
	particles.amount = 400
	particles.lifetime = 9.0
	particles.preprocess = 9.0
	particles.explosiveness = 0.0
	particles.randomness = 0.55
	particles.fixed_fps = 30
	particles.interpolate = true
	particles.local_coords = false
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.visibility_aabb = AABB(Vector3(-42.0, -10.0, -32.0), Vector3(88.0, 38.0, 70.0))
	particles.position = Vector3(2.0, 9.0, 2.0)

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(34.0, 9.0, 26.0)
	pm.direction = Vector3(1.0, -0.30, 0.36)
	pm.spread = 24.0
	pm.initial_velocity_min = 1.25
	pm.initial_velocity_max = 3.0
	pm.gravity = Vector3(0.55, -0.95, 0.30)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.9
	pm.turbulence_noise_scale = 3.4
	pm.turbulence_noise_speed = Vector3(0.18, 0.06, 0.10)
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.22
	pm.scale_min = 0.55
	pm.scale_max = 1.45
	pm.color = Color(1.0, 1.0, 1.0, 0.95)
	pm.color_ramp = _fade_ramp(0.86)
	particles.process_material = pm

	var quad := QuadMesh.new()
	quad.size = Vector2(0.085, 0.085)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = soft_texture
	mat.albedo_color = Color(1.0, 1.0, 1.0, 0.9)
	mat.disable_receive_shadows = true
	mat.proximity_fade_enabled = true
	mat.proximity_fade_distance = 1.2
	quad.material = mat
	particles.draw_pass_1 = quad
	return particles


func _make_dust_system(soft_texture: Texture2D) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.name = "IceDust"
	particles.amount = 90
	particles.lifetime = 7.0
	particles.preprocess = 7.0
	particles.randomness = 0.7
	particles.fixed_fps = 24
	particles.interpolate = true
	particles.local_coords = false
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.visibility_aabb = AABB(Vector3(-36.0, -8.0, -28.0), Vector3(76.0, 32.0, 62.0))
	particles.position = Vector3(2.0, 7.0, 2.0)

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(28.0, 7.0, 21.0)
	pm.direction = Vector3(0.65, 0.28, -0.25)
	pm.spread = 42.0
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3(0.16, -0.06, 0.08)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.1
	pm.turbulence_noise_scale = 2.6
	pm.turbulence_noise_speed = Vector3(0.10, 0.05, 0.08)
	pm.turbulence_influence_min = 0.04
	pm.turbulence_influence_max = 0.16
	pm.scale_min = 0.45
	pm.scale_max = 1.15
	pm.color = Color(1.0, 1.0, 1.0, 0.85)
	pm.color_ramp = _fade_ramp(0.7)
	particles.process_material = pm

	var quad := QuadMesh.new()
	quad.size = Vector2(0.055, 0.055)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = soft_texture
	mat.albedo_color = Color(0.78, 0.90, 1.0, 0.8)
	mat.disable_receive_shadows = true
	quad.material = mat
	particles.draw_pass_1 = quad
	return particles


## Niedriges Schneefegen dicht über dem Boden: lange, flache Schleier, die mit dem
## Wind über das Spielfeld ziehen und die Straße und Snowspeeder lebendiger wirken lassen.
func _make_spindrift_system(soft_texture: Texture2D) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.name = "Spindrift"
	particles.amount = 120
	particles.lifetime = 5.0
	particles.preprocess = 5.0
	particles.explosiveness = 0.0
	particles.randomness = 0.6
	particles.fixed_fps = 30
	particles.interpolate = true
	particles.local_coords = false
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.visibility_aabb = AABB(Vector3(-44.0, -3.0, -32.0), Vector3(92.0, 10.0, 68.0))
	particles.position = Vector3(2.0, 0.55, 2.0)

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(34.0, 0.35, 24.0)
	pm.direction = Vector3(1.0, 0.04, 0.28)
	pm.spread = 9.0
	pm.initial_velocity_min = 3.2
	pm.initial_velocity_max = 5.4
	pm.gravity = Vector3(0.20, -0.04, 0.10)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.8
	pm.turbulence_noise_scale = 3.8
	pm.turbulence_noise_speed = Vector3(0.12, 0.04, 0.08)
	pm.turbulence_influence_min = 0.03
	pm.turbulence_influence_max = 0.12
	pm.scale_min = 0.7
	pm.scale_max = 1.6
	pm.color = Color(1.0, 1.0, 1.0, 0.62)
	pm.color_ramp = _fade_ramp(0.55)
	particles.process_material = pm

	var quad := QuadMesh.new()
	quad.size = Vector2(0.20, 0.075)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = soft_texture
	mat.albedo_color = Color(0.94, 0.97, 1.0, 0.62)
	mat.disable_receive_shadows = true
	mat.proximity_fade_enabled = true
	mat.proximity_fade_distance = 1.4
	quad.material = mat
	particles.draw_pass_1 = quad
	return particles


## Übernimmt Schneemenge und Umgebungsdetailqualität (low/medium/high/ultra) aus den
## Einstellungen. Der Faktor skaliert nur die Optik (3D-Schnee, Eiskristallstaub,
## Schneefegen).
func apply_settings(snow_level: String, env_detail: String = "high") -> void:
	var factor := float(GameSettings.ENV_DETAIL_SNOW_FACTOR.get(env_detail, 1.0))
	var base: int = int(SNOW_BASE.get(snow_level, 400))
	var snow_count := int(round(float(base) * factor))
	var dust_count := int(round(float(base) * 0.22 * factor)) if base > 0 else 0
	var spindrift_count := int(round(float(base) * 0.30 * factor)) if base > 0 else 0
	_snow_active = snow_count
	_dust_active = dust_count
	_spindrift_active = spindrift_count
	_snow.amount = maxi(1, snow_count)
	_snow.emitting = snow_count > 0
	_snow.visible = snow_count > 0
	_dust.amount = maxi(1, dust_count)
	_dust.emitting = dust_count > 0
	_dust.visible = dust_count > 0
	_spindrift.amount = maxi(1, spindrift_count)
	_spindrift.emitting = spindrift_count > 0
	_spindrift.visible = spindrift_count > 0


func get_snow_particles() -> GPUParticles3D:
	return _snow


func get_dust_particles() -> GPUParticles3D:
	return _dust


func get_spindrift_particles() -> GPUParticles3D:
	return _spindrift


func get_active_snow_count() -> int:
	return _snow_active


func get_active_dust_count() -> int:
	return _dust_active


func get_active_spindrift_count() -> int:
	return _spindrift_active
