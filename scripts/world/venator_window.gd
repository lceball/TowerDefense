class_name VenatorWindow
extends Node3D
## Gemeinsame Venator-Kommandobrücken-Welt für Hauptmenü und HQ-Hub.
## Vollständig neu modellierte Low-Poly-Brücke: Panoramafenster mit Blick auf die
## Flotte, zentrale Kommandoplattform mit Holo-Strategietisch und Kommandositz,
## seitliche Konsolenreihen, Briefing-, Einheiten- und Venator-Konsole,
## Daten-/Technikterminale, Republikanische Offiziere/Klonkrieger, Materialbibliothek,
## Kameraziele und Kamerafahrten. Keine Physics; prozedurale Oberflächentexturen
## aus der SurfaceTextureLibrary (triplanar, ohne externe Bilddateien).

signal camera_flight_finished(anchor_id: String)

const ANCHORS := {
	"overview": {"pos": Vector3(0.0, 4.7, 9.9), "look": Vector3(0.0, 2.15, -5.0), "fov": 60.0},
	"tactical": {"pos": Vector3(3.2, 3.3, 2.2), "look": Vector3(-0.2, 2.05, -3.0), "fov": 50.0},
	"projector": {"pos": Vector3(1.68, 3.02, 0.98), "look": Vector3(0.42, 2.38, -2.68), "fov": 40.0},
	"command": {"pos": Vector3(0.0, 3.35, 5.2), "look": Vector3(0.0, 2.6, -7.2), "fov": 52.0},
	"archive": {"pos": Vector3(3.4, 3.15, 6.3), "look": Vector3(8.4, 1.95, 2.8), "fov": 48.0},
	"engineering": {"pos": Vector3(-3.4, 3.15, 6.3), "look": Vector3(-8.4, 1.95, 2.8), "fov": 48.0},
	"communications": {"pos": Vector3(-3.2, 3.05, 3.6), "look": Vector3(-8.2, 1.9, -0.6), "fov": 48.0},
	"briefing": {"pos": Vector3(-3.2, 3.1, 1.8), "look": Vector3(-8.0, 1.9, -4.4), "fov": 50.0},
	"units": {"pos": Vector3(3.2, 3.1, 1.6), "look": Vector3(8.85, 1.8, -2.75), "fov": 50.0},
	"ship": {"pos": Vector3(1.8, 3.4, 1.2), "look": Vector3(4.4, 2.2, -8.0), "fov": 52.0},
}
const OVERVIEW_ANCHOR := "overview"

var _camera: Camera3D
var _ship: HQShip
var _escorts: Array[HQShip] = []
var _env: Environment
var _world_env: WorldEnvironment
var _built: bool = false
var _time: float = 0.0
var _reduce_motion: bool = false
var _glow_enabled: bool = true
var _particles_enabled: bool = true
var _dust: GPUParticles3D
var _holo_spin: Node3D
var _holo_planets: Array[Dictionary] = []
var _holo_orbits: Array[Dictionary] = []
var _holo_planet_count: int = 0
var _crew_triangles: int = 0
var _ship_holo: Node3D
var _holo_rings: Array[Node3D] = []
var _crew: Array[Dictionary] = []
var _lights: Array[Light3D] = []
var _multimesh_count: int = 0
var _static_triangles: int = 0
var _unit_pedestals: Array[Vector3] = []
var _unit_pedestal_yaws: Array[float] = []
var _hover_station: String = ""
var _active_station: String = ""
var _station_lights: Dictionary = {}
var _station_light_base: Dictionary = {}
var _table_light: OmniLight3D
var _table_light_base: float = 2.4
var _ship_light: OmniLight3D
var _ship_light_base: float = 1.3
var _cam_pos: Vector3 = Vector3.ZERO
var _cam_look: Vector3 = Vector3.ZERO
var _cam_fov: float = 58.0
var _anchor_id: String = OVERVIEW_ANCHOR
var _flying: bool = false
var _flight_tween: Tween = null
var _flight_duration: float = 0.0
var _key_xf: Array[Transform3D] = []
var _rib_xf: Array[Transform3D] = []
var _post_xf: Array[Transform3D] = []

# Materialbibliothek
var _mat_hull: StandardMaterial3D
var _mat_hull_light: StandardMaterial3D
var _mat_armor: StandardMaterial3D
var _mat_floor: StandardMaterial3D
var _mat_floor_alt: StandardMaterial3D
var _mat_frame: StandardMaterial3D
var _mat_trim_cyan: StandardMaterial3D
var _mat_trim_white: StandardMaterial3D
var _mat_trim_amber: StandardMaterial3D
var _mat_trim_red: StandardMaterial3D
var _mat_screen_cyan: StandardMaterial3D
var _mat_screen_amber: StandardMaterial3D
var _mat_holo: StandardMaterial3D
var _mat_holo_soft: StandardMaterial3D
var _mat_holo_amber: StandardMaterial3D
var _mat_glass: StandardMaterial3D
var _mat_planet: StandardMaterial3D
var _mat_star: StandardMaterial3D
var _mat_uniform_officer: StandardMaterial3D
var _mat_uniform_tech: StandardMaterial3D
var _mat_armor_white: StandardMaterial3D
var _mat_skin: StandardMaterial3D
var _mat_dark: StandardMaterial3D
var _mat_clone_blue: StandardMaterial3D
var _mat_clone_orange: StandardMaterial3D
var _mat_officer_accent: StandardMaterial3D
var _mat_seat: StandardMaterial3D
var _mat_skin_dark: StandardMaterial3D
var _mat_hair_brown: StandardMaterial3D
var _mat_tool_metal: StandardMaterial3D
var _mat_holo_hoth: StandardMaterial3D
var _mat_holo_desert: StandardMaterial3D
var _mat_holo_verdant: StandardMaterial3D
var _mat_holo_gas: StandardMaterial3D


func _ready() -> void:
	_ensure_built()
	set_process(true)


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_build_materials()
	_build_environment()
	_build_camera()
	_build_space()
	_build_interior()
	_build_crew()
	_build_lights()
	_build_fx()
	_snap_camera(OVERVIEW_ANCHOR)
	update_markers()


## Setzt den Prozess (Animationen) an oder aus, z. B. wenn der Hub verdeckt ist.
func set_process_enabled(enabled: bool) -> void:
	set_process(enabled)
	if _dust != null and is_instance_valid(_dust):
		_dust.emitting = enabled and _particles_enabled and not _reduce_motion


# --- Materialbibliothek ---------------------------------------------------------

func _mat(color: Color, metallic: float, roughness: float, emission: Color = Color.BLACK, energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	return m


func _unshaded(color: Color, additive: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	if additive or color.a < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _build_materials() -> void:
	# Alle Flächen tragen prozedurale Oberflächentexturen (triplanar, ohne UV-Karten);
	# die Albedofarben sind auf die mittlere Texturhelligkeit angehoben.
	_mat_hull = _mat(Color(0.27, 0.38, 0.52), 0.55, 0.56)
	SurfaceTextureLibrary.apply_triplanar(_mat_hull, "hull", 0.42, true)
	_mat_hull_light = _mat(Color(0.50, 0.60, 0.73), 0.60, 0.46)
	SurfaceTextureLibrary.apply_triplanar(_mat_hull_light, "hull_light", 0.46, true)
	_mat_armor = _mat(Color(0.115, 0.16, 0.245), 0.45, 0.66)
	SurfaceTextureLibrary.apply_triplanar(_mat_armor, "armor", 0.50, true)
	_mat_floor = _mat(Color(0.19, 0.265, 0.36), 0.34, 0.72)
	SurfaceTextureLibrary.apply_triplanar(_mat_floor, "floor", 0.26, true)
	_mat_floor_alt = _mat(Color(0.30, 0.40, 0.52), 0.44, 0.62)
	SurfaceTextureLibrary.apply_triplanar(_mat_floor_alt, "floor_alt", 0.36, true)
	_mat_frame = _mat(Color(0.43, 0.53, 0.65), 0.72, 0.42)
	SurfaceTextureLibrary.apply_triplanar(_mat_frame, "frame", 0.70, true)
	_mat_trim_cyan = _mat(Color(0.05, 0.16, 0.24), 0.3, 0.3, Color(0.32, 0.80, 1.0), 2.2)
	_mat_trim_white = _mat(Color(0.1, 0.13, 0.17), 0.3, 0.3, Color(0.80, 0.92, 1.0), 2.6)
	_mat_trim_amber = _mat(Color(0.18, 0.12, 0.04), 0.3, 0.3, Color(1.0, 0.70, 0.32), 2.1)
	_mat_trim_red = _mat(Color(0.2, 0.04, 0.03), 0.3, 0.3, Color(1.0, 0.24, 0.16), 2.2)
	_mat_screen_cyan = _mat(Color(0.05, 0.12, 0.20), 0.15, 0.35, Color(0.24, 0.74, 1.0), 1.45)
	SurfaceTextureLibrary.apply_triplanar(_mat_screen_cyan, "screen_a", 1.0, false, true)
	_mat_screen_amber = _mat(Color(0.16, 0.10, 0.04), 0.15, 0.35, Color(1.0, 0.62, 0.26), 1.35)
	SurfaceTextureLibrary.apply_triplanar(_mat_screen_amber, "screen_b", 1.0, false, true)
	_mat_holo = _unshaded(Color(0.36, 0.84, 1.0, 0.62), true)
	SurfaceTextureLibrary.apply_triplanar(_mat_holo, "holo_scan", 1.35)
	_mat_holo_soft = _unshaded(Color(0.28, 0.62, 1.0, 0.12), true)
	SurfaceTextureLibrary.apply_triplanar(_mat_holo_soft, "holo_scan", 0.85)
	_mat_holo_amber = _unshaded(Color(1.0, 0.74, 0.36, 0.62), true)
	_mat_glass = StandardMaterial3D.new()
	_mat_glass.albedo_color = Color(0.42, 0.66, 0.9, 0.07)
	_mat_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_glass.roughness = 0.06
	_mat_glass.metallic = 0.25
	_mat_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_planet = _mat(Color(0.66, 0.80, 0.93), 0.05, 0.72, Color(0.52, 0.70, 1.0), 0.42)
	SurfaceTextureLibrary.apply_planet(_mat_planet)
	_mat_star = _unshaded(Color(0.82, 0.90, 1.0))
	_mat_uniform_officer = _mat(Color(0.15, 0.24, 0.40), 0.05, 0.80)
	SurfaceTextureLibrary.apply_triplanar(_mat_uniform_officer, "fabric", 2.0)
	_mat_uniform_tech = _mat(Color(0.34, 0.38, 0.40), 0.08, 0.84)
	SurfaceTextureLibrary.apply_triplanar(_mat_uniform_tech, "fabric", 2.0)
	_mat_armor_white = _mat(Color(0.88, 0.91, 0.95), 0.25, 0.50)
	SurfaceTextureLibrary.apply_triplanar(_mat_armor_white, "armor_white", 2.2)
	_mat_skin = _mat(Color(0.76, 0.60, 0.48), 0.0, 0.84)
	_mat_dark = _mat(Color(0.07, 0.085, 0.115), 0.2, 0.75)
	SurfaceTextureLibrary.apply_triplanar(_mat_dark, "dark", 2.6)
	_mat_clone_blue = _mat(Color(0.18, 0.44, 0.80), 0.25, 0.5, Color(0.10, 0.30, 0.66), 0.25)
	_mat_clone_orange = _mat(Color(0.90, 0.46, 0.15), 0.25, 0.5, Color(0.7, 0.3, 0.08), 0.25)
	_mat_officer_accent = _mat(Color(0.86, 0.64, 0.28), 0.35, 0.42, Color(0.9, 0.6, 0.2), 0.2)
	_mat_seat = _mat(Color(0.15, 0.19, 0.26), 0.08, 0.74)
	SurfaceTextureLibrary.apply_triplanar(_mat_seat, "dark", 2.4)
	_mat_skin_dark = _mat(Color(0.48, 0.33, 0.24), 0.0, 0.82)
	SurfaceTextureLibrary.apply_triplanar(_mat_skin_dark, "fabric", 5.0)
	_mat_hair_brown = _mat(Color(0.21, 0.13, 0.08), 0.05, 0.86)
	SurfaceTextureLibrary.apply_triplanar(_mat_hair_brown, "dark", 4.0)
	_mat_tool_metal = _mat(Color(0.62, 0.66, 0.72), 0.85, 0.32)
	SurfaceTextureLibrary.apply_triplanar(_mat_tool_metal, "frame", 1.6)
	# Holografische Planetentexturen (unshaded, klare Textur, Glow separat über Shells).
	_mat_holo_hoth = _holo_planet_mat("planet_hoth", 1.35, Color(0.62, 0.86, 1.0, 1.0))
	_mat_holo_desert = _holo_planet_mat("planet_desert", 2.6, Color(1.0, 0.92, 0.82, 1.0))
	_mat_holo_verdant = _holo_planet_mat("planet_verdant", 2.6, Color(0.85, 1.0, 0.94, 1.0))
	_mat_holo_gas = _holo_planet_mat("planet_gas", 1.6, Color(0.90, 0.88, 1.0, 1.0))


## Material für einen Hologramm-Planeten: zeigt die Planetentextur klar und ohne Licht.
func _holo_planet_mat(kind: String, uv_scale: float, color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	m.cull_mode = BaseMaterial3D.CULL_BACK
	SurfaceTextureLibrary.apply_triplanar(m, kind, uv_scale)
	return m


func _build_environment() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.004, 0.007, 0.016)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.28, 0.39, 0.58)
	_env.ambient_light_energy = 0.76
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.tonemap_exposure = 1.12
	_env.tonemap_white = 6.0
	_env.glow_enabled = _glow_enabled
	_env.glow_intensity = 0.72
	_env.glow_strength = 0.9
	_env.glow_bloom = 0.12
	_env.glow_hdr_threshold = 1.0
	_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.06, 0.11, 0.19)
	_env.fog_light_energy = 0.4
	_env.fog_density = 0.0025
	_env.fog_sky_affect = 0.0
	_world_env = WorldEnvironment.new()
	_world_env.name = "BridgeEnvironment"
	_world_env.environment = _env
	add_child(_world_env)


# --- Kamera und Kamerafahrten ---------------------------------------------------

func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "BridgeCamera"
	_camera.near = 0.12
	_camera.far = 420.0
	_camera.fov = 58.0
	_camera.current = true
	add_child(_camera)


func _anchor(anchor_id: String) -> Dictionary:
	if ANCHORS.has(anchor_id):
		return ANCHORS[anchor_id]
	return ANCHORS[OVERVIEW_ANCHOR]


func _snap_camera(anchor_id: String) -> void:
	var a := _anchor(anchor_id)
	_anchor_id = anchor_id
	_cam_pos = a["pos"] as Vector3
	_cam_look = a["look"] as Vector3
	_cam_fov = float(a["fov"])
	_apply_camera_now()


func _apply_camera_now() -> void:
	if _camera == null:
		return
	_camera.position = _cam_pos
	_camera.fov = _cam_fov
	if _cam_pos.distance_to(_cam_look) > 0.01:
		_camera.look_at(_cam_look, Vector3.UP)


## Fährt die Kamera weich zum Anchor (Position, Blickziel, FOV). Gibt die Dauer zurück.
func fly_to(anchor_id: String, duration: float = 0.95, animated: bool = true) -> float:
	if _camera == null:
		_build_camera()
	if _flight_tween != null and _flight_tween.is_valid():
		_flight_tween.kill()
	_flight_tween = null
	var a := _anchor(anchor_id)
	var to_pos := a["pos"] as Vector3
	var to_look := a["look"] as Vector3
	var to_fov := float(a["fov"])
	_anchor_id = anchor_id
	var instant := not animated or _reduce_motion or not is_inside_tree() or duration <= 0.001
	if instant:
		_flying = false
		_cam_pos = to_pos
		_cam_look = to_look
		_cam_fov = to_fov
		_apply_camera_now()
		camera_flight_finished.emit(anchor_id)
		return 0.0
	var from_pos := _cam_pos
	var from_look := _cam_look
	var from_fov := _cam_fov
	_flying = true
	_flight_duration = duration
	_flight_tween = create_tween()
	_flight_tween.set_ignore_time_scale(true)
	_flight_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_flight_tween.tween_method(_interp_camera.bind(from_pos, to_pos, from_look, to_look, from_fov, to_fov), 0.0, 1.0, duration)
	_flight_tween.tween_callback(_finish_flight.bind(anchor_id))
	return duration


func _interp_camera(t: float, from_pos: Vector3, to_pos: Vector3, from_look: Vector3, to_look: Vector3, from_fov: float, to_fov: float) -> void:
	_cam_pos = from_pos.lerp(to_pos, t)
	# Blickziel leicht beschleunigt nachführen, damit die Bewegung ruhig einschwingt.
	_cam_look = from_look.lerp(to_look, smoothstep(0.0, 1.0, t))
	_cam_fov = lerpf(from_fov, to_fov, t)
	_apply_camera_now()


func _finish_flight(anchor_id: String) -> void:
	var a := _anchor(anchor_id)
	_cam_pos = a["pos"] as Vector3
	_cam_look = a["look"] as Vector3
	_cam_fov = float(a["fov"])
	_apply_camera_now()
	_flying = false
	_flight_tween = null
	camera_flight_finished.emit(anchor_id)


func cancel_flight() -> void:
	if _flight_tween != null and _flight_tween.is_valid():
		_flight_tween.kill()
	_flight_tween = null
	_flying = false


func is_flying() -> bool:
	return _flying


func get_anchor_id() -> String:
	return _anchor_id


func get_anchor_data(anchor_id: String) -> Dictionary:
	return _anchor(anchor_id)


func get_camera() -> Camera3D:
	return _camera


func get_ship() -> HQShip:
	return _ship


func get_environment() -> Environment:
	return _env


func get_crew_count() -> int:
	return _crew.size()


## Anzahl der Besatzungsfiguren, deren Kopfgeometrie tatsächlich am Kopf-Pivot hängt.
func get_crew_with_head_mesh_count() -> int:
	var n := 0
	for entry in _crew:
		var head := entry.get("head", null) as Node3D
		if head == null:
			continue
		var ok := false
		for child in head.get_children():
			var mi := child as MeshInstance3D
			if mi != null and mi.mesh != null and mi.get_aabb().end.y > 0.2:
				ok = true
				break
		if ok:
			n += 1
	return n


## Anzahl der Hologramm-Planeten auf dem Strategietisch-Projektor.
func get_holo_planet_count() -> int:
	return _holo_planet_count


## Gesamtzahl der Dreiecke aller Besatzungsfiguren (Detailtiefe).
func get_crew_triangle_count() -> int:
	return _crew_triangles


func get_light_count() -> int:
	return _lights.size()


func get_multimesh_count() -> int:
	return _multimesh_count


func get_static_triangle_count() -> int:
	return _static_triangles


func get_unit_pedestals() -> Array[Vector3]:
	return _unit_pedestals


func get_unit_pedestal_yaws() -> Array[float]:
	return _unit_pedestal_yaws


func get_audio_emitters_hint() -> Dictionary:
	return {
		"generator": Vector3(-8.4, 2.2, 3.2),
		"radar": Vector3(0.0, 2.0, -2.4),
		"ship": Vector3(7.0, 3.2, -88.0),
	}


func set_reduce_motion(enabled: bool) -> void:
	_reduce_motion = enabled
	if _dust != null and is_instance_valid(_dust):
		_dust.emitting = _particles_enabled and not enabled and is_processing()
	if _ship != null:
		_ship.set_reduce_motion(enabled)
	for e in _escorts:
		if e != null:
			e.set_reduce_motion(enabled)
	if enabled:
		cancel_flight()
		_cam_pos = ((_anchor(_anchor_id))["pos"] as Vector3)
		_cam_look = ((_anchor(_anchor_id))["look"] as Vector3)
		_apply_camera_now()


func set_glow_enabled(enabled: bool) -> void:
	_glow_enabled = enabled
	if _env != null:
		_env.glow_enabled = enabled


func set_effects_enabled(enabled: bool) -> void:
	_particles_enabled = enabled
	if _dust != null and is_instance_valid(_dust):
		_dust.emitting = enabled and not _reduce_motion and is_processing()
	if _ship != null:
		_ship.set_steam_enabled(enabled)


func set_hover_station(station_id: String) -> void:
	_hover_station = station_id
	_refresh_highlight()


func set_active_station(station_id: String) -> void:
	_active_station = station_id
	_refresh_highlight()


func _refresh_highlight() -> void:
	for id in _station_lights.keys():
		var light := _station_lights[id] as Light3D
		if light == null or not is_instance_valid(light):
			continue
		var base := float(_station_light_base.get(id, 1.0))
		var active: bool = str(id) == _hover_station or str(id) == _active_station
		light.light_energy = base * (1.5 if active else 1.0)
	if _ship != null:
		_ship.set_highlight(_hover_station == "ship" or _active_station == "ship")


func update_markers() -> void:
	pass


# --- Bauhilfen ------------------------------------------------------------------

func _box(st: SurfaceTool, center: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY, bevel: float = -1.0) -> void:
	HothGeometry.add_chamfer_box_basis(st, center, size, Color.WHITE, basis, bevel)


func _boxb(st: SurfaceTool, origin: Vector3, b: Basis, local_center: Vector3, size: Vector3, local_basis: Basis = Basis.IDENTITY, bevel: float = -1.0) -> void:
	HothGeometry.add_chamfer_box_basis(st, origin + b * local_center, size, Color.WHITE, b * local_basis, bevel)


func _cyl(st: SurfaceTool, center: Vector3, r_top: float, r_bot: float, height: float, sides: int, basis: Basis = Basis.IDENTITY) -> void:
	HothGeometry.add_cyl(st, center, r_top, r_bot, height, sides, Color.WHITE, basis)


func _torus(st: SurfaceTool, center: Vector3, r_in: float, r_out: float, segments: int, sides: int, basis: Basis = Basis.IDENTITY) -> void:
	HothGeometry.add_torus(st, center, r_in, r_out, segments, sides, Color.WHITE, basis)


func _ico(st: SurfaceTool, center: Vector3, radius: float, subdivisions: int = 1, basis: Basis = Basis.IDENTITY) -> void:
	HothGeometry.add_icosphere(st, center, radius, Color.WHITE, subdivisions, basis)


func _emit(st: SurfaceTool, mat: Material, node_name: String, parent: Node = null, shadows: bool = false) -> MeshInstance3D:
	var mesh := HothGeometry.commit(st, mat)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if parent != null:
		parent.add_child(mi)
	else:
		add_child(mi)
	if mesh != null:
		_static_triangles += mesh.get_faces().size() / 3
	return mi


func _ring_mesh(center: Vector3, r_in: float, r_out: float, segments: int, sides: int, mat: Material, parent: Node = null) -> MeshInstance3D:
	var st := HothGeometry.begin()
	_torus(st, center, r_in, r_out, segments, sides)
	return _emit(st, mat, "Ring", parent, false)

# --- Weltraumkulisse ------------------------------------------------------------

func _build_space() -> void:
	var bg_st := HothGeometry.begin()
	HothGeometry.add_quad(bg_st, Vector3(-260, -80, -250), Vector3(260, -80, -250), Vector3(260, 190, -250), Vector3(-260, 190, -250), Color.WHITE, Vector3(0, 0, 1))
	_emit(bg_st, _unshaded(Color(0.008, 0.014, 0.036)), "SpaceBackdrop")

	# Tiefengestaffelte Sternenschichten (ein Mesh, unshaded).
	var star_st := HothGeometry.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77123
	for i in 520:
		var sx := rng.randf_range(-150.0, 150.0)
		var sy := rng.randf_range(-22.0, 70.0)
		var sz := rng.randf_range(-235.0, -80.0)
		var s := rng.randf_range(0.10, 0.42) * (1.0 + absf(sz) / 260.0)
		_box(star_st, Vector3(sx, sy, sz), Vector3(s, s, 0.05), Basis(Vector3.BACK, rng.randf() * 0.8), 0.0)
	_emit(star_st, _mat_star, "StarField")

	# Dezente Nebelbänder in der Tiefe.
	var neb_st := HothGeometry.begin()
	for i in 4:
		var cx := [-95.0, -55.0, 62.0, 118.0][i] as float
		var cy := [38.0, 16.0, 44.0, 20.0][i] as float
		var w := [110.0, 90.0, 120.0, 100.0][i] as float
		var h := [34.0, 24.0, 42.0, 30.0][i] as float
		var z := -240.0 - float(i) * 2.0
		HothGeometry.add_quad(neb_st, Vector3(cx - w, cy - h, z), Vector3(cx + w, cy - h, z), Vector3(cx + w * 0.8, cy + h, z), Vector3(cx - w * 0.8, cy + h, z), Color.WHITE, Vector3(0, 0, 1))
	_emit(neb_st, _unshaded(Color(0.10, 0.20, 0.42, 0.16), true), "NebulaBands")

	# Hoth links im Fenster, mit Atmosphärenring.
	var planet := MeshInstance3D.new()
	planet.name = "Hoth"
	var sp := SphereMesh.new()
	sp.radius = 19.0
	sp.height = 38.0
	sp.radial_segments = 22
	sp.rings = 11
	planet.mesh = sp
	planet.material_override = _mat_planet
	planet.position = Vector3(-24.0, 8.5, -148.0)
	planet.rotation = Vector3(0.3, 0.7, 0.15)
	planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(planet)
	_ring_mesh(planet.position, 19.15, 19.95, 32, 4, _unshaded(Color(0.40, 0.70, 1.0, 0.30), true))

	# Eigener Venator, groß vor dem Fenster.
	_ship = HQShip.new()
	_ship.name = "BridgeVenator"
	add_child(_ship)
	_ship.position = Vector3(7.2, 3.4, -88.0)
	_ship.rotation = Vector3(0.0, deg_to_rad(-24.0), deg_to_rad(-4.0))
	_ship.scale = Vector3.ONE * 2.35

	# Flottenverband: zwei weitere Venatoren in verschiedenen Entfernungen.
	var e1 := HQShip.new()
	e1.name = "FleetVenatorFar"
	add_child(e1)
	e1.position = Vector3(-42.0, 15.0, -178.0)
	e1.rotation = Vector3(0.0, deg_to_rad(38.0), deg_to_rad(3.0))
	e1.scale = Vector3.ONE * 3.4
	_escorts.append(e1)
	var e2 := HQShip.new()
	e2.name = "FleetVenatorRight"
	add_child(e2)
	e2.position = Vector3(46.0, 9.0, -196.0)
	e2.rotation = Vector3(0.0, deg_to_rad(-56.0), deg_to_rad(-2.0))
	e2.scale = Vector3.ONE * 2.9
	_escorts.append(e2)

	# Kleinere Begleitschiffe (Keil-Silhouetten) in mittlerer Entfernung.
	var esc_st := HothGeometry.begin()
	var esc_glow := HothGeometry.begin()
	for i in 6:
		var bx := [-62.0, -36.0, 27.0, 38.0, 64.0, 82.0][i] as float
		var by := [7.0, 20.0, 15.5, 5.5, 19.0, 12.0][i] as float
		var bz := [-112.0, -132.0, -124.0, -104.0, -140.0, -160.0][i] as float
		var sc := [0.7, 1.0, 0.85, 0.6, 0.9, 1.05][i] as float
		var b := Basis(Vector3.UP, deg_to_rad([24.0, -18.0, 34.0, -40.0, 12.0, -28.0][i] as float))
		var o := Vector3(bx, by, bz)
		_boxb(esc_st, o, b, Vector3(0, 0, 0), Vector3(0.9, 0.32, 3.6) * sc, Basis.IDENTITY, 0.1)
		_boxb(esc_st, o, b, Vector3(0, 0.36, 1.1), Vector3(0.38, 0.42, 0.9) * sc, Basis.IDENTITY, 0.08)
		_boxb(esc_st, o, b, Vector3(0, 0.0, 1.95), Vector3(0.5, 0.16, 0.5) * sc, Basis.IDENTITY, 0.05)
		_boxb(esc_glow, o, b, Vector3(0, 0.0, 1.86), Vector3(0.62, 0.10, 0.10) * sc, Basis.IDENTITY, 0.0)
	_emit(esc_st, _mat_hull_light, "EscortHulls")
	_emit(esc_glow, _mat_trim_cyan, "EscortEngines")


# --- Innenarchitektur: Hülle, Fenster, Decke, Wände, Rückwand ------------------

func _new_surfaces() -> Dictionary:
	return {
		"hull": HothGeometry.begin(), "hull_light": HothGeometry.begin(), "armor": HothGeometry.begin(),
		"floor": HothGeometry.begin(), "floor_alt": HothGeometry.begin(), "frame": HothGeometry.begin(),
		"trim_cyan": HothGeometry.begin(), "trim_white": HothGeometry.begin(), "trim_amber": HothGeometry.begin(),
		"trim_red": HothGeometry.begin(), "screen_cyan": HothGeometry.begin(), "screen_amber": HothGeometry.begin(),
		"holo": HothGeometry.begin(), "holo_soft": HothGeometry.begin(), "holo_amber": HothGeometry.begin(),
		"glass": HothGeometry.begin(), "seat": HothGeometry.begin(),
	}


func _surface_materials() -> Dictionary:
	return {
		"hull": _mat_hull, "hull_light": _mat_hull_light, "armor": _mat_armor,
		"floor": _mat_floor, "floor_alt": _mat_floor_alt, "frame": _mat_frame,
		"trim_cyan": _mat_trim_cyan, "trim_white": _mat_trim_white, "trim_amber": _mat_trim_amber,
		"trim_red": _mat_trim_red, "screen_cyan": _mat_screen_cyan, "screen_amber": _mat_screen_amber,
		"holo": _mat_holo, "holo_soft": _mat_holo_soft, "holo_amber": _mat_holo_amber,
		"glass": _mat_glass, "seat": _mat_seat,
	}


func _emit_surfaces(S: Dictionary, mats: Dictionary, prefix: String, parent: Node = null, shadows: bool = false) -> void:
	for key in S.keys():
		var st := S[key] as SurfaceTool
		var mat := mats.get(key, null) as Material
		var mi := _emit(st, mat, prefix + "_" + str(key), parent, shadows and key != "glass" and key != "holo" and key != "holo_soft" and key != "holo_amber")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_interior() -> void:
	var S := _new_surfaces()
	_build_shell(S)
	_build_consoles(S)
	_build_dais(S)
	_build_detail_pass(S)
	_emit_surfaces(S, _surface_materials(), "Bridge")
	_build_multimeshes()


func _build_shell(S: Dictionary) -> void:
	var hull := S["hull"] as SurfaceTool
	var hull_l := S["hull_light"] as SurfaceTool
	var armor := S["armor"] as SurfaceTool
	var floor_st := S["floor"] as SurfaceTool
	var floor_alt := S["floor_alt"] as SurfaceTool
	var frame := S["frame"] as SurfaceTool
	var cyan := S["trim_cyan"] as SurfaceTool
	var white := S["trim_white"] as SurfaceTool
	var amber := S["trim_amber"] as SurfaceTool
	var red := S["trim_red"] as SurfaceTool
	var glass := S["glass"] as SurfaceTool

	# Böden: Hauptdeck hinten, erhöhtes Kommandodeck vorn, Stufen.
	_box(floor_st, Vector3(0.0, -0.16, 3.3), Vector3(23.4, 0.32, 14.4), Basis.IDENTITY, 0.0)
	_box(floor_st, Vector3(0.0, 0.12, -6.75), Vector3(23.4, 0.46, 6.5), Basis.IDENTITY, 0.08)
	_box(frame, Vector3(0.0, 0.20, -3.55), Vector3(18.5, 0.11, 0.46), Basis.IDENTITY, 0.05)
	_box(hull_l, Vector3(0.0, 0.09, -3.92), Vector3(19.6, 0.10, 0.52), Basis.IDENTITY, 0.05)
	_box(cyan, Vector3(0.0, 0.335, -3.86), Vector3(17.0, 0.035, 0.07), Basis.IDENTITY, 0.0)
	# Bodenplatten mit Fugen und wechselnden Flächen (geom. Detail, kein Texturmuster).
	for ix in 7:
		for iz in 7:
			var px := -9.0 + float(ix) * 3.0
			var pz := 6.6 - float(iz) * 2.35
			if pz < -3.1:
				continue
			if absf(px) < 2.0 and pz > 2.0:
				continue
			var alt := (ix + iz) % 2 == 0
			_box(floor_alt if alt else hull, Vector3(px, 0.012, pz), Vector3(2.62, 0.035, 1.95), Basis.IDENTITY, 0.025)
			if (ix + iz) % 3 == 0:
				_box(armor, Vector3(px - 0.85, 0.034, pz), Vector3(0.12, 0.02, 1.5), Basis.IDENTITY, 0.0)
	# Kommandodeck-Platten.
	for ix in 7:
		for iz in 2:
			var px := -9.0 + float(ix) * 3.0
			var pz := -5.15 - float(iz) * 2.35
			_box(floor_alt if (ix + iz) % 2 == 0 else hull, Vector3(px, 0.362, pz), Vector3(2.62, 0.035, 1.95), Basis.IDENTITY, 0.025)
	# Warnstreifen am Fenstersockel.
	for i in 11:
		_box(amber if i % 2 == 0 else armor, Vector3(-8.4 + float(i) * 1.68, 0.385, -9.15), Vector3(0.72, 0.025, 0.16), Basis.IDENTITY, 0.0)

	# Seitliche Konsolendecks (leicht erhöht) mit Stufe und Lichtkante.
	for side: float in [-1.0, 1.0]:
		var sx := 8.55 * side
		_box(hull, Vector3(sx, 0.06, -1.3), Vector3(4.6, 0.14, 15.6), Basis.IDENTITY, 0.07)
		_box(floor_alt, Vector3(sx, 0.145, -1.3), Vector3(4.1, 0.05, 15.1), Basis.IDENTITY, 0.04)
		_box(frame, Vector3(6.28 * side, 0.11, -1.3), Vector3(0.16, 0.20, 15.2), Basis.IDENTITY, 0.04)
		_box(cyan, Vector3(6.39 * side, 0.085, -1.3), Vector3(0.05, 0.035, 14.8), Basis.IDENTITY, 0.0)
		_box(amber, Vector3(6.39 * side, 0.085, 5.0), Vector3(0.05, 0.035, 2.2), Basis.IDENTITY, 0.0)
		# Geländer entlang der Konsolendecks (Pfosten via MultiMesh, Holme hier).
		_box(frame, Vector3(6.42 * side, 0.62, -1.2), Vector3(0.07, 0.07, 13.4), Basis.IDENTITY, 0.02)
		_box(frame, Vector3(6.42 * side, 0.36, -1.2), Vector3(0.05, 0.05, 13.4), Basis.IDENTITY, 0.02)

	# Zentrale Kommandoplattform (achteckig), Stufen vorn und seitlich.
	var dais_b := Basis(Vector3.UP, deg_to_rad(22.5))
	_cyl(hull, Vector3(0.0, 0.22, -1.15), 4.1, 4.35, 0.44, 8, dais_b)
	_cyl(floor_alt, Vector3(0.0, 0.465, -1.15), 3.82, 3.9, 0.05, 8, dais_b)
	_torus(frame, Vector3(0.0, 0.455, -1.15), 3.9, 4.06, 32, 4)
	_torus(cyan, Vector3(0.0, 0.50, -1.15), 3.05, 3.12, 40, 4)
	_torus(amber, Vector3(0.0, 0.50, -1.15), 3.56, 3.62, 40, 4)
	_box(hull_l, Vector3(0.0, 0.15, -5.12), Vector3(3.9, 0.30, 0.62), Basis.IDENTITY, 0.06)
	_box(frame, Vector3(0.0, 0.07, -5.55), Vector3(4.8, 0.14, 0.56), Basis.IDENTITY, 0.06)
	_box(cyan, Vector3(0.0, 0.305, -5.34), Vector3(3.0, 0.035, 0.08), Basis.IDENTITY, 0.0)
	for side: float in [-1.0, 1.0]:
		_box(hull_l, Vector3(4.28 * side, 0.15, -1.15), Vector3(0.58, 0.30, 2.7), Basis.IDENTITY, 0.06)
		_box(frame, Vector3(4.68 * side, 0.07, -1.15), Vector3(0.52, 0.14, 3.4), Basis.IDENTITY, 0.06)

	# Decke: massive Längsträger, Querrippen (MultiMesh), Lichtbänder.
	for side: float in [-1.0, 1.0]:
		_box(hull, Vector3(8.9 * side, 6.72, 0.4), Vector3(7.2, 0.55, 21.6), Basis.IDENTITY, 0.0)
		_box(armor, Vector3(4.65 * side, 6.52, 0.4), Vector3(1.2, 0.72, 21.4), Basis.IDENTITY, 0.08)
		_box(frame, Vector3(5.35 * side, 6.16, 0.4), Vector3(0.34, 0.28, 21.2), Basis.IDENTITY, 0.05)
		_box(frame, Vector3(4.0 * side, 6.18, 0.4), Vector3(0.26, 0.22, 21.2), Basis.IDENTITY, 0.05)
		for k in 3:
			_box(hull_l, Vector3((6.1 + float(k) * 0.75) * side, 6.40, 0.4), Vector3(0.30, 0.30, 21.0), Basis.IDENTITY, 0.04)
		# Seitliche Lichtleisten an der Decke.
		for z in [-8.4, -6.2, -4.0, -1.8, 0.4, 2.6, 4.8, 7.0, 9.2]:
			_box(cyan, Vector3(10.2 * side, 5.98, z), Vector3(0.22, 0.08, 1.35), Basis.IDENTITY, 0.02)
	_box(hull, Vector3(0.0, 7.05, 0.4), Vector3(5.6, 0.5, 21.6), Basis.IDENTITY, 0.08)
	_box(armor, Vector3(0.0, 6.78, 0.4), Vector3(3.3, 0.22, 21.4), Basis.IDENTITY, 0.05)
	for z in [-8.2, -5.9, -3.6, -1.3, 1.0, 3.3, 5.6, 7.9]:
		for side: float in [-1.0, 1.0]:
			_box(white, Vector3(1.55 * side, 6.60, z), Vector3(0.26, 0.08, 1.35), Basis.IDENTITY, 0.02)
	# Zentrale Deckenlicht-Inseln.
	for z in [-6.9, -2.5, 1.9, 6.3]:
		_box(frame, Vector3(0.0, 6.52, z), Vector3(1.5, 0.16, 1.3), Basis.IDENTITY, 0.06)
		_box(white, Vector3(0.0, 6.42, z), Vector3(1.12, 0.05, 0.92), Basis.IDENTITY, 0.03)

	# Frontfenster: Sockel, Sturz, schräge Streben, Glas, Brüstung.
	_box(hull, Vector3(0.0, 0.62, -10.15), Vector3(23.8, 1.25, 0.8), Basis.IDENTITY, 0.10)
	_box(hull_l, Vector3(0.0, 1.06, -9.86), Vector3(22.8, 0.34, 0.5), Basis.IDENTITY, 0.08)
	_box(armor, Vector3(0.0, 6.48, -10.08), Vector3(23.8, 1.35, 1.5), Basis.IDENTITY, 0.14)
	_box(frame, Vector3(0.0, 5.92, -9.72), Vector3(22.4, 0.42, 0.86), Basis.IDENTITY, 0.10)
	_box(hull_l, Vector3(0.0, 5.62, -9.60), Vector3(22.0, 0.2, 0.56), Basis.IDENTITY, 0.06)
	_box(cyan, Vector3(0.0, 1.28, -9.60), Vector3(18.6, 0.055, 0.09), Basis.IDENTITY, 0.0)
	_box(white, Vector3(0.0, 5.44, -9.52), Vector3(17.6, 0.06, 0.1), Basis.IDENTITY, 0.0)
	# Schräge Fensterstreben (unten schmaler als oben) mit Republikanischem Akzent.
	var bottom_x := [-8.4, -4.25, 0.0, 4.25, 8.4]
	var top_x := [-9.75, -4.9, 0.0, 4.9, 9.75]
	for i in 5:
		var bx := float(bottom_x[i])
		var tx := float(top_x[i])
		var height := 4.3
		var dx := tx - bx
		var length := sqrt(height * height + dx * dx)
		var angle := -atan2(dx, height)
		var w := 0.24 if i > 0 and i < 4 else 0.52
		var st := frame if i > 0 and i < 4 else hull_l
		_box(st, Vector3((bx + tx) * 0.5, 3.44, -9.78), Vector3(w, length + 0.15, 0.66), Basis(Vector3.BACK, angle), 0.06)
		_box(armor, Vector3((bx + tx) * 0.5, 3.44, -9.42), Vector3(w * 0.45, length - 0.3, 0.12), Basis(Vector3.BACK, angle), 0.03)
	# Horizontale Transomstrebe.
	_box(frame, Vector3(0.0, 4.35, -9.70), Vector3(17.6, 0.16, 0.42), Basis.IDENTITY, 0.04)
	_box(armor, Vector3(0.0, 4.52, -9.66), Vector3(17.6, 0.10, 0.24), Basis.IDENTITY, 0.03)
	# Eckpfeiler mit 45-Grad-Fasen.
	for side: float in [-1.0, 1.0]:
		_box(hull_l, Vector3(10.1 * side, 3.3, -9.72), Vector3(1.45, 6.6, 1.45), Basis(Vector3.UP, deg_to_rad(45.0)), 0.16)
		_box(frame, Vector3(9.72 * side, 3.3, -9.98), Vector3(0.26, 4.5, 0.3), Basis.IDENTITY, 0.05)
		_box(cyan, Vector3(9.55 * side, 3.45, -9.82), Vector3(0.055, 3.9, 0.12), Basis.IDENTITY, 0.0)
	# Glassegmente (leicht getönt, nur leichte Reflexion).
	for i in 4:
		var x0 := float(top_x[i]) + 0.18
		var x1 := float(top_x[i + 1]) - 0.18
		var bx0 := float(bottom_x[i]) + 0.16
		var bx1 := float(bottom_x[i + 1]) - 0.16
		var gz := -9.60
		HothGeometry.add_quad(glass, Vector3(bx0, 1.32, gz), Vector3(bx1, 1.32, gz), Vector3(x1, 5.42, gz), Vector3(x0, 5.42, gz), Color.WHITE, Vector3(0, 0, 1))

	# Seitenwände mit Pilastern, Paneelen, Lichtbändern und Schleusen.
	for side: float in [-1.0, 1.0]:
		var wx := 11.35 * side
		_box(armor, Vector3(11.6 * side, 3.3, 0.5), Vector3(0.5, 6.8, 20.8), Basis.IDENTITY, 0.0)
		_box(hull, Vector3(wx, 0.95, 0.5), Vector3(0.38, 1.5, 20.4), Basis.IDENTITY, 0.08)
		_box(hull, Vector3(wx + 0.08 * side, 3.2, 0.5), Vector3(0.5, 0.28, 20.4), Basis.IDENTITY, 0.05)
		_box(hull_l, Vector3(wx - 0.08 * side, 5.35, 0.5), Vector3(0.42, 1.9, 20.4), Basis.IDENTITY, 0.08)
		for z in [-8.2, -5.3, -2.4, 0.5, 3.4, 6.3, 9.2]:
			_box(frame, Vector3(wx - 0.24 * side, 3.35, z), Vector3(0.44, 5.5, 0.62), Basis.IDENTITY, 0.08)
			_box(hull_l, Vector3(wx - 0.12 * side, 5.85, z), Vector3(0.72, 0.5, 0.95), Basis.IDENTITY, 0.08)
		for z in [-6.75, -3.85, -0.95, 1.95, 4.85, 7.75]:
			_box(hull_l, Vector3(wx - 0.2 * side, 2.75, z), Vector3(0.24, 1.55, 2.15), Basis.IDENTITY, 0.10)
			_box(armor, Vector3(wx - 0.34 * side, 2.75, z), Vector3(0.08, 0.95, 1.45), Basis.IDENTITY, 0.06)
			_box(cyan, Vector3(wx - 0.40 * side, 4.24, z), Vector3(0.07, 0.10, 1.65), Basis.IDENTITY, 0.02)
			_box(amber if z > 3.0 else cyan, Vector3(wx - 0.40 * side, 4.02, z), Vector3(0.07, 0.05, 0.9), Basis.IDENTITY, 0.0)
		# Seitliche Schleuse (Türrahmen mit Warmlicht).
		_box(armor, Vector3(11.0 * side, 1.45, 6.95), Vector3(0.22, 2.9, 2.1), Basis.IDENTITY, 0.06)
		_box(hull_l, Vector3(10.86 * side, 3.05, 6.95), Vector3(0.42, 0.36, 2.55), Basis.IDENTITY, 0.08)
		_box(frame, Vector3(10.86 * side, 1.5, 5.72), Vector3(0.42, 3.0, 0.26), Basis.IDENTITY, 0.06)
		_box(frame, Vector3(10.86 * side, 1.5, 8.18), Vector3(0.42, 3.0, 0.26), Basis.IDENTITY, 0.06)
		_box(amber, Vector3(10.68 * side, 3.28, 6.95), Vector3(0.07, 0.09, 1.45), Basis.IDENTITY, 0.0)
		_box(red, Vector3(10.68 * side, 3.50, 6.95), Vector3(0.06, 0.06, 0.3), Basis.IDENTITY, 0.0)
		# Verstrebungen zur Decke.
		for z in [-8.0, -4.4, -0.8, 2.8, 6.4]:
			_box(frame, Vector3(wx - 0.45 * side, 6.0, z), Vector3(0.22, 1.15, 0.3), Basis(Vector3.BACK, deg_to_rad(-24.0 * side)), 0.04)

	# Rückwand mit zwei Turbolift-Schleusen und Republikanischem Emblem.
	_box(armor, Vector3(0.0, 3.35, 10.62), Vector3(23.8, 6.9, 0.55), Basis.IDENTITY, 0.0)
	for side: float in [-1.0, 1.0]:
		_box(hull, Vector3(8.2 * side, 3.0, 10.34), Vector3(5.2, 5.6, 0.28), Basis.IDENTITY, 0.10)
		_box(hull_l, Vector3(8.2 * side, 5.25, 10.26), Vector3(4.2, 0.35, 0.34), Basis.IDENTITY, 0.06)
		_box(cyan, Vector3(8.2 * side, 5.02, 10.22), Vector3(3.4, 0.06, 0.09), Basis.IDENTITY, 0.0)
	for side: float in [-1.0, 1.0]:
		var lx := 5.2 * side
		_box(armor, Vector3(lx, 1.48, 10.30), Vector3(1.72, 2.86, 0.22), Basis.IDENTITY, 0.05)
		_box(armor, Vector3(lx, 1.48, 10.22), Vector3(0.07, 2.6, 0.12), Basis.IDENTITY, 0.0)
		_box(hull_l, Vector3(lx, 3.08, 10.14), Vector3(2.46, 0.38, 0.55), Basis.IDENTITY, 0.08)
		_box(frame, Vector3(lx - 1.08, 1.62, 10.14), Vector3(0.34, 3.24, 0.55), Basis.IDENTITY, 0.08)
		_box(frame, Vector3(lx + 1.08, 1.62, 10.14), Vector3(0.34, 3.24, 0.55), Basis.IDENTITY, 0.08)
		_box(amber, Vector3(lx, 3.36, 10.05), Vector3(1.5, 0.085, 0.13), Basis.IDENTITY, 0.0)
		_box(red, Vector3(lx - 0.86, 2.55, 9.98), Vector3(0.09, 0.09, 0.08), Basis.IDENTITY, 0.0)
		_box(frame, Vector3(lx - 0.78, 1.55, 10.14), Vector3(0.22, 2.1, 0.3), Basis.IDENTITY, 0.04)
		_box(frame, Vector3(lx + 0.78, 1.55, 10.14), Vector3(0.22, 2.1, 0.3), Basis.IDENTITY, 0.04)
		# Rückwand-Pfeiler neben den Liften.
		_box(hull_l, Vector3((5.2 + 2.0) * side, 3.2, 10.26), Vector3(0.75, 6.3, 0.72), Basis.IDENTITY, 0.10)
		_box(cyan, Vector3((5.2 + 2.0) * side, 3.3, 9.86), Vector3(0.12, 4.4, 0.07), Basis.IDENTITY, 0.0)
	# Republikanisches Achtstern-Emblem über den Liften.
	var eb := Basis(Vector3.RIGHT, deg_to_rad(90.0))
	_cyl(frame, Vector3(0.0, 4.75, 10.22), 1.05, 1.05, 0.16, 8, eb)
	_cyl(armor, Vector3(0.0, 4.75, 10.12), 0.78, 0.78, 0.12, 8, eb)
	_cyl(amber, Vector3(0.0, 4.75, 10.02), 0.30, 0.30, 0.10, 8, eb)
	for i in 8:
		var ang := float(i) * TAU / 8.0
		var dir := Vector3(cos(ang), sin(ang), 0.0)
		_box(hull_l, Vector3(0.0, 4.75, 10.02) + dir * 0.58, Vector3(0.15, 0.42, 0.09), Basis(Vector3.BACK, ang - PI * 0.5), 0.03)
	_torus(frame, Vector3(0.0, 4.75, 10.02), 1.14, 1.30, 20, 4, eb)
	_box(hull_l, Vector3(0.0, 6.35, 10.16), Vector3(7.0, 0.5, 0.5), Basis.IDENTITY, 0.08)
	_box(hull, Vector3(0.0, 1.15, 10.30), Vector3(4.2, 2.3, 0.26), Basis.IDENTITY, 0.10)
	_box(frame, Vector3(0.0, 2.42, 10.2), Vector3(4.5, 0.22, 0.4), Basis.IDENTITY, 0.05)
	_box(cyan, Vector3(0.0, 0.55, 10.14), Vector3(3.4, 0.06, 0.08), Basis.IDENTITY, 0.0)
	_box(amber, Vector3(0.0, 1.45, 10.12), Vector3(1.6, 0.05, 0.06), Basis.IDENTITY, 0.0)


## Zusatzdetails über die ganze Brücke: Deckenrohre und Lüftungen, Wandkonsolen und
## Kabeltrassen, Bodenluken und Gitter, Dais-Lichtstreifen, Fenster- und Rückwand-
## Greebles sowie Ladekisten an den Seitenwänden.
func _build_detail_pass(S: Dictionary) -> void:
	var hull := S["hull"] as SurfaceTool
	var hull_l := S["hull_light"] as SurfaceTool
	var armor := S["armor"] as SurfaceTool
	var frame := S["frame"] as SurfaceTool
	var cyan := S["trim_cyan"] as SurfaceTool
	var white := S["trim_white"] as SurfaceTool
	var amber := S["trim_amber"] as SurfaceTool
	var red := S["trim_red"] as SurfaceTool
	var floor_alt := S["floor_alt"] as SurfaceTool
	var screen_c := S["screen_cyan"] as SurfaceTool
	var screen_a := S["screen_amber"] as SurfaceTool
	var holo_soft := S["holo_soft"] as SurfaceTool
	var z_along := Basis(Vector3.RIGHT, deg_to_rad(90.0))
	var x_along := Basis(Vector3.BACK, deg_to_rad(90.0))

	# --- Decke: Längsrohre mit Schellen, Lüftungsgitter, Lichtleisten-Fassungen.
	for side: float in [-1.0, 1.0]:
		var px := 6.55 * side
		_cyl(frame, Vector3(px, 6.02, 0.4), 0.10, 0.10, 21.0, 8, z_along)
		_cyl(hull_l, Vector3(px + 0.26 * side, 6.12, 0.4), 0.065, 0.065, 21.0, 6, z_along)
		_cyl(armor, Vector3(px - 0.20 * side, 5.98, 0.4), 0.045, 0.045, 21.0, 6, z_along)
		for zc in [-8.6, -6.2, -3.8, -1.4, 1.0, 3.4, 5.8, 8.2]:
			_box(frame, Vector3(px, 5.95, zc), Vector3(0.28, 0.07, 0.12), Basis.IDENTITY, 0.015)
			_box(frame, Vector3(px + 0.26 * side, 6.03, zc), Vector3(0.20, 0.055, 0.10), Basis.IDENTITY, 0.015)
			_box(frame, Vector3(px - 0.20 * side, 5.93, zc), Vector3(0.16, 0.05, 0.09), Basis.IDENTITY, 0.015)
		# Lüftungsgitter an den Deckenbalken.
		for zv in [-7.45, -3.2, 1.05, 5.3]:
			_box(armor, Vector3(7.95 * side, 6.32, zv), Vector3(1.15, 0.085, 0.95), Basis.IDENTITY, 0.03)
			for k in 4:
				_box(frame, Vector3(7.95 * side, 6.26, zv - 0.33 + float(k) * 0.22), Vector3(0.95, 0.04, 0.09), Basis(Vector3.RIGHT, deg_to_rad(24.0)), 0.01)
		# Kleine Deckenstrahler zwischen den Lichtleisten.
		for zl in [-7.3, -2.9, 1.5, 5.9, 8.1]:
			_box(hull_l, Vector3(9.6 * side, 6.05, zl), Vector3(0.42, 0.16, 0.42), Basis.IDENTITY, 0.04)
			_box(white, Vector3(9.6 * side, 5.96, zl), Vector3(0.26, 0.03, 0.26), Basis.IDENTITY, 0.0)
		# Kabelbündel an den Lichtleisten.
		for zk in [-8.4, -6.2, -4.0, -1.8, 0.4, 2.6, 4.8, 7.0, 9.2]:
			_box(armor, Vector3(10.44 * side, 6.05, zk), Vector3(0.14, 0.10, 1.40), Basis.IDENTITY, 0.02)
	# --- Seitenwände: Kabeltrassen, Leitungen, Wandkonsolen, Lüftungen, Notleuchten.
	for side: float in [-1.0, 1.0]:
		# Horizontale Kabeltrasse über den Wandpaneelen.
		_box(armor, Vector3(11.0 * side, 5.12, 0.5), Vector3(0.16, 0.16, 18.8), Basis.IDENTITY, 0.03)
		_box(cyan if side > 0.0 else amber, Vector3(10.90 * side, 5.12, 0.5), Vector3(0.03, 0.05, 18.2), Basis.IDENTITY, 0.0)
		for zt in [-8.4, -5.5, -2.6, 0.3, 3.2, 6.1, 9.0]:
			_box(frame, Vector3(10.94 * side, 5.12, zt), Vector3(0.24, 0.24, 0.18), Basis.IDENTITY, 0.025)
		# Vertikale Leitungen und Schellen an den Pfeilern.
		for z in [-8.2, -5.3, -2.4, 0.5, 3.4, 6.3, 9.2]:
			_cyl(frame, Vector3(10.86 * side, 3.1, z + 0.44), 0.055, 0.055, 3.6, 6)
			_cyl(hull_l, Vector3(10.84 * side, 3.1, z - 0.44), 0.038, 0.038, 3.6, 6)
			for yb in [1.55, 3.1, 4.65]:
				_box(armor, Vector3(10.86 * side, yb, z + 0.44), Vector3(0.18, 0.09, 0.17), Basis.IDENTITY, 0.02)
				_box(armor, Vector3(10.84 * side, yb, z - 0.44), Vector3(0.16, 0.08, 0.14), Basis.IDENTITY, 0.02)
		# Wandkonsolen (Displays) über ausgewählten Wandpaneelen.
		var wall_screens := [-6.75, -0.95, 4.85]
		for si in wall_screens.size():
			var zs := float(wall_screens[si])
			if side > 0.0 and si == 1:
				continue
			_box(armor, Vector3(10.985 * side, 4.32, zs), Vector3(0.18, 0.78, 1.42), Basis.IDENTITY, 0.035)
			_box(hull_l, Vector3(10.985 * side, 4.74, zs), Vector3(0.22, 0.10, 1.52), Basis.IDENTITY, 0.025)
			if (si + (1 if side > 0.0 else 0)) % 2 == 0:
				_box(screen_c, Vector3(10.875 * side, 4.32, zs), Vector3(0.045, 0.58, 1.18), Basis.IDENTITY, 0.0)
			else:
				_box(screen_a, Vector3(10.875 * side, 4.32, zs), Vector3(0.045, 0.58, 1.18), Basis.IDENTITY, 0.0)
			_box(amber if si == 1 else cyan, Vector3(10.84 * side, 4.32, zs + 0.46), Vector3(0.025, 0.40, 0.05), Basis.IDENTITY, 0.0)
			_box(white, Vector3(10.84 * side, 4.32, zs - 0.46), Vector3(0.025, 0.18, 0.05), Basis.IDENTITY, 0.0)
			# Kleines Bedienfeld unter dem Display.
			_box(frame, Vector3(10.86 * side, 3.74, zs + 0.42), Vector3(0.12, 0.22, 0.26), Basis.IDENTITY, 0.02)
			_box(cyan if si != 1 else amber, Vector3(10.79 * side, 3.79, zs + 0.42), Vector3(0.025, 0.05, 0.16), Basis.IDENTITY, 0.0)
			for kb in 3:
				_box(frame, Vector3(10.79 * side, 3.70 - float(kb) * 0.04, zs + 0.37 + float(kb) * 0.05), Vector3(0.02, 0.025, 0.035), Basis.IDENTITY, 0.0)
		# Lüftungsgitter über den übrigen Wandpaneelen.
		var wall_vents := [-3.85, 1.95, 7.75]
		for vi in wall_vents.size():
			var zv2 := float(wall_vents[vi])
			_box(armor, Vector3(10.99 * side, 4.32, zv2), Vector3(0.16, 0.72, 1.38), Basis.IDENTITY, 0.03)
			for k in 6:
				_box(frame, Vector3(10.90 * side, 4.60 - float(k) * 0.11, zv2), Vector3(0.05, 0.045, 1.10), Basis(Vector3.BACK, deg_to_rad(26.0 * side)), 0.01)
			_box(hull_l, Vector3(10.985 * side, 4.74, zv2), Vector3(0.22, 0.10, 1.52), Basis.IDENTITY, 0.025)
		# Notleuchten und Wandschilder an den Schleusen.
		for zl2 in [6.95, -8.75]:
			_box(frame, Vector3(10.82 * side, 3.42, zl2 + 0.34), Vector3(0.14, 0.16, 0.30), Basis.IDENTITY, 0.025)
			_box(red, Vector3(10.74 * side, 3.42, zl2 + 0.34), Vector3(0.03, 0.07, 0.20), Basis.IDENTITY, 0.0)
		# Bodennahe Rohrleitungen entlang der Wand.
		_cyl(frame, Vector3(10.88 * side, 0.44, 0.5), 0.05, 0.05, 19.4, 6, z_along)
		for zp in [-7.0, -3.0, 1.0, 5.0, 9.0]:
			_box(armor, Vector3(10.88 * side, 0.44, zp), Vector3(0.16, 0.16, 0.12), Basis.IDENTITY, 0.02)

	# --- Boden: Zugluken, Kabelrampen, Gitter, Lift-Warnstreifen, Dais-Details.
	for lx in [-3.9, 3.9]:
		for lz in [4.35, 7.35]:
			_box(armor, Vector3(lx, 0.038, lz), Vector3(1.55, 0.045, 1.15), Basis.IDENTITY, 0.025)
			_box(frame, Vector3(lx, 0.064, lz), Vector3(1.24, 0.014, 0.86), Basis.IDENTITY, 0.012)
			for sx2 in [-0.40, 0.40]:
				_box(hull_l, Vector3(lx + sx2, 0.08, lz - 0.31), Vector3(0.24, 0.035, 0.06), Basis.IDENTITY, 0.012)
			for corner in [Vector2(-0.68, -0.50), Vector2(0.68, -0.50), Vector2(-0.68, 0.50), Vector2(0.68, 0.50)]:
				_cyl(hull_l, Vector3(lx + corner.x, 0.066, lz + corner.y), 0.035, 0.035, 0.018, 6)
	for side: float in [-1.0, 1.0]:
		# Kabelabdeckung vom Kommandodeck zu den Seiten.
		_box(frame, Vector3(4.72 * side, 0.05, -4.5), Vector3(0.42, 0.06, 2.7), Basis.IDENTITY, 0.02)
		_box(amber, Vector3(4.72 * side, 0.086, -4.5), Vector3(0.09, 0.02, 2.4), Basis.IDENTITY, 0.0)
		for zb in [-5.6, -3.4]:
			_box(armor, Vector3(4.72 * side, 0.055, zb), Vector3(0.50, 0.055, 0.12), Basis.IDENTITY, 0.015)
		# Bodengitter vor den Wandkonsolen.
		for zg in [-6.8, 0.6, 5.2]:
			_box(floor_alt, Vector3(6.95 * side, 0.038, zg), Vector3(0.62, 0.035, 1.05), Basis.IDENTITY, 0.02)
			_box(frame, Vector3(6.95 * side, 0.06, zg - 0.50), Vector3(0.68, 0.025, 0.08), Basis.IDENTITY, 0.01)
			_box(frame, Vector3(6.95 * side, 0.06, zg + 0.50), Vector3(0.68, 0.025, 0.08), Basis.IDENTITY, 0.01)
	# Warnstreifen an den Lift-Schwellen hinten.
	for lx in [5.2, -5.2]:
		for i in 6:
			_box(amber if i % 2 == 0 else armor, Vector3(lx - 0.75 + float(i) * 0.30, 0.045, 9.15), Vector3(0.22, 0.025, 0.34), Basis.IDENTITY, 0.0)
	# Dais: radiale Lichtstreifen, Kantenpuffer, Zugluken, Stufenlichter.
	for i in 8:
		var ang := float(i) * TAU / 8.0 + TAU / 16.0
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var db := Basis(Vector3.UP, PI * 0.5 - ang)
		_box(cyan if i % 2 == 0 else white, Vector3(dir.x * 3.34, 0.494, -1.15 + dir.z * 3.34), Vector3(0.11, 0.016, 0.34), db, 0.0)
		_box(armor, Vector3(dir.x * 4.26, 0.20, -1.15 + dir.z * 4.26), Vector3(0.44, 0.12, 0.36), db, 0.03)
		_box(hull_l, Vector3(dir.x * 4.26, 0.28, -1.15 + dir.z * 4.26), Vector3(0.26, 0.05, 0.22), db, 0.02)
	for side: float in [-1.0, 1.0]:
		_box(armor, Vector3(2.35 * side, 0.498, -1.15), Vector3(1.10, 0.03, 0.82), Basis.IDENTITY, 0.025)
		_box(frame, Vector3(2.35 * side, 0.52, -1.15), Vector3(0.86, 0.012, 0.60), Basis.IDENTITY, 0.012)
		_box(amber, Vector3(2.76 * side, 0.53, -1.15), Vector3(0.10, 0.02, 0.36), Basis.IDENTITY, 0.0)
		_box(hull_l, Vector3(2.35 * side, 0.535, -0.80), Vector3(0.30, 0.025, 0.05), Basis.IDENTITY, 0.01)
		_box(amber, Vector3(4.99 * side, 0.085, -1.15), Vector3(0.32, 0.035, 1.9), Basis.IDENTITY, 0.0)
		# Gebindekisten an den Seitenwänden (Ladekisten mit Verschlüssen).
		var crx := 10.30 * side
		var crz := 5.15 if side > 0.0 else 1.15
		_box(hull_l, Vector3(crx, 0.44, crz), Vector3(0.78, 0.52, 0.60), Basis.IDENTITY, 0.045)
		_box(armor, Vector3(crx, 0.72, crz), Vector3(0.82, 0.06, 0.64), Basis.IDENTITY, 0.02)
		_box(armor, Vector3(crx, 0.17, crz), Vector3(0.82, 0.08, 0.64), Basis.IDENTITY, 0.02)
		for cx2 in [-0.34, 0.34]:
			_box(frame, Vector3(crx + cx2, 0.45, crz - 0.31), Vector3(0.09, 0.50, 0.05), Basis.IDENTITY, 0.015)
			_box(amber if side > 0.0 else cyan, Vector3(crx + cx2 * 0.5, 0.47, crz + 0.315), Vector3(0.16, 0.05, 0.03), Basis.IDENTITY, 0.0)
		_box(frame, Vector3(crx, 0.78, crz), Vector3(0.36, 0.05, 0.14), Basis.IDENTITY, 0.02)
		_box(hull, Vector3(crx, 1.10, crz), Vector3(0.56, 0.38, 0.46), Basis.IDENTITY, 0.04)
		_box(frame, Vector3(crx, 1.30, crz), Vector3(0.60, 0.05, 0.50), Basis.IDENTITY, 0.02)
		_box(amber, Vector3(crx, 1.12, crz + 0.235), Vector3(0.26, 0.05, 0.025), Basis.IDENTITY, 0.0)

	# --- Frontfenster: Sockelblöcke, Strebenleuchten, Sturzrollo, Pfeilerdetails.
	var bottom_x := [-8.4, -4.25, 0.0, 4.25, 8.4]
	var top_x := [-9.75, -4.9, 0.0, 4.9, 9.75]
	for i in 5:
		var bx := float(bottom_x[i])
		var tx := float(top_x[i])
		var height := 4.3
		var dx := tx - bx
		var length := sqrt(height * height + dx * dx)
		var angle := -atan2(dx, height)
		var mx := (bx + tx) * 0.5
		_box(armor, Vector3(bx, 1.12, -9.62), Vector3(0.66, 0.18, 0.24), Basis.IDENTITY, 0.03)
		_box(cyan, Vector3(bx, 1.225, -9.49), Vector3(0.40, 0.028, 0.04), Basis.IDENTITY, 0.0)
		_box(armor, Vector3(mx, 3.44, -9.44), Vector3(0.16, length, 0.14), Basis(Vector3.BACK, angle), 0.0)
		if i > 0 and i < 4:
			_box(cyan if i != 2 else white, Vector3(mx, 3.44, -9.35), Vector3(0.055, length - 1.0, 0.035), Basis(Vector3.BACK, angle), 0.0)
			for k in 3:
				var fy := 1.8 + float(k) * 1.35
				var fx := bx + dx * ((fy - 1.12) / height)
				_box(frame, Vector3(fx, fy, -9.39), Vector3(0.30, 0.10, 0.12), Basis(Vector3.BACK, angle), 0.02)
		# Sturz: Rollo-Welle, Streben, kleine Lüftungsfelder.
	_box(frame, Vector3(0.0, 5.70, -9.38), Vector3(19.2, 0.14, 0.16), Basis.IDENTITY, 0.03)
	_box(armor, Vector3(0.0, 5.50, -9.36), Vector3(18.8, 0.06, 0.10), Basis.IDENTITY, 0.015)
	for i in 9:
		_box(hull_l, Vector3(-8.0 + float(i) * 2.0, 5.64, -9.42), Vector3(0.12, 0.20, 0.12), Basis.IDENTITY, 0.02)
	for side: float in [-1.0, 1.0]:
		_box(frame, Vector3(9.86 * side, 3.3, -9.28), Vector3(0.52, 0.44, 0.18), Basis.IDENTITY, 0.035)
		_box(screen_a if side > 0.0 else screen_c, Vector3(9.86 * side, 3.32, -9.18), Vector3(0.38, 0.24, 0.035), Basis.IDENTITY, 0.0)
		_box(amber, Vector3(9.86 * side, 3.51, -9.18), Vector3(0.30, 0.035, 0.035), Basis.IDENTITY, 0.0)
		_box(red, Vector3(9.45 * side, 2.10, -9.42), Vector3(0.07, 0.24, 0.06), Basis.IDENTITY, 0.0)
		_box(frame, Vector3(9.45 * side, 2.26, -9.40), Vector3(0.14, 0.07, 0.10), Basis.IDENTITY, 0.02)

	# --- Rückwand: Liftfenster, Kontrollfelder, Rohre, Wandnischen.
	for side: float in [-1.0, 1.0]:
		var lx2 := 5.2 * side
		for k in 4:
			_box(hull, Vector3(lx2, 1.05 + float(k) * 0.34, 10.09), Vector3(1.20, 0.075, 0.06), Basis.IDENTITY, 0.0)
			_box(frame, Vector3(lx2, 1.05 + float(k) * 0.34 + 0.12, 10.05), Vector3(1.36, 0.05, 0.05), Basis.IDENTITY, 0.015)
		_box(frame, Vector3(lx2 + 1.52 * side, 1.38, 10.12), Vector3(0.34, 0.48, 0.12), Basis.IDENTITY, 0.03)
		_box(screen_c if side < 0.0 else screen_a, Vector3(lx2 + 1.52 * side, 1.48, 10.045), Vector3(0.24, 0.20, 0.03), Basis.IDENTITY, 0.0)
		_box(amber if side > 0.0 else cyan, Vector3(lx2 + 1.52 * side, 1.27, 10.045), Vector3(0.22, 0.04, 0.03), Basis.IDENTITY, 0.0)
		_box(red, Vector3(lx2 + 1.52 * side, 1.76, 10.05), Vector3(0.09, 0.06, 0.04), Basis.IDENTITY, 0.0)
		_box(hull_l, Vector3(lx2 + 1.52 * side, 2.55, 10.18), Vector3(0.46, 1.05, 0.14), Basis.IDENTITY, 0.03)
		for k in 4:
			_box(hull, Vector3(lx2 + 1.52 * side, 2.20 + float(k) * 0.22, 10.105), Vector3(0.36, 0.045, 0.04), Basis.IDENTITY, 0.0)
		_box(frame, Vector3(lx2, 3.62, 10.10), Vector3(2.04, 0.16, 0.14), Basis.IDENTITY, 0.025)
		_box(amber if side < 0.0 else cyan, Vector3(lx2, 3.62, 10.02), Vector3(1.50, 0.05, 0.03), Basis.IDENTITY, 0.0)
		# Vertikale Rohre neben dem Republikanischen Emblem.
		for k in 2:
			_cyl(hull_l if k == 0 else frame, Vector3((1.62 + 0.22 * float(k)) * side, 4.55, 10.06), 0.055, 0.055, 1.95, 6)
			for yb in [3.85, 4.55, 5.25]:
				_box(armor, Vector3((1.62 + 0.22 * float(k)) * side, yb, 10.06), Vector3(0.16, 0.08, 0.16), Basis.IDENTITY, 0.02)
		_box(hull_l, Vector3(2.6 * side, 5.55, 10.16), Vector3(0.68, 0.46, 0.16), Basis.IDENTITY, 0.035)
		_box(holo_soft, Vector3(2.6 * side, 5.55, 10.06), Vector3(0.44, 0.26, 0.03), Basis.IDENTITY, 0.0)
	_cyl(frame, Vector3(0.0, 5.98, 10.10), 0.09, 0.09, 21.6, 8, x_along)
	_cyl(hull_l, Vector3(0.0, 6.11, 10.16), 0.055, 0.055, 20.6, 6, x_along)
	for xh in [-8.4, -4.2, 0.0, 4.2, 8.4]:
		_box(armor, Vector3(xh, 6.04, 10.10), Vector3(0.22, 0.26, 0.24), Basis.IDENTITY, 0.025)
	# Mittlere Rückwand über dem Hauptgang: Schalttafel und Leuchten.
	_box(armor, Vector3(0.0, 3.15, 10.20), Vector3(2.8, 1.15, 0.16), Basis.IDENTITY, 0.04)
	for k in 3:
		_box(screen_c if k != 1 else screen_a, Vector3(-0.80 + float(k) * 0.80, 3.22, 10.105), Vector3(0.62, 0.54, 0.035), Basis.IDENTITY, 0.0)
		_box(frame, Vector3(-0.80 + float(k) * 0.80, 3.22, 10.13), Vector3(0.72, 0.64, 0.05), Basis.IDENTITY, 0.025)
		_box(amber if k == 1 else cyan, Vector3(-0.80 + float(k) * 0.80, 2.72, 10.10), Vector3(0.44, 0.04, 0.03), Basis.IDENTITY, 0.0)
		_box(frame, Vector3(-0.80 + float(k) * 0.80, 2.45, 10.12), Vector3(0.24, 0.14, 0.10), Basis.IDENTITY, 0.02)


# --- Konsolen, Stationen, Möbel -------------------------------------------------

func _build_consoles(S: Dictionary) -> void:
	# Fensterkonsole-Reihe (Blick nach vorn).
	_add_console(S, Vector3(-6.7, 0.35, -8.75), 180.0, "nav", 0, 3)
	_add_console(S, Vector3(-2.9, 0.35, -8.80), 180.0, "tactical", 0, 2)
	_add_console(S, Vector3(1.2, 0.35, -8.80), 180.0, "nav", 1, 2)
	_add_console(S, Vector3(8.35, 0.35, -8.65), 172.0, "weapons", 1, 2)
	# Linke Konsolenreihe.
	_add_console(S, Vector3(-8.65, 0.17, 0.05), -72.0, "comms", 2, 2)
	_add_console(S, Vector3(-8.65, 0.17, 3.25), -106.0, "engineering", 3, 2)
	# Rechte Konsolenreihe.
	_add_console(S, Vector3(8.65, 0.17, 0.15), 74.0, "tactical", 0, 2)
	_add_console(S, Vector3(8.65, 0.17, 3.25), 108.0, "archive", 4, 3)
	# Rückwandkonsolen nahe der Lifte.
	_add_console(S, Vector3(-8.4, 0.17, 8.7), -112.0, "nav", 0, 2)
	_add_console(S, Vector3(8.4, 0.17, 8.7), 112.0, "weapons", 1, 2)
	_add_briefing_station(S)
	_add_units_station(S)
	_add_ship_console(S)


func _screen_mat(S: Dictionary, variant: int) -> SurfaceTool:
	if variant == 1 or variant == 3 or variant == 4:
		return S["screen_amber"] as SurfaceTool
	return S["screen_cyan"] as SurfaceTool


## Baut ein technisches Bedienpult: Sockel, schräge Arbeitsfläche, Rückwand mit
## Displays, Wangen, Lichtkanten, Tastatur (MultiMesh) und variantspezifische Aufbauten.
func _add_console(S: Dictionary, pos: Vector3, yaw_deg: float, kind: String, accent_variant: int, screen_count: int) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw_deg))
	var hull := S["hull"] as SurfaceTool
	var hull_l := S["hull_light"] as SurfaceTool
	var armor := S["armor"] as SurfaceTool
	var frame := S["frame"] as SurfaceTool
	var cyan := S["trim_cyan"] as SurfaceTool
	var white := S["trim_white"] as SurfaceTool
	var amber := S["trim_amber"] as SurfaceTool
	var screen := _screen_mat(S, accent_variant)
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(-14.0))

	# Sockel und Laufsteg.
	_boxb(armor, pos, b, Vector3(0.0, 0.06, 0.05), Vector3(2.15, 0.12, 0.74), Basis.IDENTITY, 0.04)
	_boxb(hull, pos, b, Vector3(0.0, 0.36, 0.08), Vector3(2.30, 0.50, 0.78), Basis.IDENTITY, 0.09)
	_boxb(armor, pos, b, Vector3(0.0, 0.22, -0.30), Vector3(1.55, 0.16, 0.10), Basis.IDENTITY, 0.03)
	_boxb(cyan, pos, b, Vector3(0.0, 0.15, -0.40), Vector3(1.72, 0.04, 0.045), Basis.IDENTITY, 0.0)
	# Seitliche Wangen.
	for sx in [-1.0, 1.0]:
		_boxb(hull_l, pos, b, Vector3(1.21 * sx, 0.64, 0.02), Vector3(0.20, 0.76, 0.94), Basis.IDENTITY, 0.06)
		_boxb(frame, pos, b, Vector3(1.25 * sx, 1.04, 0.16), Vector3(0.14, 0.12, 0.62), Basis.IDENTITY, 0.04)
		_boxb(amber if accent_variant == 4 else cyan, pos, b, Vector3(1.21 * sx, 0.74, -0.44), Vector3(0.06, 0.04, 0.42), Basis.IDENTITY, 0.0)
	# Schräge Arbeitsfläche.
	_boxb(hull_l, pos, b, Vector3(0.0, 0.74, -0.06), Vector3(2.40, 0.13, 0.96), tilt, 0.045)
	_boxb(armor, pos, b, Vector3(0.0, 0.80, -0.24), Vector3(1.86, 0.045, 0.46), tilt, 0.02)
	_boxb(frame, pos, b, Vector3(0.0, 0.73, -0.535), Vector3(1.74, 0.075, 0.07), Basis.IDENTITY, 0.02)
	_boxb(cyan if accent_variant != 4 else amber, pos, b, Vector3(0.0, 0.735, -0.575), Vector3(1.40, 0.028, 0.025), Basis.IDENTITY, 0.0)
	# Rückwand mit Displayträger.
	var riser := Basis(Vector3.RIGHT, deg_to_rad(8.0))
	_boxb(armor, pos, b, Vector3(0.0, 0.66, 0.40), Vector3(2.02, 0.88, 0.16), riser, 0.05)
	_boxb(hull_l, pos, b, Vector3(0.0, 1.12, 0.44), Vector3(2.16, 0.14, 0.26), Basis.IDENTITY, 0.04)
	# Displays mit Rahmen.
	var total_w := 1.78
	var gap := 0.07
	var sw := (total_w - gap * float(screen_count - 1)) / float(screen_count)
	for i in screen_count:
		var sx := -total_w * 0.5 + sw * 0.5 + float(i) * (sw + gap)
		var sh := 0.38 if screen_count >= 3 else 0.44
		_boxb(armor, pos, b, Vector3(sx, 1.09, 0.335), Vector3(sw + 0.08, sh + 0.09, 0.08), Basis.IDENTITY, 0.025)
		_boxb(screen, pos, b, Vector3(sx, 1.09, 0.292), Vector3(sw - 0.02, sh - 0.04, 0.025), Basis.IDENTITY, 0.0)
		_boxb(frame, pos, b, Vector3(sx - sw * 0.22, 1.09 + sh * 0.26, 0.274), Vector3(sw * 0.36, 0.028, 0.016), Basis.IDENTITY, 0.0)
		_boxb(amber if (i + accent_variant) % 2 == 0 else cyan, pos, b, Vector3(sx + sw * 0.24, 1.09 - sh * 0.25, 0.274), Vector3(sw * 0.26, 0.032, 0.016), Basis.IDENTITY, 0.0)
	# Tastaturfelder (MultiMesh-Instanzen).
	var kb := Basis(Vector3.RIGHT, deg_to_rad(-14.0))
	for row in 3:
		for col in 6:
			var kx := -0.72 + float(col) * 0.105 + float(row) * 0.02
			var kz := -0.14 - float(row) * 0.095
			var kp := pos + b * Vector3(kx, 0.838 - float(row) * 0.022 - float(col) * 0.0, kz)
			_key_xf.append(Transform3D(b * kb, kp))
	# Kleine Statusleuchten.
	for i in 4:
		var led_mat := amber if i == 0 else (cyan if i < 3 else white)
		_boxb(led_mat, pos, b, Vector3(0.78 + float(i) * 0.09, 0.88, -0.50), Vector3(0.045, 0.025, 0.045), Basis.IDENTITY, 0.0)
	# --- Zusatzdetails an jedem Pult: Lüftungsschlitze, Kabel, Griffe, Hebel, Zusatzdisplays.
	# Lüftungsschlitze in der Frontblende.
	for k in 4:
		_boxb(hull if k % 2 == 0 else frame, pos, b, Vector3(-0.62 + float(k) * 0.0, 0.44 + float(k) * 0.042, -0.318), Vector3(0.86, 0.024, 0.03), Basis.IDENTITY, 0.0)
	# Knieblende und Seitenholme unter der Arbeitsfläche.
	_boxb(frame, pos, b, Vector3(0.0, 0.16, -0.29), Vector3(1.10, 0.06, 0.05), Basis.IDENTITY, 0.015)
	for sx2 in [-1.0, 1.0]:
		_boxb(hull, pos, b, Vector3(0.72 * sx2, 0.20, -0.26), Vector3(0.09, 0.34, 0.09), Basis.IDENTITY, 0.02)
		# Seitliche Haltegriffe.
		_boxb(frame, pos, b, Vector3(1.335 * sx2, 0.70, 0.14), Vector3(0.05, 0.34, 0.07), Basis.IDENTITY, 0.02)
		_boxb(frame, pos, b, Vector3(1.32 * sx2, 0.86, 0.14), Vector3(0.10, 0.06, 0.10), Basis.IDENTITY, 0.02)
		_boxb(frame, pos, b, Vector3(1.32 * sx2, 0.54, 0.14), Vector3(0.10, 0.06, 0.10), Basis.IDENTITY, 0.02)
		# Kabelstrang hinten seitlich zur Rückwand.
		_cyl(S["frame"] as SurfaceTool, pos + b * Vector3(1.02 * sx2, 0.92, 0.47), 0.04, 0.04, 0.86, 6, b)
		_torus(armor, pos + b * Vector3(1.02 * sx2, 1.28, 0.47), 0.055, 0.08, 10, 4, b)
		_torus(armor, pos + b * Vector3(1.02 * sx2, 0.62, 0.47), 0.055, 0.08, 10, 4, b)
		# Kleine Zusatzdisplays links und rechts am Displayträger.
		_boxb(armor, pos, b, Vector3(1.03 * sx2, 1.08, 0.28), Vector3(0.15, 0.36, 0.075), Basis.IDENTITY, 0.025)
		_boxb(S["screen_cyan"] as SurfaceTool if sx2 < 0.0 else S["screen_amber"] as SurfaceTool, pos, b, Vector3(1.03 * sx2, 1.08, 0.238), Vector3(0.10, 0.27, 0.02), Basis.IDENTITY, 0.0)
		_boxb(cyan if sx2 < 0.0 else amber, pos, b, Vector3(1.03 * sx2, 0.91, 0.226), Vector3(0.07, 0.03, 0.015), Basis.IDENTITY, 0.0)
	# Kleine Schrauben an den Displayecken.
	for i in screen_count:
		var bx0 := -total_w * 0.5 + sw * 0.5 + float(i) * (sw + gap)
		var sh2 := 0.38 if screen_count >= 3 else 0.44
		for cx in [-1.0, 1.0]:
			_boxb(frame, pos, b, Vector3(bx0 + (sw * 0.5 + 0.025) * cx, 1.09 + (sh2 * 0.5 + 0.03), 0.272), Vector3(0.028, 0.028, 0.02), Basis.IDENTITY, 0.0)
	# Zusatz-Tastenblock rechts (MultiMesh) und Hebelbank.
	for kr in 2:
		for kc in 3:
			var kp2 := pos + b * Vector3(0.60 + float(kc) * 0.125, 0.842, -0.15 - float(kr) * 0.105)
			_key_xf.append(Transform3D(b * kb, kp2))
	_boxb(armor, pos, b, Vector3(0.96, 0.80, -0.30), Vector3(0.28, 0.05, 0.30), tilt, 0.02)
	for li in 3:
		var lx := 0.86 + float(li) * 0.10
		var lcol: SurfaceTool = amber if li == 0 else (S["trim_red"] as SurfaceTool if li == 1 else white)
		_cyl(white, pos + b * Vector3(lx, 0.87, -0.30), 0.02, 0.024, 0.13, 6, b * Basis(Vector3.RIGHT, deg_to_rad(-22.0)))
		_ico(lcol, pos + b * Vector3(lx, 0.935, -0.275), 0.032, 1)
	# Lüftungslamellen am Displayträger-Rücken.
	for k in 3:
		_boxb(hull, pos, b, Vector3(0.0, 0.58 + float(k) * 0.07, 0.492), Vector3(1.5 - float(k) * 0.18, 0.028, 0.025), Basis.IDENTITY, 0.0)

	match kind:
		"archive":
			# Datenarchiv-Terminal: hoher Speicherturm, drei gestapelte Displays, Spulen.
			_boxb(hull, pos, b, Vector3(0.82, 1.42, 0.44), Vector3(0.62, 1.55, 0.40), Basis.IDENTITY, 0.07)
			_boxb(hull_l, pos, b, Vector3(0.82, 2.24, 0.44), Vector3(0.74, 0.16, 0.5), Basis.IDENTITY, 0.05)
			for i in 3:
				_boxb(armor, pos, b, Vector3(0.82, 1.02 + float(i) * 0.36, 0.225), Vector3(0.46, 0.27, 0.05), Basis.IDENTITY, 0.02)
				_boxb(S["screen_amber"] as SurfaceTool if i != 1 else S["screen_cyan"] as SurfaceTool, pos, b, Vector3(0.82, 1.02 + float(i) * 0.36, 0.198), Vector3(0.38, 0.19, 0.02), Basis.IDENTITY, 0.0)
			for i in 2:
				_cyl(S["frame"] as SurfaceTool, pos + b * Vector3(-0.88 + float(i) * 0.28, 1.30, 0.48), 0.12, 0.12, 0.9, 8, b)
				_torus(amber, pos + b * Vector3(-0.88 + float(i) * 0.28, 1.52, 0.48), 0.12, 0.17, 12, 4, b)
			_cyl(hull_l, pos + b * Vector3(0.82, 2.46, 0.44), 0.035, 0.05, 0.34, 6, b)
			_boxb(amber, pos, b, Vector3(0.82, 2.64, 0.44), Vector3(0.09, 0.09, 0.09), Basis.IDENTITY, 0.02)
		"engineering":
			# Technikterminal: Drucktanks, Rohre, große Analoganzeigen.
			_boxb(hull, pos, b, Vector3(-0.84, 1.32, 0.46), Vector3(0.58, 1.34, 0.42), Basis.IDENTITY, 0.08)
			for i in 2:
				_cyl(S["hull_light"] as SurfaceTool, pos + b * Vector3(-0.72 + float(i) * 0.28, 1.48, 0.70), 0.14, 0.14, 1.2, 8, b)
				_cyl(amber, pos + b * Vector3(-0.72 + float(i) * 0.28, 1.72, 0.70), 0.12, 0.12, 0.04, 8, b)
				_cyl(S["frame"] as SurfaceTool, pos + b * Vector3(-0.72 + float(i) * 0.28, 2.10, 0.70), 0.06, 0.06, 0.16, 6, b)
			var gauge := Basis(Vector3.RIGHT, deg_to_rad(90.0))
			for i in 2:
				_cyl(S["frame"] as SurfaceTool, pos + b * Vector3(-0.68 + float(i) * 0.34, 1.20, 0.23), 0.13, 0.13, 0.06, 10, gauge)
				_cyl(S["screen_amber"] as SurfaceTool, pos + b * Vector3(-0.68 + float(i) * 0.34, 1.20, 0.195), 0.095, 0.095, 0.02, 10, gauge)
			_boxb(amber, pos, b, Vector3(-0.84, 2.04, 0.46), Vector3(0.30, 0.06, 0.08), Basis.IDENTITY, 0.02)
		"comms":
			# Kommunikationsterminal: breiter Holo-Sender, Antennen, Wellenanzeigen.
			_boxb(hull, pos, b, Vector3(0.0, 1.40, 0.52), Vector3(1.1, 0.30, 0.30), Basis.IDENTITY, 0.06)
			for i in 3:
				_boxb(S["screen_amber"] as SurfaceTool, pos, b, Vector3(-0.34 + float(i) * 0.34, 1.61, 0.10), Vector3(0.24, 0.05, 0.04), Basis.IDENTITY, 0.0)
			for side: float in [-1.0, 1.0]:
				_cyl(S["frame"] as SurfaceTool, pos + b * Vector3(1.0 * side, 1.55, 0.46), 0.035, 0.05, 1.1, 6, b)
				_boxb(S["holo"] as SurfaceTool, pos, b, Vector3(1.0 * side, 2.16, 0.46), Vector3(0.10, 0.10, 0.10), Basis.IDENTITY, 0.02)
			_cyl(S["holo"] as SurfaceTool, pos + b * Vector3(0.0, 1.92, -0.2), 0.26, 0.10, 0.42, 8, b)
			_boxb(S["holo"] as SurfaceTool, pos, b, Vector3(0.0, 2.30, -0.2), Vector3(0.66, 0.10, 0.20), Basis(Vector3.UP, deg_to_rad(20.0)), 0.02)
		"tactical":
			# Taktikpult mit Hologrammprojektor und schrägen Seitenflügeln.
			_boxb(S["frame"] as SurfaceTool, pos, b, Vector3(0.0, 0.90, -0.30), Vector3(0.36, 0.12, 0.36), Basis.IDENTITY, 0.04)
			_cyl(S["trim_cyan"] as SurfaceTool, pos + b * Vector3(0.0, 0.985, -0.30), 0.16, 0.20, 0.07, 10, b)
			_boxb(S["holo"] as SurfaceTool, pos, b, Vector3(0.0, 1.24, -0.30), Vector3(0.42, 0.05, 0.26), Basis(Vector3.BACK, deg_to_rad(10.0)), 0.02)
			_boxb(S["holo"] as SurfaceTool, pos, b, Vector3(0.08, 1.44, -0.30), Vector3(0.24, 0.05, 0.16), Basis(Vector3.BACK, deg_to_rad(-18.0)), 0.02)
			for side: float in [-1.0, 1.0]:
				_boxb(hull_l, pos, b, Vector3(1.42 * side, 0.80, -0.10), Vector3(0.32, 0.14, 0.86), Basis(Vector3.UP, deg_to_rad(18.0 * side)) * Basis(Vector3.RIGHT, deg_to_rad(-14.0)), 0.05)
				_boxb(S["screen_cyan"] as SurfaceTool, pos, b, Vector3(1.42 * side, 0.885, -0.12), Vector3(0.22, 0.025, 0.52), Basis(Vector3.UP, deg_to_rad(18.0 * side)) * Basis(Vector3.RIGHT, deg_to_rad(-14.0)), 0.0)
		"nav":
			# Navigationspult mit Sternenprojektor und Peilrahmen.
			_boxb(S["frame"] as SurfaceTool, pos, b, Vector3(0.0, 0.98, 0.10), Vector3(1.1, 0.14, 0.20), Basis.IDENTITY, 0.04)
			_cyl(S["trim_cyan"] as SurfaceTool, pos + b * Vector3(0.0, 1.08, 0.10), 0.24, 0.30, 0.06, 12, b)
			_cyl(S["holo"] as SurfaceTool, pos + b * Vector3(0.0, 1.40, 0.10), 0.22, 0.08, 0.55, 8, b)
			_torus(S["holo_amber"] as SurfaceTool, pos + b * Vector3(0.0, 1.50, 0.10), 0.28, 0.31, 14, 3, Basis(Vector3.RIGHT, deg_to_rad(70.0)))
			_boxb(S["holo"] as SurfaceTool, pos, b, Vector3(0.28, 1.62, 0.10), Vector3(0.12, 0.12, 0.12), Basis.IDENTITY, 0.03)
		"weapons":
			# Waffenleitrechner mit Zielprojektor und Warnleuchte.
			_boxb(S["frame"] as SurfaceTool, pos, b, Vector3(0.0, 0.95, 0.04), Vector3(0.9, 0.16, 0.24), Basis.IDENTITY, 0.04)
			for i in 3:
				_boxb(S["screen_amber"] as SurfaceTool, pos, b, Vector3(-0.28 + float(i) * 0.28, 1.04, 0.04), Vector3(0.18, 0.04, 0.34), Basis.IDENTITY, 0.0)
			_cyl(S["trim_red"] as SurfaceTool, pos + b * Vector3(0.0, 1.54, 0.42), 0.07, 0.09, 0.10, 8, b)
			_boxb(S["holo_amber"] as SurfaceTool, pos, b, Vector3(0.0, 1.30, -0.16), Vector3(0.5, 0.04, 0.04), Basis(Vector3.BACK, deg_to_rad(24.0)), 0.01)
			_boxb(S["holo_amber"] as SurfaceTool, pos, b, Vector3(0.0, 1.42, -0.16), Vector3(0.34, 0.04, 0.04), Basis(Vector3.BACK, deg_to_rad(-18.0)), 0.01)

## Missionsbriefing: breiter Holo-Tisch mit Karte, Rahmenbogen und schwebender Projektion.
func _add_briefing_station(S: Dictionary) -> void:
	var pos := Vector3(-8.55, 0.17, -4.35)
	var b := Basis(Vector3.UP, deg_to_rad(-100.0))
	var hull := S["hull"] as SurfaceTool
	var hull_l := S["hull_light"] as SurfaceTool
	var armor := S["armor"] as SurfaceTool
	var frame := S["frame"] as SurfaceTool
	var cyan := S["trim_cyan"] as SurfaceTool
	var amber := S["trim_amber"] as SurfaceTool
	var screen := S["screen_cyan"] as SurfaceTool
	var screen_a := S["screen_amber"] as SurfaceTool
	var holo := S["holo"] as SurfaceTool
	var holo_soft := S["holo_soft"] as SurfaceTool

	_boxb(armor, pos, b, Vector3(0.0, 0.08, 0.0), Vector3(2.9, 0.16, 1.3), Basis.IDENTITY, 0.05)
	_boxb(hull, pos, b, Vector3(0.0, 0.40, 0.05), Vector3(2.6, 0.50, 1.05), Basis.IDENTITY, 0.10)
	_boxb(hull_l, pos, b, Vector3(0.0, 0.74, -0.10), Vector3(2.8, 0.14, 1.25), Basis(Vector3.RIGHT, deg_to_rad(-12.0)), 0.05)
	_boxb(amber, pos, b, Vector3(0.0, 0.70, -0.68), Vector3(2.2, 0.035, 0.035), Basis.IDENTITY, 0.0)
	_boxb(cyan, pos, b, Vector3(0.0, 0.19, -0.56), Vector3(2.1, 0.045, 0.05), Basis.IDENTITY, 0.0)
	# Große schräge Kartenanzeige.
	var map_tilt := Basis(Vector3.RIGHT, deg_to_rad(-26.0))
	_boxb(armor, pos, b, Vector3(0.0, 1.22, 0.18), Vector3(2.46, 0.90, 0.12), map_tilt, 0.05)
	_boxb(screen, pos, b, Vector3(0.0, 1.22, 0.105), Vector3(2.22, 0.70, 0.03), map_tilt, 0.0)
	# Karteninhalt: Hoth-Scheibe, Kontinente, Missionsweg, Ziele.
	var mp := Basis(Vector3.RIGHT, deg_to_rad(-26.0))
	_cyl(frame, pos + b * Vector3(-0.62, 0.0, 0.0) + b * Vector3(0.0, 1.22, 0.08), 0.33, 0.33, 0.02, 12, b * mp * Basis(Vector3.RIGHT, deg_to_rad(90.0)))
	_cyl(screen, pos + b * Vector3(-0.62, 0.0, 0.0) + b * Vector3(0.0, 1.22, 0.06), 0.27, 0.27, 0.02, 12, b * mp * Basis(Vector3.RIGHT, deg_to_rad(90.0)))
	for i in 4:
		var px := -0.20 + float(i) * 0.36
		var py := 0.16 * sin(float(i) * 1.7)
		_boxb(amber, pos, b, Vector3(px, 1.22 + py, 0.14), Vector3(0.20, 0.035, 0.035), Basis.IDENTITY, 0.0)
		_boxb(holo_soft, pos, b, Vector3(px + 0.10, 1.22 + py + 0.11, 0.14), Vector3(0.12, 0.11, 0.02), Basis.IDENTITY, 0.0)
	for i in 3:
		_boxb(cyan, pos, b, Vector3(0.55, 1.32 - float(i) * 0.09, 0.14), Vector3(0.52 - float(i) * 0.10, 0.035, 0.03), Basis.IDENTITY, 0.0)
	_boxb(screen_a, pos, b, Vector3(0.72, 1.02, 0.14), Vector3(0.26, 0.06, 0.03), Basis.IDENTITY, 0.0)
	# Rahmenbogen mit Holo-Emitter.
	for side: float in [-1.0, 1.0]:
		_boxb(hull_l, pos, b, Vector3(1.42 * side, 1.40, 0.52), Vector3(0.24, 2.3, 0.42), Basis.IDENTITY, 0.06)
		_boxb(frame, pos, b, Vector3(1.42 * side, 1.40, 0.30), Vector3(0.10, 2.05, 0.11), Basis.IDENTITY, 0.03)
		_boxb(amber, pos, b, Vector3(1.33 * side, 2.30, 0.28), Vector3(0.09, 0.09, 0.08), Basis.IDENTITY, 0.0)
	_boxb(hull_l, pos, b, Vector3(0.0, 2.56, 0.52), Vector3(3.05, 0.26, 0.5), Basis.IDENTITY, 0.07)
	_boxb(frame, pos, b, Vector3(0.0, 2.43, 0.30), Vector3(2.5, 0.10, 0.18), Basis.IDENTITY, 0.03)
	for side: float in [-1.0, 1.0]:
		_boxb(cyan, pos, b, Vector3(0.62 * side, 2.38, 0.20), Vector3(0.22, 0.05, 0.1), Basis.IDENTITY, 0.0)
	# Schwebende Holo-Karte zwischen Tisch und Bogen.
	_boxb(holo_soft, pos, b, Vector3(0.0, 1.72, 0.10), Vector3(1.9, 0.05, 0.95), Basis.IDENTITY, 0.02)
	for i in 3:
		_boxb(holo, pos, b, Vector3(-0.5 + float(i) * 0.5, 1.82 + 0.05 * float(i % 2), 0.10), Vector3(0.34, 0.08, 0.44), Basis(Vector3.UP, deg_to_rad(float(i) * 14.0)), 0.03)
	for side: float in [-1.0, 1.0]:
		_boxb(hull, pos, b, Vector3(1.05 * side, 0.55, -0.45), Vector3(0.34, 0.5, 0.5), Basis.IDENTITY, 0.06)


## Einheitenstation: sechseckiges Podest, vier Sockel (Modelle setzt HQHangar), Holo-Wand.
func _add_units_station(S: Dictionary) -> void:
	var center := Vector3(8.45, 0.17, -3.45)
	var hull := S["hull"] as SurfaceTool
	var hull_l := S["hull_light"] as SurfaceTool
	var armor := S["armor"] as SurfaceTool
	var frame := S["frame"] as SurfaceTool
	var cyan := S["trim_cyan"] as SurfaceTool
	var amber := S["trim_amber"] as SurfaceTool
	var screen := S["screen_cyan"] as SurfaceTool
	var hex_b := Basis(Vector3.UP, deg_to_rad(30.0))
	_cyl(hull, Vector3(center.x, 0.22, center.z), 3.05, 3.32, 0.26, 6, hex_b)
	_cyl(S["floor_alt"] as SurfaceTool, Vector3(center.x, 0.375, center.z), 2.86, 2.94, 0.05, 6, hex_b)
	_torus(frame, Vector3(center.x, 0.365, center.z), 3.05, 3.22, 36, 4)
	_torus(cyan, Vector3(center.x, 0.415, center.z), 2.80, 2.88, 36, 4)
	var pedestals: Array[Vector3] = [
		Vector3(7.15, 0.61, -4.75), Vector3(8.00, 0.61, -3.90),
		Vector3(8.85, 0.61, -3.05), Vector3(9.70, 0.61, -2.20),
	]
	var yaws: Array[float] = [135.0, 135.0, 135.0, 135.0]
	_unit_pedestals.clear()
	_unit_pedestal_yaws.clear()
	var ring_mats := [cyan, amber, amber, amber]
	for i in 4:
		var p := pedestals[i]
		_unit_pedestals.append(p)
		_unit_pedestal_yaws.append(yaws[i])
		_cyl(armor, Vector3(p.x, 0.475, p.z), 0.56, 0.68, 0.16, 8)
		_cyl(hull_l, Vector3(p.x, 0.59, p.z), 0.48, 0.60, 0.10, 8)
		_torus(S["trim_cyan"] as SurfaceTool if i > 0 else cyan, Vector3(p.x, 0.60, p.z), 0.50, 0.58, 20, 4)
		# Sockel-Schild mit Personalnummer.
		var inward := (Vector3(center.x - 1.0, 0.0, center.z) - Vector3(p.x, 0.0, p.z)).normalized()
		var fb := Basis(Vector3.UP, atan2(-inward.x, -inward.z))
		_boxb(frame, p, fb, Vector3(0.0, 0.18, -0.60), Vector3(0.36, 0.16, 0.06), Basis.IDENTITY, 0.02)
		_boxb(cyan if i == 0 else amber, p, fb, Vector3(0.0, 0.18, -0.64), Vector3(0.24, 0.06, 0.03), Basis.IDENTITY, 0.0)
	# Holo-Datenwand an der Seitenwand hinter dem Podest.
	_box(armor, Vector3(11.0, 2.35, -3.45), Vector3(0.34, 2.7, 5.6), Basis.IDENTITY, 0.08)
	_box(hull_l, Vector3(10.82, 3.76, -3.45), Vector3(0.46, 0.28, 5.9), Basis.IDENTITY, 0.06)
	for i in 3:
		var pz := -2.0 - float(i) * 1.45
		_box(frame, Vector3(10.79, 2.42, pz), Vector3(0.10, 1.28, 1.18), Basis.IDENTITY, 0.04)
		_box(screen if i != 1 else S["screen_amber"] as SurfaceTool, Vector3(10.735, 2.42, pz), Vector3(0.03, 1.08, 0.98), Basis.IDENTITY, 0.0)
		_box(amber if i == 1 else cyan, Vector3(10.71, 2.74, pz - 0.18), Vector3(0.02, 0.06, 0.44), Basis.IDENTITY, 0.0)
		_box(cyan, Vector3(10.71, 2.36, pz + 0.10), Vector3(0.02, 0.05, 0.62), Basis.IDENTITY, 0.0)
	for side: float in [-1.0, 1.0]:
		_box(hull_l, Vector3(10.82, 1.85, -3.45 + 2.95 * side), Vector3(0.50, 2.6, 0.34), Basis.IDENTITY, 0.06)
		_box(amber, Vector3(10.54, 2.95, -3.45 + 2.95 * side), Vector3(0.06, 0.10, 0.20), Basis.IDENTITY, 0.0)
	# Pfosten an Podestkanten für MultiMesh.
	for i in 4:
		var ang := float(i) * TAU / 6.0 + 0.52
		_post_xf.append(Transform3D(Basis.IDENTITY, Vector3(center.x + cos(ang) * 2.55, 0.66, center.z + sin(ang) * 2.55)))


## Venator-Statuskonsole vor dem Fenster rechts mit holografischem Schiffsmodell.
func _add_ship_console(S: Dictionary) -> void:
	var pos := Vector3(4.45, 0.35, -8.55)
	var b := Basis(Vector3.UP, deg_to_rad(170.0))
	_add_console(S, pos, 170.0, "tactical", 3, 2)
	var hull := S["hull"] as SurfaceTool
	var hull_l := S["hull_light"] as SurfaceTool
	var frame := S["frame"] as SurfaceTool
	var amber := S["trim_amber"] as SurfaceTool
	var cyan := S["trim_cyan"] as SurfaceTool
	var holo := S["holo"] as SurfaceTool
	var holo_soft := S["holo_soft"] as SurfaceTool
	var holo_amber := S["holo_amber"] as SurfaceTool
	# Holo-Rahmen über dem Pult.
	for side: float in [-1.0, 1.0]:
		_boxb(hull_l, pos, b, Vector3(1.48 * side, 1.32, 0.40), Vector3(0.22, 1.9, 0.38), Basis.IDENTITY, 0.06)
		_boxb(amber, pos, b, Vector3(1.40 * side, 2.20, 0.28), Vector3(0.08, 0.08, 0.08), Basis.IDENTITY, 0.0)
	_boxb(hull_l, pos, b, Vector3(0.0, 2.30, 0.40), Vector3(3.15, 0.22, 0.42), Basis.IDENTITY, 0.07)
	_boxb(cyan, pos, b, Vector3(0.0, 2.17, 0.24), Vector3(2.2, 0.05, 0.10), Basis.IDENTITY, 0.0)
	# Holografisches Venator-Schema (Keil, Brückenturm, Triebwerke).
	var hy := 1.62
	_boxb(holo_soft, pos, b, Vector3(0.0, hy - 0.12, -0.05), Vector3(2.3, 0.03, 0.70), Basis.IDENTITY, 0.02)
	_boxb(holo, pos, b, Vector3(0.0, hy, -0.05), Vector3(1.50, 0.11, 0.42), Basis.IDENTITY, 0.05)
	_boxb(holo, pos, b, Vector3(0.0, hy, -0.50), Vector3(0.86, 0.08, 0.46), Basis(Vector3.UP, deg_to_rad(24.0)), 0.04)
	_boxb(holo, pos, b, Vector3(0.0, hy, -0.50), Vector3(0.86, 0.08, 0.46), Basis(Vector3.UP, deg_to_rad(-24.0)), 0.04)
	_boxb(holo_amber, pos, b, Vector3(0.0, hy + 0.15, 0.36), Vector3(0.42, 0.22, 0.26), Basis.IDENTITY, 0.04)
	_boxb(holo_amber, pos, b, Vector3(0.0, hy + 0.34, 0.42), Vector3(0.16, 0.22, 0.16), Basis.IDENTITY, 0.03)
	for i in 2:
		_boxb(cyan, pos, b, Vector3(-0.26 + float(i) * 0.52, hy, 0.78), Vector3(0.20, 0.09, 0.06), Basis.IDENTITY, 0.0)
	_boxb(holo_soft, pos, b, Vector3(0.0, hy + 0.10, 0.78), Vector3(0.86, 0.07, 0.06), Basis.IDENTITY, 0.0)
	for side: float in [-1.0, 1.0]:
		_boxb(holo, pos, b, Vector3(0.30 * side, hy + 0.02, 0.10), Vector3(0.10, 0.05, 0.88), Basis(Vector3.UP, deg_to_rad(5.0 * side)), 0.02)

# --- Kommandoplattform: Kommandositz und Holo-Strategietisch ----------------------

func _build_dais(S: Dictionary) -> void:
	_build_chair(S, Vector3(0.0, 0.49, 0.85), 0.0)
	_build_holo_table(S, Vector3(0.0, 0.49, -2.45))


## Kommandositz: Sockel, Sitz, hohe Rückenlehne mit Wangen, Armlehnen mit Bedienfeldern.
func _build_chair(S: Dictionary, pos: Vector3, yaw_deg: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw_deg))
	var hull := S["hull"] as SurfaceTool
	var hull_l := S["hull_light"] as SurfaceTool
	var armor := S["armor"] as SurfaceTool
	var frame := S["frame"] as SurfaceTool
	var cyan := S["trim_cyan"] as SurfaceTool
	var amber := S["trim_amber"] as SurfaceTool
	var red := S["trim_red"] as SurfaceTool
	var white := S["trim_white"] as SurfaceTool
	var screen := S["screen_cyan"] as SurfaceTool
	var seat := S["seat"] as SurfaceTool
	_cyl(armor, pos + b * Vector3(0.0, 0.10, 0.0), 0.62, 0.80, 0.20, 8, b)
	_cyl(frame, pos + b * Vector3(0.0, 0.25, 0.02), 0.34, 0.52, 0.22, 8, b)
	_cyl(hull, pos + b * Vector3(0.0, 0.42, 0.06), 0.36, 0.34, 0.18, 8, b)
	# Sitz und Polster.
	_boxb(hull_l, pos, b, Vector3(0.0, 0.60, 0.06), Vector3(0.98, 0.18, 0.88), Basis.IDENTITY, 0.09)
	_boxb(armor, pos, b, Vector3(0.0, 0.735, 0.03), Vector3(0.78, 0.13, 0.74), Basis.IDENTITY, 0.06)
	_boxb(hull_l, pos, b, Vector3(0.0, 0.58, -0.48), Vector3(0.66, 0.12, 0.22), Basis.IDENTITY, 0.04)
	# Gepolsterte Sitzfläche mit Nähten und Beckenstütze.
	_boxb(seat, pos, b, Vector3(0.0, 0.79, 0.04), Vector3(0.72, 0.06, 0.66), Basis.IDENTITY, 0.045)
	for sn in [-0.20, 0.0, 0.20]:
		_boxb(armor, pos, b, Vector3(sn, 0.815, 0.04), Vector3(0.035, 0.02, 0.60), Basis.IDENTITY, 0.0)
	_boxb(seat, pos, b, Vector3(0.0, 0.93, 0.36), Vector3(0.58, 0.26, 0.10), Basis.IDENTITY, 0.04)
	# Hohe Rückenlehne, leicht nach hinten geneigt.
	var back_tilt := Basis(Vector3.RIGHT, deg_to_rad(10.0))
	_boxb(hull, pos, b, Vector3(0.0, 1.28, 0.48), Vector3(0.86, 1.32, 0.26), back_tilt, 0.08)
	_boxb(armor, pos, b, Vector3(0.0, 1.34, 0.33), Vector3(0.64, 1.02, 0.10), back_tilt, 0.05)
	_boxb(hull_l, pos, b, Vector3(0.0, 2.04, 0.56), Vector3(0.54, 0.32, 0.26), back_tilt, 0.08)
	_boxb(amber, pos, b, Vector3(0.0, 1.86, 0.60), Vector3(0.40, 0.045, 0.05), back_tilt, 0.0)
	for side: float in [-1.0, 1.0]:
		_boxb(hull_l, pos, b, Vector3(0.50 * side, 1.34, 0.36), Vector3(0.18, 1.16, 0.46), back_tilt, 0.06)
		_boxb(cyan, pos, b, Vector3(0.50 * side, 1.70, 0.13), Vector3(0.05, 0.36, 0.04), back_tilt, 0.0)
		# Armlehnen mit Bedienfeldern.
		_boxb(hull_l, pos, b, Vector3(0.68 * side, 0.98, 0.02), Vector3(0.26, 0.14, 0.92), Basis.IDENTITY, 0.05)
		_boxb(frame, pos, b, Vector3(0.68 * side, 0.80, 0.32), Vector3(0.18, 0.42, 0.22), Basis.IDENTITY, 0.04)
		_boxb(armor, pos, b, Vector3(0.68 * side, 1.06, -0.10), Vector3(0.21, 0.035, 0.46), Basis.IDENTITY, 0.02)
		_boxb(screen, pos, b, Vector3(0.68 * side, 1.082, -0.18), Vector3(0.16, 0.018, 0.20), Basis.IDENTITY, 0.0)
		_boxb(amber, pos, b, Vector3(0.68 * side, 1.085, 0.06), Vector3(0.10, 0.02, 0.05), Basis.IDENTITY, 0.0)
		_boxb(cyan, pos, b, Vector3(0.68 * side, 1.085, 0.14), Vector3(0.10, 0.02, 0.05), Basis.IDENTITY, 0.0)
		# Gepolsterte Armauflage, Steuerknüppel und Tasten.
		_boxb(seat, pos, b, Vector3(0.68 * side, 1.062, 0.26), Vector3(0.22, 0.055, 0.36), Basis.IDENTITY, 0.035)
		_cyl(frame, pos + b * Vector3(0.68 * side, 1.12, -0.02), 0.028, 0.038, 0.20, 6, b * Basis(Vector3.RIGHT, deg_to_rad(-10.0)))
		_ico(red if side > 0.0 else cyan, pos + b * Vector3(0.68 * side, 1.235, -0.035), 0.045, 1)
		_boxb(armor, pos, b, Vector3(0.68 * side, 1.062, 0.47), Vector3(0.20, 0.05, 0.10), Basis.IDENTITY, 0.02)
		for kb in 3:
			_key_xf.append(Transform3D(b, pos + b * Vector3(0.62 * side + float(kb) * 0.05 - 0.05, 1.098, 0.14)))
		# Seitliche Strebe und Leuchtkante.
		_boxb(frame, pos, b, Vector3(0.62 * side, 0.62, 0.24), Vector3(0.10, 0.36, 0.14), Basis.IDENTITY, 0.03)
		_boxb(cyan, pos, b, Vector3(0.62 * side, 0.62, 0.165), Vector3(0.045, 0.24, 0.02), Basis.IDENTITY, 0.0)
		# Kopfstützen-Seitenwangen mit Polster.
		_boxb(seat, pos, b, Vector3(0.30 * side, 2.04, 0.42), Vector3(0.10, 0.30, 0.20), back_tilt, 0.035)
		_boxb(amber, pos, b, Vector3(0.30 * side, 2.20, 0.44), Vector3(0.06, 0.04, 0.12), back_tilt, 0.0)
		# Rückenlehnen-Seitenpolster.
		_boxb(seat, pos, b, Vector3(0.30 * side, 1.40, 0.27), Vector3(0.18, 0.66, 0.06), back_tilt, 0.03)
	# Sockel: Lüftungsschlitze, Bodenanker, Kranzring und Kabel.
	for i in 8:
		var ca := float(i) * TAU / 8.0 + TAU / 16.0
		var cd := Vector3(cos(ca), 0.0, sin(ca))
		_boxb(hull, pos, b, Vector3(cd.x * 0.70, 0.12, cd.z * 0.70), Vector3(0.22, 0.035, 0.10), Basis(Vector3.UP, PI * 0.5 - ca), 0.01)
		_boxb(hull_l, pos, b, Vector3(cd.x * 0.86, 0.035, cd.z * 0.86), Vector3(0.22, 0.06, 0.18), Basis(Vector3.UP, PI * 0.5 - ca), 0.02)
	_torus(armor, pos + b * Vector3(0.0, 0.19, 0.0), 0.72, 0.78, 24, 4, b)
	_torus(cyan, pos + b * Vector3(0.0, 0.14, 0.0), 0.80, 0.84, 24, 4, b)
	_cyl(frame, pos + b * Vector3(0.46, 0.30, 0.30), 0.045, 0.055, 0.44, 6, b)
	_torus(armor, pos + b * Vector3(0.46, 0.38, 0.30), 0.06, 0.085, 10, 4, b)
	# Rückwärtige Rückenlehnenstrebe und Statusleuchten.
	_boxb(frame, pos, b, Vector3(0.0, 1.30, 0.63), Vector3(0.20, 1.10, 0.10), back_tilt, 0.04)
	for i in 4:
		_boxb(amber if i < 2 else cyan, pos, b, Vector3(0.0, 0.62 + float(i) * 0.10, 0.675), Vector3(0.26 - float(i) * 0.03, 0.025, 0.025), Basis.IDENTITY, 0.0)
	# Fußstütze mit Riffelplatte.
	_boxb(armor, pos, b, Vector3(0.0, 0.34, -0.78), Vector3(0.58, 0.06, 0.30), Basis.IDENTITY, 0.03)
	for i in 3:
		_boxb(hull_l, pos, b, Vector3(-0.16 + float(i) * 0.16, 0.375, -0.78), Vector3(0.08, 0.02, 0.22), Basis.IDENTITY, 0.0)
	_boxb(cyan, pos, b, Vector3(0.0, 0.30, -0.64), Vector3(0.44, 0.025, 0.025), Basis.IDENTITY, 0.0)
	_boxb(frame, pos, b, Vector3(0.0, 0.26, -0.62), Vector3(0.62, 0.12, 0.34), Basis.IDENTITY, 0.04)
	# Antennen- und Sensormast an der Rückenlehne.
	_cyl(frame, pos + b * Vector3(-0.42, 2.10, 0.52), 0.022, 0.03, 0.75, 6, back_tilt)
	_ico(amber, pos + b * Vector3(-0.42, 2.47, 0.52), 0.045, 1)
	_cyl(hull_l, pos + b * Vector3(0.42, 2.06, 0.50), 0.035, 0.045, 0.40, 6, back_tilt)
	_boxb(white, pos, b, Vector3(0.42, 2.26, 0.50), Vector3(0.07, 0.05, 0.07), back_tilt, 0.015)


## Holo-Strategietisch: achteckiger Tisch, Ringleuchten, Projektor, animiertes Hologramm
## mit Planetensystem (Hoth, Wüsten-, Ozean- und Gasriesenplanet), Sternkarte, Mond
## und Republikanischem Flaggschiff.
func _build_holo_table(S: Dictionary, pos: Vector3) -> void:
	var hull := S["hull"] as SurfaceTool
	var hull_l := S["hull_light"] as SurfaceTool
	var armor := S["armor"] as SurfaceTool
	var frame := S["frame"] as SurfaceTool
	var cyan := S["trim_cyan"] as SurfaceTool
	var white := S["trim_white"] as SurfaceTool
	var amber := S["trim_amber"] as SurfaceTool
	var holo := S["holo"] as SurfaceTool
	var holo_soft := S["holo_soft"] as SurfaceTool
	var oct_b := Basis(Vector3.UP, deg_to_rad(22.5))
	# --- Sockel: dreistufiges Achteck mit Rippen, Lüftungen und Lichtkanten.
	_cyl(armor, pos + Vector3(0.0, 0.06, 0.0), 1.98, 2.12, 0.12, 8, oct_b)
	_cyl(frame, pos + Vector3(0.0, 0.135, 0.0), 1.88, 1.98, 0.045, 8, oct_b)
	_cyl(armor, pos + Vector3(0.0, 0.10, 0.0), 1.72, 1.95, 0.20, 8, oct_b)
	_cyl(hull, pos + Vector3(0.0, 0.42, 0.0), 1.28, 1.62, 0.46, 8, oct_b)
	_torus(frame, pos + Vector3(0.0, 0.22, 0.0), 1.78, 1.94, 32, 4)
	_torus(amber, pos + Vector3(0.0, 0.25, 0.0), 1.62, 1.67, 32, 4)
	_torus(cyan, pos + Vector3(0.0, 0.155, 0.0), 1.94, 2.00, 36, 4)
	for i in 8:
		var ang := float(i) * TAU / 8.0
		var rb := Basis(Vector3.UP, PI * 0.5 - ang)
		# Stützrippe mit Lüftungsschlitzen, Statusleuchte und kleiner Randkonsole.
		_boxb(armor, pos, rb, Vector3(0.0, 0.34, 1.60), Vector3(0.22, 0.42, 0.24), Basis.IDENTITY, 0.045)
		_boxb(hull_l, pos, rb, Vector3(0.0, 0.22, 1.72), Vector3(0.15, 0.18, 0.20), Basis.IDENTITY, 0.03)
		for k in 3:
			_boxb(hull, pos, rb, Vector3(0.0, 0.27 + float(k) * 0.055, 1.855), Vector3(0.24, 0.026, 0.035), Basis.IDENTITY, 0.0)
		_boxb(cyan if i % 2 == 0 else amber, pos, rb, Vector3(0.0, 0.50, 1.76), Vector3(0.10, 0.035, 0.04), Basis.IDENTITY, 0.0)
		_boxb(frame, pos, rb, Vector3(0.36, 0.32, 1.60), Vector3(0.22, 0.15, 0.12), Basis(Vector3.RIGHT, deg_to_rad(-22.0)), 0.03)
		_boxb(cyan if i % 2 == 1 else amber, pos, rb, Vector3(0.36, 0.385, 1.58), Vector3(0.13, 0.02, 0.06), Basis(Vector3.RIGHT, deg_to_rad(-22.0)), 0.0)
	# Kabel- und Kühlkanäle vom Sockel zum Boden.
	for i in 8:
		var a_k := float(i) * TAU / 8.0 + 0.3927
		_cyl(frame, pos + Vector3(cos(a_k) * 1.42, 0.43, sin(a_k) * 1.42), 0.06, 0.085, 0.56, 6)
		_torus(armor, pos + Vector3(cos(a_k) * 1.42, 0.19, sin(a_k) * 1.42), 0.075, 0.105, 10, 4)
	# --- Mittelsäule und Tischplatte (achteckig, leicht konisch).
	_cyl(armor, pos + Vector3(0.0, 0.78, 0.0), 0.60, 0.72, 0.30, 8, oct_b)
	_torus(cyan, pos + Vector3(0.0, 0.80, 0.0), 0.62, 0.70, 24, 4)
	for i in 8:
		var ang_s := float(i) * TAU / 8.0 + 0.3927
		_boxb(frame, pos, Basis(Vector3.UP, PI * 0.5 - ang_s), Vector3(0.0, 0.80, 0.70), Vector3(0.10, 0.24, 0.10), Basis.IDENTITY, 0.025)
	_cyl(hull_l, pos + Vector3(0.0, 1.02, 0.0), 1.92, 1.58, 0.18, 8, oct_b)
	_cyl(armor, pos + Vector3(0.0, 1.13, 0.0), 1.70, 1.80, 0.06, 8, oct_b)
	_torus(cyan, pos + Vector3(0.0, 1.165, 0.0), 1.58, 1.72, 40, 4)
	_torus(amber, pos + Vector3(0.0, 1.175, 0.0), 0.92, 0.99, 32, 4)
	# Acht Tischsegmente: Platten, Bedienfelder, Leuchten, Griffe und Tasten (MultiMesh).
	for i in 8:
		var ang_t := float(i) * TAU / 8.0
		var tb := Basis(Vector3.UP, PI * 0.5 - ang_t)
		_boxb(hull, pos, tb, Vector3(0.0, 1.135, 1.38), Vector3(0.64, 0.035, 0.40), Basis.IDENTITY, 0.025)
		_boxb(armor, pos, tb, Vector3(0.0, 1.13, 1.68), Vector3(0.66, 0.05, 0.22), Basis.IDENTITY, 0.025)
		_boxb(frame, pos, tb, Vector3(0.0, 1.165, 1.66), Vector3(0.52, 0.028, 0.15), Basis.IDENTITY, 0.015)
		_boxb(cyan if i % 2 == 0 else amber, pos, tb, Vector3(0.0, 1.188, 1.72), Vector3(0.26, 0.018, 0.05), Basis.IDENTITY, 0.0)
		for k in 3:
			_key_xf.append(Transform3D(tb, pos + tb * Vector3(-0.14 + float(k) * 0.14, 1.188, 1.60)))
		_boxb(cyan if i % 2 == 0 else white, pos, tb, Vector3(0.0, 1.04, 1.84), Vector3(0.44, 0.045, 0.035), Basis.IDENTITY, 0.0)
		_boxb(frame, pos, tb, Vector3(0.0, 1.01, 1.90), Vector3(0.40, 0.045, 0.06), Basis.IDENTITY, 0.02)
	# --- Projektorkern: Linsen, Emitterkränze, Kühlrippen.
	_cyl(frame, pos + Vector3(0.0, 1.24, 0.0), 0.40, 0.56, 0.14, 12)
	_torus(frame, pos + Vector3(0.0, 1.30, 0.0), 0.42, 0.56, 28, 4)
	_cyl(armor, pos + Vector3(0.0, 1.305, 0.0), 0.46, 0.54, 0.05, 12)
	_torus(cyan, pos + Vector3(0.0, 1.335, 0.0), 0.34, 0.39, 24, 4)
	_cyl(white, pos + Vector3(0.0, 1.34, 0.0), 0.28, 0.30, 0.035, 14)
	_cyl(frame, pos + Vector3(0.0, 1.365, 0.0), 0.24, 0.27, 0.03, 14)
	_cyl(holo, pos + Vector3(0.0, 1.385, 0.0), 0.19, 0.21, 0.02, 14)
	for i in 8:
		var ang_p := float(i) * TAU / 8.0 + 0.2
		var dir_p := Vector3(cos(ang_p), 0.0, sin(ang_p))
		var pb := Basis(Vector3.UP, PI * 0.5 - ang_p)
		_boxb(hull_l, pos, pb, Vector3(0.0, 1.24, 0.60), Vector3(0.15, 0.11, 0.18), Basis.IDENTITY, 0.03)
		_ico(holo_soft, pos + dir_p * 0.68 + Vector3(0.0, 1.26, 0.0), 0.045, 1)
		_boxb(amber if i % 2 == 0 else cyan, pos, pb, Vector3(0.0, 1.30, 0.60), Vector3(0.07, 0.02, 0.08), Basis.IDENTITY, 0.0)
		_boxb(frame, pos, pb, Vector3(0.0, 1.185, 0.50), Vector3(0.045, 0.15, 0.14), Basis.IDENTITY, 0.015)
		_cyl(frame, pos + dir_p * 0.74 + Vector3(0.0, 1.20, 0.0), 0.028, 0.032, 0.10, 6)

	# --- Animiertes Hologramm (eigener Knoten für Rotation) mit Planetensystem.
	_holo_spin = Node3D.new()
	_holo_spin.name = "TacticalHologram"
	_holo_spin.position = pos + Vector3(0.0, 1.88, 0.0)
	add_child(_holo_spin)
	_holo_planets.clear()
	_holo_orbits.clear()
	_holo_planet_count = 0
	# Sternkarten-Ringe, Skalenstriche und Orbitbahnen (ein Mesh).
	var map_st := HothGeometry.begin()
	_torus(map_st, Vector3(0.0, -0.38, 0.0), 0.52, 0.545, 32, 3)
	_torus(map_st, Vector3(0.0, -0.36, 0.0), 0.76, 0.79, 36, 3)
	_torus(map_st, Vector3(0.0, -0.36, 0.0), 1.08, 1.11, 40, 3)
	for i in 20:
		var a_m := float(i) * TAU / 20.0
		_box(map_st, Vector3(cos(a_m) * 1.16, -0.35, sin(a_m) * 1.16), Vector3(0.022, 0.015, 0.10 if i % 2 == 0 else 0.055), Basis(Vector3.UP, -a_m), 0.0)
	_torus(map_st, Vector3.ZERO, 0.70, 0.73, 38, 3, Basis(Vector3.RIGHT, deg_to_rad(68.0)))
	_torus(map_st, Vector3.ZERO, 0.44, 0.46, 32, 3, Basis(Vector3.RIGHT, deg_to_rad(82.0)) * Basis(Vector3.BACK, deg_to_rad(22.0)))
	_torus(map_st, Vector3.ZERO, 0.86, 0.885, 42, 3, Basis(Vector3.RIGHT, deg_to_rad(104.0)) * Basis(Vector3.BACK, deg_to_rad(-28.0)))
	_torus(map_st, Vector3.ZERO, 0.50, 0.52, 30, 3, Basis(Vector3.BACK, deg_to_rad(90.0)) * Basis(Vector3.RIGHT, deg_to_rad(12.0)))
	var map_mi := MeshInstance3D.new()
	map_mi.name = "HoloStarMap"
	map_mi.mesh = HothGeometry.commit(map_st, _mat_holo)
	map_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_holo_spin.add_child(map_mi)

	# Zentraler Planet Hoth (Glow-Shell, Zielring, Mond).
	var hoth_node := Node3D.new()
	hoth_node.name = "HoloPlanetHoth"
	_holo_spin.add_child(hoth_node)
	var hoth_sphere := MeshInstance3D.new()
	hoth_sphere.name = "HoloHothSphere"
	hoth_sphere.mesh = HothGeometry.build_icosphere_mesh(0.36, 2, _mat_holo_hoth)
	hoth_sphere.material_override = _mat_holo_hoth
	hoth_sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hoth_node.add_child(hoth_sphere)
	var hoth_glow := MeshInstance3D.new()
	hoth_glow.name = "HoloHothGlow"
	hoth_glow.mesh = HothGeometry.build_icosphere_mesh(0.435, 1, _mat_holo_soft)
	hoth_glow.material_override = _mat_holo_soft
	hoth_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hoth_node.add_child(hoth_glow)
	var hoth_det_st := HothGeometry.begin()
	_torus(hoth_det_st, Vector3.ZERO, 0.47, 0.495, 30, 3, Basis(Vector3.RIGHT, deg_to_rad(72.0)) * Basis(Vector3.BACK, deg_to_rad(18.0)))
	_box(hoth_det_st, Vector3(0.0, 0.47, 0.0), Vector3(0.075, 0.075, 0.075), Basis(Vector3.BACK, deg_to_rad(45.0)), 0.02)
	_box(hoth_det_st, Vector3(0.14, 0.44, -0.06), Vector3(0.035, 0.08, 0.035), Basis.IDENTITY, 0.0)
	var hoth_det := MeshInstance3D.new()
	hoth_det.name = "HoloHothMarker"
	hoth_det.mesh = HothGeometry.commit(hoth_det_st, _mat_holo_amber)
	hoth_det.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hoth_node.add_child(hoth_det)
	_holo_planets.append({"node": hoth_node, "base": Vector3.ZERO, "phase": 0.0, "bob": 0.012, "spin": 0.10})
	_holo_planet_count += 1
	var moon_pivot := Node3D.new()
	moon_pivot.name = "HoloMoonOrbit"
	hoth_node.add_child(moon_pivot)
	var moon := MeshInstance3D.new()
	moon.name = "HoloMoon"
	moon.mesh = HothGeometry.build_icosphere_mesh(0.065, 1, _mat_holo)
	moon.material_override = _mat_holo
	moon.position = Vector3(0.56, 0.10, 0.14)
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon_pivot.add_child(moon)
	_holo_orbits.append({"node": moon_pivot, "speed": 0.55, "offset": 0.4})

	# Weitere Planeten auf eigenen Orbitbahnen: Wüstenplanet, Ozeanplanet, Gasriese.
	var planet_defs := [
		{"name": "HoloPlanetDesert", "mat": _mat_holo_desert, "radius": 0.17, "orbit": 0.66, "speed": 0.24, "offset": 0.35, "height": 0.09, "shell": 0.205},
		{"name": "HoloPlanetVerdant", "mat": _mat_holo_verdant, "radius": 0.14, "orbit": 0.58, "speed": -0.31, "offset": 2.25, "height": -0.12, "shell": 0.172},
		{"name": "HoloPlanetGas", "mat": _mat_holo_gas, "radius": 0.105, "orbit": 1.02, "speed": 0.17, "offset": 4.1, "height": 0.26, "shell": 0.13},
	]
	for def in planet_defs:
		var orbit := Node3D.new()
		orbit.name = str(def["name"]) + "Orbit"
		_holo_spin.add_child(orbit)
		_holo_orbits.append({"node": orbit, "speed": float(def["speed"]), "offset": float(def["offset"])})
		var pnode := Node3D.new()
		pnode.name = str(def["name"])
		pnode.position = Vector3(float(def["orbit"]), float(def["height"]), 0.0)
		orbit.add_child(pnode)
		var sphere := MeshInstance3D.new()
		sphere.name = str(def["name"]) + "Sphere"
		sphere.mesh = HothGeometry.build_icosphere_mesh(float(def["radius"]), 1, def["mat"] as Material)
		sphere.material_override = def["mat"] as Material
		sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pnode.add_child(sphere)
		var glow := MeshInstance3D.new()
		glow.name = str(def["name"]) + "Glow"
		glow.mesh = HothGeometry.build_icosphere_mesh(float(def["shell"]), 1, _mat_holo_soft)
		glow.material_override = _mat_holo_soft
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pnode.add_child(glow)
		var mst := HothGeometry.begin()
		var rr := float(def["radius"])
		_box(mst, Vector3(0.0, rr + 0.13, 0.0), Vector3(0.05, 0.05, 0.05), Basis(Vector3.BACK, deg_to_rad(45.0)), 0.012)
		_box(mst, Vector3(0.0, rr + 0.07, 0.0), Vector3(0.016, 0.08, 0.016), Basis.IDENTITY, 0.0)
		var marker := MeshInstance3D.new()
		marker.name = str(def["name"]) + "Marker"
		marker.mesh = HothGeometry.commit(mst, _mat_holo_amber)
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pnode.add_child(marker)
		_holo_planets.append({"node": pnode, "base": pnode.position, "phase": float(def["orbit"]) * 3.0, "bob": 0.02, "spin": 0.0})
		_holo_planet_count += 1

	# Republikanisches Flaggschiff (Mini-Venator) als Holo-Silhouette.
	var flag_node := Node3D.new()
	flag_node.name = "HoloFlagship"
	flag_node.position = Vector3(-0.18, 0.44, 0.34)
	flag_node.rotation = Vector3(0.1, deg_to_rad(28.0), deg_to_rad(-6.0))
	flag_node.scale = Vector3.ONE * 1.15
	_holo_spin.add_child(flag_node)
	var flag_st := HothGeometry.begin()
	_box(flag_st, Vector3.ZERO, Vector3(0.46, 0.05, 0.20), Basis.IDENTITY, 0.02)
	_box(flag_st, Vector3(-0.10, 0.0, -0.17), Vector3(0.18, 0.04, 0.20), Basis(Vector3.UP, deg_to_rad(-16.0)), 0.015)
	_box(flag_st, Vector3(0.10, 0.0, -0.17), Vector3(0.18, 0.04, 0.20), Basis(Vector3.UP, deg_to_rad(16.0)), 0.015)
	_box(flag_st, Vector3(0.0, 0.07, 0.055), Vector3(0.10, 0.07, 0.065), Basis.IDENTITY, 0.015)
	_box(flag_st, Vector3(0.0, 0.125, 0.065), Vector3(0.05, 0.05, 0.05), Basis.IDENTITY, 0.012)
	var flag_mi := MeshInstance3D.new()
	flag_mi.name = "HoloFlagshipHull"
	flag_mi.mesh = HothGeometry.commit(flag_st, _mat_holo)
	flag_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flag_node.add_child(flag_mi)
	var flag_eng_st := HothGeometry.begin()
	for ex in [-0.12, 0.12]:
		_box(flag_eng_st, Vector3(float(ex), 0.0, 0.115), Vector3(0.07, 0.035, 0.03), Basis.IDENTITY, 0.0)
	var flag_eng := MeshInstance3D.new()
	flag_eng.name = "HoloFlagshipEngines"
	flag_eng.mesh = HothGeometry.commit(flag_eng_st, _mat_holo_amber)
	flag_eng.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flag_node.add_child(flag_eng)

	# Freie Flugkörper- und Zielmarker um das Planetensystem.
	var mark_st := HothGeometry.begin()
	for i in 5:
		var ma := float(i) * TAU / 5.0 + 0.7
		var mp := Vector3(cos(ma) * 0.82, 0.16 * sin(ma * 2.0 + 0.6), sin(ma) * 0.82)
		_box(mark_st, mp, Vector3(0.09, 0.035, 0.035), Basis(Vector3.UP, -ma + 0.4), 0.012)
		_box(mark_st, mp + Vector3(cos(ma) * 0.07, 0.0, sin(ma) * 0.07), Vector3(0.05, 0.05, 0.05), Basis(Vector3.BACK, deg_to_rad(45.0)), 0.012)
	for i in 4:
		var ca := float(i) * TAU / 4.0 + 0.5
		_box(mark_st, Vector3(cos(ca) * 1.10, 0.42 * cos(ca * 2.0) + 0.22, sin(ca) * 1.10), Vector3(0.14, 0.025, 0.06), Basis(Vector3.UP, -ca), 0.01)
	var mark_mi := MeshInstance3D.new()
	mark_mi.name = "HoloMarkers"
	mark_mi.mesh = HothGeometry.commit(mark_st, _mat_holo_amber)
	mark_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_holo_spin.add_child(mark_mi)

	# Dezenter Projektionskegel (transparentes Mesh), damit die Planeten klar bleiben.
	var beam_st := HothGeometry.begin()
	_cyl(beam_st, pos + Vector3(0.0, 1.79, 0.0), 0.84, 0.22, 0.86, 20, Basis.IDENTITY)
	var beam := _emit(beam_st, _mat_holo_soft, "HoloBeam")
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_multimeshes() -> void:
	# 1) Decken-Querrippen.
	_rib_xf.clear()
	for i in 9:
		var z := -8.55 + float(i) * 2.08
		_rib_xf.append(Transform3D(Basis.IDENTITY, Vector3(0.0, 6.18, z)))
	_create_multimesh("CeilingRibs", _rib_xf, Vector3(19.4, 0.58, 0.52), _mat_frame)
	# 2) Konsolentasten aus allen Pulten.
	_create_multimesh("ConsoleKeys", _key_xf, Vector3(0.078, 0.028, 0.056), _mat_trim_cyan)
	# 3) Geländer- und Podestpfosten.
	for side: float in [-1.0, 1.0]:
		for i in 6:
			_post_xf.append(Transform3D(Basis.IDENTITY, Vector3(6.42 * side, 0.70 + 0.0, -6.8 + float(i) * 2.24)))
	for side: float in [-1.0, 1.0]:
		for z in [-3.9, -2.6, -1.3, 0.0, 1.3, 2.6, 3.9]:
			_post_xf.append(Transform3D(Basis.IDENTITY, Vector3(1.95 * side, 1.02, z + 2.0)))
	_create_multimesh("RailPosts", _post_xf, Vector3(0.09, 0.86, 0.09), _mat_hull_light)
	# Balken zwischen den Pfosten.
	var rails := HothGeometry.begin()
	for side: float in [-1.0, 1.0]:
		_box(rails, Vector3(1.95 * side, 1.43, 5.6), Vector3(0.06, 0.06, 7.5), Basis.IDENTITY, 0.015)
		_box(rails, Vector3(1.95 * side, 1.28, 5.6), Vector3(0.05, 0.05, 7.5), Basis.IDENTITY, 0.015)
		# Republikanische Führungslinien zum Kommandositz.
		_box(rails, Vector3(1.2 * side, 0.035, 5.8), Vector3(0.07, 0.02, 7.0), Basis.IDENTITY, 0.0)
	_emit(rails, _mat_frame, "WalkwayRails")


func _create_multimesh(node_name: String, xforms: Array[Transform3D], box_size: Vector3, mat: Material) -> void:
	var st := HothGeometry.begin()
	HothGeometry.add_chamfer_box_basis(st, Vector3.ZERO, box_size, Color.WHITE, Basis.IDENTITY, minf(box_size.x, minf(box_size.y, box_size.z)) * 0.12)
	var mesh := HothGeometry.commit(st, mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_multimesh_count += 1

# --- Besatzung: republikanische Offiziere, Techniker, Klonkrieger ------------------

func _build_crew() -> void:
	_crew_triangles = 0
	# Steuerung / Kommandositz (Offiziere mit Datenpad).
	_add_crew(Vector3(-1.75, 0.49, -0.15), 10.0, "officer", 0.3, "datapad")
	_add_crew(Vector3(-0.95, 0.49, -4.05), 160.0, "officer_f", 1.2, "datapad")
	# Fensterkonsolen.
	_add_crew(Vector3(-6.70, 0.35, -7.78), 4.0, "nav_officer", 2.1, "console")
	_add_crew(Vector3(-2.90, 0.35, -7.82), 0.0, "officer", 0.8, "console")
	_add_crew(Vector3(1.20, 0.35, -7.82), -5.0, "pilot", 1.9, "console")
	# Briefing- und Einheitenstation.
	_add_crew(Vector3(-7.25, 0.17, -3.55), 52.0, "officer", 2.8, "datapad")
	_add_crew(Vector3(9.75, 0.17, -0.65), -150.0, "clone501", 0.5, "guard")
	_add_crew(Vector3(7.10, 0.17, -5.35), -128.0, "clone212", 1.6, "guard")
	# Kommunikation, Technik, Archiv.
	_add_crew(Vector3(-7.68, 0.17, 0.05), 92.0, "tech", 2.4, "console")
	_add_crew(Vector3(-7.66, 0.17, 3.20), 104.0, "tech", 0.9, "console")
	_add_crew(Vector3(7.62, 0.17, 3.20), -100.0, "comm_officer", 1.4, "console")
	# Venator-Konsole.
	_add_crew(Vector3(4.45, 0.35, -7.55), 6.0, "officer", 3.1, "console")
	# Brückensicherung an den Turboliften (Klonkrieger mit Blaster).
	_add_crew(Vector3(-2.95, 0.02, 8.95), 188.0, "clone501", 2.0, "guard")
	_add_crew(Vector3(2.95, 0.02, 8.95), 172.0, "clone212", 0.2, "guard")


## Facettiertes Low-Poly-Glied (Kegelstumpf mit 6 Seiten) zwischen zwei Punkten.
func _crew_segment(st: SurfaceTool, a: Vector3, b: Vector3, r_a: float, r_b: float, sides: int = 6) -> void:
	var d := b - a
	var length := d.length()
	if length < 0.001:
		return
	var dir := d / length
	var axis := Vector3.UP.cross(dir)
	var basis: Basis
	if axis.length() < 0.0001:
		basis = Basis.IDENTITY if dir.y > 0.0 else Basis(Vector3.RIGHT, PI)
	else:
		basis = Basis(axis.normalized(), Vector3.UP.angle_to(dir))
	_cyl(st, (a + b) * 0.5, r_b, r_a, length, sides, basis)


## Baut eine deutlich detaillierte Low-Poly-Figur aus facettierten Bauteilen:
## Gliedmaßen als 6-Seiter, mehrschichtige Rüstung, Falten, Gürtel, Taschen, Stiefel,
## Gesichter mit Brauen/Nase/Kinn, rollenspezifische Helme/Kappen, Frisuren, Headsets,
## Datenpads, Werkzeug und Blaster. Der Oberkörper schwenkt leicht, der Kopf sieht
## sich um (dekorative Idle-Animation, Entry in _crew). Pose: "console", "datapad", "guard".
func _add_crew(pos: Vector3, yaw_deg: float, role: String, phase: float, pose: String = "console") -> void:
	var root := Node3D.new()
	root.name = "Crew_%s_%d" % [role, _crew.size()]
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	root.scale = Vector3.ONE * 0.96
	add_child(root)
	var idx := _crew.size()
	var is_clone := role == "clone501" or role == "clone212"
	var is_pilot := role == "pilot"
	var is_tech := role == "tech" or is_pilot
	var is_female := role == "officer_f" or role == "comm_officer"
	var is_officer := not is_clone and not is_tech
	var accent_col := 0
	if role == "clone501":
		accent_col = 1
	elif role == "clone212":
		accent_col = 2
	elif is_tech:
		accent_col = 3
	var use_dark_skin := role == "nav_officer" or (role == "tech" and idx % 2 == 1) or (role == "officer" and idx % 3 == 0)
	var use_brown_hair := is_female or (is_officer and idx % 2 == 0)
	var skin_mat := _mat_skin_dark if use_dark_skin else _mat_skin
	var hair_mat := _mat_hair_brown if use_brown_hair else _mat_dark
	var stripe_tool: SurfaceTool

	# Beine und Stiefel (statisch).
	var leg_st := HothGeometry.begin()  # Uniform / Technik / Bodyglove
	var boot_st := HothGeometry.begin() # Stiefel / Handschuhe / Knieschoner
	var leg_a := HothGeometry.begin()   # Beinrüstung (Klon)
	var leg_c := HothGeometry.begin()   # Hosenstreifen / Einheitsfarbe
	var leg_x := 0.112 if is_female else 0.118
	for sx in [-1.0, 1.0]:
		var x: float = leg_x * float(sx)
		if is_clone:
			# Bodyglove-Bein und Kniegelenk.
			_crew_segment(leg_st, Vector3(x, 0.93, 0.0), Vector3(x * 0.97, 0.52, 0.0), 0.105, 0.088, 6)
			_crew_segment(leg_st, Vector3(x * 0.97, 0.52, 0.0), Vector3(x * 0.99, 0.18, 0.0), 0.086, 0.072, 6)
			_ico(leg_st, Vector3(x * 0.97, 0.52, -0.005), 0.085, 1)
			# Oberschenkelpanzer vorn/außen mit Einheitsstreifen.
			_box(leg_a, Vector3(x + 0.012 * sx, 0.73, -0.045), Vector3(0.165, 0.34, 0.15), Basis(Vector3.UP, deg_to_rad(-6.0 * sx)), 0.045)
			_box(leg_a, Vector3(x + 0.092 * sx, 0.74, 0.005), Vector3(0.06, 0.26, 0.17), Basis.IDENTITY, 0.025)
			_box(leg_c, Vector3(x + 0.122 * sx, 0.77, -0.005), Vector3(0.022, 0.15, 0.10), Basis.IDENTITY, 0.008)
			# Knieschoner mit Platte und Kappe.
			_box(leg_a, Vector3(x * 0.97, 0.52, -0.062), Vector3(0.17, 0.155, 0.135), Basis(Vector3.RIGHT, deg_to_rad(-8.0)), 0.045)
			_box(leg_a, Vector3(x * 0.97, 0.545, -0.105), Vector3(0.115, 0.08, 0.075), Basis.IDENTITY, 0.03)
			# Schienbeinpanzer mit Längsrippe.
			_box(leg_a, Vector3(x * 0.99 + 0.01 * sx, 0.34, -0.032), Vector3(0.16, 0.35, 0.16), Basis.IDENTITY, 0.05)
			_box(leg_a, Vector3(x * 0.99, 0.37, -0.108), Vector3(0.06, 0.24, 0.05), Basis.IDENTITY, 0.02)
			_box(leg_a, Vector3(x * 0.99 + 0.092 * sx, 0.35, 0.0), Vector3(0.05, 0.22, 0.12), Basis.IDENTITY, 0.02)
			# Stiefel mit Sohle, Zehenkappe und Spannpanzer.
			_box(boot_st, Vector3(x * 0.99, 0.035, -0.05), Vector3(0.205, 0.07, 0.36), Basis.IDENTITY, 0.025)
			_box(boot_st, Vector3(x * 0.99, 0.08, -0.17), Vector3(0.19, 0.10, 0.16), Basis.IDENTITY, 0.04)
			_box(leg_a, Vector3(x * 0.99, 0.115, -0.095), Vector3(0.175, 0.115, 0.22), Basis.IDENTITY, 0.04)
			_box(boot_st, Vector3(x * 0.99, 0.035, 0.10), Vector3(0.19, 0.07, 0.10), Basis.IDENTITY, 0.025)
		else:
			# Hose (Offizier/Techniker): Oberschenkel und Wade als 6-Seiter.
			var r_top := 0.102 if is_female else 0.108
			var r_knee := 0.080 if is_female else 0.086
			_crew_segment(leg_st, Vector3(x, 0.94, 0.0), Vector3(x * 0.96, 0.54, 0.0), r_top, r_knee, 6)
			_crew_segment(leg_st, Vector3(x * 0.96, 0.54, 0.0), Vector3(x * 0.97, 0.36, 0.0), r_knee, 0.068 if is_female else 0.074, 6)
			# Faltenwurf am Oberschenkel.
			_box(leg_st, Vector3(x * 0.98, 0.60, -0.07), Vector3(0.125, 0.11, 0.045), Basis(Vector3.BACK, deg_to_rad(-10.0 * sx)), 0.025)
			if is_officer:
				# Seitenschärpe der Offiziershose.
				_box(leg_c, Vector3(x * 0.97 + 0.086 * sx, 0.72, 0.0), Vector3(0.024, 0.42, 0.055), Basis.IDENTITY, 0.008)
				_box(leg_c, Vector3(x * 0.97 + 0.072 * sx, 0.44, 0.0), Vector3(0.022, 0.14, 0.045), Basis.IDENTITY, 0.008)
			if is_tech:
				# Knieschoner und Verstärkung.
				_box(boot_st, Vector3(x * 0.96, 0.545, -0.072), Vector3(0.145, 0.135, 0.095), Basis.IDENTITY, 0.038)
				_box(boot_st, Vector3(x * 0.96, 0.56, -0.115), Vector3(0.10, 0.065, 0.04), Basis.IDENTITY, 0.02)
				_box(leg_c, Vector3(x * 0.96 + 0.075 * sx, 0.70, 0.0), Vector3(0.045, 0.24, 0.10), Basis.IDENTITY, 0.015)
			# Stiefel: Schaft, Stulpe, Schnalle, Zehenkappe, Sohle, Absatz.
			_box(boot_st, Vector3(x * 0.97, 0.245, 0.0), Vector3(0.16, 0.34, 0.185), Basis.IDENTITY, 0.045)
			_box(boot_st, Vector3(x * 0.97, 0.405, -0.005), Vector3(0.185, 0.06, 0.21), Basis.IDENTITY, 0.022)
			_box(boot_st, Vector3(x * 0.97, 0.355, -0.085), Vector3(0.07, 0.05, 0.045), Basis.IDENTITY, 0.015)
			_box(boot_st, Vector3(x * 0.97, 0.08, -0.05), Vector3(0.175, 0.155, 0.34), Basis.IDENTITY, 0.045)
			_box(boot_st, Vector3(x * 0.97, 0.055, -0.19), Vector3(0.17, 0.10, 0.13), Basis.IDENTITY, 0.04)
			_box(boot_st, Vector3(x * 0.97, 0.032, -0.05), Vector3(0.19, 0.05, 0.36), Basis.IDENTITY, 0.02)
			_box(boot_st, Vector3(x * 0.97, 0.03, 0.10), Vector3(0.17, 0.055, 0.11), Basis.IDENTITY, 0.02)
			if is_tech:
				_box(leg_c, Vector3(x * 0.97, 0.25, 0.0), Vector3(0.17, 0.035, 0.195), Basis.IDENTITY, 0.012)
	if is_tech:
		# Werkzeughalter am rechten Oberschenkel.
		_box(boot_st, Vector3(0.215, 0.72, -0.01), Vector3(0.065, 0.26, 0.13), Basis.IDENTITY, 0.03)
		_box(leg_c, Vector3(0.215, 0.80, -0.01), Vector3(0.07, 0.04, 0.14), Basis.IDENTITY, 0.01)
	var leg_mat := _mat_uniform_tech if is_tech else (_mat_dark if is_clone else _mat_uniform_officer)

	# Oberkörper-Pivot.
	var upper := Node3D.new()
	upper.name = "Upper"
	upper.position = Vector3(0.0, 1.00, 0.0)
	root.add_child(upper)
	var st_u := HothGeometry.begin()   # Uniform / dunkler Anzug
	var st_a := HothGeometry.begin()   # Rüstung / helle Platten
	var st_s := HothGeometry.begin()   # Haut
	var st_d := HothGeometry.begin()   # dunkle Details
	var st_c1 := HothGeometry.begin()  # Akzent 1 (Blau/Amber/Stiefel)
	var st_c2 := HothGeometry.begin()  # Akzent 2 (Orange/Visor)
	var st_m := HothGeometry.begin()   # Metall (Schnallen, Werkzeug, Waffen)
	stripe_tool = st_c1 if accent_col == 1 else (st_c2 if accent_col == 2 else st_c1)

	# --- Hüfte, Gürtel, Taschen und Holster.
	var hip_w := 0.38 if is_female else 0.42
	_box(st_u, Vector3(0.0, 0.02, 0.0), Vector3(hip_w, 0.20, 0.25), Basis.IDENTITY, 0.05)
	_box(st_d, Vector3(0.0, 0.078, 0.0), Vector3(hip_w + 0.03, 0.078, 0.27), Basis.IDENTITY, 0.022)
	_box(st_m, Vector3(0.0, 0.078, -0.137), Vector3(0.09, 0.08, 0.028), Basis.IDENTITY, 0.015)
	_box(st_d, Vector3(0.0, 0.078, -0.146), Vector3(0.045, 0.045, 0.02), Basis(Vector3.BACK, deg_to_rad(45.0)), 0.008)
	if is_clone:
		# Panzerschurz, Gürtelboxen, Seitentasche, Blasterhalfter.
		_box(st_a, Vector3(0.0, 0.01, -0.115), Vector3(0.30, 0.17, 0.075), Basis.IDENTITY, 0.035)
		for bx in [-0.175, 0.175]:
			_box(st_a, Vector3(bx, 0.082, -0.095), Vector3(0.115, 0.115, 0.085), Basis(Vector3.UP, deg_to_rad(-10.0 * signf(bx))), 0.028)
			_box(stripe_tool, Vector3(bx, 0.108, -0.142), Vector3(0.07, 0.03, 0.02), Basis.IDENTITY, 0.0)
		for bx in [-0.13, 0.0, 0.13]:
			_box(st_a, Vector3(bx, 0.085, 0.14), Vector3(0.105, 0.11, 0.07), Basis.IDENTITY, 0.025)
		_box(st_d, Vector3(0.245, -0.03, 0.02), Vector3(0.085, 0.26, 0.13), Basis(Vector3.RIGHT, deg_to_rad(5.0)), 0.03)
		_box(st_m, Vector3(0.262, 0.07, 0.02), Vector3(0.06, 0.06, 0.10), Basis.IDENTITY, 0.015)
	else:
		# Koppel mit Seitentaschen und Metallbeschlägen; Offiziere zusätzlich mit Rangzylindern.
		for bx in ([-0.148, 0.148] if is_female else [-0.165, 0.165]):
			_box(st_d, Vector3(bx, 0.055, -0.128), Vector3(0.095, 0.115, 0.065), Basis.IDENTITY, 0.022)
			_box(st_m, Vector3(bx, 0.09, -0.162), Vector3(0.03, 0.02, 0.015), Basis.IDENTITY, 0.0)
		_box(st_d, Vector3(0.235, -0.02, 0.03), Vector3(0.075, 0.22, 0.115), Basis(Vector3.RIGHT, deg_to_rad(6.0)), 0.028)
		if is_officer:
			for cz in [-0.085, 0.085]:
				_cyl(st_m, Vector3(cz + 0.02, 0.085, -0.145), 0.017, 0.017, 0.075, 6)
				_cyl(st_c1, Vector3(cz + 0.02, 0.128, -0.145), 0.019, 0.019, 0.018, 6)
		if is_tech:
			for tl in [-0.10, 0.10]:
				_cyl(st_m, Vector3(tl, 0.0, -0.145), 0.018, 0.018, 0.11, 5)
				_ico(st_c1, Vector3(tl, 0.062, -0.145), 0.028, 1)
	# 212th: Kama-Schöße (seitliche und hintere Panzerbahnen) am Gürtel.
	if role == "clone212":
		for sx_k in [-1.0, 1.0]:
			_box(st_u, Vector3(0.238 * sx_k, -0.12, 0.015), Vector3(0.06, 0.44, 0.27), Basis(Vector3.BACK, deg_to_rad(-5.0 * sx_k)), 0.03)
			_box(st_c2, Vector3(0.266 * sx_k, -0.305, 0.015), Vector3(0.03, 0.045, 0.25), Basis(Vector3.BACK, deg_to_rad(-5.0 * sx_k)), 0.01)
		_box(st_u, Vector3(0.0, -0.12, 0.155), Vector3(0.44, 0.44, 0.06), Basis(Vector3.RIGHT, deg_to_rad(-7.0)), 0.03)
		_box(st_c2, Vector3(0.0, -0.305, 0.19), Vector3(0.42, 0.045, 0.03), Basis(Vector3.RIGHT, deg_to_rad(-7.0)), 0.01)

	# --- Torso.
	if is_clone:
		# Bodyglove unter der Rüstung, Halsdichtung.
		_box(st_u, Vector3(0.0, 0.27, 0.0), Vector3(0.38, 0.46, 0.22), Basis.IDENTITY, 0.06)
		_cyl(st_d, Vector3(0.0, 0.585, 0.0), 0.085, 0.105, 0.10, 8)
		# Brustpanzer: zwei schräge Pectoralplatten, obere Brustplatte, Bauchsegmente.
		for px in [-1.0, 1.0]:
			_box(st_a, Vector3(0.118 * px, 0.435, -0.07), Vector3(0.215, 0.205, 0.155), Basis(Vector3.UP, deg_to_rad(-6.0 * px)) * Basis(Vector3.RIGHT, deg_to_rad(-4.0)), 0.055)
			_box(stripe_tool, Vector3(0.118 * px, 0.41, -0.158), Vector3(0.10, 0.038, 0.02), Basis(Vector3.UP, deg_to_rad(-6.0 * px)), 0.008)
			_box(st_d, Vector3(0.125 * px, 0.17, -0.115), Vector3(0.13, 0.045, 0.04), Basis.IDENTITY, 0.015)
		_box(st_a, Vector3(0.0, 0.53, -0.045), Vector3(0.45, 0.105, 0.185), Basis.IDENTITY, 0.045)
		_box(st_c1 if accent_col == 1 else st_c2, Vector3(0.0, 0.535, -0.145), Vector3(0.16, 0.045, 0.025), Basis.IDENTITY, 0.008)
		for ab in 3:
			_box(st_a, Vector3(0.0, 0.195 + float(ab) * 0.068, -0.092), Vector3(0.31 - float(ab) * 0.022, 0.075, 0.10), Basis.IDENTITY, 0.03)
		# Rückenplatte mit Lüftungsschlitzen und Schulterbrücken.
		_box(st_a, Vector3(0.0, 0.385, 0.085), Vector3(0.45, 0.35, 0.10), Basis.IDENTITY, 0.05)
		_box(st_d, Vector3(0.0, 0.33, 0.142), Vector3(0.10, 0.24, 0.035), Basis.IDENTITY, 0.02)
		for vk in 3:
			_box(st_d, Vector3(0.0, 0.41 - float(vk) * 0.075, 0.14), Vector3(0.30 - float(vk) * 0.04, 0.028, 0.03), Basis.IDENTITY, 0.0)
		_box(st_a, Vector3(-0.155, 0.535, 0.0), Vector3(0.13, 0.075, 0.24), Basis(Vector3.BACK, deg_to_rad(-16.0)), 0.035)
		_box(st_a, Vector3(0.155, 0.535, 0.0), Vector3(0.13, 0.075, 0.24), Basis(Vector3.BACK, deg_to_rad(16.0)), 0.035)
		# Bruststeuerbox mit Tasten, Leuchte und Kurzantenne.
		_box(st_d, Vector3(-0.145, 0.405, -0.16), Vector3(0.10, 0.085, 0.055), Basis.IDENTITY, 0.022)
		_box(st_c1 if accent_col == 1 else st_c2, Vector3(-0.158, 0.415, -0.192), Vector3(0.035, 0.025, 0.015), Basis.IDENTITY, 0.0)
		_box(st_m, Vector3(-0.135, 0.385, -0.192), Vector3(0.025, 0.025, 0.015), Basis.IDENTITY, 0.0)
		_cyl(st_m, Vector3(-0.118, 0.47, -0.15), 0.012, 0.014, 0.09, 5)
	elif is_tech:
		# Techniker-/Pilotenanzug mit Warnweste, Taschen, Gurten.
		_box(st_u, Vector3(0.0, 0.22, 0.0), Vector3(0.40, 0.24, 0.24), Basis.IDENTITY, 0.06)
		_box(st_u, Vector3(0.0, 0.42, 0.0), Vector3(0.44, 0.28, 0.26), Basis.IDENTITY, 0.07)
		_box(st_u, Vector3(0.0, 0.54, 0.0), Vector3(0.46, 0.12, 0.25), Basis.IDENTITY, 0.05)
		_box(st_d, Vector3(0.0, 0.33, -0.022), Vector3(0.46, 0.44, 0.30), Basis.IDENTITY, 0.06)
		for sx_v in [-1.0, 1.0]:
			_box(st_d, Vector3(0.155 * sx_v, 0.56, -0.015), Vector3(0.10, 0.065, 0.28), Basis.IDENTITY, 0.03)
			_box(st_a, Vector3(0.115 * sx_v, 0.405, -0.176), Vector3(0.125, 0.045, 0.025), Basis.IDENTITY, 0.01)
			_box(st_c1, Vector3(0.155 * sx_v, 0.50, -0.176), Vector3(0.035, 0.30, 0.02), Basis.IDENTITY, 0.008)
		_box(st_d, Vector3(0.0, 0.585, 0.01), Vector3(0.25, 0.085, 0.215), Basis.IDENTITY, 0.028)
		_box(st_m, Vector3(0.0, 0.31, -0.178), Vector3(0.022, 0.42, 0.02), Basis.IDENTITY, 0.0)
		if is_pilot:
			# Fluggeschirr, Brustinstrument, Schläuche, Lebenserhaltungspack.
			for sx_p in [-1.0, 1.0]:
				_box(st_d, Vector3(0.105 * sx_p, 0.40, -0.182), Vector3(0.05, 0.40, 0.035), Basis(Vector3.BACK, deg_to_rad(-4.0 * sx_p)), 0.012)
			_box(st_a, Vector3(0.0, 0.42, -0.20), Vector3(0.18, 0.125, 0.055), Basis.IDENTITY, 0.028)
			_box(st_c2, Vector3(0.0, 0.445, -0.232), Vector3(0.115, 0.05, 0.018), Basis.IDENTITY, 0.006)
			_box(st_c1, Vector3(-0.055, 0.39, -0.232), Vector3(0.025, 0.025, 0.015), Basis.IDENTITY, 0.0)
			_box(st_m, Vector3(0.055, 0.39, -0.232), Vector3(0.025, 0.025, 0.015), Basis.IDENTITY, 0.0)
			_crew_segment(st_d, Vector3(-0.09, 0.45, -0.14), Vector3(-0.20, 0.56, -0.02), 0.024, 0.024, 5)
			_crew_segment(st_d, Vector3(0.09, 0.45, -0.14), Vector3(0.20, 0.56, -0.02), 0.024, 0.024, 5)
			_box(st_a, Vector3(0.0, 0.36, 0.215), Vector3(0.32, 0.42, 0.15), Basis.IDENTITY, 0.05)
			for tx in [-0.085, 0.085]:
				_cyl(st_a, Vector3(tx, 0.39, 0.30), 0.060, 0.060, 0.34, 8)
				_ico(st_m, Vector3(tx, 0.565, 0.30), 0.036, 1)
				_ico(st_m, Vector3(tx, 0.215, 0.30), 0.036, 1)
			_box(st_d, Vector3(0.0, 0.36, 0.295), Vector3(0.05, 0.30, 0.05), Basis.IDENTITY, 0.015)
			for vk in 3:
				_box(st_d, Vector3(0.0, 0.47 - float(vk) * 0.06, 0.295), Vector3(0.22, 0.025, 0.03), Basis.IDENTITY, 0.0)
			_box(st_c1, Vector3(0.0, 0.19, 0.215), Vector3(0.26, 0.04, 0.155), Basis.IDENTITY, 0.01)
		else:
			# Techniker: Werkzeugweste, Funkgerät, Rucksack.
			for sx_t in [-1.0, 1.0]:
				_cyl(st_m, Vector3(0.13 * sx_t, 0.475, -0.182), 0.016, 0.016, 0.10, 5)
				_ico(st_c1, Vector3(0.13 * sx_t, 0.53, -0.182), 0.024, 1)
			_box(st_d, Vector3(0.185, 0.53, -0.02), Vector3(0.08, 0.14, 0.10), Basis.IDENTITY, 0.025)
			_cyl(st_m, Vector3(0.215, 0.70, 0.0), 0.012, 0.015, 0.24, 5)
			_ico(st_c1, Vector3(0.215, 0.83, 0.0), 0.025, 1)
			_box(st_a, Vector3(0.0, 0.34, 0.20), Vector3(0.29, 0.32, 0.13), Basis.IDENTITY, 0.045)
			_box(st_a, Vector3(0.0, 0.43, 0.275), Vector3(0.19, 0.115, 0.05), Basis.IDENTITY, 0.022)
			_box(st_c1, Vector3(0.0, 0.30, 0.27), Vector3(0.21, 0.035, 0.02), Basis.IDENTITY, 0.0)
	else:
		# Offiziersuniform: schmale Taille, Brust, Kragen, Uniformrock.
		_box(st_u, Vector3(0.0, -0.055, 0.0), Vector3(hip_w + 0.035, 0.19, 0.265), Basis.IDENTITY, 0.055)
		_box(st_u, Vector3(0.0, 0.20, 0.0), Vector3(hip_w + 0.01, 0.22, 0.24), Basis.IDENTITY, 0.06)
		_box(st_u, Vector3(0.0, 0.40, 0.0), Vector3(hip_w + 0.055, 0.30, 0.27), Basis.IDENTITY, 0.075)
		_box(st_u, Vector3(0.0, 0.53, 0.0), Vector3(hip_w + 0.085, 0.13, 0.26), Basis.IDENTITY, 0.055)
		# Zweireihige Knopfleiste, Knöpfe und Rückennaht.
		for sx_j in [-1.0, 1.0]:
			_box(st_d, Vector3(0.048 * sx_j, 0.31, -0.134), Vector3(0.014, 0.46, 0.02), Basis.IDENTITY, 0.0)
			for bj in 4:
				_ico(st_m, Vector3(0.048 * sx_j, 0.15 + float(bj) * 0.105, -0.146), 0.016, 0)
		_box(st_d, Vector3(0.0, 0.30, 0.132), Vector3(0.014, 0.44, 0.018), Basis.IDENTITY, 0.0)
		for sf in 2:
			_box(st_d, Vector3(0.0, 0.42 - float(sf) * 0.10, 0.136), Vector3(0.28 - float(sf) * 0.05, 0.022, 0.02), Basis.IDENTITY, 0.0)
		# Stehkragen mit Kragenspiegeln.
		_box(st_d, Vector3(0.0, 0.595, 0.01), Vector3(0.225 if is_female else 0.255, 0.085, 0.215), Basis.IDENTITY, 0.028)
		for sx_c in [-1.0, 1.0]:
			_box(st_c1, Vector3((0.075 if is_female else 0.085) * sx_c, 0.605, -0.105), Vector3(0.07, 0.05, 0.03), Basis(Vector3.UP, deg_to_rad(-18.0 * sx_c)), 0.01)
			_box(st_m, Vector3((0.075 if is_female else 0.085) * sx_c, 0.605, -0.122), Vector3(0.02, 0.02, 0.015), Basis.IDENTITY, 0.0)
		# Schulterklappen.
		for sx_e in [-1.0, 1.0]:
			_box(st_d, Vector3(0.235 * sx_e, 0.578, 0.0), Vector3(0.155, 0.03, 0.125), Basis(Vector3.BACK, deg_to_rad(8.0 * sx_e)), 0.012)
			_box(st_c1, Vector3(0.235 * sx_e, 0.598, 0.0), Vector3(0.135, 0.022, 0.10), Basis(Vector3.BACK, deg_to_rad(8.0 * sx_e)), 0.008)
		# Rangplakette (linke Brust), Namensschild, Codezylinder.
		_box(st_d, Vector3(-0.125, 0.475, -0.139), Vector3(0.115, 0.075, 0.022), Basis.IDENTITY, 0.01)
		for rb in 2:
			_box(st_c1, Vector3(-0.125, 0.49 - float(rb) * 0.028, -0.154), Vector3(0.085, 0.014, 0.012), Basis.IDENTITY, 0.0)
		_box(st_m, Vector3(0.125, 0.475, -0.142), Vector3(0.085, 0.028, 0.018), Basis.IDENTITY, 0.008)
		_cyl(st_m, Vector3(0.125, 0.435, -0.15), 0.018, 0.018, 0.07, 6)
		_cyl(st_c1, Vector3(0.125, 0.478, -0.15), 0.020, 0.020, 0.018, 6)
		# Brusttaschen mit Klappe.
		for sx_p in [-1.0, 1.0]:
			_box(st_u, Vector3(0.135 * sx_p, 0.34, -0.132), Vector3(0.12, 0.11, 0.035), Basis.IDENTITY, 0.02)
			_box(st_d, Vector3(0.135 * sx_p, 0.39, -0.146), Vector3(0.125, 0.03, 0.025), Basis.IDENTITY, 0.008)
		if is_female:
			_box(st_c1, Vector3(0.0, 0.075, -0.139), Vector3(0.10, 0.04, 0.022), Basis.IDENTITY, 0.006)

	# --- Arme und Hände (Pose: console / datapad / guard).
	var sh_x := 0.275 if is_female else 0.305
	for sx in [-1.0, 1.0]:
		var sh := Vector3(sh_x * sx, 0.475, 0.0)
		var elbow := Vector3((sh_x + 0.045) * sx, 0.21, -0.09)
		var wrist := Vector3((sh_x - 0.02) * sx, 0.03, -0.30)
		var hand := Vector3((sh_x - 0.035) * sx, -0.02, -0.37)
		if pose == "datapad":
			if sx > 0.0:
				elbow = Vector3((sh_x + 0.05) * sx, 0.245, -0.06)
				wrist = Vector3(0.175, 0.205, -0.30)
				hand = Vector3(0.125, 0.20, -0.355)
			else:
				elbow = Vector3(-(sh_x + 0.03), 0.235, -0.05)
				wrist = Vector3(-0.155, 0.195, -0.30)
				hand = Vector3(-0.10, 0.19, -0.355)
		elif pose == "guard":
			if sx > 0.0:
				elbow = Vector3(0.355, 0.24, -0.035)
				wrist = Vector3(0.185, 0.15, -0.295)
				hand = Vector3(0.15, 0.135, -0.35)
			else:
				elbow = Vector3(-0.34, 0.225, -0.03)
				wrist = Vector3(-0.11, 0.375, -0.29)
				hand = Vector3(-0.085, 0.41, -0.345)
		# Schultergelenk und -panzer.
		if is_clone:
			_ico(st_u, sh, 0.082, 1)
			_box(st_a, Vector3((sh_x + 0.055) * sx, 0.505, 0.0), Vector3(0.215, 0.175, 0.255), Basis(Vector3.BACK, deg_to_rad(14.0 * sx)), 0.06)
			_box(stripe_tool, Vector3((sh_x + 0.105) * sx, 0.53, -0.088), Vector3(0.09, 0.10, 0.035), Basis(Vector3.BACK, deg_to_rad(14.0 * sx)), 0.014)
			_box(stripe_tool, Vector3((sh_x + 0.105) * sx, 0.53, 0.088), Vector3(0.09, 0.10, 0.035), Basis(Vector3.BACK, deg_to_rad(14.0 * sx)), 0.014)
		else:
			_box(st_u, Vector3((sh_x + 0.03) * sx, 0.50, -0.005), Vector3(0.16, 0.17, 0.20), Basis(Vector3.BACK, deg_to_rad(10.0 * sx)), 0.055)
			if is_officer:
				_box(st_u, Vector3((sh_x + 0.03) * sx, 0.44, 0.0), Vector3(0.13, 0.10, 0.17), Basis(Vector3.BACK, deg_to_rad(4.0 * sx)), 0.04)
			if is_tech:
				_box(st_a if is_pilot else st_d, Vector3((sh_x + 0.05) * sx, 0.525, 0.0), Vector3(0.17, 0.10, 0.21), Basis(Vector3.BACK, deg_to_rad(12.0 * sx)), 0.035)
		# Oberarm.
		_crew_segment(st_u, sh, elbow, 0.078, 0.062, 6)
		var uarm := sh.lerp(elbow, 0.55)
		if is_clone:
			_box(st_a, Vector3(uarm.x, uarm.y, -0.045), Vector3(0.12, 0.15, 0.09), Basis(Vector3.RIGHT, deg_to_rad(-25.0)), 0.032)
		elif is_officer:
			_box(st_d, Vector3(uarm.x, uarm.y, 0.0), Vector3(0.128, 0.035, 0.14), Basis.IDENTITY, 0.015)
		# Ellbogen.
		_ico(st_u, elbow, 0.062, 1)
		if is_clone:
			_box(st_a, elbow + Vector3(0.0, 0.0, -0.062), Vector3(0.12, 0.105, 0.085), Basis.IDENTITY, 0.032)
		elif is_tech:
			_box(st_d, elbow + Vector3(0.0, 0.0, -0.055), Vector3(0.11, 0.10, 0.09), Basis.IDENTITY, 0.032)
		# Unterarm.
		_crew_segment(st_u, elbow, wrist, 0.061, 0.050, 6)
		if is_clone:
			_crew_segment(st_a, elbow.lerp(wrist, 0.20), elbow.lerp(wrist, 0.94), 0.074, 0.062, 6)
			_box(st_m, elbow.lerp(wrist, 0.58) + Vector3(0.058 * sx, 0.0, -0.035), Vector3(0.03, 0.10, 0.07), Basis.IDENTITY, 0.012)
			_box(st_c1 if accent_col == 1 else st_c2, elbow.lerp(wrist, 0.36) + Vector3(0.0, 0.0, -0.07), Vector3(0.085, 0.035, 0.025), Basis.IDENTITY, 0.008)
		elif is_tech:
			_box(st_d, wrist.lerp(elbow, 0.15), Vector3(0.115, 0.075, 0.115), Basis.IDENTITY, 0.028)
			_box(st_c1 if is_pilot else st_m, wrist.lerp(elbow, 0.26), Vector3(0.122, 0.03, 0.122), Basis.IDENTITY, 0.012)
			if is_tech and not is_pilot:
				_box(st_d, wrist.lerp(elbow, 0.55) + Vector3(0.06 * sx, 0.0, 0.0), Vector3(0.03, 0.10, 0.09), Basis.IDENTITY, 0.014)
		else:
			_box(st_c1, wrist.lerp(elbow, 0.15), Vector3(0.108, 0.035, 0.108), Basis.IDENTITY, 0.012)
			_box(st_u, wrist.lerp(elbow, 0.24), Vector3(0.115, 0.085, 0.115), Basis.IDENTITY, 0.028)
		# Hand (Offiziere barfußhändig, Techniker/Klone mit Handschuhen).
		var hb := Basis(Vector3.RIGHT, deg_to_rad(-28.0))
		if is_officer:
			_box(st_s, hand, Vector3(0.095, 0.105, 0.065), hb, 0.032)
			_box(st_s, hand + Vector3(0.0, -0.060, -0.030), Vector3(0.085, 0.060, 0.050), hb, 0.022)
			_box(st_s, hand + Vector3(-0.052 * sx, 0.012, -0.025), Vector3(0.038, 0.050, 0.060), hb * Basis(Vector3.UP, deg_to_rad(-22.0 * sx)), 0.018)
		else:
			_box(st_d, hand, Vector3(0.10, 0.108, 0.07), hb, 0.034)
			_box(st_d, hand + Vector3(0.0, -0.062, -0.032), Vector3(0.088, 0.060, 0.052), hb, 0.022)
			_box(st_d, hand + Vector3(-0.054 * sx, 0.012, -0.026), Vector3(0.040, 0.052, 0.062), hb * Basis(Vector3.UP, deg_to_rad(-22.0 * sx)), 0.018)
			if is_clone:
				_box(st_a, hand + Vector3(0.0, 0.018, 0.040), Vector3(0.098, 0.078, 0.035), hb, 0.02)
		if pose == "datapad" and sx < 0.0:
			_box(st_s if is_officer else st_d, hand + Vector3(0.03, 0.025, -0.045), Vector3(0.07, 0.03, 0.06), hb, 0.015)

	# --- Requisiten: Datenpad, Blaster, Werkzeug (je nach Rolle/Pose).
	if pose == "datapad" and is_officer:
		var pb := Basis(Vector3.RIGHT, deg_to_rad(52.0)) * Basis(Vector3.UP, deg_to_rad(6.0))
		_box(st_d, Vector3(0.015, 0.235, -0.392), Vector3(0.27, 0.032, 0.175), pb, 0.016)
		_box(st_m, Vector3(0.015, 0.235, -0.392), Vector3(0.24, 0.026, 0.145), pb * Basis(Vector3.RIGHT, deg_to_rad(-90.0)), 0.012)
		_box(st_c2, Vector3(0.005, 0.242, -0.392), Vector3(0.205, 0.010, 0.115), pb, 0.0)
		_box(st_m, Vector3(0.152, 0.235, -0.392), Vector3(0.03, 0.036, 0.06), pb, 0.012)
		_box(st_c1, Vector3(0.150, 0.256, -0.392), Vector3(0.014, 0.012, 0.03), pb, 0.0)
	if pose == "guard" and is_clone:
		var rb := Basis(Vector3.BACK, deg_to_rad(37.0))
		var ro := Vector3(0.06, 0.24, -0.335)
		_boxb(st_d, ro, rb, Vector3(0.0, -0.30, 0.0), Vector3(0.060, 0.24, 0.085), Basis.IDENTITY, 0.018)
		_boxb(st_d, ro, rb, Vector3(0.0, -0.425, 0.0), Vector3(0.078, 0.050, 0.110), Basis.IDENTITY, 0.018)
		_boxb(st_d, ro, rb, Vector3(0.0, -0.02, 0.0), Vector3(0.086, 0.34, 0.10), Basis.IDENTITY, 0.025)
		_boxb(st_m, ro, rb, Vector3(0.0, 0.04, -0.056), Vector3(0.045, 0.24, 0.025), Basis.IDENTITY, 0.01)
		_crew_segment(st_d, ro + rb * Vector3(0.0, 0.14, 0.0), ro + rb * Vector3(0.0, 0.36, 0.0), 0.046, 0.040, 6)
		_crew_segment(st_m, ro + rb * Vector3(0.0, 0.30, 0.0), ro + rb * Vector3(0.0, 0.62, 0.0), 0.030, 0.026, 6)
		_cyl(st_m, ro + rb * Vector3(0.0, 0.635, 0.0), 0.037, 0.037, 0.05, 6, rb)
		_boxb(st_d, ro, rb, Vector3(0.0, 0.675, 0.0), Vector3(0.052, 0.045, 0.052), Basis.IDENTITY, 0.012)
		_boxb(st_m, ro, rb, Vector3(0.0, 0.335, -0.076), Vector3(0.036, 0.17, 0.048), Basis.IDENTITY, 0.012)
		_boxb(st_c2, ro, rb, Vector3(0.0, 0.425, -0.076), Vector3(0.028, 0.022, 0.04), Basis.IDENTITY, 0.0)
		_boxb(st_d, ro, rb, Vector3(0.0, -0.05, 0.095), Vector3(0.048, 0.15, 0.072), Basis(Vector3.RIGHT, deg_to_rad(-12.0)), 0.014)
		_boxb(st_d, ro, rb, Vector3(0.0, -0.145, 0.075), Vector3(0.045, 0.10, 0.055), Basis(Vector3.RIGHT, deg_to_rad(-16.0)), 0.014)
		_boxb(st_c1 if accent_col == 1 else st_c2, ro, rb, Vector3(0.047, -0.02, 0.0), Vector3(0.014, 0.12, 0.06), Basis.IDENTITY, 0.006)
	if is_tech and not is_pilot and pose == "console":
		var tb := Basis(Vector3.BACK, deg_to_rad(-14.0))
		_boxb(st_m, Vector3(0.27, 0.0, -0.02), tb, Vector3.ZERO, Vector3(0.032, 0.26, 0.032), Basis.IDENTITY, 0.01)
		_boxb(st_m, Vector3(0.27, 0.0, -0.02), tb, Vector3(0.0, 0.14, 0.0), Vector3(0.075, 0.06, 0.045), Basis.IDENTITY, 0.012)
		_boxb(st_c1, Vector3(0.27, 0.0, -0.02), tb, Vector3(0.0, 0.12, 0.0), Vector3(0.05, 0.025, 0.05), Basis.IDENTITY, 0.006)

	# Kopf-Pivot am Hals: Kopfgeometrie liegt in eigenen Surfaces unter diesem Pivot,
	# damit sie korrekt auf dem Hals sitzt und die Idle-Bewegung mitmacht.
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0.0, 0.62, 0.0)
	upper.add_child(head)
	var h_u := HothGeometry.begin()
	var h_a := HothGeometry.begin()
	var h_s := HothGeometry.begin()
	var h_d := HothGeometry.begin()
	var h_c1 := HothGeometry.begin()
	var h_c2 := HothGeometry.begin()
	var h_h := HothGeometry.begin()
	# Hals und Halsdichtung.
	_box(h_d, Vector3(0.0, 0.03, 0.0), Vector3(0.15, 0.11, 0.15), Basis.IDENTITY, 0.03)
	_cyl(h_s, Vector3(0.0, 0.075, 0.0), 0.062, 0.07, 0.10, 6)
	if is_clone:
		# --- Klonhelm (Phase II): Dome, Finne, Braue, T-Visor, Wangenrohre, Atmer, Ohrenkapseln.
		_box(h_a, Vector3(0.0, 0.245, 0.0), Vector3(0.325, 0.32, 0.345), Basis.IDENTITY, 0.10)
		_box(h_a, Vector3(0.0, 0.10, 0.015), Vector3(0.30, 0.105, 0.30), Basis.IDENTITY, 0.05)
		_box(h_a, Vector3(0.0, 0.415, 0.01), Vector3(0.075, 0.09, 0.37), Basis.IDENTITY, 0.028)
		_box(h_a, Vector3(0.0, 0.315, -0.152), Vector3(0.335, 0.068, 0.10), Basis(Vector3.RIGHT, deg_to_rad(8.0)), 0.025)
		_box(h_a, Vector3(0.0, 0.115, -0.15), Vector3(0.16, 0.085, 0.09), Basis.IDENTITY, 0.03)
		# T-Visor.
		_box(h_d, Vector3(0.0, 0.235, -0.178), Vector3(0.255, 0.058, 0.035), Basis.IDENTITY, 0.012)
		_box(h_d, Vector3(0.0, 0.155, -0.172), Vector3(0.075, 0.17, 0.035), Basis.IDENTITY, 0.012)
		for sx_h in [-1.0, 1.0]:
			# Wangenbelüftung, Atemrohr, Ohrenkapsel, Nackenplatte.
			_box(h_d, Vector3(0.118 * sx_h, 0.165, -0.17), Vector3(0.045, 0.075, 0.03), Basis(Vector3.UP, deg_to_rad(-14.0 * sx_h)), 0.008)
			_box(h_d, Vector3(0.075 * sx_h, 0.072, -0.158), Vector3(0.075, 0.045, 0.035), Basis.IDENTITY, 0.01)
			_crew_segment(h_d, Vector3(0.105 * sx_h, 0.215, -0.155), Vector3(0.055 * sx_h, 0.105, -0.18), 0.026, 0.031, 5)
			_cyl(h_a, Vector3(0.168 * sx_h, 0.23, 0.015), 0.056, 0.062, 0.045, 8, Basis(Vector3.BACK, deg_to_rad(90.0)))
			_box(h_d, Vector3(0.196 * sx_h, 0.23, 0.015), Vector3(0.024, 0.062, 0.062), Basis.IDENTITY, 0.01)
			_box(h_a, Vector3(0.15 * sx_h, 0.11, 0.03), Vector3(0.06, 0.09, 0.14), Basis.IDENTITY, 0.025)
		# Atmer-Gitter.
		for vk in 3:
			_box(h_d, Vector3(0.0, 0.108 - float(vk) * 0.026, -0.20), Vector3(0.10 - float(vk) * 0.02, 0.016, 0.02), Basis.IDENTITY, 0.004)
		# Einheitsstreifen (501st blau / 212th orange).
		var stripe := h_c1 if accent_col == 1 else h_c2
		_box(stripe, Vector3(0.0, 0.42, -0.135), Vector3(0.085, 0.065, 0.15), Basis(Vector3.RIGHT, deg_to_rad(-24.0)), 0.015)
		if accent_col == 1:
			# 501st: blaue Braue, Schläfenstreifen, Scheitellinie, Mundwinkel.
			_box(stripe, Vector3(0.0, 0.352, -0.158), Vector3(0.12, 0.05, 0.05), Basis(Vector3.RIGHT, deg_to_rad(8.0)), 0.012)
			for sx_h in [-1.0, 1.0]:
				_box(stripe, Vector3(0.147 * sx_h, 0.255, -0.10), Vector3(0.032, 0.17, 0.09), Basis(Vector3.UP, deg_to_rad(-10.0 * sx_h)), 0.012)
				_box(stripe, Vector3(0.13 * sx_h, 0.12, -0.10), Vector3(0.05, 0.07, 0.05), Basis(Vector3.UP, deg_to_rad(-14.0 * sx_h)), 0.012)
			_box(stripe, Vector3(0.0, 0.422, 0.075), Vector3(0.085, 0.06, 0.21), Basis(Vector3.RIGHT, deg_to_rad(12.0)), 0.014)
		else:
			# 212th: orange Braue, Scheitelband, Wangenplatte, Entfernungsmesser links.
			_box(stripe, Vector3(0.0, 0.352, -0.16), Vector3(0.145, 0.045, 0.05), Basis(Vector3.RIGHT, deg_to_rad(8.0)), 0.012)
			_box(stripe, Vector3(0.0, 0.42, 0.06), Vector3(0.09, 0.06, 0.24), Basis(Vector3.RIGHT, deg_to_rad(12.0)), 0.014)
			_box(stripe, Vector3(0.13, 0.12, -0.10), Vector3(0.05, 0.07, 0.05), Basis(Vector3.UP, deg_to_rad(-14.0)), 0.012)
			_box(h_d, Vector3(0.20, 0.335, 0.06), Vector3(0.028, 0.22, 0.04), Basis(Vector3.RIGHT, deg_to_rad(-8.0)), 0.01)
			_box(h_a, Vector3(0.20, 0.455, 0.025), Vector3(0.056, 0.06, 0.14), Basis(Vector3.RIGHT, deg_to_rad(-16.0)), 0.016)
			_box(stripe, Vector3(0.20, 0.46, -0.035), Vector3(0.04, 0.035, 0.03), Basis.IDENTITY, 0.008)
			_box(h_a, Vector3(0.135, 0.15, -0.17), Vector3(0.07, 0.11, 0.035), Basis(Vector3.UP, deg_to_rad(-14.0)), 0.015)
	else:
		if not is_pilot:
			# --- Menschlicher Low-Poly-Kopf: Schädel, Wangen, Kinn, Nase, Brauen, Augen, Mund, Ohren.
			_box(h_s, Vector3(0.0, 0.205, 0.0), Vector3(0.205, 0.165, 0.215), Basis.IDENTITY, 0.06)
			_box(h_s, Vector3(0.0, 0.29, 0.005), Vector3(0.245, 0.17, 0.25), Basis.IDENTITY, 0.075)
			_box(h_s, Vector3(0.0, 0.125, -0.028), Vector3(0.13, 0.078, 0.15), Basis.IDENTITY, 0.035)
			for sx_f in [-1.0, 1.0]:
				_box(h_s, Vector3(0.09 * sx_f, 0.238, -0.068), Vector3(0.06, 0.06, 0.08), Basis(Vector3.UP, deg_to_rad(-20.0 * sx_f)), 0.024)
				_box(h_d, Vector3(0.058 * sx_f, 0.283, -0.119), Vector3(0.056, 0.028, 0.025), Basis(Vector3.UP, deg_to_rad(-8.0 * sx_f)), 0.008)
				_box(h_h, Vector3(0.058 * sx_f, 0.303, -0.128), Vector3(0.064, 0.014, 0.02), Basis(Vector3.BACK, deg_to_rad(-8.0 * sx_f)), 0.004)
				_box(h_s, Vector3(0.132 * sx_f, 0.25, 0.005), Vector3(0.036, 0.078, 0.052), Basis(Vector3.UP, deg_to_rad(12.0 * sx_f)), 0.014)
			_box(h_s, Vector3(0.0, 0.302, -0.114), Vector3(0.21, 0.036, 0.055), Basis.IDENTITY, 0.02)
			_box(h_s, Vector3(0.0, 0.25, -0.141), Vector3(0.05, 0.075, 0.06), Basis(Vector3.RIGHT, deg_to_rad(-14.0)), 0.02)
			_box(h_s, Vector3(0.0, 0.222, -0.166), Vector3(0.06, 0.035, 0.036), Basis.IDENTITY, 0.014)
			_box(h_d, Vector3(0.0, 0.17, -0.12), Vector3(0.078, 0.016, 0.02), Basis.IDENTITY, 0.004)
			_box(h_s, Vector3(0.0, 0.153, -0.124), Vector3(0.072, 0.024, 0.026), Basis.IDENTITY, 0.01)
			_box(h_s, Vector3(0.0, 0.10, 0.06), Vector3(0.15, 0.12, 0.10), Basis.IDENTITY, 0.03)
		if is_pilot:
			# --- Fliegerhelm mit Visier, Atemmaske, Schläuchen, Kommsonde und Zierstreifen. ---
			_box(h_a, Vector3(0.0, 0.30, 0.01), Vector3(0.31, 0.24, 0.325), Basis.IDENTITY, 0.095)
			_box(h_a, Vector3(0.0, 0.425, 0.01), Vector3(0.15, 0.075, 0.30), Basis.IDENTITY, 0.035)
			for sx_p in [-1.0, 1.0]:
				_box(h_a, Vector3(0.14 * sx_p, 0.225, -0.015), Vector3(0.075, 0.19, 0.235), Basis.IDENTITY, 0.032)
				_cyl(h_d, Vector3(0.115 * sx_p, 0.16, -0.125), 0.033, 0.037, 0.07, 6, Basis(Vector3.BACK, deg_to_rad(90.0)))
				_crew_segment(h_d, Vector3(0.115 * sx_p, 0.155, -0.115), Vector3(0.15 * sx_p, 0.01, -0.03), 0.026, 0.026, 5)
				_box(h_a, Vector3(0.155 * sx_p, 0.27, 0.035), Vector3(0.045, 0.11, 0.12), Basis.IDENTITY, 0.022)
				_box(h_d, Vector3(0.05 * sx_p, 0.168, -0.217), Vector3(0.072, 0.05, 0.026), Basis.IDENTITY, 0.01)
			_box(h_d, Vector3(0.0, 0.292, -0.142), Vector3(0.265, 0.088, 0.07), Basis(Vector3.RIGHT, deg_to_rad(-8.0)), 0.032)
			_box(h_c2, Vector3(0.075, 0.308, -0.178), Vector3(0.07, 0.02, 0.015), Basis.IDENTITY, 0.004)
			_box(h_a, Vector3(0.0, 0.175, -0.155), Vector3(0.195, 0.13, 0.12), Basis.IDENTITY, 0.045)
			_box(h_c1, Vector3(0.0, 0.305, 0.17), Vector3(0.10, 0.16, 0.03), Basis.IDENTITY, 0.012)
			_box(h_c1, Vector3(0.0, 0.447, 0.01), Vector3(0.075, 0.025, 0.30), Basis.IDENTITY, 0.01)
			_box(h_d, Vector3(0.158, 0.315, 0.05), Vector3(0.04, 0.115, 0.11), Basis.IDENTITY, 0.018)
			_box(h_c1, Vector3(0.158, 0.37, 0.05), Vector3(0.03, 0.025, 0.07), Basis.IDENTITY, 0.006)
		elif role == "tech":
			# --- Technikerkappe mit Schirm, Schutzbrille auf der Stirn, Headset und Mikrofon. ---
			_box(h_u, Vector3(0.0, 0.392, 0.012), Vector3(0.295, 0.10, 0.30), Basis.IDENTITY, 0.05)
			_box(h_u, Vector3(0.0, 0.36, -0.19), Vector3(0.285, 0.032, 0.15), Basis(Vector3.RIGHT, deg_to_rad(-10.0)), 0.016)
			_box(h_c1, Vector3(0.0, 0.405, -0.148), Vector3(0.21, 0.04, 0.028), Basis.IDENTITY, 0.012)
			_box(h_a, Vector3(0.0, 0.35, -0.135), Vector3(0.245, 0.07, 0.06), Basis.IDENTITY, 0.022)
			for sx_g in [-1.0, 1.0]:
				_box(h_c2, Vector3(0.06 * sx_g, 0.352, -0.168), Vector3(0.09, 0.052, 0.022), Basis.IDENTITY, 0.012)
				_box(h_d, Vector3(0.135 * sx_g, 0.352, 0.02), Vector3(0.028, 0.045, 0.26), Basis.IDENTITY, 0.008)
			_box(h_h, Vector3(0.0, 0.27, 0.115), Vector3(0.22, 0.17, 0.08), Basis.IDENTITY, 0.035)
			_box(h_d, Vector3(0.158, 0.245, 0.005), Vector3(0.052, 0.11, 0.115), Basis.IDENTITY, 0.024)
			_box(h_c1, Vector3(0.18, 0.245, 0.005), Vector3(0.026, 0.064, 0.064), Basis.IDENTITY, 0.008)
			_box(h_d, Vector3(0.112, 0.175, -0.12), Vector3(0.026, 0.026, 0.17), Basis(Vector3.UP, deg_to_rad(-24.0)), 0.008)
			_ico(h_d, Vector3(0.076, 0.165, -0.198), 0.03, 1)
		elif is_female:
			# --- Offizierin: Haar mit Dutt, Pony, Haarspange; Kommunikationsoffizierin mit Headset. ---
			_box(h_h, Vector3(0.0, 0.345, 0.02), Vector3(0.265, 0.11, 0.275), Basis.IDENTITY, 0.06)
			_box(h_h, Vector3(0.0, 0.25, 0.105), Vector3(0.24, 0.21, 0.09), Basis.IDENTITY, 0.04)
			for sx_f in [-1.0, 1.0]:
				_box(h_h, Vector3(0.126 * sx_f, 0.275, 0.045), Vector3(0.052, 0.19, 0.15), Basis.IDENTITY, 0.026)
			_ico(h_h, Vector3(0.0, 0.255, 0.19), 0.10, 1)
			_torus(h_c1, Vector3(0.0, 0.27, 0.155), 0.075, 0.097, 10, 3, Basis(Vector3.RIGHT, deg_to_rad(90.0)))
			_box(h_h, Vector3(0.04, 0.336, -0.108), Vector3(0.16, 0.05, 0.05), Basis(Vector3.BACK, deg_to_rad(-10.0)), 0.025)
			_box(h_h, Vector3(-0.085, 0.315, -0.095), Vector3(0.07, 0.07, 0.055), Basis(Vector3.BACK, deg_to_rad(12.0)), 0.025)
			if role == "comm_officer":
				for sx_f in [-1.0, 1.0]:
					_box(h_d, Vector3(0.142 * sx_f, 0.25, 0.005), Vector3(0.055, 0.115, 0.11), Basis.IDENTITY, 0.025)
					_box(h_c1, Vector3(0.17 * sx_f, 0.25, 0.005), Vector3(0.026, 0.062, 0.062), Basis.IDENTITY, 0.008)
				_box(h_d, Vector3(0.0, 0.43, 0.025), Vector3(0.265, 0.026, 0.075), Basis.IDENTITY, 0.01)
				_box(h_d, Vector3(0.105, 0.175, -0.12), Vector3(0.026, 0.026, 0.17), Basis(Vector3.UP, deg_to_rad(-22.0)), 0.008)
				_ico(h_d, Vector3(0.07, 0.165, -0.20), 0.03, 1)
			else:
				for sx_f in [-1.0, 1.0]:
					_ico(h_c1, Vector3(0.15 * sx_f, 0.225, -0.01), 0.022, 1)
		else:
			# --- Offizier: Haaransatz und Republikanischer Deckel mit Band, Krone, Schirm, Kokarde. ---
			_box(h_h, Vector3(0.0, 0.285, 0.105), Vector3(0.23, 0.11, 0.06), Basis.IDENTITY, 0.028)
			for sx_f in [-1.0, 1.0]:
				_box(h_h, Vector3(0.122 * sx_f, 0.29, 0.04), Vector3(0.045, 0.11, 0.13), Basis.IDENTITY, 0.02)
			_cyl(h_d, Vector3(0.0, 0.385, 0.01), 0.148, 0.143, 0.085, 10)
			_cyl(h_c1, Vector3(0.0, 0.345, 0.01), 0.149, 0.149, 0.018, 10)
			_cyl(h_d, Vector3(0.0, 0.45, 0.005), 0.188, 0.163, 0.058, 10)
			_cyl(h_u, Vector3(0.0, 0.487, 0.0), 0.156, 0.182, 0.02, 10)
			_box(h_u, Vector3(0.0, 0.352, -0.19), Vector3(0.275, 0.03, 0.165), Basis(Vector3.RIGHT, deg_to_rad(-14.0)), 0.016)
			_box(h_d, Vector3(0.0, 0.345, -0.142), Vector3(0.28, 0.022, 0.03), Basis.IDENTITY, 0.006)
			_cyl(h_c1, Vector3(0.0, 0.388, -0.142), 0.042, 0.042, 0.024, 8, Basis(Vector3.RIGHT, deg_to_rad(90.0)))
			_cyl(h_a, Vector3(0.0, 0.388, -0.156), 0.024, 0.024, 0.028, 8, Basis(Vector3.RIGHT, deg_to_rad(90.0)))
			for sx_f in [-1.0, 1.0]:
				_box(h_c1, Vector3(0.062 * sx_f, 0.388, -0.142), Vector3(0.055, 0.028, 0.022), Basis(Vector3.BACK, deg_to_rad(18.0 * sx_f)), 0.006)

	# Meshes kommitten. Materialien werden geteilt (Bibliothek), Instanzen sind leicht.
	var mat_leg := leg_mat
	var mat_u := _mat_uniform_tech if is_tech else (_mat_dark if is_clone else _mat_uniform_officer)
	var mat_a := _mat_armor_white
	var mat_c1 := _mat_clone_blue if accent_col == 1 else (_mat_clone_orange if accent_col == 2 else _mat_officer_accent)
	var mat_c2 := _mat_clone_orange
	for pair in [[leg_st, mat_leg, root, "Legs"], [boot_st, _mat_dark, root, "Boots"], [leg_a, mat_a, root, "LegArmor"], [leg_c, mat_c1, root, "LegAccent"]]:
		_add_submesh(pair[0] as SurfaceTool, pair[1] as Material, root, str(pair[3]))
	for pair in [[st_u, mat_u, upper, "Uniform"], [st_a, mat_a, upper, "Armor"], [st_s, skin_mat, upper, "Skin"], [st_d, _mat_dark, upper, "Details"], [st_c1, mat_c1, upper, "Accent"], [st_c2, mat_c2, upper, "Accent2"], [st_m, _mat_tool_metal, upper, "Metal"]]:
		_add_submesh(pair[0] as SurfaceTool, pair[1] as Material, pair[2] as Node, str(pair[3]))
	for pair in [[h_u, mat_u, head, "HeadUniform"], [h_a, mat_a, head, "HeadArmor"], [h_s, skin_mat, head, "HeadSkin"], [h_d, _mat_dark, head, "HeadDetails"], [h_c1, mat_c1, head, "HeadAccent"], [h_c2, mat_c2, head, "HeadAccent2"], [h_h, hair_mat, head, "HeadHair"]]:
		_add_submesh(pair[0] as SurfaceTool, pair[1] as Material, pair[2] as Node, str(pair[3]))
	_crew.append({"root": root, "upper": upper, "head": head, "phase": phase, "speed": 0.9 + 0.15 * float(_crew.size() % 4)})


func _add_submesh(st: SurfaceTool, mat: Material, parent: Node, node_name: String) -> void:
	var mesh := HothGeometry.commit(st, mat)
	if mesh == null or mesh.get_surface_count() == 0:
		return
	_crew_triangles += mesh.get_faces().size() / 3
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

# --- Beleuchtung und Effekte -----------------------------------------------------

func _add_omni(node_name: String, pos: Vector3, color: Color, energy: float, light_range: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = node_name
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = 1.3
	l.shadow_enabled = false
	add_child(l)
	_lights.append(l)
	return l


func _build_lights() -> void:
	# Kaltes Schlüssellicht von hinten/oben: modelliert die Facetten und beleuchtet die Flotte.
	var key := DirectionalLight3D.new()
	key.name = "BridgeKeyLight"
	key.rotation_degrees = Vector3(-26.0, 24.0, 0.0)
	key.light_color = Color(0.70, 0.84, 1.0)
	key.light_energy = 1.15
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 46.0
	add_child(key)
	_lights.append(key)
	_add_omni("CeilingFill", Vector3(0.0, 5.9, 1.2), Color(0.42, 0.60, 0.95), 1.45, 19.0)
	_table_light = _add_omni("HoloTableLight", Vector3(0.0, 2.35, -2.45), Color(0.34, 0.80, 1.0), _table_light_base, 8.0)
	var brief_light := _add_omni("BriefingLight", Vector3(-7.98, 2.35, -4.35), Color(0.42, 0.82, 1.0), 1.7, 6.2)
	var units_light := _add_omni("UnitsLight", Vector3(8.05, 2.75, -3.45), Color(0.90, 0.84, 0.72), 1.6, 6.6)
	_ship_light = _add_omni("VenatorConsoleLight", Vector3(4.45, 2.6, -7.5), Color(0.75, 0.82, 1.0), _ship_light_base, 7.5)
	var left_light := _add_omni("LeftRowLight", Vector3(-7.7, 3.1, 0.4), Color(0.36, 0.74, 1.0), 1.25, 7.5)
	var right_light := _add_omni("RightRowLight", Vector3(7.7, 3.1, 1.2), Color(1.0, 0.74, 0.46), 1.15, 7.5)
	var rear_light := _add_omni("RearLight", Vector3(0.0, 3.8, 8.6), Color(0.42, 0.62, 0.95), 1.05, 8.5)
	var command_light := _add_omni("CommandLight", Vector3(0.0, 3.0, 2.4), Color(1.0, 0.84, 0.60), 1.0, 4.8)
	_station_lights["strategy_table"] = _table_light
	_station_lights["briefing"] = brief_light
	_station_lights["units"] = units_light
	_station_lights["ship"] = _ship_light
	for id in _station_lights.keys():
		_station_light_base[id] = (_station_lights[id] as Light3D).light_energy
	# Zusätzliches fernes Licht am eigenen Venator (außerhalb der Brücke, treibt die Triebwerke).
	_ship_light_base = _ship_light.light_energy


func _build_fx() -> void:
	_dust = GPUParticles3D.new()
	_dust.name = "BridgeDust"
	_dust.position = Vector3(0.0, 3.0, -1.0)
	_dust.amount = 24
	_dust.lifetime = 7.5
	_dust.preprocess = 2.5
	_dust.visibility_aabb = AABB(Vector3(-11.0, -4.0, -9.0), Vector3(22.0, 8.0, 18.0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(9.5, 2.6, 8.5)
	pm.direction = Vector3(0.1, 0.4, 0.0)
	pm.spread = 60.0
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.07
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	_dust.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.05)
	quad.material = _unshaded(Color(0.62, 0.82, 1.0, 0.36), true)
	quad.material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_dust.draw_pass_1 = quad
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust.emitting = _particles_enabled and not _reduce_motion
	add_child(_dust)


# --- Laufzeitanimation -----------------------------------------------------------

func _process(delta: float) -> void:
	if not _built:
		return
	_time += delta
	var t := _time
	if _reduce_motion:
		if _table_light != null:
			_table_light.light_energy = _table_light_base
		if _mat_holo != null:
			_mat_holo.albedo_color = Color(0.36, 0.84, 1.0, 0.62)
		return

	# Dezente Kamera-Drift nur in der freien Übersicht (nicht während einer Fahrt).
	if _camera != null and not _flying and _anchor_id == OVERVIEW_ANCHOR:
		var ov := _anchor(OVERVIEW_ANCHOR)
		var base_pos := ov["pos"] as Vector3
		var base_look := ov["look"] as Vector3
		_cam_pos = base_pos + Vector3(0.42 * sin(t * 0.11), 0.12 * sin(t * 0.17), 0.0)
		_cam_look = base_look + Vector3(0.10 * sin(t * 0.08), 0.04 * sin(t * 0.13), 0.0)
		_apply_camera_now()

	# Hologramm über dem Strategietisch: Sternkarte, Planetenbahnen, Planetensystem.
	if _holo_spin != null:
		_holo_spin.rotation.y = t * 0.20
		var base_y := 1.88
		_holo_spin.position.y = 0.49 + base_y + 0.06 * sin(t * 0.9)
	for orbit in _holo_orbits:
		var onode := orbit.get("node", null) as Node3D
		if onode != null:
			onode.rotation.y = t * float(orbit.get("speed", 0.3)) + float(orbit.get("offset", 0.0))
	for entry in _holo_planets:
		var pnode := entry.get("node", null) as Node3D
		if pnode != null:
			var pbase := entry.get("base", Vector3.ZERO) as Vector3
			pnode.position = pbase + Vector3(0.0, float(entry.get("bob", 0.0)) * sin(t * 0.8 + float(entry.get("phase", 0.0))), 0.0)
			var pspin := float(entry.get("spin", 0.0))
			if pspin != 0.0:
				pnode.rotate_y(delta * pspin)
	var pulse := 0.5 + 0.5 * sin(t * 1.8)
	var table_boost := 1.25 if (_hover_station == "strategy_table" or _active_station == "strategy_table") else 1.0
	if _table_light != null:
		_table_light.light_energy = _table_light_base * (0.9 + 0.16 * pulse) * table_boost
	if _mat_holo_soft != null:
		_mat_holo_soft.albedo_color = Color(0.28, 0.62, 1.0, 0.11 + 0.035 * pulse)
	if _mat_screen_cyan != null:
		_mat_screen_cyan.emission_energy_multiplier = 1.45 + 0.16 * sin(t * 1.3)
	if _mat_screen_amber != null:
		_mat_screen_amber.emission_energy_multiplier = 1.36 + 0.16 * sin(t * 1.05 + 1.4)
	if _mat_trim_cyan != null:
		_mat_trim_cyan.emission_energy_multiplier = 2.1 + 0.2 * sin(t * 2.1)
	if _mat_trim_amber != null:
		_mat_trim_amber.emission_energy_multiplier = 2.0 + 0.22 * sin(t * 1.5 + 0.7)
	if _ship_light != null:
		_ship_light.light_energy = _ship_light_base * (0.94 + 0.08 * sin(t * 1.6))

	# Besatzung: Atmen, Arbeiten, Umsehen.
	for entry in _crew:
		var upper := entry.get("upper", null) as Node3D
		var head := entry.get("head", null) as Node3D
		var ph := float(entry.get("phase", 0.0))
		var sp := float(entry.get("speed", 1.0))
		if upper != null:
			upper.position.y = 1.0 + 0.012 * sin(t * 1.15 * sp + ph)
			upper.rotation.x = 0.02 + 0.028 * sin(t * 0.95 * sp + ph)
			upper.rotation.y = 0.05 * sin(t * 0.38 * sp + ph)
		if head != null:
			head.rotation.y = 0.34 * sin(t * 0.31 * sp + ph) + 0.10 * sin(t * 0.73 * sp + ph * 1.7)
			head.rotation.x = 0.05 * sin(t * 0.52 * sp + ph * 0.7)

	# Flotte und eigener Venator.
	if _ship != null:
		_ship.position = Vector3(7.2, 3.4 + 0.14 * sin(t * 0.32), -88.0)
		_ship.advance(delta)
	for i in _escorts.size():
		var e := _escorts[i]
		if e != null:
			e.advance(delta * 0.7)
