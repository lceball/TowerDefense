class_name HothEnvironment
extends WorldEnvironment
## Atmosphäre der Hoth-Welt: Himmel-Shader mit Sonne und Sternen, tief stehende
## Sonne mit weichen Schatten, kühles Fülllicht, Dunst, SSAO und Glow.

## Lichtrichtung der Sonne: 25° über dem Horizont, 15° rechts von Norden.
## Sie bleibt höher als die sichtbare Scheibe, damit der Schnee so hell bleibt wie zuvor.
const SUN_DIRECTION := Vector3(0.235, 0.423, -0.875)
## Sichtbare Sonnenscheibe im Himmel: 4,4° über dem Horizont, im Gebirgspass (siehe HothTerrain).
const SUN_DISC_DIRECTION := Vector3(0.258, 0.077, -0.963)
const SUN_COLOR := Color(1.0, 0.88, 0.74)
const SUN_ENERGY := 3.35
const FILL_COLOR := Color(0.52, 0.68, 0.92)
const FILL_ENERGY := 0.26
const FOG_COLOR := Color(0.62, 0.76, 0.92)

var _sun: DirectionalLight3D = null
var _fill: DirectionalLight3D = null
var _sky_material: ShaderMaterial = null
var _quality: String = "high"


func _ready() -> void:
	_setup()


func _setup() -> void:
	var sun_dir := SUN_DIRECTION.normalized()
	var disc_dir := SUN_DISC_DIRECTION.normalized()

	_sky_material = ShaderMaterial.new()
	_sky_material.shader = preload("res://shaders/hoth_sky.gdshader")
	_sky_material.set_shader_parameter("sun_dir", disc_dir)

	var sky := Sky.new()
	sky.sky_material = _sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_REALTIME

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 0.42
	env.ambient_light_color = Color(0.46, 0.60, 0.84)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.98
	env.tonemap_white = 1.35

	env.glow_enabled = true
	env.glow_intensity = 0.72
	env.glow_strength = 1.05
	env.glow_bloom = 0.08
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_hdr_threshold = 1.05
	env.glow_hdr_scale = 2.0

	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = FOG_COLOR
	env.fog_light_energy = 0.85
	env.fog_sun_scatter = 0.20
	env.fog_density = 0.0011
	env.fog_aerial_perspective = 0.45
	env.fog_sky_affect = 0.04
	env.fog_height = 0.0
	env.fog_height_density = 0.0

	env.ssao_enabled = true
	env.ssao_radius = 1.7
	env.ssao_intensity = 2.1
	env.ssao_power = 1.5
	env.ssao_detail = 0.5
	env.ssao_horizon = 0.06
	env.ssao_light_affect = 0.16
	env.ssao_ao_channel_affect = 0.0

	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.10

	environment = env

	var parent := get_parent()
	if parent == null:
		return
	_sun = parent.get_node_or_null("Sun") as DirectionalLight3D
	if _sun != null:
		_configure_sun(_sun, sun_dir)
	_fill = parent.get_node_or_null("SkyFill") as DirectionalLight3D
	if _fill == null:
		# Eigenständiger WorldEnvironment (ohne Szene): Fülllicht verzögert nachreichen.
		var fill := DirectionalLight3D.new()
		fill.name = "SkyFill"
		_fill = fill
		_configure_fill(_fill)
		parent.add_child.call_deferred(_fill)
	else:
		_configure_fill(_fill)
	apply_quality(_quality)


func _configure_sun(sun: DirectionalLight3D, sun_dir: Vector3) -> void:
	sun.look_at_from_position(sun_dir * 100.0, Vector3.ZERO, Vector3.UP)
	sun.light_color = SUN_COLOR
	sun.light_energy = SUN_ENERGY
	sun.light_specular = 0.7
	sun.light_angular_distance = 0.8
	sun.shadow_enabled = true
	sun.shadow_bias = 0.035
	sun.shadow_normal_bias = 1.4
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 95.0
	sun.directional_shadow_split_1 = 0.07
	sun.directional_shadow_split_2 = 0.2
	sun.directional_shadow_split_3 = 0.46
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_fade_start = 0.85


func _configure_fill(fill: DirectionalLight3D) -> void:
	var dir := Vector3(-0.55, 0.62, 0.56).normalized()
	fill.transform = Transform3D(Basis.looking_at(-dir, Vector3.UP), dir * 100.0)
	fill.light_color = FILL_COLOR
	fill.light_energy = FILL_ENERGY
	fill.light_specular = 0.15
	fill.shadow_enabled = false
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY


## Passt Beleuchtungsdetails an die Grafikqualität an (SSAO, Schattenweite).
func apply_quality(quality: String) -> void:
	_quality = quality
	if environment != null:
		environment.ssao_enabled = quality != "low"
		if quality == "medium":
			environment.ssao_radius = 1.5
			environment.ssao_intensity = 1.8
		else:
			environment.ssao_radius = 1.7
			environment.ssao_intensity = 2.1
	if _sun != null:
		_sun.directional_shadow_max_distance = 95.0 if quality == "high" else (80.0 if quality == "medium" else 62.0)
	if _fill != null:
		_fill.light_energy = FILL_ENERGY if quality != "low" else FILL_ENERGY + 0.12


func get_sun() -> DirectionalLight3D:
	return _sun


func get_sky_material() -> ShaderMaterial:
	return _sky_material
