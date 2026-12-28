class_name PlacementPreview
extends Node3D
## Vorschau beim Bauen: zeigt das Turmmodell als schlichten Umriss (schwache Füllung,
## weicher Rand), Reichweite, Reichweitenfläche und bei der Artillerie die Mindestreichweite.
## Grün = hier darf gebaut werden, Rot = gesperrt (Straße, Spielfeldrand, Echo Base oder
## zu nah an einem Turm).

const OUTLINE_SHADER := preload("res://shaders/placement_outline.gdshader")
const VALID_COLOR := Color(0.40, 1.0, 0.62)
const INVALID_COLOR := Color(1.0, 0.42, 0.36)
## Umriss des Vorschaumodells: dezente Füllung und weicher Rand statt starkem Leuchten.
const GHOST_FILL_ALPHA := 0.15
const GHOST_RIM_ALPHA := 0.86
const GHOST_RIM_POWER := 1.9
const RING_ALPHA := 0.92
const FILL_ALPHA := 0.11
const DISC_ALPHA := 0.16

var tower_type: String = ""

var _built: bool = false
var _valid: bool = true
var _time: float = 0.0
var _stats: Dictionary = {}
var _base_tint: Color = Color.WHITE

var _visual: TowerVisual = null
var _range_ring: MeshInstance3D = null
var _range_fill: MeshInstance3D = null
var _min_ring: MeshInstance3D = null
var _cursor_ring: MeshInstance3D = null
var _ring_mat: StandardMaterial3D = null
var _fill_mat: StandardMaterial3D = null
var _cursor_mat: StandardMaterial3D = null
var _ghost_mat: ShaderMaterial = null
## Fertig gebaute Vorschaumodelle je Turmtyp. Beim Wechsel des Turmtyps wird nur noch
## umgeschaltet, statt das Modell jedes Mal neu zu bauen (verhindert Ruckler).
var _ghost_cache: Dictionary = {}


func _ready() -> void:
	_ensure_built()


func _process(delta: float) -> void:
	if not visible or _cursor_ring == null:
		return
	_time += delta
	var pulse := 1.0 + 0.05 * sin(_time * 4.4)
	_cursor_ring.scale = Vector3(pulse, 1.0, pulse)
	_cursor_mat.albedo_color.a = DISC_ALPHA + 0.05 * (0.5 + 0.5 * sin(_time * 4.4))
	_ring_mat.albedo_color.a = RING_ALPHA + 0.06 * sin(_time * 3.1)


## Legt den Turmtyp der Vorschau fest. Das Vorschaumodell jedes Typs wird einmal gebaut
## und danach aus dem Cache ein- und ausgeblendet.
func configure(type: String) -> void:
	if type == tower_type and _visual != null:
		return
	tower_type = type if GameData.is_tower_type(type) else "clone_trooper"
	_ensure_built()
	_base_tint = GameData.tower_color(tower_type)
	_stats = GameData.tower_stats(tower_type, 1)
	if _visual != null:
		_visual.visible = false
		_visual.name = "GhostCache_%s" % _visual.tower_type
		_visual = null
	_visual = _ensure_ghost(tower_type)
	_visual.name = "Ghost"
	_visual.visible = true
	_apply_geometry()
	_apply_colors()


## Baut das Vorschaumodell eines Turmtyps einmalig mit Umriss-Material und hält es vor.
func _ensure_ghost(type: String) -> TowerVisual:
	_ensure_built()
	var cached: TowerVisual = _ghost_cache.get(type)
	if cached != null and is_instance_valid(cached):
		return cached
	var ghost := TowerVisual.new()
	ghost.name = "GhostCache_%s" % type
	ghost.visible = false
	add_child(ghost)
	ghost.build(type, 1)
	_apply_ghost_material(ghost)
	_ghost_cache[type] = ghost
	return ghost


## Baut alle vier Vorschaumodelle vor, damit das Umschalten zwischen den Turmtypen
## sofort geschieht (wird vom Pipeline-Warm-up aufgerufen).
func prewarm() -> void:
	_ensure_built()
	for type in GameData.tower_types():
		_ensure_ghost(type)


## Fertiges Vorschaumodell eines Typs (baut es bei Bedarf) – für Warm-up und Tests.
func get_ghost_visual(type: String) -> TowerVisual:
	var safe_type := type if GameData.is_tower_type(type) else "clone_trooper"
	return _ensure_ghost(safe_type)


func has_ghost_model(type: String) -> bool:
	return _ghost_cache.has(type) and is_instance_valid(_ghost_cache[type])


func get_ghost_cache_size() -> int:
	return _ghost_cache.size()


## Liefert einen Ringknoten der Vorschau (für das Pipeline-Warm-up).
func get_ring_node(ring_name: String) -> MeshInstance3D:
	_ensure_built()
	match ring_name:
		"RangeFill":
			return _range_fill
		"RangeRing":
			return _range_ring
		"MinRangeRing":
			return _min_ring
		"CursorRing":
			return _cursor_ring
	return null


## Zeigt die Vorschau an einem Spielfeldpunkt (x, z) und setzt gültig/ungültig.
func show_at(point: Vector2, valid: bool) -> void:
	_ensure_built()
	visible = true
	position = Vector3(point.x, 0.0, point.y)
	set_valid(valid)


func hide_preview() -> void:
	visible = false


func set_valid(valid: bool) -> void:
	if _valid == valid and _ghost_mat != null:
		return
	_valid = valid
	_apply_colors()


func is_valid_state() -> bool:
	return _valid


func get_preview_type() -> String:
	return tower_type


func get_range_value() -> float:
	return float(_stats.get("range", 0.0))


func get_min_range_value() -> float:
	return float(_stats.get("min_range", 0.0))


func is_range_ring_visible() -> bool:
	return _range_ring != null and _range_ring.visible


func is_min_range_ring_visible() -> bool:
	return _min_ring != null and _min_ring.visible


func get_status_color() -> Color:
	return VALID_COLOR if _valid else INVALID_COLOR


## Farbe der Reichweitenanzeige (für Tests und klare Rückmeldung).
func get_range_color() -> Color:
	return _ring_mat.albedo_color if _ring_mat != null else Color.WHITE


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_ghost_mat = _make_ghost_material()
	_ring_mat = _make_material(false)
	_fill_mat = _make_material(true)
	_cursor_mat = _make_material(true)

	_range_fill = _add_ring_node("RangeFill", HothGeometry.build_disc_mesh(72, 0.0), _fill_mat, 0.152)
	_range_ring = _add_ring_node("RangeRing", HothGeometry.build_range_ring_mesh(120), _ring_mat, 0.168)
	_min_ring = _add_ring_node("MinRangeRing", HothGeometry.build_ring_mesh(0.955, 1.0, 72, 0.0, 3), _ring_mat, 0.172)
	_cursor_ring = _add_ring_node("CursorRing", HothGeometry.build_ring_mesh(0.90, 1.04, 64), _cursor_mat, 0.184)
	_apply_colors()


func _make_material(additive: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(VALID_COLOR.r, VALID_COLOR.g, VALID_COLOR.b, 0.9)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


func _make_ghost_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = OUTLINE_SHADER
	m.set_shader_parameter("outline_color", VALID_COLOR)
	m.set_shader_parameter("fill_alpha", GHOST_FILL_ALPHA)
	m.set_shader_parameter("rim_alpha", GHOST_RIM_ALPHA)
	m.set_shader_parameter("rim_power", GHOST_RIM_POWER)
	return m


func _add_ring_node(node_name: String, mesh: Mesh, material: Material, y: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = material
	mi.position = Vector3(0.0, y, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


func _apply_geometry() -> void:
	if _range_ring == null:
		return
	var range_value := maxf(get_range_value(), 0.001)
	_range_ring.scale = Vector3(range_value, 1.0, range_value)
	_range_fill.scale = Vector3(range_value, 1.0, range_value)
	_range_ring.visible = true
	_range_fill.visible = true
	var min_range := get_min_range_value()
	_min_ring.visible = min_range > 0.0
	_min_ring.scale = Vector3(maxf(min_range, 0.001), 1.0, maxf(min_range, 0.001))
	_cursor_ring.visible = true


func _apply_colors() -> void:
	if _ring_mat == null:
		return
	var status := VALID_COLOR if _valid else INVALID_COLOR
	_ring_mat.albedo_color = Color(status.r, status.g, status.b, RING_ALPHA)
	_fill_mat.albedo_color = Color(status.r, status.g, status.b, FILL_ALPHA)
	_cursor_mat.albedo_color = Color(status.r, status.g, status.b, DISC_ALPHA)
	_ghost_mat.set_shader_parameter("outline_color", Color(status.r, status.g, status.b, 1.0))


func _apply_ghost_material(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.name == "MuzzleFlash":
			mi.visible = false
			return
		mi.material_override = _ghost_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_apply_ghost_material(child)
