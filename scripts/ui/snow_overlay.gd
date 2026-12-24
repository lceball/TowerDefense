class_name SnowOverlay
extends Control
## Schneefall vor der Szene, wie im alten render.js: helle Flocken treiben langsam
## über das Bild. Die Menge hängt von "Schneefall" und der Grafikqualität ab.
## Läuft unabhängig von der Spielgeschwindigkeit (echte Uhrzeit), auch im Menü.
##
## Optimierung (4.4): Alle Flocken werden als ein einziges MultiMesh mit weicher,
## prozeduraler Punkt-Textur gezeichnet. Das ersetzt 55-220 einzelne, kantengeglättete
## Kreis-Draw-Calls je Frame durch einen Draw-Call; Bewegung und Dichte bleiben gleich.

const FLAKE_TEX_SIZE := 32
const FLAKE_QUAD_FACTOR := 1.45   # halbe Kantenlänge der Flocke je Radius (weicher Rand)

var _settings: GameSettings = null
var _count: int = 0
var _suppressed: bool = false
var _multimesh: MultiMesh = null
var _flake_texture: GradientTexture2D = null
# Vorberechnete Flocken-Konstanten für die aktuelle Ansichtsgröße (statt sin() je Flocke
# und Frame). Werden bei Größen- oder Mengenänderung neu gebaut.
var _tab_view: Vector2 = Vector2.ZERO
var _tab_base_x: PackedFloat64Array = PackedFloat64Array()
var _tab_base_y: PackedFloat64Array = PackedFloat64Array()
var _tab_speed: PackedFloat64Array = PackedFloat64Array()
var _tab_size: PackedVector2Array = PackedVector2Array()
var _tab_color: PackedColorArray = PackedColorArray()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)
	resized.connect(queue_redraw)


func bind(settings: GameSettings) -> void:
	_settings = settings
	refresh()


## Liest Menge und Umgebungsdetails aus den Einstellungen neu ein.
func refresh() -> void:
	if _settings != null:
		apply_graphics(_settings.data["graphics"])
	else:
		apply_graphics({})


## Wendet Grafikwerte (auch einen Vorschau-Entwurf) auf die Flockenmenge an.
func apply_graphics(graphics: Dictionary) -> void:
	var effective := GameSettings.effective_graphics(graphics)
	_count = GameSettings.snow_flake_count(str(effective["snow"]), str(effective["env_detail"]))
	visible = _count > 0 and not _suppressed
	_sync_multimesh()
	queue_redraw()


## Blendet den Schneefall aus, ohne die Einstellung zu ändern (Weltraum-Hauptmenü).
func set_space_suppressed(suppressed: bool) -> void:
	if _suppressed == suppressed:
		return
	_suppressed = suppressed
	visible = _count > 0 and not _suppressed
	if not _suppressed and _count > 0:
		_update_flakes()
	queue_redraw()


func get_flake_count() -> int:
	return _count


func _process(_delta: float) -> void:
	if _count > 0 and not _suppressed:
		_update_flakes()
		queue_redraw()


## Legt MultiMesh und Textur einmalig an und stellt die Instanzzahl ein.
func _sync_multimesh() -> void:
	if _multimesh == null:
		_flake_texture = _make_flake_texture()
		_multimesh = MultiMesh.new()
		_multimesh.transform_format = MultiMesh.TRANSFORM_2D
		_multimesh.use_colors = true
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		_multimesh.mesh = quad
	_multimesh.instance_count = maxi(_count, 1)
	_multimesh.visible_instance_count = _count
	if _count > 0:
		_update_flakes()


## Weiche, runde Flocke: weißer Kern, der zum Rand hin transparent ausläuft.
static func _make_flake_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.82), Color(1.0, 1.0, 1.0, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = FLAKE_TEX_SIZE
	texture.height = FLAKE_TEX_SIZE
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


## Baut die Flocken-Konstanten für eine Ansicht der Größe view (einmalig bzw. bei Resize).
func _build_tables(view: Vector2) -> void:
	_tab_view = view
	var span_x := view.x + 40.0
	_tab_base_x.resize(_count)
	_tab_base_y.resize(_count)
	_tab_speed.resize(_count)
	_tab_size.resize(_count)
	_tab_color.resize(_count)
	for i in _count:
		var idx := float(i)
		var speed := 24.0 + float(i % 5) * 10.0
		_tab_speed[i] = speed
		_tab_base_x[i] = _rnd(idx * 2.3 + 0.7) * span_x
		_tab_base_y[i] = _rnd(idx * 1.7 + 1.3) * view.y
		var radius := 0.8 + _rnd(idx * 5.1 + 2.1) * 1.7
		var alpha := 0.3 + _rnd(idx + 0.37) * 0.45
		var half := radius * FLAKE_QUAD_FACTOR
		_tab_size[i] = Vector2(half * 2.0, half * 2.0)
		_tab_color[i] = Color(1.0, 1.0, 1.0, alpha)


## Setzt Position, Größe und Helligkeit aller Flocken für die aktuelle Uhrzeit.
func _update_flakes() -> void:
	if _multimesh == null or _count <= 0:
		return
	var view := size
	if view.x <= 0.0 or view.y <= 0.0:
		# Fallback, falls das Control (z. B. vor dem ersten Layout) noch keine Größe hat.
		view = get_viewport_rect().size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	if view != _tab_view or _tab_base_x.size() != _count:
		_build_tables(view)
	var t := float(Time.get_ticks_msec()) / 1000.0
	var span_x := view.x + 40.0
	var view_y := view.y
	for i in _count:
		var speed := _tab_speed[i]
		var px := fposmod(_tab_base_x[i] - t * speed, span_x) - 20.0
		var py := fposmod(_tab_base_y[i] + t * speed * 0.6, view_y)
		_multimesh.set_instance_transform_2d(i, Transform2D(0.0, _tab_size[i], 0.0, Vector2(px, py)))
		_multimesh.set_instance_color(i, _tab_color[i])


## Position der Flocke i zum Zeitpunkt t (Sekunden) in einer Ansicht der Größe view.
## Deterministisch und ohne Rendering-Zugriff, damit sie auch headless prüfbar ist.
func _flake_position(i: int, t: float, view: Vector2) -> Vector2:
	var idx := float(i)
	var speed := 24.0 + float(i % 5) * 10.0
	var span_x := view.x + 40.0
	var px := fposmod(_rnd(idx * 2.3 + 0.7) * span_x - t * speed, span_x) - 20.0
	var py := fposmod(_rnd(idx * 1.7 + 1.3) * view.y + t * speed * 0.6, view.y)
	return Vector2(px, py)


func _draw() -> void:
	if _count <= 0 or _suppressed or _multimesh == null or _flake_texture == null:
		return
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_multimesh(_multimesh, _flake_texture)


## Deterministischer Zufallswert 0..1 (wie rnd() im alten render.js).
static func _rnd(seed_value: float) -> float:
	var value := sin(seed_value * 12.9898 + 78.233) * 43758.5453
	return value - floor(value)
