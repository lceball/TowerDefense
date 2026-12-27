class_name MissionMarker
extends Node3D
## Leuchtender Hologramm-Missionsmarker, exakt radial auf der Hoth-Oberflaeche verankert.
## Die Markerverwurzel sitzt auf dem Oberflaechenpunkt; lokale +Y zeigt nach aussen.
## Bestandteile: Energiekern, Halo-Ring, segmentierter Aussenring, vertikaler Lichtsteg,
## duenne Projektionssaeule und expandierender Impulsring. Zustaende: verfuegbar,
## abgeschlossen (gruen), gesperrt (gedimmt), ausgewaehlt (heller + rotierender Ring).

const BASE_SCALE := 1.02
const CORE_HEIGHT := 0.068

var level_id := ""
var planet_id := ""
var details: Dictionary = {}
var status := GalaxyPlanetData.STATUS_AVAILABLE
var selected := false
var hovered := false
var pulse_phase := 0.0

var _built := false
var _base: MeshInstance3D
var _base_mat: StandardMaterial3D
var _core: MeshInstance3D
var _halo: MeshInstance3D
var _tick: MeshInstance3D
var _stem: MeshInstance3D
var _pulse: MeshInstance3D
var _column: MeshInstance3D
var _core_mat: StandardMaterial3D
var _ring_mat: StandardMaterial3D
var _tick_mat: StandardMaterial3D
var _stem_mat: StandardMaterial3D
var _pulse_mat: StandardMaterial3D
var _column_mat: StandardMaterial3D
var _time := 0.0
var _base_color := Color(0.36, 0.92, 1.0)
var _dim_color := Color(0.50, 0.62, 0.76)

static var _shared := {}
static var _meshes_ready := false


func _ready() -> void:
	_ensure_built()
	set_process(true)


func _ensure_meshes() -> void:
	if _meshes_ready:
		return
	_meshes_ready = true
	# Dunkle Kontaktscheibe: gibt den Leuchtringen auch auf hellem Eis Kontrast.
	var base := CylinderMesh.new()
	base.top_radius = 0.112
	base.bottom_radius = 0.124
	base.height = 0.014
	base.radial_segments = 28
	base.rings = 1
	_shared["base"] = base
	var core := SphereMesh.new()
	core.radius = 0.034
	core.height = 0.084
	core.radial_segments = 14
	core.rings = 8
	_shared["core"] = core

	var halo := TorusMesh.new()
	halo.inner_radius = 0.070
	halo.outer_radius = 0.086
	halo.rings = 30
	halo.ring_segments = 8
	_shared["halo"] = halo

	var tick := TorusMesh.new()
	tick.inner_radius = 0.102
	tick.outer_radius = 0.112
	tick.rings = 36
	tick.ring_segments = 6
	_shared["tick"] = tick

	var pulse := TorusMesh.new()
	pulse.inner_radius = 0.056
	pulse.outer_radius = 0.060
	pulse.rings = 26
	pulse.ring_segments = 6
	_shared["pulse"] = pulse

	var stem := CylinderMesh.new()
	stem.top_radius = 0.010
	stem.bottom_radius = 0.024
	stem.height = CORE_HEIGHT
	stem.radial_segments = 8
	stem.rings = 1
	_shared["stem"] = stem

	var column := CylinderMesh.new()
	column.top_radius = 0.006
	column.bottom_radius = 0.044
	column.height = 0.36
	column.radial_segments = 12
	column.rings = 2
	column.cap_top = false
	column.cap_bottom = false
	_shared["column"] = column


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_ensure_meshes()
	_core_mat = _make_mat(_base_color, 2.6)
	_ring_mat = _make_mat(_base_color, 2.0)
	_tick_mat = _make_mat(_base_color, 1.4)
	_stem_mat = _make_mat(_base_color, 0.9)
	_pulse_mat = _make_mat(_base_color, 1.8, true)
	_column_mat = _make_mat(_base_color, 0.7, true)

	_base_mat = StandardMaterial3D.new()
	_base_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_base_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_base_mat.albedo_color = Color(0.008, 0.03, 0.065, 0.78)
	_base_mat.disable_receive_shadows = true
	_base = MeshInstance3D.new()
	_base.name = "BasePlate"
	_base.mesh = _shared["base"]
	_base.material_override = _base_mat
	_base.position = Vector3(0.0, 0.002, 0.0)
	_base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_base)

	_core = MeshInstance3D.new()
	_core.name = "Core"
	_core.mesh = _shared["core"]
	_core.material_override = _core_mat
	_core.position = Vector3(0.0, CORE_HEIGHT, 0.0)
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core)

	_halo = MeshInstance3D.new()
	_halo.name = "Halo"
	_halo.mesh = _shared["halo"]
	_halo.material_override = _ring_mat
	_halo.position = _core.position
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_halo)

	_tick = MeshInstance3D.new()
	_tick.name = "Tick"
	_tick.mesh = _shared["tick"]
	_tick.material_override = _tick_mat
	_tick.position = _core.position
	_tick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tick)

	_stem = MeshInstance3D.new()
	_stem.name = "Stem"
	_stem.mesh = _shared["stem"]
	_stem.material_override = _stem_mat
	_stem.position = Vector3(0.0, CORE_HEIGHT * 0.5, 0.0)
	_stem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stem)

	_pulse = MeshInstance3D.new()
	_pulse.name = "Pulse"
	_pulse.mesh = _shared["pulse"]
	_pulse.material_override = _pulse_mat
	_pulse.position = _core.position
	_pulse.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pulse)

	_column = MeshInstance3D.new()
	_column.name = "LightColumn"
	_column.mesh = _shared["column"]
	_column.material_override = _column_mat
	_column.position = Vector3(0.0, CORE_HEIGHT + 0.22, 0.0)
	_column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_column)


func _make_mat(color: Color, energy: float, additive := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.disable_receive_shadows = true
	if additive:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(color.r, color.g, color.b, 0.0)
		mat.set_meta("energy", energy)
	else:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = energy
	return mat


## Uebernimmt die Missionsdaten (Level-ID, Status, Farbe) und aktualisiert die Optik.
func configure(mission_details: Dictionary, index: int = 0) -> void:
	_ensure_built()
	details = mission_details.duplicate(true)
	level_id = str(details.get("level_id", ""))
	planet_id = str(details.get("planet_id", ""))
	status = str(details.get("status", GalaxyPlanetData.STATUS_AVAILABLE))
	pulse_phase = float(index) * 0.83
	if status == GalaxyPlanetData.STATUS_AVAILABLE:
		_base_color = Color(0.36, 0.92, 1.0)
	elif status == GalaxyPlanetData.STATUS_COMPLETED:
		_base_color = Color(0.40, 1.0, 0.66)
	else:
		_base_color = _dim_color
	_refresh_materials()


func set_selected(value: bool) -> void:
	selected = value
	_refresh_materials()


func set_hovered(value: bool) -> void:
	hovered = value
	_refresh_materials()


func _refresh_materials() -> void:
	if not _built:
		return
	var locked := status == GalaxyPlanetData.STATUS_LOCKED
	var color := _dim_color if locked else _base_color
	if selected:
		color = color.lerp(Color(1.0, 1.0, 1.0), 0.34)
	elif hovered:
		color = color.lerp(Color(1.0, 1.0, 1.0), 0.16)
	var boost := 1.0
	if selected:
		boost = 1.40
	elif hovered:
		boost = 1.20
	_base_mat.albedo_color = Color(0.008, 0.03, 0.065, 0.80 if not locked else 0.72)
	_core_mat.albedo_color = color
	_core_mat.emission = color
	_core_mat.emission_energy_multiplier = 0.55 if locked else 3.2 * boost
	_ring_mat.albedo_color = Color(color.r, color.g, color.b, 0.95 if not locked else 0.80)
	_ring_mat.emission = color
	_ring_mat.emission_energy_multiplier = 0.50 if locked else 2.0 * boost
	_tick_mat.albedo_color = Color(color.r, color.g, color.b, 0.85 if not locked else 0.55)
	_tick_mat.emission = color
	_tick_mat.emission_energy_multiplier = 0.40 if locked else (2.2 if selected else 1.15) * boost
	_stem_mat.albedo_color = Color(color.r, color.g, color.b, 0.9 if not locked else 0.55)
	_stem_mat.emission = color
	_stem_mat.emission_energy_multiplier = 0.3 if locked else 0.9 * boost
	_pulse_mat.set_meta("base_color", color)
	_column_mat.set_meta("base_color", color)
	_tick.visible = not locked or selected
	_pulse.visible = not locked
	_column.visible = not locked
	_column.scale = Vector3(1.0, 0.55 if not selected else 1.25, 1.0)
	_column.position.y = CORE_HEIGHT + 0.18 * _column.scale.y
	_base.scale = Vector3(1.08, 1.0, 1.08) if selected else Vector3.ONE


## Wird vom Planeten aufgerufen: Sichtbarkeit/Fade nach Vorderseite und Einblendfortschritt.
func apply_view(view_fade: float, reveal: float, focus_extra: float = 0.0) -> void:
	if not _built:
		return
	var appear := smoothstep(0.0, 1.0, clampf(reveal, 0.0, 1.0))
	visible = appear > 0.004 and view_fade > 0.02
	if not visible:
		return
	var focus := 1.0
	if selected:
		focus = 1.28
	elif hovered:
		focus = 1.14
	var s := BASE_SCALE * (0.32 + 0.68 * appear) * (0.58 + 0.42 * view_fade) * focus * (1.0 + focus_extra)
	scale = Vector3(s, s, s)


## Liefert die Weltposition der Marker spitze (Kern) fuer Picking und Verbindungslinie.
func anchor_world() -> Vector3:
	return global_transform * Vector3(0.0, CORE_HEIGHT, 0.0)


func outward_normal_world() -> Vector3:
	return global_transform.basis.y.normalized()


func _process(delta: float) -> void:
	if not visible or not _built:
		return
	_time += delta
	var locked := status == GalaxyPlanetData.STATUS_LOCKED
	var wave := 0.5 + 0.5 * sin(_time * 2.1 + pulse_phase)
	if not locked:
		var pulse_boost := 1.0 + (0.18 + 0.14 * wave) * (1.25 if selected else 1.0)
		_core_mat.emission_energy_multiplier = (3.2 if status != GalaxyPlanetData.STATUS_COMPLETED else 2.7) * pulse_boost
		_halo.scale = Vector3.ONE * (1.0 + 0.055 * wave + (0.10 if selected else 0.0))
		var cycle := fmod(_time * 0.46 + pulse_phase * 0.13, 1.0)
		var expand := 1.0 + cycle * (1.55 if selected else 0.95)
		_pulse.scale = Vector3(expand, 1.0, expand)
		var fade := (1.0 - cycle) * (1.0 - cycle)
		var pc: Color = _pulse_mat.get_meta("base_color", _base_color)
		_pulse_mat.albedo_color = Color(pc.r, pc.g, pc.b, clampf(fade * (0.82 if selected else 0.50), 0.0, 1.0))
		var cc: Color = _column_mat.get_meta("base_color", _base_color)
		var col_a := (0.22 + 0.10 * wave) * (1.55 if selected else (1.0 if hovered else 0.72))
		_column_mat.albedo_color = Color(cc.r, cc.g, cc.b, clampf(col_a, 0.0, 0.55))
		if selected or hovered:
			_tick.rotate_y(delta * (1.15 if selected else 0.55))
	else:
		_halo.scale = Vector3.ONE
		_column.visible = false
