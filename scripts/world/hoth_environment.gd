class_name HothEnvironment
extends WorldEnvironment
## Atmosphäre der Hoth-Welt: Himmel-Shader mit Sonne und Sternen, tief stehende
## Sonne mit weichen Schatten, kühles Fülllicht, Dunst, SSAO und Glow.

## Lichtrichtung der Sonne: 25° über dem Horizont, 15° rechts von Norden.
## Sie bleibt höher als die sichtbare Scheibe. Die Energie ist so gewählt, dass der
## Schnee hell und winterlich wirkt, aber nicht überstrahlt (kein Weiß-Ausreißen).
const SUN_DIRECTION := Vector3(0.235, 0.423, -0.875)
## Sichtbare Sonnenscheibe im Himmel: 4,4° über dem Horizont, im Gebirgspass (siehe HothTerrain).
const SUN_DISC_DIRECTION := Vector3(0.258, 0.077, -0.963)
const SUN_COLOR := Color(1.0, 0.88, 0.74)
const SUN_ENERGY := 2.3
const FILL_COLOR := Color(0.52, 0.68, 0.92)
const FILL_ENERGY := 0.30
const FOG_COLOR := Color(0.62, 0.76, 0.92)

var _sun: DirectionalLight3D = null
var _fill: DirectionalLight3D = null
var _sky_material: ShaderMaterial = null
var _quality: String = "high"
var _effective: Dictionary = {}
var _space_mode: bool = false
var _hoth_state: Dictionary = {}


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
	# Inkrementell statt in Echtzeit: das Strahlungsbild des Himmels wird nur bei
	# Änderungen über einige Frames hinweg aufgefrischt (spart Leistung, da Sonne
	# und Sterne im Hoth-Himmel feststehen).
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 0.36
	env.ambient_light_color = Color(0.46, 0.60, 0.84)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.94
	env.tonemap_white = 1.35

	# Glow erst über der Blendgrenze: Sonne, Triebwerke und Funken leuchten,
	# große Schneeflächen blühen aber nicht mehr zu (man sieht immer alles).
	env.glow_enabled = true
	env.glow_intensity = 0.52
	env.glow_strength = 0.85
	env.glow_bloom = 0.035
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_hdr_threshold = 1.42
	env.glow_hdr_scale = 2.0

	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = FOG_COLOR
	env.fog_light_energy = 0.78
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
	env.adjustment_contrast = 1.10
	env.adjustment_saturation = 1.12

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


## Passt Umgebungsverdeckung (SSAO), Leuchteffekte (Glow) und Schatten an die
## wirksamen Grafikwerte an: Schattenstufe "high" (4 Stufen, 95 m), "medium"
## (2 Stufen, 74 m), "low" (2 Stufen, 56 m) oder "off".
func apply_graphics(effective: Dictionary) -> void:
	_quality = "custom"
	_effective = effective.duplicate()
	var ssao_on: bool = effective.get("ssao", false) == true
	var glow_on: bool = effective.get("glow", true) == true
	if environment != null:
		environment.ssao_enabled = ssao_on
		environment.ssao_radius = 1.7
		environment.ssao_intensity = 2.1
		environment.ssao_power = 1.5
		environment.glow_enabled = glow_on
	_apply_light_graphics()


## Schattenstufe und Fülllicht aus den zuletzt gesetzten Grafikwerten.
## Die Schattenstufe gilt auch im Weltraum-Menü, das Fülllicht nur auf Hoth.
func _apply_light_graphics() -> void:
	var shadows := str(_effective.get("shadows", "high"))
	if _sun != null:
		var four_splits := shadows == "high"
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if four_splits else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		_sun.directional_shadow_max_distance = 95.0 if four_splits else (74.0 if shadows == "medium" else 56.0)
	if _fill != null and not _space_mode:
		_fill.light_energy = FILL_ENERGY + (0.12 if shadows == "off" else 0.0)


## Kompatibilität: wendet die Voreinstellung einer Qualitätsstufe an.
func apply_quality(quality: String) -> void:
	var preset: Dictionary = GameSettings.quality_preset(quality)
	apply_graphics({
		"shadows": str(preset.get("shadows", "high")),
		"ssao": bool(preset.get("ssao", false)),
		"glow": bool(preset.get("glow", true)),
	})
	_quality = quality


## Schaltet zwischen Hoth-Atmosphäre (false) und Weltraum-Hauptbildschirm (true) um.
## Der Himmel-Shader bleibt derselbe und wechselt nur in den Sternenmodus; Licht,
## Umgebungslicht und Dunst werden für die Raumschiffe gesetzt und danach exakt
## wiederhergestellt.
func set_space_mode(enabled: bool) -> void:
	if _space_mode == enabled:
		return
	_space_mode = enabled
	if _sky_material != null:
		_sky_material.set_shader_parameter("space_mode", 1.0 if enabled else 0.0)
	if enabled:
		_capture_hoth_state()
		_apply_space_state()
	else:
		_restore_hoth_state()


func is_space_mode() -> bool:
	return _space_mode


func _capture_hoth_state() -> void:
	_hoth_state = {}
	if _sun != null:
		_hoth_state["sun_transform"] = _sun.global_transform
		_hoth_state["sun_energy"] = _sun.light_energy
		_hoth_state["sun_color"] = _sun.light_color
	if _fill != null:
		_hoth_state["fill_transform"] = _fill.transform
		_hoth_state["fill_energy"] = _fill.light_energy
		_hoth_state["fill_color"] = _fill.light_color
	if environment != null:
		var env := environment
		_hoth_state["ambient_source"] = env.ambient_light_source
		_hoth_state["ambient_energy"] = env.ambient_light_energy
		_hoth_state["ambient_color"] = env.ambient_light_color
		_hoth_state["ambient_sky"] = env.ambient_light_sky_contribution
		_hoth_state["fog_density"] = env.fog_density
		_hoth_state["exposure"] = env.tonemap_exposure


func _apply_space_state() -> void:
	var light_dir := Vector3(-0.52, 0.46, 0.72).normalized()
	if _sun != null:
		_sun.look_at_from_position(light_dir * 100.0, Vector3.ZERO, Vector3.UP)
		_sun.light_color = Color(1.0, 0.97, 0.93)
		_sun.light_energy = 2.6
	if _fill != null:
		var fill_dir := Vector3(0.58, -0.12, 0.42).normalized()
		_fill.transform = Transform3D(Basis.looking_at(-fill_dir, Vector3.UP), fill_dir * 100.0)
		_fill.light_color = Color(0.40, 0.56, 0.98)
		_fill.light_energy = 0.60
	if environment != null:
		var env := environment
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.32, 0.40, 0.60)
		env.ambient_light_energy = 0.60
		env.ambient_light_sky_contribution = 0.0
		env.fog_density = 0.00025
		env.tonemap_exposure = 1.0


func _restore_hoth_state() -> void:
	if _hoth_state.is_empty():
		return
	if _sun != null and _hoth_state.has("sun_transform"):
		_sun.global_transform = _hoth_state["sun_transform"]
		_sun.light_energy = float(_hoth_state["sun_energy"])
		_sun.light_color = _hoth_state["sun_color"]
	if _fill != null and _hoth_state.has("fill_transform"):
		_fill.transform = _hoth_state["fill_transform"]
		_fill.light_energy = float(_hoth_state["fill_energy"])
		_fill.light_color = _hoth_state["fill_color"]
	if environment != null and _hoth_state.has("ambient_source"):
		var env := environment
		env.ambient_light_source = int(_hoth_state["ambient_source"])
		env.ambient_light_energy = float(_hoth_state["ambient_energy"])
		env.ambient_light_color = _hoth_state["ambient_color"]
		env.ambient_light_sky_contribution = float(_hoth_state["ambient_sky"])
		env.fog_density = float(_hoth_state["fog_density"])
		env.tonemap_exposure = float(_hoth_state["exposure"])
	_hoth_state = {}
	# Schattenstufe und Fülllicht nach der Rückkehr aus dem Weltraum wieder setzen.
	_apply_light_graphics()


func get_sun() -> DirectionalLight3D:
	return _sun


func get_sky_material() -> ShaderMaterial:
	return _sky_material
