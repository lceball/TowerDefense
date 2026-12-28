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
var _high_contrast: bool = false
var _space_mode: bool = false
var _blizzard: bool = false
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


## Passt Umgebungsverdeckung (SSAO), Leuchteffekte (Glow), Nebel, Kontrast und Schatten
## an die wirksamen Grafikwerte an. Alle Stufen sind echte Engine-Eigenschaften:
## SSAO: Aus/Niedrig/Mittel/Hoch/Ultra (Radius, Intensität, Stärke, Detail, Lichtanteil),
## Schatten: Aus/Niedrig (2 Stufen, 56 m, 2048er-Atlas)/Mittel (2, 74 m, 4096)/
## Hoch (4, 95 m, 4096)/Ultra (4, 120 m, 8192, weicherer Filter).
func apply_graphics(effective: Dictionary, high_contrast: bool = false) -> void:
	_quality = "custom"
	_effective = effective.duplicate()
	_high_contrast = high_contrast
	_apply_environment_graphics()
	_apply_light_graphics()


## SSAO, Glow, Nebel und Kontrast (Kontrast wirkt auch im Weltraum-Menü).
func _apply_environment_graphics() -> void:
	var env := environment
	if env == null:
		return
	var ssao := str(_effective.get("ssao", "off"))
	match ssao:
		"low":
			env.ssao_enabled = true
			env.ssao_radius = 1.2
			env.ssao_intensity = 1.4
			env.ssao_power = 1.2
			env.ssao_detail = 0.25
			env.ssao_horizon = 0.06
			env.ssao_light_affect = 0.10
		"medium":
			env.ssao_enabled = true
			env.ssao_radius = 1.5
			env.ssao_intensity = 1.8
			env.ssao_power = 1.4
			env.ssao_detail = 0.4
			env.ssao_horizon = 0.06
			env.ssao_light_affect = 0.14
		"high":
			env.ssao_enabled = true
			env.ssao_radius = 1.7
			env.ssao_intensity = 2.1
			env.ssao_power = 1.5
			env.ssao_detail = 0.5
			env.ssao_horizon = 0.06
			env.ssao_light_affect = 0.16
		"ultra":
			env.ssao_enabled = true
			env.ssao_radius = 1.9
			env.ssao_intensity = 2.3
			env.ssao_power = 1.6
			env.ssao_detail = 0.6
			env.ssao_horizon = 0.06
			env.ssao_light_affect = 0.20
		_:
			env.ssao_enabled = false
			env.ssao_radius = 1.7
			env.ssao_intensity = 2.1
			env.ssao_power = 1.5
			env.ssao_detail = 0.5
			env.ssao_horizon = 0.06
			env.ssao_light_affect = 0.16
	env.glow_enabled = _effective.get("glow", true) == true
	# Farbwiedergabe (Tonemapping): ACES (Standard), AgX (weichere Lichter) oder Filmic (flacher).
	match str(_effective.get("tonemap", "aces")):
		"agx":
			env.tonemap_mode = Environment.TONE_MAPPER_AGX
		"filmic":
			env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		_:
			env.tonemap_mode = Environment.TONE_MAPPER_ACES
	# Bildschirmraumreflexionen (Spiegelungen auf Eis und in den Fahrspuren).
	var ssr := str(_effective.get("ssr", "off"))
	env.ssr_enabled = ssr != "off"
	match ssr:
		"low":
			env.ssr_max_steps = 24
			env.ssr_fade_in = 0.20
			env.ssr_fade_out = 2.4
			env.ssr_depth_tolerance = 0.16
		"medium":
			env.ssr_max_steps = 40
			env.ssr_fade_in = 0.14
			env.ssr_fade_out = 2.0
			env.ssr_depth_tolerance = 0.24
		"high":
			env.ssr_max_steps = 64
			env.ssr_fade_in = 0.10
			env.ssr_fade_out = 1.8
			env.ssr_depth_tolerance = 0.32
		_:
			env.ssr_max_steps = 32
			env.ssr_fade_in = 0.15
			env.ssr_fade_out = 2.0
			env.ssr_depth_tolerance = 0.2
	# Erhöhter Szenenkontrast (Barrierefreiheit): Baseline ist der bisherige Look.
	var high_contrast := _high_contrast
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.24 if high_contrast else 1.10
	env.adjustment_saturation = 1.20 if high_contrast else 1.12
	if not _space_mode:
		var fog := str(_effective.get("fog", "high"))
		env.fog_enabled = fog != "off"
		match fog:
			"low":
				env.fog_density = 0.0007
				env.fog_aerial_perspective = 0.30
				env.fog_sky_affect = 0.02
			"medium":
				env.fog_density = 0.0009
				env.fog_aerial_perspective = 0.38
				env.fog_sky_affect = 0.03
			"high":
				env.fog_density = 0.0011
				env.fog_aerial_perspective = 0.45
				env.fog_sky_affect = 0.04
			_:
				env.fog_density = 0.0011
				env.fog_aerial_perspective = 0.45
				env.fog_sky_affect = 0.04
		# Bodendunst (Höhennebel): Dunst staut sich in Bodennähe, nur auf Hoth.
		match str(_effective.get("height_fog", "off")):
			"low":
				env.fog_height = 1.6
				env.fog_height_density = 0.030
			"medium":
				env.fog_height = 2.2
				env.fog_height_density = 0.055
			"high":
				env.fog_height = 2.8
				env.fog_height_density = 0.085
			_:
				env.fog_height = 0.0
				env.fog_height_density = 0.0
		if _blizzard:
			# Schwerer Schneesturm: dichterer Nebel, kühleres Streulicht, weniger Kontrast.
			env.fog_density *= 2.6
			env.fog_light_color = Color(0.76, 0.85, 0.95)
			env.fog_light_energy = 1.05
			env.fog_sun_scatter = 0.06
			env.fog_sky_affect = 0.16
			env.ambient_light_energy = 0.44
			if env.adjustment_enabled:
				env.adjustment_saturation = 0.86 if not high_contrast else 1.0
			env.tonemap_exposure = 0.86
		else:
			env.ambient_light_energy = 0.36
			env.fog_light_color = FOG_COLOR
			env.fog_light_energy = 0.78
			env.fog_sun_scatter = 0.20
			env.tonemap_exposure = 0.94
	else:
		# Weltraum-Hauptmenü: kein Bodendunst.
		env.fog_height = 0.0
		env.fog_height_density = 0.0



## Schwerer Schneesturm an/aus (dynamisches Ereignis): Sicht, Licht und Nebel ändern
## sich sichtbar, werden beim Ende aber exakt nach den Grafikwerten wiederhergestellt.
func set_blizzard(active: bool) -> void:
	if _blizzard == active:
		return
	_blizzard = active
	if not _space_mode:
		_apply_environment_graphics()
		_apply_light_graphics()


func is_blizzard() -> bool:
	return _blizzard


## Schattenstufe und Fülllicht aus den zuletzt gesetzten Grafikwerten.
## Die Schattenstufe gilt auch im Weltraum-Menü, das Fülllicht nur auf Hoth.
func _apply_light_graphics() -> void:
	var shadows := str(_effective.get("shadows", "high"))
	if _sun != null:
		_sun.shadow_enabled = shadows != "off"
		var splits := DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		var max_distance := 95.0
		var atlas := 4096
		var blur := 1.5
		var fade_start := 0.85
		var blend_splits := true
		var split_1 := 0.07
		var split_2 := 0.2
		var split_3 := 0.46
		match shadows:
			"low":
				splits = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
				max_distance = 56.0
				atlas = 2048
				blur = 1.5
				fade_start = 0.80
				blend_splits = false
				split_1 = 0.10
				split_2 = 0.30
				split_3 = 0.50
			"medium":
				splits = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
				max_distance = 74.0
				atlas = 4096
				blur = 1.5
				fade_start = 0.82
				blend_splits = true
				split_1 = 0.08
				split_2 = 0.25
				split_3 = 0.50
			"high":
				pass
			"ultra":
				splits = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
				max_distance = 120.0
				atlas = 8192
				blur = 2.0
				fade_start = 0.90
				blend_splits = true
				split_1 = 0.06
				split_2 = 0.17
				split_3 = 0.40
			_:
				pass
		if _sun.shadow_enabled:
			_sun.directional_shadow_mode = splits
			_sun.directional_shadow_max_distance = max_distance
			_sun.shadow_blur = blur
			_sun.directional_shadow_fade_start = fade_start
			_sun.directional_shadow_blend_splits = blend_splits
			_sun.directional_shadow_split_1 = split_1
			_sun.directional_shadow_split_2 = split_2
			_sun.directional_shadow_split_3 = split_3
			RenderingServer.directional_shadow_atlas_set_size(atlas, true)
	if _sun != null and not _space_mode:
		_sun.light_energy = SUN_ENERGY * (0.58 if _blizzard else 1.0)
	if _fill != null and not _space_mode:
		_fill.light_energy = FILL_ENERGY + (0.12 if shadows == "off" else 0.0)


## Kompatibilität: wendet die Voreinstellung einer Qualitätsstufe an.
func apply_quality(quality: String) -> void:
	var preset: Dictionary = GameSettings.quality_preset(quality)
	apply_graphics({
		"shadows": str(preset.get("shadows", "high")),
		"ssao": str(preset.get("ssao", "off")),
		"glow": bool(preset.get("glow", true)),
		"fog": str(preset.get("fog", "high")),
		"tonemap": str(preset.get("tonemap", "aces")),
		"height_fog": str(preset.get("height_fog", "off")),
		"ssr": str(preset.get("ssr", "off")),
	}, false)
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
		_hoth_state["fog_enabled"] = env.fog_enabled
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
		env.fog_enabled = true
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
		env.fog_enabled = bool(_hoth_state.get("fog_enabled", true))
		env.tonemap_exposure = float(_hoth_state["exposure"])
	_hoth_state = {}
	# Umgebung (u. a. Nebel, SSAO, Glow) sowie Schattenstufe/Fülllicht nach der Rückkehr
	# aus dem Weltraum wieder nach den aktuellen Grafikwerten setzen.
	if not _effective.is_empty():
		_apply_environment_graphics()
	_apply_light_graphics()


func get_sky_material() -> ShaderMaterial:
	return _sky_material
